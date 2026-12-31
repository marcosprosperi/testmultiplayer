class_name LineWell extends BlockWell

## Another well, but here full lines are cleared and the whole pile comes down
## a row (and you with it). The pieces come one by one, building a staircase
## that ends at the rim: climb it. One on your head and you're out of the race.
##
## The whole game is played beforehand from the seed, the same on every screen:
## _events is the list of what lands and what's cleared, and when.

const FLASH := 0.4          # seconds full lines blink before going
const START_ABOVE := 18     # rows over where they land
const TOP := 8              # rows over the rim the grid goes up to
const STAIR_PIECES := 94.0  # pieces until the staircase reaches the rim

# [{t, piece}] or [{t, rows (to clear, from the top)}]
var _events: Array = []
var _next_event := 0
# Landed blocks have their own shapes, one per cell: cell -> CollisionShape2D
var _shapes := {}
var _flashing: Array = []

func _ready() -> void:
	_speed = 100.0
	super()
	var body := StaticBody2D.new()
	body.collision_layer = 512
	body.collision_mask = 0
	for col in COLS:
		for row in range(rim_row - TOP, floor_row):
			var shape := CollisionShape2D.new()
			shape.shape = RectangleShape2D.new()
			shape.shape.size = Vector2(TILE, TILE)
			shape.position = Vector2(LEFT + col, row) * TILE + Vector2(8, 8)
			shape.disabled = true
			body.add_child(shape)
			_shapes[Vector2i(col, row)] = shape
	add_child(body)

func help_text() -> String:
	return "Trepá la escalera de piezas  ·  Si te aplastan, quedás afuera"

# --- The game, played beforehand -------------------------------------------------

func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = schedule_seed
	var full := {}              # cell -> true
	var rise := floor_row - rim_row
	var last := 2.8             # when the last thing happened
	var bag: Array = []
	for number in 180:
		if bag.is_empty():
			bag = range(SHAPES.size())
		var kind: int = bag.pop_at(rng.randi() % bag.size())
		# The staircase, higher to the right, as it should be by now
		var part := minf(number / STAIR_PIECES, 1.0)
		var goal := func(col: int) -> float: return part * rise * col / (COLS - 1.0)
		var tall: Array = range(COLS).map(func(c): return _height(full, c))
		var best := {}
		var best_cost := INF
		for turn in 4:
			var cells := _turned(SHAPES[kind], turn)
			var under := {}
			var over := {}
			for cell in cells:
				under[cell.x] = maxi(under.get(cell.x, -9), cell.y)
				over[cell.x] = mini(over.get(cell.x, 9), cell.y)
			for col in COLS - under.size() + 1:
				var row := 999
				for x in under:
					row = mini(row, floor_row - tall[col + x] - under[x] - 1)
				var cost := rng.randf() * 0.8
				var after := tall.duplicate()
				for x in under:
					cost += (floor_row - row - under[x] - 1 - tall[col + x]) * 5.0      # holes
					after[col + x] = floor_row - row - over[x]
					cost += (after[col + x] - goal.call(col + x)) * 1.2 / under.size()
				# Steps you can climb
				for c in range(maxi(col - 1, 0), mini(col + under.size() + 1, COLS) - 1):
					cost += maxf(absf(after[c + 1] - after[c]) - 2.0, 0.0) * 2.5
				if cost < best_cost:
					best_cost = cost
					best = {"cells": cells, "color": kind, "col": col, "row": row}
		# One lands after the other, quicker and quicker
		best["lands"] = last + lerpf(0.74, 0.39, part)
		last = best.lands
		best["index"] = pieces.size()
		pieces.append(best)
		_events.append({"t": best.lands, "piece": best})
		for cell in best.cells:
			full[Vector2i(best.col, best.row) + cell] = true
		var rows: Array = range(rim_row - TOP, floor_row).filter(
			func(r): return range(COLS).all(func(c): return full.has(Vector2i(c, r))))
		if not rows.is_empty():
			_events.append({"t": last + FLASH, "rows": rows})
			full = _cleared(full, rows)
			# The next one can't be passing through what's about to come down
			last += FLASH + rows.size() * TILE / _speed
		if _height(full, COLS - 1) >= rise - 2 and part >= 1.0:
			break
	# They come in from over the top of the pile
	var soonest := INF
	for i in range(pieces.size() - 1, -1, -1):
		var piece: Dictionary = pieces[i]
		soonest = minf(soonest, piece.lands - (piece.row - mini(piece.row - START_ABOVE, rim_row - 6)) * TILE / _speed)
		piece["at"] = maxf(soonest, 0.3)

