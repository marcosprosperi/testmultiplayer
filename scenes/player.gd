class_name Player extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0
## Running right behind another player (slipstream) makes you faster,
## so the ones starting at the back can catch up
const SLIPSTREAM_RANGE = 140.0
const SLIPSTREAM_HEIGHT = 20.0
const SLIPSTREAM_BOOST = 1.2
## Coyote time: you can still jump this long after running off an edge
const COYOTE_TIME = 0.1
## Jump buffer: pressing jump this long before landing still jumps
const JUMP_BUFFER = 0.12
## Letting go of the jump key on the way up cuts the jump short (this much
## of the upward speed is left): tap for a hop, hold for a full jump
const JUMP_CUT = 0.45
## Bounce after stomping an enemy
const STOMP_BOUNCE = -300.0
## Width of your feet: what's under the outer pixel of each side doesn't hold you
const UNSNAG_WIDTH = 9.0
## The camera looks this far ahead of where you're running
const LOOK_AHEAD = 70.0
## Seconds you stay "gone" (a poof) after losing, before coming back
const DEATH_TIME = 0.45
## Seconds nothing can hurt you after coming back (you blink meanwhile)
const RESPAWN_SAFE_TIME = 1.0
## On ice you speed up and slow down slowly (pixels per second²)
const ICE_ACCEL = 650.0
const ICE_FRICTION = 260.0
## On other screens you glide to where your own says you are (this fast), so
## an uneven connection doesn't make you stutter; further than
## NET_SNAP_DISTANCE (a respawn, a portal) you just appear there
const NET_SMOOTHING = 25.0
const NET_SNAP_DISTANCE = 48.0
const CAMERA_SPEED = 4.2

@onready var camera_2d: Camera2D = $Camera2D
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var name_label: Label
const ROPE_HAND := Vector2(0, -10)
# The rope (see NinjaRope). These three are synced, so everyone sees it: what
# you swing from, the corners it goes around before that, and a shot's tip
var rope_anchor := Vector2.ZERO
var rope_bends := PackedVector2Array()
var rope_tip := Vector2.ZERO
var rope := NinjaRope.new(self)
# Balloons you fly with in the balloon levels (synced; see BalloonFlight)
var balloons := BalloonFlight.FULL
var flight := BalloonFlight.new(self)
# Synced so everyone sees the speed lines
var slipstream := false
# Synced: the pose of the moment (see SprintRunner.POSES; "": the animation's)
var pose := ""
# Synced: what this one is playing with in some levels (where the ball is, how
# far down the pump...). What it means is up to the level
var toy := Vector2.ZERO
var _land_shown := 0.0
var _turn_shown := 0.0
var _last_way := 0.0
var _draft_left := 0.0
var _draft_side := 0.0
var _launch_window := 0.0
var _launch_left := 0.0
# Synced: where this player is on the screen of whoever moves it. The other
# screens follow it smoothly (see _follow_net)
var net_position := Vector2.ZERO:
	set(value):
		net_position = value
		_net_known = true
var _net_known := false
# Added to the velocity for one frame by things like fans
var push := Vector2.ZERO
# Last checkpoint flag touched in this level (if the host turned them on)
var checkpoint = null
# Bots (negative ids, run by the server) are driven by this instead of the keyboard
var brain: BotBrain = null
var _coyote_left := 0.0
var _look_ahead := 0.0
var _was_on_floor := true
# Where it was a physics step ago (see drawn_position)
var _last_position := Vector2.ZERO
var _dying := false
var _out := false
# Only on your own screen: darkens it for a moment when you lose
var _fade: ColorRect
# Can't be hurt for a moment after a shield saved you
var _safe_left := 0.0
# Slipped on a peel: can't move for a moment
var _stun_left := 0.0
var _jump_buffer_left := 0.0
# Rising from a jump of your own that letting go of the key can still cut
var _can_cut_jump := false
# With the Alas power-up: a jump in the air, once until you touch the floor
var _air_jump_ready := false

func _enter_tree():
	# Set authority based on the node name (which is now just the ID); bots
	# have negative ids and belong to the server
	set_multiplayer_authority(1 if is_bot() else name.to_int())

