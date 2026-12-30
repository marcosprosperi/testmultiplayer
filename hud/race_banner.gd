class_name RaceBanner extends Control

## Big moments on screen: a card with the race number and the level's name
## before the start, and your place in huge letters when you cross the line

const ART := preload("res://ui/race_art.gd")
const TITLE_FONT = preload("res://ui/fonts/PressStart2P-Regular.ttf")
const PODIUM = [Color("#f8b800"), Color("#bcbcbc"), Color("#e45c10")]
const DIFFICULTY = ["", "Fácil", "Medio", "Difícil", "¡Extremo!"]
const DIFFICULTY_COLOR = [Color.WHITE, Color("#55efc4"), Color("#fdcb6e"), Color("#ff7675"), Color("#e056fd")]

# Intro card: how far it has slid in (0 = off screen, 1 = in place)
var _card := 0.0
var _card_target := 0.0
# Finish: seconds left showing your place, and which place
var _place_left := 0.0
var _place := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	RaceManager.state_changed.connect(_on_state_changed)
	RaceManager.round_changed.connect(_on_state_changed)
	RaceManager.player_finished.connect(_on_player_finished)

func _on_state_changed() -> void:
	match RaceManager.state:
		RaceManager.State.WAITING, RaceManager.State.COUNTDOWN:
			_card_target = 1.0 if RaceManager.level_title != "" else 0.0
		RaceManager.State.RACING:
			# Stays a moment after the start, then slides away
			get_tree().create_timer(1.0).timeout.connect(func(): _card_target = 0.0)

func _on_player_finished(id: int, place: int) -> void:
	if id == multiplayer.get_unique_id():
		_place = place
		_place_left = 2.2

func _process(delta: float) -> void:
	_card = move_toward(_card, _card_target, delta * 4.0)
	_place_left = maxf(_place_left - delta, 0.0)
	visible = _card > 0.0 or _place_left > 0.0
	queue_redraw()

func _draw() -> void:
	if _card > 0.0:
		_draw_card()
	if _place_left > 0.0:
		_draw_place()

func _draw_card() -> void:
	var font = get_theme_default_font()
	var race = "CARRERA %d DE %d" % [RaceManager.round_index + 1, RaceManager.rounds_total]
	var title = RaceManager.level_title.to_upper()
	var difficulty = DIFFICULTY[clampi(RaceManager.level_difficulty, 0, 4)]
	var width = maxf(TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 130) + 44
	# Slides in from the left with a little overshoot
	var t = ease(_card, -2.2)
	var at = Vector2(lerpf(-width, size.x / 2.0, t) - width / 2.0, size.y * 0.8 - 29).round()
	ART.plate(self, Rect2(at, Vector2(width, 58)), ART.INK)
	ART.checks(self, at + Vector2(6, 6), 4, 2, 4)
	ART.checks(self, at + Vector2(width - 22, 6), 4, 2, 4)
	ART.text(self, font, at + Vector2(0, 15), race, 9, Color.WHITE, width)
	ART.text(self, TITLE_FONT, at + Vector2(0, 37), title, 16, ART.GOLD, width)
	ART.text(self, font, at + Vector2(0, 51), difficulty, 9, DIFFICULTY_COLOR[RaceManager.level_difficulty], width)
	var level = RaceManager.current_level
	var help = level.help_text() if is_instance_valid(level) and level is Level else ""
	if help != "":
		# What this one is about
		var wide = font.get_string_size(help, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 16
		var under = Vector2(roundf(at.x + (width - wide) / 2.0), at.y + 60)
		ART.plate(self, Rect2(under, Vector2(wide, 16)), ART.INK)
		ART.text(self, font, under + Vector2(0, 11), help, 9, Color.WHITE, wide)

func _draw_place() -> void:
	var age = 2.2 - _place_left
	# Pops in big, settles, and blinks out at the end
	if _place_left < 0.5 and int(_place_left * 16.0) % 2 == 0:
		return
	var scale_now = 1.0 + maxf(0.0, 0.5 - age) * 1.2
	var color = PODIUM[_place - 1] if _place <= 3 else Color.WHITE
	draw_set_transform(Vector2(size.x / 2.0, size.y * 0.42), 0.0, Vector2.ONE * scale_now)
	ART.text(self, TITLE_FONT, Vector2(-200, 0), "¡%dº!" % _place, 32, color, 400)
	var line = "¡Ganaste la carrera!" if _place == 1 else "Llegaste en el puesto %d" % _place
	ART.text(self, get_theme_default_font(), Vector2(-200, 20), line, 12, Color.WHITE, 400)
	draw_set_transform(Vector2.ZERO)
