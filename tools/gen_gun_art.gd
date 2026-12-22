extends SceneTree
## Generates the Draft 53 gun pictures (placeholders, made in-house by rule):
## the look of each gun, 56x24, side by side in GunLooks.NAMES order, and the
## new shots' sprites, all facing +x. Deterministic.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_gun_art.gd

const LOOKS := "res://assets/art/loot/gun_looks.png"
const SHOT := "res://assets/art/raid/bullet_%s.png"
const DARK := Color("14141a")
const STEEL := Color("8a93a0")
const PALE := Color("e8ecf2")
const HOT := Color("ffcc33")
const FIRE := Color("ff8a1e")
const CORE := Color("fff2b0")
const BONE := Color("f0e6cc")
const GREEN := Color("7fc241")
const SICK := Color("a6e05e")
const MEAT := Color("e08a8a")
const MEAT_DARK := Color("8a3448")


func _init() -> void:
	_save(_looks(), LOOKS)
	_save(_nail(), SHOT % "nail")
	_save(_flame(), SHOT % "flame")
	_save(_saw(), SHOT % "saw")
	_save(_harpoon(), SHOT % "harpoon")
	_save(_shell(), SHOT % "shell")
	_save(_dart(), SHOT % "dart")
	_save(_needle(), SHOT % "needle")
	_save(_grub(), SHOT % "grub")
	print("gun art written")
	quit()


func _save(image: Image, path: String) -> void:
	image.save_png(ProjectSettings.globalize_path(path))


func _looks() -> Image:
	var folder: String = (get_script() as Script).resource_path.get_base_dir()
	var painter: RefCounted = load(folder.path_join("token_art.gd")).new()
	var sheet: Image = _blank(GunLooks.SIZE.x * GunLooks.NAMES.size(), GunLooks.SIZE.y)
	for k: int in GunLooks.NAMES.size():
		var gun: Image = painter.gun(GunLooks.NAMES[k])
		sheet.blit_rect(gun, Rect2i(Vector2i.ZERO, GunLooks.SIZE), Vector2i(k * GunLooks.SIZE.x, 0))
	return sheet


func _blank(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func _nail() -> Image:
	var i: Image = _blank(12, 5)
	i.fill_rect(Rect2i(0, 0, 3, 5), DARK)
	i.fill_rect(Rect2i(1, 1, 10, 3), DARK)
	i.fill_rect(Rect2i(1, 1, 1, 3), PALE)
	i.fill_rect(Rect2i(2, 2, 10, 1), HOT)
	return i


func _flame() -> Image:
	var i: Image = _blank(14, 14)
	_disc(i, Vector2(6.5, 6.5), 6.6, Color(FIRE, 0.75))
	_disc(i, Vector2(7.0, 6.5), 4.4, HOT)
	_disc(i, Vector2(7.5, 6.5), 2.2, CORE)
	return i


func _saw() -> Image:
	var i: Image = _blank(20, 20)
	var mid := Vector2(9.5, 9.5)
	for tooth: int in 10:
		_disc(i, mid + Vector2.from_angle(TAU * tooth / 10.0) * 8.0, 1.6, HOT)
	_disc(i, mid, 7.6, DARK)
	_disc(i, mid, 6.6, STEEL)
	_disc(i, mid + Vector2(-1.5, -1.5), 3.2, PALE)
	_disc(i, mid, 1.8, DARK)
	return i


func _harpoon() -> Image:
	var i: Image = _blank(24, 9)
	i.fill_rect(Rect2i(0, 3, 20, 3), DARK)
	i.fill_rect(Rect2i(1, 4, 18, 1), STEEL)
	i.fill_rect(Rect2i(0, 2, 3, 5), FIRE)
	for k: int in 5:
		i.fill_rect(Rect2i(18 + k, k, 1, 9 - k * 2), HOT)
	return i


func _shell() -> Image:
	var i: Image = _blank(12, 10)
	_disc(i, Vector2(5.5, 4.5), 4.9, DARK)
	_disc(i, Vector2(5.5, 4.5), 3.9, GREEN)
	i.fill_rect(Rect2i(4, 1, 2, 8), HOT)
	i.set_pixel(7, 3, CORE)
	return i


func _dart() -> Image:
	var i: Image = _blank(12, 5)
	i.fill_rect(Rect2i(0, 0, 3, 5), SICK)
	i.fill_rect(Rect2i(2, 1, 7, 3), DARK)
	i.fill_rect(Rect2i(3, 2, 5, 1), SICK)
	i.fill_rect(Rect2i(8, 2, 4, 1), PALE)
	return i


func _needle() -> Image:
	var i: Image = _blank(12, 4)
	i.fill_rect(Rect2i(0, 0, 9, 4), DARK)
	i.fill_rect(Rect2i(0, 1, 12, 2), BONE)
	i.fill_rect(Rect2i(0, 1, 3, 2), HOT)
	return i


func _grub() -> Image:
	var i: Image = _blank(14, 9)
	for k: int in 3:
		_disc(i, Vector2(3.5 + k * 3.2, 4.0), 3.7, MEAT_DARK)
	for k: int in 3:
		_disc(i, Vector2(3.5 + k * 3.2, 4.0), 2.6, MEAT)
	i.set_pixel(11, 3, HOT)
	i.set_pixel(11, 5, HOT)
	return i


func _disc(image: Image, center: Vector2, radius: float, colour: Color) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if Vector2(x, y).distance_to(center) <= radius:
				image.set_pixel(x, y, colour)
