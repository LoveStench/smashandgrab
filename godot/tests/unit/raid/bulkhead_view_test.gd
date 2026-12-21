extends GdUnitTestSuite
## BulkheadView plays the open and shut animation when a bulkhead changes
## state (Draft 49), and shows a settled door at the start.

var _grid: RoomGrid
var _doors: Bulkheads
var _view: BulkheadView


func before_test() -> void:
	_grid = RoomGrid.from_rows(PackedStringArray(["#########", "#.......#", "#########"]))
	var def := RaidDef.new()
	def.bulkhead_hp = 100.0
	def.bulkhead_reach = 64.0
	var groups: Array[Array] = [[Vector2i(4, 1)]]
	_doors = Bulkheads.new(_grid, def, groups)
	_view = auto_free(BulkheadView.new())
	_view.anim_seconds = 0.3


func _toggle() -> void:
	_doors.toggle_nearest(
		RoomGrid.cell_center(Vector2i(4, 1)) + Vector2(-40, 0),
		null,
		Vector2(-999, -999),
		9.0,
	)


func test_bulkhead_view_starts_settled_open() -> void:
	_view.sync(_doors, -1, 0.0)
	assert_int(_view.frame_of(0)).is_equal(BulkheadFrames.OPEN)


func test_bulkhead_view_closing_animates_to_shut() -> void:
	_view.sync(_doors, -1, 0.016)
	_toggle()
	_view.sync(_doors, -1, 0.016)
	assert_int(_view.frame_of(0)).is_equal(BulkheadFrames.OPEN)
	_view.sync(_doors, -1, 0.15)
	assert_int(_view.frame_of(0)).is_equal(2)
	_view.sync(_doors, -1, 0.2)
	assert_int(_view.frame_of(0)).is_equal(BulkheadFrames.SHUT)


func test_bulkhead_view_opening_animates_back_to_open() -> void:
	_view.sync(_doors, -1, 0.016)
	_toggle()
	_view.sync(_doors, -1, 1.0)
	_toggle()
	_view.sync(_doors, -1, 0.016)
	assert_int(_view.frame_of(0)).is_equal(BulkheadFrames.SHUT)
	_view.sync(_doors, -1, 1.0)
	assert_int(_view.frame_of(0)).is_equal(BulkheadFrames.OPEN)


func test_bulkhead_view_battered_below_half_hp() -> void:
	_view.sync(_doors, -1, 0.016)
	_toggle()
	# The first sync after a change starts the animation at 0; the next one
	# lets the door finish shutting.
	_view.sync(_doors, -1, 0.016)
	_view.sync(_doors, -1, 1.0)
	_doors.damage(0, 60.0)
	_view.sync(_doors, -1, 0.016)
	assert_int(_view.frame_of(0)).is_equal(BulkheadFrames.BATTERED)


func test_bulkhead_view_broken_shows_broken() -> void:
	_view.sync(_doors, -1, 0.016)
	_toggle()
	_doors.damage(0, 500.0)
	_view.sync(_doors, -1, 0.016)
	assert_int(_view.frame_of(0)).is_equal(BulkheadFrames.BROKEN)
