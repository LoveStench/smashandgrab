extends "economy_career.gd"
## The same career at a fixed success rate (dev balance tool): how long each thing
## takes for a player who gets out of 100% of raids, 90%, and so on down. Real quests,
## ritual costs, hulk odds, part drops, upgrades and Scorpion recipes; the raids are
## economy_raid.gd's. Headless, from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd -- sweep 100 50 10
## `once` makes a HUNTED hulk good for one launch only; `any` takes any hulk on offer, not
## the hardest; `called` never lets a Scorpion met by chance be killed. Each rate prints a line of JSON.

const PLAYERS := 60
## Modelled raids of each kind to draw from.
const RAIDS := 16
const MAX_HOURS := 500.0
## Seconds from the run logs (28 December to 1 January): a raid won, how much longer with the
## Scorpion in it, a raid lost, and on the ship between two raids.
const WIN := { "easy": 150.0, "medium": 190.0, "hard": 200.0, "extreme": 220.0, "good_luck": 220.0 }
const HUNT_EXTRA := 25.0
const LOSS := 80.0
const SHIP := 90.0
## Share of a won raid's kills made before dying in a lost one.
const LOST_KILLS := 0.5
## Share of the parts big creatures leave that come home, so Extreme brings 3.4 a raid as
## in the logs: the model kills more brutes than anyone does.
const BIG_PICKED := 0.5
const SET_PIECES: Array[String] = [
	"scorpion_hood",
	"scorpion_carapace",
	"scorpion_grips",
	"scorpion_legs",
]
const BIOMES: Array[String] = ["industrial", "science", "flesh"]

var _progression: ProgressionContent = GameData.progression()
var _offers: OfferDef = GameData.offer()
var _scorpion: ScorpionDef = GameData.scorpion()
var _once: bool = false
var _any: bool = false
var _called: bool = false


func sweep(args: PackedStringArray) -> void:
	_raids = load(
		(get_script() as GDScript).resource_path.get_base_dir().path_join("economy_raid.gd")
	).new(1)
	_catalog = _raids.catalog
	_once = args.has("once")
	_any = args.has("any")
	_called = args.has("called")
	for arg: String in args:
		if not arg.is_valid_int():
			continue
		_rng.seed = 5
		var marks: Dictionary = { }
		for k: int in PLAYERS:
			_play(arg.to_int() / 100.0, marks)
		print(
			"SWEEP ",
			JSON.stringify(
				{
					"rate": arg.to_int(),
					"once": _once,
					"any": _any,
					"called": _called,
					"marks": marks,
				}
			),
		)


## One player. `marks`: milestone -> [[hours, raids, deaths, Scorpions
## killed, hunts called], ...].
func _play(rate: float, marks: Dictionary) -> void:
	var me: Dictionary = _new_player()
	me["marks"] = marks
	while me["seconds"] < MAX_HOURS * 3600.0 and not _is_finished(me):
		_settle_offer(me)
		var hulk: Dictionary = _choose(me)
		var difficulty: DifficultyDef = _deepened(hulk["id"], me["level"])
		var odds: float = StalkerCall.odds_on(_scorpion, difficulty, hulk["by"], me["extracts"])
		var hunted: bool = _rng.randf() < odds
		_launched(me, hulk, difficulty)
		if _once and hulk["by"] == HulkSummon.HUNTED:
			me["hulks"].erase(hulk)
		var run: Dictionary = _runs_at(difficulty, me)[_rng.randi() % RAIDS]
		me["raids"] += 1
		if _rng.randf() < rate:
			me["seconds"] += WIN[difficulty.id] + (HUNT_EXTRA if hunted else 0.0) + SHIP
			_won(me, run, difficulty, hunted and _can_kill(me, hulk))
		else:
			me["seconds"] += LOSS + SHIP
			me["deaths"] += 1
			_count_kills(me, run, LOST_KILLS, 0)
			_rebuild_kit(me)


## A raid won at a hulk called for the Scorpion is one where it died. Met by chance, it
## takes a good enough kit; otherwise you got away from it.
func _can_kill(me: Dictionary, hulk: Dictionary) -> bool:
	return (
		hulk["by"] == HulkSummon.HUNTED
		or not _called and _rng.randf() < KIT_AT[mini(me["level"], KIT_AT.size() - 1)]
	)


func _new_player() -> Dictionary:
	var spent: Dictionary[String, float] = { }
	return {
		"seconds": 0.0,
		"raids": 0,
		"deaths": 0,
		"extracts": 0,
		"kits": 0,
		"bits": 0.0,
		"stash": { },
		"owned": { },
		"spent": spent,
		"level": 0,
		"misses": 0,
		"done": { },
		"progress": { },
		"had": { },
		"window": -1,
		"hulks": [],
		"event": "",
		"pieces": [],
		"scorpions": 0,
		"start": _rng.randf() * _offers.small_window_seconds,
	}


