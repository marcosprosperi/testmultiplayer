class_name BlockWell extends Level

## Pieces fall into a well and pile up. Dodge them (one that catches you on the
## floor squashes you), climb the pile as it grows and get out over the rim:
## the finish line is up there.
##
## Every screen works out the same pieces from the same seed, and they move
## with the race clock, so nothing travels over the network.

const TILE := 16
const LEFT := 5             # first column of the well
const COLS := 20
const EVERY := 0.78         # seconds between pieces, at first...
const EVERY_LAST := 0.4     # ...and once the pile is high
const SPEED := 92.0         # pixels per second
const WARNING := 1.5        # seconds the landing spot shows beforehand
const HIDE_TIME := 5.0      # how long you can stay under the pile
const SHAPES = [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]]

@export var floor_row := 40
@export var rim_row := 20
@export var schedule_seed := 1

# [{cells (offsets, y down), color, col, row (once landed), at (when it
# starts), lands, body}]
var pieces: Array = []
# Landed blocks: cell -> true, and the free cells you can get out of
var _landed := {}
var _speed := SPEED
var _open := {}
var _landed_count := 0
var _art: Node2D
var _plans := {}
var _hidden := {}

func _ready() -> void:
	_plan()
	for piece in pieces:
		var body := AnimatableBody2D.new()
		body.sync_to_physics = false
		body.collision_layer = 0
		body.collision_mask = 0
		for cell in piece.cells:
			var shape := CollisionShape2D.new()
			shape.shape = RectangleShape2D.new()
			shape.shape.size = Vector2(TILE, TILE)
			shape.position = Vector2(cell * TILE) + Vector2(8, 8)
			body.add_child(shape)
		body.position = _place(piece, -1.0)
		add_child(body)
		piece["body"] = body
	_flood()
	_art = Node2D.new()
	_art.draw.connect(_draw_pieces)
	add_child(_art)
	super()

func limit_camera(camera: Camera2D) -> void:
	super(camera)
	camera.limit_left = 0
	camera.limit_right = 480
	camera.limit_bottom = (floor_row + 3) * TILE

func help_text() -> String:
	return "Esquivá las piezas, trepá la pila y salí por arriba"

func measure(player: Node2D) -> float:
	return clampf((floor_row * TILE - player.global_position.y) / float((floor_row - rim_row) * TILE), 0.0, 1.0)

# --- The pieces ------------------------------------------------------------------

# Each piece goes where it leaves the pile lowest and with fewest holes, give
# or take, so there's always a way up
func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = schedule_seed
	var top := {}               # column -> row of its highest block
	for col in COLS:
		top[col] = floor_row
	var number := 0
	var next := 0.8
	while number < 200:
		var kind := rng.randi() % SHAPES.size()
		var best := {}
		var best_cost := INF
		for turn in 4:
			var cells := _turned(SHAPES[kind], turn)
			var wide := 0
			for cell in cells:
				wide = maxi(wide, cell.x)
			for col in COLS - wide:
				var row := 999
				for cell in cells:
					row = mini(row, top[col + cell.x] - cell.y - 1)
				var holes := 0
				var highest := 999
				var under := {}
				for cell in cells:
					under[cell.x] = maxi(under.get(cell.x, -9), cell.y)
					highest = mini(highest, row + cell.y)
				for x in under:
					holes += top[col + x] - (row + under[x]) - 1
				var cost := (floor_row - highest) * 1.0 + holes * 1.6 + rng.randf() * 2.2
				# Not over the one still falling just before
				if cost < best_cost:
					best_cost = cost
					best = {"cells": cells, "color": kind, "col": col, "row": row}
		# Quicker and quicker, but never catching up with the one it lands on
		var fall: float = (best.row - (rim_row - 9)) * TILE / SPEED
		for other in pieces.slice(-6):
			if best.cells.any(func(c): return other.cells.any(func(o): return best.col + c.x == other.col + o.x)):
				next = maxf(next, other.lands - fall + 0.05)
		for cell in best.cells:
			top[best.col + cell.x] = mini(top[best.col + cell.x], best.row + cell.y)
		best["at"] = next
		best["lands"] = next + fall
		next += lerpf(EVERY, EVERY_LAST, minf(number / 90.0, 1.0))
		pieces.append(best)
		number += 1
		# Full: the pile is within a jump of the rim everywhere
		if range(COLS).all(func(c): return top[c] <= rim_row + 2):
			break

