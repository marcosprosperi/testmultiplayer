class_name RaceInfo extends Control

## Other ways of showing the race on the screen, besides the first one (the
## badge and the bar of hud.tscn). You pick one in the pause menu and it's
## remembered (Settings.hud_style); the HUD fills in the numbers every frame.

const ART := preload("res://ui/race_art.gd")
## In the order of the menu
const STYLES = ["Clásica", "Franja abajo", "Arcade", "Mínima", "Tabla en vivo"]
enum {CLASSIC, STRIP, ARCADE, MINIMAL, BOARD}

const RED := Color("#fc7460")
const TITLES := Color("#f8b800")

var style := 0
var place := 0
var total := 0
var points := 0
var coins := -1  # -1: coins are off
var slowdown := 0
var finished := false
# As in RaceTrack
var entries: Array = []
var flags: Array = []
# From first to last: [{name, color, is_local, out}]
var ranking: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Where the "Termina en 0:45" goes in each one
static func deadline_spot(which: int) -> Vector2:
	return {ARCADE: Vector2(8, 32), MINIMAL: Vector2(8, 38)}.get(which, Vector2(8, 9))

func _draw() -> void:
	if place <= 0:
		return
	match style:
		STRIP: _draw_strip()
		ARCADE: _draw_arcade()
		MINIMAL: _draw_minimal()
		BOARD: _draw_board()

func _place_color(which: int) -> Color:
	return PlaceBadge.PODIUM[which - 1] if which <= 3 else Color.WHITE

func _coin_color() -> Color:
	return RED if slowdown > 0 else Color.WHITE

func _text(at: Vector2, value: String, font_size: int, color: Color, width := -1.0) -> void:
	ART.text(self, ART.FONT, at, value, font_size, color, width)

# Everybody's helmet along a line; yours, last and bigger
func _heads(from: Vector2, to: Vector2, unit: float) -> void:
	for entry in entries:
		var at := from.lerp(to, clampf(entry.progress, 0.0, 1.0)).round()
		_head(at, entry.color, unit if entry.is_local else unit * 0.72)

func _head(at: Vector2, color: Color, unit: float) -> void:
	var part := Rect2(2, 0, 14, 12)
	draw_texture_rect_region(Nes.runner(color), Rect2(at - part.size * unit / 2.0, part.size * unit), part)

func _my_part() -> float:
	for entry in entries:
		if entry.is_local:
			return clampf(entry.progress, 0.0, 1.0)
	return 0.0

func _my_color() -> Color:
	for entry in entries:
		if entry.is_local:
			return entry.color
	return Color.WHITE

# A black strip along the bottom with everything in it, as in the old
# cartridges (the power-up's box goes at its right end)
func _draw_strip() -> void:
	var top := size.y - 32.0
	draw_rect(Rect2(0, top, size.x, 32), Color.BLACK)
	draw_rect(Rect2(0, top + 1, size.x, 1), Color.WHITE)
	_text(Vector2(8, top + 26), "%dº" % place, 16, _place_color(place))
	_text(Vector2(46, top + 25), "/%d" % total, 8, Color.WHITE)
	var from := Vector2(84, top + 17)
	var to := Vector2(282, top + 17)
	var x := from.x
	while x < to.x:
		draw_rect(Rect2(x, from.y - 2, 4, 4), _my_color() if x < lerpf(from.x, to.x, _my_part()) else Color("#383838"))
		x += 6.0
	for flag in flags:
		draw_rect(Rect2(roundf(lerpf(from.x, to.x, flag)) - 1, from.y - 5, 2, 10), TITLES)
	Nes.stamp(self, "finish", 0, to + Vector2(12, 9), false, Vector2.ONE * 0.5)
	_heads(from, to, 1.0)
	if coins >= 0:
		Nes.stamp(self, "coin", 0, Vector2(318, top + 26), false, Vector2.ONE)
		_text(Vector2(328, top + 22), "×%d" % coins, 8, _coin_color())
	_text(Vector2(366, top + 22), "%d pts" % points, 8, Color.WHITE)

