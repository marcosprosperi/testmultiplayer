class_name Circus extends Level

## The big top: from trapeze to trapeze over a ring full of lions. The trapezes
## swing by the race's clock, so everybody sees them in the same place: what
## you choose is when to let go. The trampolines give you another chance, and
## the rings of fire you go through, without touching the rim.

const TRUSS := 326.0          # what everything hangs from
const GROUND := 592.0
const G := 980.0
const GRAB := 23.0            # px from your hands to the bar
const LET_GO := -205.0        # the little pull up when you let go
const BOUNCE := -560.0
const STEER := 230.0
const STEER_ACCEL := 520.0
const HANDS := 9.0            # px from your middle to your hands
## All of them keep the same time, long or short: that way every swing has its
## moment to let go (with a time of their own, some pairs met twice a minute)
const PACE := 2.5             # radians per second
const REGRAB := 0.45          # seconds until you can take the same bar again
const RING := Vector2(10, 42) # of fire

## x, length of the ropes and how far it swings (radians)
@export var trapezes := PackedVector3Array()
## x and width
@export var trampolines := PackedVector2Array()
## x, y and how far it goes up and down
@export var rings := PackedVector3Array()
## x from and to, and y
@export var stands := PackedVector3Array()

## How far behind the one before each trapeze goes (radians)
@export var offbeat := 3.4

var _now := 0.0
var _before := 0.0
var _back: Node2D
var _front: Node2D
var _states := {}             # racer -> {on, last, wait, flying, at}, only where it's moved
var _plans := {}              # bot -> what it's up to

func _ready() -> void:
	_back = Node2D.new()
	_back.z_index = -1
	_back.draw.connect(_draw_back)
	add_child(_back)
	_front = Node2D.new()
	_front.z_index = 3
	_front.draw.connect(_draw_front)
	add_child(_front)
	super()

func limit_camera(camera: Camera2D) -> void:
	super(camera)
	camera.limit_left = 0
	camera.limit_right = int(stands[-1].x) + 384     # up to the wall
	camera.limit_top = 264
	camera.limit_bottom = 624

func help_text() -> String:
	return "Saltá para soltarte  ·  ← → en el aire  ·  ¡Ojo con los leones!"

func angle(i: int, t: float) -> float:
	return trapezes[i].z * sin(t * PACE + i * offbeat)

func turning(i: int, t: float) -> float:
	return trapezes[i].z * PACE * cos(t * PACE + i * offbeat)

func bar(i: int, t: float) -> Vector2:
	return Vector2(trapezes[i].x, TRUSS) + Vector2.from_angle(PI / 2.0 - angle(i, t)) * trapezes[i].y

func bar_speed(i: int, t: float) -> Vector2:
	var a := angle(i, t)
	return Vector2(cos(a), -sin(a)) * trapezes[i].y * turning(i, t)

func ring_at(i: int, t: float) -> Vector2:
	return Vector2(rings[i].x, rings[i].y + rings[i].z * sin(t * 1.3 + i * 1.7))

# Where a racer is, hanging from there (the ropes, the arms and the body in one line)
func _hanging(i: int, t: float) -> Vector2:
	return bar(i, t) + Vector2.from_angle(PI / 2.0 - angle(i, t)) * HANDS + Vector2(0, 12)

func _physics_process(_delta: float) -> void:
	_before = _now
	_now = RaceManager.race_time()
	if _now < _before:
		_before = _now
	for player in get_tree().get_nodes_in_group("player"):
		var sprite: Node2D = player.animated_sprite_2d
		var on := int(player.toy.x) - 1
		if on >= 0 and on < trapezes.size():
			sprite.rotation = -angle(on, _now)
			if not player.is_multiplayer_authority():
				# On the bar, exactly, however late their news arrive
				player.position = _hanging(on, _now)
				player.net_position = player.position
		elif player.toy.y != 0.0:
			sprite.rotation = wrapf(sprite.rotation + 0.17 * signf(player.toy.y), -PI, PI)
		else:
			sprite.rotation = 0.0

func on_respawn(player: Player) -> void:
	_states.erase(player.name)
	_plans.erase(player.name)

