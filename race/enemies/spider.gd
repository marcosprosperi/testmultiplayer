@tool
class_name Spider extends Enemy

## Spider hanging from the ceiling (the node) by its thread: drops travel.y
## down, dangles there a moment and climbs back up. Run under it while it's up.

const UP_TIME = 1.1
const DROP_TIME = 0.35
const DOWN_TIME = 0.6
const CLIMB_TIME = 1.1

func _init() -> void:
	stompable = true
	wait_for_it = true
	body_height = 12.0

func _cycle(t: float) -> float:
	var period = UP_TIME + DROP_TIME + DOWN_TIME + CLIMB_TIME
	return fposmod(t + phase * period, period)

func patrol_offset(t: float) -> Vector2:
	var c = _cycle(t)
	facing = 1
	if c < UP_TIME:
		return Vector2.ZERO
	c -= UP_TIME
	if c < DROP_TIME:
		return travel * pow(c / DROP_TIME, 2.0)
	c -= DROP_TIME
	if c < DOWN_TIME:
		return travel + Vector2(0, sin(c / DOWN_TIME * TAU) * 2.0)
	return travel * (1.0 - (c - DOWN_TIME) / CLIMB_TIME)

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	if state == "squashed":
		Nes.stamp(self, "spider", 2)
		return
	var top = _origin.y - position.y - 14.0 if not Engine.is_editor_hint() else -14.0
	draw_line(Vector2(0, top), Vector2(0, -12), Color("#fcfcfc"), 1.0)
	# It quivers just before letting go
	var c = _cycle(RaceManager.race_time()) if not Engine.is_editor_hint() else 0.0
	var shake = Nes.frame(2, 24.0) if c > UP_TIME - 0.4 and c < UP_TIME else 0
	Nes.stamp(self, "spider", Nes.frame(2, 8.0 if c > UP_TIME else 2.0), Vector2(shake, 0))
