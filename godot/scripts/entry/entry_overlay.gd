class_name EntryOverlay
extends Node2D
## Over the backdrop (Draft 50): the drop ship from behind with its engine
## flame; in the overdrive it glows white-hot, its flame stretches, the edges
## pulse red and "PREPARE FOR INSERTION" flashes; the hull plating rushes up
## and past; then the impact: a frozen negative frame, a white flash, the
## breach with glowing cracks, sparks and hull shards (EntryDebris) and
## "IMPACT". The raid then opens on the crash at the dock. Drawn in code.

const FLASH := Color("fff6c8")
const WARN := Color("ffb04a")
const ALARM := Color("ff3b30")
const FLAME := Color("ff8a2a")
const FLAME_CORE := Color("fff6c8")
const PLATE := Color("2a2e38")
const PLATE_SEAM := Color("15171d")
const PLATE_LIGHT := Color("444a58")
const BREACH := Color("05060a")
const MOLTEN := Color("ff8a2a")
const SPARK := Color("ffe39a")
const SHIP_TEXTURE := preload("res://assets/art/entry/ship.png")
const SHIP_AT := Vector2(480, 420)
const SHIP_SCALE := 2.0
const IMPACT_AT := Vector2(480, 270)
const SPLIT := 3.0

var level: EntryLevel
var debris: EntryDebris
var _font: Font = UiStyle.font(&"TitleL")
var _cracks: Array[PackedVector2Array] = []


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	debris = EntryDebris.new(level.seed_value)
	_make_cracks()


func sync(delta: float) -> void:
	if not level.sequence.frozen():
		debris.step(delta)
	queue_redraw()


## Starts the impact's burst (called on the cut to IMPACT).
func burst() -> void:
	debris.burst(IMPACT_AT, level.def.sparks, level.def.shards)


## The words shown now ("" for none), for tests.
func banner() -> String:
	match level.sequence.phase:
		EntrySequence.Phase.WARNING:
			return "PREPARE FOR INSERTION"
		EntrySequence.Phase.IMPACT:
			return "" if level.sequence.frozen() else "IMPACT"
	return ""


## How white-hot the ship is now, 0 to 1 (the overdrive).
func heat() -> float:
	match level.sequence.phase:
		EntrySequence.Phase.WARNING:
			return level.sequence.progress()
		EntrySequence.Phase.RUSH:
			return 1.0
	return 0.0


func _draw() -> void:
	var seq: EntrySequence = level.sequence
	match seq.phase:
		EntrySequence.Phase.FLASH:
			_fill(FLASH, 1.0 - seq.progress())
		EntrySequence.Phase.FLIGHT:
			_draw_ship(SHIP_AT, SHIP_SCALE)
			_draw_vignette(0.0)
		EntrySequence.Phase.WARNING:
			_draw_ship(SHIP_AT, SHIP_SCALE)
			_draw_vignette(0.5 + 0.5 * sin(seq.time_in * 40.0))
			if fmod(seq.time_in, 0.2) < 0.14:
				_banner(banner(), 120.0, WARN)
		EntrySequence.Phase.RUSH:
			_draw_rush(seq.progress())
		EntrySequence.Phase.IMPACT:
			_draw_impact(seq)


func _draw_rush(t: float) -> void:
	_draw_plates(pow(7.0, t * t))
	_draw_speed_lines(t)
	var at: Vector2 = SHIP_AT.lerp(IMPACT_AT, t * t)
	_draw_ship(at, lerpf(SHIP_SCALE, 1.1, t))
	_draw_vignette(1.0)


func _draw_impact(seq: EntrySequence) -> void:
	if seq.frozen():
		_fill(Color.WHITE.darkened(0.8 * (1.0 - Settings.flash())), 1.0)
		_draw_breach(Color.BLACK, Color.BLACK, 1.0)
		return
	_draw_plates(7.0)
	var t: float = seq.progress()
	_draw_breach(BREACH, MOLTEN, 1.0 - t * 0.6)
	_draw_debris()
	_fill(Color.WHITE, 0.85 * (1.0 - t) * (1.0 - t) * Settings.flash())
	_banner(banner(), 90.0, Color.WHITE)


