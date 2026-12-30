class_name Ambush extends Level

## Run and shoot: through a jungle full of wind-up soldiers and spitting
## totems, over bridges that blow up behind the first one across, and up the
## falls. The key of the power-ups shoots, wherever you're pointing.
##
## Shots fly on every screen; the shooter's own decides what they hit.

const SPEED := 400.0
const EVERY := 0.17
const FLIGHT := 0.62
const DEEP := 12.0          # of the rivers, from the bed
const SHAFT := 4608.0       # left side of the falls
const SHAFT_END := 5024.0
const BASE := 640.0
const TOP := -512.0
const LOG_TRAVEL := 230.0

## From and to of each river
@export var rivers := PackedVector2Array()
## x, y and width. You can jump up through them
@export var ledges := PackedVector3Array()
## The same, but they drift from side to side
@export var logs := PackedVector3Array()
## Shoot three at a time, until you lose
@export var crates := PackedVector2Array()

var shots: Array = []       # {at, dir, left, mine}
var triple := {}            # player id -> true
var _wait := {}
var _goals := {}            # bot -> the ledge it jumped for
var _slips := {}
var _think := {}            # bot -> when it jumps again
var _log_bodies: Array = []
var _back: Node2D
var _front: Node2D

func _ready() -> void:
	own_action = true
	platform_texture = Nes.sheet_of("tiles_forest")
	_back = Node2D.new()
	_back.z_index = -2
	_back.draw.connect(_draw_back)
	add_child(_back)
	_front = Node2D.new()
	_front.z_index = 2
	_front.draw.connect(_draw_front)
	add_child(_front)
	for ledge in ledges:
		_make_ledge(ledge, StaticBody2D.new())
	for log_ in logs:
		var body := AnimatableBody2D.new()
		body.sync_to_physics = false
		_make_ledge(log_, body)
		_log_bodies.append(body)
	super()

func _make_ledge(ledge: Vector3, body: PhysicsBody2D) -> void:
	body.collision_layer = 512
	body.collision_mask = 0
	body.add_to_group("ledge")
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(ledge.z, 8)
	shape.position = Vector2(ledge.z / 2.0, 4)
	shape.one_way_collision = true
	body.add_child(shape)
	body.position = Vector2(ledge.x, ledge.y)
	add_child(body)

func log_at(i: int, t: float) -> Vector2:
	return Vector2(logs[i].x + LOG_TRAVEL * (0.5 - 0.5 * cos(t * 0.9 + i * 2.0)), logs[i].y)

func limit_camera(camera: Camera2D) -> void:
	super(camera)
	camera.limit_left = 0
	camera.limit_right = 5600
	camera.limit_bottom = 768

func help_text() -> String:
	return "%s: disparar (mantené apretado)  ·  %s %s: apuntar" % [Settings.key_name("use_item"), Settings.key_name("up"), Settings.key_name("down")]

func measure(player: Node2D) -> float:
	var at := player.global_position
	var climb := BASE - TOP
	var along := minf(at.x, SHAFT)
	if at.x > SHAFT:
		along += clampf(BASE - at.y, 0.0, climb)
	if at.x > SHAFT_END and at.y < TOP + 60.0:
		along += at.x - SHAFT_END
	return clampf(along / (SHAFT + climb + 224.0), 0.0, 1.0)

func wading(at: Vector2) -> bool:
	return at.y > 688.0 - 6.0 and Array(rivers).any(func(r): return at.x > r.x and at.x < r.y)

func pace_of(player: Player) -> float:
	return 0.5 if wading(player.global_position) else 1.0

func on_respawn(player: Player) -> void:
	triple.erase(player.name.to_int())

# --- Shooting ----------------------------------------------------------------------

