class_name GearStats
extends RefCounted
## What a set of worn gear adds up to: one total per stat (GearRules.STATS).

var worn: int = 0
var _totals: Dictionary[String, float] = { }


static func of(pieces: Array[PodSlot], catalog: ItemCatalog) -> GearStats:
	var out := GearStats.new()
	for piece: PodSlot in pieces:
		var item: ItemDef = catalog.item(piece.item_id) if piece != null else null
		if item == null or item.kind != "gear":
			continue
		out.worn += 1
		out.add(item.stat, item.amount)
		for stat: String in piece.buffs:
			out.add(stat, catalog.gear.buff_amount(stat, item.tier))
	return out


func add(stat: String, amount: float) -> void:
	_totals[stat] = total(stat) + amount


func total(stat: String) -> float:
	return _totals.get(stat, 0.0)


## Every total as text, in GearRules.STATS order.
func lines() -> PackedStringArray:
	var out := PackedStringArray()
	for stat: String in GearRules.STATS:
		if total(stat) > 0.0:
			out.append(GearRules.stat_text(stat, total(stat)))
	return out
