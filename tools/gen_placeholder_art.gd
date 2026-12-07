extends SceneTree
## Generates the Stage 1 placeholder sprites (status: placeholder in the
## manifest). Deterministic: rerunning gives identical files.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_placeholder_art.gd
## (or pass an absolute path to this file).

const OUT := "res://assets/art/raid/"

const FLOOR_A := Color("23232d")
const FLOOR_B := Color("272733")
const SEAM := Color("1a1a21")
const RIVET := Color("383845")
const WALL := Color("4a4f5c")
const WALL_LIGHT := Color("666c7c")
const WALL_DARK := Color("30333c")
const OUTLINE := Color("12141a")
const ARMOUR := Color("5f7f9a")
const ARMOUR_LIGHT := Color("86a6c0")
const VISOR := Color("7fe0ff")
const GUN := Color("2b2f36")
const GUN_LIGHT := Color("50565f")
const FLESH := Color("6b2f4f")
const FLESH_LIGHT := Color("8d4a6c")
const FLESH_DARK := Color("2a0f1e")
const CLAW := Color("c9b38a")
const EYE := Color("ffd23f")
const SHOT_CORE := Color("fff6c8")
const SHOT_RIFLE := Color("ffcc33")
const SHOT_REVOLVER := Color("ff8a1e")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_tiles(), "tiles.png")
	_save(_player(), "player.png")
	_save(_swarmer(), "swarmer.png")
	_save(_bullet(8, 4, SHOT_RIFLE), "bullet_rifle.png")
	_save(_bullet(14, 8, SHOT_REVOLVER), "bullet_revolver.png")
	print("placeholder art written to ", OUT)
	quit()


func _save(image: Image, file: String) -> void:
	image.save_png(OUT + file)


func _blank(w: int, h: int) -> Image:
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	return image


## Floor A, floor B and wall, 32x32 each, left to right.
func _tiles() -> Image:
	var image := _blank(96, 32)
	_floor(image, 0, FLOOR_A)
	_floor(image, 32, FLOOR_B)
	_wall(image, 64)
	return image


func _floor(image: Image, ox: int, base: Color) -> void:
	image.fill_rect(Rect2i(ox, 0, 32, 32), base)
	image.fill_rect(Rect2i(ox, 31, 32, 1), SEAM)
	image.fill_rect(Rect2i(ox + 31, 0, 1, 32), SEAM)
	image.fill_rect(Rect2i(ox + 15, 0, 1, 31), SEAM.lerp(base, 0.5))
	for p: Vector2i in [Vector2i(3, 3), Vector2i(27, 3), Vector2i(3, 27), Vector2i(27, 27)]:
		image.set_pixel(ox + p.x, p.y, RIVET)


func _wall(image: Image, ox: int) -> void:
	image.fill_rect(Rect2i(ox, 0, 32, 32), WALL)
	image.fill_rect(Rect2i(ox, 0, 32, 2), WALL_LIGHT)
	image.fill_rect(Rect2i(ox, 0, 2, 32), WALL_LIGHT)
	image.fill_rect(Rect2i(ox, 30, 32, 2), WALL_DARK)
	image.fill_rect(Rect2i(ox + 30, 0, 2, 32), WALL_DARK)
	image.fill_rect(Rect2i(ox + 8, 8, 16, 16), WALL_DARK)
	image.fill_rect(Rect2i(ox + 9, 9, 14, 14), WALL)


## Top-down marine facing +x: round armoured body, visor, gun to the right.
func _player() -> Image:
	var image := _blank(32, 32)
	_disc(image, Vector2(15.5, 15.5), 9.5, OUTLINE)
	_disc(image, Vector2(15.5, 15.5), 8.5, ARMOUR)
	_disc(image, Vector2(14.5, 13.5), 4.0, ARMOUR_LIGHT)
	image.fill_rect(Rect2i(18, 12, 3, 8), VISOR)
	image.fill_rect(Rect2i(20, 17, 11, 4), OUTLINE)
	image.fill_rect(Rect2i(20, 18, 10, 2), GUN)
	image.fill_rect(Rect2i(21, 18, 8, 1), GUN_LIGHT)
	return image


## Swarm creature facing +x, mirror-symmetric top to bottom.
func _swarmer() -> Image:
	var image := _blank(32, 32)
	_disc(image, Vector2(14.5, 15.5), 8.5, FLESH_DARK)
	_disc(image, Vector2(14.5, 15.5), 7.5, FLESH)
	_disc(image, Vector2(13.5, 15.5), 3.5, FLESH_LIGHT)
	for side: int in [-1, 1]:
		for i: int in 5:
			image.set_pixel(21 + i, 15 + side * (6 - i) + (1 if side > 0 else 0), CLAW)
		image.set_pixel(19, 15 + side * 3 + (1 if side > 0 else 0), EYE)
		for i: int in 3:
			image.set_pixel(7 - i, 15 + side * (5 + i) + (1 if side > 0 else 0), FLESH_DARK)
	return image


func _bullet(w: int, h: int, glow: Color) -> Image:
	var image := _blank(w, h)
	image.fill_rect(Rect2i(0, 0, w, h), glow)
	image.fill_rect(Rect2i(1, 1, w - 2, h - 2), SHOT_CORE)
	return image


func _disc(image: Image, center: Vector2, radius: float, colour: Color) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if Vector2(x, y).distance_to(center) <= radius:
				image.set_pixel(x, y, colour)
