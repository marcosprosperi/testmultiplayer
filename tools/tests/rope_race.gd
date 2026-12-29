extends SceneTree
## -- 14, 15 or 16 selects Soga lunar, Fundicion or Torre de los ecos.

func _initialize() -> void:
	var hz := Engine.physics_ticks_per_second
	var args := OS.get_cmdline_user_args()
	var index := 14 if args.is_empty() else int(args[0])
	var players_manager = root.get_node("PlayersManager")
	var race = root.get_node("RaceManager")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.8).timeout
	current_scene.host_button.pressed.emit()
	await create_timer(0.6).timeout
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = "Host"
	lobby._on_color_pressed(0)
	lobby._on_confirm_pressed()
	await create_timer(0.4).timeout
	players_manager.set_bots_enabled(false)
	players_manager.set_playlist([index])
	current_scene.start_game()
	while not race.can_move():
		await process_frame
	var player = get_first_node_in_group("player")
	if index != 14:
		var result := await _long_course(player, race, index == 16)
		await _finish_test(result)
		return
	Input.action_press("right")
	while player.position.x < 255:
		await physics_frame
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	var first: Vector2 = player.rope_anchor
	var fixed := first != Vector2.ZERO
	var short := 0.0
	var long := 0.0
	for frame in 3 * hz:
		if frame == hz:
			Input.action_press("up")
		if frame == hz + roundi(hz * 0.25):
			Input.action_release("up")
			short = player.rope_length
			Input.action_press("down")
		if frame == hz + roundi(hz * 0.5):
			Input.action_release("down")
			long = player.rope_length
		await physics_frame
		fixed = fixed and player.rope_anchor == first and player.position.x < 500
	Input.action_release("jump")
	await physics_frame
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	var returned := false
	var shots := 0
	var checkpoints := {}
	var carried := false
	var launch := 0.0
	for frame in 55 * hz:
		await physics_frame
		if player.position.x < 250:
			returned = true
		if not returned:
			continue
		if player.checkpoint != null:
			checkpoints[player.checkpoint] = true
		if launch > 0 and player.rope_anchor == Vector2.ZERO:
			carried = carried or absf(player.velocity.x - launch) < 1.0
			launch = 0.0
		if race.has_finished(1):
			break
		if Input.is_action_pressed("jump"):
			Input.action_release("jump")
			continue
		if player.rope_anchor != Vector2.ZERO:
			if player.position.x > player.rope_anchor.x + 42:
				launch = player.velocity.x
				Input.action_press("jump")
		elif player.rope_target != Vector2.ZERO and (player.is_on_floor() or player.velocity.y > 80):
			Input.action_press("jump")
			shots += 1
	var reeled := short > 0 and short < 90 and long > short + 20
	var passed := fixed and returned and reeled and carried and checkpoints.size() == 3 and shots > 10 and bool(race.has_finished(1))
	print("Fixed ", fixed, " reel ", reeled, " carry ", carried, " respawn ", returned,
		" shots ", shots, " checkpoints ", checkpoints.size(), " finish ", race.has_finished(1))
	await _finish_test(passed)

func _long_course(player, race, tower: bool) -> bool:
	var shots := 0
	var flags := {}
	for frame in 120 * Engine.physics_ticks_per_second:
		await physics_frame
		if race.has_finished(1):
			break
		if player.checkpoint != null:
			flags[player.checkpoint] = true
		var story := floori((641 - player.position.y) / 192.0) if tower else 0
		var direction := 1 if story % 2 == 0 else -1
		Input.action_release("left" if direction == 1 else "right")
		Input.action_press("right" if direction == 1 else "left")
		if Input.is_action_pressed("jump"):
			Input.action_release("jump")
			continue
		if player.rope_anchor != Vector2.ZERO:
			if (player.position.x - player.rope_anchor.x) * direction > 42 and player.position.y - player.rope_anchor.y < 176:
				Input.action_press("jump")
		elif player.rope_target != Vector2.ZERO and (player.is_on_floor() or player.velocity.y > 75):
			Input.action_press("jump")
			shots += 1
	print("Shots ", shots, " flags ", flags.size(), " finish ", race.has_finished(1), " position ", player.position)
	return race.has_finished(1) and flags.size() >= 7 and shots > 30

func _finish_test(passed: bool) -> void:
	Input.action_release("left")
	Input.action_release("right")
	Input.action_release("jump")
	# Audio runs in real time even when physics runs accelerated.
	await create_timer(2).timeout
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	await create_timer(1).timeout
	quit(0 if passed else 1)
