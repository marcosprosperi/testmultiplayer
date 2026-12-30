class_name Headers extends Arena

## Keeping a ball up with your head, everybody in a row facing the camera
## (after the footbag in California Games). Each header is a point; jumping
## into it sends the ball up to the rocks, for one more. If it drops, a new
## one takes a while to come. The longer it stays up, the faster it gets.
##
## What makes it hard: only the middle of the head sends it straight up (off
## the side it leaves low and sideways), gusts of wind push every ball, and
## stones come loose from overhead (a stone on the head leaves you dizzy).
## Wind and stones follow the race clock: the same for everybody.

const LANE := 60.0
const GROUND := 236.0
const ROCKS := 64.0         # underside of the rocks overhead (4 rows of tiles)
const HEAD := 31.0          # top of the head over the feet
const REACH := 15.0
const GOOD := 7.0           # this close to the middle it's a clean header
const WALK := 125.0
const HOP := -165.0
const HOP_GRAVITY := 620.0
const BALL_GRAVITY := 330.0
const DROPPED := 2.4        # seconds until the next ball
const WIND_WARNING := 0.9
const WIND_TIME := 3.2
const STONE_WARNING := 1.1
const STONE_FALL := 0.6     # seconds from the rocks to the heads
const STUNNED := 0.9

@export var schedule_seed := 25

# [{at, push}] and [{at, x (from the middle of the lane)}], in order
var gusts: Array = []
var stones: Array = []

# What only whoever moves the racer knows: name -> {ball, speed, wait, streak,
# up (how high the hop is), hop, hit}
var _games := {}
# When each one's last header was (for the drawing), by name
var _bumps := {}
var _seen_y := {}

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = schedule_seed
	var t := 9.0
	while t < duration - 3.0:
		stones.append({"at": t, "x": [-15.0, 0.0, 15.0][rng.randi() % 3]})
		t += lerpf(6.5, 2.6, t / duration) + rng.randf_range(-0.4, 0.4)
	t = 15.0
	while t < duration - 4.0:
		gusts.append({"at": t, "push": (1.0 if rng.randf() < 0.5 else -1.0) * lerpf(45.0, 85.0, t / duration)})
		t += rng.randf_range(8.0, 10.5)
	super()

# How hard the wind pushes the balls now (and, with a warning, soon)
func wind(t: float, warning := 0.0) -> float:
	for gust in gusts:
		if t > gust.at - warning and t < gust.at + WIND_TIME:
			return gust.push
	return 0.0

# Everything speeds up: with the streak, and as time goes by
func _hurry(game: Dictionary) -> float:
	return 1.0 + minf(game.streak, 30) * 0.012 + clampf(RaceManager.race_time() / duration, 0.0, 1.0) * 0.3

func help_text() -> String:
	return "Pegale con el medio de la cabeza  ·  Ojo con el viento y las piedras  ·  %s: suma doble" % Settings.key_name("jump")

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
	player._stun_left = maxf(player._stun_left - delta, 0.0)
	var way := 0.0
	var jump := false
	if player._stun_left > 0.0:
		pass
	elif player.brain:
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

	_check_stones(player, lane)
	if game.wait > 0.0:
		game.wait -= delta
		player.toy = Vector2.ZERO
		if game.wait <= 0.0:
			game.ball = Vector2(lane + randf_range(-8, 8), ROCKS + 8)
			game.speed = Vector2(randf_range(-6, 6), 0)
		return true
	# The ball. Everything speeds up with the streak
	var hurry := _hurry(game)
	game.speed.y += BALL_GRAVITY * hurry * hurry * delta
	game.speed.x += wind(RaceManager.race_time()) * delta
	game.ball += game.speed * delta
	if absf(game.ball.x - lane) > LANE / 2.0 - 6.0:
		game.ball.x = clampf(game.ball.x, lane - LANE / 2.0 + 6.0, lane + LANE / 2.0 - 6.0)
		game.speed.x = -game.speed.x * 0.8
	if game.ball.y < ROCKS + 5.0 and game.speed.y < 0.0:
		# Against the rocks: one more point, and down it comes
		game.ball.y = ROCKS + 5.0
		game.speed = Vector2(game.speed.x + randf_range(-38, 38), 40.0)
		_score(player, 1)
		player._show_fx.rpc(Fx.DUST, Vector2(game.ball.x, ROCKS + 2))
	var head: float = player.global_position.y - HEAD
	if game.speed.y > 0.0 and game.ball.y > head - 5.0 and game.ball.y < head + 12.0 and absf(game.ball.x - x) < REACH \
			and player._stun_left <= 0.0:
		var strong: bool = game.up > 1.0 and game.hop < 40.0
		game.ball.y = head - 5.0
		game.streak += 1
		var off: float = game.ball.x - x
		var height := 170.0 if strong else randf_range(82, 98)
		var side := off * 3.2 + randf_range(-20, 20) + player.velocity.x * 0.16
		if absf(off) > GOOD:
			# Off the side of the head: low and away
			height = randf_range(48, 62)
			side = signf(off) * randf_range(48, 72)
		game.speed = Vector2(side, -sqrt(2.0 * BALL_GRAVITY * hurry * hurry * height))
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

