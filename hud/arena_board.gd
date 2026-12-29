class_name ArenaBoard extends Control

## Along the top in the balloon levels: how many each racer has (whoever is
## winning in gold, you with an arrow) and the time left in the middle

const ART := preload("res://ui/race_art.gd")
const TITLE_FONT = preload("res://ui/fonts/PressStart2P-Regular.ttf")
const CELL := 52.0
const CLOCK := 56.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var arena := RaceManager.arena()
	if arena == null:
		return
	draw_rect(Rect2(0, 0, size.x, 18), Color.BLACK)
	var left := RaceManager.time_left()
	var seconds := ceili(left if left != INF else arena.duration)
	var hurry := seconds <= 10
	ART.text(self, TITLE_FONT, Vector2((size.x - CLOCK) / 2.0, 14), str(seconds), 10,
		Color("#f83800") if hurry and seconds % 2 == 0 else Color.WHITE, CLOCK)
	var ids := PlayersManager.joined_players.keys()
	ids.sort_custom(func(a, b): return PlayersManager.joined_players[a].color < PlayersManager.joined_players[b].color)
	var most := 0
	for id in ids:
		most = maxi(most, RaceManager.coins_of(id))
	for i in ids.size():
		var id: int = ids[i]
		var count := RaceManager.coins_of(id)
		var at := Vector2(8 + i * CELL + (CLOCK if i >= 4 else 0.0), 0)
		Nes.stamp(self, "globe", 0, at + Vector2(13, 21), false, Vector2.ONE, null, PlayersManager.color_of(id))
		if id == multiplayer.get_unique_id():
			draw_colored_polygon(PackedVector2Array([at + Vector2(-1, 5), at + Vector2(4, 9), at + Vector2(-1, 13)]), ART.GOLD)
		ART.text(self, TITLE_FONT, at + Vector2(23, 13), str(count), 8, ART.GOLD if count == most and most > 0 else Color.WHITE)
	draw_rect(Rect2(0, 18, size.x, 1), Color.WHITE)
