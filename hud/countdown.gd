class_name Countdown extends Control

## F1-style start lights: one red light per second, then all green and "¡ARRANCA!"

const ART := preload("res://ui/race_art.gd")
const LIGHT_GAP = 26.0
const GO_DURATION = 1.2
const RED = Color("#f83800")
const GREEN = Color("#00b800")
const OFF = Color(0.15, 0.15, 0.17)

@onready var big_label: Label = $BigLabel

var _last_red := 0.0
var _go_time_left := 0.0
# Last countdown number we beeped for (0 = none yet / already started)
var _last_beep := 0

func _ready() -> void:
	big_label.add_theme_font_override("font", preload("res://ui/fonts/PressStart2P-Regular.ttf"))
	big_label.add_theme_color_override("font_outline_color", Color.BLACK)
	RaceManager.state_changed.connect(_on_state_changed)
	RaceManager.round_changed.connect(_on_state_changed)
	_on_state_changed()

func _process(delta: float) -> void:
	if _last_red > 0:
		_last_red = maxf(_last_red - delta, 0)
		queue_redraw()
	if _go_time_left > 0.0:
		_go_time_left -= delta
		modulate.a = clampf(_go_time_left / 0.4, 0.0, 1.0)
		if _go_time_left <= 0.0:
			visible = false

func _on_state_changed() -> void:
	modulate.a = 1.0
	match RaceManager.state:
		RaceManager.State.WAITING:
			_last_red = 0
			_last_beep = 0
			visible = true
			big_label.text = "Esperando a los jugadores..."
			big_label.add_theme_font_size_override("font_size", 8)
			big_label.add_theme_color_override("font_color", Color.WHITE)
		RaceManager.State.COUNTDOWN:
			if RaceManager.countdown_value != _last_beep:
				_last_beep = RaceManager.countdown_value
				_last_red = 1.0 if _last_beep == 1 else 0.0
				Sfx.play("beep")
			visible = true
			big_label.text = str(RaceManager.countdown_value)
			big_label.add_theme_font_size_override("font_size", 24)
			big_label.add_theme_color_override("font_color", RED)
		RaceManager.State.RACING:
			# Only celebrate the start if we saw the countdown (not late joiners)
			if visible:
				if _last_beep != 0:
					_last_beep = 0
					Sfx.play("go")
				big_label.text = "¡ARRANCA!"
				big_label.add_theme_font_size_override("font_size", 24)
				big_label.add_theme_color_override("font_color", GREEN)
				_go_time_left = GO_DURATION
	queue_redraw()

func _draw() -> void:
	var count = RaceManager.COUNTDOWN_FROM
	var center := Vector2(size.x / 2.0, 14.0)
	var width = (count - 1) * LIGHT_GAP
	if not RaceManager.arena() and _last_red > 0 and RaceManager.state == RaceManager.State.COUNTDOWN:
		var ready := _last_red <= 0.33
		var pos := center + Vector2(64, -9)
		ART.plate(self, Rect2(pos, Vector2(72, 18)), ART.GOLD if ready else ART.INK)
		ART.text(self, get_theme_default_font(), pos + Vector2(0, 12), "%s  TURBO" % Settings.key_name("right"), 9, Color.WHITE, 72)
		draw_rect(Rect2(pos + Vector2(3, 14), Vector2(66.0 * (1.0 - _last_red), 1)), ART.AQUA)
	# Gantry behind the lights
	ART.plate(self, Rect2(center.x - width / 2.0 - 20, center.y - 14, width + 40, 28), ART.INK)
	for i in count:
		var color = OFF
		match RaceManager.state:
			RaceManager.State.COUNTDOWN:
				if i < count - RaceManager.countdown_value + 1:
					color = RED
			RaceManager.State.RACING:
				color = GREEN
		var pos = Vector2(center.x - width / 2.0 + i * LIGHT_GAP, center.y)
		Nes.glow(self, pos, 9, color)
		if color != OFF:
			draw_rect(Rect2(pos + Vector2(-5, -5), Vector2(4, 2)), Color.WHITE)
			draw_rect(Rect2(pos + Vector2(-5, -5), Vector2(2, 4)), Color.WHITE)
