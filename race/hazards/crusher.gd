@tool
class_name Crusher extends Trap

## Stone block hanging over the floor that slams down, stays down for a
## moment (you can climb on it) and slowly goes back up. The node's
## position is the floor point under the block's center.

const SIZE = Vector2(32, 32)

## How high the block hangs over the floor when resting
@export var height := 64.0
@export var slam_time := 0.15
@export var rise_time := 1.2
## Length of the chain above the block when resting (shorter under a ceiling)
@export var chain_length := 200.0

@onready var block: AnimatableBody2D = $Block
@onready var kill: KillZone = $Block/Kill
@onready var block_collision: CollisionShape2D = $Block/CollisionShape2D

func _ready() -> void:
	block.position = Vector2(0, -height - SIZE.y / 2.0)
	if not Engine.is_editor_hint():
		set_deadly(kill, false)

func _on_phase_changed(new_phase: Phase) -> void:
	if new_phase == Phase.ACTIVE:
		# While falling it doesn't push players aside: it squashes them (its
		# thin top stays solid, so you can ride it down)
		set_deadly(kill, true)
		block_collision.set_deferred("disabled", true)
		var slam = create_tween()
		slam.tween_property(block, "position:y", -SIZE.y / 2.0, slam_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		slam.tween_interval(0.05)
		slam.tween_callback(func():
			set_deadly(kill, false)
			# Down on the floor it's solid again: you can climb on it
			block_collision.set_deferred("disabled", false)
			Sfx.play_at("slam", global_position))
	elif new_phase == Phase.IDLE:
		var rise = create_tween()
		rise.tween_property(block, "position:y", -height - SIZE.y / 2.0, rise_time)

func _draw() -> void:
	# Chain from the ceiling
	var top = -height - SIZE.y - chain_length
	var y = block.position.y - SIZE.y / 2.0
	while y > top:
		Nes.stamp(self, "chain", 0, Vector2(0, y))
		y -= 6.0
	Nes.stamp(self, "crusher", 1 if is_warning_blink_on() else 0, block.position + Vector2(0, SIZE.y / 2.0 + 6))
