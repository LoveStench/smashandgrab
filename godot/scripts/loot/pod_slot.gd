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


static func make(slot_uid: int, id: String, amount: int) -> PodSlot:
	var slot := PodSlot.new()
	slot.uid = slot_uid
	slot.item_id = id
	slot.count = amount
	return slot


## The same slot again, buffs and all, back in the pod.
func copy() -> PodSlot:
	var same: PodSlot = make(uid, item_id, count)
	same.buffs = buffs.duplicate()
	return same
