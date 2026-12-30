class_name Headers extends Arena

## Keeping a ball up with your head, everybody in a row facing the camera
## (after the footbag in California Games). Each header is a point; jumping
## into it sends the ball up to the rocks, for one more. If it drops, a new
## one takes a while to come. The longer it stays up, the faster it gets.

const LANE := 60.0
const GROUND := 236.0
const ROCKS := 72.0         # underside of the rocks overhead
const HEAD := 31.0          # top of the head over the feet
const REACH := 15.0
const WALK := 105.0
const HOP := -165.0
const HOP_GRAVITY := 620.0
const BALL_GRAVITY := 250.0
const DROPPED := 2.4        # seconds until the next ball

# What only whoever moves the racer knows: name -> {ball, speed, wait, streak,
# up (how high the hop is), hop, hit}
var _games := {}
# When each one's last header was (for the drawing), by name
var _bumps := {}
var _seen_y := {}

func help_text() -> String:
	return "Que no se caiga la pelota  ·  Con %s le pegás más fuerte y suma doble" % Settings.key_name("jump")

func shows_runner() -> bool:
	return false

func name_height() -> float:
	return 46.0

func points_for(score: int) -> int:
	return floori(score / 10.0)

func score_note(score: int) -> String:
	return "%d jueguitos (+%d)" % [score, points_for(score)]

func draw_icon(canvas: CanvasItem, foot: Vector2, color: Color) -> void:
	Nes.stamp(canvas, "ball", 0, foot + Vector2(0, -6), false, Vector2.ONE, null, color.lightened(0.35))

func on_respawn(player: Player) -> void:
	_games.erase(player.name)

func _lane(player: Player) -> float:
	var index := RaceManager.grid_order.find(player.name.to_int())
	return starts[posmod(index if index != -1 else RaceManager.grid_order.size(), starts.size())].x

func drive(player: Player, delta: float) -> bool:
	var lane := _lane(player)
	var game: Dictionary = _games.get_or_add(player.name, {"ball": Vector2(lane, 60), "speed": Vector2.ZERO,
		"wait": 0.4, "streak": 0, "up": 0.0, "hop": 0.0, "aim": 0.0})
	player.velocity = Vector2.ZERO
	if not RaceManager.can_move() or RaceManager.has_finished(player.name.to_int()):
		player.toy = Vector2.ZERO
		player.global_position = Vector2(clampf(player.global_position.x, lane - 19, lane + 19), GROUND)
		return true
	var way := 0.0
	var jump := false
	if player.brain:
		var plan := _bot(player, game, lane)
		way = plan.x
		jump = plan.y > 0.0
	elif not Settings.menu_open:
		way = signf(Input.get_axis("left", "right"))
		jump = Input.is_action_just_pressed("jump")
	player.velocity.x = way * WALK
	var x := clampf(player.global_position.x + way * WALK * delta, lane - 19.0, lane + 19.0)
	if jump and game.up <= 0.0:
		game.hop = HOP
		if player.is_local():
			Sfx.play("jump", -14.0)
	game.up = maxf(game.up - game.hop * delta, 0.0)
	game.hop = game.hop + HOP_GRAVITY * delta if game.up > 0.0 else 0.0
	player.global_position = Vector2(x, GROUND - game.up)

	if game.wait > 0.0:
		game.wait -= delta
		player.toy = Vector2.ZERO
		if game.wait <= 0.0:
			game.ball = Vector2(lane + randf_range(-8, 8), ROCKS + 8)
			game.speed = Vector2(randf_range(-6, 6), 0)
		return true
	# The ball. Everything speeds up with the streak
	var hurry: float = 1.0 + minf(game.streak, 40) * 0.014
	game.speed.y += BALL_GRAVITY * hurry * hurry * delta
	game.ball += game.speed * delta
	if absf(game.ball.x - lane) > LANE / 2.0 - 6.0:
		game.ball.x = clampf(game.ball.x, lane - LANE / 2.0 + 6.0, lane + LANE / 2.0 - 6.0)
		game.speed.x = -game.speed.x * 0.8
	if game.ball.y < ROCKS + 5.0 and game.speed.y < 0.0:
		# Against the rocks: one more point, and down it comes
		game.ball.y = ROCKS + 5.0
		game.speed = Vector2(game.speed.x + randf_range(-22, 22), 30.0)
		_score(player, 1)
		player._show_fx.rpc(Fx.DUST, game.ball)
	var head: float = player.global_position.y - HEAD
	if game.speed.y > 0.0 and game.ball.y > head - 5.0 and game.ball.y < head + 12.0 and absf(game.ball.x - x) < REACH:
		var strong: bool = game.up > 1.0 and game.hop < 40.0
		game.ball.y = head - 5.0
		game.streak += 1
		var height := 170.0 if strong else randf_range(82, 98)
		game.speed = Vector2((game.ball.x - x) * 2.6 + randf_range(-13, 13) + player.velocity.x * 0.12,
			-sqrt(2.0 * BALL_GRAVITY * hurry * hurry * height))
		_score(player, 1)
		if player.is_local():
			Sfx.play("stomp", -6.0)
	elif game.ball.y > GROUND - 5.0:
		# On the floor
		game.wait = DROPPED
		game.streak = 0
		player._show_fx.rpc(Fx.DUST, Vector2(game.ball.x, GROUND))
		if player.is_local():
			Sfx.play("slip", -8.0)
	player.toy = game.ball
	return true

