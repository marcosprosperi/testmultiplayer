class_name BalloonFlight extends RefCounted

## How a racer moves in the balloon levels: two balloons hold you up a little,
## each flap pushes you up and to the side, and nothing stops you at once.
## Dropping on somebody's balloons pops one; without any you're out for a
## moment. Standing still on the ground blows one up again.

const FULL := 2
const GRAVITY := 250.0
const MAX_FALL := 135.0
const MAX_RISE := 145.0
const FLAP := 88.0
## Holding the key flaps by itself, a bit slower than a good player
const HOLD_EVERY := 0.24
const MAX_SPEED := 135.0
const AIR_ACCEL := 170.0
const AIR_DRAG := 18.0
const FLAP_PUSH := 24.0
const WALK_SPEED := 115.0
const WALK_ACCEL := 700.0
const WALL_BOUNCE := 0.75
const STOMP := -125.0
const SAFE_TIME := 1.6
const PUMP_TIME := 1.4

var player: Player
var _hold_left := 0.0
var _flap_shown := 0.0
var _bump_left := 0.0
var _still := 0.0
# Asked the server for these already: index -> true
var _asked := {}
# Bots
var _target := -1           # floater
var _rival: Player = null
var _think_left := 0.0
var _flap_left := 0.0

func _init(who: Player) -> void:
	player = who

func reset() -> void:
	player.balloons = FULL
	_hold_left = 0.0
	_still = 0.0
	_target = -1
	_rival = null
	_asked.clear()

func update(delta: float) -> void:
	var arena := RaceManager.arena() as BalloonArena
	var id := player.name.to_int()
	player._safe_left = maxf(player._safe_left - delta, 0.0)
	_bump_left = maxf(_bump_left - delta, 0.0)
	_flap_shown = maxf(_flap_shown - delta, 0.0)
	var sprite := player.animated_sprite_2d
	if RaceManager.has_finished(id):
		# Time's up: everybody stays where they are
		player.velocity = Vector2.ZERO
		return
	var way := 0.0
	var flap := false
	if RaceManager.can_move():
		if player.brain:
			var plan := _bot(arena, delta)
			way = plan.way
			flap = plan.flap
		elif not Settings.menu_open:
			way = signf(Input.get_axis("left", "right"))
			_hold_left -= delta
			if Input.is_action_just_pressed("jump") or (Input.is_action_pressed("jump") and _hold_left <= 0.0):
				flap = true
				_hold_left = HOLD_EVERY

	var grounded := player.is_on_floor()
	var velocity := player.velocity
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	if grounded:
		velocity.x = move_toward(velocity.x, way * WALK_SPEED, WALK_ACCEL * delta)
	elif way != 0.0:
		velocity.x = move_toward(velocity.x, way * MAX_SPEED, AIR_ACCEL * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, AIR_DRAG * delta)
	if flap:
		# With a single balloon each flap does less
		velocity.y = maxf(minf(velocity.y, 40.0) - FLAP * (1.0 if player.balloons >= FULL else 0.8), -MAX_RISE)
		velocity.x = clampf(velocity.x + way * FLAP_PUSH, -MAX_SPEED, MAX_SPEED)
		_flap_shown = 0.14
		if player.is_local():
			Sfx.play("flap", -10.0)
	if way != 0.0:
		sprite.scale.x = way

	var before := velocity
	player.velocity = velocity
	player.move_and_slide()
	if player.is_on_wall() and absf(before.x) > 20.0:
		player.velocity.x = -before.x * WALL_BOUNCE
	if player.is_on_ceiling():
		player.velocity.y = absf(before.y) * 0.6
	# The balloons don't fit under the board
	if player.global_position.y < BalloonArena.TOP + 36.0 and player.velocity.y < 0.0:
		player.global_position.y = BalloonArena.TOP + 36.0
		player.velocity.y = absf(player.velocity.y) * 0.6
	# Off one side, back on the other
	var span := BalloonArena.WIDTH + BalloonArena.MARGIN * 2.0
	var x := fposmod(player.global_position.x + BalloonArena.MARGIN, span) - BalloonArena.MARGIN
	if absf(x - player.global_position.x) > 1.0:
		player.global_position.x = x
		player.skip_glide()

	if player.is_on_floor():
		sprite.play("run" if absf(player.velocity.x) > 10.0 else "idle")
	else:
		sprite.play("jump")
	if not RaceManager.can_move():
		return
	_pump(delta)
	_touch_floaters(arena, id)
	_touch_rivals(arena, id)
	if player._safe_left <= 0.0:
		for at in arena.dangers_at(RaceManager.race_time()):
			if absf(at.x - player.global_position.x) < 11.0 and at.y > player.global_position.y - 36.0 \
					and at.y < player.global_position.y + 5.0:
				player.die(true)
				return

