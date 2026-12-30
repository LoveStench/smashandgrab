class_name ThreatGauge
extends Control
## The horde's anger (in-house, art bible ui_threat_thermometer; Draft 98): a
## plain steel bar that fills from the bottom in the colour of its fire, a line
## and a letter where each rank starts, and on top a flat icon of a burning alien
## skull that gets angrier with each rank. The letter of the rank you are in is
## big and stamps in. Setting off a life pod shuts two steel clamps on the level.
## Nothing is drawn away from the bar, so it never hides enemy fire.

const SKULL: Texture2D = preload(HordeSkull.SHEET)
const WELL := Color("110f14")
## The middle of the skull's head, above the bar.
const SKULL_UP := 40.0
## The skull and its fire, without the empty edges of its cell.
const SKULL_AREA := Vector2(56, 64)
const KICK_SECONDS := 0.18
const POP_SECONDS := 0.14
const POP_GROWTH := 0.7
const CLAMP_SECONDS := 0.16
const CLAMP_SIZE := Vector2(21, 18)
const CLAMP_TRAVEL := 22.0
## The letter of the rank you are in; the others are UiStyle.SMALL.
const LETTER_SIZES: Array[int] = [16, 32, 32, 48]
## The right edge of that letter, from the bar's left side.
const LETTER_EDGE := -11.0
const SMALL_LETTER_X := -16.0

var fraction: float = 0.0
var rank: int = 0
var locked: bool = false
## The breath between two waves: the fire is low.
var held: bool = false
var band_starts := PackedFloat32Array([0.0, 0.3, 0.6, 0.85])

var _time: float = 0.0
var _kick: float = 0.0
var _pop: float = 0.0
var _clamp: float = 0.0


func show_threat(meter: ThreatMeter) -> void:
	var now: float = clampf(meter.fraction(), 0.0, 1.0)
	if now > fraction:
		_kick = KICK_SECONDS
	if meter.rank() > rank:
		_pop = POP_SECONDS
	if meter.locked and not locked:
		_clamp = CLAMP_SECONDS
	fraction = now
	rank = meter.rank()
	locked = meter.locked
	held = meter.held
	band_starts = meter.band_starts()


func fill_colour() -> Color:
	return RaidPalette.RANKS[rank]


## Everything it draws, on the screen: the skull, the bar and the letters.
func area() -> Rect2:
	var skull := Rect2(Vector2(size.x * 0.5, -SKULL_UP) - SKULL_AREA * 0.5, SKULL_AREA)
	var letters := Rect2(LETTER_EDGE - HudParts.wide("S", LETTER_SIZES[3]), 0, 1, size.y)
	var box: Rect2 = Rect2(Vector2.ZERO, size).grow(4.0).merge(skull).merge(letters)
	return Rect2(global_position + box.position, box.size)


func mood() -> HordeSkull.Mood:
	if held:
		return HordeSkull.Mood.HELD
	return HordeSkull.Mood.FLARE if _kick > 0.0 else HordeSkull.Mood.BURNING


## The size of rank `k`'s letter now, its stamp included.
func letter_size(k: int) -> float:
	if k != rank:
		return UiStyle.SMALL
	return LETTER_SIZES[k] * (1.0 + POP_GROWTH * _pop / POP_SECONDS)


## Passed ranks keep their colour; ranks to come are grey.
func letter_colour(k: int) -> Color:
	if k == rank:
		return RaidPalette.RANK_TEXT[k]
	return RaidPalette.RANKS[k] if k < rank else UiStyle.MUTE


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_kick = maxf(_kick - delta, 0.0)
	_pop = maxf(_pop - delta, 0.0)
	_clamp = maxf(_clamp - delta, 0.0)
	queue_redraw()


func _height(share: float) -> float:
	return roundf(size.y * (1.0 - share))


## Furious, it shakes by a pixel; not in a breath.
func _shake(speed: float) -> float:
	return roundf(sin(_time * speed) * 0.7) if rank == 3 and not held else 0.0


func _draw() -> void:
	_draw_frame()
	_draw_fill()
	for k: int in range(1, band_starts.size()):
		_draw_band(k)
	if locked:
		_draw_clamps()
	for k: int in range(1, band_starts.size()):
		_draw_letter(k, _height(band_starts[k]))
	var at := Vector2(size.x * 0.5 + _shake(40.0), -SKULL_UP) - Vector2(HordeSkull.HEAD)
	var cell := Rect2(at, Vector2.ONE * HordeSkull.CELL)
	draw_texture_rect_region(SKULL, cell, HordeSkull.region(rank, mood(), _time))


