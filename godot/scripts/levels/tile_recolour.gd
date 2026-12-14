class_name TileRecolour
extends RefCounted
## Recolours the CC0 tile and prop sheets to each biome's palette
## (DESIGN §8, Drafts 46-47), from data/tile_recolour.json. Every colour in
## a source sheet belongs to a role (floor, wall, accent...), listed dark to
## light; a biome gives each role a ramp of colours, also dark to light, and
## a colour's place in its role picks its point on the ramp, so shading is
## kept. A role with a region (x, y, w, h) only applies inside it, and wins
## there over roles without one (Tech Lab 1 uses the same teal for floors
## and consoles). tools/gen_tile_recolours.gd writes the sheets; a test
## fails if they are out of date.

const SCHEMA := { "sheets": { "type": TYPE_DICTIONARY }, "biomes": { "type": TYPE_DICTIONARY } }
const OUT_DIR := "res://assets/art/tiles/"
## Sheet layouts: "" keeps the source layout.
const LAYOUTS: Array[String] = ["", "hulk_atlas"]


## Where the recoloured sheet for a biome is written.
static func output_path(biome: String, sheet_id: String) -> String:
	return OUT_DIR.path_join(biome).path_join(sheet_id + ".png")


## The colour at t (0 to 1) along a ramp of hex stops; one stop is flat.
static func ramp(stops: Array, t: float) -> Color:
	if stops.is_empty():
		return Color.MAGENTA
	if stops.size() == 1:
		return Color(str(stops[0]))
	var pos: float = clampf(t, 0.0, 1.0) * (stops.size() - 1)
	var i: int = mini(floori(pos), stops.size() - 2)
	return Color(str(stops[i])).lerp(Color(str(stops[i + 1])), pos - i)


## The role a source colour (lower-case hex, no #) plays at (x, y), or "".
static func role_of(sheet: Dictionary, hex: String, x: int, y: int) -> String:
	var roles: Dictionary = sheet.get("roles", { })
	var regions: Dictionary = sheet.get("regions", { })
	for role: String in regions:
		if _in_rect(regions[role], x, y) and (roles.get(role, []) as Array).has(hex):
			return role
	for role: String in roles:
		if not regions.has(role) and (roles[role] as Array).has(hex):
			return role
	return ""


## Where a colour sits in its role, 0 (darkest) to 1 (lightest).
static func rank(sheet: Dictionary, role: String, hex: String) -> float:
	var list: Array = sheet["roles"][role]
	return 0.0 if list.size() < 2 else float(list.find(hex)) / (list.size() - 1)


## A recoloured copy of image; transparent pixels and colours with no role
## (or no ramp in the palette) are left as they are.
static func recolour(image: Image, sheet: Dictionary, palette: Dictionary) -> Image:
	var out: Image = image.duplicate()
	out.convert(Image.FORMAT_RGBA8)
	var lookup: Dictionary = { }
	for y: int in out.get_height():
		for x: int in out.get_width():
			var c: Color = out.get_pixel(x, y)
			if c.a8 == 0:
				continue
			var hex: String = c.to_html(false)
			var role: String = role_of(sheet, hex, x, y)
			if role == "" or not palette.has(role):
				continue
			var key: String = role + hex
			if not lookup.has(key):
				lookup[key] = ramp(palette[role], rank(sheet, role, hex))
			var to: Color = lookup[key]
			out.set_pixel(x, y, Color(to.r, to.g, to.b, c.a))
	return out


## The sheet as written to disk for a biome: the recolour, then the sheet's
## layout ("hulk_atlas": rearranged into the raid's 32 px atlas, HulkTiles).
static func make_sheet(source: Image, sheet: Dictionary, palette: Dictionary) -> Image:
	var out: Image = recolour(source, sheet, palette)
	if str(sheet.get("layout", "")) == "hulk_atlas":
		return HulkTiles.build_atlas(out)
	return out


