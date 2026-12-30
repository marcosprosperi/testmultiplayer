extends SceneTree
## A whole race of one of the levels with their own rules (indexes 20 to 27)
## between a host and a guest on the same PC, both played by the bots' brain:
## do the two screens agree about who did what? Run one of each:
##
##   godot --headless --path . -s tools/tests/stages.gd -- host 20 --port=N &
##   godot --headless --path . -s tools/tests/stages.gd -- client 20 --port=N
##
## No class names here: this script is compiled before the game's autoloads

var fails := 0

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	fails += 0 if ok else 1

func _initialize() -> void:
	var role: String = OS.get_cmdline_user_args()[0]
	var index := int(OS.get_cmdline_user_args()[1])
	var race = root.get_node("RaceManager")
	var players_manager = root.get_node("PlayersManager")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(1.0).timeout
	if role == "host":
		current_scene.host_button.pressed.emit()
	else:
		await create_timer(0.7).timeout
		root.get_node("NetworkManager").join_game("127.0.0.1")
	await create_timer(1.8).timeout
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = role
	lobby._on_color_pressed(0 if role == "host" else 1)
	lobby._on_confirm_pressed()
	await create_timer(1.0).timeout
	if role == "host":
		players_manager.set_bots_enabled(false)
		players_manager.set_playlist([index, 0])
		current_scene.start_game()
	while not race.can_move():
		await process_frame
	var me = current_scene.players.get_node(str(root.multiplayer.get_unique_id()))
	var other = get_nodes_in_group("player").filter(func(p): return p != me)[0]
	me.brain = load("res://race/bot_brain.gd").new(me, 1.0)
	var level = race.current_level
	var seen := {}
	var ball := false
	var start := Time.get_ticks_msec()
	while race.waiting_for().is_empty() and Time.get_ticks_msec() - start < 100000:
		await physics_frame
		seen[other.pose] = true
		ball = ball or other.toy != Vector2.ZERO
	var coins = race.finish_order.map(func(id): return race.coins_of(id))
	print("     %s: finish order %s, coins %s, the other's poses %s" % [race.level_title, race.finish_order, coins, seen.keys()])
	check(not race.waiting_for().is_empty(), "it ends (%d s)" % ((Time.get_ticks_msec() - start) / 1000.0))
	if index in [24, 25]:
		check(ball, "the other's ball or balloon is seen here")
	if index == 24:
		check(race.coins_of(me.name.to_int()) > 5 and race.coins_of(other.name.to_int()) > 5, "both score")
	else:
		check(race.finish_order.size() == 2, "both make it")
	if index == 21:
		check(not level.broken.is_empty(), "there's broken ice (%d)" % level.broken.size())
	if index == 27:
		check(level.get_node("Hazards/Gate")._dead, "the big totem is broken here too")
	print("SAME? ", race.finish_order, coins, " out ", race.out_order)
	await create_timer(2.5).timeout
	check(race.waiting_for().size() == 2, "both have to accept the next one")
	print("ALL AS EXPECTED" if fails == 0 else "SOME FAILED")
	await create_timer(1.0).timeout
	quit()
