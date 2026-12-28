class_name ThreatGauge
extends Control
## The threat meter (in-house, art bible ui_threat_thermometer), lit like a
## slot machine (Draft 40): a vertical tube filling from the bottom in the
## rank's colour, a line where each rank starts, and chasing bulbs down both
## sides. Each rank runs the lights faster, glows more and throws more sparks;
## S shakes. A rank up bursts. When a life pod locks threat, two hazard-striped
## clamps slam shut on the level with a padlock, and the show stops. Nothing
## is drawn away from the meter, so it never hides enemy fire.

const TUBE := Color(0, 0, 0, 0.7)
const TUBE_EDGE := Color("8a8f9a")
const BULB_OFF := Color("2a2d36")
const STEEL := Color("9aa3b2")
const STEEL_DARK := Color("3a404c")
const HAZARD := Color("ffcc33")
const BULB_GAP := 12.0
const BULB_RADIUS := 2.0
## Per rank: bulb steps a second, glow strength, sparks a second.
const CHASE: Array[float] = [2.0, 6.0, 11.0, 20.0]
const GLOW: Array[float] = [0.0, 0.12, 0.22, 0.38]
const SPARKS: Array[float] = [0.0, 4.0, 14.0, 40.0]
const SHAKE := 1.5
const BURST_SECONDS := 0.5
const BURST_SPARKS := 26
const KICK_SECONDS := 0.18
const CLAMP_SECONDS := 0.16
const CLAMP_SIZE := Vector2(18, 16)
const CLAMP_TRAVEL := 26.0
const MAX_SPARKS := 64
const SPARK_SECONDS := 0.55
const SPARK_GRAVITY := 260.0

var fraction: float = 0.0
var rank: int = 0
var locked: bool = false
## The breath between two waves: the edge turns cream and the bulbs wait.
var held: bool = false
var band_starts := PackedFloat32Array([0.0, 0.3, 0.6, 0.85])

var _time: float = 0.0
var _burst: float = 0.0
var _kick: float = 0.0
var _clamp: float = 0.0
var _owed_sparks: float = 0.0
var _spark_at := PackedVector2Array()
var _spark_speed := PackedVector2Array()
var _spark_left := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


func show_threat(meter: ThreatMeter) -> void:
	var now: float = meter.fraction()
	if now > fraction:
		_kick = KICK_SECONDS
	if meter.rank() > rank:
		_burst = BURST_SECONDS
		_throw_sparks(BURST_SPARKS)
	if meter.locked and not locked:
		_clamp = CLAMP_SECONDS
	fraction = clampf(now, 0.0, 1.0)
	rank = meter.rank()
	locked = meter.locked
	held = meter.held
	band_starts = meter.band_starts()


func fill_colour() -> Color:
	return RaidPalette.RANKS[rank]


func spark_count() -> int:
	return _spark_at.size()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_burst = maxf(_burst - delta, 0.0)
	_kick = maxf(_kick - delta, 0.0)
	_clamp = maxf(_clamp - delta, 0.0)
	_step_sparks(delta)
	queue_redraw()


func _step_sparks(delta: float) -> void:
	if not locked:
		_owed_sparks += SPARKS[rank] * delta
		_throw_sparks(floori(_owed_sparks))
		_owed_sparks -= floorf(_owed_sparks)
	for k: int in range(_spark_at.size() - 1, -1, -1):
		_spark_left[k] -= delta
		_spark_speed[k] += Vector2(0, SPARK_GRAVITY * delta)
		_spark_at[k] += _spark_speed[k] * delta
		if _spark_left[k] <= 0.0:
			_spark_at.remove_at(k)
			_spark_speed.remove_at(k)
			_spark_left.remove_at(k)


## Sparks jump off the top of the fill, both ways.
func _throw_sparks(amount: int) -> void:
	for k: int in mini(amount, MAX_SPARKS - _spark_at.size()):
		_spark_at.append(Vector2(size.x * 0.5, _level_y()))
		_spark_speed.append(Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-130, -30)))
		_spark_left.append(SPARK_SECONDS * _rng.randf_range(0.5, 1.0))


func _level_y() -> float:
	return size.y - 2.0 - (size.y - 4.0) * fraction


func _draw() -> void:
	if rank == 3 and not locked:
		var shake := Vector2(sin(_time * 71.0), cos(_time * 57.0)) * SHAKE
		draw_set_transform(shake.round())
	_draw_glow()
	draw_rect(Rect2(Vector2.ZERO, size), TUBE)
	_draw_fill()
	_draw_bands()
	draw_rect(
		Rect2(Vector2.ZERO, size),
		UiStyle.PAPER if held else TUBE_EDGE,
		false,
		2.0 if held else 1.0,
	)
	_draw_bulbs()
	_draw_burst()
	for k: int in _spark_at.size():
		var fade: float = clampf(_spark_left[k] / SPARK_SECONDS * 2.0, 0.0, 1.0)
		draw_rect(Rect2(_spark_at[k].round(), Vector2(2, 2)), Color(fill_colour(), fade))
	if locked:
		_draw_clamps()


