extends Node2D

## Leaves carried by the wind in front of the camera, nearer ones bigger and
## faster. Placed from the clock, so there's nothing to keep track of

const COUNT = 9

func _process(_delta: float) -> void:
	# Stays on the screen; each leaf wraps around it at its own depth
	global_position = get_viewport().get_canvas_transform().affine_inverse().origin.round()
	queue_redraw()

func _draw() -> void:
	var view = get_viewport_rect().size
	var t = Time.get_ticks_msec() / 1000.0
	for i in COUNT:
		var depth = 0.7 + fposmod(i * 0.37, 1.0) * 0.9
		var x = i * 97.0 - t * 26.0 * depth - global_position.x * depth
		var y = i * 53.0 + t * 13.0 * depth - global_position.y * depth + sin(t * 1.7 + i) * 9.0
		var at = Vector2(fposmod(x, view.x + 20) - 10, fposmod(y, view.y + 20) - 10).round()
		Nes.stamp(self, "leaf", int(t * 3.0 + i) % 2, at, i % 2 == 0)
