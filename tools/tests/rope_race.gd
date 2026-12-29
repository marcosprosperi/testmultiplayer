extends SceneTree
## The rope, with real key presses:
##   -- physics        how it behaves, one thing at a time (see race/ninja_rope.gd)
##   -- 14 (15, 16)    a whole run of Soga lunar, Fundicion or Torre de los ecos
## Both take --port=N. Exits with 0 when everything is as expected.
## No class names here: this script is compiled before the game's autoloads

var _race
var _player
var _failed := 0

func _initialize() -> void:
	var what := OS.get_cmdline_user_args()[0]
	_race = root.get_node("RaceManager")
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
	players_manager.set_playlist([14 if what == "physics" else int(what)])
	current_scene.start_game()
	while not _race.can_move():
		await process_frame
	_player = get_first_node_in_group("player")
	if what == "physics":
		await _physics()
	else:
		await _run(int(what))
	for action in ["left", "right", "up", "down", "jump"]:
		Input.action_release(action)
	print("RESULT rope %s: %s" % [what, "ok" if _failed == 0 else "%d FAILED" % _failed])
	quit(0 if _failed == 0 else 1)

func _check(name: String, good: bool, seen) -> void:
	print("%s %s (%s)" % ["ok  " if good else "FAIL", name, seen])
	if not good:
		_failed += 1

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(1)

