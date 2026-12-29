class_name Level extends Node2D

## Below 1 shows more of the level, but shrinking pixel art drops pixels:
## prefer camera_offset to see more in one direction
@export var camera_zoom := 1.0
## Moves the view relative to the player, e.g. (0, -60) to see more above
@export var camera_offset := Vector2.ZERO
@export var background_color := Color(0.3, 0.3, 0.3)
## Background music (see the Music autoload)
@export_enum("race", "dark") var music := "race"
## Texture for moving / falling platforms (the nature tiles if empty)
@export var platform_texture: Texture2D
## Tints the ground tiles to match the sky (bluish at night...)
@export var ground_tint := Color.WHITE
## The NES look: pixel art for everything (see Nes), flat ground colors and
## the shadows of the clouds going over them
@export var retro := false

# Runs on every peer when the level is spawned
func _ready() -> void:
	for layer in find_children("*", "TileMapLayer", false, false):
		layer.modulate *= ground_tint
	if retro:
		var shadows := ShaderMaterial.new()
		shadows.shader = preload("res://race/backgrounds/cloud_shadows.gdshader")
		for layer in find_children("*", "TileMapLayer", false, false):
			layer.modulate = Color.WHITE
			layer.material = shadows
	elif has_node("Deep"):
		var inlays := Node2D.new()
		add_child(inlays)
		inlays.draw.connect(_draw_inlays.bind(inlays, $Deep))
	RaceManager.register_level(self)
	RenderingServer.set_default_clear_color(background_color)
	for player in get_tree().get_nodes_in_group("player"):
		player.camera_2d.zoom = Vector2.ONE * camera_zoom
		player.camera_2d.offset = camera_offset
		# Players already in the game (level change) go back to the new start
		if player.is_multiplayer_authority():
			player.respawn()
	RaceManager.notify_local_ready()

# Inset course markers go only on solid banks, never in the playable lane.
func _draw_inlays(canvas: Node2D, deep: TileMapLayer) -> void:
	var art := preload("res://ui/race_art.gd")
	for cell in deep.get_used_cells():
		if deep.get_cell_source_id(cell + Vector2i.UP) != -1:
			continue
		var p := deep.map_to_local(cell) - Vector2(8, 8)
		if deep.get_cell_source_id(cell + Vector2i.DOWN) < 0:
			continue
		# Two-tone curb and inset bolts below the grass.
		canvas.draw_rect(Rect2(p, Vector2(16, 5)), Color("#141939a8"))
		canvas.draw_rect(Rect2(p + Vector2(0,1),Vector2(16,2)), Color("#ff7656") if cell.x % 2 else Color("#fff0ca"))
		if cell.x >= 0 and posmod(cell.x, 24) == 10:
			var clear := true
			for i in 5:
				if deep.get_cell_source_id(cell + Vector2i(i,1)) == -1:
					clear = false
			if clear:
				art.plate(canvas, Rect2(p + Vector2(1,14),Vector2(73,20)), art.BLUE)
				art.checks(canvas, p + Vector2(8,18), 4, 3, 4, 1)
				for j in 3:
					var center := p + Vector2(33 + j * 12,24)
					canvas.draw_polyline(PackedVector2Array([center + Vector2(-3,-5), center + Vector2(2,0), center + Vector2(-3,5)]), art.GOLD, 3)
