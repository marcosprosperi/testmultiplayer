class_name PumpUp extends Arena

## Everybody blows up a balloon that looks like them: up and down, up and
## down on the pump, as fast as you can. It loses air if you stop. The first
## one full wins.

const STROKES := 78.0       # pump strokes for a full balloon
const LEAK := 0.022         # part of it lost per second, once you stop
const REST := 0.45
const CELL := Vector2(120, 122)

var _rest := {}
var _next := {}
var _handles := {}
var _flying := {}

func help_text() -> String:
	return "Inflá el tuyo primero: %s y %s, una y otra, lo más rápido que puedas" % [Settings.key_name("up"), Settings.key_name("down")]

func name_height() -> float:
	return 34.0

func points_for(_score: int) -> int:
	return 0

func score_note(_score: int) -> String:
	return ""

func measure(player: Node2D) -> float:
	return player.toy.x

func score_of(id: int) -> int:
	for player in get_tree().get_nodes_in_group("player"):
		if player.name.to_int() == id:
			return 100 if RaceManager.has_finished(id) and player.toy.x > 0.99 else floori(player.toy.x * 100.0)
	return 0

func score_text(score: int) -> String:
	return "%d%%" % score

func on_respawn(player: Player) -> void:
	_rest.erase(player.name)
	_flying.erase(player.name)

func drive(player: Player, delta: float) -> bool:
	player.velocity = Vector2.ZERO
	player.animated_sprite_2d.play("idle")
	player.animated_sprite_2d.scale.x = 1.0
	if not RaceManager.can_move() or RaceManager.has_finished(player.name.to_int()):
		return true
	var up := false
	var down := false
	if player.brain:
		var left: float = _next.get(player.name, randf_range(0.2, 0.5)) - delta
		if left <= 0.0:
			up = player.toy.y < 0.5
			down = not up
			left = randf_range(0.085, 0.15) / clampf(player.brain.skill, 0.5, 1.2)
		_next[player.name] = left
	elif not Settings.menu_open:
		up = Input.is_action_just_pressed("up")
		down = Input.is_action_just_pressed("down")
	_rest[player.name] = _rest.get(player.name, 0.0) + delta
	var toy := player.toy
	if up and toy.y < 0.5:
		toy.y = 1.0
		_rest[player.name] = 0.0
	elif down and toy.y > 0.5:
		toy.y = 0.0
		toy.x = minf(toy.x + 1.0 / STROKES, 1.0)
		_rest[player.name] = 0.0
		if player.is_local():
			Sfx.play("flap", -6.0)
	elif _rest[player.name] > REST:
		toy.x = maxf(toy.x - LEAK * delta, 0.0)
	player.toy = toy
	if toy.x >= 1.0 and not player.get_meta("full", false):
		player.set_meta("full", true)
		reach_the_end(player)
	elif toy.x < 1.0:
		player.set_meta("full", false)
	return true

func pose_of(player: Player) -> String:
	return "pump_up" if player.toy.y > 0.5 else "pump_down"

func draw_on(player: Player) -> void:
	var id := player.name.to_int()
	var now := Time.get_ticks_msec() / 1000.0
	# The handle goes smoothly after the hands
	var handle := move_toward(_handles.get(player.name, 0.0), player.toy.y, get_process_delta_time() * 14.0)
	_handles[player.name] = handle
	var pump := Vector2(17, 0)
	Nes.stamp(player, "handle", 0, pump + Vector2(0, -4 - roundf(handle * 7.0)))
	Nes.stamp(player, "pump", 0, pump)
	var size: float = player.toy.x
	var doll := Vector2(62, 0)
	var full: bool = RaceManager.has_finished(id) and size > 0.99
	var tint := PlayersManager.color_of(id)
	if not full:
		_flying.erase(player.name)
		var hose := PackedVector2Array([pump + Vector2(6, -2), pump + Vector2(14, -1), doll + Vector2(-8, -1), doll + Vector2(0, -2)])
		player.draw_polyline(hose, Color.BLACK, 4.0)
		player.draw_polyline(hose, Color("#f83800"), 2.0)
	else:
		# Off it goes
		var since: float = now - _flying.get_or_add(player.name, now)
		doll += Vector2(sin(since * 2.2) * 5.0, -minf(since * since * 26.0, 400.0))
	# It swells with each stroke, and trembles when it's about to be full
	var puff := 1.0 + (1.0 - handle) * 0.03
	if size > 0.85 and not full:
		doll.x += (int(now * 24.0) % 2) * 1.0
	Nes.stamp(player, "doll", clampi(roundi(size * 9.0), 0, 9), doll.round(), false, Vector2(puff, 2.0 - puff), Nes.runner(tint, "doll"))
	# How full it is
	var bar := Rect2(-12, 5, 104, 6)
	player.draw_rect(bar, Color.BLACK)
	player.draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2(roundf(102 * size), 4)), tint)