func _draw_frame() -> void:
	var tube := Rect2(Vector2.ZERO, size)
	draw_rect(tube.grow(4.0), UiStyle.INK)
	var steel: Rect2 = tube.grow(3.0)
	draw_rect(steel, HudParts.STEEL)
	draw_rect(Rect2(steel.position, Vector2(2, steel.size.y)), HudParts.STEEL_LIGHT)
	var right := Vector2(steel.end.x - 2.0, steel.position.y)
	draw_rect(Rect2(right, Vector2(2, steel.size.y)), HudParts.STEEL_DARK)
	draw_rect(tube.grow(1.0), UiStyle.INK)
	draw_rect(tube, WELL)


## Flares on every gain; a bright line on top of the level.
func _draw_fill() -> void:
	var top: float = _height(fraction)
	var high: float = size.y - top
	if high < 1.0:
		return
	var bright: Color = RaidPalette.RANK_LIGHT[rank]
	var colour: Color = fill_colour().lerp(bright, 0.45 * _kick / KICK_SECONDS)
	draw_rect(Rect2(0, top, size.x, high), colour)
	draw_rect(Rect2(0, top, 3, high), Color(1, 1, 1, 0.25))
	draw_rect(Rect2(size.x - 3, top, 3, high), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(0, top, size.x, minf(2.0, high)), bright)


func _draw_band(k: int) -> void:
	var y: float = _height(band_starts[k])
	var reached: bool = fraction >= band_starts[k]
	draw_rect(Rect2(-7, y - 2, size.x + 14, 4), UiStyle.INK)
	var line: Color = RaidPalette.RANK_LIGHT[rank] if reached else HudParts.STEEL
	draw_rect(Rect2(-6, y - 1, size.x + 12, 2), line)


## Scaled only while it stamps in, so it rests on whole pixels.
func _draw_letter(k: int, y: float) -> void:
	var now: bool = k == rank
	var font_size: int = LETTER_SIZES[k] if now else UiStyle.SMALL
	var letter: String = ThreatMeter.RANKS[k]
	var x: float = SMALL_LETTER_X
	if now:
		x = roundf(LETTER_EDGE - HudParts.wide(letter, font_size) * 0.5) + _shake(43.0)
	draw_set_transform(Vector2(x, y), 0.0, Vector2.ONE * letter_size(k) / font_size)
	var foot := Vector2(0, roundf(font_size * 0.31) + 1.0)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	HudParts.words(self, foot, letter, letter_colour(k), font_size, middle)
	draw_set_transform(Vector2.ZERO)


## Two plain jaws from the sides, shut on the level, and a bolt between them.
func _draw_clamps() -> void:
	var open: float = CLAMP_TRAVEL * _clamp / CLAMP_SECONDS
	var half: float = CLAMP_SIZE.y * 0.5
	var y: float = clampf(_height(fraction), half + 1.0, size.y - half - 1.0) - half
	var middle: float = size.x * 0.5
	_draw_jaw(Vector2(middle - 1.0 - CLAMP_SIZE.x - open, y))
	_draw_jaw(Vector2(middle + 1.0 + open, y))
	if _clamp > 0.0:
		return
	draw_rect(Rect2(middle - 6, y + 3, 12, 12), UiStyle.INK)
	draw_rect(Rect2(middle - 5, y + 4, 10, 10), HudParts.STEEL_DARK)
	draw_rect(Rect2(middle - 4, y + 5, 8, 3), HudParts.STEEL_LIGHT)
	draw_rect(Rect2(middle - 1, y + 8, 2, 4), UiStyle.INK)


func _draw_jaw(at: Vector2) -> void:
	var jaw := Rect2(at.round(), CLAMP_SIZE)
	draw_rect(jaw.grow(1.0), UiStyle.INK)
	draw_rect(jaw, HudParts.STEEL)
	draw_rect(Rect2(jaw.position, Vector2(CLAMP_SIZE.x, 3)), HudParts.STEEL_LIGHT)
	var foot := Vector2(jaw.position.x, jaw.end.y - 4.0)
	draw_rect(Rect2(foot, Vector2(CLAMP_SIZE.x, 4)), HudParts.STEEL_DARK)
	for x: float in [3.0, 15.0]:
		draw_rect(Rect2(jaw.position + Vector2(x, 6), Vector2(3, 3)), HudParts.STEEL_DARK)
