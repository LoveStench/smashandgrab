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
const SHOT_CORE := Color("fff6c8")
const SHOT_RIFLE := Color("ffcc33")
const SHOT_REVOLVER := Color("ff8a1e")
const ENEMY_FIRE := Color("ff3df2") ## RaidPalette.ENEMY_FIRE (reserved).
const ENEMY_FIRE_CORE := Color("ffffff")
const GAP_DEEP := Color("06070a")
const GAP_EDGE := Color("1a1c24")
const GAP_LIP := Color("5a6070")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_tiles(), "tiles.png")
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
## Swarm creature facing +x, mirror-symmetric top to bottom.
## Ranged creature facing +x: squat body, swollen spit sac at the mouth.
## Flyer facing +x, a manta ray seen from above: a rounded head with two
## cephalic lobes, wide wings whose tips sweep back and curl, a notched
## trailing edge, a whip tail; dark rim, pale spine, gill spots. Fleshy,
## not mechanical.
## Leading edge: x of the wing's front at `off` pixels from the spine.
## Trailing edge: notched in between the body and the swept-back tips.
## Heavy creature facing +x, 64x64: big hunched body, armour plates, fists.
## A creature atlas: its looks-only variants left to right, same silhouette
## in each (base, plated cyborg crew, blistered experiment).
## True for an opaque pixel whose four neighbours are opaque too, and that is
## not an eye: variants only recolour inside the outline.
## Cyborg crew: banded metal plates riveted over the rear half of the body.
## Bio experiment: pale blisters scattered over the body.
## Bloater facing +x: a swollen sac of a body on stubby legs, veined, with
## pale pustules; fat enough to read as "do not let it touch you".
## Lasso facing +x: a lean body with a coiled tendril arm held at the mouth.
## Howler facing +x: a gaunt pale body behind a huge open jaw ringed with teeth.
## Nest, 64x64: a fleshy mound with dark spawning holes and egg sacs.
## The follower (Draft 59), 64x64, facing +x: a long pale body with no eyes,
## arms that reach too far, and a seam of light down the middle.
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