func _is_finished(me: Dictionary) -> bool:
	return (
		me["had"].has("All upgrades") and me["had"].has("The Scorpion set")
		and me["level"] >= _rituals.max_level()
	)


func _reach(me: Dictionary, name: String) -> void:
	if me["had"].has(name):
		return
	me["had"][name] = true
	var marks: Dictionary = me["marks"]
	marks[name] = marks.get(name, [])
	marks[name].append(
		[
			snappedf(me["seconds"] / 3600.0, 0.01),
			me["raids"],
			me["deaths"],
			me["scorpions"],
			me.get("hunts", 0),
		]
	)


## New small hulks, and a new big one, when the clock turns.
func _settle_offer(me: Dictionary) -> void:
	var now: int = HulkOffer.window(int(me["start"] + me["seconds"]), _offers.small_window_seconds)
	if now == me["window"]:
		return
	me["window"] = now
	var odds: Dictionary = _rituals.odds_at(me["level"])
	me["event"] = RitualRules.roll(RitualRules.hardest_two(odds), _rng)
	me["hulks"] = []
	for k: int in HulkSet.COUNT:
		me["hulks"].append({ "id": RitualRules.roll(odds, _rng), "by": "" })


## Umbra's bounty hulk first, then a called Scorpion while the set is not done, then the
## hardest one on offer. The first raids are on Gideon's easy hulk.
func _choose(me: Dictionary) -> Dictionary:
	if me["extracts"] == 0:
		return { "id": "easy", "by": "" }
	var shown: Array = me["hulks"] + [{ "id": me["event"], "by": "" }]
	var best := { "id": me["event"], "by": "" }
	for hulk: Dictionary in me["hulks"]:
		if hulk["by"] == HulkSummon.MINOR:
			return hulk
		if hulk["by"] == HulkSummon.HUNTED and not me["had"].has("The Scorpion set"):
			return hulk
		if _danger(hulk["id"]) > _danger(best["id"]):
			best = hulk
	return shown[_rng.randi() % shown.size()] if _any else best


func _danger(id: String) -> int:
	return DifficultyDef.find(_raids.difficulties, id).danger


func _deepened(id: String, level: int) -> DifficultyDef:
	return RitualRules.deepened(_rituals, DifficultyDef.find(_raids.difficulties, id), level)


## Raids on `difficulty` in the kit this player has now, as the Deepenings leave it.
func _runs_at(difficulty: DifficultyDef, me: Dictionary) -> Array:
	var geared: bool = me["deaths"] == 0 or me.get("has_kit", false)
	var kit: float = KIT_AT[mini(me["level"], KIT_AT.size() - 1)] if geared else 0.0
	var key: String = "%s %.2f %.1f" % [difficulty.id, kit, difficulty.loot_amount]
	if not _pool.has(key):
		_pool[key] = []
		for k: int in RAIDS:
			_pool[key].append(_raids.play(difficulty, { "kit": kit }))
	return _pool[key]


func _rebuild_kit(me: Dictionary) -> void:
	var before: int = me["kits"]
	super(me)
	me["has_kit"] = me["kits"] > before


func _won(me: Dictionary, run: Dictionary, difficulty: DifficultyDef, hunted: bool) -> void:
	me["extracts"] += 1
	me["bits"] += run["bits"]
	_reach(me, "First raid survived")
	_bring_home(me, run["items"])
	_bring_parts(me, run, difficulty)
	if hunted:
		me["scorpions"] += 1
		_reach(me, "First Scorpion killed")
		for id: String in [_scorpion.club_drop, _scorpion.gland_drop, _scorpion.core_drop]:
			me["stash"][id] = _held(me, id) + 1
	_count_kills(me, run, 1.0, run["horde_kills"])
	_count_extract(me, run, difficulty)
	_quests(me)
	_craft_set(me)
	_rites(me)
	_quests(me)
	_upgrades(me)


