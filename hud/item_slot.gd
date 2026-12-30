class_name ItemSlot extends Control

## Bottom-right box with the power-up you're holding and the key to use it

const ART := preload("res://ui/race_art.gd")
const BOX = 34.0
## The slot spins through power-ups this long before showing yours
const ROLL_TIME = 0.9

## While spinning you can't use it yet (the player checks this)
static var rolling := false

var _held := ""
var _roll_left := 0.0
var _roll_shown := ""
var _roll_tick := 0.0

func _exit_tree() -> void:
	rolling = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	size = Vector2(BOX + 4, BOX + 14)
	position = get_parent().get_viewport().get_visible_rect().size - size - Vector2(8, 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	RaceManager.items_changed.connect(queue_redraw)

func _process(delta: float) -> void:
	position = get_viewport_rect().size - size - Vector2(8, 6)
	var item = RaceManager.item_of(multiplayer.get_unique_id())
	if item != _held:
		_roll_tick = 0.0
		_roll_left = 0.0 if item == "" else ROLL_TIME
		_held = item
	if _roll_left > 0.0:
		_roll_left -= delta
		_roll_tick -= delta
		if _roll_tick <= 0.0:
			# Slows down as it's about to stop
			_roll_tick = lerpf(0.05, 0.16, 1.0 - _roll_left / ROLL_TIME)
			_roll_shown = PowerUps.NAMES.keys().pick_random()
			Sfx.play_ui("ui_hover")
		if _roll_left <= 0.0:
			Sfx.play("item_box")
			_pop()
	rolling = _roll_left > 0.0
	visible = RaceManager.arena() == null and (PlayersManager.items_enabled() and not RaceManager.has_finished(multiplayer.get_unique_id()))
	var level = RaceManager.current_level
	if is_instance_valid(level) and level is Level and level.own_action:
		visible = false
	queue_redraw()

func _draw() -> void:
	var item = RaceManager.item_of(multiplayer.get_unique_id())
	var rect = Rect2(Vector2(2, 0), Vector2(BOX, BOX))
	ART.plate(self, rect, ART.BLUE)
	var font = get_theme_default_font()
	if item == "":
		ART.text(self, ART.FONT, Vector2(2, BOX / 2.0 + 6), "?", 12, Color(1, 1, 1, 0.25), BOX)
		return
	# A gold edge once it's yours to use; while it spins, it fills up
	var edge = 1.0 - _roll_left / ROLL_TIME if rolling else 1.0
	draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2((BOX - 2) * edge, 1)), ART.GOLD)
	draw_rect(Rect2(rect.position + Vector2(1, BOX - 2), Vector2((BOX - 2) * edge, 1)), ART.GOLD)
	if rolling:
		PowerUps.draw_icon(self, _roll_shown, rect.get_center(), 16.0)
		return
	var bounce = roundf(absf(sin(Time.get_ticks_msec() / 250.0)) * 2.0)
	PowerUps.draw_icon(self, item, rect.get_center() + Vector2(0, 1 - bounce), 24.0)
	ART.text(self, font, Vector2(0, BOX + 11), Settings.key_name("use_item"), 9, Color.WHITE, BOX + 4)

# The slot jumps when the spinning stops on your power-up
func _pop() -> void:
	pivot_offset = size / 2.0
	scale = Vector2.ONE * 1.3
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
