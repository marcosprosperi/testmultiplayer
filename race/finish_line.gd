@tool
class_name FinishLine extends Area2D

const HEIGHT = 48.0
const SQUARE = 6.0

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
	if Nes.on():
		queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if body is Player and body.is_multiplayer_authority() \
			and not RaceManager.has_finished(body.name.to_int()):
		if body.is_bot():
			RaceManager.report_bot_finish(body.name.to_int())
		else:
			Sfx.play("finish")
			RaceManager.report_finish.rpc_id(1)

# Lighted finish mast. The checker beam follows the actual gate height.
func _draw() -> void:
	if Nes.on():
		Nes.stamp(self, "finish", Nes.frame(4, 6.0), Vector2(16, 0))
		return
	var art := preload("res://ui/race_art.gd")
	var height := 64.0
	if has_node("CollisionShape2D"):
		height = $CollisionShape2D.shape.size.y
	for y in range(0, int(height), 8):
		draw_rect(Rect2(-3, -y-8, 6, 8), Color(1,1,1,0.35 if y % 16 else 0.14))
	draw_line(Vector2.ZERO, Vector2(0,-HEIGHT-9), art.INK, 5)
	draw_line(Vector2.ZERO, Vector2(0,-HEIGHT-9), art.GOLD, 2)
	draw_circle(Vector2(0,-HEIGHT-9), 4, art.INK)
	draw_circle(Vector2(0,-HEIGHT-9), 2.5, art.GOLD)
	art.plate(self, Rect2(-2,-HEIGHT-5,41,22), art.GOLD, 4)
	art.checks(self, Vector2(4,-HEIGHT-3), 7, 4, 4.5, 0.85)
	art.plate(self, Rect2(-7,-6,15,6), art.BLUE, 2)
