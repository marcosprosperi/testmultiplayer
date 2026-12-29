class_name Countdown extends Control

## F1-style start lights: one red light per second, then all green and "¡ARRANCA!"

const ART := preload("res://ui/race_art.gd")
const LIGHT_RADIUS = 9.0
const LIGHT_GAP = 26.0
const GO_DURATION = 1.2
const RED = Color("#ff3b30")
const GREEN = Color("#34c759")
const OFF = Color(0.15, 0.15, 0.17)

@onready var big_label: Label = $BigLabel

var _last_red := 0.0
var _go_time_left := 0.0
# Last countdown number we beeped for (0 = none yet / already started)
var _last_beep := 0

func _ready() -> void:
	big_label.add_theme_font_override("font", preload("res://ui/fonts/LilitaOne-Regular.ttf"))
	big_label.add_theme_color_override("font_outline_color", Color(0.17, 0.11, 0.23))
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
			big_label.add_theme_font_size_override("font_size", 12)
			big_label.add_theme_color_override("font_color", Color.WHITE)
		RaceManager.State.COUNTDOWN:
			if RaceManager.countdown_value != _last_beep:
				_last_beep = RaceManager.countdown_value
				_last_red = 1.0 if _last_beep == 1 else 0.0
				Sfx.play("beep")
			visible = true
			big_label.text = str(RaceManager.countdown_value)
			big_label.add_theme_font_size_override("font_size", 32)
			big_label.add_theme_color_override("font_color", RED)
		RaceManager.State.RACING:
			# Only celebrate the start if we saw the countdown (not late joiners)
			if visible:
				if _last_beep != 0:
					_last_beep = 0
					Sfx.play("go")
				big_label.text = "¡ARRANCA!"
				big_label.add_theme_font_size_override("font_size", 32)
				big_label.add_theme_color_override("font_color", GREEN)
				_go_time_left = GO_DURATION
	queue_redraw()

func _draw() -> void:
	var count = RaceManager.COUNTDOWN_FROM
	var center := Vector2(size.x / 2.0, 14.0)
	var width = (count - 1) * LIGHT_GAP
	if _last_red > 0 and RaceManager.state == RaceManager.State.COUNTDOWN:
		var ready := _last_red <= 0.33
		var pos := center + Vector2(68, -8)
		ART.plate(self, Rect2(pos,Vector2(64,16)), ART.GOLD if ready else ART.INK)
		var label := "%s   TURBO" % Settings.key_name("right")
		draw_string(ART.FONT, pos + Vector2(0,12), label, HORIZONTAL_ALIGNMENT_CENTER, 64, 10, ART.INK if ready else Color.WHITE)
		draw_line(pos + Vector2(2,16), pos + Vector2(2+59*(1-_last_red),16), ART.AQUA, 2)
	# Gantry behind the lights
	ART.plate(self, Rect2(center.x - width / 2.0 - 24, center.y - 13, width + 48, 26), ART.BLUE, 7)
	for side in [-1,1]:
		ART.checks(self, center + Vector2(side * (width / 2.0 + 28) - 6, -6), 3, 3, 4, 0.8)
	for i in count:
		var color = OFF
		match RaceManager.state:
			RaceManager.State.COUNTDOWN:
				if i < count - RaceManager.countdown_value + 1:
					color = RED
			RaceManager.State.RACING:
				color = GREEN
		var pos = Vector2(center.x - width / 2.0 + i * LIGHT_GAP, center.y)
		draw_circle(pos, LIGHT_RADIUS + 1.5, Color.BLACK)
		draw_circle(pos, LIGHT_RADIUS, color)
		if color != OFF:
			draw_circle(pos, LIGHT_RADIUS + 4, Color(color, 0.19))
			draw_circle(pos + Vector2(-2,-3), 2.8, Color(1,1,1,0.58))