func _block(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 512
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = size
	body.add_child(shape)
	_race.current_level.add_child(body)
	body.global_position = at

# Puts the player at `at` with the rope let go, and fires that way
func _shoot(at: Vector2, aim: float, facing := 1.0) -> void:
	_player.rope.release()
	_player.global_position = at
	_player.velocity = Vector2.ZERO
	_player.rope.aim = aim
	_player.rope.facing = facing
	await _tap("jump")
	for i in 20:
		if _player.rope_anchor != Vector2.ZERO:
			break
		await physics_frame

func _physics() -> void:
	# Up in the sky, away from the level: a ceiling, a wall and a hanging block
	var o := Vector2(3000, -3000)
	_block(o + Vector2(0, -200), Vector2(1200, 20))
	_block(o + Vector2(620, 0), Vector2(20, 420))
	var rope = _player.rope

	await _shoot(o, PI / 4)
	_check("sticks where it was aimed", _player.rope_anchor.distance_to(o + Vector2(180, -190)) < 14, _player.rope_anchor - o)
	await _shoot(o + Vector2(400, 0), 0.0)
	_check("sticks to walls", absf(_player.rope_anchor.x - o.x - 610) < 3, _player.rope_anchor - o)
	await _shoot(o + Vector2(0, 400), PI / 2)
	_check("a shot out of reach misses", _player.rope_anchor == Vector2.ZERO, _player.rope_anchor)

	# Aim with up / down (not on the rope)
	rope.release()
	_player.global_position = o
	rope.aim = 0.5
	Input.action_press("up")
	await _frames(12)
	Input.action_release("up")
	_check("up raises the aim", rope.aim > 0.9, snappedf(rope.aim, 0.01))

	# Rigid pendulum: comes back to about the same height by itself
	await _shoot(o + Vector2(-100, 0), PI / 4)
	var start: float = _player.global_position.y
	var length: float = rope.length
	var far := -INF
	var top := INF
	var stretched := 0.0
	for i in 200:
		await physics_frame
		far = maxf(far, _player.global_position.x - _player.rope_anchor.x)
		if _player.global_position.x > _player.rope_anchor.x + 60:
			top = minf(top, _player.global_position.y)
		stretched = maxf(stretched, absf(rope.hand().distance_to(_player.rope_anchor) - length))
	_check("swings to the other side as high", absf(top - start) < 14, "%.0f px off" % (top - start))
	_check("the line is rigid", stretched < 1.0, "%.2f px" % stretched)

	# Reeling: length, and faster when shorter
	await _shoot(o + Vector2(-60, 0), PI / 4)
	while _player.global_position.x < _player.rope_anchor.x:
		await physics_frame
	var slow: float = _player.velocity.length()
	length = rope.length
	Input.action_press("up")
	await _frames(15)
	Input.action_release("up")
	_check("up shortens it", rope.length < length - 30, "%.0f -> %.0f" % [length, rope.length])
	_check("and speeds you up", _player.velocity.length() > slow * 1.03, "%.0f -> %.0f" % [slow, _player.velocity.length()])
	length = rope.length
	Input.action_press("down")
	await _frames(15)
	Input.action_release("down")
	_check("down lengthens it", rope.length > length + 30, "%.0f -> %.0f" % [length, rope.length])

	# Over the top, around a small block
	_block(o + Vector2(1500, 0), Vector2(8, 8))
	await _shoot(o + Vector2(1500, 80), PI / 2)
	_player.velocity = Vector2(620, 0)
	top = INF
	for i in 60:
		await physics_frame
		top = minf(top, _player.global_position.y)
	_check("goes over the top with enough speed", top < o.y - 30, "%.0f px over" % (o.y - top))

	# Bends around a corner and straightens out again
	_block(o + Vector2(0, 1000 - 200), Vector2(1200, 20))
	_block(o + Vector2(60, 1000 - 150), Vector2(40, 80))
	await _shoot(o + Vector2(-20, 1000), PI / 2)
	_player.velocity = Vector2(330, 0)
	var most_bends := 0
	var straight_again := false
	for i in 200:
		await physics_frame
		most_bends = maxi(most_bends, _player.rope_bends.size())
		straight_again = straight_again or (most_bends > 0 and _player.rope_bends.is_empty())
	_check("bends around corners", most_bends > 0, most_bends)
	_check("and straightens out again", straight_again, straight_again)

	# Bumping into a wall bounces you back
	_block(o + Vector2(0, 2000 - 200), Vector2(1200, 20))
	_block(o + Vector2(70, 2000), Vector2(20, 300))
	await _shoot(o + Vector2(0, 2000), PI / 2)
	_player.velocity = Vector2(400, 0)
	var back := 0.0
	for i in 40:
		await physics_frame
		back = minf(back, _player.velocity.x)
	_check("bounces off walls", back < -150, "%.0f" % back)

	# Letting go keeps the speed, the keys don't steer, and you can fire again
	await _shoot(o + Vector2(-100, 0), PI / 4)
	while _player.global_position.x < _player.rope_anchor.x + 20:
		await physics_frame
	var speed: float = _player.velocity.x
	await _tap("jump")
	Input.action_press("left")
	await _frames(12)
	_check("letting go keeps the speed, with no steering", absf(_player.velocity.x - speed) < 2, "%.0f -> %.0f" % [speed, _player.velocity.x])
	Input.action_release("left")
	rope.aim = PI / 3
	await _tap("jump")
	await _frames(20)
	_check("fires again in the air, the way you turned", _player.rope_anchor != Vector2.ZERO and _player.rope_anchor.x < _player.global_position.x + 60, _player.rope_anchor - o)

# Plays a level with the keys: aim, fire, reel in, swing, let go
func _run(index: int) -> void:
	var tower := index == 16
	var shots := 0
	var flags := {}
	var level = _race.current_level
	for frame in 85 * Engine.physics_ticks_per_second:
		await physics_frame
		if _race.has_finished(1):
			break
		if _player.checkpoint != null:
			flags[_player.checkpoint] = true
		var way: float = level.bot_direction(_player)
		Input.action_release("left" if way > 0 else "right")
		Input.action_press("right" if way > 0 else "left")
		Input.action_release("up")
		Input.action_release("down")
		if Input.is_action_pressed("jump"):
			Input.action_release("jump")
			continue
		if _player.rope_anchor != Vector2.ZERO:
			var past: float = (_player.position.x - _player.rope_anchor.x) * way
			if _player.rope.length > 104:
				Input.action_press("up")
			elif _player.rope.length < 70:
				Input.action_press("down")
			if past > minf(42, _player.rope.length * 0.4) and _player.velocity.x * way > 20 \
					and (not tower or _player.position.y - _player.rope_anchor.y < 176):
				Input.action_press("jump")
		elif _player.rope_tip == Vector2.ZERO and (_player.is_on_floor() or _player.velocity.y > 60):
			var aim: float = level._bot_aim(_player.rope.hand(), way)
			if aim > 0.0:
				_player.rope.aim = aim
				Input.action_press("jump")
				shots += 1
	_check("reaches the finish line", _race.has_finished(1), "%.0f s, %d shots" % [_race.race_time(), shots])
	_check("touching the flags", flags.size() >= (3 if index == 14 else 7), flags.size())
