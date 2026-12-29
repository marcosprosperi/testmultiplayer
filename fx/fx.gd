class_name Fx extends Node2D

## Little one-shot effects drawn in pixel style: dust when jumping and
## landing, a poof when someone loses, sparkles, "+1"... Call Fx.spawn().

const POOF = "poof"        # losing: big white puff with stars
const DUST = "dust"        # jumping / landing
const STOMP = "stomp"      # squashing an enemy
const SPARKLE = "sparkle"  # coins, flags, coming back
const PLUS_ONE = "plus_one"
const CONFETTI = "confetti"  # finish line, podium

const CONFETTI_COLORS = [Color("#ff5e5b"), Color("#ffd23f"), Color("#3bceac"), Color("#41a6f6"),
	Color("#a86cf5"), Color("#ff9f1c"), Color("#ff6fb5"), Color.WHITE]

var _particles: Array = []
var _text := ""
var _text_color := Color.WHITE
var _life := 0.0
var _duration := 0.5

## Adds the effect to the level (or the current scene) at a world position,
## or to `parent` (a screen overlay, say) at a position inside it
static func spawn(kind: String, at: Vector2, color := Color.WHITE, parent: Node = null) -> void:
	if parent == null:
		parent = RaceManager.current_level if is_instance_valid(RaceManager.current_level) \
			else Engine.get_main_loop().current_scene
	if parent == null:
		return
	var fx = Fx.new()
	fx.z_index = 20
	fx._setup(kind, color)
	parent.add_child(fx)
	fx.position = at
	if parent is Node2D and parent == RaceManager.current_level:
		fx.global_position = at

func _setup(kind: String, color: Color) -> void:
	match kind:
		POOF:
			_duration = 0.55
			for i in 14:
				var a = i * TAU / 14.0 + randf() * 0.3
				_add(Vector2(cos(a), sin(a) * 0.7) * randf_range(50, 100), randf_range(4, 7), Color(1, 1, 1, 0.95), "puff")
			for i in 4:
				var a = randf() * TAU
				_add(Vector2(cos(a), sin(a)) * randf_range(60, 90), 4, color, "star")
		DUST:
			_duration = 0.35
			for i in 6:
				var side = -1.0 if i % 2 == 0 else 1.0
				_add(Vector2(side * randf_range(20, 50), randf_range(-15, -5)), randf_range(1.5, 3), Color(0.92, 0.88, 0.8, 0.85), "puff")
		STOMP:
			_duration = 0.4
			for i in 8:
				var a = PI + i * PI / 7.0
				_add(Vector2(cos(a), sin(a)) * randf_range(40, 70), randf_range(2, 3.5), Color(1, 1, 1, 0.9), "puff")
		SPARKLE:
			_duration = 0.45
			for i in 6:
				var a = i * TAU / 6.0
				_add(Vector2(cos(a), sin(a)) * randf_range(35, 55), 3.5, color, "star")
		CONFETTI:
			_duration = 1.8
			for i in 46:
				var a = randf_range(-PI * 0.85, -PI * 0.15)
				_add(Vector2(cos(a), sin(a)) * randf_range(120, 260), randf_range(1.5, 2.5),
					CONFETTI_COLORS[i % CONFETTI_COLORS.size()], "paper")
		PLUS_ONE:
			_duration = 0.7
			_text = "+1"
			_text_color = color
		_:
			# Any other text floats up as it is ("+3")
			_duration = 0.8
			_text = kind
			_text_color = color

func _add(velocity: Vector2, size: float, color: Color, shape: String) -> void:
	_particles.append({"pos": Vector2.ZERO, "vel": velocity, "size": size, "color": color, "shape": shape})

func _process(delta: float) -> void:
	_life += delta
	if _life >= _duration:
		queue_free()
		return
	for p in _particles:
		p.pos += p.vel * delta
		if p.shape == "paper":
			# Paper flutters down slowly, swaying
			p.vel.x *= 0.97
			p.vel.y = minf(p.vel.y + 260.0 * delta, 45.0)
			p.pos.x += sin(_life * 8.0 + p.size * 7.0) * 0.6
			continue
		p.vel *= 0.9
		p.vel.y += 30.0 * delta if p.shape == "puff" else 60.0 * delta
	queue_redraw()

func _draw() -> void:
	var t = _life / _duration
	for p in _particles:
		var c = Color(p.color, p.color.a * (1.0 - t))
		var size = p.size * (1.0 - t * 0.5)
		if p.shape == "paper":
			var flip = absf(sin(_life * 10.0 + p.size * 5.0))
			draw_rect(Rect2(p.pos.round() - Vector2(p.size, p.size * flip), Vector2(p.size * 2, maxf(p.size * 2 * flip, 1))),
				Color(p.color, 1.0 - maxf(t - 0.7, 0.0) / 0.3))
		elif p.shape == "star":
			# Four-pointed twinkle with a white heart
			var r = roundf(size * 1.4)
			var at = p.pos.round()
			draw_rect(Rect2(at + Vector2(-0.5, -r), Vector2(1, r * 2)), c)
			draw_rect(Rect2(at + Vector2(-r, -0.5), Vector2(r * 2, 1)), c)
			draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, c.a))
		else:
			# Puffs are little blocks that shrink instead of fading
			Nes.glow(self, p.pos.round(), maxi(1, roundi(p.size * (1.0 - t))), Color(p.color, minf(p.color.a * 1.5, 1.0)))
	if _text != "":
		var font = ThemeDB.get_project_theme().default_font
		var at = Vector2(-6, -12 - t * 14)
		draw_string_outline(font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color(0.17, 0.11, 0.23, 1.0 - t))
		draw_string(font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(_text_color, 1.0 - t))
