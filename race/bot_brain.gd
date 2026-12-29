class_name BotBrain extends RefCounted

## Drives a bot player (on the server): follows the level's Course, jumps over
## gaps, hazards and enemies, climbs, waits for crushers and elevators, and
## hops balloons. skill (0..1) makes it hesitate and jump late now and then,
## so bots can be beaten.

const STUCK_RESTART_MSEC = 15000

var player: Player
var skill := 0.9

var _level: Node
var _course: Path2D
var _cache = {}
var _target_x := INF
var _target_y := INF
var _target_body = null
var _last_dir := 1.0
# Vertical speed a frame ago, in the air
var _last_fall := 0.0
var _best_progress := 0.0
var _last_pos := Vector2.ZERO
var _last_progress_msec := 0
var _hesitate_left := 0.0
var _late_jump_left := 0.0
# Jumping past a saw is timed to the frame: no late jumps then
var _careful_jump := false
# Wait a moment before using a power-up, like a person would
var _item_wait := 0.0
var _held_item := ""
var _pace := 1.0

func _init(bot_player: Player, bot_skill: float) -> void:
	player = bot_player
	skill = bot_skill
	_pace = remap(clampf(skill, 0.75, 0.95), 0.75, 0.95, 0.78, 0.95)

## Returns {"dir": -1..1, "jump": bool} for this physics frame
func update(delta: float) -> Dictionary:
	var level = RaceManager.current_level
	if not is_instance_valid(level):
		return {"dir": 0.0, "jump": false}
	if level != _level:
		_enter_level(level)
	if _course == null:
		return {"dir": 1.0, "jump": player.is_on_wall()}

	var pos = player.global_position
	var progress = RaceManager.get_progress(player)
	# A big jump in position means we died and started over (or from a checkpoint)
	var respawned = pos.distance_to(_last_pos) > 100
	_last_pos = pos
	if progress > _best_progress + 0.002 or respawned:
		_best_progress = progress
		_last_progress_msec = Time.get_ticks_msec()

	# Being a bit human: now and then hesitate for a moment
	if _hesitate_left > 0.0:
		_hesitate_left -= delta
		return {"dir": 0.0, "jump": false}
	if player.is_on_floor() and randf() < (1.0 - skill) * delta:
		_hesitate_left = randf_range(0.2, 0.6)

	# Hopelessly stuck somewhere: start over like a person would
	if Time.get_ticks_msec() - _last_progress_msec > STUCK_RESTART_MSEC:
		_last_progress_msec = Time.get_ticks_msec()
		player.die()
		return {"dir": 0.0, "jump": false}
	_careful_jump = false
	_use_power_up(delta)

	var target = _course_target(64.0)
	var dx = target.x - pos.x
	var dy = target.y - pos.y
	var dir = signf(dx) if absf(dx) > 6 else 0.0
	if dir == 0.0 and dy > 40 and player.is_on_floor():
		dir = _last_dir
	if dir != 0.0:
		_last_dir = dir
	var move = dir
	var jump = false

	if player.is_on_floor():
		_target_x = INF; _target_y = INF; _target_body = null
		var look = dir if dir != 0 else 1.0
		var stuck = Time.get_ticks_msec() - _last_progress_msec > 4000
		var riding = player.get_slide_collision_count() > 0 and player.get_last_slide_collision().get_collider() is MovingPlatform
		if _crusher_blocking(look):
			move = 0
		elif _enemy_on_path(look):
			# Wait for it to go by; step back if it would reach us here
			move = 0.0 if _standing_is_safe(0.8) else -look
		elif dir != 0 and not stuck and not _drop_is_safe(dir) and _standing_is_safe():
			move = 0  # someone's right under this step
		elif riding and dy < -16 and absf(dx) < 80:
			move = 0  # on an elevator going up: wait
		elif dir != 0 and not _floor_ahead(dir) and dy >= -16:
			if dy <= 40:
				var land = _landing(dir)
				if not land.is_empty() and _saw_in_gap_blocking(dir, land.x):
					move = 0
				elif not land.is_empty() and not stuck and not land.body is Croc \
						and not _jump_is_safe(dir, absf(land.x - pos.x)) and _standing_is_safe():
					move = 0  # someone's right where we'd land
				elif not land.is_empty():
					jump = true; _target_x = land.x
					_target_body = land.body if land.body is AnimatableBody2D else null
				else:
					move = 0
		elif dy < -16:
			var balloon = _balloon_above()
			var ledge = _ledge_above(look) if balloon == null else {}
			if balloon == null and ledge.is_empty():
				ledge = _ledge_above(-look)
			if balloon == null and not _clear_above(pos.x):
				move = _step_out_dir()
			elif balloon:
				jump = true; _target_body = balloon
			elif not ledge.is_empty():
				jump = true; _target_x = ledge.x; _target_y = ledge.y
				_target_body = ledge.body if ledge.body is AnimatableBody2D else null
			elif dir != 0 and not _floor_ahead(dir):
				var land = _landing(dir)
				if not land.is_empty():
					jump = true; _target_x = land.x
					_target_body = land.body if land.body is AnimatableBody2D else null
				else:
					move = 0
			elif stuck:
				jump = true
		elif (dir != 0 and player.is_on_wall()) or stuck:
			jump = true
		elif _hazard_ahead(look) and _edge_ahead(look) < 260.0:
			# On an island: a jump that stops short of the edge, onto whoever
			# is there or past them
			var room = _edge_ahead(look) - 14.0
			if room > 40.0 and (_jump_is_safe(look, room) or not _standing_is_safe()):
				jump = true
				_target_x = pos.x + look * room
			else:
				move = 0.0 if _standing_is_safe() else -look
		elif _hazard_ahead(look) and [90.0, 150.0, 210.0, 260.0].all(func(d): return _floor_ahead(look, d)):
			# Enemies move: only jump if the jump (and landing) won't run into
			# one; otherwise wait for a better moment, unless waiting is worse.
			# (With a pit right after it, the jump over the pit takes care of it)
			if _jump_is_safe(look) or not _standing_is_safe():
				jump = true
				_target_x = _safe_landing_before_spikes(look)
			else:
				move = 0
	else:
		# Bounced off someone: come down here instead of going back
		if player.velocity.y < -200.0 and _last_fall > 50.0:
			_target_x = pos.x + _last_dir * 16.0
			_target_y = INF
			_target_body = null
		if is_instance_valid(_target_body):
			var middle = _target_body.global_position.x + (_target_body.tiles * 8 if "tiles" in _target_body else 0)
			move = signf(middle - pos.x) if absf(middle - pos.x) > 4 else 0.0
		elif _target_x != INF:
			move = signf(_target_x - pos.x) if absf(_target_x - pos.x) > 4 else 0.0
			if _target_y != INF and pos.y > _target_y - 2 and player.velocity.y < 0 and not _clear_above(pos.x + move * 10, 30.0):
				move = 0.0

	_last_fall = 0.0 if player.is_on_floor() else player.velocity.y

	# Being a bit human: sometimes jump a moment late
	if jump and not _careful_jump and randf() < (1.0 - skill) * 0.5 and _late_jump_left <= 0.0:
		_late_jump_left = randf_range(0.04, 0.1)
	if _late_jump_left > 0.0:
		_late_jump_left -= delta
		if _late_jump_left <= 0.0:
			jump = true
		else:
			jump = false

	# Slower bots run a bit slower (full speed in the air so jumps still reach)
	if player.is_on_floor():
		move *= _pace
	return {"dir": move, "jump": jump}

