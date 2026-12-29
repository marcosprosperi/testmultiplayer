extends SceneTree
## The new enemies one at a time against a real player: do they hurt, get
## squashed or throw you up as they should?
##   godot --headless --path . -s tools/tests/enemies.gd -- 0 (or 11, 13) [--port=N]
## (level index: 0 snail, hen and ram; 11 monkey and crocodile; 13 golem)
## No class names here: this script is compiled before the game's autoloads

var race
var me
var failed := 0

func check(what: String, ok: bool, detail = "") -> void:
	print("%s %s %s" % ["ok  " if ok else "FAIL", what, detail])
	if not ok:
		failed += 1

func enter(index: int) -> Node:
	root.get_node("PlayersManager").set_playlist([index])
	current_scene.start_game()
	while not race.can_move():
		await process_frame
	me = current_scene.players.get_node("1")
	return race.current_level

func first(level: Node, prefix: String) -> Node:
	return level.get_node("Hazards/%s1" % prefix)

func put(at: Vector2) -> void:
	me.global_position = at
	me.velocity = Vector2.ZERO
	await physics_frame

## Drops the player on it; how high above it do they get, and alive?
func drop_on(enemy: Node, height: float) -> float:
	me._safe_left = 0.0
	await put(enemy.global_position + Vector2(0, -height))
	var top := INF
	var landed := false
	for i in 100:
		await physics_frame
		if me._dying:
			return -1.0
		landed = landed or me.velocity.y < -100.0
		if landed:
			top = minf(top, me.global_position.y)
	return enemy._origin.y - top

## Stands there until something hurts
func hurt_within(seconds: float) -> bool:
	me._safe_left = 0.0
	for i in int(seconds * 60):
		await physics_frame
		if me._dying:
			return true
	return false

func _initialize() -> void:
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.8).timeout
	race = root.get_node("RaceManager")
	current_scene.host_button.pressed.emit()
	await create_timer(0.6).timeout
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = "Host"
	lobby._on_color_pressed(0)
	lobby._on_confirm_pressed()
	await create_timer(0.4).timeout
	root.get_node("PlayersManager").set_bots_enabled(false)
	var level_index = int(OS.get_cmdline_user_args()[0])
	var level = await enter(level_index)
	match level_index:
		0:
			var up = await drop_on(first(level, "Snail"), 60)
			check("the snail throws you up to the high road (128 px)", up > 136, "%.0f px" % up)
			var hen = first(level, "Hen")
			up = await drop_on(hen, 60)
			check("a hen gets squashed", up > 20 and hen._dead, "%.0f px" % up)
			var ram = first(level, "Ram")
			await put(ram._origin + Vector2(ram.travel.length() * 0.5, 0))
			check("the ram runs you over", await hurt_within(6.0))
		11:
			var monkey = first(level, "Thrower")
			await put(monkey.global_position + monkey.aim)
			check("a coconut lands on you", await hurt_within(4.0))
			await create_timer(1.8).timeout
			var croc = first(level, "Croc")
			await put(croc.global_position + Vector2(24, -2))
			check("the crocodile opens its mouth under you", await hurt_within(5.0))
		13:
			var golem = first(level, "Golem")
			var up = await drop_on(golem, 90)
			check("the golem's head bounces you", up > 80, "%.0f px" % up)
			await put(golem.global_position + Vector2(-100, 0))
			check("the golem's wave gets you", await hurt_within(4.0))
	print("ENEMIES %s" % ("all as expected" if failed == 0 else "%d failed" % failed))
	quit(1 if failed else 0)
