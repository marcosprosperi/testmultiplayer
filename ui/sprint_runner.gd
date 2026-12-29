extends Node2D
## Same runner for the race, podium and lobby. The parent supplies the
## networked pose, tint and facing. Feet are at y=12 in sprite space.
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

func _draw() -> void:
	var index := 0
	match get_parent().animation:
		&"run":
			index = [1, 2, 3, 2][int(_phase / (TAU / 4.0)) % 4]
		&"jump":
			index = 4
	Nes.stamp(self, "runner", index, Vector2(0, 12), false, Vector2(1.0 - _stretch * 0.6, 1.0 + _stretch), Nes.runner(paint))
