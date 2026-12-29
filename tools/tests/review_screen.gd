extends SceneTree

func capture(label: String):
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://tools/revision/" + label + ".png")

func _initialize():
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(1.4).timeout
	await capture("menu")
	current_scene.settings_menu.open()
	current_scene.settings_menu.keys_tab.pressed.emit()
	await create_timer(0.3).timeout
	await capture("keys")
	current_scene.settings_menu.back_button.pressed.emit()
	current_scene.host_button.pressed.emit()
	await create_timer(1.0).timeout
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = "Luna"
	lobby._on_color_pressed(0)
	lobby._on_confirm_pressed()
	await create_timer(0.6).timeout
	root.get_node("PlayersManager").set_bots_enabled(true)
	root.get_node("PlayersManager").set_playlist([0])
	current_scene.start_game()
	await create_timer(0.5).timeout
	while root.get_node("RaceManager").countdown_value != 1:
		await process_frame
	await create_timer(0.75).timeout
	await capture("grid")
	Input.action_press("right")
	while not root.get_node("RaceManager").can_move():
		await process_frame
	await physics_frame
	await physics_frame
	var local = get_nodes_in_group("player").filter(func(p): return p.is_local())[0]
	print("Launch boost: ", local._launch_left > 0)
	await create_timer(1.35).timeout
	await capture("race")
	Input.action_release("right")
	current_scene.return_to_lobby()
	await create_timer(0.5).timeout
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	await create_timer(0.4).timeout
	quit()
