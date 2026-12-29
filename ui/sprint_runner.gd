extends Node2D
## Same runner for the race, podium and lobby. The parent supplies the
## networked pose, tint and facing. Feet are at y=12 in sprite space.
const INK := Color("#141934")
const GOLD := Color("#ffca2c")
const STEEL := Color("#9fbfe7")
var paint := Color.WHITE
var _phase := 0.0
var _airborne := false
var _stretch := 0.0

func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * 18, TAU * 4)
	# Stretches when jumping and flattens when landing, then settles
	var airborne: bool = get_parent().animation == &"jump"
	if airborne != _airborne:
		_airborne = airborne
		_stretch = 0.3 if airborne else -0.32
	_stretch = move_toward(_stretch, 0.0, delta * 2.0)
	queue_redraw()

func _stroke(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	draw_line(a, b, color, width, true)
	draw_circle(a, width / 2, color)
	draw_circle(b, width / 2, color)

func _draw() -> void:
	if Nes.on():
		_draw_nes()
		return
	var sprite := get_parent() as AnimatedSprite2D
	var running := sprite.animation == &"run"
	var airborne := sprite.animation == &"jump"
	var stride := sin(_phase) if running else (0.86 if airborne else 0.0)
	var lift := absf(stride) * 1.1 if running else (0.0 if airborne else sin(_phase * 0.25) * 0.3)
	var lean := 1.2 if running else 0.0
	var dark := paint.darkened(0.28)
	# Alternating boots, planted on the forward half of the stride.
	for side in [-1, 1]:
		var heel := Vector2(side * (2 + stride * 3.8), 10 - (maxf(0, side * cos(_phase)) * 3 if running else 0.0))
		if airborne:
			heel.y -= 3 if side == -1 else 1
		_stroke(Vector2(0,6-lift), heel, 3.3, INK)
		_stroke(heel, heel + Vector2(1.5,0), 3.8, INK)
		_stroke(heel, heel + Vector2(1.5,0), 1.65, paint)
	draw_set_transform(Vector2(lean, -lift))
	# Scarf, jacket and gauntlets.
	var tail := Vector2(-10-lean, 2+sin(_phase)*0.8)
	_stroke(Vector2(-2,3), tail, 3.8, INK)
	_stroke(Vector2(-2,3), tail, 1.8, paint)
	_stroke(Vector2(-1,2), Vector2(-lean,5.5), 9, INK)
	_stroke(Vector2(-1,2), Vector2(-lean,5.5), 6.7, paint)
	draw_line(Vector2(-3.6-lean,6), Vector2(3-lean,6), GOLD, 1.4)
	for side in [-1,1]:
		var fist := Vector2(side * (4 - stride * 2.5)-lean, 4 + side * stride)
		draw_circle(fist, 2.6, INK)
		draw_circle(fist, 1.55, GOLD)
	# Plume, helmet, visor and metal chin guard.
	draw_set_transform(Vector2(lean, -lift), 0.08 if running else -0.03)
	_stroke(Vector2(-1,-6), Vector2(-7,-9), 4.7, INK)
	_stroke(Vector2(-1,-6), Vector2(-7,-9), 2.6, paint)
	_stroke(Vector2(-2,-2.8), Vector2(2,-2.8), 12.6, INK)
	_stroke(Vector2(-2,-2.8), Vector2(2,-2.8), 10.2, STEEL)
	_stroke(Vector2(-2,-4.4), Vector2(2,-4.4), 6.4, Color("#edfaff"))
	_stroke(Vector2(-2,-2.5), Vector2(6,-2.5), 5.9, INK)
	_stroke(Vector2(-4,-5.3), Vector2(7,-6), 2.4, INK)
	_stroke(Vector2(-4,-5.3), Vector2(7,-6), 1.5, paint)
	_stroke(Vector2(1,-3.2),Vector2(1.4,-1.8),1.35,Color.WHITE)
	_stroke(Vector2(6,-3.4),Vector2(5.7,-2),1.15,Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(-3,-1), Vector2(3,0.4), Vector2(7,-0.6), Vector2(5,1.8), Vector2(0,2)]), STEEL)
	draw_circle(Vector2(-5,-2),3.45,INK)
	draw_circle(Vector2(-5,-2),2.45,dark)
	draw_circle(Vector2(-5,-2),1.45,GOLD)
	draw_circle(Vector2(-5.4,-2.6),0.61,Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw_nes() -> void:
	var index := 0
	match get_parent().animation:
		&"run":
			index = [1, 2, 3, 2][int(_phase / (TAU / 4.0)) % 4]
		&"jump":
			index = 4
	Nes.stamp(self, "runner", index, Vector2(0, 12), false, Vector2(1.0 - _stretch * 0.6, 1.0 + _stretch), Nes.runner(paint))