func _turned(cells: Array, times: int) -> Array:
	var out := cells.duplicate()
	for i in times:
		out = out.map(func(c): return Vector2i(-c.y, c.x))
	var corner := Vector2i(99, 99)
	for cell in out:
		corner = Vector2i(mini(corner.x, cell.x), mini(corner.y, cell.y))
	return out.map(func(c): return c - corner)

func _place(piece: Dictionary, t: float) -> Vector2:
	var y: float = piece.row * TILE - maxf(piece.lands - t, 0.0) * _speed
	return Vector2((LEFT + piece.col) * TILE, y)

func _physics_process(_delta: float) -> void:
	var t := RaceManager.race_time()
	for i in range(_landed_count, pieces.size()):
		var piece: Dictionary = pieces[i]
		if t < piece.at:
			break
		piece.body.collision_layer = 512
		piece.body.position = _place(piece, t)
	# (they land in the order they come, or almost)
	var changed := false
	for piece in pieces:
		if t >= piece.lands and not piece.has("landed"):
			piece["landed"] = true
			piece.body.position = _place(piece, piece.lands)
			for cell in piece.cells:
				_landed[Vector2i(piece.col, piece.row) + cell] = true
			changed = true
			Sfx.play_at("slam", piece.body.global_position)
	while _landed_count < pieces.size() and pieces[_landed_count].has("landed"):
		_landed_count += 1
	if changed:
		_flood()

# Where there's still a way out to the sky
func _flood() -> void:
	_open.clear()
	var queue: Array[Vector2i] = [Vector2i(0, rim_row - 1)]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if _open.has(cell) or _landed.has(cell) or cell.x < 0 or cell.x >= COLS or cell.y < rim_row - 1 or cell.y >= floor_row:
			continue
		_open[cell] = true
		for way in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			queue.append(cell + way)

func after_move(player: Player, delta: float) -> void:
	if not RaceManager.can_move() or player._dying:
		return
	var t := RaceManager.race_time()
	var me := player.global_position
	for i in range(_landed_count, pieces.size()):
		var piece: Dictionary = pieces[i]
		if t < piece.at:
			break
		if t > piece.lands + 0.1:
			continue
		var at := _place(piece, t)
		for cell in piece.cells:
			var left: float = at.x + cell.x * TILE
			var bottom: float = at.y + (cell.y + 1) * TILE
			var over := minf(me.x + 5.0, left + TILE) - maxf(me.x - 6.0, left)
			if over <= 0.0 or bottom < me.y - 16.0 or bottom > me.y - 1.0:
				continue
			if not player.is_on_floor():
				player.velocity.y = maxf(player.velocity.y, _speed + 30.0)
			elif over <= 4.0:
				player.global_position.x += signf(me.x - left - 8.0) * (over + 0.5)     # just grazed
			else:
				_squash(player)
				return
	# Buried: no way out
	var cell := Vector2i(floori(me.x / TILE) - LEFT, floori((me.y - 6.0) / TILE))
	var inside := cell.x >= 0 and cell.x < COLS and cell.y >= rim_row and cell.y < floor_row
	if inside and not _open.has(cell) and not _landed.has(cell):
		_squash(player)
		return
	# Nor can you hide under the pile for long: there may be no way up from there
	var hidden: float = _hidden.get(player.name, 0.0) + delta if inside and _surface(cell.x) < cell.y else 0.0
	_hidden[player.name] = hidden
	if hidden > HIDE_TIME:
		_hidden[player.name] = 0.0
		player.die(true)

# A piece on the head, or no way out
func _squash(player: Player) -> void:
	player.die(true)

# About to be thrown out from under the pile
func draw_on(player: Player) -> void:
	if _hidden.get(player.name, 0.0) > HIDE_TIME - 2.5 and int(RaceManager.race_time() * 6.0) % 2 == 0:
		player.draw_rect(Rect2(-3, -44, 6, 13), Color.BLACK)
		player.draw_rect(Rect2(-1, -42, 2, 6), Color("#f83800"))
		player.draw_rect(Rect2(-1, -34, 2, 2), Color("#f83800"))