## Bots fill the race up to 8 players; the server moves them
func is_bot() -> bool:
	return name.to_int() < 0

## The player this computer controls (not a bot, not someone else)
func is_local() -> bool:
	return is_multiplayer_authority() and not is_bot()

func _ready() -> void:
	if RaceManager.has_spawn():
		global_position = RaceManager.get_start_position(name.to_int())
	# Someone already racing (we joined late) is wherever their screen says
	if _net_known and not is_multiplayer_authority():
		position = net_position
	else:
		net_position = position

	camera_2d.zoom = Vector2.ONE * RaceManager.get_camera_zoom()
	camera_2d.offset = RaceManager.get_camera_offset()
	if RaceManager.current_level is Level:
		RaceManager.current_level.limit_camera(camera_2d)
	camera_2d.position_smoothing_enabled = true
	# (with physics interpolation the camera moves twice per step, so this feels like 7)
	camera_2d.position_smoothing_speed = CAMERA_SPEED
	_create_name_label()
	PlayersManager.players_changed.connect(_update_name_label)

	# Smooth on screens faster than the physics (Settings turns this off for
	# everything that doesn't ask for it); the sprite flips at once, though
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	animated_sprite_2d.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	name_label.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	skip_glide()

	animated_sprite_2d.scale.x = 1
	if is_bot() and multiplayer.is_server():
		brain = BotBrain.new(self, PlayersManager.bot_skill(name.to_int()))
	if is_local():
		camera_2d.make_current()
		RaceManager.grid_changed.connect(_on_grid_changed)
		RaceManager.notify_local_ready()
		var layer = CanvasLayer.new()
		layer.layer = 4
		add_child(layer)
		_fade = ColorRect.new()
		_fade.color = Color(0.08, 0.04, 0.12, 0.0)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_fade)
	else:
		camera_2d.enabled = false

func _physics_process(delta: float) -> void:
	_move(delta)
	if is_multiplayer_authority():
		pose = _pose_now(delta)

