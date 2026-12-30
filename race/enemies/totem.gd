@tool
class_name Totem extends Enemy

## A carved trunk that spits seeds along the ground. It can't be squashed:
## jump over it.

const PERIOD := 2.6

@export var right := false
@export var reach := 200.0

func _init() -> void:
	stompable = false
	travel = Vector2.ZERO
	body_height = 28.0
	body_width = 16.0

func _ready() -> void:
	super()
	facing = 1 if right else -1
	if not Engine.is_editor_hint():
		add_child(Shot.make(self, "pellet", Vector2(facing * 9, -3), Vector2(facing * reach, 0), 0.0, 0.0, reach / 130.0))

func cycle_at(t: float) -> float:
	return fposmod(t + phase * PERIOD, PERIOD)

func patrol_offset(_t: float) -> Vector2:
	return Vector2.ZERO

func _draw() -> void:
	super()
	if draw_state() != "alive":
		return
	var c = cycle_at(RaceManager.race_time()) if not Engine.is_editor_hint() else 1.0
	Nes.stamp(self, "totem", 1 if c < 0.3 or c > PERIOD - 0.35 else 0, Vector2.ZERO, facing < 0)
