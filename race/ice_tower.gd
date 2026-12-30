class_name IceTower extends Level

## A tower of ice, after Ice Climber: jump under a floor to break its blocks
## with your head, and climb through the hole. Holes freeze over after a
## while; the stone blocks never break. The finish line is at the top.
##
## The server decides which blocks are broken; everybody shows the same.

const TILE := 16
const LEFT := 2             # column of the first block
const FREEZE := 14.0        # seconds until a hole closes
const FREEZE_WARNING := 2.0

@export var ground_row := 40
## Rows from one floor to the next
@export var rise := 4
## From the lowest one up: o = ice, X = stone, . = nothing
@export var floors := PackedStringArray()

# Vector2i(column, floor) -> race time it was broken at
var broken := {}
var _shapes := {}
var _asked := {}
var _last_ground := {}
var _rise := {}
var _art: Node2D
var _plans := {}

func _ready() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 512
	body.collision_mask = 0
	add_child(body)
	for f in floors.size():
		for col in floors[f].length():
			if floors[f][col] == ".":
				continue
			var shape := CollisionShape2D.new()
			shape.shape = RectangleShape2D.new()
			shape.shape.size = Vector2(TILE, TILE)
			shape.position = corner(Vector2i(col, f)) + Vector2(8, 8)
			body.add_child(shape)
			_shapes[Vector2i(col, f)] = shape
	_art = Node2D.new()
	_art.z_index = -1
	_art.draw.connect(_draw_floors)
	add_child(_art)
	super()
	if not multiplayer.is_server():
		_request_broken.rpc_id(1)

func limit_camera(camera: Camera2D) -> void:
	super(camera)
	camera.limit_left = 0
	camera.limit_right = 480
	camera.limit_bottom = (ground_row + 3) * TILE

func help_text() -> String:
	return "Saltá para romper el hielo con la cabeza y subí por el agujero"

func corner(block: Vector2i) -> Vector2:
	return Vector2((LEFT + block.x) * TILE, (ground_row - (block.y + 1) * rise) * TILE)

func kind_of(block: Vector2i) -> String:
	if block.y < 0 or block.y >= floors.size() or block.x < 0 or block.x >= floors[block.y].length():
		return "."
	return floors[block.y][block.x]

func is_solid(block: Vector2i) -> bool:
	return kind_of(block) != "." and not broken.has(block)

func measure(player: Node2D) -> float:
	return clampf((ground_row * TILE - player.global_position.y) / float(floors.size() * rise * TILE), 0.0, 1.0)

func after_move(player: Player, _delta: float) -> void:
	if player.is_on_floor():
		_last_ground[player.name] = player.global_position
	if not player.is_on_ceiling():
		_rise[player.name] = player.velocity.y
		return
	var head := player.global_position + Vector2(0, -20)
	# Against the edge of a hole: slip into it and keep going up
	var over := Vector2i(floori((head.x - 0.5) / TILE) - LEFT, roundi((ground_row - floorf(head.y / TILE)) / float(rise)) - 1)
	if over.x >= 0 and over.x < 26 and not is_solid(over) and _rise.get(player.name, 0.0) < 0.0:
		var left := corner(over).x
		player.global_position.x = clampf(player.global_position.x, left + 7.0, left + 10.0)
		player.velocity.y = _rise[player.name]
		return
	# Every block the head touches (two, if it's right between them)
	for x in [head.x - 4.0, head.x + 3.0]:
		var f := roundi((ground_row - floorf(head.y / TILE)) / float(rise)) - 1
		var block := Vector2i(floori(x / TILE) - LEFT, f)
		if kind_of(block) == "o" and not broken.has(block) and not _asked.has(block):
			_asked[block] = true
			if multiplayer.is_server():
				_break_block(block)
			else:
				_request_break.rpc_id(1, block)
	if player.is_local():
		Sfx.play("crack", -4.0)

@rpc("any_peer", "reliable")
func _request_break(block: Vector2i) -> void:
	if multiplayer.is_server() and RaceManager.can_move() and kind_of(block) == "o" and not broken.has(block):
		_break_block(block)

func _break_block(block: Vector2i) -> void:
	_broke.rpc(block, RaceManager.race_time())

@rpc("authority", "call_local", "reliable")
func _broke(block: Vector2i, at: float) -> void:
	broken[block] = at
	_asked.erase(block)
	_shapes[block].set_deferred("disabled", true)
	Fx.spawn(Fx.POOF, corner(block) + Vector2(8, 8))
	Sfx.play_at("shield_break", corner(block))

@rpc("authority", "call_local", "reliable")
func _froze(block: Vector2i) -> void:
	broken.erase(block)
	_shapes[block].set_deferred("disabled", false)

@rpc("any_peer", "reliable")
func _request_broken() -> void:
	if multiplayer.is_server():
		_sync_broken.rpc_id(multiplayer.get_remote_sender_id(), broken)

@rpc("authority", "reliable")
func _sync_broken(blocks: Dictionary) -> void:
	for block in blocks:
		if _shapes.has(block):
			broken[block] = blocks[block]
			_shapes[block].set_deferred("disabled", true)

