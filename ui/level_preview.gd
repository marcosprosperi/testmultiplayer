class_name LevelPreview extends TextureRect

## Tiny map of a whole level (its ups and downs) for the level picker. Built
## from the level's tiles without creating the level, and cached.

## Pixels of the map per tile, in tiles (3 = one pixel every 3x3 tiles)
const SCALE = 3
# Ground color by tile source (see level_tileset.tres)
const GROUND = {7: Color("#fcd8a8"), 8: Color("#fcb068"), 9: Color("#7070d0"), 10: Color("#d09058"), 11: Color("#a4c8f0"),
	12: Color("#806470"), 13: Color("#fce4f0"), 14: Color("#7c7c8c")}
const SURFACE = {7: Color("#00b800"), 8: Color("#c89000"), 9: Color("#008888"), 10: Color("#009018"), 11: Color("#fcfcfc"),
	12: Color("#f86000"), 13: Color("#48c848"), 14: Color("#fcfcfc")}

# Sky color by background theme (else the level's background_color)
const SKIES = {"day": Color("#5c94fc"), "sunset": Color("#e45460"), "sky": Color("#78bcfc"),
	"night": Color("#080848"), "cave": Color("#1c1830"), "forest": Color("#3cbcdc"),
	"snow": Color("#5c94e8"), "volcano": Color("#780010"), "castle": Color("#280848"), "circus": Color("#300c40")}

static var _cache = {}

func show_level(scene: PackedScene) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	if not _cache.has(scene.resource_path):
		_cache[scene.resource_path] = _build(scene)
	texture = _cache[scene.resource_path]

static func _build(scene: PackedScene) -> Texture2D:
	var state = scene.get_state()
	var sky = Color(0.3, 0.3, 0.3)
	var data := PackedByteArray()
	for node in state.get_node_count():
		var instance = state.get_node_instance(node)
		if instance and state.get_node_name(node) == "Background":
			sky = SKIES.get(instance.resource_path.get_file().get_basename(), sky)
		for i in state.get_node_property_count(node):
			var property = state.get_node_property_name(node, i)
			if node == 0 and property == "background_color" and sky == Color(0.3, 0.3, 0.3):
				sky = state.get_node_property_value(node, i)
			elif property == "tile_map_data" and state.get_node_name(node) != "Deeper":
				# The tile layers near the surface (the deep ground would fill
				# the whole map), header skipped
				var layer: PackedByteArray = state.get_node_property_value(node, i)
				data.append_array(layer.slice(2) if not data.is_empty() else layer)
	# tile_map_data: 2 bytes of header, then 12 bytes per cell:
	# x, y (int16), source, atlas x, atlas y, alternative (uint16)
	var cells = {}
	# A level of a single screen shows tile by tile
	var scale = SCALE if data.size() > 12 * 1000 else 1
	var sources = {}
	var rect = Rect2i()
	for offset in range(2, data.size() - 11, 12):
		var cell = Vector2i(data.decode_s16(offset), data.decode_s16(offset + 2))
		var source = data.decode_u16(offset + 4)
		var block = cell / scale
		cells[block] = source
		sources[source] = sources.get(source, 0) + 1
		rect = Rect2i(block, Vector2i.ONE) if rect.size == Vector2i.ZERO else rect.expand(block).expand(block + Vector2i.ONE)
	if cells.is_empty():
		var empty = Image.create(4, 2, false, Image.FORMAT_RGBA8)
		empty.fill(sky)
		return ImageTexture.create_from_image(empty)
	var main_source = sources.keys().reduce(func(a, b): return a if sources[a] >= sources[b] else b)
	var ground = GROUND.get(main_source, Color.GRAY)
	var surface = SURFACE.get(main_source, Color.WHITE)
	var image = Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
	image.fill(sky)
	for block in cells:
		var p = block - rect.position
		var top = not cells.has(block + Vector2i.UP)
		image.set_pixelv(p, surface if top else ground)
	return ImageTexture.create_from_image(image)