func _let_go(player: Player, state: Dictionary, speed: Vector2) -> void:
	state.last = state.on
	state.on = -1
	state.wait = REGRAB
	state.flying = true
	player.velocity = speed
	# A somersault on the way
	player.toy = Vector2(0, 1 if speed.x >= 0.0 else -1)

func drive(player: Player, delta: float) -> bool:
	var id := player.name.to_int()
	var state: Dictionary = _states.get_or_add(player.name, {"on": -1, "last": -1, "wait": 0.0, "flying": false, "at": player.position})
	if state.on >= 0 and player.position.distance_to(state.at) > 60.0:
		# A portal took it somewhere else
		_states.erase(player.name)
		player.toy = Vector2.ZERO
		return false
	if not RaceManager.can_move() or RaceManager.has_finished(id):
		player.toy = Vector2.ZERO
		_states.erase(player.name)
		return false
	state.wait -= delta
	var keys: bool = player.brain == null and not Settings.menu_open
	if state.on >= 0:
		_count_down(player, delta)
		var go := false
		if player.brain:
			player.brain._use_power_up(delta)
			go = _bot_lets_go(player, state.on)
		elif keys:
			go = Input.is_action_just_pressed("jump")
			_use_item(id)
		var speed := bar_speed(state.on, _now)
		if player._stun_left > 0.0:
			_let_go(player, state, speed)
			return true
		if go:
			_let_go(player, state, speed + Vector2(0, LET_GO))
			player._show_fx.rpc(Fx.DUST, player.global_position + Vector2(0, -20))
			if player.is_local():
				Sfx.play("jump", -6.0)
			return true
		player.velocity = Vector2.ZERO
		player.animated_sprite_2d.scale.x = 1.0 if speed.x >= 0.0 else -1.0
		player.animated_sprite_2d.play("jump")
		player.position = _hanging(state.on, _now)
		state.at = player.position
		return true
	var at := player.position
	if at.y > GROUND - 8.0:
		player.die(true)
		return true
	# Trampolines
	if player.velocity.y > 0.0 and at.y > GROUND - 24.0:
		for spot in trampolines:
			if absf(at.x - spot.x) < spot.y / 2.0 + 6.0:
				player.velocity.y = BOUNCE
				state.flying = true
				state.last = -1
				player.toy = Vector2.ZERO
				player._show_fx.rpc(Fx.DUST, Vector2(at.x, GROUND - 18.0))
				if player.is_local():
					Sfx.play("flap", -2.0)
				break
	# A bar within reach
	if player._stun_left <= 0.0 and not player.is_on_floor():
		var hands := at + Vector2(0, -12 - HANDS)
		for i in trapezes.size():
			if absf(trapezes[i].x - at.x) > 150.0 or (i == state.last and state.wait > 0.0):
				continue
			if hands.distance_to(bar(i, _now)) < GRAB:
				state.on = i
				state.flying = false
				player.position = _hanging(i, _now)
				state.at = player.position
				player.velocity = Vector2.ZERO
				player.toy = Vector2(i + 1, 0)
				if player.is_local():
					Sfx.play("click", -4.0)
				return true
	if burns(at, _now):
		player.die()
	if not state.flying or player._dying:
		return false
	# Through the air
	_count_down(player, delta)
	var way := 0.0
	if player.brain:
		way = _bot_steers(player, state.last)
	elif keys:
		way = signf(Input.get_axis("left", "right"))
		_use_item(id)
	if way != 0.0 and player._stun_left <= 0.0:
		player.velocity.x = _steered(player.velocity.x, way, delta)
		player.animated_sprite_2d.scale.x = way
	player.velocity.y += G * delta
	player.animated_sprite_2d.play("jump")
	player.move_and_slide()
	if player.is_on_floor() and player.position.y < GROUND - 20.0:
		state.flying = false
		state.last = -1
		player.toy = Vector2.ZERO
		player._show_fx.rpc(Fx.DUST, player.global_position)
	return true

# Faster than you could steer, you keep it unless you push back
func _steered(speed: float, way: float, delta: float) -> float:
	if absf(speed) > STEER and signf(speed) == way:
		return speed
	return move_toward(speed, way * STEER, STEER_ACCEL * delta)

func _count_down(player: Player, delta: float) -> void:
	player._safe_left = maxf(player._safe_left - delta, 0.0)
	player._stun_left = maxf(player._stun_left - delta, 0.0)

