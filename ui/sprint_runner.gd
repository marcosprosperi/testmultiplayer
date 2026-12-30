extends Node2D
## Same runner for the race, podium and lobby. The parent supplies the
## networked pose, tint and facing. Feet are at y=12 in sprite space.
## Where each pose is in the sheet (tools/gen_nes.py draws them in this order)
const POSES = {"hang": 5, "swing_front": 6, "swing_back": 7, "climb": 8, "flap_up": 9, "flap_down": 10, "fall": 11,
	"land": 12, "skid": 13, "dizzy": 14, "cheer": 15, "pump_up": 17, "pump_down": 18, "dive": 19, "float": 20}
const BLINK := 16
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
	var player = get_parent().get_parent()
	if player is Player:
		var level = RaceManager.current_level
		if is_instance_valid(level) and level is Level and not level.shows_runner():
			return
		index = POSES.get(player.pose, index)
	# Standing still, the eyes blink now and then
	if index == 0 and fmod(Time.get_ticks_msec() / 1000.0 + get_instance_id() % 7, 3.1) < 0.12:
		index = BLINK
	Nes.stamp(self, "runner", index, Vector2(0, 12), false, Vector2(1.0 - _stretch * 0.6, 1.0 + _stretch), Nes.runner(paint))