func _move(delta: float) -> void:
	_last_position = global_position
	# Only the player with authority processes input
	if not is_multiplayer_authority():
		_follow_net(delta)
		return
	if _dying:
		net_position = position
		return

	var course = RaceManager.current_level
	if is_instance_valid(course) and course is Level and course.drive(self, delta):
		net_position = position
		return

	var rope_level := is_instance_valid(course) and course.has_method("bot_rope")
	var hanging := rope_level and rope.is_attached()
	if is_on_floor() && int(velocity.x) == 0:
		animated_sprite_2d.play("idle")
		
	if hanging or not is_on_floor():
		velocity += get_gravity() * delta * (0.62 if rope_level else 1.0)
		animated_sprite_2d.play("jump")

	# Frozen until the countdown ends; after the finish line the controls
	# are used to switch spectator cameras
	var frozen := RaceManager.has_finished(name.to_int()) or not RaceManager.can_move() or _stun_left > 0.0
	_safe_left = maxf(_safe_left - delta, 0.0)
	_stun_left = maxf(_stun_left - delta, 0.0)

	var bot_input = {}
	if brain and not rope_level:
		bot_input = course.bot_input(self, delta) if is_instance_valid(course) and course is Level else {}
		if bot_input.is_empty():
			bot_input = brain.update(delta)
	# Your keys don't move you while a menu is open over the race
	var keys = brain == null and not Settings.menu_open
	if keys and not frozen and Input.is_action_just_pressed("use_item") and RaceManager.item_of(name.to_int()) != "" \
			and not ItemSlot.rolling:
		RaceManager.request_use_item.rpc_id(1)
	if is_on_floor():
		_coyote_left = COYOTE_TIME
	else:
		_coyote_left -= delta
	if rope_level:
		_jump_buffer_left = 0.0
	elif bot_input.get("jump", false) or (keys and Input.is_action_just_pressed("jump")):
		_jump_buffer_left = JUMP_BUFFER
	else:
		_jump_buffer_left -= delta

	if is_on_floor():
		_air_jump_ready = true
	# (bots plan one jump at a time: a second one in the air would throw them off)
	var air_jump = _coyote_left <= 0.0 and _air_jump_ready and brain == null \
		and RaceManager.has_effect(name.to_int(), "wings")
	if _jump_buffer_left > 0.0 and (_coyote_left > 0.0 or air_jump) and not frozen:
		if _coyote_left <= 0.0:
			_air_jump_ready = false
			_show_fx.rpc(Fx.DUST, global_position)
		velocity.y = JUMP_VELOCITY
		_jump_buffer_left = 0.0
		_coyote_left = 0.0
		# Bots always jump all the way
		_can_cut_jump = brain == null
		if is_local():
			Sfx.play("jump", -6.0)

	if velocity.y >= 0.0:
		_can_cut_jump = false
	elif _can_cut_jump and keys and not Input.is_action_pressed("jump"):
		_can_cut_jump = false
		velocity.y *= JUMP_CUT

	var direction := 0.0
	if not frozen:
		direction = bot_input.get("dir", 0.0) if brain else (Input.get_axis("left", "right") if keys else 0.0)
	if rope_level and brain and not frozen:
		direction = course.bot_direction(self)
	if velocity.x > 0:
		animated_sprite_2d.scale.x = 1 
	elif velocity.x < 0:
		animated_sprite_2d.scale.x = -1 
	
	
		
	# A short grace interval avoids flicker when another runner jumps.
	if frozen or direction == 0 or signf(direction) != _draft_side:
		_draft_left = 0.0
	if not frozen and _is_in_slipstream(direction):
		_draft_left = 0.18
		_draft_side = signf(direction)
	else:
		_draft_left = maxf(0, _draft_left - delta)
	slipstream = _draft_left > 0
	# Tap forward during the last third of the final red light.
	if RaceManager.state == RaceManager.State.COUNTDOWN and RaceManager.countdown_value == 1:
		if keys and Input.is_action_just_pressed("right"):
			_launch_window = 0.33
	elif _launch_window > 0:
		if not frozen and direction > 0:
			_launch_left = 0.65
			_show_fx.rpc(Fx.SPARKLE, global_position + Vector2(0, -6))
			Sfx.play("turbo", -12.0)
		_launch_window = 0
	_launch_window = maxf(0, _launch_window - delta)
	_launch_left = maxf(0, _launch_left - delta)
	# Coins make you heavier (slower); the slipstream helps
	var speed = SPEED * RaceManager.speed_factor(name.to_int(), is_on_floor())
	if is_instance_valid(course) and course is Level:
		speed *= course.pace_of(self)
	if _launch_left > 0 and direction > 0 and is_on_floor():
		speed *= 1.25
	elif slipstream:
		speed *= SLIPSTREAM_BOOST

	var on_ice = is_on_floor() and get_tree().get_nodes_in_group("ice").any(func(ice): return ice.overlaps_body(self))
	if rope_level:
		speed *= 0.72
	if rope_level and not frozen:
		velocity += push
		push = Vector2.ZERO
		var on_rope := false
		if brain:
			var plan = course.bot_rope(self, direction)
			on_rope = rope.update(direction, plan.reel, plan.fire, delta, plan.top_speed)
		else:
			on_rope = rope.update(direction, Input.get_axis("up", "down") if keys else 0.0,
				keys and Input.is_action_just_pressed("jump"), delta)
		animated_sprite_2d.scale.x = rope.facing
		if on_rope:
			_can_cut_jump = false
			_coyote_left = 0.0
			_was_on_floor = false
			animated_sprite_2d.play("jump")
			net_position = position
			return
	elif rope_level:
		rope.release()
	# In the air on a rope level you fly on as you were: no steering
	if rope_level and (hanging or not is_on_floor()):
		pass
	elif direction:
		if on_ice:
			velocity.x = move_toward(velocity.x, direction * speed, ICE_ACCEL * delta)
		else:
			velocity.x = direction * speed
		if is_on_floor():
			animated_sprite_2d.play("run")
	else:
		velocity.x = move_toward(velocity.x, 0, ICE_FRICTION * delta if on_ice else SPEED)

	velocity.x += push.x
	push = Vector2.ZERO
	var rising = velocity.y < -100.0
	move_and_slide()
	# A puff of dust when jumping off the floor and when landing
	if _was_on_floor and not is_on_floor() and rising:
		_show_fx.rpc(Fx.DUST, global_position)
	elif not _was_on_floor and is_on_floor():
		_show_fx.rpc(Fx.DUST, global_position)
	if is_on_floor() and not _was_on_floor:
		_land_shown = 0.1
	_was_on_floor = is_on_floor()
	_unsnag()
	if is_instance_valid(course) and course is Level:
		course.after_move(self, delta)
	net_position = position