# A stone on the head
func _check_stones(player: Player, lane: float) -> void:
	if player._stun_left > 0.0:
		return
	var t := RaceManager.race_time()
	for stone in stones:
		var y := stone_y(stone, t)
		if y > player.global_position.y - HEAD - 8.0 and y < GROUND - 8.0 and absf(lane + stone.x - player.global_position.x) < 14.0:
			player._show_stun.rpc()
			player._stun_left = STUNNED
			player._show_fx.rpc(Fx.STOMP, player.global_position + Vector2(0, -HEAD))
			if player.is_local():
				Sfx.play("slam", -4.0)
			return

# Middle of the stone (INF: not falling)
func stone_y(stone: Dictionary, t: float) -> float:
	var since: float = (t - stone.at) / STONE_FALL
	if since < 0.0 or since > 1.3:
		return -INF
	return ROCKS + 8.0 + (GROUND - HEAD - ROCKS - 8.0) * since * since

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var t := RaceManager.race_time()
	# The wind: streaks across the sky, that begin before it pushes
	var push := wind(t, WIND_WARNING)
	if push != 0.0:
		for i in 22:
			var long := 18.0 + (i * 7) % 20
			var x := fposmod(i * 97.0 + t * push * 5.0, 540.0) - 30.0
			draw_rect(Rect2(roundf(x), ROCKS + 8 + (i * 53) % 130, long, 1), Color(1, 1, 1, 0.75))
	for stone in stones:
		var to_go: float = stone.at - t
		if to_go > STONE_WARNING or to_go < -STONE_FALL * 1.3:
			continue
		for start in starts:
			var x: float = start.x + stone.x
			if to_go > 0.0:
				# About to come loose: it trembles, dust falls and its shadow grows
				var shake := (int(t * 24.0) % 2) * 2 - 1
				_stone(Vector2(x + shake, ROCKS - 3))
				for i in 3:
					var fall := fposmod(t * 60.0 + i * 13.0, 38.0)
					draw_rect(Rect2(roundf(x - 6 + i * 6), roundf(ROCKS + 6 + fall), 2, 2), Color("#d8d8e8"))
				var wide := 16.0 * (1.0 - to_go / STONE_WARNING)
				draw_rect(Rect2(roundf(x - wide / 2.0), GROUND - 1, roundf(wide), 2), Color(0.97, 0.22, 0, 0.8))
			else:
				var y := stone_y(stone, t)
				if y != -INF and y < GROUND - 6.0:
					_stone(Vector2(x, y))

func _stone(at: Vector2) -> void:
	draw_texture_rect_region(Nes.sheet_of("iceblock"), Rect2((at - Vector2(8, 8)).round(), Vector2(16, 16)), Rect2(16, 0, 16, 16))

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
	var hurry := _hurry(game)
	var pull := BALL_GRAVITY * hurry * hurry
	var drop: float = maxf(head - game.ball.y, 0.0)
	var left: float = (-game.speed.y + sqrt(maxf(game.speed.y ** 2 + 2.0 * pull * drop, 0.0))) / pull
	# A guess at where it comes down, worse for the less skilled
	if game.speed.y < 0.0:
		game.aim = randf_range(-1.0, 1.0) * lerpf(24.0, 12.0, clampf(player.brain.skill, 0.0, 1.0)) if randf() < 0.05 else game.aim
	var goal: float = game.ball.x + game.speed.x * left + game.aim
	var half := LANE / 2.0 - 6.0
	if absf(goal - lane) > half:
		goal = lane + signf(goal - lane) * (2.0 * half - absf(goal - lane))
	# Out from under the stone, unless they don't notice
	for i in stones.size():
		var soon: float = stones[i].at - RaceManager.race_time()
		if soon < 0.7 and soon > -STONE_FALL and absf(goal - lane - stones[i].x) < 17.0 \
				and posmod(i * 5 + player.get_index() * 3, 10) < 6 + 3 * player.brain.skill:
			goal = lane + stones[i].x + (17.0 if stones[i].x < 0.0 or (stones[i].x == 0.0 and goal > lane) else -17.0)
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
	elif (ball == Vector2.ZERO and RaceManager.can_move()) or player._stun_left > 0.0:
		frame = 5
	_bumps[[player.name, "x"]] = at.x
	var tint := PlayersManager.color_of(player.name.to_int())
	player.draw_rect(Rect2(-9, GROUND - at.y - 1, 18, 2), Color(0, 0, 0, 0.35))
	Nes.stamp(player, "front", frame, Vector2(0, 1), false, Vector2.ONE, Nes.runner(tint, "front"))
	if ball != Vector2.ZERO:
		player.draw_rect(Rect2(ball.x - at.x - 4, GROUND - at.y - 1, 8, 2), Color(0, 0, 0, 0.35))
		Nes.stamp(player, "ball", int(ball.y / 14.0) % 2, (ball - at + Vector2(0, 6)).round())
