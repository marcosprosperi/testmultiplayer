@tool
class_name Ghost extends Enemy

## Ghost floating back and forth. It can't be squashed, but every few seconds
## it fades away and you can go right through it.

## Seconds solid, then fading out, invisible and fading back in
const SOLID_TIME = 2.6
const FADE_TIME = 0.3
const GONE_TIME = 1.6

@export var bob := 6.0

func _init() -> void:
	stompable = false
	wait_for_it = true
	body_height = 14.0
	poll_overlaps = true

func patrol_offset(t: float) -> Vector2:
	return super(t) + Vector2(0, sin(t * 2.0 + phase * TAU) * bob)

func _cycle(t: float) -> float:
	var period = SOLID_TIME + GONE_TIME + FADE_TIME * 2.0
	return fposmod(t + phase * period, period)

## How visible (0..1) at race time t
func opacity_at(t: float) -> float:
	var c = _cycle(t)
	if c < SOLID_TIME:
		return 1.0
	c -= SOLID_TIME
	if c < FADE_TIME:
		return 1.0 - c / FADE_TIME
	c -= FADE_TIME
	if c < GONE_TIME:
		return 0.0
	return (c - GONE_TIME) / FADE_TIME

func harmful_at(t: float) -> bool:
	return opacity_at(t) > 0.5

func _draw() -> void:
	super()
	# Fading out, the old way: whole or not at all, faster and faster; what's
	# left of it while it's gone is a faint shape
	var alpha = opacity_at(RaceManager.race_time()) if not Engine.is_editor_hint() else 1.0
	if alpha < 1.0:
		alpha = 1.0 if alpha > 0.0 and Nes.frame(2, 24.0) == 0 else 0.16
	Nes.stamp(self, "ghost", Nes.frame(2, 5.0), Vector2(0, 1), facing < 0, Vector2.ONE, null, Color(1, 1, 1, alpha))