func death_time() -> float:
	return 1.3

# Back on the lowest part of the pile where nothing is about to fall
func respawn_spot(player: Player) -> Vector2:
	var best := 0
	var best_cost := INF
	for col in COLS:
		var cost := (floor_row - _surface(col)) * 1.0 + (50.0 if _threat(col, 2.5) else 0.0) + posmod(player.name.to_int() + col, 7) * 0.3
		if cost < best_cost:
			best_cost = cost
			best = col
	return Vector2((LEFT + best) * TILE + 8, _surface(best) * TILE - 2)

# Row of the floor of a column
func _surface(col: int) -> int:
	for row in range(rim_row - 4, floor_row):
		if _landed.has(Vector2i(col, row)):
			return row
	return floor_row

# Whether something lands on that column within `soon` seconds
func _threat(col: int, soon: float) -> bool:
	var t := RaceManager.race_time()
	for i in range(_landed_count, pieces.size()):
		var piece: Dictionary = pieces[i]
		if piece.at > t + soon:
			break
		if piece.lands > t - 0.05 and piece.lands < t + soon and piece.cells.any(func(c): return piece.col + c.x == col):
			return true
	return false

# --- Bots ------------------------------------------------------------------------

func bot_input(player: Player, delta: float) -> Dictionary:
	var me := player.global_position
	var plan: Dictionary = _plans.get_or_add(player.name, {"col": 0, "left": 0.0})
	var col := clampi(floori(me.x / TILE) - LEFT, 0, COLS - 1)
	var mine := roundi(me.y / TILE)
	plan.left -= delta
	var skill: float = player.brain.skill
	if plan.left <= 0.0 or _threat(plan.col, 1.0):
		plan.left = randf_range(0.35, 0.8) / skill
		var best := -INF
		for option in COLS:
			var value := (floor_row - _surface(option)) * 1.3 - absf(option - col) * 0.6 + randf() * 1.5
			# Too high a wall on the way?
			var step := signi(option - col)
			var at := mine
			var c := col
			while c != option:
				c += step
				if at - _surface(c) > 4:
					value -= 30.0
					break
				at = _surface(c)
			if _threat(option, 1.9 * skill):
				value -= 60.0
			if value > best:
				best = value
				plan.col = option
	var goal: float = (LEFT + plan.col) * TILE + 8.0
	# Close to the rim: out, by the nearest side
	if mine - rim_row <= 4 and player.is_on_floor() or me.y < rim_row * TILE:
		goal = 24.0 if me.x < 240.0 else 456.0
	var dx := goal - me.x
	var way := signf(dx) if absf(dx) > 4.0 else 0.0
	var ahead := col + int(way)
	var jump := false
	if player.is_on_floor() and way != 0.0:
		if ahead < 0 or ahead >= COLS:
			jump = mine > rim_row
		else:
			jump = _surface(ahead) < mine or _landed.has(Vector2i(ahead, mine - 1))
	return {"dir": way, "jump": jump}

# --- Drawing ---------------------------------------------------------------------

func _process(_delta: float) -> void:
	_art.queue_redraw()

func _draw_pieces() -> void:
	var t := RaceManager.race_time()
	for piece in pieces:
		if t < piece.at:
			break
		var at := _place(piece, t).round()
		# Where it's going to land
		var left: float = piece.lands - t
		if left > 0.0 and left < WARNING:
			var spot := Vector2((LEFT + piece.col) * TILE, piece.row * TILE)
			for cell in piece.cells:
				if int(left * 8.0) % 2 == 0:
					_art.draw_rect(Rect2(spot + Vector2(cell * TILE) + Vector2(2, 2), Vector2(12, 12)), Color(1, 1, 1, 0.55), false, 2.0)
		for cell in piece.cells:
			_art.draw_texture_rect_region(Nes.sheet_of("pieces"), Rect2(at + Vector2(cell * TILE), Vector2(TILE, TILE)),
				Rect2(piece.color * TILE, 0, TILE, TILE))
