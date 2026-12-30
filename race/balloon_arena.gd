class_name BalloonArena extends Arena

## A balloon level, after Balloon Fight: one screen, no finish line. Racers fly
## by flapping, and whoever has the most balloons when the time is up wins.
## Balloons rise from the ground (red 1, gold 3), hens hang from theirs (2, only
## by dropping on it), and popping another racer's is worth 1.
##
## What shows up, where and when is worked out from the same seed on every
## screen and moves with the race clock, so only what's already been taken
## travels over the network. See BalloonFlight for how racers move.

## You leave the screen completely before coming back on the other side
const MARGIN := 8.0
const WATER_Y := 250.0
const TOP := 20.0           # the board covers above this
const TILE := 16
const POINTS = {"red": 1, "gold": 3, "hen": 2}
## What popping another racer's balloon is worth
const RIVAL_POINTS := 1
const BALLOON_EVERY := 0.85
const GOLD_EVERY := 9.0
const INFLATE := 0.6        # seconds a balloon takes to blow up (can't be taken yet)
const STAY := 5.0           # and how long it waits when something stops it
const HEN_SPEED := 38.0
const SPARK_TIME := 7.0
const SPARK_SPEED := 74.0
const CLOUD_WARNING := 1.2
const FISH_WARNING := 1.1
const FISH_AIR := 1.1
const FISH_JUMP := 66.0

@export var schedule_seed := 1
@export var clouds := PackedVector2Array()
## Seconds between hens, sparks and fish (0: none)
@export var hen_every := 0.0
@export var spark_every := 0.0
@export var fish_every := 0.0

# [{kind, at (when), x, ...}]: what can be popped, in order of appearance
var floaters: Array = []
# index -> true. The server decides who got each one
var taken := {}
var _sparks: Array = []     # [{at, cloud, path}]
var _fish: Array = []       # [{at, x}]
var _solid := {}            # tiles in the way
var _front: Node2D
var _sky: Node2D           # the clouds, behind everybody

func _ready() -> void:
	for cell in $TileMapLayer.get_used_cells():
		_solid[cell] = true
	_plan()
	_sky = Node2D.new()
	_sky.z_index = -1
	_sky.draw.connect(_draw_clouds)
	add_child(_sky)
	_front = Node2D.new()
	_front.z_index = 1
	_front.draw.connect(_draw_front)
	add_child(_front)
	super()
	if not multiplayer.is_server():
		_request_taken.rpc_id(1)

func _process(_delta: float) -> void:
	_front.queue_redraw()
	_sky.queue_redraw()

func drive(player: Player, delta: float) -> bool:
	player.flight.update(delta)
	return true

func draw_on(player: Player) -> void:
	player.flight.draw()

func pose_of(player: Player) -> String:
	return player.flight.pose()

func on_respawn(player: Player) -> void:
	player.flight.reset()

func name_height() -> float:
	return 52.0

func score_note(score: int) -> String:
	return "+%d globos" % score

func help_text() -> String:
	return "%s: aletear  ·  Juntá globos y pinchá los ajenos cayéndoles encima" % Settings.key_name("jump")

func solid_at(at: Vector2) -> bool:
	return _solid.has(Vector2i((at / TILE).floor()))

# --- What shows up and when ------------------------------------------------------

func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = schedule_seed
	var shafts := _shafts()
	var room := 0.0
	for shaft in shafts:
		room += shaft.bottom - shaft.top
	var next_gold := GOLD_EVERY
	var at := 0.3
	while at < duration - 2.0:
		# Taller shafts get more of them
		var pick := rng.randf() * room
		var shaft: Dictionary = shafts[0]
		for option in shafts:
			shaft = option
			pick -= option.bottom - option.top
			if pick <= 0.0:
				break
		var gold := at >= next_gold
		if gold:
			next_gold += GOLD_EVERY
		floaters.append({"kind": "gold" if gold else "red", "at": at, "x": shaft.x, "bottom": shaft.bottom,
			"top": shaft.top, "speed": rng.randf_range(38, 46) if gold else rng.randf_range(20, 30),
			"sway": rng.randf() * TAU})
		at += BALLOON_EVERY * rng.randf_range(0.7, 1.3)
	at = hen_every * 0.6
	while hen_every > 0.0 and at < duration - 6.0:
		floaters.append({"kind": "hen", "at": at, "side": 1 if rng.randf() < 0.5 else -1,
			"y": rng.randf_range(84, 200), "sway": rng.randf() * TAU})
		at += hen_every * rng.randf_range(0.8, 1.2)
	at = spark_every
	while spark_every > 0.0 and not clouds.is_empty() and at < duration - 3.0:
		var cloud := rng.randi() % clouds.size()
		var angle: float = [0.25, 0.4, 0.6, 0.75][rng.randi() % 4] * PI
		_sparks.append({"at": at, "cloud": cloud, "path": _spark_path(clouds[cloud] + Vector2(0, 4), Vector2.from_angle(angle))})
		at += spark_every * rng.randf_range(0.8, 1.2)
	at = fish_every
	while fish_every > 0.0 and at < duration - 2.0:
		var x := rng.randf_range(24, WIDTH - 24)
		while solid_at(Vector2(x - 12, WATER_Y)) or solid_at(Vector2(x + 12, WATER_Y)):
			x = rng.randf_range(24, WIDTH - 24)
		_fish.append({"at": at, "x": x})
		at += fish_every * rng.randf_range(0.7, 1.3)

