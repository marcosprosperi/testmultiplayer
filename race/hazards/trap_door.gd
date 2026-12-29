@tool
class_name TrapDoor extends Trap

## Wooden floor over a pit that opens for a while. Put it over a gap in the
## floor; the node's position is the gap's top-left corner.

const TILE = 16.0

@export_range(1, 16) var tiles := 4:
	set(value):
		tiles = value
		_update_shape()

@onready var floor_collision: CollisionShape2D = $Floor/CollisionShape2D

func _ready() -> void:
	_update_shape()

func _update_shape() -> void:
	if not is_inside_tree():
		return
	var shape = RectangleShape2D.new()
	shape.size = Vector2(tiles * TILE, TILE)
	$Floor/CollisionShape2D.shape = shape
	$Floor/CollisionShape2D.position = Vector2(tiles * TILE / 2.0, TILE / 2.0)

func _on_phase_changed(new_phase: Phase) -> void:
	floor_collision.set_deferred("disabled", new_phase == Phase.ACTIVE)
	if new_phase == Phase.ACTIVE:
		Sfx.play_at("crack", global_position)

func _draw() -> void:
	if phase == Phase.ACTIVE and not Engine.is_editor_hint():
		# Open: a plank hangs down on each side
		for x in [0.0, tiles * TILE - 12.0]:
			draw_set_transform(Vector2(x + 12.0, 0), PI / 2.0)
			draw_texture_rect_region(Nes.sheet_of("plank"), Rect2(0, 0, 16, 12), Rect2(0, 0, 16, 12))
		draw_set_transform(Vector2.ZERO)
		return
	var shake = roundf(randf_range(-1, 1)) if phase == Phase.WARNING else 0.0
	for i in tiles:
		Nes.stamp(self, "plank", 1 if is_warning_blink_on() else 0, Vector2(i * TILE + TILE / 2.0 + shake, 12))
