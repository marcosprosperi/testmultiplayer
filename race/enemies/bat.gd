@tool
class_name Bat extends Enemy

## Bat that flies back and forth bobbing up and down. Land on it to squash it.


## How far it bobs up and down
@export var bob := 14.0

func _init() -> void:
	stompable = true
	body_height = 8.0

func patrol_offset(t: float) -> Vector2:
	return super(t) + Vector2(0, sin(t * 3.0 + phase * TAU) * bob)

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	Nes.stamp(self, "bat", 2 if state == "squashed" else Nes.frame(2, 8.0), Vector2.ZERO, facing < 0)