# Standing still on the ground gets you a lost balloon back
func _pump(delta: float) -> void:
	if not player.is_on_floor() or absf(player.velocity.x) > 5.0 or player.balloons >= FULL:
		_still = 0.0
		return
	_still += delta
	if _still >= PUMP_TIME:
		_still = 0.0
		player.balloons += 1
		if player.is_local():
			Sfx.play("item_box", -8.0)

func _touch_floaters(arena: BalloonArena, id: int) -> void:
	var t := RaceManager.race_time()
	var me := player.global_position
	for i in arena.floaters.size():
		var foot := arena.floater_at(i, t)
		if foot == Vector2.INF or _asked.has(i) or not arena.can_take(i, t):
			continue
		var kind: String = arena.floaters[i].kind
		var middle := arena.middle_of(kind, foot)
		if kind != "hen":
			if absf(middle.x - me.x) < 15.0 and middle.y > me.y - 44.0 and middle.y < me.y + 6.0:
				_asked[i] = true
				arena.take(i, id)
			continue
		# A hen: from above you pop her balloon, any other way she pops yours
		if absf(foot.x - me.x) < 15.0 and me.y > middle.y - 14.0 and me.y < middle.y + 9.0:
			_asked[i] = true
			arena.take(i, id)
			player.velocity.y = STOMP
		elif absf(foot.x - me.x) < 13.0 and foot.y > me.y - 34.0 and me.y > foot.y - 24.0:
			player.velocity.x = signf(me.x - foot.x) * 110.0
			lose_balloon(arena, 0)

func _touch_rivals(arena: BalloonArena, id: int) -> void:
	var me := player.global_position
	for other in player.get_tree().get_nodes_in_group("player"):
		if other == player or not other.animated_sprite_2d.visible or RaceManager.has_finished(other.name.to_int()):
			continue
		var gap: Vector2 = other.global_position - me
		if absf(gap.x) > 15.0 or absf(gap.y) > 38.0:
			continue
		if gap.y > 15.0:
			# My feet are on their balloons. The one on top decides (the other
			# screen sees me a bit late, when I've already bounced). Just
			# standing there doesn't count
			if not player.is_on_floor() and _bump_left <= 0.0:
				_bump_left = 0.25
				player.velocity.y = STOMP
				arena.land_on(other, id)
		elif gap.y < -15.0:
			# Their feet on mine: no going up through them
			if player.velocity.y < 0.0:
				player.velocity.y = 20.0
		elif _bump_left <= 0.0:
			_bump_left = 0.25
			player.velocity.x = (-signf(gap.x) if gap.x != 0.0 else signf(id - other.name.to_int())) * 105.0

## `by`: who popped it (0: nobody who scores)
func lose_balloon(arena: BalloonArena, by: int) -> void:
	if player._safe_left > 0.0 or player._dying:
		return
	player._safe_left = SAFE_TIME
	player.balloons -= 1
	arena.report_pop(player.name.to_int(), by)
	if player.balloons <= 0:
		player.die(true)

## Arms up to fall slowly, down with each flap, legs along with the way you go
func pose() -> String:
	if player.is_on_floor():
		return "pump_up" if _still > 0.0 and int(_still * 8.0) % 2 == 0 else ("pump_down" if _still > 0.0 else "")
	if _flap_shown > 0.0:
		return "flap_down"
	return "fall" if player.velocity.y > 95.0 else "flap_up"

func draw() -> void:
	if not player.animated_sprite_2d.visible:
		return
	var tint := PlayersManager.color_of(player.name.to_int())
	var bob := roundf(sin(Time.get_ticks_msec() / 260.0 + player.get_index()))
	var spots = {1: [0], 2: [-6, 6]}.get(player.balloons, [])
	for x in spots:
		Nes.stamp(player, "globe", 0, Vector2(x, -17 + (bob if x > 0 else -bob if x < 0 else 0.0)), x < 0, Vector2.ONE, null, tint)
	# Blowing up a new one
	if _still > 0.0:
		var size := 0.3 + 0.6 * _still / PUMP_TIME
		Nes.stamp(player, "globe", 0, Vector2(7, -17), false, Vector2(size, size), null, tint)
	if _flap_shown > 0.0:
		for side in [-1.0, 1.0]:
			player.draw_rect(Rect2(side * 11 - 1, -8, 2, 2), Color.WHITE)
			player.draw_rect(Rect2(side * 13 - 1, -5, 2, 2), Color.WHITE)

# --- Bots ------------------------------------------------------------------------

# Shortest way round, going off the sides too
func _across(from: float, to: float) -> float:
	var span := BalloonArena.WIDTH + BalloonArena.MARGIN * 2.0
	return wrapf(to - from, -span / 2.0, span / 2.0)

