class_name NinjaRope extends RefCounted

## The rope of the rope levels, after the ninja rope in Worms Armageddon:
## aim with up / down, fire, and swing on a rigid line that bends around
## corners. Up / down reel it, left / right push the swing, bumping into
## terrain bounces you back, and letting go keeps all your speed.
## It runs on the screen of whoever moves the player; the others only see
## Player.rope_anchor, rope_bends and rope_tip.

const MASK = 512
## Reach of a shot, and the longest the rope can get
const MAX_LENGTH = 380.0
const MIN_LENGTH = 24.0
## Pixels per second the tip of a shot flies
const SHOT_SPEED = 1500.0
const REEL_SPEED = 190.0
## Sideways push of left / right: it pumps the swing, it can't hold you up
const PUSH = 330.0
const MAX_SPEED = 700.0
## Speed left after bumping into terrain (slower bumps just stop you)
const BOUNCE = 0.7
const BOUNCE_MIN_SPEED = 45.0
## Aim, in radians over the horizon
const AIM_SPEED = 2.4
const AIM_START = 0.97
const AIM_LOWEST = -1.4
const AIM_HIGHEST = PI / 2.0
## Longest piece of arc moved at once
const STEP = 5.0

var aim := AIM_START
var facing := 1.0
## From the last bend (or the anchor) to the hand
var length := 0.0

var _player: Player
var _shot := 0.0
var _reeling := false
var _shot_way := Vector2.ZERO
# Which way each bend was wrapped (1 or -1), to know when it comes undone
var _senses: Array[float] = []

func _init(player: Player) -> void:
	_player = player

func hand() -> Vector2:
	return _player.global_position + Player.ROPE_HAND

func is_attached() -> bool:
	return _player.rope_anchor != Vector2.ZERO

func aim_way() -> Vector2:
	return Vector2(cos(aim) * facing, -sin(aim))

## Climbing while it's reeled in, or legs swung forward and back with the ride
func pose() -> String:
	if _reeling and _player.velocity.length() < 260.0:
		return "climb" if int(Time.get_ticks_msec() / 110.0) % 2 == 0 else "hang"
	var ahead := _player.velocity.x * facing
	if absf(ahead) < 55.0:
		return "hang"
	return "swing_front" if ahead > 0.0 else "swing_back"

func release() -> void:
	_shot = 0.0
	_senses.clear()
	_player.rope_anchor = Vector2.ZERO
	_player.rope_tip = Vector2.ZERO
	if not _player.rope_bends.is_empty():
		_player.rope_bends = PackedVector2Array()

## One physics step. While attached it moves the player by itself (returns
## true); otherwise the player walks or flies as usual.
## reel: -1 = up, 1 = down. top_speed holds bots back
func update(direction: float, reel: float, fire: bool, delta: float, top_speed := MAX_SPEED) -> bool:
	if direction:
		facing = signf(direction)
	_reeling = reel < 0.0
	if is_attached():
		if fire:
			release()
			return false
		_swing(direction, reel, delta, top_speed)
		return true
	aim = clampf(aim - reel * AIM_SPEED * delta, AIM_LOWEST, AIM_HIGHEST)
	if fire:
		_shot = 1.0
		_shot_way = aim_way()
		if _player.is_local():
			Sfx.play("ui_hover", -4.0)
	if _shot > 0.0:
		_fly(delta)
	return false

# The tip flies straight from the hand until it hits something or runs out
func _fly(delta: float) -> void:
	var from = hand()
	_shot += SHOT_SPEED * delta
	var hit = _ray(from, from + _shot_way * minf(_shot, MAX_LENGTH))
	if not hit.is_empty():
		_shot = 0.0
		_senses.clear()
		_player.rope_tip = Vector2.ZERO
		_player.rope_bends = PackedVector2Array()
		_player.rope_anchor = hit.position + hit.normal
		length = maxf(from.distance_to(_player.rope_anchor), 1.0)
		if _player.is_local():
			Sfx.play("click", -6.0)
			Fx.spawn(Fx.SPARKLE, _player.rope_anchor, Color("59ffdf"))
	elif _shot >= MAX_LENGTH:
		_shot = 0.0
		_player.rope_tip = Vector2.ZERO
	else:
		_player.rope_tip = from + _shot_way * _shot