# What the drawing shows besides running, jumping and standing still
func _pose_now(delta: float) -> String:
	_land_shown = maxf(_land_shown - delta, 0.0)
	_turn_shown = maxf(_turn_shown - delta, 0.0)
	var level = RaceManager.current_level
	if _stun_left > 0.0:
		return "dizzy"
	if RaceManager.has_finished(name.to_int()):
		return "cheer" if int(Time.get_ticks_msec() / 220.0) % 2 == 0 else ""
	if rope.is_attached():
		return rope.pose()
	if rope_tip != Vector2.ZERO:
		return "climb"
	if is_instance_valid(level) and level is Level:
		var own = level.pose_of(self)
		if own != "":
			return own
	if not is_on_floor():
		return "fall" if velocity.y > 130.0 else ""
	var way = signf(velocity.x)
	if way != 0.0 and way != _last_way:
		if _last_way != 0.0:
			_turn_shown = 0.12
		_last_way = way
	elif way == 0.0:
		_last_way = 0.0
	if _turn_shown > 0.0:
		return "skid"
	return "land" if _land_shown > 0.0 and absf(velocity.x) < 10.0 else ""

# Someone else's player: glide to where their screen says they are
func _follow_net(delta: float) -> void:
	_stun_left = maxf(_stun_left - delta, 0.0)
	if not _net_known:
		return
	if position.distance_to(net_position) > NET_SNAP_DISTANCE:
		position = net_position
		skip_glide()
	else:
		position = position.lerp(net_position, 1.0 - exp(-NET_SMOOTHING * delta))

## Where the player is drawn right now: between the last two physics steps
func drawn_position() -> Vector2:
	return _last_position.lerp(global_position, Engine.get_physics_interpolation_fraction())

## After a teleport: be there at once, instead of sliding over from the old place
func skip_glide() -> void:
	_last_position = global_position
	reset_physics_interpolation()

func _process(delta: float) -> void:
	queue_redraw()
	_update_name_visibility()
	if is_local() and RaceManager.arena():
		camera_2d.offset = Vector2.ZERO     # the whole level fits on the screen
	elif is_local():
		# Look ahead the way you're running (smoothly, so turning isn't jumpy)
		var target = signf(velocity.x) * LOOK_AHEAD if absf(velocity.x) > 40.0 else _look_ahead
		_look_ahead = move_toward(_look_ahead, target, 120.0 * delta)
		camera_2d.offset = RaceManager.get_camera_offset() + Vector2(_look_ahead, 0)

## Effects everyone sees (sent by whoever moves this player)
@rpc("authority", "call_local", "unreliable")
func _show_fx(kind: String, at: Vector2) -> void:
	Fx.spawn(kind, at, PlayersManager.color_of(name.to_int()))

func _is_in_slipstream(direction: float) -> bool:
	# Bots don't get it (or they'd all run as one pack); people behind a bot do
	if direction == 0 or is_bot():
		return false
	for other in get_tree().get_nodes_in_group("player"):
		if other == self or not other.animated_sprite_2d.visible or RaceManager.has_finished(other.name.to_int()):
			continue
		var distance_ahead = (other.global_position.x - global_position.x) * signf(direction)
		if distance_ahead > 8 and distance_ahead < SLIPSTREAM_RANGE \
				and absf(other.global_position.y - global_position.y) < SLIPSTREAM_HEIGHT:
			return true
	return false

# Speed lines behind the player while in the slipstream
func _draw() -> void:
	if is_instance_valid(RaceManager.current_level) and RaceManager.current_level is Level:
		RaceManager.current_level.draw_on(self)
	_draw_rope()
	_draw_effects()
	if not slipstream and _launch_left <= 0:
		return
	var back = -signf(animated_sprite_2d.scale.x)
	var flicker = (Time.get_ticks_msec() / 60) % 3
	for i in 3:
		var y = -6.0 - i * 6.0
		var start = 8.0 + ((i + flicker) % 3) * 3.0
		draw_line(Vector2(back * start, y), Vector2(back * (start + 12.0), y), Color(1, 1, 1, 0.7), 1.0)

