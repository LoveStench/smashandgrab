extends SceneTree
## Generates the Stage 1 and 2a placeholder sprites (status: placeholder in the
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
const ENEMY_FIRE := Color("ff3df2") ## RaidPalette.ENEMY_FIRE (reserved).
const ENEMY_FIRE_CORE := Color("ffffff")
const GAP_DEEP := Color("06070a")
const GAP_EDGE := Color("1a1c24")
const GAP_LIP := Color("5a6070")
const SPITTER := Color("5d6a2c")
const SPITTER_LIGHT := Color("8a9a44")
const SPITTER_DARK := Color("232a0e")
const SAC := Color("c25bb8")
const DRIFTER := Color("4a5a7a")
const DRIFTER_LIGHT := Color("7488b0")
const DRIFTER_DARK := Color("182030")
const MEMBRANE := Color("9aa8c8", 0.75)
const BRUTE := Color("6a3a2a")
const BRUTE_LIGHT := Color("94583f")
const BRUTE_DARK := Color("2a120a")
const PLATE := Color("8a8f9a")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_tiles(), "tiles.png")
	_save(_player(), "player.png")
	_save(_swarmer(), "swarmer.png")
	_save(_spitter(), "spitter.png")
	_save(_drifter(), "drifter.png")
	_save(_brute(), "brute.png")
	_save(_enemy_shot(), "enemy_shot.png")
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


## Floor A, floor B, wall and gap (hull tear), 32x32 each, left to right.
func _tiles() -> Image:
	var image := _blank(128, 32)
	_floor(image, 0, FLOOR_A)
	_floor(image, 32, FLOOR_B)
	_wall(image, 64)
	_gap(image, 96)
	return image


## A drop into the dark: black pit with a lit lip and broken-edge flecks.
func _gap(image: Image, ox: int) -> void:
	image.fill_rect(Rect2i(ox, 0, 32, 32), GAP_EDGE)
	image.fill_rect(Rect2i(ox + 3, 3, 26, 26), GAP_DEEP)
	for i: int in 8:
		image.set_pixel(ox + 2 + i * 4, 1 + (i % 2), GAP_LIP)
		image.set_pixel(ox + 1 + (i % 2), 2 + i * 4, GAP_LIP)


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


## Ranged creature facing +x: squat body, swollen spit sac at the mouth.
func _spitter() -> Image:
	var image := _blank(32, 32)
	_disc(image, Vector2(13.5, 15.5), 9.5, SPITTER_DARK)
	_disc(image, Vector2(13.5, 15.5), 8.5, SPITTER)
	_disc(image, Vector2(11.5, 15.5), 4.0, SPITTER_LIGHT)
	_disc(image, Vector2(22.5, 15.5), 4.5, SPITTER_DARK)
	_disc(image, Vector2(22.5, 15.5), 3.5, SAC)
	for side: int in [-1, 1]:
		image.set_pixel(18, 15 + side * 5 + (1 if side > 0 else 0), EYE)
		for i: int in 4:
			image.set_pixel(8 - i, 15 + side * (7 + i / 2) + (1 if side > 0 else 0), SPITTER_DARK)
	return image


## Flyer facing +x, a manta ray seen from above: a rounded head with two
## cephalic lobes, wide wings whose tips sweep back and curl, a notched
## trailing edge, a whip tail; dark rim, pale spine, gill spots. Fleshy,
## not mechanical.
func _drifter() -> Image:
	var image := _blank(32, 32)
	for y: int in 32:
		var off: float = absf(y - 15.5)
		if off > 14.0:
			continue
		var front: float = _manta_front(off)
		var rear: float = _manta_rear(off)
		for x: int in 32:
			if x < rear or x > front:
				continue
			var edge: bool = x < rear + 1.0 or x > front - 1.2 or off > 13.0
			var shade: float = clampf(1.0 - off / 9.0, 0.0, 1.0)
			image.set_pixel(x, y, DRIFTER_DARK if edge else DRIFTER.lerp(DRIFTER_LIGHT, shade * 0.8))
	for side: int in [-1, 1]:
		var row: int = 15 + side * 3 + (1 if side > 0 else 0)
		image.fill_rect(Rect2i(24, row, 4, 1), DRIFTER_DARK)
		image.set_pixel(27, row - side, DRIFTER_DARK)
		image.set_pixel(22, 15 + side * 2 + (1 if side > 0 else 0), EYE)
		for k: int in 3:
			image.set_pixel(17 - k * 2, 15 + side * 2 + (1 if side > 0 else 0), DRIFTER_DARK)
	image.fill_rect(Rect2i(0, 15, 7, 2), DRIFTER_DARK)
	return image


## Leading edge: x of the wing's front at `off` pixels from the spine.
func _manta_front(off: float) -> float:
	return lerpf(25.0, 5.0, pow(off / 14.0, 2.0))


## Trailing edge: notched in between the body and the swept-back tips.
func _manta_rear(off: float) -> float:
	return 8.0 + 3.0 * sin(PI * off / 14.0) - off * 0.25


## Heavy creature facing +x, 64x64: big hunched body, armour plates, fists.
func _brute() -> Image:
	var image := _blank(64, 64)
	for side: int in [-1, 1]:
		_disc(image, Vector2(40.5, 31.5 + side * 15.0), 7.5, BRUTE_DARK)
		_disc(image, Vector2(40.5, 31.5 + side * 15.0), 6.5, BRUTE_LIGHT)
	_disc(image, Vector2(28.5, 31.5), 19.5, BRUTE_DARK)
	_disc(image, Vector2(28.5, 31.5), 18.5, BRUTE)
	_disc(image, Vector2(24.5, 31.5), 9.0, BRUTE_LIGHT)
	for k: int in 3:
		image.fill_rect(Rect2i(14 + k * 8, 20, 5, 24), PLATE)
		image.fill_rect(Rect2i(14 + k * 8, 20, 5, 1), OUTLINE)
	for side: int in [-1, 1]:
		image.set_pixel(44, 31 + side * 4 + (1 if side > 0 else 0), EYE)
		image.set_pixel(45, 31 + side * 4 + (1 if side > 0 else 0), EYE)
	return image


## Enemy shot, 12x12 (scaled to each shot's radius): reserved magenta glow
## round a white core.
func _enemy_shot() -> Image:
	var image := _blank(12, 12)
	_disc(image, Vector2(5.5, 5.5), 5.6, ENEMY_FIRE)
	_disc(image, Vector2(5.5, 5.5), 2.6, ENEMY_FIRE_CORE)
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