func _swing(direction: float, reel: float, delta: float, top_speed: float) -> void:
	var radial = (hand() - _player.rope_anchor).normalized()
	var tangent = Vector2(radial.y, -radial.x)
	# The line is rigid: only the speed across it counts (gravity is already in)
	var along = _player.velocity.dot(tangent) + direction * PUSH * tangent.x * delta
	along = clampf(along, -top_speed, top_speed)

	var steps = maxi(1, ceili(maxf(absf(along), REEL_SPEED) * delta / STEP))
	var dt = delta / steps
	for i in steps:
		var anchor = _player.rope_anchor
		var before = hand()
		radial = (before - anchor).normalized()
		if reel:
			var free = maxf(MAX_LENGTH - _bent_length(), MIN_LENGTH)
			var reeled = clampf(length + reel * REEL_SPEED * dt, minf(MIN_LENGTH, length), maxf(free, length))
			# Shorter spins faster, longer slower, like a skater's arms
			along = clampf(along * length / maxf(reeled, 1.0), -top_speed, top_speed)
			length = reeled
		var next = anchor + radial.rotated(-along * dt / maxf(length, 1.0)) * length
		var hit = _player.move_and_collide(next - before)
		if hit:
			along = -along * BOUNCE if absf(along) > BOUNCE_MIN_SPEED else 0.0
			length = maxf(hand().distance_to(anchor), 1.0)
		_unwrap()
		_wrap(before)
		if hit:
			break
	radial = (hand() - _player.rope_anchor).normalized()
	_player.velocity = Vector2(radial.y, -radial.x) * along

func _bent_length() -> float:
	var total = 0.0
	var points = _player.rope_bends
	for i in points.size():
		total += points[i].distance_to(points[i + 1] if i + 1 < points.size() else _player.rope_anchor)
	return total

# Swung back past a bend: the rope is straight again there
func _unwrap() -> void:
	while not _senses.is_empty():
		var bends = _player.rope_bends
		var previous = bends[bends.size() - 1]
		var bend = _player.rope_anchor
		if (bend - previous).cross(hand() - bend) * _senses[-1] >= 0.0:
			return
		# Only if nothing is in the way of the straight line
		if _blocked(previous, hand()):
			return
		bends.remove_at(bends.size() - 1)
		_player.rope_bends = bends
		_senses.pop_back()
		_player.rope_anchor = previous
		length = hand().distance_to(previous)

# Something got between the hand and the anchor on the way from `clear`:
# the rope bends at that corner, which is what you swing from now
func _wrap(clear: Vector2) -> void:
	for i in 4:
		var anchor = _player.rope_anchor
		var now = hand()
		if not _blocked(anchor, now):
			return
		var blocked = now
		for k in 10:
			var middle = clear.lerp(blocked, 0.5)
			if _blocked(anchor, middle):
				blocked = middle
			else:
				clear = middle
		var hit = _ray(anchor, blocked)
		if hit.is_empty():
			return
		var swept = (now - clear).normalized()
		var corner = hit.position - swept
		if corner.distance_to(anchor) < 2.0 or corner.distance_to(now) < 2.0:
			return
		var bends = _player.rope_bends
		bends.append(anchor)
		_player.rope_bends = bends
		_senses.append(signf((corner - anchor).cross(swept)))
		_player.rope_anchor = corner
		length = now.distance_to(corner)

func _blocked(from: Vector2, to: Vector2) -> bool:
	return not _ray(from, to).is_empty()

func _ray(from: Vector2, to: Vector2) -> Dictionary:
	return _player.get_world_2d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters2D.create(from, to, MASK))
