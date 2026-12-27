extends RefCounted
## Plays many modelled careers (dev balance tool): raids from economy_raid.gd,
## the real pod, recycler, shop prices, upgrade trees and part drops. Prints
## what a run brings in on each difficulty and when each milestone falls.

const POOL := 14
const CAREERS := 30
const HOURS := 30
const RAIDS_AN_HOUR := 12
## How often a raid is survived, and how often each difficulty is picked at
## each ritual level (the player plays about as hard as the altar offers).
const SURVIVES := { "easy": 0.85, "medium": 0.75, "hard": 0.65, "extreme": 0.5, "good_luck": 0.35 }
const PICKS: Array[Dictionary] = [
	{ "easy": 55, "medium": 45 },
	{ "easy": 20, "medium": 60, "hard": 20 },
	{ "medium": 40, "hard": 50, "extreme": 10 },
	{ "medium": 15, "hard": 55, "extreme": 30 },
	{ "hard": 45, "extreme": 45, "good_luck": 10 },
]
## Extractions before the quests of each tier are likely done.
const TIER_AFTER: Array[int] = [0, 3, 10, 22, 40]
## Rare lots a player wants each time the shops change, besides the epic one.
const RARES_WANTED := 2
## What a player rebuilds after a death: the uncommon step up, then a rare
## set once tier 3 is open.
const KITS: Array[Dictionary] = [
	{ "scrap_plating": 17, "servo_motor": 9, "catalyst_ampoule": 1 },
	{ "scrap_plating": 18, "servo_motor": 11, "gyro_core": 4, "volatile_isotope": 1 },
]

var _raids: RefCounted
var _catalog: ItemCatalog
var _shops: ShopDef = GameData.shops()
var _pods: PodDef = GameData.pod()
var _rituals: RitualDef = GameData.rituals()
var _trees: Array[TreeDef] = GameData.progression().trees
var _nest: EnemyDef = GameData.enemy("nest")
var _pool: Dictionary[String, Array] = { }
var _rng := RandomNumberGenerator.new()


func report() -> void:
	var here: String = (get_script() as GDScript).resource_path.get_base_dir()
	_raids = load(here.path_join("economy_raid.gd")).new(1)
	_catalog = _raids.catalog
	_rng.seed = 5
	print("-- a run on each difficulty (bits, items at full value, kills, nests)")
	for difficulty: DifficultyDef in _raids.difficulties:
		_fill_pool(difficulty)
	var milestones: Dictionary[String, PackedFloat32Array] = { }
	var spent: Dictionary[String, float] = { }
	for k: int in CAREERS:
		_career(milestones, spent)
	for sockets: int in [2, 4]:
		print("-- a perfect epic set, %d implants: %.2fx" % [sockets, _gear_power(sockets)])
	print("-- milestones (mean hours, how many of %d careers got there)" % CAREERS)
	for name: String in milestones:
		print("%-24s %5.1f h  %d" % [name, _mean(milestones[name]), milestones[name].size()])
	print("-- bits a career, mean over ", HOURS, " hours")
	for name: String in spent:
		print("%-24s %8.0f" % [name, spent[name] / CAREERS])


func _fill_pool(difficulty: DifficultyDef) -> void:
	_pool[difficulty.id] = []
	var sums := PackedFloat32Array([0, 0, 0, 0])
	for k: int in POOL:
		var run: Dictionary = _raids.play(difficulty, { "excluded": [], "ritual": 0, "misses": 0 })
		_pool[difficulty.id].append(run)
		sums[0] += run["bits"]
		sums[1] += _value(run["items"])
		sums[2] += run["kills"]
		sums[3] += run["nests"]
	print(
		"%-10s bits %5.0f  items %5.0f  kills %4.0f  nests %.1f"
		% [difficulty.id, sums[0] / POOL, sums[1] / POOL, sums[2] / POOL, sums[3] / POOL]
	)


