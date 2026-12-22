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
## Gear only: the random buffs this copy rolled (GearRolls), by stat.
var buffs := PackedStringArray()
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
	same.mods = mods.duplicate()
	same.off_hand = off_hand.copy() if off_hand != null else null
	return same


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
