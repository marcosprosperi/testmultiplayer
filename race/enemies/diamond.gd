@tool
class_name Diamond extends Enemy

## Spiky crystal bouncing diagonally inside a box (travel.x wide, travel.y
## tall, going up from the floor), like a ball in a pinball machine: always at
## 45 degrees, turning sharp at the walls. Can't be squashed.


func _init() -> void:
	stompable = false
	wait_for_it = true
	body_height = 14.0

# 0..length..0, at a steady speed
static func _bounce(d: float, length: float) -> float:
	return length - absf(fposmod(d, length * 2.0) - length)

func patrol_offset(t: float) -> Vector2:
	var w = maxf(absf(travel.x), 1.0)
	var h = maxf(absf(travel.y), 1.0)
	# The same speed on both axes: 45 degree bounces
	var d = t * speed / sqrt(2.0) + phase * (w + h) * 2.0
	facing = 1 if fposmod(d, w * 2.0) < w else -1
	return Vector2(_bounce(d, w) * (signf(travel.x) if travel.x != 0 else 1.0), -_bounce(d + h * 0.5, h))

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2(0, -absf(travel.y)), Vector2(travel.x, absf(travel.y))), Color(1, 0.5, 0.3, 0.7), false, 1.0)
	if draw_state() == "gone":
		return
	Nes.stamp(self, "diamond", Nes.frame(4, 14.0), Vector2(0, 5), facing < 0)
