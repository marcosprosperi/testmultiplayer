extends SceneTree
## A whole game of Líneas (the well where full lines are cleared) with 7 bots:
## who falls, who makes it, and whether the places come out right (whoever
## falls first is last, and those who make it go first).
##
##   godot --headless --path . -s tools/tests/line_well.gd -- [--port=N]
##
## No class names here: this script is compiled before the game's autoloads

var fails := 0

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	fails += 0 if ok else 1

func _initialize() -> void:
	var race = root.get_node("RaceManager")
	var players_manager = root.get_node("PlayersManager")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.8).timeout
	current_scene.host_button.pressed.emit()
	await create_timer(0.6).timeout
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = "Host"
	lobby._on_color_pressed(0)
	lobby._on_confirm_pressed()
	await create_timer(0.4).timeout
	players_manager.set_bots_enabled(true)
	players_manager.set_playlist([26, 0])
	current_scene.start_game()
	while not race.can_move():
		await process_frame
	var me = current_scene.players.get_node("1")
	# (the host plays too: with only bots left the race is cut short)
	me.brain = load("res://race/bot_brain.gd").new(me, 1.0)
	var results: Array = []
	race.results_shown.connect(func(r, _final): results.append_array(r))
	var level = race.current_level
	var arrived: Array = []
	var fallen: Array = []
	var inside := 0
	var start := Time.get_ticks_msec()
	while results.is_empty() and Time.get_ticks_msec() - start < 110000:
		await physics_frame
		for id in race.out_order:
			if not fallen.has(id):
				fallen.append(id)
				print("     %.1f s: %d squashed" % [race.race_time(), id])
		for id in race.finish_order:
			if not arrived.has(id) and not fallen.has(id):
				arrived.append(id)
				print("     %.1f s: %d made it" % [race.race_time(), id])
		# Nobody ends up inside a block
		for player in get_nodes_in_group("player"):
			var cell = Vector2i(floori(player.global_position.x / 16.0) - 5, floori((player.global_position.y - 7.0) / 16.0))
			if level._landed.has(cell) and not race.has_finished(player.name.to_int()):
				inside += 1
	var order = results.map(func(r): return r.id)
	fallen.reverse()
	check(not results.is_empty(), "it ends")
	check(order == arrived + fallen, "places %s" % [order])
	check(fallen.size() < 8, "it can be climbed (%d made it)" % arrived.size())
	check(inside < 30, "nobody inside the blocks (%d frames)" % inside)
	check(results.filter(func(r): return r.id in fallen).all(func(r): return r.note == "aplastado"), "the table says who was squashed")
	race.accept_next()
	while not race.can_move() or race.round_index == 0:
		await process_frame
	await create_timer(0.5).timeout
	check(race.out_order.is_empty() and me.animated_sprite_2d.visible and not me._dying, "back for the next race")
	print("ALL AS EXPECTED" if fails == 0 else "SOME FAILED")
	quit()