# Most power-ups right away (after a little pause); a peel when someone's
# right behind (or after a while)
func _use_power_up(delta: float) -> void:
	var id = player.name.to_int()
	var item = RaceManager.item_of(id)
	if item != _held_item:
		_held_item = item
		_item_wait = randf_range(0.4, 1.5) if item != PowerUps.PEEL else 8.0
	if item == "":
		return
	_item_wait -= delta
	if item == PowerUps.PEEL and _someone_right_behind():
		_item_wait = minf(_item_wait, 0.0)
	if _item_wait <= 0.0:
		RaceManager.use_item(id)

func _someone_right_behind() -> bool:
	var back = -signf(player.animated_sprite_2d.scale.x)
	for other in player.get_tree().get_nodes_in_group("player"):
		if other == player:
			continue
		var d = (other.global_position.x - player.global_position.x) * back
		if d > 10 and d < 150 and absf(other.global_position.y - player.global_position.y) < 20:
			return true
	return false

func _enter_level(level: Node) -> void:
	_level = level
	_course = level.get_node_or_null("Course") as Path2D
	_cache.clear()
	_best_progress = 0.0
	_last_progress_msec = Time.get_ticks_msec()
	for kind in ["Spikes", "RetractableSpikes", "TrapButton", "Saw", "Crusher", "Balloon", "FallingPlatform"]:
		_cache[kind] = level.find_children("*", kind, true, false)

