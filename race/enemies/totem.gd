@tool
class_name Totem extends Enemy

## A carved trunk that spits seeds. It takes a few shots to break. The big one
## shuts the way: everybody's shots count, and once broken it's gone for good.

const PERIOD := 2.6

@export var right := false
@export var reach := 200.0
@export var hits := 4
@export var big := false

var hurt := 0
var _flash := 0.0
var _wall: CollisionShape2D

func _init() -> void:
	stompable = false
	travel = Vector2.ZERO
	body_height = 28.0
	body_width = 16.0

func _ready() -> void:
	super()
	facing = 1 if right else -1
	if big:
		body_height = 64.0
		body_width = 48.0
	if Engine.is_editor_hint():
		return
	if not big:
		add_child(Shot.make(self, "pellet", Vector2(facing * 9, -3), Vector2(facing * reach, 0), 0.0, 0.0, reach / 130.0))
		return
	for i in 3:
		add_child(Shot.make(self, "pellet", Vector2(-26, -10), Vector2(-50 - i * 62, 10), 44.0, i * 0.45, 1.1))
	var body := StaticBody2D.new()
	body.collision_layer = 512
	body.collision_mask = 0
	_wall = CollisionShape2D.new()
	_wall.shape = RectangleShape2D.new()
	_wall.shape.size = Vector2(48, 64)
	_wall.position = Vector2(0, -32)
	body.add_child(_wall)
	add_child(body)
	# (someone who joined late)
	if not multiplayer.is_server():
		_ask.rpc_id(1)

func cycle_at(t: float) -> float:
	return fposmod(t + phase * PERIOD, PERIOD)

func patrol_offset(_t: float) -> Vector2:
	return Vector2.ZERO

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	super(delta)

# The big one is a wall, it doesn't hurt to touch it
func _on_body_entered(body: Node2D) -> void:
	if not big:
		super(body)

func shot() -> void:
	_flash = 0.08
	_request_hit.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _request_hit() -> void:
	if not multiplayer.is_server() or _dead or hurt >= hits:
		return
	_set_hurt.rpc(hurt + 1)
	if hurt >= hits:
		_squashed.rpc()

@rpc("any_peer", "call_remote", "reliable")
func _ask() -> void:
	if multiplayer.is_server():
		_set_hurt.rpc_id(multiplayer.get_remote_sender_id(), hurt)
		if _dead:
			_squashed.rpc_id(multiplayer.get_remote_sender_id())

@rpc("authority", "call_local", "reliable")
func _set_hurt(much: int) -> void:
	hurt = much
	_flash = 0.08

func _squash() -> void:
	super()
	hurt = hits if big else 0
	Sfx.play_at("cannon", global_position)
	for i in 9 if big else 2:
		Fx.spawn(Fx.POOF, global_position + Vector2(randf_range(-0.5, 0.5) * body_width, -randf() * body_height), Color("#f8b800"))
	if _wall:
		_wall.set_deferred("disabled", true)

func _draw() -> void:
	super()
	if draw_state() != "alive":
		return
	var c = cycle_at(RaceManager.race_time()) if not Engine.is_editor_hint() else 1.0
	var spitting = c < (1.2 if big else 0.3) or c > PERIOD - 0.35
	var tint = Color(3, 3, 3) if _flash > 0.0 else Color.WHITE
	Nes.stamp(self, "gate" if big else "totem", 1 if spitting else 0, Vector2.ZERO, facing < 0, Vector2.ONE, null, tint)
	if big:
		# Cracks, and how much it has left
		for i in int(8.0 * hurt / hits):
			var at = Vector2(-18 + (i * 17) % 36, -8 - (i * 23) % 50)
			draw_polyline(PackedVector2Array([at, at + Vector2(4, -5), at + Vector2(2, -9), at + Vector2(7, -13)]), Color.BLACK, 2.0)
		draw_rect(Rect2(-25, -72, 50, 6), Color.BLACK)
		draw_rect(Rect2(-24, -71, 48.0 * (1.0 - float(hurt) / hits), 4), Color("#f83800"))
