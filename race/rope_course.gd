extends Level

@export var tower := false
const FLOOR_HEIGHT := 192.0
const TOWER_REACH := 380.0
const REACH := 222.0
const SWING_SPEED := 254.0
const MIN_LENGTH := 42.0
const LAUNCH_LENGTH := 104.0
const REEL_SPEED := 108.0
const TAKE_UP_SPEED := 190.0
const DRIVE := 415.0

func _ready() -> void:
	# Crossing a flag in midair counts. Give this course its own shapes so
	# the shared FinishLine scene keeps its normal height elsewhere.
	_extend_gate($FinishLine)
	for child in $Hazards.get_children():
		if child is Checkpoint:
			_extend_gate(child)
	super()
	var sign_board := Node2D.new()
	add_child(sign_board)
	sign_board.draw.connect(_draw_sign.bind(sign_board))
	Settings.changed.connect(sign_board.queue_redraw)

func _extend_gate(gate: Area2D) -> void:
	var sensor: CollisionShape2D = gate.get_node("CollisionShape2D")
	var rect := RectangleShape2D.new()
	rect.size = Vector2(sensor.shape.size.x, 176 if tower else 160)
	sensor.shape = rect
	sensor.position.y = -rect.size.y / 2

func _draw_sign(canvas: Node2D) -> void:
	var lines := ["%s   Enganchar / soltar" % Settings.key_name("jump"),
		"%s %s   Impulso     %s %s   Largo" % [Settings.key_name("left"), Settings.key_name("right"),
		Settings.key_name("up"), Settings.key_name("down")]]
	for i in lines.size():
		var at := Vector2(22, 554 + 18 * i)
		canvas.draw_string_outline(ThemeDB.fallback_font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("211938"))
		canvas.draw_string(ThemeDB.fallback_font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	if tower:
		_draw_tower_markers(canvas)

func _draw_tower_markers(canvas: Node2D) -> void:
	var ink := Color("1b1635")
	var mint := Color("6effdb")
	var route: Curve2D = $Course.curve
	for i in range(1, route.point_count - 1, 2):
		var foot := route.get_point_position(i)
		var top := route.get_point_position(i + 1)
		var side := signf(route.get_point_position(i + 2).x - top.x)
		var story := 2 + (i >> 1)
		for j in 3:
			var center := foot + Vector2(-side * 46, -j * 25 - 30)
			var arrow := PackedVector2Array([center + Vector2(-9, 6), center + Vector2(0, -3), center + Vector2(9, 6)])
			canvas.draw_polyline(arrow, ink, 7)
			canvas.draw_polyline(arrow, mint, 3)
		var label := "PISO %d" % story
		var pos := top + Vector2(-24, -52)
		canvas.draw_string_outline(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, ink)
		canvas.draw_string(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		var tip := top + Vector2(side * 46, -56)
		var turn := PackedVector2Array([tip + Vector2(-side * 7, -7), tip, tip + Vector2(-side * 7, 7)])
		canvas.draw_polyline(turn, ink, 7)
		canvas.draw_polyline(turn, mint, 3)

func bot_direction(player: Player) -> float:
	if not tower:
		return 1.0
	var story := floori(($Spawn.position.y + 3.0 - player.global_position.y) / FLOOR_HEIGHT)
	return 1.0 if story % 2 == 0 else -1.0

func _shaft(hand: Vector2) -> Vector2:
	var ray := PhysicsRayQueryParameters2D.create(hand, hand + Vector2.UP * TOWER_REACH, 512)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hand.y - hit.position.y > 178:
		return hit.position
	return Vector2.ZERO

# A steeper ray covers the blind spot where the ceiling steps down.
# Never aim through terrain. The reticle uses exactly the shot result.
func target(player: Player, direction: float, tilt: float) -> Vector2:
	var hand := player.global_position + Player.ROPE_HAND
	if tower:
		var above := _shaft(hand)
		if above != Vector2.ZERO:
			return above
	var facing := signf(direction) if direction else signf(player.animated_sprite_2d.scale.x)
	var slope := 0.68 + tilt * 0.39
	var space := get_world_2d().direct_space_state
	for angle in [slope, slope * 0.62, slope * 0.26]:
		var aim := Vector2(facing * angle, -1).normalized()
		var ray := PhysicsRayQueryParameters2D.create(hand, hand + aim * REACH, player.collision_mask)
		var hit := space.intersect_ray(ray)
		if not hit.is_empty() and hit.normal.y > 0.5 and hand.distance_to(hit.position) > 18:
			return hit.position
	return Vector2.ZERO

func swing(player: Player, direction: float, delta: float) -> bool:
	var hand := player.global_position + Player.ROPE_HAND
	var attached := player.rope_anchor != Vector2.ZERO
	var tap := not Settings.menu_open and Input.is_action_just_pressed("jump")
	var reel := 0.0 if Settings.menu_open else Input.get_axis("up", "down")
	var pace := SWING_SPEED
	if player.brain:
		pace *= player.brain.skill
		reel = 0
		if attached:
			tap = (hand.x - player.rope_anchor.x) * direction > 38
			if tower and hand.y - player.rope_anchor.y > 168:
				tap = false
		else:
			tap = player.is_on_floor() or player.velocity.y > 60
	if not attached:
		player.rope_target = target(player, direction, reel)
		if not tap or player.rope_target == Vector2.ZERO:
			return false
		player.rope_anchor = player.rope_target
		player.rope_length = maxf(78.0, hand.distance_to(player.rope_anchor))
		# Take up long casts progressively. A short cast never pushes the player away.
		player.rope_goal = minf(player.rope_length, LAUNCH_LENGTH)
		if player.is_local():
			Sfx.play("click", -6.0)
			Fx.spawn(Fx.SPARKLE, player.rope_anchor, Color("59ffdf"))
	elif tap:
		player.rope_anchor = Vector2.ZERO
		return false
	elif reel:
		# Manual input takes over immediately, including during take-up.
		player.rope_goal = clampf(player.rope_length + reel * REEL_SPEED * delta, MIN_LENGTH, TOWER_REACH if tower else REACH)

	player.rope_length = move_toward(player.rope_length, player.rope_goal, TAKE_UP_SPEED * delta)
	_constrain(player, hand - player.rope_anchor, direction, pace, delta)
	return true

func _constrain(player: Player, offset: Vector2, direction: float, pace: float, delta: float) -> void:
	var radius := offset.length()
	if (offset + player.velocity * delta).length() < player.rope_length:
		# Until the line takes the load, the player is in free flight.
		return
	var radial := offset.normalized()
	var tangent := Vector2(radial.y, -radial.x)
	var along := player.velocity.dot(tangent)
	# Input pumps the swing near the bottom. Gravity slows the ascent.
	var drive := direction * DRIVE * maxf(radial.y, 0)
	if along * drive > 0:
		drive *= clampf((pace - absf(along)) / 60.0, 0, 1)
	along = clampf(along + drive * delta, -pace, pace)

	# Integrate an arc instead of progressively losing speed to a straight
	# tangent step. Bound correction after a collision blocks the reel.
	var length := maxf(player.rope_length, radius - TAKE_UP_SPEED * delta)
	var turn := -along * delta / maxf(1.0, (radius + length) * 0.5)
	var next := radial.rotated(turn)
	player.velocity = (next * length - offset) / delta
	player.rope_exit_velocity = tangent.rotated(turn) * along + next * ((length - radius) / delta)
	player.rope_taut = true
