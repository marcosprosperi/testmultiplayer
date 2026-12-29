extends Level

@export var tower := false
const FLOOR_HEIGHT := 192.0
## Bots don't look for a ceiling further than this (people can shoot further)
const BOT_REACH := 222.0
const BOT_TOWER_REACH := 380.0
const BOT_LENGTH := 104.0
const BOT_SHORTEST := 70.0
const BOT_SPEED := 290.0

func _ready() -> void:
	# Crossing a flag in midair counts. Give this course its own shapes so
	# the shared FinishLine scene keeps its normal height elsewhere.
	_extend_gate($FinishLine)
	for child in $Hazards.get_children():
		if child is Checkpoint:
			_extend_gate(child)
	super()
	var sign_board := Node2D.new()
	add_child(sign_board)
	sign_board.draw.connect(_draw_sign.bind(sign_board))
	Settings.changed.connect(sign_board.queue_redraw)

func _extend_gate(gate: Area2D) -> void:
	var sensor: CollisionShape2D = gate.get_node("CollisionShape2D")
	var rect := RectangleShape2D.new()
	rect.size = Vector2(sensor.shape.size.x, 176 if tower else 160)
	sensor.shape = rect
	sensor.position.y = -rect.size.y / 2

func _draw_sign(canvas: Node2D) -> void:
	var font := ThemeDB.get_project_theme().default_font
	var lines := ["%s: disparar y soltar la soga" % Settings.key_name("jump"),
		"%s %s: balancearse" % [Settings.key_name("left"), Settings.key_name("right")],
		"%s %s: apuntar, acortar y alargar" % [Settings.key_name("up"), Settings.key_name("down")]]
	preload("res://ui/race_art.gd").plate(canvas, Rect2(18, 540, 190, 48), Color.BLACK)
	for i in lines.size():
		canvas.draw_string(font, Vector2(26, 554 + 13 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
			Color("#f8b800") if i == 0 else Color.WHITE)

	if tower:
		_draw_tower_markers(canvas)

func _draw_tower_markers(canvas: Node2D) -> void:
	var ink := Color("1b1635")
	var mint := Color("6effdb")
	var route: Curve2D = $Course.curve
	for i in range(1, route.point_count - 1, 2):
		var foot := route.get_point_position(i)
		var top := route.get_point_position(i + 1)
		var side := signf(route.get_point_position(i + 2).x - top.x)
		var story := 2 + (i >> 1)
		for j in 3:
			var center := foot + Vector2(-side * 46, -j * 25 - 30)
			var arrow := PackedVector2Array([center + Vector2(-9, 6), center + Vector2(0, -3), center + Vector2(9, 6)])
			canvas.draw_polyline(arrow, ink, 7)
			canvas.draw_polyline(arrow, mint, 3)
		var label := "PISO %d" % story
		var pos := top + Vector2(-24, -52)
		canvas.draw_string_outline(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, ink)
		canvas.draw_string(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		var tip := top + Vector2(side * 46, -56)
		var turn := PackedVector2Array([tip + Vector2(-side * 7, -7), tip, tip + Vector2(-side * 7, 7)])
		canvas.draw_polyline(turn, ink, 7)
		canvas.draw_polyline(turn, mint, 3)

func bot_direction(player: Player) -> float:
	if not tower:
		return 1.0
	var story := floori(($Spawn.position.y + 3.0 - player.global_position.y) / FLOOR_HEIGHT)
	return 1.0 if story % 2 == 0 else -1.0

## What a bot does with its rope: {reel, fire, top_speed}. It aims by itself
func bot_rope(player: Player, direction: float) -> Dictionary:
	var rope := player.rope
	var hand := rope.hand()
	var plan := {"reel": 0.0, "fire": false, "top_speed": BOT_SPEED * player.brain.skill}
	if rope.is_attached():
		plan.reel = -1.0 if rope.length > BOT_LENGTH else (1.0 if rope.length < BOT_SHORTEST else 0.0)
		# Past the bottom and still going forward: let go (sooner on a short rope)
		var past := (hand.x - player.rope_anchor.x) * direction
		plan.fire = past > minf(38, rope.length * 0.4) and player.velocity.x * direction > 20
		if tower and hand.y - player.rope_anchor.y > 168:
			plan.fire = false
	elif player.rope_tip == Vector2.ZERO and (player.is_on_floor() or player.velocity.y > 60):
		rope.facing = direction
		var angle := _bot_aim(hand, direction)
		if angle > 0.0:
			rope.aim = angle
			plan.fire = true
	return plan

# A steeper shot covers the blind spot where the ceiling steps down.
# 0 = no ceiling within reach
func _bot_aim(hand: Vector2, direction: float) -> float:
	var space := get_world_2d().direct_space_state
	if tower:
		var up := space.intersect_ray(PhysicsRayQueryParameters2D.create(hand, hand + Vector2.UP * BOT_TOWER_REACH, NinjaRope.MASK))
		if not up.is_empty() and hand.y - up.position.y > 178:
			return PI / 2.0
	for slope in [0.68, 0.42, 0.18]:
		var way := Vector2(direction * slope, -1).normalized()
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(hand, hand + way * BOT_REACH, NinjaRope.MASK))
		if not hit.is_empty() and hit.normal.y > 0.5 and hand.distance_to(hit.position) > 18:
			return atan2(1.0, slope)
	return 0.0
