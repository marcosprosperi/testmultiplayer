@tool
class_name Saw extends KillZone

## Spinning saw that goes back and forth between its start and start + travel.
## Its position comes from the race clock (like the moving platforms), so it's
## in the same place on every screen without syncing.

@export var travel := Vector2(128, 0):
	set(value):
		travel = value
		queue_redraw()
## Seconds for a full round trip
@export var period := 2.5
@export var radius := 10.0:
	set(value):
		radius = value
		queue_redraw()

var _origin: Vector2

func _ready() -> void:
	_origin = position
	var collision = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision:
		var shape = CircleShape2D.new()
		shape.radius = radius - 2.0
		collision.shape = shape
	super()

func _physics_process(_delta: float) -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	position = _origin + travel * _along(RaceManager.race_time())

# 0..1..0 along its trip at race time t
func _along(t: float) -> float:
	return 0.5 - 0.5 * cos(TAU * t / period)

## Where the saw will be in `seconds` (bots use it to time their jumps)
func global_position_in(seconds: float) -> Vector2:
	return get_parent().to_global(_origin + travel * _along(RaceManager.race_time() + seconds))

func _draw() -> void:
	if Engine.is_editor_hint():
		# Path preview in the editor
		draw_line(Vector2.ZERO, travel, Color(1, 0.3, 0.3, 0.6), 1.0)
	if Nes.on():
		Nes.stamp(self, "saw", Nes.frame(3, 18.0), Vector2(0, radius + 2), false, Vector2.ONE * (radius + 2) / 13.0)
		return
	var spin = Time.get_ticks_msec() / 1000.0 * TAU * 2.0
	var teeth = PackedVector2Array()
	for i in 16:
		var angle = spin + i * TAU / 16.0
		teeth.append(Vector2.from_angle(angle) * (radius if i % 2 == 0 else radius - 3.0))
	draw_colored_polygon(teeth, Color("#edf7ff"))
	teeth.append(teeth[0])
	draw_polyline(teeth, Color("#261d40"), 1.3)
	draw_circle(Vector2.ZERO, radius * 0.62, Color("#28304e"))
	draw_circle(Vector2.ZERO, radius * 0.49, Color("#ff4348"))
	for i in 3:
		var angle: float = spin + i * TAU / 3.0
		draw_arc(Vector2.ZERO, radius * 0.42, angle, angle + 1.1, 5, Color("#ffdc47"), 1.6)
	draw_circle(Vector2.ZERO, radius * 0.24, Color("#271b3c"))
	draw_circle(Vector2.ZERO, 1.1, Color.WHITE)
