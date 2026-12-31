class_name Level extends Node2D

## Below 1 shows more of the level. 0.75 (in the ones you run through) still
## lands on whole pixels on a 1080p, 1440p or 4K screen
@export var camera_zoom := 1.0
## Moves the view relative to the player, e.g. (0, -60) to see more above
@export var camera_offset := Vector2.ZERO
@export var background_color := Color(0.3, 0.3, 0.3)
## Background music (see the Music autoload)
@export_enum("race", "dark", "circus") var music := "race"
## Texture for moving / falling platforms (the nature tiles if empty)
@export var platform_texture: Texture2D
## The shadows of the clouds go over the ground (levels with a sunny sky)
@export var cloud_shadows := false

## Seconds everybody else has once the first person makes it (see RaceManager)
@export var finish_limit := 120.0

# Runs on every peer when the level is spawned
func _ready() -> void:
	if cloud_shadows:
		var shadows := ShaderMaterial.new()
		shadows.shader = preload("res://race/backgrounds/cloud_shadows.gdshader")
		for layer in find_children("*", "TileMapLayer", false, false):
			layer.material = shadows
	_widen_background()
	RaceManager.register_level(self)
	RenderingServer.set_default_clear_color(background_color)
	for player in get_tree().get_nodes_in_group("player"):
		player.camera_2d.zoom = Vector2.ONE * camera_zoom
		player.camera_2d.offset = camera_offset
		player._update_name_label()
		limit_camera(player.camera_2d)
		# Players already in the game (level change) go back to the new start
		if player.is_multiplayer_authority():
			player.respawn()
	RaceManager.notify_local_ready()

# The backgrounds are drawn for a 480 x 270 view: with a wider one the sky is
# stretched, the hills stay at the bottom and everything repeats further
func _widen_background() -> void:
	var background := get_node_or_null("Background")
	if background == null or camera_zoom >= 1.0:
		return
	var wider := 1.0 / camera_zoom
	for layer in background.get_children():
		if not layer is Parallax2D:
			continue
		layer.repeat_times = 5
		var art: Sprite2D = layer.get_child(0)
		# (the engine places the layers from the middle of the view, as if it were 480 x 270)
		art.position -= Vector2(480, 270) * (wider - 1.0) / 2.0
		var title := art.texture.resource_path.get_file().get_basename()
		if title.ends_with("_sky") or title.ends_with("_wall"):
			art.scale *= wider
			layer.repeat_size *= wider
		elif title in ["cave_far", "cave_near"]:
			pass     # these hang from the top
		elif title in ["sun", "moon", "smoke"] or title.contains("clouds") or title.begins_with("stars"):
			art.position.y += 270.0 * (wider - 1.0) * 0.4
		else:
			art.position.y += 270.0 * (wider - 1.0)

# --- What a level with rules of its own can change ----------------------------

## Moves the racer for this physics step in its own way. False: as in a race
func drive(_player: Player, _delta: float) -> bool:
	return false

## What a bot does here ({dir, jump}); empty: it follows the course (BotBrain)
func bot_input(_player: Player, _delta: float) -> Dictionary:
	return {}

## Right after a racer moved as in a race (on the screen of whoever moves it)
func after_move(_player: Player, _delta: float) -> void:
	pass

## How fast a racer runs here, against the usual (wading, for one)
func pace_of(_player: Player) -> float:
	return 1.0

## Something else to draw on a racer, on every screen
func draw_on(_player: Player) -> void:
	pass

## A racer made it (for levels without a finish line to cross). Call it on the
## screen of whoever moves them
func reach_the_end(player: Player) -> void:
	var id := player.name.to_int()
	if player.is_bot():
		RaceManager.report_bot_finish(id)
	else:
		Sfx.play("finish")
		RaceManager.report_finish.rpc_id(1)
	Fx.spawn(Fx.CONFETTI, player.global_position + Vector2(0, -30))

## The pose of a racer (see SprintRunner.POSES), "" for the usual ones
func pose_of(_player: Player) -> String:
	return ""

## False: the level draws the racers by itself
func shows_runner() -> bool:
	return true

## How far a racer got (0 to 1 in a race). Negative: measured along the course
func measure(_player: Node2D) -> float:
	return -1.0

## Where a racer comes back after losing. INF: the last flag, or the start
func respawn_spot(_player: Player) -> Vector2:
	return Vector2.INF

func death_time() -> float:
	return Player.DEATH_TIME

## A racer comes back, or the level starts
func on_respawn(_player: Player) -> void:
	pass

## Pixels from the feet to the name tag
func name_height() -> float:
	return 36.0

## What to do, for the card before the start ("" if it's just a race)
func help_text() -> String:
	return ""

## How far the camera can go: anywhere, in a race
func limit_camera(camera: Camera2D) -> void:
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
