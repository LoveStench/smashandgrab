extends RefCounted
## Paints gun and gear pictures from tools/gun_art.json (Draft 53, the look
## approved in docs/plans/stage-09-weapons.html). A picture is a list of
## tokens, "colour x y w h" for a block or "colour x y r" for a disc, with the
## top edge lit, the bottom edge shaded and a 1 px dark outline. Loaded by
## gen_loot_art.gd and gen_gun_art.gd.

const EDGE := Color("09090d")
const LIT := 1.25
const SHADED := 0.66

var guns: Dictionary = { }
var gear: Dictionary = { }
var mods: Dictionary = { }
var _palette: Dictionary = { }


func _init() -> void:
	var file: String = ProjectSettings.globalize_path("res://").path_join("../tools/gun_art.json")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	guns = data["guns"]
	gear = data["gear"]
	mods = data["mods"]
	_palette = data["palette"]


func gun(id: String) -> Image:
	return _finish(_paint(guns[id], Vector2i(56, 24), Color.WHITE))


## A weapon mod's icon, drawn at its own size.
func mod(id: String) -> Image:
	return _finish(_paint(mods[id], Vector2i(16, 16), Color.WHITE))


## A piece of gear at rarity `tier`: the base plus what each rarity adds.
func gear_piece(type: String, tier: int, rarity: Color) -> Image:
	var tokens := PackedStringArray((gear[type] as Array).slice(0, tier + 1))
	return _finish(_paint(";".join(tokens), Vector2i(32, 32), rarity))


## `image` squeezed into a square icon, keeping the commonest colour of each
## patch so small parts stay crisp.
func icon(image: Image, side: int) -> Image:
	var used: Rect2i = image.get_used_rect()
	var step: float = maxf(used.size.x, used.size.y) / float(side - 2)
	var out := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var offset: Vector2 = (Vector2(side, side) - Vector2(used.size) / step) * 0.5
	for y: int in side:
		for x: int in side:
			var from: Vector2 = Vector2(used.position) + (Vector2(x, y) - offset) * step
			out.set_pixel(x, y, _commonest(image, Rect2(from, Vector2(step, step))))
	return out


func _commonest(image: Image, area: Rect2) -> Color:
	var counts: Dictionary = { }
	var clear: int = 0
	var total: int = 0
	for y: int in range(floori(area.position.y), ceili(area.end.y)):
		for x: int in range(floori(area.position.x), ceili(area.end.x)):
			total += 1
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				clear += 1
				continue
			var colour: Color = image.get_pixel(x, y)
			if colour.a < 0.5 or colour.is_equal_approx(EDGE):
				clear += 1
			else:
				counts[colour] = int(counts.get(colour, 0)) + 1
	if counts.is_empty() or clear * 10 > total * 7:
		return Color(0, 0, 0, 0)
	var best: Color = counts.keys()[0]
	for colour: Color in counts:
		if counts[colour] > counts[best]:
			best = colour
	return best


func _paint(tokens: String, size: Vector2i, accent: Color) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for token: String in tokens.split(";", false):
		var parts: PackedStringArray = token.strip_edges().split(" ", false)
		var colour: Color = accent if parts[0] == "A" else Color(str(_palette[parts[0]]))
		var at := Vector2i(int(parts[1]), int(parts[2]))
		if parts.size() == 5:
			image.fill_rect(Rect2i(at, Vector2i(int(parts[3]), int(parts[4]))), colour)
		else:
			_disc(image, at, int(parts[3]), colour)
	return image


func _disc(image: Image, at: Vector2i, radius: int, colour: Color) -> void:
	for dy: int in range(-radius, radius + 1):
		for dx: int in range(-radius, radius + 1):
			if dx * dx + dy * dy <= radius * radius + radius * 0.6:
				_dot(image, at + Vector2i(dx, dy), colour)


func _dot(image: Image, at: Vector2i, colour: Color) -> void:
	if Rect2i(Vector2i.ZERO, image.get_size()).has_point(at):
		image.set_pixelv(at, colour)


func _finish(image: Image) -> Image:
	var out: Image = image.duplicate()
	for y: int in image.get_height():
		for x: int in image.get_width():
			if _solid(image, x, y):
				var light: float = 1.0
				if not _solid(image, x, y - 1):
					light = LIT
				elif not _solid(image, x, y + 1):
					light = SHADED
				var colour: Color = image.get_pixel(x, y)
				out.set_pixel(x, y, Color(colour.r * light, colour.g * light, colour.b * light))
			elif _touches(image, x, y):
				out.set_pixel(x, y, EDGE)
	return out


func _touches(image: Image, x: int, y: int) -> bool:
	return (
		_solid(image, x - 1, y) or _solid(image, x + 1, y)
		or _solid(image, x, y - 1) or _solid(image, x, y + 1)
	)


func _solid(image: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return false
	return image.get_pixel(x, y).a > 0.0