# Columns of open air a balloon can go up: from a floor (or the water) to
# whatever is above it
func _shafts() -> Array:
	var shafts := []
	for col in range(1, 29):
		var bottom := -1.0
		for row in range(16, -2, -1):
			var free := row * TILE < WATER_Y and not range(col - 1, col + 2).any(func(c): return _solid.has(Vector2i(c, row)))
			if free and row >= 0:
				if bottom < 0.0:
					bottom = minf((row + 1) * TILE, WATER_Y)
				continue
			if bottom > 0.0:
				var top := (row + 1.0) * TILE if row >= 0 else -40.0
				if bottom - top >= 64.0:
					shafts.append({"x": col * TILE + 8.0, "bottom": bottom, "top": top})
			bottom = -1.0
	return shafts

# A spark bounces off everything. Worked out beforehand, step by step
func _spark_path(from: Vector2, way: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	var at := from
	for i in int(SPARK_TIME * 60.0):
		var step := way * SPARK_SPEED / 60.0
		var side := at + Vector2(step.x + signf(step.x) * 5.0, 0)
		if side.x < 0.0 or side.x > WIDTH or solid_at(side):
			way.x = -way.x
		var ahead := at + Vector2(0, step.y + signf(step.y) * 5.0)
		if ahead.y < TOP or ahead.y > WATER_Y or solid_at(ahead):
			way.y = -way.y
		at += way * SPARK_SPEED / 60.0
		path.append(at)
	return path

# --- Where things are ------------------------------------------------------------

## Where a floater is at race time t (the bottom of its drawing), or INF when
## it isn't there
func floater_at(index: int, t: float) -> Vector2:
	var one: Dictionary = floaters[index]
	var age: float = t - one.at
	if age < 0.0 or taken.has(index):
		return Vector2.INF
	if one.kind == "hen":
		var x := age * HEN_SPEED - 24.0
		if x > WIDTH + 24.0:
			return Vector2.INF
		return Vector2(x if one.side > 0 else WIDTH - x, one.y + sin(age * 1.7 + one.sway) * 16.0)
	var rise: float = maxf(age - INFLATE, 0.0) * one.speed
	var lowest: float = one.bottom - 1.0
	var highest: float = one.top + 29.0
	if rise > lowest - highest + STAY * one.speed or lowest - rise < TOP:
		return Vector2.INF
	return Vector2(one.x + sin(age * 2.0 + one.sway) * 5.0, maxf(lowest - rise, highest))

## The middle of a balloon hanging from `foot`
func middle_of(kind: String, foot: Vector2) -> Vector2:
	return foot + Vector2(0, -33 if kind == "hen" else -19)

func can_take(index: int, t: float) -> bool:
	return t - floaters[index].at > INFLATE

## Middles of everything that hurts to touch at race time t
func dangers_at(t: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for spark in _sparks:
		var i := int((t - spark.at) * 60.0)
		if t >= spark.at and i < spark.path.size():
			out.append(spark.path[i])
	for fish in _fish:
		var up := _fish_height(fish, t)
		if up > 0.0:
			out.append(Vector2(fish.x, WATER_Y + 10 - up))
	return out

func _fish_height(fish: Dictionary, t: float) -> float:
	var f: float = (t - fish.at) / FISH_AIR
	return FISH_JUMP * 4.0 * f * (1.0 - f) if f > 0.0 and f < 1.0 else 0.0

# --- Who gets what ---------------------------------------------------------------

## Called by whoever moves the racer that touched it
func take(index: int, id: int) -> void:
	if multiplayer.is_server():
		_give(index, id)
	else:
		_request_take.rpc_id(1, index)

@rpc("any_peer", "reliable")
func _request_take(index: int) -> void:
	if multiplayer.is_server():
		_give(index, multiplayer.get_remote_sender_id())

func _give(index: int, id: int) -> void:
	if index < 0 or index >= floaters.size() or taken.has(index) or not _scoring(id) \
			or RaceManager.race_time() < floaters[index].at:
		return
	var points: int = POINTS[floaters[index].kind]
	_took.rpc(index, id, points)
	RaceManager.collect_coin(id, points)

func _scoring(id: int) -> bool:
	return RaceManager.state == RaceManager.State.RACING and PlayersManager.has_player(id) and not RaceManager.has_finished(id)

@rpc("authority", "call_local", "reliable")
func _took(index: int, id: int, points: int) -> void:
	var kind: String = floaters[index].kind
	var foot := floater_at(index, RaceManager.race_time())
	taken[index] = true
	if foot != Vector2.INF:
		var color := Color("#f8b800") if kind == "gold" else (Color("#3cbcfc") if kind == "hen" else Color("#f83800"))
		_burst(middle_of(kind, foot), color, id, points)

@rpc("any_peer", "reliable")
func _request_taken() -> void:
	if multiplayer.is_server():
		_sync_taken.rpc_id(multiplayer.get_remote_sender_id(), taken)

@rpc("authority", "reliable")
func _sync_taken(what: Dictionary) -> void:
	taken.merge(what)

## `by` dropped on another racer's balloons: whoever moves that one takes a
## balloon off (unless nothing can hurt them right now)
func land_on(victim: Player, by: int) -> void:
	if victim.is_multiplayer_authority():
		victim.flight.lose_balloon(self, by)
	else:
		_landed_on.rpc_id(victim.get_multiplayer_authority(), victim.name.to_int(), by)

@rpc("any_peer", "reliable")
func _landed_on(victim: int, by: int) -> void:
	# (the server speaks for the bots)
	if multiplayer.get_remote_sender_id() != (1 if by < 0 else by) or not _scoring(victim):
		return
	for player in get_tree().get_nodes_in_group("player"):
		if player.name.to_int() == victim and player.is_multiplayer_authority():
			player.flight.lose_balloon(self, by)

## A racer lost a balloon to another one (0: to a hen). Called by whoever moves
## the one who lost it
func report_pop(victim: int, by: int) -> void:
	if multiplayer.is_server():
		_popped_by(victim, by)
	else:
		_request_pop.rpc_id(1, by)

@rpc("any_peer", "reliable")
func _request_pop(by: int) -> void:
	if multiplayer.is_server():
		_popped_by(multiplayer.get_remote_sender_id(), by)

func _popped_by(victim: int, by: int) -> void:
	var points := RIVAL_POINTS if by != 0 and by != victim and _scoring(by) else 0
	_show_pop.rpc(victim, by, points)
	if points > 0:
		RaceManager.collect_coin(by, points)

@rpc("authority", "call_local", "reliable")
func _show_pop(victim: int, by: int, points: int) -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if player.name.to_int() == victim:
			_burst(player.global_position + Vector2(0, -28), PlayersManager.color_of(victim), by, points)

# The one who scored hears it louder
func _burst(at: Vector2, color: Color, id: int, points: int) -> void:
	var mine := id == multiplayer.get_unique_id()
	Sfx.play("pop", 0.0 if mine else -12.0)
	Fx.spawn(Fx.SPARKLE, at, color)
	Fx.spawn(Fx.STOMP, at, color)
	if points > 0:
		if mine:
			Sfx.play("coin", -6.0)
		Fx.spawn("+%d" % points, at, PlayersManager.color_of(id))

# --- Drawing ---------------------------------------------------------------------

func _draw_clouds() -> void:
	var t := RaceManager.race_time()
	var next := {}      # the clouds light up before letting a spark go
	for spark in _sparks:
		if t > spark.at - CLOUD_WARNING and t < spark.at + 0.3 and t > 0.0:
			next[spark.cloud] = true
	for i in clouds.size():
		var lit: bool = next.has(i) and Nes.frame(2, 10.0) == 1
		Nes.stamp(_sky, "thundercloud", 1 if lit else 0, clouds[i] + Vector2(1 if lit else 0, 4))

func _draw_front() -> void:
	var t := RaceManager.race_time()
	if t <= 0.0:
		return
	for i in floaters.size():
		var foot := floater_at(i, t)
		if foot == Vector2.INF:
			continue
		var one: Dictionary = floaters[i]
		var age: float = t - one.at
		foot = foot.round()
		if one.kind == "hen":
			Nes.stamp(_front, "flying_hen", Nes.frame(2, 6.0), foot, one.side < 0)
			continue
		# About to go: it blinks
		var left: float = (one.bottom - one.top - 30.0) / one.speed + STAY + INFLATE - age
		if left < 1.5 and int(left * 10) % 2 == 0:
			continue
		var size := clampf(age / INFLATE, 0.2, 1.0)
		Nes.stamp(_front, "float", 1 if one.kind == "gold" else 0, foot, false, Vector2(size, size))
		if one.kind == "gold":
			Nes.stamp(_front, "glint", Nes.frame(2, 6.0), foot + Vector2(6, -20))
	for spark in _sparks:
		var i := int((t - spark.at) * 60.0)
		if t >= spark.at and i < spark.path.size() and (i < spark.path.size() - 60 or i % 6 < 3):
			Nes.stamp(_front, "spark", Nes.frame(2, 12.0), spark.path[i].round() + Vector2(0, 6))
	for fish in _fish:
		var up := _fish_height(fish, t)
		if up > 0.0:
			var falling: bool = t - fish.at > FISH_AIR / 2.0
			Nes.stamp(_front, "fish", 0, Vector2(fish.x, WATER_Y + 18 - up - (16 if falling else 0)).round(), false,
				Vector2(1, -1) if falling else Vector2.ONE)
		elif t > fish.at - FISH_WARNING and t < fish.at:
			for i in 3:
				var rise := fposmod(t * 14.0 + i * 4.0, 12.0)
				Nes.glow(_front, Vector2(fish.x - 8 + i * 8, WATER_Y - rise + 3).round(), 2, Color.WHITE)
