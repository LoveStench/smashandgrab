class_name GearStats
extends RefCounted
## What a set of worn gear adds up to: one total per stat (GearRules.STATS). Of
## the same line only the best few count, any line of a build gives that build's
## small start once (Draft 76), and enough pieces of a set give its bonuses.

var worn: int = 0
var _totals: Dictionary[String, float] = { }


## What one piece gives by itself, without what its build or its set would add.
static func of_piece(piece: PodSlot, catalog: ItemCatalog) -> GearStats:
	return of([piece], catalog, false)


static func of(pieces: Array[PodSlot], catalog: ItemCatalog, together: bool = true) -> GearStats:
	var out := GearStats.new()
	var of_set: Dictionary[String, int] = { }
	var lines: Dictionary[String, Array] = { }
	for piece: PodSlot in pieces:
		var item: ItemDef = catalog.item(piece.item_id) if piece != null else null
		if item == null or item.kind != "gear":
			continue
		out.worn += 1
		of_set[item.gear_set] = of_set.get(item.gear_set, 0) + 1
		out.add(item.stat, item.amount)
		for k: int in piece.buffs.size():
			var stat: String = piece.buffs[k]
			var amount: float = catalog.gear.buff_amount(stat, item.tier, piece.grade_of(k))
			lines.get_or_add(stat, []).append(amount)
	out._add_lines(lines, catalog.gear)
	if together:
		out._add_starts(lines, catalog.gear)
		for id: String in of_set:
			var bonus: Dictionary = catalog.gear.set_bonus(id, of_set[id])
			for stat: String in bonus:
				out.add(stat, float(bonus[stat]))
	return out


func _add_lines(lines: Dictionary[String, Array], rules: GearRules) -> void:
	for stat: String in lines:
		var amounts: Array = lines[stat]
		amounts.sort()
		for amount: float in amounts.slice(-rules.most_alike):
			add(stat, amount)


func _add_starts(lines: Dictionary[String, Array], rules: GearRules) -> void:
	var begun: Dictionary[String, bool] = { }
	for stat: String in lines:
		begun[rules.build_of(stat)] = true
	for build: String in begun:
		var start: Dictionary = rules.builds.get(build, { })
		for stat: String in start:
			add(stat, float(start[stat]))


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
