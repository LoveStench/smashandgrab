class_name CannonReadout
extends PanelContainer
## The readout of the hulk under the cannon's reticle (DESIGN §2, Draft 43):
## its name (with the quest marker), biomes, size, difficulty in its colour,
## and best loot. Placeholder UI, top right of the cannon view.

const INK := Color("ebe7de")
const MUTE := Color("cfcac0")
const FAINT := Color("6f6c66")
const SCAN := Color("35d6a9")
const SCANS := 4
## Biomes, size, difficulty, who called it (rituals only), best loot.
const ROWS := 5

var _title: Label
var _quest: Label
var _rows: Array[Label] = []
var _scans: Array[Label] = []


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_title = _label(head, 20, INK)
	_quest = _label(head, 16, Rarity.QUEST_COLOR)
	_quest.text = "▲ QUEST"
	for k: int in ROWS:
		_rows.append(_label(box, 13, MUTE))
	for k: int in SCANS:
		var line: Label = _label(box, 12, SCAN)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(272, 0)
		_scans.append(line)


## `scans` are the lines the Spacers sell: faint while not bought ("" ends).
func show_hulk(
	hulk: HulkDef,
	lines: PackedStringArray,
	has_quest: bool,
	scans := PackedStringArray(),
) -> void:
	for k: int in _scans.size():
		_scans[k].visible = k < scans.size()
		_scans[k].text = scans[k] if k < scans.size() else ""
		var locked: bool = _scans[k].text.ends_with(HulkReadout.LOCKED)
		_scans[k].add_theme_color_override("font_color", FAINT if locked else SCAN)
	_title.text = hulk.name.to_upper()
	_quest.visible = has_quest
	for k: int in _rows.size():
		_rows[k].text = lines[k] if k < lines.size() else ""
		_rows[k].visible = k < lines.size()
	_rows[2].add_theme_color_override("font_color", Color(hulk.difficulty.color))
	show()


func title_text() -> String:
	return _title.text


func quest_shown() -> bool:
	return _quest.visible


func row_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for row: Label in _rows:
		out.append(row.text)
	return out


func scan_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for line: Label in _scans:
		if line.visible:
			out.append(line.text)
	return out


func _label(parent: Node, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	parent.add_child(label)
	return label
