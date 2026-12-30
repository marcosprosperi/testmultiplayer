@tool
class_name Tin extends Enemy

## A wind-up tin soldier. With `travel` it marches back and forth; without, it
## stands there and shoots along the ground, taking aim just before.

const PERIOD := 2.3
const WINDUP := 0.45

@export var right := false
@export var reach := 190.0

func _init() -> void:
	speed = 55.0
	body_height = 15.0

func _ready() -> void:
	super()
	if travel == Vector2.ZERO:
		facing = 1 if right else -1
		if not Engine.is_editor_hint():
			add_child(Shot.make(self, "pellet", Vector2(facing * 8, -2), Vector2(facing * reach, 0), 0.0, 0.0, reach / 150.0))

func cycle_at(t: float) -> float:
	return fposmod(t + phase * PERIOD, PERIOD)

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	var pose = Nes.frame(2, 6.0)
	if state == "squashed":
		pose = 3
	elif travel == Vector2.ZERO:
		pose = 2
		if not Engine.is_editor_hint():
			var c = cycle_at(RaceManager.race_time())
			if c > PERIOD - WINDUP and int(c * 14.0) % 2 == 0:
				draw_circle(Vector2(facing * 9, -9), 2.5, Color.WHITE)
	Nes.stamp(self, "tin", pose, Vector2.ZERO, facing < 0)