## The Stage 9 yardstick: damage x fire rate x health x armour of a set whose
## every buff is the best for power. Implant effects are not counted.
func _gear_power(sockets: int) -> float:
	var damage: float = _catalog.gear.buff_amount("damage", Rarity.EPIC) * (1 + sockets)
	var health: float = _catalog.gear.buff_amount("max_health", Rarity.EPIC) * (2 + sockets)
	var rate: float = _catalog.item("gauntlets_epic").amount
	var armour: float = _catalog.item("armour_epic").amount
	return (1.0 + damage) * (1.0 + rate) * (1.0 + health / 100.0) / (1.0 - armour)


func _value(items: Dictionary) -> float:
	var total: float = 0.0
	for id: String in items:
		var item: ItemDef = _catalog.item(id)
		if not item.is_run_power():
			total += item.recycle_bits * int(items[id])
	return total


func _mean(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for value: float in values:
		total += value
	return total / maxf(values.size(), 1.0)


func _career(
	milestones: Dictionary[String, PackedFloat32Array],
	spent: Dictionary[String, float],
) -> void:
	var state := {
		"bits": 0.0,
		"stash": { },
		"owned": { },
		"extracts": 0,
		"kits": 0,
		"level": 0,
		"misses": 0,
		"parts": 0,
		"milestones": milestones,
		"spent": spent,
	}
	for raid: int in HOURS * RAIDS_AN_HOUR:
		state["hour"] = float(raid + 1) / RAIDS_AN_HOUR
		if raid % (RAIDS_AN_HOUR * _shops.window_seconds / 3600) == 0:
			state["epic_lot"] = true
			state["rare_lots"] = RARES_WANTED
		var id: String = DifficultyDef.roll_mix(PICKS[state["level"]], _rng)
		if _rng.randf() > float(SURVIVES[id]):
			_rebuild_kit(state)
			continue
		state["extracts"] += 1
		var run: Dictionary = _pool[id][_rng.randi() % POOL]
		_note(spent, "in: raid bits", run["bits"])
		state["bits"] += run["bits"]
		_bring_home(state, run["items"])
		_ritual(state, id, run["nests"])
		_buy_upgrades(state)
		_buy_lots(state)
	_note(spent, "left at the end", state["bits"])


## The pod: the most valuable stacks go home, the rest is recycled. Parts are
## kept; everything else is sold to a shop.
func _bring_home(state: Dictionary, items: Dictionary) -> void:
	var slots: Array[PodSlot] = PodRules.slots_for(items, _catalog)
	slots.sort_custom(
		func(a: PodSlot, b: PodSlot) -> bool:
			return _worth(a) > _worth(b),
	)
	var room: int = _pods.pod_capacity
	for id: String in state["owned"]:
		room += int(state["owned"][id].get("pod_slots", 0))
	for k: int in slots.size():
		var item: ItemDef = _catalog.item(slots[k].item_id)
		if k >= room:
			_earn(state, "in: pod recycler", _worth(slots[k]) * _pods.recycle_rate)
		elif item.kind == "component" and _held(state, item.id) < 60:
			state["stash"][item.id] = _held(state, item.id) + slots[k].count
		elif item.kind != "monster_part":
			_earn(state, "in: sold to shops", _worth(slots[k]) * _shops.sell_rate)


func _held(state: Dictionary, id: String) -> int:
	return int((state["stash"] as Dictionary).get(id, 0))


func _worth(slot: PodSlot) -> float:
	return _catalog.item(slot.item_id).recycle_bits * slot.count


func _earn(state: Dictionary, name: String, amount: float) -> void:
	state["bits"] += amount
	_note(state["spent"], name, amount)


func _note(spent: Dictionary[String, float], name: String, amount: float) -> void:
	spent[name] = spent.get(name, 0.0) + amount


func _ritual(state: Dictionary, difficulty: String, nests: int) -> void:
	var level: int = state["level"]
	if level >= _rituals.last_major():
		return
	var def: DifficultyDef = DifficultyDef.find(_raids.difficulties, difficulty)
	var drops := PartDrops.new(_rituals, _catalog, def, level, state["misses"], _rng.randi())
	var needed: Dictionary = _rituals.major_at(level + 1)
	var got: int = 0
	for k: int in nests:
		var id: String = drops.roll(_nest, "flesh")
		if not id.is_empty() and _catalog.item(id).tier >= Rarity.index(str(needed["rarity"])):
			got += 1
	state["misses"] = 0 if got > 0 else state["misses"] + 1
	state["parts"] += got
	if state["parts"] >= int(needed["cost"]):
		state["parts"] = 0
		state["level"] = level + 1
		_mark(state, "Major ritual %d" % (level + 1))


func _mark(state: Dictionary, name: String) -> void:
	var milestones: Dictionary[String, PackedFloat32Array] = state["milestones"]
	var hours: PackedFloat32Array = milestones.get(name, PackedFloat32Array())
	hours.append(state["hour"])
	milestones[name] = hours


func _open_tier(state: Dictionary) -> int:
	var tier: int = 0
	for needed: int in TIER_AFTER:
		tier += 1 if state["extracts"] >= needed else 0
	return tier


func _buy_upgrades(state: Dictionary) -> void:
	for tree: TreeDef in _trees:
		for node: UpgradeNode in tree.nodes:
			if state["owned"].has(node.id):
				continue
			if (
				node.tier > _open_tier(state)
				or not _pay(state, node.parts, node.bits, "out: upgrades")
			):
				break
			state["owned"][node.id] = { node.effect: node.amount }
			if node == tree.nodes[-1]:
				_mark(state, "all of " + tree.id)
	_mark_tiers(state)


func _mark_tiers(state: Dictionary) -> void:
	for tier: int in range(1, 6):
		var name: String = "every tier %d upgrade" % tier
		if state.has(name):
			continue
		var missing: int = 0
		for tree: TreeDef in _trees:
			for node: UpgradeNode in tree.nodes:
				missing += 1 if node.tier == tier and not state["owned"].has(node.id) else 0
		if missing == 0:
			state[name] = true
			_mark(state, name)


## Upgrades come first; a lot is bought with what is left. A complete gun
## stands for every lot.
func _buy_lots(state: Dictionary) -> void:
	var epic: int = ShopRules.price(_shops, _catalog.item("minigun"))
	var rare: int = ShopRules.price(_shops, _catalog.item("rifle"))
	if state["epic_lot"] and state["bits"] >= epic:
		state["epic_lot"] = false
		_note(state["spent"], "epic lots bought (count)", 1)
		_spend(state, "out: shop lots", epic)
	while state["rare_lots"] > 0 and state["bits"] >= rare:
		state["rare_lots"] -= 1
		_spend(state, "out: shop lots", rare)


func _spend(state: Dictionary, reason: String, cost: float) -> void:
	state["bits"] -= cost
	_note(state["spent"], reason, cost)


func _rebuild_kit(state: Dictionary) -> void:
	var kit: Dictionary = KITS[1 if _open_tier(state) >= 3 else 0]
	if _pay(state, kit, 0, "out: kits after a death"):
		state["kits"] += 1
	else:
		_note(state["spent"], "deaths on the freebie kit", 1)


## Pays `bits` and `parts`, buying the common and uncommon parts it lacks
## from the shops. False (and nothing paid) if it cannot.
func _pay(state: Dictionary, parts: Dictionary, bits: int, reason: String) -> bool:
	var cost: float = bits
	for id: String in parts:
		var short: int = maxi(int(parts[id]) - _held(state, id), 0)
		if short > 0 and _catalog.item(id).tier > Rarity.UNCOMMON:
			return false
		cost += short * ShopRules.price(_shops, _catalog.item(id))
	if state["bits"] < cost:
		return false
	_spend(state, reason, cost)
	for id: String in parts:
		state["stash"][id] = maxi(_held(state, id) - int(parts[id]), 0)
	return true
