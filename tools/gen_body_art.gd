extends SceneTree
## Generates the LOADOUT character (placeholder, made in-house by rule, Draft
## 58): a bare body and each worn piece at each rarity, 64x112, side by side in
## BodyLooks' order. The accents are the rarity's colour, and rare and epic
## pieces have more of them. Deterministic.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_body_art.gd

const EDGE := Color("050508")
const SUIT := Color("3b4252")
const DARK := Color("2a2f3b")
const SKIN := Color("d9a77f")
const SHADE := Color("a8765a")
const HAIR := Color("4a3426")
const BELT := Color("1f232c")
const BRASS := Color("8a6b3a")
const SOLE := Color("22252d")
const PLATE := Color("8b93a3")
const PLATE_DARK := Color("5d6473")
const VISOR := Color("14202a")

var _image: Image


func _init() -> void:
	var size: Vector2i = BodyLooks.SIZE
	var frames: int = 1 + GearRules.PIECES.size() * GearRules.TIERS
	var sheet := Image.create_empty(
		size.x * frames,
		BodyLooks.SHEET_HEIGHT,
		false,
		Image.FORMAT_RGBA8,
	)
	var painters: Array[Callable] = [_helmet, _armour, _gauntlets, _boots]
	for frame: int in frames:
		_image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		if frame == 0:
			_body()
		else:
			var tier: int = (frame - 1) % GearRules.TIERS
			painters[(frame - 1) / GearRules.TIERS].call(Rarity.color(tier), tier)
		var done: Image = _outlined()
		sheet.blit_rect(done, Rect2i(Vector2i.ZERO, size), Vector2i(frame * size.x, 0))
	sheet.save_png(ProjectSettings.globalize_path(BodyLooks.ATLAS))
	print("body art written")
	quit()


func _box(colour: Color, x: int, y: int, w: int, h: int) -> void:
	_image.fill_rect(Rect2i(x, y, w, h), colour)


func _body() -> void:
	_box(SUIT, 22, 28, 20, 34)
	_box(DARK, 30, 30, 4, 32)
	for x: int in [13, 43]:
		_box(SUIT, x, 30, 8, 28)
		_box(SKIN, x, 58, 8, 8)
	_box(BELT, 22, 60, 20, 5)
	_box(BRASS, 30, 60, 4, 5)
	for x: int in [22, 33]:
		_box(SUIT, x, 65, 9, 30)
		_box(DARK, x, 78, 9, 3)
		_box(SOLE, x - (1 if x == 22 else 0), 95, 10, 9)
	_box(SKIN, 25, 8, 14, 17)
	_box(HAIR, 24, 4, 16, 7)
	for x: int in [24, 37]:
		_box(HAIR, x, 8, 3, 7)
	for x: int in [28, 34]:
		_box(BELT, x, 14, 2, 2)
	_box(SHADE, 29, 20, 6, 1)


func _helmet(accent: Color, tier: int) -> void:
	_box(PLATE, 23, 3, 18, 22)
	_box(PLATE_DARK, 23, 21, 18, 4)
	_box(VISOR, 26, 10, 12, 8)
	_box(accent, 26, 10, 12, 2)
	_box(accent, 31, 1, 2, 6)
	if tier > Rarity.UNCOMMON:
		_box(accent, 20, 8, 3, 8)
		_box(accent, 41, 8, 3, 8)


func _armour(accent: Color, tier: int) -> void:
	_box(PLATE, 20, 28, 24, 24)
	_box(PLATE_DARK, 20, 46, 24, 6)
	_box(accent, 30, 32, 4, 14)
	_box(accent, 25, 36, 14, 3)
	for x: int in [12, 43]:
		_box(PLATE, x, 28, 9, 9)
		_box(accent, x, 28, 9, 2)
	if tier > Rarity.UNCOMMON:
		for x: int in [22, 33]:
			_box(PLATE, x, 65, 9, 9)
			_box(accent, x, 65, 9, 2)


func _gauntlets(accent: Color, tier: int) -> void:
	for x: int in [12, 42]:
		_box(PLATE, x, 49, 10, 18)
		_box(PLATE_DARK, x, 61, 10, 6)
		_box(accent, x, 51, 10, 3)
		if tier > Rarity.UNCOMMON:
			_box(accent, x + 4, 56, 2, 8)


func _boots(accent: Color, tier: int) -> void:
	for x: int in [20, 33]:
		_box(PLATE, x, 88, 11, 17)
		_box(PLATE_DARK, x, 101, 11, 4)
		_box(accent, x, 90, 11, 3)
		if tier > Rarity.UNCOMMON:
			_box(accent, x + 4, 94, 3, 6)


func _outlined() -> Image:
	var out: Image = _image.duplicate()
	for y: int in _image.get_height():
		for x: int in _image.get_width():
			if _solid(x, y):
				continue
			if _solid(x - 1, y) or _solid(x + 1, y) or _solid(x, y - 1) or _solid(x, y + 1):
				out.set_pixel(x, y, EDGE)
	return out


func _solid(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= _image.get_width() or y >= _image.get_height():
		return false
	return _image.get_pixel(x, y).a > 0.0
