@tool
class_name Banner extends Node2D

## Castle banner hanging from the ceiling, gently swaying (decoration)

@export var color := Color("#a8324a"):
	set(value):
		color = value
		queue_redraw()
@export var length := 34.0

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	Nes.stamp(self, "banner", Nes.frame(4, 3.0, position.x), Vector2(0, 38 * length / 34.0), false, Vector2(1, length / 34.0), null, color)
