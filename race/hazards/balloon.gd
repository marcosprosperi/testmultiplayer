class_name Balloon extends AnimatableBody2D

## A balloon you can stand on. You can jump through it from below (one-way
## collision on its top). BalloonColumn moves it.

const WIDTH = 30.0
const HEIGHT = 34.0

var color := Color("#e74c3c")
var _collision: CollisionShape2D

func _init() -> void:
	collision_layer = 512
	collision_mask = 0
	_collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(WIDTH - 4.0, 6.0)
	_collision.shape = shape
	_collision.position = Vector2(0, 3)
	_collision.one_way_collision = true
	add_child(_collision)

func set_solid(solid: bool) -> void:
	_collision.set_deferred("disabled", not solid)

# The top of the balloon is at y = 0, where players stand
func _draw() -> void:
	Nes.stamp(self, "balloon", 0, Vector2(0, 62), false, Vector2.ONE, null, color)
	Nes.stamp(self, "shine", 0, Vector2(-6, 12))
