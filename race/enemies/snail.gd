@tool
class_name Snail extends Enemy

## Snail whose shell is a spring: land on it and it sends you way up, to
## where no jump gets. Her face still hurts.

var _boing_left := 0.0

func _init() -> void:
	stompable = true
	springy = -570.0
	body_height = 12.0
	body_width = 20.0

func _physics_process(delta: float) -> void:
	super(delta)
	_boing_left = maxf(_boing_left - delta, 0.0)

func _on_spring() -> void:
	_boing_left = 0.3
	Sfx.play_at("jump", global_position)
	Fx.spawn(Fx.DUST, global_position)

func _draw() -> void:
	super()
	if _boing_left > 0.15:
		Nes.stamp(self, "snail", 2, Vector2.ZERO, facing < 0)
	else:
		Nes.stamp(self, "snail", Nes.frame(2, 3.0), Vector2.ZERO, facing < 0, Vector2(1.0, 1.25 if _boing_left > 0.0 else 1.0))