func _draw_rope() -> void:
	if not animated_sprite_2d.visible:
		return
	var at := drawn_position()
	var line := PackedVector2Array([ROPE_HAND])
	if rope_anchor != Vector2.ZERO:
		line.append(rope_anchor - at)
		for i in range(rope_bends.size() - 1, -1, -1):
			line.append(rope_bends[i] - at)
	elif rope_tip != Vector2.ZERO:
		line.append(rope_tip - at)
	elif is_local() and RaceManager.can_move() and not RaceManager.has_finished(name.to_int()) \
			and is_instance_valid(RaceManager.current_level) and RaceManager.current_level.has_method("bot_rope"):
		# The crosshair, a fixed distance away
		var cross := ROPE_HAND + rope.aim_way() * 58.0
		for pen in [[Color.BLACK, 1.0], [Color("#3cbcfc"), 0.0]]:
			for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var mark := Rect2(cross.round() + way * 6.0 - Vector2.ONE, Vector2(2, 2)).expand(cross.round() + way * 9.0)
				draw_rect(mark.grow(pen[1]), pen[0])
	if line.size() < 2:
		return
	draw_polyline(line, Color.BLACK, 4.0)
	draw_polyline(line, Color("#fcd8a8"), 2.0)
	draw_rect(Rect2(line[-1].round() - Vector2(4, 4), Vector2(8, 8)), Color.BLACK)
	draw_rect(Rect2(line[-1].round() - Vector2(2, 2), Vector2(5, 5)), Color("#f8b800"))

# Name tag over the head, in the player's color on a dark pill. Yours is
# a "VOS" arrow instead, so you always find yourself
func _create_name_label() -> void:
	name_label = Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 7)
	var pill = StyleBoxFlat.new()
	pill.bg_color = Color(0, 0, 0, 0.6)
	pill.set_corner_radius_all(0)
	pill.content_margin_left = 3
	pill.content_margin_right = 3
	name_label.add_theme_stylebox_override("normal", pill)
	add_child(name_label)
	_update_name_label()

func _update_name_label() -> void:
	var id = name.to_int()
	if is_local():
		name_label.text = "▼ VOS"
		name_label.add_theme_color_override("font_color", Color("#ffd23f"))
		name_label.add_theme_color_override("font_outline_color", Color.BLACK)
		name_label.add_theme_constant_override("outline_size", 3)
		name_label.get_theme_stylebox("normal").bg_color = Color(0, 0, 0, 0)
	else:
		name_label.text = PlayersManager.name_of(id)
		name_label.add_theme_color_override("font_color", PlayersManager.color_of(id).lightened(0.25))
	name_label.reset_size()
	# (the tags keep their size on the screen when the camera is further away)
	name_label.scale = Vector2.ONE / RaceManager.get_camera_zoom()
	name_label.position = Vector2(-name_label.size.x * name_label.scale.x / 2.0, -26.0 - 10.0 * name_label.scale.y)
	PlayerLook.paint(animated_sprite_2d, PlayersManager.color_of(id))

func _name_height() -> float:
	var level = RaceManager.current_level
	return level.name_height() if is_instance_valid(level) and level is Level else 36.0

# When players bunch up, only one name per bunch shows (yours always does)
func _update_name_visibility() -> void:
	if _dying or not animated_sprite_2d.visible:
		return
	if is_local():
		name_label.visible = true
		name_label.position.y = -_name_height() - 2 + sin(Time.get_ticks_msec() / 200.0) * 1.5
		return
	name_label.position.y = -_name_height()
	var id = name.to_int()
	var crowded = false
	for other in get_tree().get_nodes_in_group("player"):
		if other == self or not other.animated_sprite_2d.visible:
			continue
		var close = absf(other.global_position.x - global_position.x) < 30 \
			and absf(other.global_position.y - global_position.y) < 12
		# The local player's tag or the lower id wins the spot
		if close and (other.is_local() or other.name.to_int() < id):
			crowded = true
			break
	name_label.visible = not crowded

