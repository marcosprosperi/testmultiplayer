@tool
class_name Fireball extends Enemy

## Ball of fire that jumps out of the lava every few seconds (up to travel.y
## above it) and falls back in. It can't be squashed; it can't hurt while
## it's under the lava.


## Seconds between jumps (the jump itself takes air_time)
@export var period := 2.6
@export var air_time := 1.2

func _init() -> void:
	stompable = false
	body_height = 10.0
	poll_overlaps = true

func _cycle(t: float) -> float:
	return fposmod(t + phase * period, period)

func patrol_offset(t: float) -> Vector2:
	var c = _cycle(t)
	if c >= air_time:
		return Vector2(0, 20)  # down in the lava
	var f = c / air_time
	facing = -1 if f > 0.5 else 1  # draw it flipped on the way down
	return Vector2(0, travel.y * 4.0 * f * (1.0 - f))

func harmful_at(t: float) -> bool:
	return _cycle(t) < air_time

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_dashed_line(Vector2.ZERO, Vector2(0, travel.y), Color(1, 0.5, 0.3, 0.7), 1.0, 4.0)
	if draw_state() == "gone" or position.y > _origin.y + 4:
		return
	# Its flames trail behind: down on the way up, up on the way down
	if facing < 0:
		Nes.stamp(self, "fireball", Nes.frame(2, 12.0))
	else:
		Nes.stamp(self, "fireball", Nes.frame(2, 12.0), Vector2(0, -14), false, Vector2(1, -1))
