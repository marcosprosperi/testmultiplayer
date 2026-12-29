@tool
class_name Checkpoint extends Area2D

## Flag: if the host turned checkpoints on, losing after touching it sends you
## back here instead of to the start. It shows your color once you touched it.
## The node's position is the floor under the pole.

var _reached := false

func _ready() -> void:
	var shape = RectangleShape2D.new()
	shape.size = Vector2(16, 40)
	$CollisionShape2D.shape = shape
	$CollisionShape2D.position = Vector2(0, -20)
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	body_entered.connect(_on_body_entered)
	PlayersManager.settings_changed.connect(_apply_setting)
	_apply_setting()

func _apply_setting() -> void:
	visible = PlayersManager.checkpoints_enabled()
	set_deferred("monitoring", visible)

# The NES flags wave
func _process(_delta: float) -> void:
	if Nes.on():
		queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if body is Player and body.is_multiplayer_authority():
		body.checkpoint = global_position + Vector2(0, -2)
		if body.is_local() and not _reached:
			_reached = true
			Fx.spawn(Fx.SPARKLE, global_position + Vector2(0, -30), PlayersManager.color_of(body.name.to_int()))
			Sfx.play("coin", -4.0)
			queue_redraw()

func _draw() -> void:
	if Nes.on():
		Nes.stamp(self, "flag", Nes.frame(2, 4.0) + (2 if _reached else 0), Vector2(8, 0))
		return
	var art := preload("res://ui/race_art.gd")
	var color := art.AQUA if _reached else art.GOLD
	draw_line(Vector2.ZERO, Vector2(0,-38), art.INK, 4)
	draw_line(Vector2.ZERO, Vector2(0,-38), Color.WHITE, 1.5)
	art.plate(self, Rect2(0,-35,22,14), color, 3)
	art.checks(self, Vector2(4,-31), 4, 2, 3, 0.7)
	draw_circle(Vector2(0,-39), 3.5, art.INK)
	draw_circle(Vector2(0,-39), 2.3, color)
	art.plate(self, Rect2(-5,-4,11,4), color, 1)
	if _reached:
		draw_polyline(PackedVector2Array([Vector2(5,-14),Vector2(9,-10),Vector2(17,-18)]),art.INK,4)
		draw_polyline(PackedVector2Array([Vector2(5,-14),Vector2(9,-10),Vector2(17,-18)]),color,2)
