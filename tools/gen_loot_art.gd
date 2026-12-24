extends SceneTree
## Generates the Stage 3 loot placeholder art (status: placeholder in the
## manifest): the 16px loot icon atlas (frame order = LootIcons.NAMES), the
## rarity frame and beam (white, tinted per rarity in game), crates, lockers,
## the vending machine body and container debris. Made in-house because loot
## must read consistently (CLAUDE.md, Art and audio). Deterministic.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_loot_art.gd

const OUT := "res://assets/art/loot/"
const S := 16
const OUTLINE := Color("12141a")
const STEEL := Color("8a93a3")
const STEEL_DARK := Color("4a505c")
const BRASS := Color("c9a24a")
const OLIVE := Color("4f5a2e")
const OLIVE_LIGHT := Color("707f42")
const GLASS := Color("d8e4e8")
const GREEN := Color("8fd14f")
const AMBER := Color("c08040")
const RUST := Color("9a4f2a")
const RUST_LIGHT := Color("cf7a3e")
const HEART := Color("3a2440")
const FLESH := Color("b0607a")
const FLESH_DARK := Color("5a2438")
const SAC := Color("d8c060")
const GOLD := Color("e0b840")
const PEARL := Color("f2eee4")
const PAPER := Color("3d5fa8")
const INK := Color("dfe8ff")
const IVORY := Color("e8e2c8")
const IVORY_DARK := Color("8a8268")
const WOOD := Color("6d583a")
const WOOD_DARK := Color("3e3120")
const LOCKER := Color("50606e")
const LOCKER_LIGHT := Color("6e8292")
const MACHINE := Color("2a2e38")
const MACHINE_LIGHT := Color("444a58")
const SCREEN := Color("dfe6ea")
const RECORDER := Color("e07030")
const RECORDER_DARK := Color("8a3e18")


## Paints the Draft 53 guns and gear (token_art.gd).
var _tokens: RefCounted


func _init() -> void:
	var folder: String = (get_script() as Script).resource_path.get_base_dir()
	_tokens = load(folder.path_join("token_art.gd")).new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_icons(), "loot_icons.png")
	_save(_frame(), "loot_frame.png")
	_save(_beam(), "loot_beam.png")
	_save(_crate(), "crate.png")
	_save(_locker(), "locker.png")
	_save(_machine(), "vending_machine.png")
	print("loot art written to ", OUT)
	quit()


func _save(image: Image, file: String) -> void:
	image.save_png(ProjectSettings.globalize_path(OUT + file))


func _icons() -> Image:
	var atlas := Image.create(S * LootIcons.NAMES.size(), S, false, Image.FORMAT_RGBA8)
	var painters: Dictionary = _painters()
	for k: int in LootIcons.NAMES.size():
		var icon := Image.create(S, S, false, Image.FORMAT_RGBA8)
		var id: String = LootIcons.NAMES[k]
		if painters.has(id):
			(painters[id] as Callable).call(icon)
		else:
			icon = _token_icon(id)
		_outline(icon)
		atlas.blit_rect(icon, Rect2i(0, 0, S, S), Vector2i(k * S, 0))
	return atlas


## A gun's or a piece of gear's icon, from the pictures in gun_art.json.
func _token_icon(id: String) -> Image:
	if _tokens.guns.has(id):
		return _tokens.icon(_tokens.gun(id), S)
	if _tokens.mods.has(id):
		return _tokens.mod(id)
	var tier: int = Rarity.index(id.get_slice("_", id.get_slice_count("_") - 1))
	var type: String = id.trim_suffix("_" + Rarity.NAMES[tier])
	return _tokens.icon(_tokens.gear_piece(type, tier, Rarity.color(tier)), S)


func _painters() -> Dictionary:
	return {
		"bits": _paint_bits,
		"revolver": _paint_revolver,
		"stim": _paint_stim,
		"grenade": _paint_grenade,
		"scrap_plating": _paint_scrap_plating,
		"servo_motor": _paint_servo_motor,
		"gyro_core": _paint_gyro_core,
		"reagent_vial": _paint_reagent_vial,
		"catalyst_ampoule": _paint_catalyst_ampoule,
		"volatile_isotope": _paint_volatile_isotope,
		"tissue_sample": _paint_tissue_sample,
		"glandular_sac": _paint_glandular_sac,
		"neural_cluster": _paint_neural_cluster,
		"gold_filament": _paint_gold_filament,
		"reliquary_shard": _paint_reliquary_shard,
		"star_pearl": _paint_star_pearl,
		"rifle": _paint_rifle,
		"smg": _paint_smg,
		"shotgun": _paint_shotgun,
		"blueprint": _paint_blueprint,
		"flight_recorder": _paint_flight_recorder,
		"rpg": _paint_rpg,
		"part_rust": _paint_part_rust,
		"part_glass": _paint_part_glass,
		"part_meat": _paint_part_meat,
		"black_heart": _paint_black_heart,
	}


