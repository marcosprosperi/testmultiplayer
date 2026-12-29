@tool
class_name Torch extends Node2D

## Wall torch for the stone levels: a flickering flame with a warm glow
## (just decoration, it doesn't touch anything)


func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	# Light on the wall in two flat rings that flicker, then the torch
	var frame = Nes.frame(2, 6.0, position.x)
	Nes.glow(self, Vector2(0, -8), 26 + frame * 2, Color(1.0, 0.65, 0.25, 0.10))
	Nes.glow(self, Vector2(0, -8), 15 + frame, Color(1.0, 0.75, 0.35, 0.16))
	Nes.stamp(self, "torch", frame, Vector2(0, 2))