# --- Sensing -----------------------------------------------------------------

func _ray(from: Vector2, to: Vector2) -> Dictionary:
	var query = PhysicsRayQueryParameters2D.create(from, to, 512)
	return player.get_world_2d().direct_space_state.intersect_ray(query)

func _solid_at(point: Vector2) -> bool:
	var query = PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = 512
	return not player.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()

func _course_target(ahead: float) -> Vector2:
	var curve = _course.curve
	var offset = curve.get_closest_offset(_course.to_local(player.global_position))
	return _course.to_global(curve.sample_baked(minf(offset + ahead, curve.get_baked_length())))

func _floor_ahead(dir: float, dist := 12.0) -> bool:
	return not _ray(player.global_position + Vector2(dir * dist, -4), player.global_position + Vector2(dir * dist, 40)).is_empty()

# Stepping down a big step: will there be someone where we land?
func _drop_is_safe(dir: float) -> bool:
	var pos = player.global_position
	var hit = _ray(pos + Vector2(dir * 14, -4), pos + Vector2(dir * 14, 70))
	if hit.is_empty() or hit.position.y < pos.y + 20:
		return true
	var now = RaceManager.race_time()
	var enemies = _enemies_near(220.0)
	var t := 0.0
	while t < 0.38:
		var x = pos.x + dir * Player.SPEED * _pace * t
		for e in enemies:
			var at = e.global_position_at(now + t)
			if e.harmful_at(now + t) and absf(at.x - x) < e.body_width * 0.5 + 8.0 and at.y > pos.y and at.y < hit.position.y + 8:
				return false
		t += 0.05
	return true

# How far the floor goes on (up to 270 px)
func _edge_ahead(dir: float) -> float:
	for d in range(12, 270, 8):
		if not _floor_ahead(dir, d) and not _solid_at(player.global_position + Vector2(dir * d, -8)):
			return d
	return INF

# Somewhere to land going forward at about the same height or lower
func _landing(dir: float, max_dist := 220) -> Dictionary:
	# Only timed effects change jump range. Coins affect ground speed.
	max_dist = int(max_dist * RaceManager.speed_factor(player.name.to_int(), false))
	for d in range(30, max_dist, 6):
		var from = player.global_position + Vector2(dir * d, -60)
		# Inside a wall there's nowhere to land (only the seams between its blocks)
		if _solid_at(from):
			continue
		var hit = _ray(from, player.global_position + Vector2(dir * d, 140))
		if hit.is_empty():
			continue
		# Never jump onto an elevator going up or down (wait until it's level)
		# or a platform that's already giving way (wait until it comes back)
		if hit.collider is MovingPlatform and hit.collider.travel.y != 0:
			return {}
		if hit.collider is FallingPlatform and not _plank_holds(hit.collider, dir):
			return {}
		# Nor onto a crocodile about to open its mouth
		if hit.collider is Croc:
			var now = RaceManager.race_time()
			if not hit.collider.is_shut_between(now, now + 1.3):
				return {}
		return {"x": hit.position.x + dir * 14, "body": hit.collider}
	return {}

# A plank to jump to now. Before setting foot on a bridge, the ones after it
# have to be there too
func _plank_holds(plank: FallingPlatform, dir: float) -> bool:
	if not plank.holds_for(0.9):
		return false
	var on_bridge = player.get_slide_collision_count() > 0 and player.get_last_slide_collision().get_collider() is FallingPlatform
	return on_bridge or _cache.get("FallingPlatform", []).all(func(p):
		var ahead = (p.global_position.x - plank.global_position.x) * dir
		return ahead <= 0 or ahead > 400 or absf(p.global_position.y - plank.global_position.y) > 80 or p.holds_for(0.9))

func _clear_above(x: float, height := 70.0) -> bool:
	for off in [-7.0, 0.0, 7.0]:
		if not _ray(Vector2(x + off, player.global_position.y - 16), Vector2(x + off, player.global_position.y - height)).is_empty():
			return false
	return true

