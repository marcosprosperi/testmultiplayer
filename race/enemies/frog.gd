@tool
class_name Frog extends Enemy

## Frog that hops back and forth. Land on it to squash it, but watch out:
## it jumps up at you.

## Seconds per hop (in the air + resting)
const HOP_TIME = 1.1
const AIR_TIME = 0.5
const HOP_LENGTH = 32.0

@export var hop_height := 22.0

func _init() -> void:
	stompable = true
	body_height = 10.0

func patrol_offset(t: float) -> Vector2:
	var length = travel.length()
	if length < 1.0:
		return Vector2.ZERO
	var hops = maxi(1, roundi(length / HOP_LENGTH))
	var leg = hops * HOP_TIME
	var d = fposmod(t + phase * leg * 2.0, leg * 2.0)
	var forward = d < leg
	var local = d if forward else d - leg
	var k = floorf(local / HOP_TIME)
	var f = clampf((local - k * HOP_TIME) / AIR_TIME, 0.0, 1.0)
	var along = (k + f) / hops * length
	if not forward:
		along = length - along
	var direction = signf(travel.x) if travel.x != 0 else 1.0
	facing = int(direction) if forward else -int(direction)
	var up = sin(PI * f) * hop_height if f < 1.0 else 0.0
	return travel.normalized() * along + Vector2(0, -up)

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	var in_air = position.y < _origin.y - 1.0
	Nes.stamp(self, "frog", 2 if state == "squashed" else (1 if in_air else 0), Vector2.ZERO, facing < 0)
