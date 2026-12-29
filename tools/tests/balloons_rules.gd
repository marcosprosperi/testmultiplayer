extends SceneTree
## The rules of the balloon levels, played with keys: flying, going off one
## side and back on the other, taking balloons, popping a rival's, blowing one
## up again, the water, and the end. Also over the network:
##
##   godot --headless --path . -s tools/tests/balloons_rules.gd -- alone
##   ... -- host &  ... -- client       (both at once)
##
## No class names here: this script is compiled before the game's autoloads

var role := ""
var failed := false

func check(what: String, ok: bool, detail = "") -> void:
	failed = failed or not ok
	print("[%s] %s %s %s" % [role, "ok  " if ok else "FAIL", what, detail])

func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0]
	var race = root.get_node("RaceManager")
	var manager = root.get_node("PlayersManager")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(1.0).timeout
	if role == "client":
		await create_timer(0.7).timeout
		root.get_node("NetworkManager").join_game("127.0.0.1")
	else:
		current_scene.host_button.pressed.emit()
	await create_timer(1.8).timeout
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = role
	lobby._on_color_pressed(1 if role == "client" else 0)
	lobby._on_confirm_pressed()
	await create_timer(1.0).timeout
	if role != "client":
		manager.set_bots_enabled(false)
		manager.set_playlist([17])
		current_scene.start_game()
	var results = []
	race.results_shown.connect(func(r, _final): results.append_array(r))
	while not race.can_move():
		await process_frame
	var arena = race.arena()
	var me = current_scene.players.get_node(str(root.multiplayer.get_unique_id()))
	if role == "alone":
		await alone(race, arena, me)
	else:
		await together(race, arena, me)
	if role != "client":
		race._set_deadline(1.0)
	await create_timer(2.5).timeout
	check("it ends with results", not results.is_empty(), results.map(func(r): return "%s %dº +%d +%d" % [r.name, r.position, r.gained, r.coins]))
	print("[%s] %s" % [role, "SOMETHING FAILED" if failed else "ALL AS EXPECTED"])
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	await create_timer(1.0).timeout
	quit()

func put(me, at: Vector2) -> void:
	me.global_position = at
	me.velocity = Vector2.ZERO

func alone(race, arena, me) -> void:
	# Holding the key takes you up; letting go, you come down slowly
	put(me, Vector2(240, 230))
	Input.action_press("jump")
	await create_timer(1.2).timeout
	Input.action_release("jump")
	check("holding the key goes up", me.global_position.y < 170, me.global_position.round())
	put(me, Vector2(176, 60))
	await create_timer(1.0).timeout
	check("falls slowly", me.global_position.y > 120 and me.global_position.y < 190, me.global_position.round())
	# Off the right side, back on the left one
	put(me, Vector2(470, 130))
	Input.action_press("right")
	Input.action_press("jump")
	await create_timer(0.5).timeout
	Input.action_release("right")
	Input.action_release("jump")
	check("comes back on the other side", me.global_position.x < 100, me.global_position.round())
	# From below, a platform sends you back down
	put(me, Vector2(240, 185))
	me.velocity.y = -140
	await create_timer(0.4).timeout
	check("bounces under a platform", me.global_position.y > 150 and me.velocity.y > 0, me.global_position.round())
	# A balloon
	var had = race.coins_of(1)
	for i in arena.floaters.size():
		var foot = arena.floater_at(i, race.race_time())
		if foot != Vector2.INF and arena.can_take(i, race.race_time()) and arena.floaters[i].kind == "red":
			put(me, foot)
			await create_timer(0.1).timeout
			check("takes a balloon", arena.taken.has(i) and race.coins_of(1) > had, race.coins_of(1))
			break
	# A hen: from the side it costs a balloon, from above it's 2 points
	var hen = arena.floaters.find_custom(func(f): return f.kind == "hen")
	while race.race_time() < arena.floaters[hen].at + 2.0:
		await physics_frame
	me._safe_left = 0.0
	put(me, arena.floater_at(hen, race.race_time()) + Vector2(4, 8))
	await create_timer(0.1).timeout
	check("a hen from the side costs a balloon", me.balloons == 1, me.balloons)
	had = race.coins_of(1)
	put(me, arena.floater_at(hen, race.race_time()) + Vector2(0, -36))
	await create_timer(0.1).timeout
	check("from above it's 2 points", race.coins_of(1) >= had + 2 and me.velocity.y < 0, race.coins_of(1))
	# Standing still blows one up
	put(me, Vector2(60, 238))
	await create_timer(2.2).timeout
	check("standing still gets a balloon back", me.balloons == 2, me.balloons)
	# The water
	put(me, Vector2(240, 235))
	await create_timer(0.7).timeout
	check("the water gets you", me._dying)
	await create_timer(1.7).timeout
	check("and you're back with two balloons", not me._dying and me.balloons == 2 and me.global_position.y < 245, me.global_position.round())

func together(race, arena, me) -> void:
	var other = get_nodes_in_group("player").filter(func(p): return p != me)[0]
	print("[%s] schedule %d" % [role, hash(str(arena.floaters))])
	# The guest drops on the host, who stands on the left
	if role == "host":
		put(me, Vector2(104, 238))
	else:
		put(me, Vector2(420, 238))
	await create_timer(1.0).timeout
	if role == "client":
		put(me, Vector2(104, 238 - 60))
	await create_timer(1.2).timeout
	var guest = me.name.to_int() if role == "client" else other.name.to_int()
	var popped = other if role == "client" else me
	check("the host lost a balloon on both screens", popped.balloons == 1, popped.balloons)
	check("the guest scored it", race.coins_of(guest) >= 1, race.race_coins)
	# And the other way round
	if role == "client":
		put(me, Vector2(376, 238))
	await create_timer(1.8).timeout
	if role == "host":
		put(me, Vector2(376, 238 - 60))
	await create_timer(1.2).timeout
	var guest_node = me if role == "client" else other
	check("the guest lost one too", guest_node.balloons == 1 and race.coins_of(1) >= 1, race.race_coins)
	# The guest takes one from the air: gone on both screens
	if role == "client":
		for i in arena.floaters.size():
			var foot = arena.floater_at(i, race.race_time())
			if foot != Vector2.INF and arena.can_take(i, race.race_time()) and arena.floaters[i].kind == "red":
				put(me, foot)
				break
	await create_timer(0.5).timeout
	check("a balloon the guest took", race.coins_of(guest) >= 2 and arena.taken.size() >= 1, arena.taken)
	print("[%s] taken %s coins %s" % [role, arena.taken.keys(), race.race_coins])
