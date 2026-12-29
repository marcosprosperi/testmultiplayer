@tool
class_name ItemBox extends Area2D

## "?" box: run into it to get a power-up (if you aren't holding one). What
## you get depends on your place: the further back, the better. It comes
## back a few seconds after someone takes it. The host can turn power-ups
## off in the lobby, and then boxes don't show up.

const SIZE = 12.0
const BACK_AFTER = 4.0
const OUTLINE = Color(0.17, 0.11, 0.23)

# Race time when it shows up again after being taken
var _back_at := -1.0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("item_box")
	collision_layer = 0
	var shape = RectangleShape2D.new()
	shape.size = Vector2(SIZE, SIZE)
	var collision = CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_body_entered)

func is_available() -> bool:
	return PlayersManager.items_enabled() and RaceManager.race_time() >= _back_at

# The server sees every player, so it decides who got it
func _on_body_entered(body: Node2D) -> void:
	if not multiplayer.is_server() or not body is Player or not body.animated_sprite_2d.visible or not is_available():
		return
	if RaceManager.give_item(body.name.to_int()):
		_taken.rpc(body.name.to_int())

@rpc("authority", "call_local", "reliable")
func _taken(id: int) -> void:
	_back_at = RaceManager.race_time() + BACK_AFTER
	# The box bursts (the sound comes when your slot stops spinning)
	Fx.spawn(Fx.SPARKLE, global_position, Color.from_hsv(randf(), 0.6, 1.0))
	Fx.spawn(Fx.STOMP, global_position + Vector2(0, 6))

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint() and not is_available():
		return
	var t = Time.get_ticks_msec() / 1000.0
	if Nes.on():
		# Mostly bright, with a quick glow now and then, like the old ones
		var glow = [0, 0, 0, 1, 2, 3][Nes.frame(6, 7.0)]
		Nes.stamp(self, "box", glow, Vector2(0, 8 + roundf(sin(t * 3.0 + position.x * 0.05) * 1.5)))
		return
	var center := Vector2(0, sin(t * 3.0 + position.x * 0.05) * 1.5)
	var edge := Color.from_hsv(fposmod(t * 0.2 + position.x * 0.002, 1.0), 0.70, 1.0)
	draw_set_transform(center, sin(t * 2.6) * 0.11)
	draw_rect(Rect2(-8,-8,16,16), OUTLINE)
	draw_rect(Rect2(-7,-7,14,14), edge)
	draw_rect(Rect2(-6,-6,12,12), edge.darkened(0.52))
	draw_colored_polygon(PackedVector2Array([Vector2(-6,-6),Vector2(6,-6),Vector2(-6,3)]),Color(1,1,1,0.3))
	draw_line(Vector2(-6,-6),Vector2(3,-6),Color.WHITE,1)
	var font := preload("res://ui/fonts/LilitaOne-Regular.ttf")
	draw_string_outline(font, Vector2(-7,5), "?", HORIZONTAL_ALIGNMENT_CENTER, 14, 14, 2, OUTLINE)
	draw_string(font, Vector2(-7,5), "?", HORIZONTAL_ALIGNMENT_CENTER, 14, 14, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
