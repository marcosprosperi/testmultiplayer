@tool
class_name FinishLine extends Area2D

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	RaceManager.player_finished.connect(_celebrate)

# Confetti for everyone who crosses (on every screen)
func _celebrate(_id: int, _place: int) -> void:
	Fx.spawn(Fx.CONFETTI, global_position + Vector2(0, -30))

# The NES flags wave
func _process(_delta: float) -> void:
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if body is Player and body.is_multiplayer_authority() \
			and not RaceManager.has_finished(body.name.to_int()):
		if body.is_bot():
			RaceManager.report_bot_finish(body.name.to_int())
		else:
			Sfx.play("finish")
			RaceManager.report_finish.rpc_id(1)

func _draw() -> void:
	# On levels whose gate is taller, a beam shows how far up it goes
	var height: float = $CollisionShape2D.shape.size.y if has_node("CollisionShape2D") else 64.0
	for y in range(64, int(height), 8):
		draw_rect(Rect2(-1, -y - 6, 3, 4), Color(1, 1, 1, 0.8))
	Nes.stamp(self, "finish", Nes.frame(4, 6.0), Vector2(16, 0))