func _use_item(id: int) -> void:
	if Input.is_action_just_pressed("use_item") and RaceManager.item_of(id) != "" and not ItemSlot.rolling:
		RaceManager.request_use_item.rpc_id(1)

## Touching the rim of a ring of fire (going through it is fine)
func burns(at: Vector2, t: float) -> bool:
	var middle := at + Vector2(0, -12)
	for i in rings.size():
		var ring := ring_at(i, t)
		if absf(ring.x - middle.x) < 14.0 and absf(absf(ring.y - middle.y) - RING.y) < 11.0:
			return true
	return false

func pose_of(player: Player) -> String:
	if player.toy.x > 0.0:
		var push := turning(int(player.toy.x) - 1, _now) * player.animated_sprite_2d.scale.x
		return "swing_front" if push > 1.0 else "hang"
	if player.toy.y != 0.0:
		return "float"
	return ""

# --- Bots: they work out where they'd land before letting go ---------------------------

# 3: on to another trapeze, or a stand. 1: a trampoline. 0: the lions
func _foresee(from: Vector2, speed: Vector2, way: float, last: int, steer: bool) -> int:
	var step := 1.0 / 30.0
	var at := from
	var t := _now
	for n in 50:
		t += step
		if steer and way != 0.0:
			speed.x = _steered(speed.x, way, step)
		speed.y += G * step
		at += speed * step
		if burns(at, t):
			return 0
		var hands := at + Vector2(0, -12 - HANDS)
		for i in trapezes.size():
			if absf(trapezes[i].x - at.x) > 140.0 or i <= last:
				continue
			if hands.distance_to(bar(i, t)) < GRAB - 4.0:
				return 3
		for stand in stands:
			if at.x > stand.x + 6.0 and at.x < stand.y - 6.0 and speed.y > 0.0 and at.y > stand.z - 6.0:
				return 3 if at.y < stand.z + 16.0 and stand.x > from.x else 0
		if at.y > GROUND - 24.0:
			for spot in trampolines:
				if absf(at.x - spot.x) < spot.y / 2.0:
					return 1
			return 0
	return 0

func _plan_of(player: Player) -> Dictionary:
	return _plans.get_or_add(player.name, {"on": -9, "since": 0.0, "slip": INF, "look": 0, "way": 0.0})

func _bot_lets_go(player: Player, on: int) -> bool:
	var plan := _plan_of(player)
	if plan.on != on:
		plan.on = on
		plan.since = _now
		plan.ready = _now + randf_range(0.1, 1.5 - player.brain.skill)
		# Now and then they let go any old way
		plan.slip = _now + randf_range(0.3, 1.2) if randf() > 0.8 + 0.16 * player.brain.skill else INF
	if _now > plan.slip:
		return true
	if _now < plan.ready:
		return false
	var speed := bar_speed(on, _now) + Vector2(0, LET_GO)
	var good := 3 if _now - plan.since < 5.0 else 1
	return speed.x > 40.0 and _foresee(player.position, speed, 0.0, on, false) >= good

func _bot_steers(player: Player, last: int) -> float:
	var plan := _plan_of(player)
	plan.on = -9
	plan.look += 1
	if plan.look % 5 == 0:
		var best := -1
		for way in [0.0, 1.0, -1.0]:
			var worth := _foresee(player.position, player.velocity, way, last, true) * 2 + (1 if way > 0.0 else 0)
			if worth > best:
				best = worth
				plan.way = way
	return plan.way

func bot_input(player: Player, delta: float) -> Dictionary:
	player.brain._use_power_up(delta)
	if not player.is_on_floor():
		return {"dir": 1.0}
	_plan_of(player).on = -9
	var at := player.position
	var stand := Vector3(0, 0, 0)
	for s in stands:
		if at.x > s.x - 8.0 and at.x < s.y + 8.0:
			stand = s
	if stand == stands[-1]:
		return {"dir": 1.0}
	var edge := at.x > stand.y - 20.0
	if at.x > stand.y - 90.0:
		var hop := _foresee(at, Vector2(Player.SPEED, Player.JUMP_VELOCITY), 0.0, -1, false)
		if hop == 3 or edge and hop == 1 and not _bar_near(stand.y):
			return {"dir": 1.0, "jump": true}
	return {"dir": 0.0 if edge else 1.0}

