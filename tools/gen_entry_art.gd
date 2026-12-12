extends SceneTree
## Draws the Stage 6 entry placeholders (status: placeholder in the manifest)
## into godot/assets/art/entry/: the player's ship, the enemy bullet, the
## power-up diamond (white, tinted per buff in game) and the wreck left in
## the hull wall. Deterministic: rerunning gives identical files.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_entry_art.gd

const OUT := "res://assets/art/entry/"
const OUTLINE := Color("12141a")
const HULL := Color("9fb4d0")
const HULL_LIGHT := Color("c9d6ea")
const HULL_DARK := Color("4a5a7a")
const COCKPIT := Color("7fe0ff")
const ENGINE := Color("ffcc33")
const ENGINE_CORE := Color("fff6c8")
const ENEMY_FIRE := Color("ff3df2") ## RaidPalette.ENEMY_FIRE (reserved).
const ENEMY_RIM := Color("5a0f4c")
const SCORCH := Color("2a2e38")
const METAL := Color("8a93a3")
const METAL_DARK := Color("4a505c")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_on_grid(_ship()).save_png(OUT + "ship.png")
	_bullet().save_png(OUT + "enemy_bullet.png")
	_power_up().save_png(OUT + "power_up.png")
	_on_grid(_wreck()).save_png(OUT + "wreck.png")
	print("entry art written to ", OUT)
	quit()


func _blank(w: int, h: int) -> Image:
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	return image


## Centres `art` on a canvas rounded up to whole 32px cells (CLAUDE.md, Pixel
## scale), so what is drawn at its centre stays put.
func _on_grid(art: Image) -> Image:
	var size := Vector2i(ceili(art.get_width() / 32.0), ceili(art.get_height() / 32.0)) * 32
	var image := _blank(size.x, size.y)
	image.blit_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), (size - art.get_size()) / 2)
	return image


## 24x32 (saved on 32x32), nose up: a dart hull with swept wings, a cockpit and two engines.
func _ship() -> Image:
	var image := _blank(24, 32)
	for y: int in 30:
		var half: int = clampi(y / 3, 1, 4)
		image.fill_rect(Rect2i(12 - half, y, half * 2, 1), HULL)
	for y: int in range(14, 26):
		var reach: int = (y - 12)
		image.fill_rect(Rect2i(maxi(12 - reach, 1), y, reach - 3, 2), HULL_DARK)
		image.fill_rect(Rect2i(15, y, mini(reach - 3, 8), 2), HULL_DARK)
	image.fill_rect(Rect2i(11, 2, 2, 26), HULL_LIGHT)
	image.fill_rect(Rect2i(10, 8, 4, 5), COCKPIT)
	for x: int in [7, 15]:
		image.fill_rect(Rect2i(x, 26, 2, 4), ENGINE)
		image.fill_rect(Rect2i(x, 29, 2, 2), ENGINE_CORE)
	_outline(image)
	return image


## 10x10: a hot magenta ball with a dark rim and a white core, readable on
## the starfield (enemy fire stays the raid's reserved magenta).
func _bullet() -> Image:
	var image := _blank(10, 10)
	var c := Vector2(4.5, 4.5)
	for y: int in 10:
		for x: int in 10:
			var d: float = Vector2(x, y).distance_to(c)
			if d <= 2.0:
				image.set_pixel(x, y, Color.WHITE)
			elif d <= 3.6:
				image.set_pixel(x, y, ENEMY_FIRE)
			elif d <= 4.8:
				image.set_pixel(x, y, ENEMY_RIM)
	return image


## 14x14: a diamond with a bright edge and a softer fill (tinted in game).
func _power_up() -> Image:
	var image := _blank(14, 14)
	for y: int in 14:
		for x: int in 14:
			var d: float = absf(x - 6.5) + absf(y - 6.5)
			if d <= 4.0:
				image.set_pixel(x, y, Color(1, 1, 1, 0.45))
			elif d <= 6.5:
				image.set_pixel(x, y, Color.WHITE)
	image.set_pixel(5, 5, Color.WHITE)
	image.set_pixel(6, 4, Color.WHITE)
	return image


## 64x40 (saved on 64x64): the ship crumpled nose-first into the wall, scorched, panels torn.
func _wreck() -> Image:
	var image := _blank(64, 40)
	for x: int in 56:
		var half: int = clampi(18 - absi(x - 30) / 3, 4, 16)
		image.fill_rect(Rect2i(x + 4, 20 - half, 1, half * 2), HULL if x % 9 != 4 else HULL_DARK)
	image.fill_rect(Rect2i(8, 16, 48, 3), HULL_LIGHT)
	for k: int in 9:
		var at := Vector2i(10 + k * 5, 12 + (k * 7) % 16)
		image.fill_rect(Rect2i(at, Vector2i(4, 3)), SCORCH)
	image.fill_rect(Rect2i(40, 20, 6, 4), METAL)
	image.fill_rect(Rect2i(20, 24, 8, 3), METAL_DARK)
	image.fill_rect(Rect2i(4, 18, 3, 4), ENGINE)
	_outline(image)
	return image


## A 1px dark outline round every opaque pixel, so sprites read on any floor.
func _outline(image: Image) -> void:
	var source: Image = image.duplicate()
	for y: int in image.get_height():
		for x: int in image.get_width():
			if source.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < image.get_width() and p.y < image.get_height():
					if source.get_pixel(p.x, p.y).a > 0.5:
						image.set_pixel(x, y, OUTLINE)
						break
