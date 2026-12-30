class_name PodSlot
extends RefCounted
## One slot on the pod screen or in the stash: one item id and a count no
## larger than the item's stack size (Stage 3b plan D2).

enum Place {
	POD,
	RECYCLER,
	GONE,
}

var uid: int = 0
var item_id: String = ""
var count: int = 0
var place: Place = Place.POD
## Gear only (Draft 76): the lines on this copy, by stat. The first two were
## rolled (GearRolls); a third was inherited from another piece.
var buffs := PackedStringArray()
## The grade of each line in `buffs`, 0 to GearRules.GRADES - 1.
var grades := PackedInt32Array()
## Gear only (Draft 88): made by the fabricator, so it cannot be used up to inherit.
var is_copy: bool = false
## Guns only (Draft 58): the mod item in each slot, in ModDef.SLOTS order ("" or
## missing for none), and the matching gun carried with it as a pair.
var mods := PackedStringArray()
var off_hand: PodSlot


static func make(slot_uid: int, id: String, amount: int) -> PodSlot:
	var slot := PodSlot.new()
	slot.uid = slot_uid
	slot.item_id = id
	slot.count = amount
	return slot


## The same slot again, buffs, mods and pair, back in the pod.
func copy() -> PodSlot:
	var same: PodSlot = make(uid, item_id, count)
	same.buffs = buffs.duplicate()
	same.grades = grades.duplicate()
	same.is_copy = is_copy
	same.mods = mods.duplicate()
	same.off_hand = off_hand.copy() if off_hand != null else null
	return same


## The grade of line `line`; the top one if nothing says.
func grade_of(line: int) -> int:
	return grades[line] if line < grades.size() else GearRules.GRADES - 1


func mod_in(slot: int) -> String:
	return mods[slot] if slot < mods.size() else ""


func set_mod(slot: int, id: String) -> void:
	if mods.size() <= slot:
		mods.resize(slot + 1)
	mods[slot] = id


## The ids of the mods on it.
func fitted() -> PackedStringArray:
	var on := PackedStringArray()
	for id: String in mods:
		if not id.is_empty():
			on.append(id)
	return on
