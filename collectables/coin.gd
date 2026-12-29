class_name Coin extends Area2D

## +1 championship point at the end of the race, but each coin makes you
## slower (see RaceManager). The host can turn coins off in the lobby, and
## then they don't show up at all.

var _taken := false

func _ready() -> void:
	$AnimatedSprite2D.hide()
	$AnimatedSprite2D.frame_changed.connect(queue_redraw)
	body_entered.connect(_on_body_entered)
	PlayersManager.settings_changed.connect(_apply_setting)
	_apply_setting()

func _apply_setting() -> void:
	visible = PlayersManager.coins_enabled()
	set_deferred("monitoring", visible)

# The server sees every player, so it decides who got the coin
func _on_body_entered(body: Node2D) -> void:
	if not multiplayer.is_server() or _taken or not visible:
		return
	if not body is Player or not body.animated_sprite_2d.visible or RaceManager.state != RaceManager.State.RACING:
		return
	var id = body.name.to_int()
	if RaceManager.has_finished(id):
		return
	_taken = true
	RaceManager.collect_coin(id)
	_take.rpc(id)

@rpc("authority", "call_local", "reliable")
func _take(id: int) -> void:
	if id == multiplayer.get_unique_id():
		Sfx.play("coin")
	Fx.spawn(Fx.SPARKLE, global_position, Color("#ffd23f"))
	Fx.spawn(Fx.PLUS_ONE, global_position, Color("#ffd23f"))
	queue_free()

func _draw() -> void:
	if Nes.on():
		var turn = [0, 1, 2, 1][($AnimatedSprite2D.frame as int) % 4]
		Nes.stamp(self, "coin", turn)
		return
	var f := $AnimatedSprite2D.frame as int
	var width := 0.35 + 0.65 * absf(cos(f * PI / 6))
	draw_set_transform(Vector2(0,-6), 0, Vector2(width,1))
	draw_circle(Vector2.ZERO, 6.1, Color("#492347"))
	draw_circle(Vector2.ZERO, 5.1, Color("#ff9e1b"))
	draw_circle(Vector2(0,-0.6), 4.65, Color("#ffec56"))
	draw_circle(Vector2.ZERO, 3.5, Color("#e88813"))
	preload("res://ui/race_art.gd").bolt(self, Vector2.ZERO, 0.58, Color("#fff9a1"))
	draw_arc(Vector2.ZERO, 4.4, 3.7, 4.85, 6, Color.WHITE, 1)
	draw_set_transform(Vector2.ZERO)
