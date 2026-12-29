class_name TuningPanel
extends CanvasLayer
## Dev panel (F3): one tab per data file, a slider and number box for every
## numeric field. Changes apply at once to the live defs the game is using;
## Save writes them back to res://data/ (works when run from the editor, not
## in an exported build). Revert restores the values last saved.

signal value_changed(source: String, field: String, value: float)

const LABEL_WIDTH := 190.0
const SLIDER_WIDTH := 90.0
const BOX_WIDTH := 64.0

## Each source: { title, path, def, schema, original, controls: {field: SpinBox} }.
var _sources: Array[Dictionary] = []
## Last mouse position from input events (like the player's aim), so the
## check does not depend on how the viewport reports the OS cursor.
var _mouse := Vector2.INF
## Adds the tabs the first time they are needed (see fill_on_open).
var _fill := Callable()

@onready var _panel: PanelContainer = $Panel
@onready var _tabs: TabContainer = $Panel/Box/Tabs
@onready var _status: Label = $Panel/Box/Status
@onready var _freeze: CheckBox = $Panel/Box/Buttons/Freeze


func _ready() -> void:
	visible = false
	$Panel/Box/Buttons/Save.pressed.connect(save_all)
	$Panel/Box/Buttons/Revert.pressed.connect(revert_all)
	_freeze.toggled.connect(_on_freeze_toggled)


## Leaves the tabs to `fill` (it calls add_source) until the panel is first
## used: building them takes about a second, too long for a raid's start.
func fill_on_open(fill: Callable) -> void:
	_fill = fill


func _fill_once() -> void:
	if _fill.is_valid():
		var fill: Callable = _fill
		_fill = Callable()
		fill.call()


## Adds a tab for a live def loaded from res://data/<relative_path>.
func add_source(title: String, relative_path: String, def: Object, schema: Dictionary) -> void:
	var path: String = GameData.ROOT + relative_path
	var errors := PackedStringArray()
	var source := {
		"title": title,
		"path": path,
		"def": def,
		"schema": schema,
		"original": GameData.read_json(path, errors),
		"controls": { },
	}
	_sources.append(source)
	_tabs.add_child(_build_tab(source))


func toggle() -> void:
	_fill_once()
	visible = not visible
	if not visible and _freeze.button_pressed:
		_freeze.button_pressed = false


## True while the panel is open and the mouse is over it.
func wants_mouse() -> bool:
	return visible and _panel.get_global_rect().has_point(_mouse)


## Sets a field as if the user moved its control (also used by tests).
func set_value(title: String, field: String, value: float) -> void:
	_fill_once()
	for source: Dictionary in _sources:
		if source["title"] == title:
			(source["controls"][field] as SpinBox).value = value


func save_all() -> void:
	var saved := PackedStringArray()
	for source: Dictionary in _sources:
		var data: Dictionary = TuningFields.save_dict(
			source["original"],
			source["def"],
			source["schema"],
		)
		if data == source["original"]:
			continue
		var problem: String = TuningFields.write(source["path"], data, source["schema"])
		if problem != "":
			_status.text = "Not saved: " + problem
			return
		source["original"] = data
		saved.append(source["path"].get_file())
	_status.text = "Saved " + ", ".join(saved) if not saved.is_empty() else "Nothing changed"


func revert_all() -> void:
	for source: Dictionary in _sources:
		for field: String in source["controls"]:
			if source["original"].has(field):
				(source["controls"][field] as SpinBox).value = float(source["original"][field])
	_status.text = "Reverted to saved values"


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position
	if DevTools.on and event.is_action_pressed("debug_tuning"):
		toggle()
		get_viewport().set_input_as_handled()


func _build_tab(source: Dictionary) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = source["title"]
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 3
	scroll.add_child(grid)
	for field: String in TuningFields.numeric_fields(source["schema"]):
		_add_row(grid, source, field)
	return scroll


func _add_row(grid: GridContainer, source: Dictionary, field: String) -> void:
	var rule: Dictionary = source["schema"][field]
	var value: float = float(source["def"].get(field))
	var label := Label.new()
	label.text = field
	label.custom_minimum_size.x = LABEL_WIDTH
	label.clip_text = true
	label.tooltip_text = field
	grid.add_child(label)
	var slider := HSlider.new()
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	grid.add_child(slider)
	var box := SpinBox.new()
	box.custom_minimum_size.x = BOX_WIDTH
	slider.share(box) # Share first: sharing replaces the box's range with the slider's.
	_configure(box, rule, value)
	box.value = value
	box.allow_greater = not rule.has("max")
	box.get_line_edit().text_submitted.connect(
		func(_t: String) -> void:
			box.get_line_edit().release_focus(),
	)
	box.value_changed.connect(_on_value_changed.bind(source, field))
	grid.add_child(box)
	source["controls"][field] = box


func _configure(box: SpinBox, rule: Dictionary, value: float) -> void:
	var value_range: Vector2 = TuningFields.range_for(rule, value)
	var step: float = TuningFields.step_for(rule, value_range)
	box.step = step
	# Ranges snap to min + n * step, so align the min to the step grid; apply()
	# clamps back inside the schema's limits.
	box.min_value = floorf(value_range.x / step) * step
	box.max_value = value_range.y


func _on_value_changed(value: float, source: Dictionary, field: String) -> void:
	TuningFields.apply(source["def"], field, source["schema"][field], value)
	value_changed.emit(source["title"], field, value)


func _on_freeze_toggled(on: bool) -> void:
	get_tree().paused = on