## Stepped on a banana peel: spin in place for a moment
func slip() -> void:
	if _dying or _safe_left > 0 or RaceManager.has_finished(name.to_int()) or RaceManager.has_effect(name.to_int(), "star"):
		return
	_stun_left = PowerUps.STUN_TIME
	velocity.x = 0.0
	Sfx.play_at("slip", global_position)
	_show_stun.rpc()

# The other screens see the stars spinning over your head too
@rpc("authority", "call_remote", "reliable")
func _show_stun() -> void:
	_stun_left = PowerUps.STUN_TIME

## A rocket got you: a shield takes it, a star doesn't even notice
func rocket_hit() -> void:
	if not is_multiplayer_authority() or RaceManager.has_effect(name.to_int(), "star"):
		return
	if RaceManager.has_effect(name.to_int(), "shield"):
		RaceManager.break_shield(name.to_int())
		Sfx.play_at("shield_break", global_position)
		return
	slip()

# Sliding down a wall, the box can catch on the corner where two blocks
# meet and take it for floor. With nothing really under your feet, step a
# little away from the wall and below the corner, and keep falling.
func _unsnag() -> void:
	if not is_on_floor():
		return
	var feet = RectangleShape2D.new()
	feet.size = Vector2(UNSNAG_WIDTH, 2)
	var query = PhysicsShapeQueryParameters2D.new()
	query.shape = feet
	query.transform = Transform2D(0, global_position + Vector2(collision_shape.position.x, 1))
	query.collision_mask = collision_mask
	if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		return
	var corner = null
	for i in get_slide_collision_count():
		var hit = get_slide_collision(i)
		if hit.get_normal().y < -0.5:
			corner = hit.get_position()
	if corner == null:
		return
	var away = Vector2(signf(global_position.x + collision_shape.position.x - corner.x) * 1.5, 0)
	var moved = global_transform
	moved.origin += away
	if not test_move(moved, Vector2(0, 1)):
		global_position += away + Vector2(0, 1)

## Called when you land on an enemy you can squash (or on a springy one,
## which sends you off at `speed`)
func bounce(speed := STOMP_BOUNCE) -> void:
	velocity.y = speed
	_can_cut_jump = false
	_coyote_left = 0.0

## Losing sends the player back to the start of the level. A star or a
## shield saves you from traps and enemies, but not from falling (pit)
func die(pit := false) -> void:
	if not is_multiplayer_authority() or _dying or RaceManager.has_finished(name.to_int()):
		return
	var id = name.to_int()
	if not pit:
		if _safe_left > 0.0 or RaceManager.has_effect(id, "star"):
			return
		if RaceManager.has_effect(id, "shield"):
			RaceManager.break_shield(id)
			_safe_left = 1.2
			bounce()
			Sfx.play_at("shield_break", global_position)
			return
	if is_local():
		Sfx.play("death")
	# Poof! Gone for a moment, then back at the flag (or the start)
	_dying = true
	slipstream = false
	_launch_left = 0
	rope.release()
	velocity = Vector2.ZERO
	_set_gone.rpc(true)
	_show_fx.rpc(Fx.POOF, global_position + Vector2(0, -8))
	if _fade:
		create_tween().tween_property(_fade, "color:a", 0.55, DEATH_TIME)
	var level = RaceManager.current_level
	# (some levels make it cost a bit more time)
	await get_tree().create_timer(level.death_time() if is_instance_valid(level) and level is Level else DEATH_TIME).timeout
	if not is_inside_tree():
		return
	respawn()
	_dying = false
	# A moment to get going before anything can get you again
	_safe_left = RESPAWN_SAFE_TIME
	_set_gone.rpc(false)
	_show_fx.rpc(Fx.SPARKLE, global_position + Vector2(0, -8))
	if _fade:
		create_tween().tween_property(_fade, "color:a", 0.0, 0.25)

