@tool
extends Node2D

const ART := preload("res://ui/race_art.gd")
const KNIGHT := preload("res://resources/sprint.svg")
const CYAN := preload("res://resources/sprint_blue.gdshader")

func _ready() -> void:
	for side in [-1, 1]:
		var knight := Sprite2D.new()
		knight.texture = KNIGHT
		knight.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		knight.position = Vector2(240 + 164 * side, 144)
		knight.scale = Vector2(-side, 1) * 0.205
		if side == 1:
			var enamel := ShaderMaterial.new()
			enamel.shader = CYAN
			knight.material = enamel
		add_child(knight)

func _draw() -> void:
	for side in [-1, 1]:
		var accent := Color("#ff4059") if side == -1 else Color("#24d6ff")
		# Sloping speed stripes and a cutaway checkered wing behind each runner.
		draw_set_transform(Vector2(240,0), 0, Vector2(side,1))
		draw_colored_polygon(PackedVector2Array([Vector2(260,75),Vector2(100,142),Vector2(106,175),Vector2(260,129)]), ART.INK)
		draw_colored_polygon(PackedVector2Array([Vector2(260,80),Vector2(106,144),Vector2(106,168),Vector2(260,115)]), accent)
		for j in 3:
			draw_line(Vector2(126+j*18,178+j*5),Vector2(252,135+j*11), Color.WHITE, 3-j*0.8, true)
		draw_set_transform(Vector2(240+side*135,30), -side*0.13, Vector2(side,1))
		ART.checks(self, Vector2(0,0), 8, 3, 6, 1.5)
		draw_set_transform(Vector2(240+side*162,210),0,Vector2(1,0.10))
		draw_circle(Vector2.ZERO, 49, Color("17194065"))
	draw_set_transform(Vector2.ZERO)
