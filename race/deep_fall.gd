class_name DeepFall extends Level

## Everybody falls down a very deep shaft at once. Steer between the traps:
## each one you hit throws you back up a little, so whoever hits the fewest
## gets to the bottom first. Down dives (faster, less time to dodge), up brakes.
##
## The traps are worked out from the same seed on every screen, and the ones
## that move follow the race clock.

const LEFT := 80.0
const RIGHT := 400.0
const FALL := 172.0
const DIVE := 222.0
const BRAKE := 118.0
const FALL_ACCEL := 430.0
const STEER := 185.0
const STEER_ACCEL := 1100.0
const KNOCK := -190.0
const SAFE := 0.75
const LEDGE := 14.0         # how thick ledges are
const BEAM_CYCLE := 2.2
const BEAM_ON := 1.15

@export var start_y := 640.0
@export var depth := 8000.0
@export var schedule_seed := 1

# From top to bottom: {kind, y, ...}
# "ledges": [[from x, to x], ...] with spikes on top; "saw": x, travel, period;
# "beam": phase; "bat": side, speed, phase
var traps: Array = []
var _wall: Node2D
var _art: Node2D
var _streaks := 0.0
var _mistakes := {}

func _ready() -> void:
	_plan()
	_wall = Node2D.new()
	_wall.z_index = -5
	_wall.draw.connect(_draw_wall)
	add_child(_wall)
	_art = Node2D.new()
	_art.draw.connect(_draw_traps)
	add_child(_art)
	super()

func limit_camera(camera: Camera2D) -> void:
	super(camera)
	camera.limit_left = 0
	camera.limit_right = 480
	camera.limit_bottom = int(start_y + depth) + 40

func help_text() -> String:
	return "Esquivá las trampas  ·  %s: caer más rápido  ·  %s: frenar" % [Settings.key_name("down"), Settings.key_name("up")]

func measure(player: Node2D) -> float:
	return clampf((player.global_position.y - start_y) / depth, 0.0, 1.0)

func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = schedule_seed
	var y := start_y + 330.0
	var last := ""
	while y < start_y + depth - 260.0:
		var part := (y - start_y) / depth
		var kinds := ["side", "middle", "side"]
		if part > 0.12: kinds.append_array(["saw", "gate"])
		if part > 0.3: kinds.append_array(["beam", "bat"])
		if part > 0.55: kinds.append_array(["gate", "saws", "bat"])
		var kind: String = kinds[rng.randi() % kinds.size()]
		while kind == last:
			kind = kinds[rng.randi() % kinds.size()]
		last = kind
		var middle := rng.randf_range(LEFT + 90, RIGHT - 90)
		match kind:
			"side":
				var wide := rng.randf_range(130, 190) + part * 40.0
				var left := rng.randf() < 0.5
				traps.append({"kind": "ledges", "y": y, "spans": [[LEFT, LEFT + wide] if left else [RIGHT - wide, RIGHT]]})
			"middle":
				var half := rng.randf_range(50, 80) + part * 20.0
				traps.append({"kind": "ledges", "y": y, "spans": [[middle - half, middle + half]]})
			"gate":
				var hole := 56.0 - part * 10.0
				traps.append({"kind": "ledges", "y": y, "spans": [[LEFT, middle - hole], [middle + hole, RIGHT]]})
			"saw":
				traps.append({"kind": "saw", "y": y, "x": LEFT + 30, "travel": RIGHT - LEFT - 60, "period": 3.2 - part, "phase": rng.randf()})
			"saws":
				for i in 2:
					traps.append({"kind": "saw", "y": y + i * 60.0, "x": LEFT + 30 + i * 150.0, "travel": 110.0, "period": 2.4, "phase": rng.randf()})
				y += 60.0
			"beam":
				traps.append({"kind": "beam", "y": y, "phase": rng.randf() * BEAM_CYCLE})
			"bat":
				for i in 3:
					traps.append({"kind": "bat", "y": y + i * 26.0, "side": -1 if i % 2 else 1, "speed": 95.0 + i * 12.0, "phase": rng.randf() * 4.0})
				y += 52.0
		y += rng.randf_range(185, 235) - part * 45.0

