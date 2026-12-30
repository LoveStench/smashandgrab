class_name EntryOverlay
extends Node2D
## Over the backdrop (Drafts 50 and 83): the drop ship from behind, banking as
## it weaves, then surging at the hull on its afterburners (EntryBurner), with
## speed lines, red edges and "PREPARE FOR INSERTION"; then the impact: a
## glow, sparks and pieces of hull (EntryDebris) out of the hole (EntryHull), and
## the dark inside, which the raid opens out of. Nothing whites out the view
## (owner, Draft 104).

const WARN := Color("ffb04a")
const ALARM := Color("ff3b30")
const SPARK := Color("ffe39a")
const SHIP := preload("res://assets/art/entry/dropship.png")
## The sheet: banking left, level and right with two flames each; the overdrive
## in the row below.
const SHIP_CELL := 128.0
const FLAME_FPS := 24.0
const SHIP_AT := Vector2(480, 410)
## The afterburners catch: it drops back, then surges at the hull, smaller the
## further it gets ahead of you (Draft 91).
const DIP := 18.0
const DIP_SHARE := 0.22
const SHIP_RAM := Vector2(480, 296)
const SHIP_HIT := 0.4
## It flies in from below the view.
const SHIP_FROM := 190.0
const SHIP_IN := 0.3
const SWAY := 46.0
const SWAY_RATE := 4.2
const SCREEN := Vector2(960, 540)
const FLESH_CHUNKS: Array[int] = [0, 2, 4, 5]
const HULL_CHUNKS: Array[int] = [0, 3, 5, 0]
const IMPACT_AT := Vector2(480, 270)
const SPLIT := 3.0
## The dark edges come up over this long.
const EDGES_SECONDS := 0.4
## The glow of the hit: how far it reaches at first, and how bright.
const GLOW_REACH := 260.0
const GLOW := 0.8
## The share of the impact after which it goes dark.
const DARK_FROM := 0.55

var level: EntryLevel
var debris: EntryDebris
var _font: Font = UiStyle.font(&"TitleL")


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	debris = EntryDebris.new(level.seed_value)


func sync(delta: float) -> void:
	if not level.sequence.frozen():
		debris.step(delta)
	queue_redraw()


## Starts the impact's burst (called on the cut to IMPACT).
func burst() -> void:
	debris.burst(IMPACT_AT, level.def.sparks, level.def.shards)


## The words shown now ("" for none), for tests.
func banner() -> String:
	if level.sequence.phase == EntrySequence.Phase.WARNING:
		return "PREPARE FOR INSERTION"
	return ""


## Where the ship is once the afterburners burn, and its size, 1 as drawn.
func ship_at() -> Vector2:
	var gone: float = level.sequence.boost()
	var dip: float = sin(PI * minf(gone / DIP_SHARE, 1.0)) * DIP
	return SHIP_AT.lerp(SHIP_RAM, pow(gone, 1.8)) + Vector2(0, dip)


func ship_size() -> float:
	return lerpf(1.0, SHIP_HIT, pow(level.sequence.boost(), 1.6))


## How white-hot the ship is now, 0 to 1 (the overdrive).
func heat() -> float:
	match level.sequence.phase:
		EntrySequence.Phase.WARNING:
			return level.sequence.progress()
		EntrySequence.Phase.RUSH, EntrySequence.Phase.IMPACT:
			return 1.0
	return 0.0


func _draw() -> void:
	var seq: EntrySequence = level.sequence
	match seq.phase:
		EntrySequence.Phase.CLEAR:
			_draw_flight(0.0)
		EntrySequence.Phase.FLIGHT:
			_draw_flight(seq.time_in)
			_draw_vignette(0.0, smoothstep(0.0, EDGES_SECONDS, seq.time_in))
		EntrySequence.Phase.WARNING:
			_draw_speed_lines(seq.boost())
			_draw_ship(ship_at(), ship_size(), 0.0)
			_draw_vignette(0.5 + 0.5 * sin(seq.time_in * 40.0))
			if fmod(seq.time_in, 0.2) < 0.14:
				_banner(banner(), 120.0, WARN)
		EntrySequence.Phase.RUSH:
			_draw_speed_lines(seq.boost())
			_draw_ship(ship_at(), ship_size(), 0.0)
			_draw_vignette(1.0)
		EntrySequence.Phase.IMPACT:
			_draw_impact(seq.progress())
		EntrySequence.Phase.DONE:
			_fill(Color.BLACK, 1.0)


## The ship comes up from below and weaves, less and less as it lines up.
func _draw_flight(seconds: float) -> void:
	var late: float = 1.0 - clampf(seconds / SHIP_IN, 0.0, 1.0)
	var settle: float = 1.0 - clampf(seconds / level.def.flight_seconds, 0.0, 1.0)
	var sway: float = sin(seconds * SWAY_RATE) * SWAY * settle
	_draw_ship(
		SHIP_AT + Vector2(sway, SHIP_FROM * late * late),
		1.0,
		cos(seconds * SWAY_RATE) * settle,
	)


