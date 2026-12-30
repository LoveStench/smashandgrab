extends GdUnitTestSuite
## The launch scene (Draft 50) on its own: no input, the beats in order with
## their cues, the hulk growing ahead, the overdrive, the impact's freeze,
## debris, shake and banner, and `finished` once at the end.

const ENTRY := preload("res://scenes/entry/entry_level.tscn")

var _runner: GdUnitSceneRunner
var _entry: EntryLevel
var _cues: Array[StringName] = []
var _finished: int = 0


func before_test() -> void:
	_cues.clear()
	_finished = 0
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _open() -> EntryLevel:
	_entry = auto_free(ENTRY.instantiate())
	_entry.finished.connect(
		func() -> void:
			_finished += 1,
	)
	_runner = scene_runner(_entry)
	return _entry


func _to(phase: EntrySequence.Phase) -> void:
	for k: int in 400:
		if _entry.sequence.phase == phase:
			return
		await _ticks(1)


func test_entry_runs_to_finished_with_no_input() -> void:
	_open()
	var ticks: int = ceili(_entry.def.total_seconds() * 60.0) + 20
	await _ticks(ticks)
	assert_bool(_entry.sequence.is_done()).is_true()
	assert_int(_finished).is_equal(1)


func test_entry_finished_is_sent_once() -> void:
	_open()
	await _ticks(ceili(_entry.def.total_seconds() * 60.0) + 60)
	assert_int(_finished).is_equal(1)


func test_entry_plays_each_beat_cue_in_order() -> void:
	_open()
	await _ticks(ceili(_entry.def.total_seconds() * 60.0) + 20)
	var beats: Array[StringName] = []
	for id: StringName in _cues:
		if id in [&"entry_flight", &"insertion_warning", &"entry_overdrive", &"hull_impact"]:
			beats.append(id)
	assert_array(beats).is_equal(
		[&"entry_flight", &"insertion_warning", &"entry_overdrive", &"hull_impact"]
	)


func test_entry_hulk_grows_through_the_flight() -> void:
	_open()
	await _to(EntrySequence.Phase.FLIGHT)
	var early: float = _entry.backdrop().hulk_scale()
	await _to(EntrySequence.Phase.WARNING)
	assert_float(_entry.backdrop().hulk_scale()).is_greater(early * 2.0)


func test_entry_overdrive_speeds_the_stars_and_heats_the_ship() -> void:
	_open()
	await _to(EntrySequence.Phase.WARNING)
	var cruise: float = _entry.backdrop().speed()
	await _ticks(ceili(_entry.def.warning_seconds * 60.0 * 0.8))
	assert_float(_entry.backdrop().speed()).is_greater(cruise)
	assert_float(_entry.overlay().heat()).is_greater(0.5)


func test_entry_overlay_warns_before_the_impact() -> void:
	_open()
	await _to(EntrySequence.Phase.WARNING)
	assert_str(_entry.overlay().banner()).is_equal("PREPARE FOR INSERTION")


func test_entry_impact_freezes_then_bursts_debris_and_shakes() -> void:
	_open()
	await _to(EntrySequence.Phase.IMPACT)
	assert_bool(_entry.sequence.frozen()).is_true()
	assert_str(_entry.overlay().banner()).is_empty()
	assert_int(_entry.overlay().debris.count()).is_equal(_entry.def.sparks + _entry.def.shards)
	await _ticks(ceili(_entry.def.freeze_seconds * 60.0) + 1)
	assert_bool(_entry.sequence.frozen()).is_false()
	assert_str(_entry.overlay().banner()).is_empty()
	assert_float(_entry.sequence.shake()).is_greater(_entry.def.rush_shake)


## Draft 104: no cut lands zoomed in, so the view is the cannon's as it opens.
func test_entry_opens_on_the_view_the_cannon_left() -> void:
	var hulk := HulkDef.new()
	hulk.seen_zoom = 1.12
	hulk.seen_time = 3.0
	_entry = auto_free(ENTRY.instantiate())
	_entry.hulk = hulk
	_entry.ready.connect(_entry.set_physics_process.bind(false))
	_runner = scene_runner(_entry)
	assert_float(_entry.backdrop().hulk_scale()).is_equal_approx(1.12, 0.0001)
	assert_vector(_entry.backdrop().hulk_at()).is_equal(EntryLevel.SCREEN / 2.0)
	assert_float(_entry.backdrop().come_up()).is_equal(0.0)
	assert_vector(_entry.scale).is_equal(Vector2.ONE)


## Draft 104: the impact ends dark, and the raid opens out of the dark.
func test_entry_impact_goes_dark_only_at_its_end() -> void:
	assert_float(EntryOverlay.dark(0.0)).is_equal(0.0)
	assert_float(EntryOverlay.dark(EntryOverlay.DARK_FROM)).is_equal(0.0)
	assert_float(EntryOverlay.dark(1.0)).is_equal(1.0)