func saw_x(trap: Dictionary, t: float) -> float:
	return trap.x + trap.travel * (0.5 - 0.5 * cos(TAU * (t / trap.period + trap.phase)))

func bat_x(trap: Dictionary, t: float) -> float:
	var span := RIGHT - LEFT + 40.0
	var along := fposmod((t + trap.phase) * trap.speed, span) - 20.0
	return LEFT + along if trap.side > 0 else RIGHT - along

func beam_on(trap: Dictionary, t: float) -> bool:
	return fposmod(t + trap.phase, BEAM_CYCLE) < BEAM_ON

# Whether someone with the feet at `me` touches it
func _touches(trap: Dictionary, me: Vector2, t: float) -> bool:
	match trap.kind:
		"ledges":
			if me.y < trap.y - 5.0 or me.y - 14.0 > trap.y + LEDGE:
				return false
			for span in trap.spans:
				if me.x + 5.0 > span[0] and me.x - 5.0 < span[1]:
					return true
		"saw":
			return Vector2(saw_x(trap, t), trap.y).distance_to(me + Vector2(0, -8)) < 19.0
		"beam":
			return beam_on(trap, t) and me.y > trap.y - 2.0 and me.y - 14.0 < trap.y + 4.0
		"bat":
			return absf(bat_x(trap, t) - me.x) < 12.0 and me.y > trap.y - 8.0 and me.y - 16.0 < trap.y
	return false

func drive(player: Player, delta: float) -> bool:
	var id := player.name.to_int()
	var at := player.global_position
	var bottom := start_y + depth
	player._safe_left = maxf(player._safe_left - delta, 0.0)
	player._stun_left = maxf(player._stun_left - delta, 0.0)
	player.animated_sprite_2d.play("jump")
	if not RaceManager.can_move() and RaceManager.state != RaceManager.State.RACING or RaceManager.has_finished(id) or at.y >= bottom:
		player.velocity = Vector2.ZERO
		player.animated_sprite_2d.play("idle")
		return true
	var way := 0.0
	var pace := 0.0
	if player.brain:
		var plan := _bot(player)
		way = plan.x
		pace = plan.y
	elif not Settings.menu_open:
		way = signf(Input.get_axis("left", "right"))
		pace = signf(Input.get_axis("up", "down"))
	if player._stun_left > 0.0:
		way *= 0.4
	var speed := DIVE if pace > 0.0 else (BRAKE if pace < 0.0 else FALL)
	var v := player.velocity
	v.x = move_toward(v.x, way * STEER, STEER_ACCEL * delta)
	v.y = move_toward(v.y, speed, FALL_ACCEL * delta)
	if way != 0.0:
		player.animated_sprite_2d.scale.x = way
	at += v * delta
	if at.x < LEFT + 8.0 or at.x > RIGHT - 8.0:
		at.x = clampf(at.x, LEFT + 8.0, RIGHT - 8.0)
		v.x = 0.0
	player.toy = Vector2(pace, 0)
	if at.y >= bottom:
		at.y = bottom
		v = Vector2.ZERO
		player.global_position = at
		player.velocity = v
		reach_the_end(player)
		return true
	player.velocity = v
	player.global_position = at
	if player._safe_left <= 0.0:
		var t := RaceManager.race_time()
		for trap in traps:
			if trap.y < at.y - 60.0:
				continue
			if trap.y > at.y + 40.0:
				break
			if _touches(trap, at, t):
				player.velocity = Vector2(v.x * -0.4, KNOCK)
				player._safe_left = SAFE
				player._stun_left = 0.35
				player._show_stun.rpc()
				player._show_fx.rpc(Fx.STOMP, at + Vector2(0, -8))
				if player.is_local():
					Sfx.play("slam", -2.0)
				break
	return true

func pose_of(player: Player) -> String:
	if not RaceManager.can_move() or player.global_position.y >= start_y + depth:
		return ""
	if player.toy.x > 0.0:
		return "dive"
	if player.toy.x < 0.0:
		return "flap_up"
	return "fall" if int(Time.get_ticks_msec() / 130.0) % 2 == 0 else "float"

# (nobody loses here)
func respawn_spot(player: Player) -> Vector2:
	return player.global_position

# --- Bots ------------------------------------------------------------------------

