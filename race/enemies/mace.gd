@tool
class_name Mace extends Enemy

## Spiked ball on a chain swinging like a pendulum from where the node is
## (hang it from a ceiling). travel.x is the chain's length. Can't be squashed.

const BALL = 8.0

## Widest swing each way, in radians
@export var swing := 1.0
## Seconds for a full swing there and back
@export var period := 2.4

func _init() -> void:
	stompable = false
	wait_for_it = true
	body_height = BALL * 2.0

func patrol_offset(t: float) -> Vector2:
	var a = swing * sin(TAU * (t / period + phase))
	facing = 1 if cos(TAU * (t / period + phase)) > 0 else -1
	# The node sits under the ball, whose center hangs at the chain's end
	return Vector2(sin(a), cos(a)) * travel.x + Vector2(0, BALL)

func _draw() -> void:
	var anchor = (_origin - position) if not Engine.is_editor_hint() else Vector2.ZERO
	var ball = Vector2(0, -BALL) if not Engine.is_editor_hint() else Vector2(0, travel.x)
	if Engine.is_editor_hint():
		draw_arc(anchor, travel.x, PI / 2.0 - swing, PI / 2.0 + swing, 16, Color(1, 0.5, 0.3, 0.7), 1.0)
	var links = int(travel.x / 7.0)
	for i in links:
		Nes.stamp(self, "chain", 0, anchor.lerp(ball, float(i) / links).round() + Vector2(0, 3))
	Nes.stamp(self, "mace", 0, ball + Vector2(0, 13))
