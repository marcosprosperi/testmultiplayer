@tool
class_name Lava extends KillZone

## Lava filling a pit, `tiles` wide (to the right of the node) and `depth`
## pixels deep. Touching it loses, like falling.

@export var tiles := 6:
	set(value):
		tiles = value
		_update_shape()
		queue_redraw()
@export var depth := 48.0
## Water instead (just as bad)
@export var water := false:
	set(value):
		water = value
		queue_redraw()


func _ready() -> void:
	pit = true
	_update_shape()
	super()

func _update_shape() -> void:
	if not is_inside_tree():
		return
	var collision = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null:
		collision = CollisionShape2D.new()
		collision.name = "CollisionShape2D"
		add_child(collision)
	var shape = RectangleShape2D.new()
	shape.size = Vector2(tiles * 16, depth)
	collision.shape = shape
	collision.position = Vector2(tiles * 8, depth / 2.0 + 2)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var wave = Nes.frame(2, 2.5)
	for i in tiles:
		Nes.stamp(self, "water" if water else "lava", wave, Vector2(i * 16 + 8, 16))
	draw_rect(Rect2(0, 16, tiles * 16.0, depth - 16), Color("#0058f8") if water else Color("#f83800"))
	# Down past the bottom of the screen
	draw_rect(Rect2(0, 28, tiles * 16.0, depth + 150), Color("#0000a8") if water else Color("#881400"))
