@tool
class_name Hawk extends Enemy

## Hawk flying back and forth in a zigzag: sharp dives down to head height
## and straight back up, every `zig` pixels. Land on it to squash it.


## Pixels it rises above its lowest point
@export var dive := 40.0
## Pixels flown forward from the top of a dive to the bottom
@export var zig := 40.0

func _init() -> void:
	stompable = true
	wait_for_it = true
	body_height = 10.0

func patrol_offset(t: float) -> Vector2:
	var base = super(t)
	var along = base.length()
	var z = maxf(zig, 1.0)
	# Down to 0 and up to -dive in straight lines
	var height = (z - absf(fposmod(along, z * 2.0) - z)) / z * dive
	return base + Vector2(0, -height)

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_dashed_line(Vector2.ZERO, travel, Color(1, 0.5, 0.3, 0.7), 1.0, 4.0)
	var state = draw_state()
	if state == "gone":
		return
	Nes.stamp(self, "hawk", 2 if state == "squashed" else Nes.frame(2, 8.0), Vector2.ZERO, facing < 0)
