class_name FishRiver extends Level

## Wide rivers where the fish swim against you: run and jump along their
## backs, while each one carries you back. Some dive now and then (they bubble
## first), the yellow ones have spikes, and there are some that jump.
##
## They're all worked out from the same seed and move with the race clock.

const BACK := 7.0           # the backs, over the water
const HALF = {"swimmer": 12.0, "diver": 12.0, "whale": 20.0, "puffer": 8.0}
const DIVE_CYCLE := 4.6
const DIVE_TIME := 1.2
const DIVE_WARNING := 0.9
const JUMP_CYCLE := 3.4
const JUMP_TIME := 1.2
const JUMP_HEIGHT := 74.0

## Left and right bank of each river
@export var rivers := PackedVector2Array()
@export var water_y := 646.0
@export var schedule_seed := 1

# One per river: {x0, x1, speed, span, fish: [{kind, off, phase, body}], jumpers: [{x, phase}]}
var streams: Array = []
var _art: Node2D
var _front: Node2D
var _plans := {}

func _ready() -> void:
	_plan()
	_art = Node2D.new()
	_art.draw.connect(_draw_fish)
	add_child(_art)
	move_child(_art, 1)     # behind the water
	_front = Node2D.new()
	_front.z_index = 1
	_front.draw.connect(_draw_jumpers)
	add_child(_front)
	super()

# It doesn't go up and down: the fish are always in sight
func limit_camera(camera: Camera2D) -> void:
	super(camera)
	camera.limit_bottom = int(water_y) + 84
	camera.limit_top = camera.limit_bottom - int(270.0 / camera_zoom)

func help_text() -> String:
	return "Cruzá saltando sobre los peces: ellos nadan para el otro lado"

func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = schedule_seed
	for r in rivers.size():
		var stream := {"x0": rivers[r].x, "x1": rivers[r].y, "speed": 46.0 + mini(r, 5) * 8.0, "fish": [], "jumpers": []}
		var off := 0.0
		var number := 0
		while off < stream.x1 - stream.x0 + 90.0:
			# First only calm ones; every river adds something
			var kinds := ["swimmer", "whale", "swimmer", "whale"]
			if r >= 1: kinds = ["swimmer", "whale", "diver", "swimmer"]
			if r >= 2: kinds = ["swimmer", "diver", "whale", "swimmer", "diver"]
			var kind: String = kinds[number % kinds.size()]
			stream.fish.append({"kind": kind, "off": off + HALF[kind], "phase": rng.randf() * DIVE_CYCLE})
			off += HALF[kind] * 2.0 + rng.randf_range(38, 56) + mini(r, 5) * 8.0
			number += 1
			if r >= 1 and number % (5 - mini(r, 3)) == 0:
				stream.fish.append({"kind": "puffer", "off": off + 8.0, "phase": 0.0})
				off += 16.0 + rng.randf_range(38, 50)
		stream["span"] = off
		if r >= 2:
			var x: float = stream.x0 + 150.0
			while x < stream.x1 - 80.0:
				stream.jumpers.append({"x": x, "phase": rng.randf() * JUMP_CYCLE})
				x += rng.randf_range(210, 300) - mini(r, 5) * 12.0
		for fish in stream.fish:
			if fish.kind == "puffer":
				continue
			var body := AnimatableBody2D.new()
			body.sync_to_physics = false
			body.collision_layer = 0
			body.collision_mask = 0
			var shape := CollisionShape2D.new()
			shape.shape = RectangleShape2D.new()
			shape.shape.size = Vector2(HALF[fish.kind] * 2.0, 8)
			shape.position = Vector2(0, 4)
			shape.one_way_collision = true
			body.add_child(shape)
			body.position = fish_at(stream, fish, 0.0)
			add_child(body)
			fish["body"] = body
		streams.append(stream)

## The top of its back at race time t (under the water while it dives, and
## coming and going at the banks)
func fish_at(stream: Dictionary, fish: Dictionary, t: float) -> Vector2:
	var x: float = stream.x1 + 45.0 - fposmod(stream.speed * t + fish.off, stream.span)
	var half: float = HALF[fish.kind]
	var room := minf(x - half - stream.x0, stream.x1 - x - half)
	var sunk := clampf(1.0 - room / 14.0, 0.0, 1.0)
	if fish.kind == "diver":
		var c := fposmod(t + fish.phase, DIVE_CYCLE)
		if c < DIVE_TIME:
			sunk = maxf(sunk, minf(1.0, minf(c, DIVE_TIME - c) * 6.0))
	return Vector2(x, water_y - BACK + sunk * 18.0)

func _can_stand(at: Vector2) -> bool:
	return at.y < water_y - BACK + 4.0

func jumper_at(jumper: Dictionary, t: float) -> Vector2:
	var c := fposmod(t + jumper.phase, JUMP_CYCLE)
	if c > JUMP_TIME:
		return Vector2.INF
	var f := c / JUMP_TIME
	return Vector2(jumper.x - f * 40.0, water_y + 12.0 - JUMP_HEIGHT * 4.0 * f * (1.0 - f))

func _physics_process(_delta: float) -> void:
	var t := RaceManager.race_time()
	for stream in streams:
		for fish in stream.fish:
			if not fish.has("body"):
				continue
			var at := fish_at(stream, fish, t)
			fish.body.collision_layer = 512 if _can_stand(at) else 0
			fish.body.position = at

