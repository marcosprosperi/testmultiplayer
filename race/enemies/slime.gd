@tool
class_name Slime extends Enemy

## Slow green blob. Land on it to squash it.


func _init() -> void:
	stompable = true
	body_height = 10.0

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	Nes.stamp(self, "slime", 2 if state == "squashed" else Nes.frame(2, 4.0, position.x), Vector2.ZERO, facing < 0)
