class_name Arena extends Level

## A level played on a single screen against the clock, with a score for each
## racer instead of a finish line: whoever has the most when the time is up
## wins. Each kind (balloons, headers, the pump) says how racers move, what
## they score and how it's drawn, with the functions below and Level's.

const WIDTH := 480.0

@export var duration := 60.0
@export var starts := PackedVector2Array()

func limit_camera(camera: Camera2D) -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WIDTH)
	camera.limit_bottom = 270

func start_spot(index: int) -> Vector2:
	return starts[posmod(index, starts.size())] + Vector2(0, -1)

func respawn_spot(player: Player) -> Vector2:
	return RaceManager.get_start_position(player.name.to_int())

func death_time() -> float:
	return 1.6

## Whoever has more is ahead; a tie goes to whoever got there first
func measure(player: Node2D) -> float:
	var id := player.name.to_int()
	return RaceManager.coins_of(id) + 0.5 - RaceManager._coins_at.get(id, 0.0) / 1000.0

## Championship points for a score, besides the ones for the place
func points_for(score: int) -> int:
	return score

## How the score reads in the results
func score_note(score: int) -> String:
	return "%d puntos" % score

## The board along the top: a drawing next to each racer's score, standing on `foot`
func draw_icon(canvas: CanvasItem, foot: Vector2, color: Color) -> void:
	Nes.stamp(canvas, "globe", 0, foot, false, Vector2.ONE, null, color)

## What the board and the results show for a racer
func score_of(id: int) -> int:
	return RaceManager.coins_of(id)

func score_text(score: int) -> String:
	return str(score)
