@tool
class_name Nes extends RefCounted

## The NES look of the levels with `retro` on: things that draw themselves
## stamp a frame of their pixel art instead (made by tools/gen_nes.py)

const FRAMES = {"runner": 5, "slime": 3, "spiky": 2, "bat": 3, "coin": 3, "box": 4, "spikes": 1, "flag": 4,
	"finish": 4, "saw": 3, "leaf": 2}
## The players' colors (PlayersManager.COLORS, same order) in the console's tones
const COLORS = [Color("#f83800"), Color("#0078f8"), Color("#00b800"), Color("#f8b800"),
	Color("#9878f8"), Color("#fc7820"), Color("#00d8b8"), Color("#fcfcfc")]
const PAINT = Color("#ff00ff")

static var _sheets = {}
static var _runners = {}

static func sheet_of(name: String) -> Texture2D:
	if not _sheets.has(name):
		_sheets[name] = load("res://resources/nes/%s.png" % name)
	return _sheets[name]

## Is the level on screen a NES one?
static func on() -> bool:
	if Engine.is_editor_hint():
		return false
	var level = RaceManager.current_level
	return is_instance_valid(level) and level is Level and level.retro

## Which of `count` frames shows now, at `fps`
static func frame(count: int, fps: float, offset := 0.0) -> int:
	return posmod(int(Time.get_ticks_msec() / 1000.0 * fps + offset), count)

## Draws one frame with the middle of its bottom at `foot`
static func stamp(canvas: CanvasItem, sheet: String, index: int, foot := Vector2.ZERO, flip := false,
		stretch := Vector2.ONE, texture: Texture2D = null) -> void:
	var art: Texture2D = texture if texture else sheet_of(sheet)
	var size = Vector2(art.get_width() / float(FRAMES[sheet]), art.get_height())
	canvas.draw_set_transform(foot, 0.0, Vector2(-stretch.x if flip else stretch.x, stretch.y))
	canvas.draw_texture_rect_region(art, Rect2(-floorf(size.x / 2.0), -size.y, size.x, size.y),
		Rect2(size.x * index, 0, size.x, size.y))
	canvas.draw_set_transform(Vector2.ZERO)

## The racer's sheet in a player's color
static func runner(color: Color) -> Texture2D:
	if not _runners.has(color):
		var index = PlayersManager.COLORS.find(color)
		var tone = COLORS[index] if index != -1 else color
		var image: Image = sheet_of("runner").get_image()
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).is_equal_approx(PAINT):
					image.set_pixel(x, y, tone)
		_runners[color] = ImageTexture.create_from_image(image)
	return _runners[color]
