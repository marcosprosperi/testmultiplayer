extends SceneTree
## Emboscada, played with the keys: soldiers, totems, bridges, river and falls
##
##   godot --headless --path . -s tools/tests/ambush.gd -- [--port=N]
##
## No class names here: this script is compiled before the game's autoloads

var fails := 0

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	fails += 0 if ok else 1

func hold(actions: Array, seconds: float) -> void:
	for a in actions:
		Input.action_press(a)
	await create_timer(seconds).timeout
	for a in actions:
		Input.action_release(a)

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
	players_manager.set_bots_enabled(false)
	players_manager.set_playlist([27])
	current_scene.start_game()
	while not race.can_move():
		await process_frame
	var me = current_scene.players.get_node("1")
	var level = race.current_level
	var hazards = level.get_node("Hazards")
	var put = func(at: Vector2):
		me.global_position = at
		me.velocity = Vector2.ZERO
		me._safe_left = 30.0
	# A soldier: landing on it squashes it
	var tin = hazards.get_node("Tin2")
	put.call(tin.global_position + Vector2(0, -60))
	await create_timer(0.5).timeout
	check(tin._dead and not me._dying, "landing on a soldier squashes it")
	# A totem can be jumped, and touching it hurts
	var totem = hazards.get_node("Totem0")
	put.call(totem.global_position + Vector2(-60, 0))
	await create_timer(0.1).timeout
	Input.action_press("jump")
	await hold(["right"], 0.6)
	Input.action_release("jump")
	check(me.global_position.x > totem.global_position.x + 10, "a totem can be jumped")
	await create_timer(0.4).timeout
	put.call(totem.global_position + Vector2(-2, 0))
	me._safe_left = 0.0
	await create_timer(0.3).timeout
	check(me._dying, "and touching it hurts")
	await create_timer(1.2).timeout
	# The bridge goes a moment after you step on it
	var plank = hazards.get_node("Plank1")
	put.call(plank.global_position + Vector2(24, -4))
	await create_timer(1.3).timeout
	check(me.global_position.y > 670, "the bridge blows up under you")
	# The way into the falls is open
	put.call(Vector2(270 * 16, 640))
	await hold(["right"], 1.4)
	check(me.global_position.x > 4608 + 40, "the way into the falls is open")
	# Up through a ledge
	put.call(Vector2(4608 + 88, 640))
	await create_timer(0.1).timeout
	await hold(["jump"], 0.8)
	await create_timer(0.3).timeout
	check(absf(me.global_position.y - 576.0) < 2.0, "up through a ledge")
	# Wading is slower, and you can get out
	put.call(Vector2(195 * 16, 688))
	await create_timer(0.1).timeout
	var x: float = me.global_position.x
	await hold(["right"], 0.5)
	check(absf(me.global_position.x - x - 75.0) < 12.0, "wading at half the speed (%d px)" % (me.global_position.x - x))
	put.call(Vector2(215 * 16, 688))
	await create_timer(0.1).timeout
	Input.action_press("jump")
	await hold(["right"], 0.8)
	Input.action_release("jump")
	check(me.global_position.y < 641 and me.global_position.x > 217 * 16, "and out onto the bank")
	print("ALL AS EXPECTED" if fails == 0 else "SOME FAILED")
	quit()