func _score(player: Player, points: int) -> void:
	if multiplayer.is_server():
		RaceManager.collect_coin(player.name.to_int(), points)
	else:
		_request_score.rpc_id(1)

@rpc("any_peer", "reliable")
func _request_score() -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and RaceManager.can_move() and not RaceManager.has_finished(id):
		RaceManager.collect_coin(id, 1)

# --- Bots ------------------------------------------------------------------------

func _bot(player: Player, game: Dictionary, lane: float) -> Vector2:
	if game.wait > 0.0:
		return Vector2(signf(lane - player.global_position.x) if absf(lane - player.global_position.x) > 4.0 else 0.0, 0)
	var head := GROUND - HEAD - 5.0
	var hurry: float = 1.0 + minf(game.streak, 40) * 0.014
	var pull := BALL_GRAVITY * hurry * hurry
	var drop: float = maxf(head - game.ball.y, 0.0)
	var left: float = (-game.speed.y + sqrt(maxf(game.speed.y ** 2 + 2.0 * pull * drop, 0.0))) / pull
	# A guess at where it comes down, worse for the less skilled
	if game.speed.y < 0.0:
		game.aim = randf_range(-1.0, 1.0) * lerpf(19.0, 9.0, clampf(player.brain.skill, 0.0, 1.0)) if randf() < 0.03 else game.aim
	var goal: float = game.ball.x + game.speed.x * left + game.aim
	var half := LANE / 2.0 - 6.0
	if absf(goal - lane) > half:
		goal = lane + signf(goal - lane) * (2.0 * half - absf(goal - lane))
	var gap := goal - player.global_position.x
	var strong := left < 0.13 and left > 0.09 and posmod(game.streak * 7 + player.get_index(), 5) < 2
	return Vector2(signf(gap) if absf(gap) > 3.0 else 0.0, 1.0 if strong else 0.0)

# --- Drawing ---------------------------------------------------------------------

func draw_on(player: Player) -> void:
	var at := player.drawn_position()
	var now := Time.get_ticks_msec() / 1000.0
	var ball := player.toy
	# A header: the ball stops coming down
	var last: float = _seen_y.get(player.name, 0.0)
	if ball != Vector2.ZERO and last > ball.y + 1.0 and _bumps.get([player.name, "down"], false) and ball.y > 150.0:
		_bumps[player.name] = now
	_bumps[[player.name, "down"]] = ball.y > last or ball == Vector2.ZERO
	_seen_y[player.name] = ball.y
	var frame := 0
	if RaceManager.has_finished(player.name.to_int()):
		frame = 6 if int(now * 4.0) % 2 == 0 else 0
	elif now - _bumps.get(player.name, -9.0) < 0.14:
		frame = 4 if at.y > GROUND - 2.0 else 3
	elif at.y < GROUND - 2.0:
		frame = 3
	elif absf(at.x - _bumps.get([player.name, "x"], at.x)) > 0.2:
		frame = 1 if int(now * 9.0) % 2 == 0 else 2
	elif ball == Vector2.ZERO and RaceManager.can_move():
		frame = 5
	_bumps[[player.name, "x"]] = at.x
	var tint := PlayersManager.color_of(player.name.to_int())
	player.draw_rect(Rect2(-9, GROUND - at.y - 1, 18, 2), Color(0, 0, 0, 0.35))
	Nes.stamp(player, "front", frame, Vector2(0, 1), false, Vector2.ONE, Nes.runner(tint, "front"))
	if ball != Vector2.ZERO:
		player.draw_rect(Rect2(ball.x - at.x - 4, GROUND - at.y - 1, 8, 2), Color(0, 0, 0, 0.35))
		Nes.stamp(player, "ball", int(ball.y / 14.0) % 2, (ball - at + Vector2(0, 6)).round())