func after_move(player: Player, _delta: float) -> void:
	if not RaceManager.can_move() or player._dying:
		return
	var t := RaceManager.race_time()
	var me := player.global_position
	for stream in streams:
		if me.x < stream.x0 - 20.0 or me.x > stream.x1 + 20.0:
			continue
		for fish in stream.fish:
			if fish.kind == "puffer":
				var at := fish_at(stream, fish, t)
				if _can_stand(at) and absf(at.x - me.x) < 12.0 and me.y > at.y - 3.0:
					player.die()
					return
		for jumper in stream.jumpers:
			var at := jumper_at(jumper, t)
			if at != Vector2.INF and absf(at.x - me.x) < 10.0 and at.y > me.y - 18.0 and at.y - 12.0 < me.y:
				player.die()
				return

# --- Bots ------------------------------------------------------------------------

func bot_input(player: Player, _delta: float) -> Dictionary:
	var me := player.global_position
	for stream in streams:
		if me.x > stream.x0 - 40.0 and me.x < stream.x1 + 4.0:
			return _cross(player, stream)
	return {}

func _cross(player: Player, stream: Dictionary) -> Dictionary:
	var t := RaceManager.race_time()
	var me := player.global_position
	var plan: Dictionary = _plans.get_or_add(player.name, {"fish": null, "lands": 0.0, "wait": 0.0})
	var gravity := player.get_gravity().y
	if not player.is_on_floor():
		if plan.fish == null:
			return {"dir": 1.0, "jump": false}
		# How long until its back, at this speed
		var drop := maxf(water_y - BACK - me.y, 0.0)
		var left := (-player.velocity.y + sqrt(maxf(player.velocity.y ** 2 + 2.0 * gravity * drop, 0.0))) / gravity
		var goal: float = plan.fish if plan.fish is float else fish_at(stream, plan.fish, t + left).x
		var gap := goal - me.x
		return {"dir": signf(gap) if absf(gap) > 5.0 else 0.0, "jump": false}
	# On the bank: up to the edge
	if me.x < stream.x0 - 14.0:
		return {"dir": 1.0, "jump": false}
	var air := 2.0 * -Player.JUMP_VELOCITY / gravity
	var reach := Player.SPEED * air * (0.8 + 0.1 * player.brain.skill)
	if stream.x1 + 12.0 - me.x < reach:
		plan.fish = float(stream.x1 + 14.0)
		return {"dir": 1.0, "jump": true}
	var best = null
	var best_x := me.x + 24.0
	for fish in stream.fish:
		if fish.kind == "puffer":
			continue
		var at := fish_at(stream, fish, t + air)
		var later := fish_at(stream, fish, t + air + 0.35)
		if not _can_stand(at) or not _can_stand(later) or at.x - me.x > reach or at.x < best_x:
			continue
		# Nothing jumping across the way
		var clear := true
		for jumper in stream.jumpers:
			for f in [0.25, 0.5, 0.75, 1.0]:
				var there := jumper_at(jumper, t + air * f)
				if there != Vector2.INF and absf(there.x - lerpf(me.x, at.x, f)) < 26.0:
					clear = false
		if clear:
			best = fish
			best_x = at.x
	if best == null:
		# Wait, walking against the one that carries you
		return {"dir": 0.0, "jump": false}
	plan.fish = best
	return {"dir": 1.0, "jump": true}

# --- Drawing ---------------------------------------------------------------------

func _process(_delta: float) -> void:
	_art.queue_redraw()
	_front.queue_redraw()

func _draw_fish() -> void:
	var t := RaceManager.race_time()
	for stream in streams:
		for fish in stream.fish:
			var at := fish_at(stream, fish, t)
			if at.x < stream.x0 - 30.0 or at.x > stream.x1 + 30.0 or at.y > water_y + 9.0:
				continue
			var step := Nes.frame(2, 5.0, fish.off)
			match fish.kind:
				"whale":
					Nes.stamp(_art, "whale", step, (at + Vector2(2, 12)).round())
				"puffer":
					Nes.stamp(_art, "puffer", step, (at + Vector2(0, 11)).round())
				_:
					Nes.stamp(_art, "swimmer", step, (at + Vector2(2, 10)).round(), false, Vector2.ONE, null,
						Color("#b8b8f8") if fish.kind == "diver" else Color.WHITE)

func _draw_jumpers() -> void:
	var t := RaceManager.race_time()
	for stream in streams:
		for jumper in stream.jumpers:
			var at := jumper_at(jumper, t)
			var c := fposmod(t + jumper.phase, JUMP_CYCLE)
			if at != Vector2.INF and at.y < water_y + 6.0:
				var falling := c > JUMP_TIME / 2.0
				Nes.stamp(_front, "fish", 0, (at + Vector2(0, -16 if falling else 0)).round(), false, Vector2(1, -1) if falling else Vector2.ONE)
			elif c > JUMP_CYCLE - 0.8:
				_bubbles(jumper.x, t)
		for fish in stream.fish:
			if fish.kind == "diver" and fposmod(t + fish.phase, DIVE_CYCLE) > DIVE_CYCLE - DIVE_WARNING:
				var at := fish_at(stream, fish, t)
				if _can_stand(at):
					_bubbles(at.x, t)

func _bubbles(x: float, t: float) -> void:
	for i in 3:
		var rise := fposmod(t * 14.0 + i * 4.0, 12.0)
		Nes.glow(_front, Vector2(x - 8 + i * 8, water_y - rise + 1).round(), 2, Color.WHITE)
