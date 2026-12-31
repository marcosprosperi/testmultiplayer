extends SceneTree
## "Trapecios" with a person's keys:
##   godot --headless --path . -s tools/tests/circus.gd -- --port=N

var fails := 0

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	fails += 0 if ok else 1

func tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)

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
	players_manager.set_playlist([28])
	current_scene.start_game()
	while not race.can_move():
		await process_frame
	var me = current_scene.players.get_node("1")
	var level = race.current_level
	# How long, of each swing, letting go takes you to the next one without steering
	var tight := INF
	for i in level.trapezes.size() - 1:
		if level.trapezes[i + 1].x - level.trapezes[i].x > 260.0:
			continue
		var good := 0
		for n in 600:
			level._now = n / 30.0
			var speed: Vector2 = level.bar_speed(i, level._now) + Vector2(0, level.LET_GO)
			good += 1 if speed.x > 0.0 and level._foresee(level._hanging(i, level._now), speed, 0.0, i, false) == 3 else 0
		var each: float = good / 30.0 / (20.0 / (TAU / level.PACE))
		tight = minf(tight, each)
		print("     trapeze %d: %.2f s of each swing" % [i, each])
	check(tight > 0.1, "there's always a moment to let go")
	await create_timer(0.1).timeout
	# Grab one in the air
	# (on a busy PC the bar moves on by the clock while the game stutters: try again)
	for go in 10:
		me.position = level._hanging(1, level._now) + Vector2(0, -2)
		me.velocity = Vector2.ZERO
		for n in 4:
			await physics_frame
		if me.toy.x == 2.0:
			break
	check(me.toy.x == 2.0, "grabs the bar")
	var far := 0.0
	for n in 90:
		await physics_frame
		far = maxf(far, me.position.distance_to(level._hanging(1, level._now)))
	check(far < 2.0 and me.toy.x == 2.0, "stays on it as it swings (%.1f px)" % far)
	# Let go when it goes forward
	while level.turning(1, level._now) < 1.5:
		await physics_frame
	await tap("jump")
	check(me.toy.x == 0.0 and me.velocity.x > 60.0 and me.velocity.y < -80.0, "lets go forward and up %s" % me.velocity)
	# Trampoline: back up to the bars
	me.position = Vector2(level.trampolines[4].x, 520)
	me.velocity = Vector2(0, 200)
	level._states.erase(me.name)
	var top := INF
	for n in 70:
		await physics_frame
		top = minf(top, me.position.y) if me.velocity.y < 0.0 or top < INF else INF
	check(top < 450.0, "the trampoline sends you up (to %.0f)" % top)
	# Keys steer in the air
	me.position = Vector2(level.trampolines[5].x, 540)
	me.velocity = Vector2(0, 200)
	level._states.erase(me.name)
	Input.action_press("right")
	for n in 40:
		await physics_frame
	Input.action_release("right")
	check(me.position.x > level.trampolines[5].x + 30.0, "the keys steer in the air (%.0f px)" % (me.position.x - level.trampolines[5].x))
	# The lions
	me.position = Vector2(level.stands[1].x + 34.0, level.stands[1].z - 2.0)
	me.velocity = Vector2.ZERO
	me.toy = Vector2.ZERO
	level._states.erase(me.name)
	await create_timer(0.4).timeout
	me.position = Vector2(level.trapezes[4].x - 60.0, 540)
	await create_timer(1.3).timeout
	check(me.position.distance_to(Vector2(level.stands[1].x + 32.0, level.stands[1].z)) < 40.0, "back at the flag after the lions %s" % me.position)
	# A portal takes you off the bar
	me.position = level._hanging(3, level._now)
	me.velocity = Vector2.ZERO
	for n in 4:
		await physics_frame
	var hung: bool = me.toy.x == 4.0
	me.position = Vector2(level.stands[2].x + 40.0, level.stands[2].z - 2.0)
	await create_timer(0.3).timeout
	check(hung and me.toy == Vector2.ZERO and absf(me.position.x - level.stands[2].x - 40.0) < 5.0, "a portal takes you off the bar")
	check(level.burns(level.ring_at(0, 1.0) + Vector2(0, 12.0 - level.RING.y), 1.0) and not level.burns(level.ring_at(0, 1.0) + Vector2(0, 12), 1.0), "the rim burns, the middle doesn't")
	print("ALL AS EXPECTED" if fails == 0 else "SOME FAILED")
	quit()
