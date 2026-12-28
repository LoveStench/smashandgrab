class_name GunPanel
extends Control
## One weapon slot on LOAD UP (Drafts 58 and 67): the gun big, and under it the
## mod slots you have open and, for a gun that can be paired, its twin. A pair's
## guns each keep their own mods: 1ST and 2ND pick whose are shown.

const GUN_BOX := Rect2(0, 0, 246, 78)
const MODS := Vector2(0, 82)
const MOD_SIZE := Vector2(40, 40)
const MOD_STEP := 44.0
const OFF_BOX := Rect2(178, 82, 68, 40)
const HAND_X: Array[float] = [168.0, 207.0]

## Whose mods are shown: 0 the first gun, 1 the second.
var hand: int = 0
var _tab: KitPanel
var _index: int = 0
var _title: Label
var _gun: LoadoutCell
var _off: LoadoutCell
var _mods: Array[LoadoutCell] = []
var _hands: Array[Button] = []


func setup(tab: KitPanel, index: int) -> void:
	_tab = tab
	_index = index
	_gun = _add(LoadoutPlace.gun(index), GUN_BOX)
	for slot: int in ModDef.SLOTS.size():
		var at: Vector2 = MODS + Vector2(MOD_STEP * slot, 0)
		_mods.append(_add(LoadoutPlace.mod(index, slot), Rect2(at, MOD_SIZE)))
	_off = _add(LoadoutPlace.off_hand(index), OFF_BOX)
	_title = ScreenParts.label(self, "", UiStyle.MUTE)
	_title.position = Vector2(8, 3)
	for k: int in 2:
		_hands.append(_hand_button(k))


func _hand_button(k: int) -> Button:
	var made: Button = ScreenParts.button(self, ["1ST", "2ND"][k], show_hand.bind(k), &"TabButton")
	made.toggle_mode = true
	made.add_theme_font_override("font", UiStyle.font())
	made.add_theme_font_size_override("font_size", UiStyle.SMALL)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var face: StyleBoxFlat = get_theme_stylebox(state, &"TabButton").duplicate()
		face.set_content_margin_all(0.0)
		made.add_theme_stylebox_override(state, face)
	made.position = Vector2(HAND_X[k], 3)
	made.size = Vector2(36, 20)
	return made


func gun_cell() -> LoadoutCell:
	return _gun


func off_cell() -> LoadoutCell:
	return _off


func mod_cell(slot: int) -> LoadoutCell:
	return _mods[slot]


func title() -> String:
	return _title.text


func cells() -> Array[LoadoutCell]:
	var all: Array[LoadoutCell] = [_gun, _off]
	all.append_array(_mods)
	return all


## Shows the first or second gun's mods.
func show_hand(which: int) -> void:
	hand = which
	_tab.screen.play(&"ui_select")
	_tab.clear_selection()


func refresh() -> void:
	var freebie: bool = _tab.screen.loadout.freebie
	var gun: PodSlot = null if freebie else _tab.screen.profile.guns[_index]
	var paired: bool = gun != null and gun.off_hand != null
	if not paired:
		hand = 0
	for k: int in 2:
		_hands[k].visible = paired
		_hands[k].set_pressed_no_signal(k == hand)
	if freebie:
		var issued: PackedStringArray = _tab.screen.mothership_def.freebie_guns()
		_show_gun(issued[_index] if _index < issued.size() else "", false, "none in the kit")
	else:
		_show_gun(gun.item_id if gun != null else "", paired, "empty: click to choose")
	_refresh_off(gun)
	for slot: int in _mods.size():
		_refresh_mod(slot, gun)


func _show_gun(id: String, paired: bool, empty: String) -> void:
	var item: ItemDef = _tab.screen.catalog.item(id)
	_gun.text = empty if item == null else ""
	_title.text = str(_index + 1)
	var edge: Color = LoadoutCell.FAINT_EDGE
	if item != null:
		_title.text += "  %s%s" % [item.name.to_upper(), " x2" if paired else ""]
		edge = Rarity.color(item.tier)
	_gun.show_thing(GunLooks.picture(item), 3.0, edge, _on(_gun), paired)
	_gun.place_picture(Vector2(0, 3))


func _refresh_off(gun: PodSlot) -> void:
	_off.visible = gun != null and _tab.why_shut(_off.place).is_empty()
	if not _off.visible:
		return
	var second: PodSlot = gun.off_hand
	var item: ItemDef = _tab.screen.catalog.item(second.item_id) if second != null else null
	var edge: Color = Rarity.color(item.tier) if item != null else LoadoutCell.FAINT_EDGE
	_off.text = "+ PAIR" if second == null else ""
	_off.show_thing(GunLooks.picture(item), 1.0, edge, _on(_off))


func _refresh_mod(slot: int, gun: PodSlot) -> void:
	var catalog: ItemCatalog = _tab.screen.catalog
	var box: LoadoutCell = _mods[slot]
	box.place.hand = hand
	box.visible = gun != null and _tab.why_shut(box.place).is_empty()
	if not box.visible:
		return
	var mod: PodSlot = LoadoutEdit.held(_tab.screen.profile, box.place)
	var item: ItemDef = catalog.item(mod.item_id) if mod != null else null
	var edge: Color = Rarity.color(item.tier) if item != null else LoadoutCell.FAINT_EDGE
	var flesh: bool = catalog.gun(catalog.item(gun.item_id).weapon).flesh
	box.text = "" if item != null else _short(slot, flesh)
	box.show_thing(GunLooks.picture(item), 2.0, edge, _on(box))


## The slot's name in a 40 pixel box, on two lines if it needs them.
static func _short(slot: int, flesh: bool) -> String:
	var name: String = "SPECIAL" if slot == ModDef.SIGNATURE else ModDef.slot_name(slot, flesh)
	name = name.to_lower()
	return name if name.length() <= 5 else name.substr(0, 3) + "-\n" + name.substr(3)


func _on(box: LoadoutCell) -> bool:
	return _tab.is_selected(box.place)


func _add(place: LoadoutPlace, box: Rect2) -> LoadoutCell:
	var made: LoadoutCell = LoadoutCell.make(_tab, place, box)
	_tab.watch(made)
	add_child(made)
	return made
