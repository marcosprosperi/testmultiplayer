@tool
class_name Nes extends RefCounted

## The game's NES look: things that draw themselves stamp a frame of their
## pixel art (resources/nes, made by tools/gen_nes.py)

## How many frames each sheet has (1 if it isn't here)
const FRAMES = {"runner": 21, "front": 7, "doll": 10, "ball": 2, "pieces": 7, "iceblock": 2, "swimmer": 2, "whale": 2, "puffer": 2, "hen": 3, "ram": 5, "mole": 5, "spider": 3, "snail": 3, "monkey": 4, "snowman": 4,
	"skeleton": 4, "imp": 4, "bone": 2, "flare": 2, "golem": 3, "wave": 2, "croc": 3, "water": 2, "spiky": 2, "bat": 3, "bee": 3, "frog": 3, "ghost": 2, "fireball": 2,
	"penguin": 3, "hawk": 3, "coin": 3, "box": 4, "flag": 4, "finish": 4, "saw": 3,
	"crusher": 2, "plank": 2, "fan": 4, "button": 2, "torch": 2, "banner": 4, "lava": 2, "icons": 9, "bubble": 3,
	"storm": 2, "wing": 2, "leaf": 2, "ember": 2, "flake": 2, "glint": 2,
	"globe": 1, "float": 2, "flying_hen": 2, "fish": 1, "spark": 2, "thundercloud": 2,
	"tin": 4, "totem": 2, "gate": 2, "pellet": 2, "boulder": 2, "crate": 1}
const PAINT = Color("#ff00ff")

static var _sheets = {}
static var _runners = {}

static func sheet_of(name: String) -> Texture2D:
	if not _sheets.has(name):
		_sheets[name] = load("res://resources/nes/%s.png" % name)
	return _sheets[name]

## Which of `count` frames shows now, at `fps`
static func frame(count: int, fps: float, offset := 0.0) -> int:
	return posmod(int(Time.get_ticks_msec() / 1000.0 * fps + offset), count)

## Draws one frame with the middle of its bottom at `foot`
static func stamp(canvas: CanvasItem, sheet: String, index: int, foot := Vector2.ZERO, flip := false,
		stretch := Vector2.ONE, texture: Texture2D = null, tint := Color.WHITE) -> void:
	var art: Texture2D = texture if texture else sheet_of(sheet)
	var size = Vector2(art.get_width() / float(FRAMES.get(sheet, 1)), art.get_height())
	canvas.draw_set_transform(foot, 0.0, Vector2(-stretch.x if flip else stretch.x, stretch.y))
	canvas.draw_texture_rect_region(art, Rect2(-floorf(size.x / 2.0), -size.y, size.x, size.y),
		Rect2(size.x * index, 0, size.x, size.y), tint)
	canvas.draw_set_transform(Vector2.ZERO)

## The racer's sheet (or another one with the same magenta) in a player's color
static func runner(color: Color, sheet := "runner") -> Texture2D:
	var key = [sheet, color]
	if not _runners.has(key):
		var image: Image = sheet_of(sheet).get_image()
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).is_equal_approx(PAINT):
					image.set_pixel(x, y, color)
		_runners[key] = ImageTexture.create_from_image(image)
	return _runners[key]

## A flat round light, stepped like pixels
static func glow(canvas: CanvasItem, at: Vector2, radius: int, color: Color) -> void:
	var y = -radius
	while y < radius:
		var half = 2.0 * roundf(sqrt(maxf(radius * radius - (y + 1) * (y + 1), 0.0)) / 2.0)
		canvas.draw_rect(Rect2(at + Vector2(-half, y), Vector2(half * 2.0, 2)), color)
		y += 2