func _bar_near(x: float) -> bool:
	return Array(trapezes).any(func(t): return t.x > x and t.x < x + 200.0)

# --- Drawing ---------------------------------------------------------------------------

func _process(_delta: float) -> void:
	_back.queue_redraw()
	_front.queue_redraw()

func _view() -> Vector2:
	var middle := get_viewport().get_camera_2d()
	var x := middle.get_screen_center_position().x if middle else 320.0
	return Vector2(x - 380.0, x + 380.0)

func _draw_back() -> void:
	var view := _view()
	var t := lerpf(_before, _now, Engine.get_physics_interpolation_fraction())
	var clock := Time.get_ticks_msec() / 1000.0
	# Spotlights
	for i in 4:
		var x := view.x + fposmod(i * 230.0 - view.x * 0.3, 920.0) - 80.0
		var to := x + sin(clock * 0.5 + i * 1.9) * 110.0
		_back.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 264), Vector2(x + 5, 264), Vector2(to + 58, GROUND), Vector2(to - 58, GROUND)]),
			Color(1.0, 0.95, 0.7, 0.07))
	# The truss
	var x := floorf(view.x / 16.0) * 16.0
	while x < view.y:
		_back.draw_line(Vector2(x, TRUSS - 1), Vector2(x + 8, TRUSS - 9), Color("#7c7c8c"), 2.0)
		_back.draw_line(Vector2(x + 8, TRUSS - 9), Vector2(x + 16, TRUSS - 1), Color("#7c7c8c"), 2.0)
		x += 16.0
	for y in [TRUSS - 12.0, TRUSS - 2.0]:
		_back.draw_rect(Rect2(view.x, y - 1, view.y - view.x, 4), Color.BLACK)
		_back.draw_rect(Rect2(view.x, y, view.y - view.x, 2), Color("#bcbcbc"))
	# Little lights along it
	x = floorf(view.x / 32.0) * 32.0
	while x < view.y:
		var lit := (int(x / 32.0) + int(clock * 3.0)) % 3 == 0
		_back.draw_rect(Rect2(x - 2, TRUSS + 1, 4, 4), Color("#fce078") if lit else Color("#ac5c00"))
		x += 32.0
	# The lions, pacing up and down
	for i in range(int(view.x / 150.0) - 1, int(view.y / 150.0) + 1):
		var home := i * 150.0 + 70.0
		var phase := clock * 0.6 + i * 2.3
		var spot := Vector2(home + sin(phase) * 46.0, GROUND + 1)
		if home < stands[0].y + 60.0 or home > stands[-1].x - 60.0:
			continue
		if Array(trampolines).any(func(p): return absf(p.x - spot.x) < p.y / 2.0 + 12.0) or Array(stands).any(func(s): return spot.x > s.x - 14.0 and spot.x < s.y + 14.0):
			continue
		Nes.stamp(_back, "lion", Nes.frame(2, 4.0, i), spot, cos(phase) < 0.0)
	for spot in trampolines:
		if spot.x > view.x - 40.0 and spot.x < view.y + 40.0:
			_draw_trampoline(spot)
	for i in rings.size():
		_draw_ring(_back, i, t, PI / 2.0)
	for i in trapezes.size():
		if trapezes[i].x > view.x - 130.0 and trapezes[i].x < view.y + 130.0:
			_draw_trapeze(i, t)

func _draw_trapeze(i: int, t: float) -> void:
	var top := Vector2(trapezes[i].x, TRUSS)
	var end := bar(i, t)
	var along := (end - top).normalized()
	var side := along.orthogonal()
	_back.draw_rect(Rect2(top + Vector2(-5, -1), Vector2(10, 5)), Color.BLACK)
	_back.draw_rect(Rect2(top + Vector2(-4, 0), Vector2(8, 3)), Color("#f8b800"))
	# One rope, striped, like the ones in a circus
	_back.draw_line(top, end, Color.BLACK, 4.0)
	var length := trapezes[i].y
	var y := 0.0
	while y < length:
		_back.draw_line(top + along * y, top + along * minf(y + 5.0, length), Color("#fcfcfc") if int(y / 5.0) % 2 else Color("#3cbcfc"), 2.0)
		y += 5.0
	_back.draw_line(end - side * 10.0, end + side * 10.0, Color.BLACK, 6.0)
	_back.draw_line(end - side * 8.5, end + side * 8.5, Color("#f8b800"), 3.0)

