@tool
extends Node2D

## The racers of the start screen: two of them big, in a pose, on either side

const COLORS = [Color("#f83800"), Color("#0078f8")]

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	for i in 2:
		var side := -1 if i == 0 else 1
		var foot := Vector2(240 + side * 162, 238)
		for x in 3:
			Nes.stamp(self, "box", [0, 0, 0, 1, 2, 3][Nes.frame(6, 7.0, x)], foot + Vector2((x - 1) * 32, 0), false, Vector2(2, 2))
		if Engine.is_editor_hint():
			continue
		# One jumps while the other one runs in place
		var jump := absf(sin(Time.get_ticks_msec() / 1000.0 * 2.6 + i * PI / 2.0))
		var pose: int = 4 if jump > 0.35 else [1, 2, 3, 2][Nes.frame(4, 9.0)]
		Nes.stamp(self, "runner", pose, foot + Vector2(0, -32 - roundf(jump * 12.0) * 3.0), side > 0, Vector2(3, 3), Nes.runner(COLORS[i]))
