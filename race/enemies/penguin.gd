@tool
class_name Penguin extends Enemy

## Penguin sliding on its belly back and forth, fast. Land on it to squash it.


func _init() -> void:
	stompable = true
	body_height = 8.0
	warning_distance = 80.0

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	Nes.stamp(self, "penguin", 2 if state == "squashed" else Nes.frame(2, 7.0), Vector2.ZERO, facing < 0)
