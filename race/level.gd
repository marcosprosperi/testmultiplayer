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
## The shadows of the clouds go over the ground (levels with a sunny sky)
@export var cloud_shadows := false

# Runs on every peer when the level is spawned
func _ready() -> void:
	if cloud_shadows:
		var shadows := ShaderMaterial.new()
		shadows.shader = preload("res://race/backgrounds/cloud_shadows.gdshader")
		for layer in find_children("*", "TileMapLayer", false, false):
			layer.material = shadows
	RaceManager.register_level(self)
	RenderingServer.set_default_clear_color(background_color)
	for player in get_tree().get_nodes_in_group("player"):
		player.camera_2d.zoom = Vector2.ONE * camera_zoom
		player.camera_2d.offset = camera_offset
		limit_camera(player.camera_2d)
		# Players already in the game (level change) go back to the new start
		if player.is_multiplayer_authority():
			player.respawn()
	RaceManager.notify_local_ready()

## How far the camera can go: anywhere, in a race
func limit_camera(camera: Camera2D) -> void:
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