func _bot(player: Player) -> Vector2:
	var me := player.global_position
	var t := RaceManager.race_time()
	var skill: float = player.brain.skill
	var seen := 0
	var pace := 0.0
	for i in traps.size():
		var trap: Dictionary = traps[i]
		if trap.y < me.y - 20.0:
			continue
		if trap.y > me.y + 250.0 * skill:
			break
		# Now and then they see one too late
		var slip: float = _mistakes.get_or_add([player.name, i], randf())
		if slip < 0.34 - 0.2 * skill and trap.y > me.y + 45.0:
			continue
		seen += 1
		var when := t + maxf(trap.y - me.y, 0.0) / maxf(player.velocity.y, 90.0)
		match trap.kind:
			"beam":
				if beam_on(trap, when) or beam_on(trap, when + 0.12):
					pace = -1.0 if not beam_on(trap, when + 0.5) else 1.0
				continue
			"ledges":
				var blocked: bool = trap.spans.any(func(s): return me.x + 9.0 > s[0] and me.x - 9.0 < s[1])
				if not blocked:
					continue
				var best := INF
				var goal := me.x
				var edges := [LEFT + 12.0, RIGHT - 12.0]
				for s in trap.spans:
					edges.append_array([s[0] - 16.0, s[1] + 16.0])
				for x in edges:
					if x > LEFT + 9.0 and x < RIGHT - 9.0 and not trap.spans.any(func(s): return x + 9.0 > s[0] and x - 9.0 < s[1]) and absf(x - me.x) < best:
						best = absf(x - me.x)
						goal = x
				if best / STEER > (trap.y - me.y) / FALL:
					pace = -1.0
				return Vector2(signf(goal - me.x), pace)
			_:
				var x := saw_x(trap, when) if trap.kind == "saw" else bat_x(trap, when)
				if absf(x - me.x) < 30.0:
					var side := signf(me.x - x) if me.x != x else 1.0
					if (me.x < LEFT + 40.0 and side < 0.0) or (me.x > RIGHT - 40.0 and side > 0.0):
						side = -side
					return Vector2(side, pace)
	return Vector2(0, pace if pace != 0.0 else (1.0 if seen == 0 and skill > 0.8 else 0.0))

# --- Drawing ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_streaks += delta
	_wall.queue_redraw()
	_art.queue_redraw()

func _view() -> Rect2:
	var camera := get_viewport().get_camera_2d()
	var middle := camera.get_screen_center_position() if camera else Vector2(240, start_y)
	return Rect2(middle - Vector2(240, 135), Vector2(480, 270))

# The far wall goes by slower than the shaft, twice
func _draw_wall() -> void:
	var view := _view()
	_wall.draw_rect(view.grow(8), Color("#100c1c"))
	for layer in [["cave_wall", 0.45, 0.0], ["cave_far", 0.25, 60.0]]:
		var art := Nes.sheet_of(layer[0])
		var tall := art.get_height() + (0.0 if layer[0] == "cave_wall" else 90.0)
		var shift := fposmod(view.position.y * layer[1] + layer[2], tall)
		var y := view.position.y - tall + shift
		while y < view.end.y:
			_wall.draw_texture(art, Vector2(0, roundf(y)))
			y += tall
	# Air rushing by
	for i in 14:
		var x := LEFT + 14 + fposmod(i * 83.0, RIGHT - LEFT - 28)
		var y := view.end.y - fposmod(_streaks * (330.0 + i * 23.0) + i * 57.0, 330.0)
		_wall.draw_rect(Rect2(x, y, 1, 22), Color(1, 1, 1, 0.16))

