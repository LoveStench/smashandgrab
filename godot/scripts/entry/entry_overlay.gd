class_name EntryOverlay
extends Node2D
## Over the backdrop (Drafts 50 and 83): the drop ship from behind, banking as
## it weaves; in the overdrive its engines burn blue-white, the edges pulse red
## and "PREPARE FOR INSERTION" flashes; the hull of the biome you land in comes
## out of the hulk and rushes up; then the impact: a frozen negative frame, a white flash, the hole with
## its rooms behind it as you fly in, sparks and pieces of hull (EntryDebris). The raid then
## opens on the crash at the dock.

const FLASH := Color("fff6c8")
const WARN := Color("ffb04a")
const ALARM := Color("ff3b30")
const SPARK := Color("ffe39a")
const SHIP := preload("res://assets/art/entry/dropship.png")
## The sheet: banking left, level and right with two flames each; the overdrive
## in the row below.
const SHIP_CELL := 128.0
const FLAME_FPS := 24.0
const SHIP_AT := Vector2(480, 410)
## It flies in from below the view.
const SHIP_FROM := 190.0
const SHIP_IN := 0.3
const SWAY := 46.0
const SWAY_RATE := 4.2
const HULL := "res://assets/art/entry/hull_%s.png"
const HULL_BIOMES: Array[String] = ["industrial", "science", "flesh"]
const SCREEN := Vector2(960, 540)
## The torn hull, further down the sheet.
const TORN_Y := 544.0
const FLESH_CHUNKS: Array[int] = [0, 2, 4, 5]
const HULL_CHUNKS: Array[int] = [0, 3, 5, 0]
const IMPACT_AT := Vector2(480, 270)
## The hull's size as the ship hits it. Before that it is part of the hulk and
## grows with it (Draft 90), coming out of the picture between these two sizes.
const HULL_HIT := 1.12
const HULL_SHOWS := Vector2(0.3, 0.8)
## In the distance it is as dark as the hulk. Only its middle is solid until its
## edges are out of the view.
const HULL_FAR := Color(0.5, 0.5, 0.56)
const HULL_CORE := 0.35
## Then you fly on in through the hole.
const HOLE_ZOOM := 2.6
const SPLIT := 3.0

## Two triangles for the hull's solid middle, eight for the soft edge round it:
## corners 0 to 3 are the middle's, 4 to 7 the outside's.
const HULL_FACES: PackedInt32Array = [
	0,
	1,
	2,
	0,
	2,
	3,
	0,
	4,
	1,
	1,
	4,
	5,
	1,
	5,
	2,
	2,
	5,
	6,
	2,
	6,
	3,
	3,
	6,
	7,
	3,
	7,
	0,
	0,
	7,
	4,
]

var level: EntryLevel
var debris: EntryDebris
var _font: Font = UiStyle.font(&"TitleL")
var _hull: Texture2D


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	debris = EntryDebris.new(level.seed_value)
	_hull = load(HULL % hull_biome(level.landing()))


func sync(delta: float) -> void:
	if not level.sequence.frozen():
		debris.step(delta)
	queue_redraw()


## Starts the impact's burst (called on the cut to IMPACT).
func burst() -> void:
	debris.burst(IMPACT_AT, level.def.sparks, level.def.shards)


## The hull to go through; a biome with none of its own gets the first.
static func hull_biome(biome: String) -> String:
	return biome if HULL_BIOMES.has(biome) else HULL_BIOMES[0]


## The words shown now ("" for none), for tests.
func banner() -> String:
	if level.sequence.phase == EntrySequence.Phase.WARNING:
		return "PREPARE FOR INSERTION"
	return ""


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
		EntrySequence.Phase.FLASH:
			_draw_flight(0.0)
			_fill(FLASH, Settings.flash())
		EntrySequence.Phase.FLIGHT:
			_draw_flight(seq.time_in)
			_draw_vignette(0.0)
			_fill(FLASH, (1.0 - seq.time_in / SHIP_IN) * Settings.flash())
		EntrySequence.Phase.WARNING:
			_draw_near_hull()
			_draw_ship(SHIP_AT, 1.0, 0.0)
			_draw_vignette(0.5 + 0.5 * sin(seq.time_in * 40.0))
			if fmod(seq.time_in, 0.2) < 0.14:
				_banner(banner(), 120.0, WARN)
		EntrySequence.Phase.RUSH:
			_draw_rush(seq.progress())
		EntrySequence.Phase.IMPACT:
			_draw_impact(seq)


