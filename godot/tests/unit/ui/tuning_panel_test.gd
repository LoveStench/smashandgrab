extends GdUnitTestSuite
## TuningPanel (F3): a raid's tabs are only built when the panel is used.

const PANEL := preload("res://scenes/ui/tuning_panel.tscn")

var _panel: TuningPanel
var _feel: FeelDef
var _fills: int = 0


func before_test() -> void:
	_fills = 0
	_feel = GameData.feel()
	_panel = auto_free(PANEL.instantiate())
	add_child(_panel)
	_panel.fill_on_open(_fill)


func _fill() -> void:
	_fills += 1
	_panel.add_source("Feel", "feel.json", _feel, FeelDef.SCHEMA)


func test_tuning_panel_builds_nothing_until_opened() -> void:
	assert_int(_fills).is_equal(0)


func test_tuning_panel_fills_once_however_often_it_is_opened() -> void:
	for k: int in 4:
		_panel.toggle()
	assert_int(_fills).is_equal(1)


func test_tuning_panel_set_value_fills_first() -> void:
	_panel.set_value("Feel", "shake_kill", 0.07)
	assert_int(_fills).is_equal(1)
	assert_float(_feel.shake_kill).is_equal_approx(0.07, 0.001)