func _bot(arena: BalloonArena, delta: float) -> Dictionary:
	var t := RaceManager.race_time()
	var me := player.global_position
	var skill := player.brain.skill
	_flap_left -= delta
	_think_left -= delta
	if _think_left <= 0.0 or (_target >= 0 and arena.floater_at(_target, t) == Vector2.INF):
		_think_left = randf_range(0.7, 1.3)
		_choose(arena, t)
	# A lost balloon is worth stopping for
	if player.balloons < FULL and player.is_on_floor() and player._safe_left <= 0.3:
		return {"way": 0.0, "flap": false}

	var goal := Vector2(BalloonArena.WIDTH / 2.0, 150)
	if is_instance_valid(_rival) and _rival.animated_sprite_2d.visible:
		goal = _rival.global_position + Vector2(0, -34)
	elif _target >= 0:
		var foot := arena.floater_at(_target, t + 0.5)
		if foot != Vector2.INF:
			var hen: bool = arena.floaters[_target].kind == "hen"
			goal = arena.middle_of("hen" if hen else "red", foot) + Vector2(0, -8 if hen else 20)
	var dx := _across(me.x, goal.x)
	var height := clampf(goal.y, BalloonArena.TOP + 42.0, BalloonArena.WATER_Y - 32.0)

	# Something in between, above or below: around its nearest end
	var step := -1 if height < me.y else 1
	var y := me.y + (-40.0 if step < 0 else 6.0)
	while (y - height) * step < (0.0 if step > 0 else 36.0) and absf(dx) < 60.0:
		if arena.solid_at(Vector2(me.x - 6, y)) or arena.solid_at(Vector2(me.x + 6, y)):
			var left := me.x
			var right := me.x
			while arena.solid_at(Vector2(left, y)) or arena.solid_at(Vector2(left + 6, y)):
				left -= 8.0
			while arena.solid_at(Vector2(right, y)) or arena.solid_at(Vector2(right - 6, y)):
				right += 8.0
			dx = (left - 12.0 - me.x) if me.x - left + absf(goal.x - left) < right - me.x + absf(goal.x - right) else (right + 12.0 - me.x)
			if step < 0:
				height = me.y       # not into it: slide along first
			break
		y += 8.0 * step

	# Sparks, fish, hens and fire coming this way
	var dodge := 0.0
	var threats := arena.dangers_at(t + 0.35)
	for enemy in player.get_tree().get_nodes_in_group("enemy"):
		if enemy.harmful_at(t + 0.35):
			threats.append(enemy.global_position_at(t + 0.35))
	for i in arena.floaters.size():
		if arena.floaters[i].kind == "hen":
			var foot := arena.floater_at(i, t + 0.35)
			if foot != Vector2.INF and me.y > foot.y - 30.0:
				threats.append(foot + Vector2(0, -8))
	for at in threats:
		var away := me + Vector2(0, -14) - at
		if absf(away.x) < 34.0 * skill and absf(away.y) < 46.0 * skill:
			dodge += signf(away.x) if away.x != 0.0 else 1.0
			height = me.y - 30.0 if away.y < 0.0 else me.y + 30.0
	var way := signf(dodge) if dodge != 0.0 else (signf(dx) if absf(dx) > 5.0 else 0.0)
	# Slow down in time
	if dodge == 0.0 and absf(dx) < absf(player.velocity.x) * 0.35 and player.velocity.x * dx > 0.0:
		way = 0.0 if absf(dx) > 12.0 else -signf(player.velocity.x)

	# Flap to get to that height and stay there
	var climb := clampf((height - me.y) * 2.2, -110.0, 90.0)
	var wants := player.velocity.y > climb + 24.0
	# Never too close to the water
	if me.y > BalloonArena.WATER_Y - 34.0 and player.velocity.y > -40.0 and not player.is_on_floor():
		wants = true
	if player.is_on_floor():
		wants = height < me.y - 12.0 or (absf(dx) > 24.0 and not arena.solid_at(me + Vector2(way * 16.0, 8)))
	var flap := wants and _flap_left <= 0.0
	if flap:
		_flap_left = randf_range(0.14, 0.2) / skill
	return {"way": way, "flap": flap}

# The closest balloon for what it's worth; now and then, a rival below instead
func _choose(arena: BalloonArena, t: float) -> void:
	var me := player.global_position
	var best := INF
	_target = -1
	_rival = null
	for i in arena.floaters.size():
		var foot := arena.floater_at(i, t + 0.6)
		if foot == Vector2.INF or _asked.has(i):
			continue
		var kind: String = arena.floaters[i].kind
		if foot.x < 0.0 or foot.x > BalloonArena.WIDTH or (kind == "hen" and me.y > foot.y - 40.0):
			continue
		var cost := Vector2(_across(me.x, foot.x), (foot.y - me.y) * 1.3).length() / sqrt(float(BalloonArena.POINTS[kind]))
		# Not all of them after the same one
		cost *= randf_range(0.7, 1.5)
		if cost < best:
			best = cost
			_target = i
	if randf() < 0.22:
		for other in player.get_tree().get_nodes_in_group("player"):
			var gap: Vector2 = other.global_position - me
			if other != player and gap.y > 20.0 and gap.length() < 90.0 and other.animated_sprite_2d.visible:
				_rival = other