func _height(full: Dictionary, col: int) -> int:
	for row in range(rim_row - TOP, floor_row):
		if full.has(Vector2i(col, row)):
			return floor_row - row
	return 0

# The pile without those rows: what was over them comes down
func _cleared(cells: Dictionary, rows: Array) -> Dictionary:
	var out := {}
	for cell in cells:
		if not rows.has(cell.y):
			out[cell + Vector2i(0, rows.filter(func(r): return r > cell.y).size())] = cells[cell]
	return out

# --- As it goes ------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	var t := RaceManager.race_time()
	for i in range(_landed_count, pieces.size()):
		var piece: Dictionary = pieces[i]
		if t < piece.at:
			break
		piece.body.collision_layer = 512
		piece.body.position = _place(piece, t)
	var changed := false
	while _next_event < _events.size() and t >= _events[_next_event].t:
		var event: Dictionary = _events[_next_event]
		_next_event += 1
		changed = true
		if event.has("piece"):
			var piece: Dictionary = event.piece
			piece["landed"] = true
			piece.body.collision_layer = 0
			_landed_count += 1
			for cell in piece.cells:
				_landed[Vector2i(piece.col, piece.row) + cell] = piece.color
			Sfx.play_at("slam", _place(piece, t))
			if _next_event < _events.size() and _events[_next_event].has("rows"):
				_flashing = _events[_next_event].rows
		else:
			_flashing = []
			_landed = _cleared(_landed, event.rows)
			_bring_down(event.rows)
			Sfx.play_at("shield_break", Vector2(240, event.rows[-1] * TILE))
			for col in range(0, COLS, 3):
				Fx.spawn(Fx.DUST, Vector2((LEFT + col) * TILE + 8, (event.rows[-1] + 1) * TILE))
	if changed:
		for cell in _shapes:
			_shapes[cell].disabled = not _landed.has(cell)
		_flood()

# Whoever is on the pile comes down with it
func _bring_down(rows: Array) -> void:
	var t := RaceManager.race_time()
	for player in get_tree().get_nodes_in_group("player"):
		if not player.is_multiplayer_authority() or player._dying:
			continue
		var me: Vector2 = player.global_position
		if me.x < LEFT * TILE or me.x > (LEFT + COLS) * TILE or me.y < rim_row * TILE:
			continue
		var drop: int = rows.filter(func(r): return me.y <= r * TILE + 2.0).size() * TILE
		# Not into a piece on its way down
		var landing := Rect2(me.x - 7.0, me.y - 15.0, 14.0, 17.0 + drop)
		for i in range(_landed_count, pieces.size()):
			if t >= pieces[i].at and pieces[i].cells.any(func(c):
					return landing.intersects(Rect2(_place(pieces[i], t) + Vector2(c * TILE), Vector2(TILE, TILE)))):
				drop = 0
				break
		player.global_position.y += drop

func _process(delta: float) -> void:
	super(delta)
	# (also for someone who joined later)
	for player in get_tree().get_nodes_in_group("player"):
		if RaceManager.is_out(player.name.to_int()):
			player._set_gone(true)

func _squash(player: Player) -> void:
	player.knocked_out()

func _draw_pieces() -> void:
	var t := RaceManager.race_time()
	var art := Nes.sheet_of("pieces")
	for cell in _landed:
		var spot := Rect2(Vector2(LEFT + cell.x, cell.y) * TILE, Vector2(TILE, TILE))
		_art.draw_texture_rect_region(art, spot, Rect2(_landed[cell] * TILE, 0, TILE, TILE))
		if _flashing.has(cell.y) and int(t * 14.0) % 2 == 0:
			_art.draw_rect(spot, Color.WHITE)
	for i in range(_landed_count, pieces.size()):
		var piece: Dictionary = pieces[i]
		if t < piece.at:
			break
		# Where it's going to land, on the pile as it is now
		if piece.lands - t < WARNING and int((piece.lands - t) * 8.0) % 2 == 0:
			var early := 0
			for j in range(_next_event, _events.size()):
				if _events[j].t > piece.lands:
					break
				if _events[j].has("rows"):
					early += _events[j].rows.filter(func(r): return r >= piece.row).size()
			for cell in piece.cells:
				_art.draw_rect(Rect2(Vector2(LEFT + piece.col + cell.x, piece.row - early + cell.y) * TILE + Vector2(2, 2),
					Vector2(12, 12)), Color(1, 1, 1, 0.55), false, 2.0)
		var at := _place(piece, t).round()
		for cell in piece.cells:
			_art.draw_texture_rect_region(art, Rect2(at + Vector2(cell * TILE), Vector2(TILE, TILE)), Rect2(piece.color * TILE, 0, TILE, TILE))