## Rolls the monster parts again, with this player's ritual level and luck.
func _bring_parts(me: Dictionary, run: Dictionary, difficulty: DifficultyDef) -> void:
	var drops := PartDrops.new(
		_rituals,
		_catalog,
		difficulty,
		me["level"],
		me["misses"],
		_rng.randi(),
		not me["had"].has("First monster part"),
	)
	var next: int = mini(me["level"] + 1, _rituals.max_level())
	var wanted: bool = false
	for id: String in run["killed"]:
		if not _rituals.part_chance.has(id):
			continue
		for k: int in int(run["killed"][id]):
			var part: String = drops.roll(_raids._enemy(id), BIOMES[_rng.randi() % BIOMES.size()])
			if part.is_empty() or _rng.randf() > (_raids.PICKED if id == "nest" else BIG_PICKED):
				continue
			me["stash"][part] = _held(me, part) + 1
			wanted = wanted or RitualRules.fits_major(_rituals, _catalog.item(part), next)
			_reach(me, "First monster part")
	me["misses"] = 0 if wanted else me["misses"] + 1
	if _held(me, _rituals.heart) > 0:
		_reach(me, "First black heart")


func _quest(me: Dictionary, npc: String) -> SideQuestDef:
	var line: Array[SideQuestDef] = _progression.line_of(npc)
	var at: int = int(me["done"].get(npc, 0))
	return line[at] if at < line.size() else null


func _asks(me: Dictionary, kind: String) -> Array[SideQuestDef]:
	var found: Array[SideQuestDef] = []
	for tree: TreeDef in _trees:
		found.append(_quest(me, tree.npc))
	found.append(_quest(me, RitualDef.KEEPER))
	return found.filter(
		func(quest: SideQuestDef) -> bool:
			return quest != null and quest.objective.kind == kind,
	)


func _move(me: Dictionary, quest: SideQuestDef, amount: int) -> void:
	me["progress"][quest.id] = int(me["progress"].get(quest.id, 0)) + amount


## The player carries the gun a bounty asks for.
func _count_kills(me: Dictionary, run: Dictionary, share: float, horde: int) -> void:
	for quest: SideQuestDef in _asks(me, "kill"):
		var asks: ObjectiveDef = quest.objective
		var kills: int = int(run["killed"].get(asks.enemy, 0)) if not asks.enemy.is_empty() else int(
			run["kills"]
		)
		_move(me, quest, horde if asks.horde else roundi(kills * share))


func _launched(me: Dictionary, hulk: Dictionary, difficulty: DifficultyDef) -> void:
	for quest: SideQuestDef in _asks(me, "launch"):
		var asks: ObjectiveDef = quest.objective
		if asks.called_by != "" and asks.called_by != hulk["by"]:
			continue
		if asks.min_difficulty != "" and difficulty.danger < _danger(asks.min_difficulty):
			continue
		if me["level"] >= asks.min_ritual_level:
			_move(me, quest, 1)
			hulk["by"] = "" if hulk["by"] == HulkSummon.MINOR else hulk["by"]


func _count_extract(me: Dictionary, run: Dictionary, difficulty: DifficultyDef) -> void:
	for quest: SideQuestDef in _asks(me, "extract"):
		var asks: ObjectiveDef = quest.objective
		if asks.min_difficulty != "" and difficulty.danger < _danger(asks.min_difficulty):
			continue
		if run["peak"] < asks.min_threat or _raids.worth(run) < asks.min_loot:
			continue
		if asks.min_gun_rarity != "" and not me["owned"].has("epic gun"):
			var price: int = ShopRules.price(_shops, _catalog.item("minigun"))
			if me["bits"] < price:
				continue
			me["bits"] -= price
			me["owned"]["epic gun"] = { }
		_move(me, quest, 1)


## Hands in all that can be: a met one opens the next, which what you hold may meet too.
func _quests(me: Dictionary) -> void:
	for tree: TreeDef in _trees:
		_line(me, tree.npc)
	if me["had"].has("First monster part"):
		_line(me, RitualDef.KEEPER)


func _line(me: Dictionary, npc: String) -> void:
	var quest: SideQuestDef = _quest(me, npc)
	while quest != null:
		var asks: ObjectiveDef = quest.objective
		var got: int = int(me["progress"].get(quest.id, 0))
		if asks.kind == "craft":
			got = asks.count
		elif asks.kind == "bring":
			got = 0
			for id: String in me["stash"]:
				got += _held(me, id) if asks.counts_item(_catalog.item(id)) else 0
		if got < asks.count:
			return
		me["bits"] += quest.reward_bits
		if quest.gives_upgrade != "":
			me["owned"][quest.gives_upgrade] = { }
		for id: String in quest.reward_items:
			me["stash"][id] = _held(me, id) + int(quest.reward_items[id])
		me["done"][npc] = int(me["done"].get(npc, 0)) + 1
		quest = _quest(me, npc)


