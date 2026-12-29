class_name GunPanel
extends Control
## One weapon slot on the LAUNCH BAY (Drafts 58 and 70): the gun on a dark plate
## with its rarity along the foot, and on it a box for each mod slot you have
## open. A gun that can be paired has a small box for its twin; a pair's guns keep
## their own mods, and the number beside it says whose are shown.

const GUN_BOX := Rect2(0, 0, 240, 56)
const MOD_TOP := 6.0
const MOD_RIGHT := 236.0
const MOD_GAP := 2.0
const MOD_TALL := 40.0
## With every slot open the boxes are this narrow, so the gun keeps its place.
const MOD_TIGHT := 30.0
const OFF_BOX := Rect2(2, 2, 22, 22)
const HAND_BOX := Rect2(26, 2, 22, 22)
const GUN_LEFT := 6.0
const GUN_WIDE := 112.0

## Whose mods are shown: 0 the first gun, 1 the second.
var hand: int = 0
var _tab: KitPanel
var _index: int = 0
var _gun: LoadoutCell
var _off: LoadoutCell
var _mods: Array[LoadoutCell] = []
var _hand: FaceButton


func setup(tab: KitPanel, index: int) -> void:
	_tab = tab
	_index = index
	_gun = _add(LoadoutPlace.gun(index), GUN_BOX)
	for slot: int in ModDef.SLOTS.size():
		_mods.append(_add(LoadoutPlace.mod(index, slot), Rect2(0, MOD_TOP, 40, MOD_TALL)))
	_off = _add(LoadoutPlace.off_hand(index), OFF_BOX)
	_hand = FaceButton.make(self, HAND_BOX, swap_hand, _draw_hand)


func gun_cell() -> LoadoutCell:
	return _gun


func off_cell() -> LoadoutCell:
	return _off


func mod_cell(slot: int) -> LoadoutCell:
	return _mods[slot]


func hand_button() -> Button:
	return _hand


func cells() -> Array[LoadoutCell]:
	var all: Array[LoadoutCell] = [_gun, _off]
	all.append_array(_mods)
	return all


## Shows the other gun's mods.
func swap_hand() -> void:
	hand = 1 - hand
	_tab.screen.play(&"ui_select")
	_tab.clear_selection()


func refresh() -> void:
	var freebie: bool = _tab.screen.loadout.freebie
	var gun: PodSlot = null if freebie else _tab.screen.profile.guns[_index]
	var paired: bool = gun != null and gun.off_hand != null
	if not paired:
		hand = 0
	_hand.visible = paired
	_hand.queue_redraw()
	var id: String = gun.item_id if gun != null else ""
	if freebie:
		var issued: PackedStringArray = _tab.screen.mothership_def.freebie_guns()
		id = issued[_index] if _index < issued.size() else ""
	_off.visible = gun != null and _tab.why_shut(_off.place).is_empty()
	_gun.show_gun(_tab.screen.catalog.item(id), _on(_gun), paired, GUN_LEFT)
	if _off.visible:
		var twin: ItemDef = _tab.screen.catalog.item(gun.off_hand.item_id) if paired else null
		_off.show_mark("dual", Rarity.color(twin.tier) if twin != null else UiStyle.SEAM, _on(_off))
	_place_mods(gun)


func _place_mods(gun: PodSlot) -> void:
	var open: Array[LoadoutCell] = []
	for box: LoadoutCell in _mods:
		box.place.hand = hand
		box.visible = gun != null and _tab.why_shut(box.place).is_empty()
		if box.visible:
			open.append(box)
	var room: float = MOD_RIGHT - GUN_LEFT - GUN_WIDE
	var wide: float = 40.0
	var step: float = wide + MOD_GAP
	if open.size() * step > room:
		wide = MOD_TIGHT
		step = MOD_TIGHT
	var x: float = MOD_RIGHT - open.size() * step
	for box: LoadoutCell in open:
		box.position.x = x
		box.size.x = wide
		x += step
		var mod: PodSlot = LoadoutEdit.held(_tab.screen.profile, box.place)
		box.show_item(_tab.screen.catalog.item(mod.item_id) if mod != null else null, _on(box))


func _draw_hand(it: FaceButton) -> void:
	it.draw_rect(it.area(), UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON)
	Ink.say(it, str(hand + 1), it.area(), &"Label", UiStyle.PAPER, Ink.CENTRE)


func _on(box: LoadoutCell) -> bool:
	return _tab.is_selected(box.place)


func _add(place: LoadoutPlace, box: Rect2) -> LoadoutCell:
	var made: LoadoutCell = LoadoutCell.make(_tab, place, box)
	_tab.watch(made)
	add_child(made)
	return made
