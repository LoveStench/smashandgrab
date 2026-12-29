extends SceneTree
## Generates the Stage 3 loot placeholder art (status: placeholder in the
## manifest): the rarity frame and beam (white, tinted per rarity in game),
## crates, lockers and the vending machine body. The icons themselves are modelled
## in tools/blender/items.py. Made in-house because loot must read consistently
## (CLAUDE.md, Art and audio). Deterministic.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_loot_art.gd

const OUT := "res://assets/art/loot/"
const OUTLINE := Color("12141a")
## The turned-down corner of a blueprint.
const FOLD := 6
const STEEL_DARK := Color("4a505c")
const BRASS := Color("c9a24a")
const GREEN := Color("8fd14f")
const IVORY := Color("e8e2c8")
const WOOD := Color("6d583a")
const WOOD_DARK := Color("3e3120")
const LOCKER := Color("50606e")
const LOCKER_LIGHT := Color("6e8292")
const MACHINE := Color("2a2e38")
const MACHINE_LIGHT := Color("444a58")
const SCREEN := Color("dfe6ea")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_frame(), "loot_frame.png")
	_save(_beam(), "loot_beam.png")
	_save(_crate(), "crate.png")
	_save(_locker(), "locker.png")
	_save(_machine(), "vending_machine.png")
	print("loot art written to ", OUT)
	quit()


func _save(image: Image, file: String) -> void:
	image.save_png(ProjectSettings.globalize_path(OUT + file))


## One 20px frame per ItemLook.Shape, white (tinted by rarity in game) with a
## dark fill: diamond part, wide clipped weapon, shield gear, round implant,
## folded ruled page blueprint, six-sided story item, the solid white plate of a
## supply (never tinted) and a mod's square with a tab on each side.
func _frame() -> Image:
	var sheet := Image.create(20 * ItemLook.SHAPES.size(), 20, false, Image.FORMAT_RGBA8)
	for k: int in ItemLook.SHAPES.size():
		for y: int in 20:
			for x: int in 20:
				if _in_shape(k, x, y):
					sheet.set_pixel(k * 20 + x, y, _shape_pixel(k, x, y))
	return sheet


func _in_shape(k: int, x: int, y: int) -> bool:
	if x < 0 or x > 19 or y < 0 or y > 19:
		return false
	var dx: float = absf(x - 9.5)
	var dy: float = absf(y - 9.5)
	match k:
		ItemLook.Shape.PART:
			return dx + dy <= 9.5
		ItemLook.Shape.WEAPON:
			return dy <= 6.5 and dx + dy <= 13.0
		ItemLook.Shape.GEAR:
			return y <= 11 or dx <= 9.5 - (y - 11) * 1.1
		ItemLook.Shape.IMPLANT:
			return dx * dx + dy * dy <= 96.0
		ItemLook.Shape.BLUEPRINT:
			return dx <= 7.5 and x - (17 - FOLD) <= y
		ItemLook.Shape.STORY:
			return dx * 0.55 + dy <= 10.3
		ItemLook.Shape.MOD:
			return (
				(dx <= 8.0 and dy <= 8.0) or (dx <= 9.5 and dy <= 3.0) or (dy <= 9.5 and dx <= 3.0)
			)
		ItemLook.Shape.RITUAL:
			return dx <= minf(1.5 + y * 1.15, 9.5 - maxf(y - 7.0, 0.0) * 0.32)
	return dx + dy <= 16.0


func _shape_pixel(k: int, x: int, y: int) -> Color:
	var depth: int = 0
	while depth < 2 and _surrounded(k, x, y, depth + 1):
		depth += 1
	if k == ItemLook.Shape.SUPPLY:
		return OUTLINE if depth == 0 else IVORY
	if depth < 2:
		return Color.WHITE
	if k == ItemLook.Shape.BLUEPRINT:
		return Color(1, 1, 1, 0.5 if y % 4 == 1 else 0.22)
	return Color(0, 0, 0, 0.55)


func _surrounded(k: int, x: int, y: int, by: int) -> bool:
	return (
		_in_shape(k, x - by, y) and _in_shape(k, x + by, y)
		and _in_shape(k, x, y - by) and _in_shape(k, x, y + by)
	)


## Vertical beam, white, fading upward (tinted by rarity in game).
func _beam() -> Image:
	var image := Image.create(6, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		var alpha: float = pow(float(y) / 63.0, 1.6) * 0.8
		for x: int in 6:
			var edge: float = 1.0 - absf(x - 2.5) / 3.0
			image.set_pixel(x, y, Color(1, 1, 1, alpha * edge))
	return image


func _crate() -> Image:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	_rect(image, 2, 2, 28, 28, WOOD)
	for k: int in [2, 15, 28]:
		_rect(image, 2, k, 28, 2, WOOD_DARK)
	_rect(image, 2, 2, 2, 28, WOOD_DARK)
	_rect(image, 28, 2, 2, 28, WOOD_DARK)
	for k: int in 24:
		_dot(image, 4 + k, 4 + k, WOOD_DARK)
	_outline(image)
	return image


## One tile (Draft 28; was 32x64): a steel double door, darker than a crate.
func _locker() -> Image:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	_rect(image, 2, 2, 28, 28, LOCKER)
	_rect(image, 2, 2, 28, 3, LOCKER_LIGHT)
	_rect(image, 15, 5, 2, 25, STEEL_DARK)
	for y: int in [8, 11, 22, 25]:
		_rect(image, 6, y, 6, 1, STEEL_DARK)
		_rect(image, 20, y, 6, 1, STEEL_DARK)
	_rect(image, 11, 14, 2, 4, BRASS)
	_rect(image, 19, 14, 2, 4, BRASS)
	_outline(image)
	return image


## Vending machine body, one tile (Draft 28; was 32x64); the view draws the
## product icon (16px at 8,5) on the screen and the price above.
func _machine() -> Image:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	_rect(image, 2, 2, 28, 28, MACHINE)
	_rect(image, 2, 2, 28, 2, MACHINE_LIGHT)
	_rect(image, 6, 4, 20, 20, SCREEN)
	_rect(image, 7, 4, 18, 18, MACHINE_LIGHT)
	_rect(image, 8, 25, 12, 3, OUTLINE)
	_rect(image, 23, 25, 3, 3, GREEN)
	_outline(image)
	return image


func _outline(image: Image) -> void:
	var copy: Image = image.duplicate()
	for y: int in image.get_height():
		for x: int in image.get_width():
			if copy.get_pixel(x, y).a > 0.0:
				continue
			for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p: Vector2i = Vector2i(x, y) + n
				if p.x >= 0 and p.y >= 0 and p.x < image.get_width() and p.y < image.get_height():
					if copy.get_pixelv(p).a > 0.5:
						image.set_pixel(x, y, OUTLINE)
						break


func _rect(image: Image, x: int, y: int, w: int, h: int, colour: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h), colour)


func _dot(image: Image, x: int, y: int, colour: Color) -> void:
	image.set_pixel(x, y, colour)