func after_move(player: Player, delta: float) -> void:
	var id := player.name.to_int()
	_wait[id] = maxf(_wait.get(id, 0.0) - delta, 0.0)
	var facing := signf(player.animated_sprite_2d.scale.x)
	var aim := Vector2(facing, 0)
	var fire := false
	if player.brain:
		var target := _bot_target(player)
		if target != Vector2.ZERO:
			aim = target
			fire = true
	elif not Settings.menu_open:
		var pointing := Vector2(signf(Input.get_axis("left", "right")), signf(Input.get_axis("up", "down")))
		# (standing on the ground there's nothing to shoot at under you)
		if pointing.y > 0.0 and pointing.x == 0.0 and player.is_on_floor():
			pointing.y = 0.0
		if pointing.y != 0.0:
			aim = pointing.normalized()
		fire = Input.is_action_pressed("use_item")
	player.toy = aim * (2.0 if triple.has(id) else 1.0)
	if RaceManager.has_finished(id) or not RaceManager.can_move():
		return
	for crate in crates:
		if not triple.has(id) and crate.distance_to(player.global_position) < 16.0:
			triple[id] = true
			player._show_fx.rpc(Fx.SPARKLE, crate + Vector2(0, -6))
			if player.is_local():
				Sfx.play("item_box")
	if fire and _wait[id] <= 0.0 and player._stun_left <= 0.0:
		_wait[id] = EVERY * (1.0 if player.brain == null else 4.2 - 2.0 * player.brain.skill)
		_fired.rpc(id, player.global_position + Vector2(0, -9) + aim * 9.0, aim, triple.has(id))

@rpc("any_peer", "call_local", "unreliable")
func _fired(id: int, from: Vector2, aim: Vector2, three: bool) -> void:
	# Only the screen that moves a racer shoots for them
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and sender != id and sender != 1:
		return
	var mine := id == multiplayer.get_unique_id() or (id < 0 and multiplayer.is_server())
	for angle in ([-0.22, 0.0, 0.22] if three else [0.0]):
		shots.append({"at": from, "dir": aim.rotated(angle), "left": FLIGHT, "mine": mine})
	Sfx.play_at("pew", from, -8.0)

func _physics_process(delta: float) -> void:
	var t := RaceManager.race_time()
	for i in _log_bodies.size():
		_log_bodies[i].position = log_at(i, t)
	var space := get_world_2d().direct_space_state
	var enemies := get_tree().get_nodes_in_group("enemy").filter(func(e): return not e is Shot and e.is_alive()) if not shots.is_empty() else []
	for shot in shots:
		var next: Vector2 = shot.at + shot.dir * SPEED * delta
		shot.left -= delta
		for enemy in enemies:
			var box := Rect2(enemy.global_position - Vector2(enemy.body_width / 2.0, enemy.body_height), Vector2(enemy.body_width, enemy.body_height))
			if box.grow(3.0).has_point(next):
				shot.left = 0.0
				Fx.spawn(Fx.DUST, next)
				if shot.mine and enemy.is_alive():
					enemy.shot()
				break
		if shot.left > 0.0:
			var ray := PhysicsRayQueryParameters2D.create(shot.at, next, 512)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and not hit.collider.is_in_group("ledge") and not hit.collider is FallingPlatform:
				shot.left = 0.0
		shot.at = next
	shots = shots.filter(func(s): return s.left > 0.0)

# --- Bots ----------------------------------------------------------------------------

# Which way to shoot, or ZERO: one of the eight ways, at something it'd hit
func _bot_target(player: Player) -> Vector2:
	var from := player.global_position + Vector2(0, -9)
	var facing := signf(player.animated_sprite_2d.scale.x)
	var best := Vector2.ZERO
	var nearest := 190.0
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Shot or not enemy.is_alive():
			continue
		var to: Vector2 = enemy.global_position - Vector2(0, enemy.body_height / 2.0) - from
		if to.length() > nearest:
			continue
		for way in [Vector2(facing, 0), Vector2(facing, -1), Vector2(0, -1), Vector2(facing, 1)]:
			var dir: Vector2 = way.normalized()
			if way.y > 0.0 and player.is_on_floor():
				continue
			if to.dot(dir) > 0.0 and absf(to.cross(dir)) < enemy.body_height / 2.0 + 3.0:
				best = dir
				nearest = to.length()
	return best

# Now and then they don't see something coming (the worse ones, more often)
func _misses(player: Player, thing: Node, t: float) -> bool:
	return _slips.get_or_add([player.name, thing.get_instance_id(), int(t / 2.0)], randf()) > 0.62 + 0.3 * player.brain.skill