func _draw_traps() -> void:
	var view := _view().grow(30)
	var t := RaceManager.race_time()
	var stone := Nes.sheet_of("iceblock")
	# The sides of the shaft
	var row := floorf(view.position.y / 16.0)
	while row * 16.0 < view.end.y:
		for side in [0, 1]:
			for i in 5:
				var x := LEFT - 16.0 * (i + 1) if side == 0 else RIGHT + 16.0 * i
				_art.draw_texture_rect_region(stone, Rect2(x, row * 16.0, 16, 16), Rect2(16, 0, 16, 16),
					Color(0.62, 0.55, 0.85) if i == 0 else Color(0.36, 0.32, 0.55))
		row += 1.0
	for trap in traps:
		if trap.y < view.position.y or trap.y > view.end.y:
			continue
		match trap.kind:
			"ledges":
				for span in trap.spans:
					_art.draw_rect(Rect2(span[0], trap.y, span[1] - span[0], LEDGE), Color.BLACK)
					_art.draw_rect(Rect2(span[0] + 1, trap.y + 1, span[1] - span[0] - 2, LEDGE - 2), Color("#e45c10"))
					_art.draw_rect(Rect2(span[0] + 1, trap.y + 1, span[1] - span[0] - 2, 2), Color("#fcb068"))
					_art.draw_rect(Rect2(span[0] + 1, trap.y + LEDGE - 4, span[1] - span[0] - 2, 3), Color("#883400"))
					var x: float = span[0] + 8.0
					while x < span[1]:
						Nes.stamp(_art, "spikes", 0, Vector2(minf(x, span[1] - 8.0), trap.y + 1).round())
						x += 16.0
			"saw":
				_art.draw_line(Vector2(trap.x, trap.y), Vector2(trap.x + trap.travel, trap.y), Color("#7c7c8c"), 2.0)
				Nes.stamp(_art, "saw", Nes.frame(3, 14.0), Vector2(saw_x(trap, t), trap.y + Nes.sheet_of("saw").get_height() / 2.0).round())
			"beam":
				for x in [LEFT + 4.0, RIGHT - 4.0]:
					_art.draw_rect(Rect2(x - 5, trap.y - 6, 10, 14), Color.BLACK)
					_art.draw_rect(Rect2(x - 3, trap.y - 4, 6, 10), Color("#f8b800"))
				if beam_on(trap, t):
					for pen in [[7.0, Color("#0058f8")], [4.0, Color("#3cbcfc")], [1.5, Color.WHITE]]:
						var line := PackedVector2Array()
						for i in 17:
							line.append(Vector2(lerpf(LEFT + 8, RIGHT - 8, i / 16.0), trap.y + 1 + (((i * 7 + int(t * 20.0)) % 5) - 2) * 2.0))
						_art.draw_polyline(line, pen[1], pen[0])
				elif fposmod(t + trap.phase, BEAM_CYCLE) > BEAM_CYCLE - 0.45 and int(t * 16.0) % 2 == 0:
					_art.draw_line(Vector2(LEFT + 8, trap.y + 1), Vector2(RIGHT - 8, trap.y + 1), Color("#3cbcfc"), 1.0)
			"bat":
				Nes.stamp(_art, "bat", Nes.frame(2, 8.0), Vector2(bat_x(trap, t), trap.y).round(), trap.side < 0)
	# The trapdoor everybody stands on until it opens
	if start_y > view.position.y and start_y < view.end.y + 40.0:
		var open := clampf(t * 5.0, 0.0, 1.0)
		if open < 1.0:
			var half := (RIGHT - LEFT) / 2.0 * (1.0 - open)
			for x in [LEFT, RIGHT - half]:
				_art.draw_rect(Rect2(x, start_y, half, 10), Color.BLACK)
				_art.draw_rect(Rect2(x + 1, start_y + 1, maxf(half - 2, 0), 8), Color("#f8b800"))
				var k: float = x + 6
				while k < x + half - 8:
					_art.draw_rect(Rect2(k, start_y + 1, 6, 8), Color.BLACK)
					k += 14.0
	var bottom := start_y + depth
	if bottom < view.end.y + 40.0:
		var x := LEFT
		while x < RIGHT:
			_art.draw_texture_rect_region(Nes.sheet_of("tiles_day"), Rect2(x, bottom, 16, 16), Rect2(16, 0, 16, 16))
			_art.draw_texture_rect_region(Nes.sheet_of("tiles_day"), Rect2(x, bottom + 16, 16, 16), Rect2(16, 16, 16, 16))
			_art.draw_texture_rect_region(Nes.sheet_of("tiles_day"), Rect2(x, bottom + 32, 16, 16), Rect2(16, 16, 16, 16))
			x += 16.0
		for flag_x in [LEFT + 26.0, RIGHT - 26.0]:
			Nes.stamp(_art, "finish", Nes.frame(4, 6.0), Vector2(flag_x, bottom))
