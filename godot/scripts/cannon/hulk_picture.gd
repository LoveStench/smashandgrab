class_name HulkPicture
extends RefCounted
## A hulk as the cannon and the launch show it (art bible art_hulk_looks): its
## look, the light of its prize, and what it is infested with swarming round
## it. Not to scale (DESIGN §2).

const SHEETS := "res://assets/art/entry/hulks/%s.png"
const SPECKS := 46
## How far out the swarm goes, as shares of the picture.
const SWARM_REACH := Vector2(0.42, 0.34)

var look: HulkLook

var _sheet: Texture2D
var _light: Color = Color.TRANSPARENT
var _light_at := Vector2.ZERO
var _swarm: Color = Color.TRANSPARENT
## Where each speck starts (radians), how fast it goes round, how far out.
var _specks := PackedVector3Array()


func _init(hulk: HulkDef, content: LevelContent) -> void:
	look = HulkLook.of(hulk, content.looks)
	if look == null:
		look = HulkLook.new()
		return
	_sheet = load(SHEETS % look.id)
	var prize: PrizeDef = content.prizes.prizes.get(hulk.prize)
	if prize != null:
		_light = Color(prize.color)
		_light_at = look.light(prize.biome)
	var pest: InfestationDef = content.infestations.kinds.get(hulk.infestation)
	if pest != null:
		_swarm = Color(pest.color)
		_make_specks(int(hulk.picture_roll * 100000.0))


func shows_prize() -> bool:
	return _light.a > 0.0


func shows_swarm() -> bool:
	return _swarm.a > 0.0


## The part of the sheet to draw at `size_scale`: the picture was rendered at
## 1x, 2x and 4x, so a hulk close by has its own detail. 4x on top, 2x under
## it, 1x beside that.
static func region(size: Vector2, size_scale: float) -> Rect2:
	if size_scale <= 1.25:
		return Rect2(Vector2(size.x * 2.0, size.y * 4.0), size)
	if size_scale <= 2.6:
		return Rect2(Vector2(0.0, size.y * 4.0), size * 2.0)
	return Rect2(Vector2.ZERO, size * 4.0)


## Draws it with its middle at `at`. `time` moves the light and the swarm.
func draw(canvas: CanvasItem, at: Vector2, size_scale: float, time: float, inside: bool) -> void:
	if _sheet == null:
		return
	var size: Vector2 = look.size * size_scale
	var place := Rect2((at - size * 0.5).round(), size.round())
	canvas.draw_texture_rect_region(_sheet, place, region(look.size, size_scale))
	if inside and shows_prize():
		_draw_light(canvas, at + _light_at * size_scale, size_scale, time)
	if inside and shows_swarm():
		_draw_swarm(canvas, at, size_scale, time)


func _draw_light(canvas: CanvasItem, at: Vector2, size_scale: float, time: float) -> void:
	var beat: float = 0.5 + 0.5 * sin(time * 3.0)
	var reach: Vector2 = Vector2.ONE * (3.0 + 5.0 * beat) * size_scale
	var ring := Rect2((at - reach).round(), (reach * 2.0).round())
	canvas.draw_rect(ring, Color(_light, 0.75 - 0.5 * beat), false, 2.0 * size_scale)
	var dot: Vector2 = Vector2.ONE * 2.0 * size_scale
	canvas.draw_rect(Rect2((at - dot).round(), (dot * 2.0).ceil()), _light)


func _draw_swarm(canvas: CanvasItem, at: Vector2, size_scale: float, time: float) -> void:
	var reach: Vector2 = look.size * SWARM_REACH * size_scale
	for i: int in _specks.size():
		var speck: Vector3 = _specks[i]
		var angle: float = speck.x + time * speck.y
		var place: Vector2 = at + Vector2(cos(angle), sin(angle)) * reach * speck.z
		place.y += sin(angle * 3.0 + i) * 6.0 * size_scale
		var side: float = ceilf((1.0 if i % 3 == 0 else 2.0) * size_scale)
		canvas.draw_rect(Rect2(place.round(), Vector2(side, side)), _swarm)


func _make_specks(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in SPECKS:
		var way: float = 1.0 if i % 2 == 0 else -1.0
		_specks.append(
			Vector3(
				rng.randf() * TAU,
				rng.randf_range(0.25, 0.85) * way,
				rng.randf_range(0.55, 1.3),
			)
		)
