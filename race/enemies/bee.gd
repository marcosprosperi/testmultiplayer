@tool
class_name Bee extends Enemy

## Bee flying in circles around its spot (radius = travel.x). Land on it to
## squash it.


func _init() -> void:
	stompable = true
	wait_for_it = true
	body_height = 8.0

func patrol_offset(t: float) -> Vector2:
	var radius = maxf(travel.x, 1.0)
	var angle = t * speed / radius + phase * TAU
	facing = 1 if cos(angle) < 0 else -1
	# A flattened circle: wider than tall
	return Vector2(sin(angle) * radius, -cos(angle) * radius * 0.6)

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_arc(Vector2.ZERO, travel.x, 0, TAU, 24, Color(1, 0.5, 0.3, 0.7), 1.0)
	var state = draw_state()
	if state == "gone":
		return
	Nes.stamp(self, "bee", 2 if state == "squashed" else Nes.frame(2, 16.0), Vector2.ZERO, facing < 0)