# Only letters along the top, in columns with their title
func _draw_arcade() -> void:
	var columns := [["PUESTO", "%dº/%d" % [place, total], _place_color(place)], ["PUNTOS", "%05d" % points, Color.WHITE],
		["MONEDAS", "×%02d" % coins, _coin_color()] if coins >= 0 else ["", "", Color.WHITE], ["PODER", "", Color.WHITE]]
	for i in columns.size():
		var x := 10.0 + i * 118.0
		_text(Vector2(x, 14), columns[i][0], 8, TITLES, 106)
		_text(Vector2(x, 26), columns[i][1], 8, columns[i][2], 106)
	# How far everyone is, along the bottom
	var from := Vector2(12, size.y - 10)
	var to := Vector2(size.x - 18, size.y - 10)
	draw_rect(Rect2(from.x - 2, from.y - 2, to.x - from.x + 4, 5), Color.BLACK)
	draw_rect(Rect2(from.x - 1, from.y - 1, to.x - from.x + 2, 3), Color("#585858"))
	draw_rect(Rect2(from.x - 1, from.y - 1, (to.x - from.x) * _my_part(), 3), _my_color())
	for flag in flags:
		draw_rect(Rect2(roundf(lerpf(from.x, to.x, flag)) - 1, from.y - 4, 2, 7), TITLES)
	Nes.stamp(self, "finish", 0, to + Vector2(9, 5), false, Vector2.ONE * 0.4)
	_heads(from + Vector2(0, -2), to + Vector2(0, -2), 1.0)

# As little as possible: a thin line along the top edge, your place and your coins
func _draw_minimal() -> void:
	draw_rect(Rect2(0, 0, size.x, 5), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(0, 1, size.x * _my_part(), 3), Color(_my_color(), 0.8))
	for flag in flags:
		draw_rect(Rect2(roundf(size.x * flag) - 1, 0, 2, 5), TITLES)
	for entry in entries:
		var x := roundf(clampf(size.x * entry.progress, 4.0, size.x - 4.0))
		var half := 4.0 if entry.is_local else 3.0
		draw_rect(Rect2(x - half, 0, half * 2.0, half * 2.0), Color.BLACK)
		draw_rect(Rect2(x - half + 1, 1, half * 2.0 - 2, half * 2.0 - 2), entry.color)
	_text(Vector2(6, 30), "%dº" % place, 16, _place_color(place))
	if coins > 0:
		Nes.stamp(self, "coin", 0, Vector2(52, 31), false, Vector2.ONE * 0.75)
		_text(Vector2(59, 29), "%d" % coins, 8, _coin_color())

# Who's where, by name, and the course climbing along the right side
func _draw_board() -> void:
	var row := 13.0
	draw_rect(Rect2(4, 28, 104, ranking.size() * row + 4), Color(0, 0, 0, 0.6))
	for i in ranking.size():
		var racer: Dictionary = ranking[i]
		var y := 30.0 + i * row
		if racer.is_local:
			draw_rect(Rect2(5, y, 102, row), Color(ART.BLUE, 0.95))
			draw_rect(Rect2(5, y, 102, 1), TITLES)
			draw_rect(Rect2(5, y + row - 1, 102, 1), TITLES)
		_text(Vector2(8, y + 11), str(i + 1), 8, _place_color(i + 1))
		_head(Vector2(25, y + 6), racer.color, 0.75)
		var title: String = "VOS" if racer.is_local else racer.name
		draw_string(get_theme_default_font(), Vector2(35, y + 10), title, HORIZONTAL_ALIGNMENT_LEFT, 70, 8,
			Color("#787878") if racer.out else TITLES if racer.is_local else Color.WHITE)
	var under := 36.0 + ranking.size() * row
	draw_rect(Rect2(4, under, 104, 15), Color(0, 0, 0, 0.6))
	if coins >= 0:
		Nes.stamp(self, "coin", 0, Vector2(13, under + 13), false, Vector2.ONE * 0.75)
		_text(Vector2(20, under + 12), "×%d" % coins, 8, _coin_color())
	_text(Vector2(52, under + 12), "%d pts" % points, 8, Color.WHITE)
	var from := Vector2(size.x - 14, size.y - 74)
	var to := Vector2(size.x - 14, 30)
	draw_rect(Rect2(to.x - 4, to.y - 3, 8, from.y - to.y + 6), Color.BLACK)
	draw_rect(Rect2(to.x - 3, to.y - 2, 6, from.y - to.y + 4), Color.WHITE)
	draw_rect(Rect2(to.x - 2, to.y - 1, 4, from.y - to.y + 2), Color("#383838"))
	var mine := (from.y - to.y) * _my_part()
	draw_rect(Rect2(to.x - 2, from.y - mine, 4, mine), _my_color())
	for flag in flags:
		draw_rect(Rect2(to.x - 4, roundf(lerpf(from.y, to.y, flag)) - 1, 8, 2), TITLES)
	Nes.stamp(self, "finish", 0, to + Vector2(1, -4), false, Vector2.ONE * 0.5)
	_heads(from, to, 1.0)
