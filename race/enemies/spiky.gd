@tool
class_name Spiky extends Enemy

## Spiked hedgehog. It can't be squashed: jump over it.


func _init() -> void:
	stompable = false
	body_height = 12.0

func _draw() -> void:
	super()
	if draw_state() == "gone":
		return
	Nes.stamp(self, "spiky", Nes.frame(2, 7.0), Vector2.ZERO, facing < 0)
