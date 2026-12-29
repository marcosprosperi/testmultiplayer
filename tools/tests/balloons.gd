extends SceneTree
## A balloon level with 7 bots, start to end: how many balloons each one gets,
## how often they're knocked out (and by what), and that the championship
## points match. The host sits on its spot. With a folder, saves a picture
## every 6 s (needs a screen: xvfb-run).
##
##   godot --headless --path . -s tools/tests/balloons.gd -- <level index> [folder] [--port=N]
##
## No class names here: this script is compiled before the game's autoloads

func _initialize() -> void:
	var args = Array(OS.get_cmdline_user_args()).filter(func(a): return not a.begins_with("--"))
	var pictures = args[1] if args.size() > 1 else ""
	var manager = root.get_node("PlayersManager")
	var race = root.get_node("RaceManager")
	# Only the frames of the pictures are drawn: much faster without a GPU
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.8).timeout
	current_scene.host_button.pressed.emit()
	await create_timer(0.6).timeout
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = "Host"
	lobby._on_color_pressed(0)
	lobby._on_confirm_pressed()
	await create_timer(0.4).timeout
	manager.set_bots_enabled(true)
	manager.set_playlist([int(args[0])])
	current_scene.start_game()
	var results = []
	race.results_shown.connect(func(r, _final): results.append_array(r))
	if pictures != "":
		await create_timer(2.0).timeout
		await picture("%s/arena_%s_00.png" % [pictures, args[0]])
	while not race.can_move():
		await process_frame
	var arena = race.arena()
	var players = get_nodes_in_group("player")
	var gone = {}
	var outs = {"danger": 0, "water": 0, "balloons": 0}
	var stuck = {}
	var next_picture := 3.0
	while results.is_empty() and race.race_time() < arena.duration + 5.0:
		await physics_frame
		for p in players:
			if p._dying and not gone.get(p.name, false):
				outs["balloons" if p.balloons <= 0 else ("water" if p.global_position.y > 236 else "danger")] += 1
			gone[p.name] = p._dying
			if p.is_bot():
				var last = stuck.get(p.name, [p.global_position, 0.0])
				if p.global_position.distance_to(last[0]) > 40.0:
					stuck[p.name] = [p.global_position, race.race_time()]
				elif race.race_time() - last[1] > 8.0 and race.can_move():
					print("STUCK %s at %s target %d" % [p.name, p.global_position.round(), p.flight._target])
					stuck[p.name] = [p.global_position, race.race_time()]
				else:
					stuck[p.name] = last
		if pictures != "" and race.race_time() > next_picture:
			await picture("%s/arena_%s_%02d.png" % [pictures, args[0], int(next_picture)])
			next_picture += 6.0
	var seen = arena.floaters.filter(func(f): return f.kind == "hen").size()
	print("RESULT %s: %s, out: %s, taken %d of %d (%d hens)" % [race.level_title,
		", ".join(results.map(func(r): return "%s %d" % [r.name, r.coins])), outs, arena.taken.size(), arena.floaters.size(), seen])
	var last = INF
	for r in results:
		if r.coins != race.coins_of(r.id) or r.total != r.gained + r.coins:
			print("WRONG points: ", r)
	results.sort_custom(func(a, b): return a.position < b.position)
	for r in results:
		if r.coins > last:
			print("WRONG order: ", r)
		last = r.coins
	if pictures != "":
		await create_timer(1.0).timeout
		await picture("%s/arena_%s_end.png" % [pictures, args[0]])
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	await create_timer(0.5).timeout
	quit()

func picture(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