func _step_out_dir() -> float:
	for d in range(8, 120, 8):
		if _clear_above(player.global_position.x + d): return 1.0
		if _clear_above(player.global_position.x - d): return -1.0
	return 0.0

# A surface 16..76 px above us within reach
func _ledge_above(dir: float) -> Dictionary:
	for d in range(0, 130, 6):
		var x = player.global_position.x + dir * d
		var hit = _ray(Vector2(x, player.global_position.y - 78), Vector2(x, player.global_position.y - 16))
		if hit.is_empty() or hit.normal.y > -0.5:
			continue
		if hit.collider is MovingPlatform and hit.collider.travel.y != 0:
			continue
		# Room to stand on it (not a seam between the blocks of a wall)
		if not _solid_at(Vector2(x, hit.position.y - 4)) \
				and _ray(Vector2(x, hit.position.y - 2), Vector2(x, hit.position.y - 14)).is_empty():
			return {"x": x + dir * 10, "y": hit.position.y, "body": hit.collider}
	return {}

func _balloon_above() -> Node:
	var best = null
	for b in _cache.get("Balloon", []):
		if not is_instance_valid(b) or b.modulate.a < 0.6: continue
		var dy = player.global_position.y - b.global_position.y
		var dx = absf(b.global_position.x - player.global_position.x)
		if dy > 5 and dy < 45 and dx < 100 and (best == null or b.global_position.y < best.global_position.y):
			best = b
	return best

func _hazard_ahead(dir: float) -> bool:
	var pos = player.global_position
	for s in _cache.get("Spikes", []) + _cache.get("RetractableSpikes", []) + _cache.get("TrapButton", []) \
			+ player.get_tree().get_nodes_in_group("peel"):
		var d = (s.global_position.x - pos.x) * dir
		if d > -4 and d < 30 and absf(s.global_position.y - pos.y) < 20: return true
	for h in _cache.get("Saw", []):
		var d = (h.global_position.x - pos.x) * dir
		if d > 0 and d < 60 and absf(h.global_position.y - pos.y) < 40: return true
	for b in player.get_tree().get_nodes_in_group("ball"):
		var d = (b.global_position.x - pos.x) * dir
		if d > 0 and d < 110 and absf(b.global_position.y - pos.y) < 40: return true
	for e in player.get_tree().get_nodes_in_group("enemy"):
		# Ghosts, bees, coconuts...: wait for them (_enemy_on_path); fireballs: timed gap jumps
		if not e.is_alive() or e.wait_for_it or e is Fireball: continue
		if e is Bat and pos.y - e.global_position.y > 30: continue
		var reach = e.warning_distance if e.warning_distance > 0 else (60.0 if not e.stompable else 44.0)
		var d = (e.global_position.x - pos.x) * dir
		if d > 0 and d < reach and absf(e.global_position.y - pos.y) < 36: return true
	return false

func _safe_landing_before_spikes(dir: float) -> float:
	# Shorten a full-speed arc if the next set starts in the landing zone.
	var pos := player.global_position
	var speed := Player.SPEED * RaceManager.speed_factor(player.name.to_int(), false)
	var distance := speed * absf(2.0 * Player.JUMP_VELOCITY / player.get_gravity().y)
	var nearest := INF
	for hazard in _cache.get("Spikes", []):
		var edge: float = hazard.global_position.x + (hazard.tiles * 16 if dir < 0 else 0)
		var ahead := (edge - pos.x) * dir
		if ahead > 130 and ahead < distance + 40 and absf(hazard.global_position.y - pos.y) < 12:
			nearest = minf(nearest, ahead)
	return pos.x + dir * (nearest - 44) if nearest < INF else INF

# (landing: how far the jump goes, if it's one that stops at a spot)
func _jump_is_safe(dir: float, landing := INF) -> bool:
	var pos = player.global_position
	var now = RaceManager.race_time()
	var speed = Player.SPEED * RaceManager.speed_factor(player.name.to_int(), false)
	var gravity = player.get_gravity().y
	var enemies = _enemies_near(320.0)
	var t := 0.0
	while t < 0.9:
		var x = pos.x + dir * minf(speed * t, landing)
		var vy = Player.JUMP_VELOCITY + gravity * t
		# Back on the floor (about the same height) once the arc comes down
		var y = minf(pos.y + Player.JUMP_VELOCITY * t + 0.5 * gravity * t * t, pos.y)
		for e in enemies:
			if not e.harmful_at(now + t):
				continue
			var at = e.global_position_at(now + t)
			if absf(at.x - x) < e.body_width * 0.5 + 6.0 and y > at.y - e.body_height - 2 and y - 14 < at.y:
				if e.stompable and vy > 50 and y < at.y - 1:
					continue
				return false
		t += 1.0 / 60.0
	return true