func _draw_glow() -> void:
	var strength: float = GLOW[rank] * (0.4 if locked else 0.75 + 0.25 * sin(_time * 9.0))
	for k: int in 3:
		var around := Rect2(Vector2.ZERO, size).grow(10.0 - k * 3.0)
		draw_rect(around, Color(fill_colour(), strength * 0.4))


## The fill, with bars of light climbing it and a flash on every gain.
func _draw_fill() -> void:
	var top: float = _level_y()
	var colour: Color = fill_colour()
	var flash: float = 0.6 * _kick / KICK_SECONDS
	draw_rect(Rect2(2, top, size.x - 4, size.y - 2 - top), colour.lerp(Color.WHITE, flash))
	var climb: float = 0.0 if locked else fmod(_time * CHASE[rank] * 6.0, 16.0)
	var y: float = size.y - 2.0 - climb
	while y > top + 3.0:
		draw_rect(Rect2(2, y - 3.0, size.x - 4, 3), colour.lightened(0.35))
		y -= 16.0


## A line where each rank starts, its letter beside it.
func _draw_bands() -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	for k: int in range(1, band_starts.size()):
		var y: float = roundf(size.y - 2.0 - (size.y - 4.0) * band_starts[k])
		var colour: Color = RaidPalette.RANKS[k]
		draw_rect(Rect2(0, y, size.x, 1), colour)
		var at := Vector2(-20, y + 5)
		draw_string_outline(
			font,
			at,
			ThreatMeter.RANKS[k],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			UiStyle.SMALL,
			4,
			Color.BLACK,
		)
		draw_string(
			font,
			at,
			ThreatMeter.RANKS[k],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			UiStyle.SMALL,
			colour,
		)


func _draw_bulbs() -> void:
	var step: int = 0 if locked else floori(_time * CHASE[rank])
	for k: int in floori(size.y / BULB_GAP) + 1:
		var lit: bool = locked or posmod(k + step, 3) == 0
		var colour: Color = fill_colour().lightened(0.4) if lit else BULB_OFF
		for x: float in [-5.0, size.x + 5.0]:
			draw_circle(Vector2(x, k * BULB_GAP), BULB_RADIUS, colour)


## A rank up: rings of light racing out from the tube.
func _draw_burst() -> void:
	if _burst <= 0.0:
		return
	var left: float = _burst / BURST_SECONDS
	for k: int in 3:
		var out: float = (1.0 - left) * (14.0 + k * 10.0)
		var ring := Rect2(Vector2.ZERO, size).grow(out)
		draw_rect(ring, Color(fill_colour().lightened(0.5), left), false, 2.0)


## Two jaws from the sides, shut on the level, and a padlock over them.
func _draw_clamps() -> void:
	var open: float = CLAMP_TRAVEL * _clamp / CLAMP_SECONDS
	var y: float = clampf(_level_y(), CLAMP_SIZE.y, size.y - CLAMP_SIZE.y) - CLAMP_SIZE.y * 0.5
	var middle: float = size.x * 0.5
	_draw_jaw(Vector2(middle - CLAMP_SIZE.x - open, y))
	_draw_jaw(Vector2(middle + open, y))
	if _clamp > 0.0:
		return
	var at := Vector2(middle, y + CLAMP_SIZE.y * 0.5)
	draw_arc(at + Vector2(0, -4), 4.0, PI, TAU, 10, Color.BLACK, 4.0)
	draw_arc(at + Vector2(0, -4), 4.0, PI, TAU, 10, Color.WHITE, 2.0)
	draw_rect(Rect2(at + Vector2(-7, -4), Vector2(14, 11)), Color.BLACK)
	draw_rect(Rect2(at + Vector2(-6, -3), Vector2(12, 9)), HAZARD)
	draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, 4)), Color.BLACK)


func _draw_jaw(at: Vector2) -> void:
	var jaw := Rect2(at, CLAMP_SIZE)
	draw_rect(jaw.grow(1.0), Color.BLACK)
	draw_rect(jaw, STEEL)
	draw_rect(Rect2(at + Vector2(0, CLAMP_SIZE.y - 3), Vector2(CLAMP_SIZE.x, 3)), STEEL_DARK)
	for k: int in 3:
		var x: float = at.x + k * 6.0
		var stripe := PackedVector2Array(
			[
				Vector2(x + 3, at.y + 2),
				Vector2(x + 6, at.y + 2),
				Vector2(x + 3, at.y + 11),
				Vector2(x, at.y + 11),
			]
		)
		draw_colored_polygon(stripe, HAZARD)
