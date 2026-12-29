class_name PlayerLook extends RefCounted

## The knight's animations and coloring, for showing players outside the
## race (start screen, podium) the same way they look in it

const RUNNER := preload("res://ui/sprint_runner.gd")

static var _frames: SpriteFrames

## The racers' animations, read from the player scene without creating one
static func frames() -> SpriteFrames:
	if _frames == null:
		var state = (load("res://scenes/player.tscn") as PackedScene).get_state()
		for node in state.get_node_count():
			for i in state.get_node_property_count(node):
				if state.get_node_property_name(node, i) == "sprite_frames":
					_frames = state.get_node_property_value(node, i)
	return _frames

## Paints a knight sprite in a player's color (see player_colors.gdshader)
static func paint(sprite: CanvasItem, color: Color) -> void:
	# Keep the animation driver so multiplayer and power-up tints work
	# identically in races, the lobby and previews.
	var runner := sprite.get_node_or_null("SprintRunner")
	if runner == null:
		runner = RUNNER.new()
		runner.name = "SprintRunner"
		sprite.add_child(runner)
		sprite.self_modulate.a = 0.0
	runner.paint = color

## A knight in a player's color, ready to add to the scene
static func knight(color: Color, animation := "idle") -> AnimatedSprite2D:
	var sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames()
	paint(sprite, color)
	sprite.play(animation)
	return sprite
