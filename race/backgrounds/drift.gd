extends Node2D

## What the wind carries in front of the camera: leaves, snow, embers...
## nearer ones faster. Placed from the clock, so there's nothing to keep track of

@export_enum("leaf", "snow", "ember", "firefly", "spark") var kind := "leaf"

# [sheet, how many, speed, sway, frames per second]
const KINDS = {
	"leaf": ["leaf", 9, Vector2(-26, 13), 9.0, 3.0],
	"snow": ["flake", 46, Vector2(-16, 34), 5.0, 0.5],
	"ember": ["ember", 26, Vector2(9, -30), 7.0, 6.0],
	"firefly": ["glint", 10, Vector2(-5, 2), 16.0, 1.5],
	"spark": ["glint", 7, Vector2(3, -3), 10.0, 1.5],
}

func _process(_delta: float) -> void:
	# Stays on the screen; each one wraps around it at its own depth
	global_position = get_viewport().get_canvas_transform().affine_inverse().origin.round()
	queue_redraw()

func _draw() -> void:
	var set_up = KINDS[kind]
	var view = get_viewport_rect().size / get_viewport().get_canvas_transform().get_scale()
	var t = Time.get_ticks_msec() / 1000.0
	for i in set_up[1]:
		var depth = 0.7 + fposmod(i * 0.37, 1.0) * 0.9
		var at = Vector2(i * 97.0, i * 53.0) + set_up[2] * t * depth - global_position * depth
		at += Vector2(0.4 * cos(t * 1.3 + i * 2.0), sin(t * 1.7 + i)) * set_up[3]
		at = Vector2(fposmod(at.x, view.x + 20), fposmod(at.y, view.y + 20)) - Vector2(10, 10)
		Nes.stamp(self, set_up[0], int(t * set_up[4] + i) % 2, at.round(), i % 2 == 0)