# Standing still for a moment, would an enemy run into us?
func _standing_is_safe(duration := 0.6) -> bool:
	var pos = player.global_position
	var now = RaceManager.race_time()
	for e in _enemies_near(200.0):
		var t := 0.0
		while t < duration:
			var at = e.global_position_at(now + t)
			if e.harmful_at(now + t) and absf(at.x - pos.x) < e.body_width * 0.5 + 7.0 and at.y > pos.y - 16 and at.y - e.body_height < pos.y:
				return false
			t += 0.05
	return true

func _enemies_near(distance: float) -> Array:
	var pos = player.global_position
	return player.get_tree().get_nodes_in_group("enemy").filter(func(e): return e.is_alive() \
		and not e is Fireball and absf(e.global_position.x - pos.x) < distance and absf(e.global_position.y - pos.y) < 120)

# A ghost, a bee, a coconut... will be where we're about to run: wait until it isn't
func _enemy_on_path(dir: float) -> bool:
	var pos = player.global_position
	var now = RaceManager.race_time()
	var speed = Player.SPEED * _pace
	for e in player.get_tree().get_nodes_in_group("enemy"):
		if not e.wait_for_it:
			continue
		var d = (e.global_position.x - pos.x) * dir
		if d < -24 or d > (200 if e is Shot else 110):
			continue
		var t := 0.0
		while t < 0.7:
			var at = e.global_position_at(now + t)
			var x = pos.x + dir * speed * t
			if e.harmful_at(now + t) and absf(at.x - x) < 16 and at.y > pos.y - 30 and at.y < pos.y + 12:
				return true
			t += 0.05
	return false

# A saw going up and down in the gap ahead: follow the jump through time and
# only go if the saw won't be where we'll be
func _saw_in_gap_blocking(dir: float, landing_x: float) -> bool:
	var pos = player.global_position
	var in_gap = func(x: float): return (x - pos.x) * dir > -20 and (landing_x - x) * dir > -20
	var saws = _cache.get("Saw", []).filter(func(h): return h.travel.y != 0 and in_gap.call(h.global_position.x))
	var fireballs = player.get_tree().get_nodes_in_group("enemy").filter(
		func(e): return e is Fireball and in_gap.call(e.global_position.x))
	if saws.is_empty() and fireballs.is_empty():
		return false
	var now = RaceManager.race_time()
	_careful_jump = true
	var speed = Player.SPEED * RaceManager.speed_factor(player.name.to_int(), false)
	var gravity = player.get_gravity().y
	var t := 0.0
	while t < 1.0:
		var x = pos.x + dir * speed * t
		if (x - landing_x) * dir > 0:
			break
		var y = pos.y + Player.JUMP_VELOCITY * t + 0.5 * gravity * t * t
		for h in saws:
			var at = h.global_position_in(t)
			for body_y in [y - 3.0, y - 12.0]:
				if Vector2(x, body_y).distance_to(at) < h.radius + 8.0:
					return true
		for f in fireballs:
			var at = f.global_position_at(now + t) + Vector2(0, -6)
			if f.harmful_at(now + t) and absf(at.x - x) < 14 and at.y > y - 26 and at.y < y + 8:
				return true
		t += 1.0 / 60.0
	return false

func _crusher_blocking(dir: float) -> bool:
	for c in _cache.get("Crusher", []):
		var d = (c.global_position.x - player.global_position.x) * dir
		# Already under it: keep going. Not there yet: wait if it's not resting
		if d > 20 and d < 56 and absf(c.global_position.y - player.global_position.y) < 40:
			# On fast presses the warning starts before the lift finishes.
			# A runner needs clearance for its body, not the full lift height.
			var clearance: float = -c.block.position.y - c.SIZE.y * 0.5
			if c.phase != Trap.Phase.IDLE or clearance < 26.0:
				return true
	return false