func _rites(me: Dictionary) -> void:
	var taught: int = int(me["done"].get(RitualDef.KEEPER, 0))
	if taught == 1:
		_call_minor(me)
	var next: int = me["level"] + 1
	while next <= _rituals.max_level():
		var deep: bool = _rituals.is_deep(next)
		if taught < (_rituals.quests_for_deepening if deep else _rituals.quests_for_major):
			break
		# Hearts go on the Scorpion until its set is made.
		if deep and not me["had"].has("The Scorpion set"):
			break
		if not _offer_up(me, _rituals.cost_at(next), RitualRules.fits_major.bind(next)):
			break
		me["level"] = next
		me["misses"] = 0
		_major_called(me, next)
		_reach(
			me,
			"Major ritual %d" % next if not deep else "Deepening %d"
			% (next - _rituals.last_major()),
		)
		next += 1
	_call_scorpion(me)


func _major_called(me: Dictionary, level: int) -> void:
	me["hulks"] = [{ "id": _rituals.guarantee_at(level), "by": HulkSummon.MAJOR }]
	for k: int in HulkSet.COUNT - 1:
		me["hulks"].append(
			{ "id": RitualRules.roll(_rituals.odds_at(level), _rng), "by": HulkSummon.MAJOR },
		)


## Umbra's second bounty: one Minor ritual, with the parts the Majors want least.
func _call_minor(me: Dictionary) -> void:
	for hulk: Dictionary in me["hulks"]:
		if hulk["by"] == HulkSummon.MINOR:
			return
	var fits: Callable = func(_def: RitualDef, item: ItemDef) -> bool:
		return RitualRules.fits_minor(item)
	if _offer_up(me, _rituals.minor_cost, fits) and not me["hulks"].is_empty():
		me["hulks"][0] = {
			"id": RitualRules.roll(_rituals.odds_at(me["level"]), _rng),
			"by": HulkSummon.MINOR,
		}


func _call_scorpion(me: Dictionary) -> void:
	if me["level"] < _rituals.last_major() or me["had"].has("The Scorpion set"):
		return
	for hulk: Dictionary in me["hulks"]:
		if hulk["by"] == HulkSummon.HUNTED:
			return
	if _cores_owed(me) <= 0 or _held(me, _rituals.heart) < _rituals.hunt_cost:
		return
	me["stash"][_rituals.heart] = _held(me, _rituals.heart) - _rituals.hunt_cost
	var id: String = RitualRules.roll(RitualRules.hardest_two(_rituals.odds_at(me["level"])), _rng)
	if me["hulks"].size() >= HulkSet.COUNT:
		me["hulks"].pop_front()
	me["hulks"].append({ "id": id, "by": HulkSummon.HUNTED })
	me["hunts"] = int(me.get("hunts", 0)) + 1


func _cores_owed(me: Dictionary) -> int:
	return SET_PIECES.size() - me["pieces"].size() - _held(me, "merc_core")


## Takes `cost` parts that fit, the least rare first. False, and nothing taken, if short.
func _offer_up(me: Dictionary, cost: int, fits: Callable) -> bool:
	var ids: Array = me["stash"].keys().filter(
		func(id: String) -> bool:
			return fits.call(_rituals, _catalog.item(id)),
	)
	ids.sort_custom(
		func(a: String, b: String) -> bool:
			return _catalog.item(a).tier < _catalog.item(b).tier,
	)
	var total: int = 0
	for id: String in ids:
		total += _held(me, id)
	if total < cost:
		return false
	for id: String in ids:
		var used: int = mini(_held(me, id), cost)
		me["stash"][id] = _held(me, id) - used
		cost -= used
	return true


func _craft_set(me: Dictionary) -> void:
	for id: String in SET_PIECES:
		if me["pieces"].has(id) or not _pay(me, _catalog.item(id).recipe, 0, "set"):
			continue
		me["pieces"].append(id)
		if me["pieces"].size() == 2:
			_reach(me, "Two Scorpion pieces")
	if me["pieces"].size() == SET_PIECES.size():
		_reach(me, "The Scorpion set")


func _upgrades(me: Dictionary) -> void:
	var missing: int = 0
	var tiers: Dictionary = { }
	for tree: TreeDef in _trees:
		var open: int = 1 + int(me["done"].get(tree.npc, 0))
		for node: UpgradeNode in tree.nodes:
			if me["owned"].has(node.id):
				continue
			if node.tier <= open and _pay(me, node.parts, node.bits, "out: upgrades"):
				me["owned"][node.id] = { node.effect: node.amount }
				continue
			missing += 1
			tiers[node.tier] = true
	for tier: int in range(1, 5):
		if not tiers.has(tier):
			_reach(me, "Every tier %d upgrade" % tier)
	if missing == 0:
		_reach(me, "All upgrades")
