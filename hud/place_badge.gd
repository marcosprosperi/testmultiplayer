class_name PlaceBadge extends Control

## Bottom-left: your place in big chunky numbers (gold, silver, bronze for
## the podium), your championship points and the coins you carry

const ART := preload("res://ui/race_art.gd")
const PODIUM = [Color("#f8b800"), Color("#bcbcbc"), Color("#e45c10")]
const TITLE_FONT = preload("res://ui/fonts/PressStart2P-Regular.ttf")

var place := 0
var total := 0
var points := 0
var coins := -1  # -1: coins are off
var slowdown := 0
var finished := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_state(new_place: int, new_total: int, new_points: int, new_coins: int, new_slowdown: int, done: bool) -> void:
	if [place, total, points, coins, slowdown, finished] == [new_place, new_total, new_points, new_coins, new_slowdown, done]:
		return
	# A little pop when you move up
	if new_place < place and place != 0:
		pivot_offset = Vector2(20, size.y - 20)
		scale = Vector2.ONE * 1.25
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	place = new_place
	total = new_total
	points = new_points
	coins = new_coins
	slowdown = new_slowdown
	finished = done
	queue_redraw()

func _draw() -> void:
	if place <= 0:
		return
	var font = get_theme_default_font()
	var color = PODIUM[place - 1] if place <= 3 else Color.WHITE
	ART.plate(self, Rect2(-4, 0, 82, 30), ART.BLUE)
	if finished:
		ART.text(self, TITLE_FONT, Vector2(0, -5), ("¡AFUERA!" if RaceManager.is_out(multiplayer.get_unique_id()) else "¡META!"), 8, Color("#b8f818"))
	ART.text(self, TITLE_FONT, Vector2(3, 25), "%dº" % place, 20, color)
	ART.text(self, TITLE_FONT, Vector2(51, 24), "/%d" % total, 8, Color.WHITE)
	# Points and coins underneath
	ART.plate(self, Rect2(-4, 29, 122 if slowdown > 0 else 82, 17), ART.INK)
	ART.text(self, font, Vector2(2, 41), "%d pts" % points, 9, Color.WHITE)
	if coins >= 0:
		Nes.stamp(self, "coin", 0, Vector2(48, 43), false, Vector2.ONE * 0.75)
		ART.text(self, font, Vector2(55, 41), "×%d" % coins, 9, Color.WHITE)
		if slowdown > 0:
			ART.text(self, font, Vector2(77, 41), "-%d%% vel." % slowdown, 8, Color("#fc7460"))
