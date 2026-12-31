class_name ItemSlot extends Control

## Bottom-right box with the power-up you're holding and the key to use it

const ART := preload("res://ui/race_art.gd")
const BOX = 34.0
## The slot spins through power-ups this long before showing yours
const ROLL_TIME = 0.9

## While spinning you can't use it yet (the player checks this)
static var rolling := false

## How the race is shown (see RaceInfo): each way has its place for the slot
var style := 0

var _held := ""
var _roll_left := 0.0
var _roll_shown := ""
var _roll_tick := 0.0
var _popping := false

func _exit_tree() -> void:
	rolling = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	size = Vector2(BOX + 4, BOX + 14)
	position = get_parent().get_viewport().get_visible_rect().size - size - Vector2(8, 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	RaceManager.items_changed.connect(queue_redraw)

func _process(delta: float) -> void:
	var view = get_viewport_rect().size
	match style:
		RaceInfo.STRIP: position = Vector2(view.x - 40, view.y - 29)
		RaceInfo.ARCADE: position = Vector2(398, 13)
		RaceInfo.MINIMAL: position = Vector2(view.x - 40, 10)
		_: position = view - size - Vector2(8, 6)
	pivot_offset = size / 2.0 if _fit() == 1.0 else Vector2.ZERO
	if not _popping:
		scale = Vector2.ONE * _fit()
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
	queue_redraw()

func _draw() -> void:
	var item = RaceManager.item_of(multiplayer.get_unique_id())
	var rect = Rect2(Vector2(2, 0), Vector2(BOX, BOX))
	# (some go without a box)
	var bare = style == RaceInfo.ARCADE or style == RaceInfo.MINIMAL
	if not bare:
		ART.plate(self, rect, ART.BLUE)
	var font = get_theme_default_font()
	if item == "":
		if style == RaceInfo.MINIMAL:
			return
		ART.text(self, ART.FONT, Vector2(2, BOX / 2.0 + 6), "?", 12, Color(1, 1, 1, 0.25), BOX)
		return
	# A gold edge once it's yours to use; while it spins, it fills up
	var edge = 1.0 - _roll_left / ROLL_TIME if rolling else 1.0
	if not bare:
		draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2((BOX - 2) * edge, 1)), ART.GOLD)
		draw_rect(Rect2(rect.position + Vector2(1, BOX - 2), Vector2((BOX - 2) * edge, 1)), ART.GOLD)
	if rolling:
		PowerUps.draw_icon(self, _roll_shown, rect.get_center(), 16.0)
		return
	var bounce = roundf(absf(sin(Time.get_ticks_msec() / 250.0)) * 2.0)
	PowerUps.draw_icon(self, item, rect.get_center() + Vector2(0, 1 - bounce), 24.0)
	# (in the strip there's no room underneath)
	var key_at = Vector2(-42, 23) if style == RaceInfo.STRIP else Vector2(-10, BOX + 11)
	ART.text(self, font, key_at, Settings.key_name("use_item"), 9 if style != RaceInfo.ARCADE else 12, Color.WHITE, BOX + 24)

func _fit() -> float:
	return {RaceInfo.STRIP: 0.75, RaceInfo.ARCADE: 0.6, RaceInfo.MINIMAL: 0.8}.get(style, 1.0)

# The slot jumps when the spinning stops on your power-up
func _pop() -> void:
	scale = Vector2.ONE * _fit() * 1.3
	_popping = true
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * _fit(), 0.25).set_trans(Tween.TRANS_BACK)
	tween.finished.connect(func(): _popping = false)
