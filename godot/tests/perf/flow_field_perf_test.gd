extends GdUnitTestSuite
## Perf probe: one bounded flow-field rebuild (60x40 box) on a large 200x200
## level with scattered walls and bulkheads. Rebuilds are staggered (ground,
## then air on the next tick), so one rebuild is the most any tick pays.
## Its cost must not depend on level size. See docs/performance.md.

const BUILDS := 60
const BUDGET_P95_MS := 1.5


func _big_grid() -> RoomGrid:
	var rows := PackedStringArray()
	for y: int in 200:
		var row: String = ""
		for x: int in 200:
			var wall: bool = x == 0 or y == 0 or x == 199 or y == 199 or (x % 9 == 4 and y % 7 != 3)
			row += "#" if wall else ("~" if (x % 23 == 11 and y % 5 == 2) else ".")
		rows.append(row)
	var grid := RoomGrid.from_rows(rows)
	for y: int in range(3, 200, 14):
		grid.set_door(Vector2i(13, y), true, 13)
	return grid


func test_bounded_field_rebuild_within_budget() -> void:
	var grid: RoomGrid = _big_grid()
	var field := FlowField.new(grid, false, Vector2i(60, 40))
	var times := PackedFloat32Array()
	for k: int in BUILDS:
		var target := Vector2i(60 + k, 100)
		if grid.blocks(target, true):
			target.x += 1
		var start: int = Time.get_ticks_usec()
		field.build(target)
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	times.sort()
	var p95: float = times[int(times.size() * 0.95)]
	print(
		"PERF flow_field_rebuild box=60x40 level=200x200 p95_ms=%.2f budget=%.1f"
		% [p95, BUDGET_P95_MS]
	)
	assert_float(p95).is_less_equal(BUDGET_P95_MS)