## A small pile of three outlined chips (no rarity frame, so bits never read as items).
func _paint_bits(i: Image) -> void:
	for at: Vector2 in [Vector2(5.5, 9.5), Vector2(10.5, 9.5), Vector2(8, 5.5)]:
		_disc(i, at, 3.5, OUTLINE)
		_disc(i, at, 2.5, IVORY)
		_rect(i, int(at.x) - 1, int(at.y) - 1, 1, 2, IVORY_DARK)


## Last Resort: a short fat revolver, its grip taped up.
func _paint_revolver(i: Image) -> void:
	_rect(i, 2, 5, 9, 3, STEEL)
	_rect(i, 2, 7, 9, 1, STEEL_DARK)
	_rect(i, 8, 5, 4, 5, STEEL_DARK)
	_rect(i, 9, 6, 2, 3, STEEL)
	_rect(i, 11, 9, 3, 5, WOOD)
	_rect(i, 11, 11, 3, 1, IVORY_DARK)


func _paint_stim(i: Image) -> void:
	_rect(i, 3, 7, 9, 3, GLASS)
	_rect(i, 4, 8, 6, 1, GREEN)
	_rect(i, 12, 8, 3, 1, STEEL)
	_rect(i, 1, 6, 2, 5, STEEL_DARK)


func _paint_grenade(i: Image) -> void:
	_disc(i, Vector2(8, 9), 4.5, OLIVE)
	_rect(i, 7, 3, 3, 2, STEEL)
	_rect(i, 10, 2, 2, 2, STEEL_DARK)


func _paint_scrap_plating(i: Image) -> void:
	_rect(i, 3, 4, 10, 8, STEEL)
	_rect(i, 9, 9, 4, 3, STEEL_DARK)
	_dot(i, 5, 6, STEEL_DARK)
	_dot(i, 10, 6, STEEL_DARK)


func _paint_servo_motor(i: Image) -> void:
	_rect(i, 3, 5, 8, 7, STEEL_DARK)
	_disc(i, Vector2(11.5, 8.5), 3.0, STEEL)
	_dot(i, 11, 8, OUTLINE)


func _paint_gyro_core(i: Image) -> void:
	_ring(i, Vector2(8, 8), 5.5, STEEL)
	_ring(i, Vector2(8, 8), 3.0, BRASS)
	_dot(i, 7, 7, GLASS)


func _paint_reagent_vial(i: Image) -> void:
	_rect(i, 6, 3, 4, 10, GLASS)
	_rect(i, 6, 8, 4, 5, GREEN)
	_rect(i, 5, 2, 6, 2, STEEL)


func _paint_catalyst_ampoule(i: Image) -> void:
	_disc(i, Vector2(8, 10), 3.5, AMBER)
	_rect(i, 7, 3, 2, 5, GLASS)


func _paint_volatile_isotope(i: Image) -> void:
	_rect(i, 5, 3, 6, 10, STEEL_DARK)
	_rect(i, 6, 5, 4, 6, GREEN)
	_rect(i, 5, 7, 6, 1, OLIVE)


func _paint_tissue_sample(i: Image) -> void:
	_disc(i, Vector2(8, 9), 5.0, GLASS)
	_disc(i, Vector2(8, 9), 2.5, FLESH)


func _paint_glandular_sac(i: Image) -> void:
	_disc(i, Vector2(8, 9), 4.5, SAC)
	_dot(i, 6, 7, PEARL)
	_rect(i, 9, 3, 2, 3, FLESH_DARK)


func _paint_neural_cluster(i: Image) -> void:
	_disc(i, Vector2(6, 8), 3.0, FLESH)
	_disc(i, Vector2(10, 8), 3.0, FLESH)
	_dot(i, 8, 8, FLESH_DARK)
	_dot(i, 6, 7, PEARL)


func _paint_gold_filament(i: Image) -> void:
	_ring(i, Vector2(8, 8), 4.5, GOLD)
	_ring(i, Vector2(8, 8), 2.0, GOLD)


func _paint_reliquary_shard(i: Image) -> void:
	_diamond(i, Vector2(8, 8), 5, PEARL)
	_diamond(i, Vector2(8, 8), 2, GOLD)


func _paint_star_pearl(i: Image) -> void:
	_disc(i, Vector2(8, 8), 4.0, PEARL)
	_dot(i, 6, 6, Color.WHITE)
	_dot(i, 13, 3, Color.WHITE)