## Lost for good: out of this race (see RaceManager.knock_out), until the next one
func knocked_out() -> void:
	if not is_multiplayer_authority() or _dying or RaceManager.has_finished(name.to_int()):
		return
	_dying = true
	_out = true
	velocity = Vector2.ZERO
	if is_local():
		Sfx.play("death")
	_set_gone.rpc(true)
	_show_fx.rpc(Fx.POOF, global_position + Vector2(0, -8))
	if is_bot():
		RaceManager.knock_out(name.to_int())
	else:
		RaceManager.report_out.rpc_id(1)

@rpc("authority", "call_local", "reliable")
func _set_gone(gone: bool) -> void:
	animated_sprite_2d.visible = not gone
	name_label.visible = not gone

## Before the start: your grid slot. During the race: the back of the grid.
func respawn() -> void:
	if is_multiplayer_authority():
		rope.release()
		rope.aim = NinjaRope.AIM_START
		rope.facing = 1.0
	if not is_multiplayer_authority():
		return
	if _out:
		_out = false
		_dying = false
		_set_gone.rpc(false)
	velocity = Vector2.ZERO
	push = Vector2.ZERO
	_stun_left = 0
	_coyote_left = 0
	_jump_buffer_left = 0
	_can_cut_jump = false
	_launch_window = 0
	_launch_left = 0
	_draft_left = 0
	slipstream = false
	toy = Vector2.ZERO
	var level = RaceManager.current_level
	if is_instance_valid(level) and level is Level:
		level.on_respawn(self)
	if not RaceManager.has_spawn():
		return
	if RaceManager.can_move():
		var own_spot = level.respawn_spot(self) if level is Level else Vector2.INF
		if own_spot != Vector2.INF:
			global_position = own_spot
			snap_camera()
			return
		if checkpoint != null and PlayersManager.checkpoints_enabled():
			global_position = checkpoint
		else:
			global_position = RaceManager.get_spawn_position()
	else:
		# A new level is starting
		checkpoint = null
		global_position = RaceManager.get_start_position(name.to_int())
	snap_camera()

## After a teleport: the camera jumps there instead of gliding across the level
func snap_camera() -> void:
	_look_ahead = 0.0
	camera_2d.force_update_scroll()
	camera_2d.reset_smoothing()
	skip_glide()

# The grid can arrive after the level loads: move to your slot
func _on_grid_changed() -> void:
	if not RaceManager.can_move():
		respawn()

# Power-up effects everyone sees: shield bubble, star colors, turbo flames,
# the lightning's little storm cloud, and stars spinning after a slip
func _draw_effects() -> void:
	var id = name.to_int()
	var t = Time.get_ticks_msec() / 1000.0
	var tint = Color.WHITE
	if RaceManager.has_effect(id, "star"):
		tint = Color.from_hsv(fposmod(t * 2.0, 1.0), 0.5, 1.0)
	elif RaceManager.has_effect(id, "slow"):
		tint = Color(0.6, 0.7, 1.0)
	if _safe_left > 0.0 and int(_safe_left * 12) % 2 == 0:
		tint.a = 0.35
	animated_sprite_2d.modulate = tint
	if RaceManager.has_effect(id, "shield"):
		Nes.stamp(self, "bubble", Nes.frame(3, 8.0), Vector2(0, 7))
	if RaceManager.has_effect(id, "wings"):
		for side in [-1.0, 1.0]:
			Nes.stamp(self, "wing", 0 if side < 0 else 1, Vector2(side * 10, -8 - Nes.frame(2, 9.0) * 2))
	if RaceManager.has_effect(id, "turbo"):
		var back = -signf(animated_sprite_2d.scale.x)
		for i in 3:
			var length = 6.0 + roundf(fposmod(t * 30.0 + i * 3.0, 6.0))
			draw_rect(Rect2(back * 7 - (length if back < 0 else 0.0), -5 - i * 4, length, 2),
				[Color("#f8b800"), Color("#fc7820"), Color("#f83800")][i])
	if RaceManager.has_effect(id, "slow"):
		Nes.stamp(self, "storm", 1 if fposmod(t, 0.5) < 0.15 else 0, Vector2(0, -26))
	if _stun_left > 0.0:
		for i in 3:
			var a = t * 8.0 + i * TAU / 3.0
			Nes.stamp(self, "stun", 0, Vector2(cos(a) * 9, -26 + sin(a) * 3).round())