## Draft 90: the hull comes out of the hulk and grows with it, in one shot.
func test_entry_hull_comes_out_of_the_hulk_and_fills_the_view() -> void:
	_open()
	await _to(EntrySequence.Phase.FLIGHT)
	assert_float(_entry.hull().shown()).is_equal(0.0)
	await _to(EntrySequence.Phase.RUSH)
	assert_float(_entry.hull().shown()).is_less(0.6)
	await _to(EntrySequence.Phase.IMPACT)
	assert_float(_entry.hull().shown()).is_equal(1.0)
	assert_float(_entry.hull().zoom()).is_equal_approx(EntryHull.HIT, 0.001)


## Draft 91: the afterburners catch as the ship speeds up to ram.
func test_entry_afterburners_light_with_the_overdrive() -> void:
	_open()
	await _to(EntrySequence.Phase.FLIGHT)
	assert_bool(_entry.burner().is_lit()).is_false()
	assert_bool(_cues.has(&"afterburner")).is_false()
	await _to(EntrySequence.Phase.WARNING)
	assert_array(_cues).contains([&"afterburner"])
	await _ticks(8)
	assert_bool(_entry.burner().is_lit()).is_true()
	var early: float = _entry.burner().length()
	await _to(EntrySequence.Phase.RUSH)
	assert_float(_entry.burner().length()).is_greater(early)
	assert_float(_entry.overlay().ship_size()).is_less(1.0)
	await _to(EntrySequence.Phase.IMPACT)
	assert_bool(_entry.burner().is_lit()).is_false()


## The hull comes out of the hulk while the blur is thick; the hit itself is clear.
func test_entry_blur_hides_the_hull_coming_out_and_clears_for_the_hit() -> void:
	_open()
	await _to(EntrySequence.Phase.FLIGHT)
	assert_float(_entry.blur().amount()).is_equal(0.0)
	await _to(EntrySequence.Phase.RUSH)
	var thickest: float = 0.0
	for k: int in 60:
		if _entry.sequence.phase != EntrySequence.Phase.RUSH:
			break
		thickest = maxf(thickest, _entry.blur().amount())
		await _ticks(1)
	assert_float(thickest).is_greater(EntryBlur.MOST * 0.8)
	assert_float(_entry.blur().amount()).is_equal(0.0)


## The hulk never jumps or shrinks on the way in, and grows faster once they burn.
func test_entry_hulk_grows_without_a_jump() -> void:
	_open()
	await _to(EntrySequence.Phase.FLIGHT)
	_entry.set_physics_process(false)
	var last: float = _entry.backdrop().hulk_scale()
	var growth: float = 0.0
	while _entry.sequence.phase < EntrySequence.Phase.RUSH:
		_entry.sequence.advance(1.0 / 60.0)
		var now: float = _entry.backdrop().hulk_scale()
		assert_float(now / last).is_between(0.9999, 1.2)
		growth = maxf(growth, now / last)
		last = now
	assert_float(growth).is_greater(1.03)


func test_entry_seed_comes_from_the_hulk() -> void:
	var hulk := HulkDef.new()
	hulk.level_seed = 4242
	_entry = auto_free(ENTRY.instantiate())
	_entry.hulk = hulk
	_runner = scene_runner(_entry)
	assert_int(_entry.seed_value).is_equal(4242)


func test_entry_flight_starts_at_the_size_the_cannon_showed() -> void:
	_open()
	assert_float(_entry.backdrop().hulk_scale()).is_equal(1.0)


func test_entry_steers_to_the_section_you_land_in() -> void:
	var hulk := HulkDef.new()
	hulk.biomes = PackedStringArray(["flesh", "industrial"])
	_entry = auto_free(ENTRY.instantiate())
	_entry.hulk = hulk
	_runner = scene_runner(_entry)
	await _to(EntrySequence.Phase.WARNING)
	var backdrop: EntryBackdrop = _entry.backdrop()
	var hit: Vector2 = _entry.picture.look.hit("flesh") * backdrop.hulk_scale()
	assert_vector(backdrop.hulk_at() + hit).is_equal_approx(EntryBackdrop.VANISH, Vector2.ONE)


## Draft 104: a slow frame runs several ticks at once; the flight must not jump.
func test_entry_does_not_jump_ahead_after_a_slow_frame() -> void:
	_open()
	await _to(EntrySequence.Phase.FLIGHT)
	_entry.set_physics_process(false)
	_entry.set_process(false)
	_entry._process(1.0 / 60.0)
	var before: float = _entry.sequence.elapsed
	for k: int in 8:
		_entry._physics_process(1.0 / 60.0)
	var most: float = EntryLevel.TICKS_A_FRAME / 60.0
	assert_float(_entry.sequence.elapsed - before).is_equal_approx(most, 0.0001)
