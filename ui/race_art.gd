@tool
extends RefCounted

const INK := Color("#131939")
const BLUE := Color("#243569")
const GOLD := Color("#ffda38")
const AQUA := Color("#58f4e1")
const FONT := preload("res://ui/fonts/LilitaOne-Regular.ttf")

static func plate(c: CanvasItem, rect: Rect2, color: Color, rake := 5.0) -> void:
	var p := rect.position
	var e := rect.end
	var points := PackedVector2Array([p + Vector2(rake, 0), Vector2(e.x, p.y), e - Vector2(rake, 0), Vector2(p.x, e.y)])
	c.draw_colored_polygon(points, color)
	points.append(points[0])
	c.draw_polyline(points, INK, 1.5)
	c.draw_line(p + Vector2(rake + 1, 1.4), Vector2(e.x - 2, p.y + 1.4), Color(1,1,1,0.28), 1.2)

static func checks(c: CanvasItem, pos: Vector2, cols: int, rows: int, unit: float, skew := 0.0) -> void:
	for y in rows:
		for x in cols:
			var p := pos + Vector2(x * unit - y * skew, y * unit)
			var color := INK if (x + y) % 2 else Color.WHITE
			c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(unit,0), p + Vector2(unit-skew,unit), p + Vector2(-skew,unit)]), color)

static func bolt(c: CanvasItem, at: Vector2, scale: float, color: Color) -> void:
	var points := PackedVector2Array()
	for v in [Vector2(2,-6),Vector2(-4,1),Vector2(-0.5,1),Vector2(-2,6),Vector2(4,-1),Vector2(0.5,-1)]:
		points.append(at + v * scale)
	c.draw_colored_polygon(points, color)