## Opaque colours in image with no role anywhere in the sheet.
static func unmapped_colours(image: Image, sheet: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			var hex: String = c.to_html(false)
			if c.a8 > 0 and not found.has(hex) and role_of(sheet, hex, x, y) == "":
				found.append(hex)
	return found


## Lint: every biome is known and has a ramp for every role of every sheet,
## colours are hex, and regions are rectangles.
static func cross_check(data: Dictionary, biome_ids: PackedStringArray) -> PackedStringArray:
	var errors := PackedStringArray()
	var sheets: Dictionary = data.get("sheets", { })
	for sheet_id: String in sheets:
		errors.append_array(_check_sheet(sheet_id, sheets[sheet_id]))
	var biomes: Dictionary = data.get("biomes", { })
	for biome: String in biomes:
		if not biome_ids.has(biome):
			errors.append("biome '%s' is not in data/biomes" % biome)
		errors.append_array(_check_palette(biome, biomes[biome], sheets))
	return errors


static func _check_sheet(sheet_id: String, sheet: Variant) -> PackedStringArray:
	var errors := PackedStringArray()
	if typeof(sheet) != TYPE_DICTIONARY or typeof(sheet.get("roles")) != TYPE_DICTIONARY:
		return PackedStringArray(["sheet '%s' needs a roles object" % sheet_id])
	if not ResourceLoader.exists(str(sheet.get("source", ""))):
		errors.append("sheet '%s' source %s does not exist" % [sheet_id, sheet.get("source", "")])
	for role: String in sheet["roles"]:
		errors.append_array(
			_check_colours("sheet '%s' role '%s'" % [sheet_id, role], sheet["roles"][role])
		)
	if not str(sheet.get("layout", "")) in LAYOUTS:
		errors.append("sheet '%s' layout must be one of %s" % [sheet_id, LAYOUTS])
	var regions: Variant = sheet.get("regions", { })
	if typeof(regions) != TYPE_DICTIONARY:
		return errors + PackedStringArray(["sheet '%s' regions must be an object" % sheet_id])
	for role: String in regions:
		if not (sheet["roles"] as Dictionary).has(role):
			errors.append("sheet '%s' region '%s' is not a role" % [sheet_id, role])
		if typeof(regions[role]) != TYPE_ARRAY or (regions[role] as Array).size() != 4:
			errors.append("sheet '%s' region '%s' must be [x, y, w, h]" % [sheet_id, role])
	return errors


static func _check_palette(
	biome: String,
	palette: Variant,
	sheets: Dictionary,
) -> PackedStringArray:
	if typeof(palette) != TYPE_DICTIONARY:
		return PackedStringArray(["biome '%s' must be an object of ramps" % biome])
	var errors := PackedStringArray()
	for role: String in palette:
		errors.append_array(_check_colours("biome '%s' ramp '%s'" % [biome, role], palette[role]))
	for sheet_id: String in sheets:
		var roles: Variant = (sheets[sheet_id] as Dictionary).get("roles", { })
		if typeof(roles) != TYPE_DICTIONARY:
			continue
		for role: String in roles:
			if not (palette as Dictionary).has(role):
				errors.append(
					"biome '%s' has no ramp for role '%s' (sheet '%s')" % [biome, role, sheet_id]
				)
	return errors


static func _check_colours(where: String, list: Variant) -> PackedStringArray:
	if typeof(list) != TYPE_ARRAY or (list as Array).is_empty():
		return PackedStringArray(["%s must be a non-empty list of colours" % where])
	var errors := PackedStringArray()
	for hex: Variant in list:
		if (
			typeof(hex) != TYPE_STRING or (hex as String).length() != 6
			or not (hex as String).is_valid_hex_number()
		):
			errors.append("%s: '%s' is not a 6-digit hex colour" % [where, hex])
	return errors


static func _in_rect(rect: Variant, x: int, y: int) -> bool:
	if typeof(rect) != TYPE_ARRAY or (rect as Array).size() != 4:
		return false
	var r: Array = rect
	return x >= r[0] and y >= r[1] and x < r[0] + r[2] and y < r[1] + r[3]
