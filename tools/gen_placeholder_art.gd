extends SceneTree
## Generates the Stage 1 and 2 placeholder sprites (status: placeholder in the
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
const PLATE_DARK := Color("4a4f5a")
const BLISTER := Color("d8cf8c")
const BLISTER_LIGHT := Color("fff6c0")
const BLOATER := Color("8a9a5b")
const BLOATER_LIGHT := Color("b5c27a")
const BLOATER_DARK := Color("2f3a1a")
const VEIN := Color("6b2f4f")
const LASSO := Color("5a3a6a")
const LASSO_LIGHT := Color("7d5a92")
const LASSO_DARK := Color("22142a")
const TENDRIL := Color("a0407a")
const HOWLER := Color("8f8a80")
const HOWLER_LIGHT := Color("b9b3a6")
const HOWLER_DARK := Color("2d2a26")
const MOUTH := Color("1a0a0a")
const FOLLOWER := Color("b9b3c4")
const FOLLOWER_LIGHT := Color("e6e1ee")
const FOLLOWER_DARK := Color("37303f")
const TOOTH := Color("e8e2d0")
const NEST := Color("5e2440")
const NEST_LIGHT := Color("844068")
const NEST_DARK := Color("1e0814")
const VARIANTS := 3


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_tiles(), "tiles.png")
	_save(_player(), "player.png")
	_save(_atlas(_swarmer()), "swarmer.png")
	_save(_atlas(_spitter()), "spitter.png")
	_save(_atlas(_drifter()), "drifter.png")
	_save(_atlas(_brute()), "brute.png")
	_save(_atlas(_bloater()), "bloater.png")
	_save(_atlas(_lasso()), "lasso.png")
	_save(_atlas(_howler()), "howler.png")
	_save(_atlas(_nest()), "nest.png")
	_save(_atlas(_follower()), "follower.png")
	_save(_enemy_shot(), "enemy_shot.png")
	_save(_bullet(8, 4, SHOT_RIFLE), "bullet_rifle.png")
	_save(_bullet(14, 8, SHOT_REVOLVER), "bullet_revolver.png")
	_save(_rocket(), "bullet_rocket.png")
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
			image.set_pixel(
				x,
				y,
				DRIFTER_DARK if edge else DRIFTER.lerp(DRIFTER_LIGHT, shade * 0.8),
			)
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


## A creature atlas: its looks-only variants left to right, same silhouette
## in each (base, plated cyborg crew, blistered experiment).
func _atlas(base: Image) -> Image:
	var size: int = base.get_width()
	var atlas := _blank(size * VARIANTS, size)
	atlas.blit_rect(base, Rect2i(0, 0, size, size), Vector2i(0, 0))
	atlas.blit_rect(_plated(base), Rect2i(0, 0, size, size), Vector2i(size, 0))
	atlas.blit_rect(_blistered(base), Rect2i(0, 0, size, size), Vector2i(size * 2, 0))
	return atlas


## True for an opaque pixel whose four neighbours are opaque too, and that is
## not an eye: variants only recolour inside the outline.
func _inside(image: Image, x: int, y: int) -> bool:
	for p: Vector2i in [
		Vector2i(x, y),
		Vector2i(x + 1, y),
		Vector2i(x - 1, y),
		Vector2i(x, y + 1),
		Vector2i(x, y - 1),
	]:
		if p.x < 0 or p.y < 0 or p.x >= image.get_width() or p.y >= image.get_height():
			return false
		if image.get_pixelv(p).a < 0.5:
			return false
	return image.get_pixel(x, y) != EYE


## Cyborg crew: banded metal plates riveted over the rear half of the body.
func _plated(base: Image) -> Image:
	var image: Image = base.duplicate()
	var size: int = base.get_width()
	var band: int = maxi(size / 8, 3)
	for y: int in size:
		for x: int in size / 2:
			if not _inside(base, x, y):
				continue
			var seam: bool = x % band == 0
			image.set_pixel(x, y, PLATE_DARK if seam else PLATE.lerp(base.get_pixel(x, y), 0.35))
	for y: int in range(band, size, band * 2):
		for x: int in range(band + 1, size / 2, band):
			if _inside(base, x, y):
				image.set_pixel(x, y, OUTLINE)
	return image


