class_name RaceTrack extends Control

## Progress bar from start (left) to finish (right): a pin per player in its
## color, yours bigger with an arrow, ticks where the flags are, and the part
## you've already run filled in your color


# [{progress: float, color: Color, is_local: bool}], set by the HUD every frame
var entries: Array = []:
	set(value):
		entries = value
		queue_redraw()
## Where the checkpoint flags are (0..1)
var flags: Array = []

func _draw() -> void:
	var y = roundf(size.y / 2.0)
	var left = 7.0
	var right = size.x - 10
	# A black bar with a white line, filled in blocks up to where you are
	draw_rect(Rect2(left - 3, y - 6, right - left + 6, 12), Color.BLACK)
	draw_rect(Rect2(left - 2, y - 5, right - left + 4, 10), Color.WHITE)
	draw_rect(Rect2(left - 1, y - 4, right - left + 2, 8), Color.BLACK)
	var mine = entries.filter(func(e): return e.is_local)
	var reached = lerpf(left, right, clampf(mine[0].progress, 0.0, 1.0)) if not mine.is_empty() else left
	var x = left
	while x + 4 < right:
		draw_rect(Rect2(x, y - 2, 4, 4), mine[0].color if x < reached and not mine.is_empty() else Color("#383838"))
		x += 6
	for flag in flags:
		var at = roundf(lerpf(left, right, flag))
		draw_rect(Rect2(at - 1, y - 4, 2, 8), Color("#f8b800"))
	Nes.stamp(self, "finish", 0, Vector2(right + 12, y + 7), false, Vector2.ONE * 0.4)
	for entry in entries:
		var at = Vector2(roundf(lerpf(left, right, clampf(entry.progress, 0.0, 1.0))), y)
		_draw_head(at, entry.color, entry.is_local)

# The racer's helmet: white with a black visor and the plume in their color
func _draw_head(at: Vector2, color: Color, big: bool) -> void:
	var art = Nes.runner(color)
	var part = Rect2(2, 0, 14, 12)
	var unit = 1.0 if big else 0.72
	draw_texture_rect_region(art, Rect2(at - part.size * unit / 2.0, part.size * unit), part)
	if big:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -11), at + Vector2(3, -11), at + Vector2(0, -7)]), Color("#f8b800"))
