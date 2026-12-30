extends SceneTree
## Emboscada, played with the keys: does shooting do what it should?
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
	# A soldier standing on the ground, from the left
	var tin = hazards.get_node("Tin2")
	put.call(tin.global_position + Vector2(-110, 0))
	await hold(["right"], 0.05)
	await hold(["use_item"], 0.6)
	check(tin._dead, "a soldier falls to a shot")
	# Upwards: a rock coming down
	put.call(Vector2(4608 + 206, 640))
	var rocks = hazards.get_children().filter(func(n): return n.name.begins_with("Boulder1"))
	var broken := false
	Input.action_press("up")
	Input.action_press("use_item")
	var until := Time.get_ticks_msec() + 9000
	while not broken and Time.get_ticks_msec() < until:
		await physics_frame
		broken = rocks.any(func(r): return r._dead)
	check(broken, "shooting up breaks a rock")
	check(me.toy.normalized().is_equal_approx(Vector2.UP), "pointing up")
	Input.action_release("up")
	Input.action_release("use_item")
	# The gate: shut, then broken
	var gate = hazards.get_node("Gate")
	put.call(gate.global_position + Vector2(-90, 0))
	await hold(["right"], 0.6)
	check(me.global_position.x < gate.global_position.x, "the big totem shuts the way")
	put.call(gate.global_position + Vector2(-90, 0))
	await create_timer(0.1).timeout
	var start: float = race.race_time()
	Input.action_press("use_item")
	while not gate._dead and race.race_time() < start + 15.0:
		await physics_frame
	Input.action_release("use_item")
	check(gate._dead, "alone it takes %.1f s" % (race.race_time() - start))
	await hold(["right"], 0.7)
	check(me.global_position.x > gate.global_position.x + 24, "and then you can go in")
	# The crate
	put.call(level.crates[0])
	await create_timer(0.1).timeout
	check(level.triple.has(1), "the crate gives three shots at a time")
	level.shots.clear()
	await hold(["use_item"], 0.05)
	check(level.shots.size() == 3, "and it does (%d)" % level.shots.size())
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
	me._safe_left = 0.0
	me.die()
	await create_timer(1.5).timeout
	check(not level.triple.has(1), "losing takes the three shots away")
	print("ALL AS EXPECTED" if fails == 0 else "SOME FAILED")
	quit()
