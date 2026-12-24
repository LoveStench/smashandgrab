class_name RaidHaul
extends RefCounted
## What the player carries out of a raid (DESIGN §9): carried bits and
## take-home item stacks, with unlimited room. Run power never lands here.
## Death loses all of it; extraction hands it on (run end panel, then the pod
## screen in 3b).

var bits: int = 0
## Take-home item id -> count, in pickup order.
var items: Dictionary[String, int] = { }


func add_item(item_id: String, amount: int) -> void:
	if amount > 0 and not item_id.is_empty():
		items[item_id] = items.get(item_id, 0) + amount


func add_bits(amount: int) -> void:
	bits += maxi(amount, 0)


## Spends `amount` carried bits. False (and nothing spent) if short or the
## amount is not positive.
func spend_bits(amount: int) -> bool:
	if amount <= 0 or amount > bits:
		return false
	bits -= amount
	return true


## Bits plus the recycle value of every carried item (run end panel, run log).
func value(catalog: ItemCatalog) -> int:
	return bits + item_value(catalog)


## The recycle value of the carried items alone, without bits (the HUD's
## HAUL, kit playtest).
func item_value(catalog: ItemCatalog) -> int:
	var total: int = 0
	for item_id: String in items:
		var def: ItemDef = catalog.item(item_id)
		if def != null:
			total += def.recycle_bits * items[item_id]
	return total


func item_count() -> int:
	var total: int = 0
	for item_id: String in items:
		total += items[item_id]
	return total


## How many carried items are of `kind`.
func count_of_kind(kind: String, catalog: ItemCatalog) -> int:
	var total: int = 0
	for item_id: String in items:
		var def: ItemDef = catalog.item(item_id)
		if def != null and def.kind == kind:
			total += items[item_id]
	return total


func is_empty() -> bool:
	return bits == 0 and items.is_empty()


## A copy of what is carried now (the run end keeps one before a death
## empties the haul).
func snapshot() -> RaidHaul:
	var copy := RaidHaul.new()
	copy.bits = bits
	copy.items = items.duplicate()
	return copy


## Death: everything carried is lost.
func lose() -> void:
	bits = 0
	items.clear()
