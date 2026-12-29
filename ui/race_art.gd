@tool
extends RefCounted

const INK := Color.BLACK
const BLUE := Color("#0f0d4d")
const GOLD := Color("#f8b800")
const AQUA := Color("#3cbcfc")
const FONT := preload("res://ui/fonts/PressStart2P-Regular.ttf")

## A console-style box: black edge, white line, flat color
static func plate(c: CanvasItem, rect: Rect2, color: Color) -> void:
	c.draw_rect(rect, INK)
	c.draw_rect(rect.grow(-1), Color.WHITE)
	c.draw_rect(rect.grow(-2), color)

static func checks(c: CanvasItem, pos: Vector2, cols: int, rows: int, unit: float) -> void:
	for y in rows:
		for x in cols:
			c.draw_rect(Rect2(pos + Vector2(x, y) * unit, Vector2(unit, unit)), INK if (x + y) % 2 else Color.WHITE)

## Letters with a black edge. width > 0 centers them in it
static func text(c: CanvasItem, font: Font, at: Vector2, value: String, size: int, color: Color, width := -1.0) -> void:
	var align = HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	c.draw_string_outline(font, at, value, align, width, size, 4, Color(INK, color.a))
	c.draw_string(font, at, value, align, width, size, color)
