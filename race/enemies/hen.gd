@tool
class_name Hen extends Enemy

## Hen strolling about. The harmless-looking one everybody learns to stomp on.

func _init() -> void:
	stompable = true
	body_height = 12.0

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	Nes.stamp(self, "hen", 2 if state == "squashed" else Nes.frame(2, 6.0, position.x), Vector2.ZERO, facing < 0)
