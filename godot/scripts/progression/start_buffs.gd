class_name StartBuffs
extends RefCounted
## The run-start buffs picked at the cannon (Draft 51): one stack of a raid
## buff per slot the Spacers sold you, no kind twice, `price` bits each. The
## pick is part of the loadout, free to change until the launch pays for it.

enum Pick {
	ADDED,
	REMOVED,
	NO_SLOT,
	LOCKED,
	SHORT,
}

var picked: Array[String] = []
var slots: int = 0
var price: int = 0
## The buff ids those slots brought with them.
var stock := PackedStringArray()


func cost() -> int:
	return picked.size() * price


## Picks `id`, or puts it back if it is picked. `bits` is what is left to
## spend besides the buffs already picked.
func toggle(id: String, bits: int) -> Pick:
	if picked.has(id):
		picked.erase(id)
		return Pick.REMOVED
	if not stock.has(id):
		return Pick.LOCKED
	if picked.size() >= slots:
		return Pick.NO_SLOT
	if bits < price:
		return Pick.SHORT
	picked.append(id)
	return Pick.ADDED


## Drops the newest picks until they fit the slots and `bits`.
func trim(bits: int) -> void:
	while not picked.is_empty() and (picked.size() > slots or cost() > bits):
		picked.pop_back()


## The buffs as the raid holds them: one stack each, in their own slots.
func to_run(defs: Array[BuffDef]) -> RunBuffs:
	var buffs := RunBuffs.new(defs, maxi(slots, 1), 1)
	for id: String in picked:
		buffs.add(id)
	return buffs