func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for block in broken.keys():
		if RaceManager.race_time() - broken[block] < FREEZE:
			continue
		# (not with somebody in it)
		var room := Rect2(corner(block), Vector2(TILE, TILE)).grow_individual(9, 4, 9, 20)
		if not get_tree().get_nodes_in_group("player").any(func(p): return room.has_point(p.global_position)):
			_froze.rpc(block)

# Back where you last stood, or on the stone of that floor if it's gone
func respawn_spot(player: Player) -> Vector2:
	var at: Vector2 = _last_ground.get(player.name, Vector2.INF)
	if at == Vector2.INF:
		return at
	var f := roundi((ground_row - at.y / TILE) / float(rise)) - 1
	if f < 0:
		return RaceManager.get_spawn_position()
	var from := floori(at.x / TILE) - LEFT
	for away in 26:
		for col in [from - away, from + away]:
			if is_solid(Vector2i(col, f)):
				return corner(Vector2i(col, f)) + Vector2(8, -2)
	return RaceManager.get_spawn_position()

func on_respawn(player: Player) -> void:
	if not RaceManager.can_move():
		_last_ground.erase(player.name)

# --- Bots ------------------------------------------------------------------------

func bot_input(player: Player, delta: float) -> Dictionary:
	var me := player.global_position
	var plan: Dictionary = _plans.get_or_add(player.name, {"col": -1, "floor": -9, "left": 0.0, "stop": 0.0})
	var skill: float = player.brain.skill
	# The floor under your feet (-1: the ground)
	var under := floori((ground_row - me.y / TILE + 0.2) / float(rise)) - 1
	if not player.is_on_floor():
		if plan.col < 0:
			return {"dir": 0.0, "jump": false}
		var hole: float = corner(Vector2i(plan.col, 0)).x + 8.0
		# Through it already: to the closest block to stand on
		if me.y < corner(Vector2i(0, plan.floor)).y - 1.0:
			var side := 0.0
			for away in [1, 2, 3]:
				for way in [1, -1]:
					if side == 0.0 and is_solid(Vector2i(plan.col + way * away, plan.floor)):
						side = way
			return {"dir": side, "jump": false}
		return {"dir": signf(hole - me.x) if absf(hole - me.x) > 2.5 else 0.0, "jump": false}
	plan.left -= delta
	plan.stop -= delta
	if plan.floor != under + 1 or plan.left <= 0.0 or kind_of(Vector2i(plan.col, under + 1)) == "X":
		plan.floor = under + 1
		plan.left = randf_range(1.6, 2.6)
		plan.col = -1
		var here := floori(me.x / TILE) - LEFT
		var best := INF
		if plan.floor < floors.size():
			for col in floors[plan.floor].length():
				var block := Vector2i(col, plan.floor)
				if kind_of(block) == "X" or not (is_solid(block + Vector2i.LEFT) or is_solid(block + Vector2i.RIGHT)):
					continue
				# An open hole beats breaking one, if it's not going to close
				var free: bool = kind_of(block) == "." or broken.has(block)
				if broken.has(block) and RaceManager.race_time() - broken[block] > FREEZE - 2.0:
					continue
				# There has to be floor to jump from
				if under >= 0 and not is_solid(Vector2i(col, under)):
					continue
				var cost := absf(col - here) + (0.0 if free else 5.0) + randf() * 5.0
				if cost < best:
					best = cost
					plan.col = col
	if plan.floor >= floors.size():
		# On top: to the finish line
		var finish := RaceManager.get_finish()
		return {"dir": signf(finish.global_position.x - me.x), "jump": false}
	if plan.col < 0:
		return {"dir": 0.0, "jump": false}
	var dx: float = corner(Vector2i(plan.col, 0)).x + 8.0 - me.x
	var way := signf(dx) if absf(dx) > 3.0 else 0.0
	# Over the holes in your own floor, and over whoever comes sliding
	var jump := false
	if way != 0.0:
		jump = under >= 0 and not is_solid(Vector2i(floori((me.x + way * 14.0) / TILE) - LEFT, under))
	elif plan.stop <= 0.0:
		jump = true
		plan.stop = randf_range(0.02, 0.25) / skill
	var t := RaceManager.race_time()
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var gap: Vector2 = enemy.global_position_at(t + 0.15) - me
		if absf(gap.y) < 14.0 and absf(gap.x) < 34.0 * skill and enemy.is_alive():
			return {"dir": -signf(gap.x) if absf(gap.x) > 20.0 else 0.0, "jump": true}
	return {"dir": way, "jump": jump}

# --- Drawing ---------------------------------------------------------------------

func _process(_delta: float) -> void:
	_art.queue_redraw()

func _draw_floors() -> void:
	var t := RaceManager.race_time()
	var sheet := Nes.sheet_of("iceblock")
	for f in floors.size():
		for col in floors[f].length():
			var block := Vector2i(col, f)
			var kind := kind_of(block)
			if kind == ".":
				continue
			var at := corner(block)
			if broken.has(block):
				# About to close: its outline comes back
				if t - broken[block] > FREEZE - FREEZE_WARNING and int(t * 8.0) % 2 == 0:
					_art.draw_rect(Rect2(at + Vector2(1, 1), Vector2(14, 14)), Color("#a4e4fc"), false, 2.0)
				continue
			_art.draw_texture_rect_region(sheet, Rect2(at, Vector2(TILE, TILE)), Rect2(TILE if kind == "X" else 0, 0, TILE, TILE))
