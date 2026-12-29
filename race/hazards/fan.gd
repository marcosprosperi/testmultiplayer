@tool
class_name Fan extends Trap

## Fan that blows players while it's on. It doesn't kill, but it holds you
## back or pushes you into something that does. The node's position is the
## fan itself; the wind goes `reach` pixels in `direction`.

@export_enum("Left:-1", "Right:1") var direction := -1:
	set(value):
		direction = value
		_update_shape()
@export var reach := 160.0:
	set(value):
		reach = value
		_update_shape()
@export var wind_height := 48.0:
	set(value):
		wind_height = value
		_update_shape()
## Pixels per second added to players in the wind
@export var strength := 260.0

@onready var wind: Area2D = $Wind

func _ready() -> void:
	_update_shape()

func _update_shape() -> void:
	if not is_inside_tree():
		return
	var shape = RectangleShape2D.new()
	shape.size = Vector2(reach, wind_height)
	$Wind/CollisionShape2D.shape = shape
	$Wind/CollisionShape2D.position = Vector2(direction * reach / 2.0, 0)

func _on_phase_changed(new_phase: Phase) -> void:
	if new_phase == Phase.ACTIVE:
		Sfx.play_at("wind", global_position)

func _trap_process(_delta: float) -> void:
	if phase != Phase.ACTIVE:
		return
	for body in wind.get_overlapping_bodies():
		# Each player's own screen moves them
		if body is Player and body.is_multiplayer_authority():
			body.push.x += direction * strength

func _draw() -> void:
	var blade = 3 if is_warning_blink_on() else (Nes.frame(3, 20.0) if phase == Phase.ACTIVE else 0)
	Nes.stamp(self, "fan", blade, Vector2(0, 24), direction > 0)
	if phase == Phase.ACTIVE or Engine.is_editor_hint():
		# Gusts moving along, in dashes
		var t = fposmod(Time.get_ticks_msec() / 1000.0 * 2.0, 1.0)
		for i in 6:
			var y = roundf(-wind_height / 2.0 + (i + 0.5) * wind_height / 6.0)
			var along = roundf(fposmod(t + i * 0.37, 1.0) * reach)
			for dash in 3:
				var x = direction * (along + dash * 9.0)
				draw_rect(Rect2(x if direction > 0 else x - 6.0, y, 6.0 - dash, 1), Color(1, 1, 1, 0.9 - dash * 0.25))
