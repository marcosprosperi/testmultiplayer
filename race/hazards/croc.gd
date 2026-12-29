@tool
class_name Croc extends StaticBody2D

## Crocodile floating in a pool. With its mouth shut its back is a step like
## any other; it opens it every few seconds (its eye turns red first), and
## then it isn't. On the race clock.

const SHUT_TIME = 2.3
const WARNING_TIME = 0.6
const OPEN_TIME = 0.9
const PERIOD = SHUT_TIME + WARNING_TIME + OPEN_TIME

## Seconds later than race time 0 that it starts shut
@export var offset := 0.0
## (tells the bots how wide it is)
var tiles := 3

@onready var kill: KillZone = $Kill

func _ready() -> void:
	if not Engine.is_editor_hint():
		kill.monitoring = false

func _cycle(t: float) -> float:
	return fposmod(t - offset, PERIOD)

func is_open_at(t: float) -> bool:
	return _cycle(t) >= SHUT_TIME + WARNING_TIME

## Bots: will it stay shut between these two moments?
func is_shut_between(from: float, to: float) -> bool:
	var c = _cycle(from)
	return c + to - from < SHUT_TIME + WARNING_TIME

func _physics_process(_delta: float) -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	var open = is_open_at(RaceManager.race_time())
	if open != kill.monitoring:
		kill.set_deferred("monitoring", open)
		if open:
			Sfx.play_at("spikes", global_position)

func _draw() -> void:
	var c = _cycle(RaceManager.race_time()) if not Engine.is_editor_hint() else 0.0
	var pose = 0 if c < SHUT_TIME else (1 if c < SHUT_TIME + WARNING_TIME else 2)
	Nes.stamp(self, "croc", pose, Vector2(24 + (Nes.frame(2, 20.0) if pose == 1 else 0), 10), true)