## Bio experiment: pale blisters scattered over the body.
func _blistered(base: Image) -> Image:
	var image: Image = base.duplicate()
	var size: int = base.get_width()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + size
	var placed: int = 0
	var tries: int = 0
	while placed < size / 5 and tries < 400:
		tries += 1
		var x: int = rng.randi_range(1, size - 3)
		var y: int = rng.randi_range(1, size - 3)
		if _inside(base, x, y) and _inside(base, x + 1, y + 1):
			image.fill_rect(Rect2i(x, y, 2, 2), BLISTER)
			image.set_pixel(x, y, BLISTER_LIGHT)
			placed += 1
	return image


## Bloater facing +x: a swollen sac of a body on stubby legs, veined, with
## pale pustules; fat enough to read as "do not let it touch you".
func _bloater() -> Image:
	var image := _blank(32, 32)
	for side: int in [-1, 1]:
		for k: int in 2:
			image.fill_rect(
				Rect2i(18 + k * 5, 15 + side * 12 + (1 if side > 0 else -1), 3, 2),
				BLOATER_DARK,
			)
	_disc(image, Vector2(15.5, 15.5), 13.0, BLOATER_DARK)
	_disc(image, Vector2(15.5, 15.5), 12.0, BLOATER)
	_disc(image, Vector2(13.5, 14.5), 6.5, BLOATER_LIGHT)
	for k: int in 5:
		var angle: float = k * TAU / 5.0 + 0.4
		for r: int in range(4, 11):
			image.set_pixelv(
				Vector2i(Vector2(15.5, 15.5) + Vector2.from_angle(angle + r * 0.08) * r),
				VEIN,
			)
	for side: int in [-1, 1]:
		image.set_pixel(25, 15 + side * 2 + (1 if side > 0 else 0), EYE)
	return image


## Lasso facing +x: a lean body with a coiled tendril arm held at the mouth.
func _lasso() -> Image:
	var image := _blank(32, 32)
	for y: int in 32:
		for x: int in 32:
			var d: float = Vector2((x - 13.5) / 9.0, (y - 15.5) / 6.5).length()
			if d <= 1.0:
				image.set_pixel(x, y, LASSO_DARK if d > 0.85 else LASSO.lerp(LASSO_LIGHT, 1.0 - d))
	for k: int in 18:
		var angle: float = k * TAU / 18.0
		var r: float = 4.5 - k * 0.12
		image.set_pixelv(Vector2i(Vector2(25.0, 15.5) + Vector2.from_angle(angle) * r), TENDRIL)
	image.fill_rect(Rect2i(21, 15, 2, 2), TENDRIL)
	for side: int in [-1, 1]:
		image.set_pixel(19, 15 + side * 3 + (1 if side > 0 else 0), EYE)
		for i: int in 3:
			image.set_pixel(6 - i, 15 + side * (4 + i) + (1 if side > 0 else 0), LASSO_DARK)
	return image


## Howler facing +x: a gaunt pale body behind a huge open jaw ringed with teeth.
func _howler() -> Image:
	var image := _blank(32, 32)
	_disc(image, Vector2(12.5, 15.5), 8.5, HOWLER_DARK)
	_disc(image, Vector2(12.5, 15.5), 7.5, HOWLER)
	_disc(image, Vector2(10.5, 15.5), 3.5, HOWLER_LIGHT)
	_disc(image, Vector2(21.5, 15.5), 6.5, HOWLER_DARK)
	_disc(image, Vector2(22.0, 15.5), 5.0, MOUTH)
	for k: int in 8:
		var at: Vector2 = Vector2(22.0, 15.5) + Vector2.from_angle(k * TAU / 8.0) * 5.0
		image.set_pixelv(Vector2i(at), TOOTH)
	for side: int in [-1, 1]:
		image.set_pixel(15, 15 + side * 5 + (1 if side > 0 else 0), EYE)
	return image


