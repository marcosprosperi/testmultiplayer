@tool
class_name Boulder extends Enemy

## A rock coming down the falls, over and over, always down the same line.

func _init() -> void:
	stompable = false
	body_height = 15.0

func patrol_offset(t: float) -> Vector2:
	return Vector2(0, fposmod(t * speed + phase * travel.y, travel.y))

func _draw() -> void:
	super()
	if draw_state() == "alive":
		Nes.stamp(self, "boulder", Nes.frame(2, 8.0, phase * 10.0))