## The ship from behind: flame first (longer and hotter in the overdrive),
## then the hull, washed white by the heat.
func _draw_ship(at: Vector2, size_scale: float) -> void:
	var hot: float = heat()
	var flicker: float = 0.8 + 0.2 * sin(level.sequence.elapsed * 90.0)
	var reach: float = (14.0 + 34.0 * hot) * size_scale * flicker
	var half: float = 5.0 * size_scale
	var base: Vector2 = at + Vector2(0, 12.0 * size_scale)
	draw_colored_polygon(
		PackedVector2Array(
			[base + Vector2(-half, 0), base + Vector2(half, 0), base + Vector2(0, reach)]
		),
		FLAME,
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				base + Vector2(-half * 0.45, 0),
				base + Vector2(half * 0.45, 0),
				base + Vector2(0, reach * 0.6),
			]
		),
		FLAME_CORE,
	)
	var size: Vector2 = SHIP_TEXTURE.get_size() * size_scale
	var tint: Color = Color.WHITE.lerp(Color(2.2, 2.0, 1.6), hot)
	draw_texture_rect(SHIP_TEXTURE, Rect2(at - size / 2.0, size), false, tint)


## Hull plating filling the screen, `zoom` times its 32 px grid, seams
## running out from the impact point.
func _draw_plates(zoom: float) -> void:
	draw_rect(Rect2(0, 0, 960, 540), PLATE)
	var step: float = 32.0 * zoom
	var x: float = IMPACT_AT.x - ceilf(IMPACT_AT.x / step) * step
	while x < 960.0:
		draw_rect(Rect2(x, 0, maxf(zoom, 1.0), 540), PLATE_SEAM)
		draw_rect(Rect2(x + maxf(zoom, 1.0), 0, 1, 540), PLATE_LIGHT)
		x += step
	var y: float = IMPACT_AT.y - ceilf(IMPACT_AT.y / step) * step
	while y < 540.0:
		draw_rect(Rect2(0, y, 960, maxf(zoom, 1.0)), PLATE_SEAM)
		y += step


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


## The breach: a jagged hole with a glowing rim and cracks out into the plating.
func _draw_breach(hole: Color, rim: Color, glow: float) -> void:
	var lit := rim
	lit.a = glow
	for crack: PackedVector2Array in _cracks:
		draw_polyline(crack, lit, 3.0)
	var points := _breach_points()
	draw_colored_polygon(points, hole)
	points.append(points[0])
	draw_polyline(points, lit, 4.0)


func _breach_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = level.seed_value
	for k: int in 14:
		var reach: float = rng.randf_range(70.0, 120.0)
		points.append(IMPACT_AT + Vector2.from_angle(k * TAU / 14.0) * Vector2(reach * 1.3, reach))
	return points


func _make_cracks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = level.seed_value + 1
	for k: int in 9:
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var at: Vector2 = IMPACT_AT + dir * Vector2(120.0, 90.0)
		var crack := PackedVector2Array([at])
		for j: int in 5:
			at += dir.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(24.0, 60.0)
			crack.append(at)
		_cracks.append(crack)


func _draw_debris() -> void:
	for i: int in debris.count():
		var at: Vector2 = debris.positions[i]
		var fade: float = debris.fade(i)
		if debris.sizes[i] <= 0.0:
			var c := SPARK
			c.a = fade
			draw_line(at, at - debris.velocities[i] * 0.03, c, 2.0)
			continue
		var c2 := PLATE_LIGHT
		c2.a = fade
		var size: float = debris.sizes[i]
		draw_set_transform(at, debris.ages[i] * debris.spins[i])
		draw_rect(Rect2(-size / 2.0, -size / 3.0, size, size / 1.5), c2)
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
