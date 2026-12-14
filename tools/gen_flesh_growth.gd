extends SceneTree
## Generates the Flesh growth overlay (status: placeholder in the manifest,
## art bible art_tiles_flesh_growth): the creature growing over the hulk's
## steel, drawn over floors and wall faces in Flesh rooms and thinning out
## across a blend (HulkTilesDef growth_*). Row 0: eight floor patches
## (blobs with a dark rim and a lit top-left, veins, yellow pustules);
## row 1: four wall-face drips hanging from the trim. Transparent elsewhere.
## Deterministic. Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_flesh_growth.gd

const OUT := "res://assets/art/tiles/flesh/growth.png"
const T := 32
const DARK := Color("3a0c1a")
const MID := Color("7a2232")
const LIGHT := Color("b85058")
const VEIN := Color("5a1430")
const PUS := Color("e8c040")
const PUS_LIGHT := Color("fff4c0")

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 4747
	var image := Image.create(T * 8, T * 2, false, Image.FORMAT_RGBA8)
	for k: int in 8:
		_floor_patch(image, Vector2i(k * T, 0), 1 + k % 3)
	for k: int in 4:
		_drips(image, Vector2i(k * T, T), 2 + k)
	image.save_png(ProjectSettings.globalize_path(OUT))
	print("flesh growth written to ", OUT)
	quit()


func _floor_patch(image: Image, at: Vector2i, blobs: int) -> void:
	for b: int in blobs:
		var centre := Vector2(at) + Vector2(_rng.randf_range(8, 24), _rng.randf_range(8, 24))
		_blob(image, at, centre, Vector2(_rng.randf_range(4, 10), _rng.randf_range(3, 7)))
	_vein(image, at, Vector2(at) + Vector2(_rng.randf_range(4, 28), _rng.randf_range(4, 28)))
	if _rng.randf() < 0.6:
		var p: Vector2i = at + Vector2i(_rng.randi_range(5, 25), _rng.randi_range(5, 25))
		_rect(image, at, p, Vector2i(3, 3), DARK)
		_rect(image, at, p, Vector2i(2, 2), PUS)
		_rect(image, at, p, Vector2i(1, 1), PUS_LIGHT)


func _blob(image: Image, at: Vector2i, centre: Vector2, radii: Vector2) -> void:
	for y: int in range(int(centre.y - radii.y) - 1, int(centre.y + radii.y) + 2):
		for x: int in range(int(centre.x - radii.x) - 1, int(centre.x + radii.x) + 2):
			var d: float = pow((x - centre.x) / radii.x, 2) + pow((y - centre.y) / radii.y, 2)
			if d > 1.25:
				continue
			var colour: Color = DARK if d > 0.85 else MID
			if d < 0.35 and x < centre.x and y < centre.y and (x + y) % 2 == 0:
				colour = LIGHT
			_dot(image, at, Vector2i(x, y), colour)


func _vein(image: Image, at: Vector2i, start: Vector2) -> void:
	var p: Vector2 = start
	var angle: float = _rng.randf() * TAU
	for k: int in _rng.randi_range(12, 30):
		angle += _rng.randf_range(-0.45, 0.45)
		p += Vector2.from_angle(angle)
		_dot(image, at, Vector2i(p.round()), VEIN)


func _drips(image: Image, at: Vector2i, count: int) -> void:
	for k: int in count:
		var x: int = at.x + _rng.randi_range(2, 28)
		var length: int = _rng.randi_range(4, 16)
		var wide: int = 2 if _rng.randf() < 0.4 else 1
		_rect(image, at, Vector2i(x, at.y + 2), Vector2i(wide, length), MID)
		_rect(image, at, Vector2i(x + wide, at.y + 2), Vector2i(1, length), DARK)
		_rect(image, at, Vector2i(x - 1 + wide / 2, at.y + 2 + length), Vector2i(2, 2), MID)
		_rect(image, at, Vector2i(x, at.y + 2), Vector2i(1, mini(3, length)), LIGHT)


func _rect(image: Image, at: Vector2i, pos: Vector2i, size: Vector2i, colour: Color) -> void:
	for y: int in size.y:
		for x: int in size.x:
			_dot(image, at, pos + Vector2i(x, y), colour)


## Sets a pixel, clipped to the tile at `at`.
func _dot(image: Image, at: Vector2i, p: Vector2i, colour: Color) -> void:
	if p.x >= at.x and p.y >= at.y and p.x < at.x + T and p.y < at.y + T:
		image.set_pixelv(p, colour)
