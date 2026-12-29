@tool
class_name Golem extends Enemy

## Stone giant guarding the way. Raises its fists and slams the floor: a wave
## runs out each way (jump it). Too hard to squash, but its head is a fine
## place to jump off.

const WINDUP = 0.7
const DOWN_TIME = 0.5

@export var period := 3.0
## How far the waves run, and how fast
@export var reach := 144.0
@export var wave_speed := 130.0

func _init() -> void:
	stompable = true
	springy = -380.0
	body_height = 36.0
	body_width = 30.0
	warning_distance = 76.0
	travel = Vector2.ZERO

func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		for side in [-1, 1]:
			add_child(Shot.make(self, "wave", Vector2(side * 22, 0), Vector2(side * reach, 0), 0.0, 0.0, reach / wave_speed))

## Seconds since the last slam at race time t
func cycle_at(t: float) -> float:
	return fposmod(t + phase * period, period)

func patrol_offset(_t: float) -> Vector2:
	return Vector2.ZERO

var _last_cycle := 0.0

func _physics_process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	var c = cycle_at(RaceManager.race_time())
	if c < _last_cycle and RaceManager.can_move():
		Sfx.play_at("slam", global_position)
		Fx.spawn(Fx.DUST, global_position + Vector2(-20, 0))
		Fx.spawn(Fx.DUST, global_position + Vector2(20, 0))
	_last_cycle = c

func _draw() -> void:
	var c = cycle_at(RaceManager.race_time()) if not Engine.is_editor_hint() else 1.0
	var pose = 2 if c < DOWN_TIME else (1 if c > period - WINDUP else 0)
	Nes.stamp(self, "golem", pose, Vector2(Nes.frame(2, 20.0) if pose == 1 else 0, 0))
