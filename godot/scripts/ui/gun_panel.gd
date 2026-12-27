class_name GunPanel
extends Panel
## One weapon slot on LOADOUT (Draft 58): the gun, its four mod slots and the
## second gun of a pair. A pair's guns each keep their own mods: 1ST and 2ND
## pick whose are shown.

const GUN_BOX := Rect2(6, 26, 292, 78)
const MODS := Vector2(6, 108)
const MOD_STEP := 56.0
const MOD_SIZE := Vector2(44, 40)
const OFF_BOX := Rect2(230, 108, 68, 40)
const NAME_Y := 150.0

## Whose mods are shown: 0 the first gun, 1 the second.
var hand: int = 0
var _tab: LoadoutTab
var _index: int = 0
var _title: Label
var _gun: LoadoutCell
var _off: LoadoutCell
var _mods: Array[LoadoutCell] = []
var _mod_names: Array[Label] = []
var _hands: Array[Button] = []


func setup(tab: LoadoutTab, index: int) -> void:
	_tab = tab
	_index = index
	_title = ScreenParts.styled(self, "", &"TitleS")
	_title.position = Vector2(8, 5)
	_gun = _add(LoadoutPlace.gun(index), GUN_BOX)
	for slot: int in ModDef.SLOTS.size():
		var at: Vector2 = MODS + Vector2(MOD_STEP * slot, 0)
		_mods.append(_add(LoadoutPlace.mod(index, slot), Rect2(at, MOD_SIZE)))
		_mod_names.append(_name("", Vector2(at.x, NAME_Y)))
	_off = _add(LoadoutPlace.off_hand(index), OFF_BOX)
	_name("2ND GUN", Vector2(OFF_BOX.position.x, NAME_Y))
	for k: int in 2:
		var button: Button = ScreenParts.button(
			self,
			["1ST", "2ND"][k],
			show_hand.bind(k),
			&"TabButton",
		)
		button.toggle_mode = true
		button.add_theme_font_override("font", UiStyle.font())
		button.add_theme_font_size_override("font_size", UiStyle.SMALL)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var face: StyleBoxFlat = get_theme_stylebox(state, &"TabButton").duplicate()
			face.set_content_margin_all(0.0)
			button.add_theme_stylebox_override(state, face)
		button.position = Vector2(222 + 39 * k, 3)
		button.size = Vector2(37, 20)
		_hands.append(button)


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
	var issued: PackedStringArray = _tab.screen.mothership_def.freebie_guns()
	var freebie: bool = _tab.screen.loadout.freebie
	var gun: PodSlot = _tab.screen.profile.guns[_index]
	if gun == null or gun.off_hand == null or freebie:
		hand = 0
	for k: int in 2:
		_hands[k].visible = not freebie and gun != null and gun.off_hand != null
		_hands[k].set_pressed_no_signal(k == hand)
	if freebie:
		_refresh_freebie(issued[_index] if _index < issued.size() else "")
	else:
		_refresh_own(gun)
	_refresh_off(null if freebie else gun)
	for slot: int in _mods.size():
		_refresh_mod(slot, null if freebie else gun)


func _refresh_freebie(id: String) -> void:
	var item: ItemDef = _tab.screen.catalog.item(id)
	_title.text = "WEAPON %d" % (_index + 1)
	if item != null:
		_title.text = "%s  ·  yours if you extract" % item.name.to_upper()
	_gun.text = "" if item != null else "NONE IN THE KIT"
	_gun.show_thing(GunLooks.picture(item), 3.0, LoadoutCell.FAINT_EDGE, _on(_gun))


func _refresh_own(gun: PodSlot) -> void:
	var catalog: ItemCatalog = _tab.screen.catalog
	_title.text = "WEAPON %d" % (_index + 1)
	_gun.text = "EMPTY" if gun == null else ""
	if gun == null:
		_gun.show_thing(null, 3.0, LoadoutCell.FAINT_EDGE, _on(_gun))
		return
	var item: ItemDef = catalog.item(gun.item_id)
	_title.text += "  ·  " + FitText.gun_name(gun, catalog)
	var paired: bool = gun.off_hand != null
	_gun.show_thing(GunLooks.picture(item), 3.0, Rarity.color(item.tier), _on(_gun), paired)


func _refresh_off(gun: PodSlot) -> void:
	var catalog: ItemCatalog = _tab.screen.catalog
	var second: PodSlot = gun.off_hand if gun != null else null
	var shut: bool = gun == null or not _tab.why_shut(_off.place).is_empty()
	_off.text = ""
	if second == null:
		_off.text = "2-HAND" if gun != null and not ModRules.can_pair(gun, catalog) else "SHUT"
		if not shut:
			_off.text = "+ PAIR"
	var item: ItemDef = catalog.item(second.item_id) if second != null else null
	var edge: Color = Rarity.color(item.tier) if item != null else LoadoutCell.FAINT_EDGE
	_off.modulate.a = 0.45 if shut else 1.0
	_off.show_thing(GunLooks.picture(item), 0.9, edge, _on(_off))


func _refresh_mod(slot: int, gun: PodSlot) -> void:
	var catalog: ItemCatalog = _tab.screen.catalog
	var box: LoadoutCell = _mods[slot]
	box.place.hand = hand
	var shut: bool = gun == null or not _tab.why_shut(box.place).is_empty()
	var mod: PodSlot = LoadoutEdit.held(_tab.screen.profile, box.place) if gun != null else null
	var item: ItemDef = catalog.item(mod.item_id) if mod != null else null
	var edge: Color = Rarity.color(item.tier) if item != null else LoadoutCell.FAINT_EDGE
	box.text = "SHUT" if shut else ""
	box.modulate.a = 0.45 if shut else 1.0
	box.show_thing(GunLooks.picture(item), 2.0, edge, _on(box))
	var flesh: bool = gun != null and catalog.gun(catalog.item(gun.item_id).weapon).flesh
	var name: String = ModDef.slot_name(slot, flesh)
	_mod_names[slot].text = "SPECIAL" if slot == ModDef.SIGNATURE else name


func _on(box: LoadoutCell) -> bool:
	return _tab.is_selected(box.place)


func _add(place: LoadoutPlace, box: Rect2) -> LoadoutCell:
	var made: LoadoutCell = LoadoutCell.make(_tab, place, box)
	_tab.watch(made)
	add_child(made)
	return made


func _name(text: String, at: Vector2) -> Label:
	var made: Label = ScreenParts.label(self, text, UiStyle.MUTE)
	made.position = at
	return made