## The ship comes up from below and weaves, less and less as it lines up.
func _draw_flight(seconds: float) -> void:
	var late: float = 1.0 - clampf(seconds / SHIP_IN, 0.0, 1.0)
	var settle: float = 1.0 - clampf(seconds / level.def.flight_seconds, 0.0, 1.0)
	var sway: float = sin(seconds * SWAY_RATE) * SWAY * settle
	_draw_ship(SHIP_AT + Vector2(sway, SHIP_FROM * late), 1.0, cos(seconds * SWAY_RATE) * settle)


func _draw_rush(t: float) -> void:
	_draw_near_hull()
	_draw_speed_lines(t)
	_draw_ship(SHIP_AT.lerp(IMPACT_AT + Vector2(0, 20), t * t), lerpf(1.0, 0.5, t), 0.0)
	_draw_vignette(1.0)


func _draw_impact(seq: EntrySequence) -> void:
	if seq.frozen():
		_fill(Color.WHITE.darkened(0.8 * (1.0 - Settings.flash())), 1.0)
		draw_colored_polygon(_burst_points(), Color.BLACK)
		return
	var t: float = seq.progress()
	_draw_torn_hull(HULL_HIT * pow(HOLE_ZOOM / HULL_HIT, t * t))
	if t < 0.7:
		_draw_ship(IMPACT_AT + Vector2(0, 10), 0.5 * (1.0 - t * 1.2), 0.0)
	_draw_debris()
	_fill(Color.WHITE, 0.85 * (1.0 - t) * (1.0 - t) * Settings.flash())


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


## The hull's size now, 1 filling the view: always the same share of the hulk's.
func hull_zoom() -> float:
	return HULL_HIT * level.backdrop().hulk_scale() / EntryBackdrop.HULK_TO


## How much of the hull shows over the hulk, 0 to 1.
func hull_shown() -> float:
	return smoothstep(HULL_SHOWS.x, HULL_SHOWS.y, hull_zoom())


## The hull where the ship will hit, its edges melting into the hulk round it.
func _draw_near_hull() -> void:
	var shown: float = hull_shown()
	if shown <= 0.0:
		return
	var middle: Vector2 = level.backdrop().vanish()
	var half: Vector2 = SCREEN * hull_zoom() * 0.5
	var core: float = lerpf(HULL_CORE, 1.0, smoothstep(HULL_SHOWS.x, 1.0, hull_zoom()))
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var solid := Color(HULL_FAR.lerp(Color.WHITE, shown), shown)
	for reach: float in [core, 1.0]:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(middle + corner * half * reach)
			uvs.append((corner * reach + Vector2.ONE) * 0.5 * SCREEN / _hull.get_size())
			colours.append(solid if reach == core else Color(solid, 0.0 if core < 1.0 else shown))
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		HULL_FACES,
		points,
		colours,
		uvs,
		PackedInt32Array(),
		PackedFloat32Array(),
		_hull.get_rid(),
	)


func _draw_torn_hull(zoom: float) -> void:
	var size: Vector2 = SCREEN * zoom
	draw_texture_rect_region(
		_hull,
		Rect2((IMPACT_AT - size * 0.5).round(), size.round()),
		Rect2(Vector2(0.0, TORN_Y), SCREEN),
	)


## White speed lines streaking out from the impact point over the plating.
func _draw_speed_lines(t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var colour := Color(1, 1, 1, 0.35 + 0.4 * t)
	for k: int in 40:
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var near: float = fposmod(rng.randf() + level.sequence.elapsed * 3.0, 1.0)
		var from: Vector2 = IMPACT_AT + dir * lerpf(60.0, 520.0, near)
		draw_line(from, from + dir * (40.0 + 140.0 * near), colour, 1.0 + 2.0 * near)


## The frozen frame's black star.
func _burst_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = level.seed_value
	for k: int in 22:
		var reach: float = rng.randf_range(90.0, 150.0)
		if k % 2 == 0:
			reach = rng.randf_range(190.0, 340.0)
		points.append(IMPACT_AT + Vector2.from_angle(k * TAU / 22.0) * Vector2(reach * 1.35, reach))
	return points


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


## Darkened edges; `alarm` (0 to 1) pulses them red.
func _draw_vignette(alarm: float) -> void:
	var edge := Color(0, 0, 0, 0.55).lerp(Color(ALARM, 0.5), alarm)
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
