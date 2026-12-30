class_name CannonReadout
extends PanelContainer
## The readout of the hulk under the cannon's reticle (DESIGN §2, Draft 43):
## a paper ticket with its name (and a QUEST mark), biomes, size, difficulty
## on a block of its colour, and best loot. Top right of the cannon view.

const SCANS := 4
## Biomes, size, difficulty, who called it (rituals only), best loot.
const ROWS := 6
## The prize and the infestation, explained.
const TIPS := 2

var _title: Label
var _quest: Label
var _rows: Array[Label] = []
var _scans: Array[Label] = []
var _tips: Array[Label] = []


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	add_child(box)
	var head: HBoxContainer = ScreenParts.row(box)
	_title = ScreenParts.styled(head, "", &"PaperTitleM")
	_quest = ScreenParts.chip(head, "BOUNTY", UiStyle.QUEST)
	for k: int in ROWS:
		_rows.append(ScreenParts.styled(box, "", &"PaperText"))
	for k: int in TIPS:
		_tips.append(_wrapping(box))
	for k: int in SCANS:
		_scans.append(_wrapping(box))


func _wrapping(box: VBoxContainer) -> Label:
	var line: Label = ScreenParts.styled(box, "", &"PaperText", true)
	line.custom_minimum_size = Vector2(264, 0)
	return line


## `scans` are the lines the Spacers sell: faint while not bought ("" ends).
func show_hulk(
	hulk: HulkDef,
	lines: PackedStringArray,
	has_quest: bool,
	scans := PackedStringArray(),
	tips := PackedStringArray(),
) -> void:
	for k: int in _tips.size():
		_tips[k].visible = k < tips.size()
		_tips[k].text = tips[k] if k < tips.size() else ""
	for k: int in _scans.size():
		_scans[k].visible = k < scans.size()
		_scans[k].text = scans[k] if k < scans.size() else ""
		var locked: bool = _scans[k].text.ends_with(HulkReadout.LOCKED)
		_scans[k].theme_type_variation = &"PaperMuteText" if locked else &"PaperText"
	_title.text = hulk.name.to_upper()
	_quest.visible = has_quest
	for k: int in _rows.size():
		_rows[k].text = lines[k] if k < lines.size() else ""
		_rows[k].visible = k < lines.size()
	ScreenParts.paint_chip(_rows[2], Color(hulk.difficulty.color))
	_rows[2].size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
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


func tip_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for line: Label in _tips:
		if line.visible:
			out.append(line.text)
	return out


func scan_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for line: Label in _scans:
		if line.visible:
			out.append(line.text)
	return out
