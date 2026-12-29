class_name Shot extends Enemy

## Something an enemy sends out over and over (a coconut, the golem's wave):
## flies from its hand to `travel`, going up `arc` on the way. Follows its
## thrower's cycle, so it's on the race clock like everything else.

const HALF = {"wave": Vector2(8, 10)}

var arc := 0.0
var delay := 0.0
var air_time := 1.0
var sheet := ""
var thrower: Enemy

static func make(from: Enemy, art: String, hand: Vector2, to: Vector2, how_high: float, wait: float, time: float) -> Shot:
	var shot = Shot.new()
	shot.name = "Shot%d" % from.get_child_count()
	shot.thrower = from
	shot.sheet = art
	shot.position = hand
	shot.travel = to
	shot.arc = how_high
	shot.delay = wait
	shot.air_time = time
	shot.stompable = false
	shot.poll_overlaps = true
	shot.body_height = 9.0
	shot.body_width = 10.0
	# On the floor you jump it; in the air you wait for it to go by
	shot.wait_for_it = how_high > 0.0
	shot.warning_distance = 64.0
	var collision = CollisionShape2D.new()
	collision.shape = RectangleShape2D.new()
	collision.shape.size = Vector2(8, 7)
	collision.position = Vector2(0, -5)
	shot.add_child(collision)
	return shot

func _along(t: float) -> float:
	return (thrower.cycle_at(t) - delay) / air_time

func harmful_at(t: float) -> bool:
	var f = _along(t)
	return f >= 0.0 and f <= 1.0 and not thrower._dead and thrower._reviving_left <= 0.0

func patrol_offset(t: float) -> Vector2:
	var f = clampf(_along(t), 0.0, 1.0)
	facing = 1 if travel.x > 0 else -1
	return travel * f - Vector2(0, arc * 4.0 * f * (1.0 - f))

func _draw() -> void:
	if not harmful_at(RaceManager.race_time()):
		return
	if arc > 0.0 and sheet != "flare" and sheet != "bone":
		Nes.stamp(self, sheet, 0)
	else:
		Nes.stamp(self, sheet, Nes.frame(2, 10.0), Vector2.ZERO, facing < 0)
