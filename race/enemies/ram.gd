@tool
class_name Ram extends Enemy

## Ram that paws the ground (get ready!), charges head down to the other end of
## its field and stands there dizzy for a moment before charging back. It can
## be squashed: the best moment is while it sees stars.

const DIZZY_TIME = 1.0
const PAW_TIME = 0.8

func _init() -> void:
	stompable = true
	body_height = 13.0
	body_width = 20.0
	warning_distance = 90.0

# What it's doing at race time t: [which way (0 there, 1 back), seconds into it]
func _stage(t: float) -> Array:
	var half = DIZZY_TIME + PAW_TIME + travel.length() / speed
	var c = fposmod(t + phase * half * 2.0, half * 2.0)
	return [int(c >= half), fmod(c, half)]

func patrol_offset(t: float) -> Vector2:
	var stage = _stage(t)
	var along = clampf((stage[1] - DIZZY_TIME - PAW_TIME) * speed, 0.0, travel.length())
	facing = (1 if travel.x >= 0 else -1) * (-1 if stage[0] else 1)
	# Dizzy, it still looks the way it came charging
	if stage[1] < DIZZY_TIME:
		facing = -facing
	return travel.normalized() * (travel.length() - along if stage[0] else along)

func _draw() -> void:
	super()
	var state = draw_state()
	if state == "gone":
		return
	if state == "squashed":
		Nes.stamp(self, "ram", 4)
		return
	var time = _stage(RaceManager.race_time())[1] if not Engine.is_editor_hint() else 0.0
	if time < DIZZY_TIME:
		Nes.stamp(self, "ram", 0, Vector2.ZERO, facing < 0)
		for i in 3:
			var a = time * 7.0 + i * TAU / 3.0
			draw_rect(Rect2((Vector2(facing * 8 + cos(a) * 8.0, -17 + sin(a) * 2.5)).round(), Vector2(2, 2)), Color("#f8b800"))
	elif time < DIZZY_TIME + PAW_TIME:
		# Pawing, and steam out of its nose
		Nes.stamp(self, "ram", Nes.frame(2, 10.0), Vector2(Nes.frame(2, 20.0), 0), facing < 0)
		var puff = fmod(time, 0.4) / 0.4
		draw_rect(Rect2((Vector2(facing * (13 + puff * 8), -4 - puff * 3)).round(), Vector2(3, 3)), Color(1, 1, 1, 0.9))
	else:
		Nes.stamp(self, "ram", 2 + Nes.frame(2, 14.0), Vector2.ZERO, facing < 0)
		for i in 3:
			draw_rect(Rect2(Vector2(-facing * (14 + i * 6 + Nes.frame(3, 12.0) * 2), -2 - i), Vector2(3, 2)), Color("#bcbcbc"))
