@tool
class_name Mole extends Enemy

## Mole digging along: underground it's only a mound of earth on the move (run
## over it as you like), then it pops out for a moment at each of its holes.

## Holes are this far apart
const STEP = 48.0
const DIG_TIME = 1.1
const OUT_TIME = 1.0

func _init() -> void:
	stompable = true
	wait_for_it = true
	body_height = 14.0
	poll_overlaps = true

func patrol_offset(t: float) -> Vector2:
	var hops = maxi(1, roundi(travel.length() / STEP))
	var leg = DIG_TIME + OUT_TIME
	var c = fposmod(t + phase * leg * hops * 2.0, leg * hops * 2.0)
	var k = int(c / leg)
	var f = clampf((c - k * leg) / DIG_TIME, 0.0, 1.0)
	var along = k + f
	facing = 1 if k < hops else -1
	if along > hops:
		along = hops * 2.0 - along
	return travel * along / hops

func _out_for(t: float) -> float:
	var hops = maxi(1, roundi(travel.length() / STEP))
	var leg = DIG_TIME + OUT_TIME
	return fmod(fposmod(t + phase * leg * hops * 2.0, leg * hops * 2.0), leg) - DIG_TIME

func harmful_at(t: float) -> bool:
	return _out_for(t) > 0.06

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	if state == "squashed":
		Nes.stamp(self, "mole", 4)
		return
	var out = _out_for(RaceManager.race_time()) if not Engine.is_editor_hint() else 1.0
	if out <= 0.0:
		# About to come out, the mound shakes
		var shake = Nes.frame(2, 24.0) if out > -0.35 else 0
		Nes.stamp(self, "mole", Nes.frame(2, 8.0), Vector2(shake, 0), false, Vector2(1.0, 1.4 if shake else 1.0))
	else:
		Nes.stamp(self, "mole", 2 + Nes.frame(2, 5.0), Vector2.ZERO, false, Vector2(1.0, minf(out / 0.08, 1.0)))
