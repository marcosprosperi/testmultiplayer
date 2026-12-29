@tool
class_name Spark extends Enemy

## Electric spark running around a diamond-shaped track (radius = travel.x,
## from the node to each corner), turning sharp at the corners. The track
## glows faintly so you can see where it goes. Can't be squashed.

const TRACK = Color(1.0, 0.95, 0.5, 0.6)
const CORNERS = [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)]

func _init() -> void:
	stompable = false
	wait_for_it = true
	body_height = 10.0

func patrol_offset(t: float) -> Vector2:
	var r = maxf(travel.x, 1.0)
	var side = r * sqrt(2.0)
	var s = fposmod(t * speed + phase * side * 4.0, side * 4.0)
	var i = int(s / side)
	var from = CORNERS[i % 4] * r
	var to = CORNERS[(i + 1) % 4] * r
	facing = 1 if to.x >= from.x else -1
	# Offset so the spark's body (drawn above the node) runs on the track
	return from.lerp(to, (s - i * side) / side) + Vector2(0, 5)

func _draw() -> void:
	# The track, dotted, around where the node started
	var center = (_origin - position) if not Engine.is_editor_hint() else Vector2.ZERO
	var r = maxf(travel.x, 1.0)
	for i in 4:
		for step in 6:
			var dot = center + (CORNERS[i] * r).lerp(CORNERS[(i + 1) % 4] * r, step / 6.0)
			draw_rect(Rect2(dot.round() - Vector2.ONE, Vector2(2, 2)), TRACK)
	if draw_state() == "gone":
		return
	Nes.stamp(self, "spark", Nes.frame(2, 14.0), Vector2(0, 3))