## Nest, 64x64: a fleshy mound with dark spawning holes and egg sacs.
func _nest() -> Image:
	var image := _blank(64, 64)
	var centre := Vector2(31.5, 31.5)
	for y: int in 64:
		for x: int in 64:
			var offset: Vector2 = Vector2(x, y) - centre
			var wobble: float = 26.0 + 2.5 * sin(offset.angle() * 5.0) + 1.5 * sin(
				offset.angle() * 3.0 + 1.0
			)
			var d: float = offset.length()
			if d <= wobble:
				var edge: bool = d > wobble - 1.5
				image.set_pixel(
					x,
					y,
					NEST_DARK if edge else NEST.lerp(NEST_LIGHT, clampf(1.0 - d / wobble, 0.0, 1.0)),
				)
	for hole: Vector2 in [Vector2(22, 24), Vector2(40, 22), Vector2(36, 41), Vector2(20, 40)]:
		_disc(image, hole, 4.5, NEST_DARK)
		_disc(image, hole, 3.0, MOUTH)
	for sac: Vector2 in [Vector2(31, 31), Vector2(28, 34), Vector2(34, 33)]:
		_disc(image, sac, 2.5, BLISTER)
		image.set_pixelv(Vector2i(sac) - Vector2i(1, 1), BLISTER_LIGHT)
	return image


## The follower (Draft 59), 64x64, facing +x: a long pale body with no eyes,
## arms that reach too far, and a seam of light down the middle.
func _follower() -> Image:
	var image := _blank(64, 64)
	for side: int in [-1, 1]:
		for k: int in 9:
			var arm := Vector2(26.0 + k * 3.6, 31.5 + side * (15.0 - absf(k - 3.0) * 1.1))
			_disc(image, arm, 4.2 - k * 0.22, FOLLOWER_DARK)
			_disc(image, arm, 3.2 - k * 0.22, FOLLOWER)
	_disc(image, Vector2(24.5, 31.5), 17.0, FOLLOWER_DARK)
	_disc(image, Vector2(24.5, 31.5), 15.5, FOLLOWER)
	_disc(image, Vector2(20.5, 31.5), 9.0, FOLLOWER_LIGHT)
	_disc(image, Vector2(39.5, 31.5), 8.0, FOLLOWER_DARK)
	_disc(image, Vector2(39.5, 31.5), 6.8, FOLLOWER_LIGHT)
	for k: int in 4:
		image.fill_rect(Rect2i(13 + k * 5, 24, 1, 16), FOLLOWER_DARK)
	image.fill_rect(Rect2i(12, 31, 32, 2), ENEMY_FIRE)
	image.fill_rect(Rect2i(16, 31, 24, 1), ENEMY_FIRE_CORE)
	return image


## Enemy shot, 12x12 (scaled to each shot's radius): reserved magenta glow
## round a white core.
func _enemy_shot() -> Image:
	var image := _blank(12, 12)
	_disc(image, Vector2(5.5, 5.5), 5.6, ENEMY_FIRE)
	_disc(image, Vector2(5.5, 5.5), 2.6, ENEMY_FIRE_CORE)
	return image


## The RPG rocket, 16x6, nose pointing +x: a flame tail (player-fire
## yellow and white), a steel body and a dark nose. Drawn rotated to its flight.
func _rocket() -> Image:
	var image := _blank(16, 6)
	image.fill_rect(Rect2i(0, 1, 4, 4), SHOT_RIFLE)
	image.fill_rect(Rect2i(1, 2, 3, 2), SHOT_CORE)
	image.fill_rect(Rect2i(4, 1, 9, 4), Color("8a93a3"))
	image.fill_rect(Rect2i(4, 1, 9, 1), Color("c4cad4"))
	image.fill_rect(Rect2i(5, 0, 2, 6), Color("4a505c"))
	image.fill_rect(Rect2i(13, 1, 3, 4), Color("2a2e38"))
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