func bot_input(player: Player, _delta: float) -> Dictionary:
	var me := player.global_position
	var floor_ := player.is_on_floor()
	var t := RaceManager.race_time()
	if me.x > SHAFT + 12.0 and not (me.x > SHAFT_END and me.y < TOP + 4.0):
		return _climb(player, t)
	var dir := 1.0
	var jump := false
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.is_alive() or (_misses(player, enemy, t) and not (enemy is Totem and enemy.big)):
			continue
		var to: Vector2 = enemy.global_position - me
		if enemy is Shot:
			# Over what's coming
			if to.x > 0.0 and to.x < 62.0 and absf(to.y) < 22.0:
				jump = true
		elif enemy is Totem and enemy.big:
			if to.x > 0.0 and to.x < 120.0:
				dir = 0.0 if to.x > 90.0 else -1.0
				if dir < 0.0:
					# (turn round to shoot)
					dir = -1.0 if to.x < 70.0 else 0.0
					if dir == 0.0:
						player.animated_sprite_2d.scale.x = 1.0
		elif to.x > 0.0 and to.x < 74.0 and absf(to.y) < 24.0:
			# Wait for it to go down; the worse ones run into it now and then
			dir = 0.0 if to.x > 34.0 else -1.0
			player.animated_sprite_2d.scale.x = 1.0
	# A step or the bank of the river ahead
	if player.is_on_wall() and dir > 0.0:
		jump = true
	return {"dir": dir, "jump": jump and floor_}

func _climb(player: Player, t: float) -> Dictionary:
	var me := player.global_position
	var steps: Array = []
	for ledge in ledges:
		steps.append(ledge)
	for i in logs.size():
		var at := log_at(i, t + 0.4)
		steps.append(Vector3(at.x, at.y, logs[i].z))
	steps.append(Vector3(SHAFT_END + 4.0, TOP, 60.0))
	var goal := Vector3.ZERO
	var best := INF
	# In the air, on to the one it jumped for
	var chosen: int = _goals.get(player.name, -1)
	if not player.is_on_floor() and chosen >= 0:
		goal = steps[chosen]
		best = -INF
	for n in steps.size():
		var step: Vector3 = steps[n]
		var up: float = me.y - step.y
		if step.x < SHAFT or up > 76.0 or up < 20.0:
			continue
		var middle: float = step.x + step.z / 2.0
		var cost := absf(middle - me.x) - up * 1.5
		if step.z < 60.0:      # where the totems stand
			cost += 1000.0
		if cost < best:
			best = cost
			goal = step
			_goals[player.name] = n
	if goal == Vector3.ZERO:
		return {"dir": signf(SHAFT + 208.0 - me.x), "jump": player.is_on_floor()}
	var x := clampf(me.x, goal.x + 14.0, goal.x + goal.z - 14.0)
	var dir := signf(x - me.x) if absf(x - me.x) > 4.0 else 0.0
	var ready := absf(x - me.x) < 95.0
	# Not under a rock, nor into a seed
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.is_alive() or _misses(player, enemy, t):
			continue
		var to: Vector2 = enemy.global_position - me
		if enemy is Boulder and player.is_on_floor() and to.y < 10.0 and to.y > -130.0:
			if absf(to.x) < 18.0:
				return {"dir": -1.0 if to.x >= 0.0 else 1.0, "jump": false}
			if signf(to.x) == signf(x - me.x) and absf(to.x) < absf(x - me.x) + 16.0:
				return {"dir": 0.0, "jump": false}
	# A moment to think on every ledge, each its own
	if not player.is_on_floor():
		_think.erase(player.name)
	elif not _think.has(player.name):
		_think[player.name] = t + randf() * (1.35 - player.brain.skill)
	elif t < _think[player.name]:
		return {"dir": 0.0, "jump": false}
	return {"dir": dir, "jump": ready and player.is_on_floor()}

# --- Drawing -------------------------------------------------------------------------

func draw_on(player: Player) -> void:
	if player.toy == Vector2.ZERO or RaceManager.has_finished(player.name.to_int()):
		return
	var dir := player.toy.normalized()
	var from := Vector2(0, -8)
	var color := Color("#b8f818") if player.toy.length() > 1.5 else Color("#bcbcbc")
	player.draw_line(from + dir * 2.0, from + dir * 13.0, Color.BLACK, 5.0)
	player.draw_line(from + dir * 3.0, from + dir * 12.0, color, 2.0)

func _process(_delta: float) -> void:
	_back.queue_redraw()
	_front.queue_redraw()