func _draw_trampoline(spot: Vector2) -> void:
	var half := spot.y / 2.0
	var sink := 0.0
	for player in get_tree().get_nodes_in_group("player"):
		if absf(player.position.x - spot.x) < half + 8.0 and player.position.y > GROUND - 40.0:
			sink = 4.0
	var y := GROUND - 16.0
	for x in [-half + 3.0, half - 6.0]:
		_back.draw_rect(Rect2(spot.x + x, y, 4, 17), Color.BLACK)
	# The skirt, in triangles
	_back.draw_rect(Rect2(spot.x - half - 2, y - 2, spot.y + 4, 7), Color.BLACK)
	_back.draw_rect(Rect2(spot.x - half, y, spot.y, 3), Color("#f8b800"))
	_back.draw_rect(Rect2(spot.x - half + 4, y - 1 + sink / 2.0, spot.y - 8, 3 + sink), Color("#fcfcfc"))
	var count := int(spot.y / 8.0)
	for n in count:
		var x := spot.x - half + n * 8.0
		_back.draw_colored_polygon(PackedVector2Array([Vector2(x, y + 5), Vector2(x + 8, y + 5), Vector2(x + 4, y + 12)]),
			Color("#00a8a8") if n % 2 else Color("#7c44fc"))

# Half of the ring goes behind the racers, and half before them
func _draw_ring(canvas: Node2D, i: int, t: float, from: float) -> void:
	var at := ring_at(i, t)
	if from > PI / 2.0 - 0.1 and from < PI / 2.0 + 0.1:
		canvas.draw_line(Vector2(at.x, TRUSS), at - Vector2(0, RING.y), Color.BLACK, 3.0)
		canvas.draw_line(Vector2(at.x, TRUSS), at - Vector2(0, RING.y), Color("#bcbcbc"), 1.0)
	var points := PackedVector2Array()
	for n in 13:
		points.append(at + Vector2.from_angle(from + PI * n / 12.0) * RING)
	canvas.draw_polyline(points, Color.BLACK, 6.0)
	canvas.draw_polyline(points, Color("#f83800"), 3.0)
	for n in range(0, 13, 2):
		var up := 6.0 + 4.0 * sin(Time.get_ticks_msec() / 70.0 + n * 2.0)
		canvas.draw_rect(Rect2((points[n] - Vector2(2, up)).round(), Vector2(4, up + 2)), Color("#f8b800"))
		canvas.draw_rect(Rect2((points[n] - Vector2(1, up - 4)).round(), Vector2(2, up - 2)), Color("#fce078"))

func _draw_front() -> void:
	var t := lerpf(_before, _now, Engine.get_physics_interpolation_fraction())
	for i in rings.size():
		_draw_ring(_front, i, t, -PI / 2.0)
	# The stands: striped drums
	var view := _view()
	for stand in stands:
		if stand.y < view.x or stand.x > view.y:
			continue
		var x: float = stand.x
		_front.draw_rect(Rect2(stand.x - 2, stand.z, stand.y - stand.x + 4, GROUND + 1.0 - stand.z), Color.BLACK)
		while x < stand.y:
			var wide := minf(16.0, stand.y - x)
			_front.draw_rect(Rect2(x, stand.z + 11, wide, GROUND - stand.z - 11), Color("#d82800") if int((x - stand.x) / 16.0) % 2 == 0 else Color("#fce0a8"))
			_front.draw_rect(Rect2(x, stand.z + 11, minf(3, wide), GROUND - stand.z - 11), Color(0, 0, 0, 0.18))
			x += 16.0
		_front.draw_rect(Rect2(stand.x, stand.z + 1, stand.y - stand.x, 8), Color("#f8b800"))
		_front.draw_rect(Rect2(stand.x, stand.z + 1, stand.y - stand.x, 2), Color("#fcfcfc"))
		x = stand.x + 6.0
		while x < stand.y - 6.0:
			_front.draw_rect(Rect2(x, stand.z + 4, 4, 4), Color("#d82800"))
			x += 16.0
