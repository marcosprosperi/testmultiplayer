extends SceneTree
func _initialize() -> void:
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.8).timeout
	current_scene.host_button.pressed.emit()
	await create_timer(1.0).timeout
	var lobby = current_scene.get_node("Lobby")
	var manager = root.get_node("PlayersManager")
	manager.set_playlist([13,14,15,16])
	lobby.levels_button.pressed.emit()
	var scroll = lobby.get_node("%LevelScroll")
	var cards = lobby.level_cards
	await snapshot("levels")
	print("panel ",lobby.levels_panel.get_global_rect()," scroll ",scroll.size," cards ",cards.size)
	assert(cards.size.y <= scroll.size.y)
	assert(root.get_visible_rect().encloses(lobby.levels_panel.get_global_rect()))
	assert(cards.get_child_count() == 20)
	cards.get_child(16).pressed.emit()
	assert(manager.get_playlist() == [13,14,15])
	cards.get_child(16).pressed.emit()
	assert(manager.get_playlist() == [13,14,15,16])
	lobby.get_node("%AllButton").pressed.emit()
	assert(manager.get_playlist().size() == 20)
	await snapshot("all-levels")
	for i in 8:
		current_scene.levels.append(current_scene.levels[0])
	lobby._refresh_level_rows()
	await process_frame
	await process_frame
	scroll.scroll_vertical = 1000
	await process_frame
	await process_frame
	print("extra tracks ",cards.size, " scroll ",scroll.scroll_vertical)
	assert(scroll.scroll_vertical > 0)
	assert(cards.get_child(-1).get_global_rect().end.y <= scroll.get_global_rect().end.y + 1)
	lobby.get_node("%LevelsDoneButton").pressed.emit()
	assert(not lobby.levels_panel.visible)
	print("PASS")
	quit()

func snapshot(label: String) -> void:
	await create_timer(0.25).timeout
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960,540,Image.INTERPOLATE_LANCZOS)
		img.save_png("res://tools/revision/" + label + ".png")