func _view() -> Rect2:
	var camera := get_viewport().get_camera_2d()
	var middle := camera.get_screen_center_position() if camera else Vector2(240, BASE)
	return Rect2(middle - Vector2(240, 135), Vector2(480, 270)).grow(24)

func _draw_back() -> void:
	var view := _view()
	var t := Time.get_ticks_msec() / 1000.0
	# The falls: wet rock, and the water coming down the middle
	if view.end.x > SHAFT - 256.0:
		var from := maxf(view.position.y, TOP - 320.0)
		_back.draw_rect(Rect2(SHAFT - 256.0, 576, 256, 64), Color("#181024"))     # the way in
		_back.draw_rect(Rect2(SHAFT, maxf(from, TOP), SHAFT_END - SHAFT, BASE - maxf(from, TOP)), Color("#20283c"))
		var y := floorf(maxf(from, TOP) / 32.0) * 32.0
		while y < minf(view.end.y, BASE):
			for i in 7:
				var x := SHAFT + 8.0 + i * 60.0 + (30.0 if int(y / 32.0) % 2 else 0.0)
				_back.draw_rect(Rect2(x, y + 4, 26, 3), Color("#303c58"))
			y += 32.0
		_back.draw_rect(Rect2(SHAFT + 72.0, from, 272, BASE - from), Color("#0c4c9c"))
		_back.draw_rect(Rect2(SHAFT + 72.0, from, 3, BASE - from), Color("#68a8e8"))
		_back.draw_rect(Rect2(SHAFT + 341.0, from, 3, BASE - from), Color("#68a8e8"))
		for i in 34:
			var x := SHAFT + 80.0 + i * 7.7
			var tall := 26.0 + (i * 13) % 40
			var gap := 330.0
			var at := view.position.y - tall + fposmod(t * (210.0 + (i * 37) % 90) + i * 97.0 - view.position.y, gap)
			if at > from and at + tall < BASE:
				_back.draw_rect(Rect2(roundf(x), roundf(at), 2, tall), Color("#3c80c8") if i % 3 else Color("#8cc4f0"))
		for i in 20:
			var r := 5.0 + 3.0 * sin(t * 6.0 + i * 1.7)
			_back.draw_rect(Rect2(SHAFT + 70.0 + i * 14.0, BASE - roundf(r), 12, roundf(r)), Color("#d8f0fc"))
	var art := Nes.sheet_of("tiles_forest")
	for ledge in ledges:
		_draw_ledge(art, Vector2(ledge.x, ledge.y), ledge.z, view)
	for i in _log_bodies.size():
		_draw_ledge(art, log_at(i, RaceManager.race_time()).round(), logs[i].z, view)
	for i in crates.size():
		if view.has_point(crates[i]) and not triple.has(multiplayer.get_unique_id()):
			Nes.stamp(_back, "crate", 0, crates[i] + Vector2(0, -3 - roundf(2.0 + 2.0 * sin(t * 4.0))))

func _draw_ledge(art: Texture2D, at: Vector2, width: float, view: Rect2) -> void:
	if not view.intersects(Rect2(at, Vector2(width, 16))):
		return
	var n := int(width / 16.0)
	for i in n:
		var col := 3 if i == 0 else (5 if i == n - 1 else 4)
		_back.draw_texture_rect_region(art, Rect2(at + Vector2(i * 16, 0), Vector2(16, 16)), Rect2(col * 16, 0, 16, 16))

func _draw_front() -> void:
	var view := _view()
	var t := Time.get_ticks_msec() / 1000.0
	for river in rivers:
		if river.y < view.position.x or river.x > view.end.x:
			continue
		var top := 688.0 - DEEP
		_front.draw_rect(Rect2(river.x, top + 2, river.y - river.x, DEEP + 4), Color(0.1, 0.4, 0.9, 0.62))
		var x := river.x
		while x < river.y:
			var up := roundf(1.5 + 1.5 * sin(t * 3.0 + x * 0.12))
			_front.draw_rect(Rect2(x, top + up, 8, 2), Color("#a4e4fc"))
			x += 8.0
	for shot in shots:
		_front.draw_rect(Rect2((shot.at - Vector2(3, 3)).round(), Vector2(6, 6)), Color.BLACK)
		_front.draw_rect(Rect2((shot.at - Vector2(2, 2)).round(), Vector2(4, 4)), Color("#b8f818"))
