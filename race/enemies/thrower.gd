@tool
class_name Thrower extends Enemy

## Stands somewhere and lobs things that land at `aim` (from its feet), over and
## over: a monkey with coconuts, a snowman, a skeleton with its bones, an imp.
## It raises its arm just before. Squash it and it stops for a while.

const WINDUP = 0.45
const AMMO = {"monkey": "coconut", "snowman": "snowball", "skeleton": "bone", "imp": "flare"}

@export_enum("monkey", "snowman", "skeleton", "imp") var who := "monkey"
@export var aim := Vector2(-128, 0)
## How high over the straight line the throw goes
@export var arc := 48.0
@export var period := 2.4
@export var air_time := 1.1

func _init() -> void:
	stompable = true
	body_height = 15.0
	travel = Vector2.ZERO

func _ready() -> void:
	super()
	facing = 1 if aim.x > 0 else -1
	if not Engine.is_editor_hint():
		var hand = Vector2(facing * 7, -8)
		add_child(Shot.make(self, AMMO[who], hand, aim - hand, arc, 0.0, air_time))

## Seconds since the last throw at race time t
func cycle_at(t: float) -> float:
	return fposmod(t + phase * period, period)

func patrol_offset(_t: float) -> Vector2:
	return Vector2.ZERO

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_dashed_line(Vector2.ZERO, aim, Color(1, 0.5, 0.3, 0.7), 1.0, 4.0)
	var state = draw_state()
	if state == "gone":
		return
	var c = cycle_at(RaceManager.race_time()) if not Engine.is_editor_hint() else 1.0
	var pose = 3 if state == "squashed" else (2 if c < 0.3 else (1 if c > period - WINDUP else 0))
	if pose == 1:
		Nes.stamp(self, AMMO[who], 0, Vector2(-facing * 7, -13))
	Nes.stamp(self, who, pose, Vector2.ZERO, facing < 0)