## Monster parts (Draft 59): a rusted hand, a glass eye, a jaw.
func _paint_part_rust(i: Image) -> void:
	for k: int in 4:
		_rect(i, 4 + k * 2, 3 + absi(k - 1), 1, 6, RUST_LIGHT)
	_rect(i, 4, 8, 8, 5, RUST)
	_rect(i, 12, 8, 1, 3, RUST_LIGHT)
	_rect(i, 5, 13, 5, 1, STEEL_DARK)
	_dot(i, 6, 10, RUST_LIGHT)
	_dot(i, 9, 11, STEEL_DARK)


func _paint_part_glass(i: Image) -> void:
	_disc(i, Vector2(8, 8), 5.5, GLASS)
	_disc(i, Vector2(9, 8), 3.0, Color("3f8fb8"))
	_disc(i, Vector2(9, 8), 1.3, OUTLINE)
	_dot(i, 6, 5, Color.WHITE)
	_dot(i, 7, 5, Color.WHITE)


func _paint_part_meat(i: Image) -> void:
	_rect(i, 3, 5, 10, 3, FLESH)
	_rect(i, 3, 10, 10, 3, FLESH)
	_rect(i, 3, 5, 2, 8, FLESH_DARK)
	for k: int in 4:
		_dot(i, 6 + k * 2, 8, IVORY)
		_dot(i, 5 + k * 2, 9, IVORY)
	_rect(i, 6, 11, 6, 1, FLESH_DARK)


func _paint_black_heart(i: Image) -> void:
	_disc(i, Vector2(5.5, 6), 3.4, HEART)
	_disc(i, Vector2(10.5, 6), 3.4, HEART)
	for k: int in 6:
		_rect(i, 2 + k, 7 + k, 12 - k * 2, 1, HEART)
	_rect(i, 7, 2, 2, 2, FLESH_DARK)
	_rect(i, 4, 5, 2, 1, Color("8a2f55"))
	_dot(i, 8, 9, Color("c0203a"))


func _paint_rifle(i: Image) -> void:
	_rect(i, 1, 7, 14, 2, STEEL_DARK)
	_rect(i, 3, 9, 3, 3, WOOD)
	_rect(i, 8, 9, 2, 2, STEEL_DARK)


func _paint_smg(i: Image) -> void:
	_rect(i, 3, 6, 10, 3, STEEL_DARK)
	_rect(i, 7, 9, 2, 5, STEEL)
	_rect(i, 4, 9, 2, 3, STEEL_DARK)


func _paint_shotgun(i: Image) -> void:
	_rect(i, 1, 6, 14, 2, STEEL)
	_rect(i, 1, 8, 9, 1, STEEL_DARK)
	_rect(i, 9, 8, 5, 3, WOOD)


## A shoulder tube with a rocket head poking out and a grip underneath.
func _paint_rpg(i: Image) -> void:
	_rect(i, 1, 6, 11, 3, OLIVE)
	_rect(i, 1, 6, 11, 1, OLIVE_LIGHT)
	_rect(i, 12, 5, 3, 5, STEEL_DARK)
	_rect(i, 13, 6, 2, 3, STEEL)
	_rect(i, 5, 9, 2, 3, STEEL_DARK)
	_rect(i, 8, 9, 2, 2, STEEL_DARK)


func _paint_blueprint(i: Image) -> void:
	_rect(i, 2, 3, 12, 10, PAPER)
	_rect(i, 4, 5, 8, 1, INK)
	_rect(i, 4, 8, 5, 1, INK)
	_rect(i, 10, 8, 2, 3, INK)


## A story quest item: an orange black box with reflective stripes and a handle.
func _paint_flight_recorder(i: Image) -> void:
	_rect(i, 3, 5, 10, 9, RECORDER)
	_rect(i, 3, 12, 10, 2, RECORDER_DARK)
	_rect(i, 5, 7, 6, 1, IVORY)
	_rect(i, 5, 9, 6, 1, IVORY)
	_rect(i, 6, 2, 4, 1, STEEL)
	_rect(i, 5, 3, 1, 2, STEEL)
	_rect(i, 10, 3, 1, 2, STEEL)


## One 20px frame per ItemLook.Shape, white (tinted by rarity in game) with a
## dark fill: diamond part, wide clipped weapon, shield gear, round implant,
## folded ruled page blueprint, six-sided story item, the solid white plate of a
## supply (never tinted) and a mod's square with a tab on each side.
const FOLD := 6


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


func _disc(image: Image, center: Vector2, radius: float, colour: Color) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if Vector2(x + 0.5, y + 0.5).distance_to(center) <= radius:
				image.set_pixel(x, y, colour)


func _ring(image: Image, center: Vector2, radius: float, colour: Color) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(center)
			if d <= radius and d > radius - 1.4:
				image.set_pixel(x, y, colour)


func _diamond(image: Image, center: Vector2, radius: int, colour: Color) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if absf(x + 0.5 - center.x) + absf(y + 0.5 - center.y) <= radius:
				image.set_pixel(x, y, colour)
