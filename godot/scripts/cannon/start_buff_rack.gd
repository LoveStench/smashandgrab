class_name StartBuffRack
extends PanelContainer
## The run-start buffs at the cannon (Draft 51): what is picked in each slot,
## and the six buffs with their keys. The mouse aims the cannon, so the keys
## 1 to 6 pick. Hidden where there is no loadout to pick into (tests).

const KEYS := 6

var _picks: StartBuffs
var _loadout: Loadout
var _bits: int = 0
var _numbers: ProgressionDef
var _defs: Dictionary[String, BuffDef] = { }
var _box: VBoxContainer


func setup(loadout: Loadout, numbers: ProgressionDef, defs: Array[BuffDef], bits: int) -> void:
	visible = loadout != null and not numbers.start_buffs.is_empty()
	if not visible:
		return
	_loadout = loadout
	_picks = loadout.start_buffs
	_numbers = numbers
	_bits = bits
	for def: BuffDef in defs:
		_defs[def.id] = def
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	add_child(_box)
	_redraw()


## Key `index` (0 to 5): picks that buff or puts it back. False if refused.
func press(index: int) -> bool:
	if _picks == null or index >= _numbers.all_buffs().size():
		return false
	var left: int = _bits - _loadout.cost()
	var result: StartBuffs.Pick = _picks.toggle(_numbers.all_buffs()[index], left)
	_redraw()
	return result == StartBuffs.Pick.ADDED or result == StartBuffs.Pick.REMOVED


func head_text() -> String:
	return (_box.get_child(0) as Label).text


func _redraw() -> void:
	ScreenParts.clear(_box)
	var head: String = "BUFFS"
	head += " · %d bits each" % _picks.price if _picks.cost() == 0 else " · -%d bits at launch" % _picks.cost()
	ScreenParts.styled(_box, head, &"TitleS")
	var slots := PackedStringArray()
	for k: int in _numbers.start_buffs.size():
		if k < _picks.picked.size():
			slots.append("[%s]" % _defs[_picks.picked[k]].label(1))
		else:
			slots.append("[empty]" if k < _picks.slots else "[locked]")
	ScreenParts.label(
		_box,
		" ".join(slots),
		UiStyle.PAPER if not _picks.picked.is_empty() else UiStyle.MUTE,
	)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	_box.add_child(grid)
	var ids: PackedStringArray = _numbers.all_buffs()
	for k: int in ids.size():
		_row(grid, k, ids[k])
	if _picks.slots == 0:
		ScreenParts.label(_box, "The Spacers sell the slots", UiStyle.MUTE)


## A key and its buff. One you have picked is on yellow, like a picked item.
func _row(grid: GridContainer, k: int, id: String) -> void:
	var words: String = "%d  %s" % [k + 1, _defs[id].label(1)]
	if _picks.picked.has(id):
		ScreenParts.chip(grid, words, UiStyle.BRAND)
		return
	var stocked: bool = _picks.stock.has(id)
	ScreenParts.label(grid, words, UiStyle.PAPER if stocked else UiStyle.BLOCKED_TEXT)