## `t` is how far through the impact, 0 to 1. The ship goes on into the hole.
func _draw_impact(t: float) -> void:
	if t < 0.7:
		_draw_ship(SHIP_RAM.lerp(IMPACT_AT, t), SHIP_HIT * (1.0 - t * 1.2), 0.0)
	var bright: float = GLOW * (1.0 - t) * (1.0 - t) * Settings.flash()
	EntryBurner.draw_disc(self, IMPACT_AT, GLOW_REACH * (1.0 + t), Color(SPARK, bright))
	_draw_debris()
	_fill(Color.BLACK, dark(t))


## How dark it is `t` through the impact: all black as the raid takes over.
static func dark(t: float) -> float:
	return smoothstep(DARK_FROM, 1.0, t)


## `bank` is -1 (right wing down) to 1 (left wing down).
func _draw_ship(at: Vector2, size_scale: float, bank: float) -> void:
	var side: float = SHIP_CELL * size_scale
	draw_texture_rect_region(
		SHIP,
		Rect2((at - Vector2(side, side) * 0.5).round(), Vector2(side, side).round()),
		ship_cell(bank, heat(), level.sequence.elapsed),
	)


## The picture of the ship for how it banks, how hot it burns, and the flame.
static func ship_cell(bank: float, hot: float, seconds: float) -> Rect2:
	var column: int = 1
	if bank > 0.3:
		column = 0
	elif bank < -0.3:
		column = 2
	var flame: int = int(seconds * FLAME_FPS) % 2
	var row: int = 1 if hot > 0.0 else 0
	return Rect2((column * 2 + flame) * SHIP_CELL, row * SHIP_CELL, SHIP_CELL, SHIP_CELL)


## White speed lines streaking out from the impact point, brighter to the hull.
func _draw_speed_lines(t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var colour := Color(1, 1, 1, 0.75 * t)
	for k: int in 40:
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var near: float = fposmod(rng.randf() + level.sequence.elapsed * 3.0, 1.0)
		var from: Vector2 = IMPACT_AT + dir * lerpf(60.0, 520.0, near)
		draw_line(from, from + dir * (40.0 + 140.0 * near), colour, 1.0 + 2.0 * near)


func _draw_debris() -> void:
	var kinds: Array[int] = FLESH_CHUNKS if level.landing() == "flesh" else HULL_CHUNKS
	for i: int in debris.count():
		var at: Vector2 = debris.positions[i]
		var fade: float = debris.fade(i)
		if debris.sizes[i] <= 0.0:
			draw_line(at, at - debris.velocities[i] * 0.03, Color(SPARK, fade), 2.0)
			continue
		# Coming at you, so it grows.
		var side: float = debris.sizes[i] * (1.0 + 1.6 * (1.0 - fade))
		var turn: float = debris.ages[i] * debris.spins[i]
		SpacePicture.draw_chunk(
			self,
			kinds[i % kinds.size()],
			at,
			side,
			turn,
			minf(fade * 3.0, 1.0),
		)
	draw_set_transform(Vector2.ZERO)


## Darkened edges; `alarm` (0 to 1) pulses them red. `strength` is 1 once they are up.
func _draw_vignette(alarm: float, strength: float = 1.0) -> void:
	var edge := Color(0, 0, 0, 0.55).lerp(Color(ALARM, 0.5), alarm)
	edge.a *= strength
	for band: int in 4:
		var c := edge
		c.a *= 1.0 - band / 4.0
		var w: float = 10.0
		draw_rect(Rect2(band * w, 0, w, 540), c)
		draw_rect(Rect2(960 - (band + 1) * w, 0, w, 540), c)
		draw_rect(Rect2(0, band * w, 960, w), c)
		draw_rect(Rect2(0, 540 - (band + 1) * w, 960, w), c)


func _fill(colour: Color, alpha: float) -> void:
	var c := colour
	c.a = clampf(alpha, 0.0, 1.0)
	draw_rect(Rect2(0, 0, 960, 540), c)


## Centred words with a chromatic split (red left, cyan right) for punch.
func _banner(text: String, y: float, colour: Color) -> void:
	if text.is_empty():
		return
	var split := Vector2(SPLIT, 0)
	draw_string_outline(
		_font,
		Vector2(0, y),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		960,
		UiStyle.TITLE_XL,
		8,
		Color.BLACK,
	)
	draw_string(
		_font,
		Vector2(0, y) - split,
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		960,
		UiStyle.TITLE_XL,
		Color(1, 0.2, 0.2, 0.7),
	)
	draw_string(
		_font,
		Vector2(0, y) + split,
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		960,
		UiStyle.TITLE_XL,
		Color(0.2, 0.9, 1, 0.7),
	)
	draw_string(
		_font,
		Vector2(0, y),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		960,
		UiStyle.TITLE_XL,
		colour,
	)
