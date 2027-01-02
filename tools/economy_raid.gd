extends RefCounted
## One modelled raid (dev balance tool): the real levels, loot tables, threat
## meter, spawn rates, waves, infestations and prizes, with a player who clears
## a room every ROOM_SECONDS and kills what has come for them as fast as their
## kit can. The constants were fitted to real run logs (economy_fit.gd,
## 2026-12-29); see docs/balance.md.

const LEVELS_EACH := 3
## Seconds before the life pod is set off, and from then to leaving.
const RAID_SECONDS := 110
const POD_SECONDS := 32
const ROOM_SECONDS := 18.0
## Share of the containers in a cleared room that get broken, and of the
## creatures asleep there that wake.
const BREAKS := 0.8
const WAKES := 0.8
## Kills a second at most, on the freebie kit and in a full epic one.
const KILL_RATE_START := 6.0
const KILL_RATE_FULL := 9.0
## Share of the drops that are picked up, before and after the pod is set off.
const PICKED := 0.9
const HORDE_PICKED := 0.6
## How often a prize seen is a prize taken.
const TAKES_PRIZE := 0.6
## What the "bits" buffs of a full epic set add.
const BITS_FULL := 0.24
## How much a kit does, from the freebie (0) to a full epic one (1).
const FREEBIE := 0.0
const EPIC_KIT := 1.0

var catalog: ItemCatalog = GameData.catalog()
var raid: RaidDef = GameData.raid()
var difficulties: Array[DifficultyDef] = GameData.level_content().difficulties
var content: LevelContent = GameData.level_content()
var waves: WaveDef = GameData.waves()
var _levels: Dictionary[String, Array] = { }
var _enemies: Dictionary[String, EnemyDef] = { }
var _tables: Dictionary[String, String] = { }
var _rituals: RitualDef = GameData.rituals()
var _roller: LootRoller
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	_roller = LootRoller.new(catalog, seed_value)
	_roller.biome_parts.share = GameData.loot_rules().biome_share


## The levels of a difficulty, made the first time they are asked for.
func _levels_of(difficulty: DifficultyDef) -> Array:
	if not _levels.has(difficulty.id):
		_levels[difficulty.id] = []
		for k: int in LEVELS_EACH:
			var hulk: HulkDef = HulkDef.make(
				"model",
				content.implemented_biomes(),
				Vector2i(6 + k % 2, 5),
				difficulty,
				100 + k,
			)
			_levels[difficulty.id].append(_read(LevelGenerator.generate(content, hulk)))
	return _levels[difficulty.id]


func _read(level: GeneratedLevel) -> Dictionary:
	var layout: LevelLayout = LevelLayout.parse(level.rows())
	return {
		"rooms": level.room_count(),
		"nests": level.nests.size(),
		"containers": _containers_of(level, layout),
		"enemies": layout.enemy_ids,
	}


## "container:family" for each: what it holds leans to its biome (BiomeParts).
func _containers_of(level: GeneratedLevel, layout: LevelLayout) -> Array:
	var out: Array = []
	for cell: Vector2i in layout.container_cells:
		var family: String = content.biomes[level.biome_at(cell)].family
		out.append("%s:%s" % [layout.container_cells[cell], family])
	return out


## Plays one raid: { "bits", "items": id -> count, "kills", "nests", "from":
## source -> bits' worth, "peak", "s_at" (second it first reached S, or -1), "s_seconds" (at S) }.
## `setup`: "kit" (0-1), "seconds" and "pod_seconds", "infestation" and
## "prize_taken" (ids and times; rolled if missing).
func play(base: DifficultyDef, setup: Dictionary = { }) -> Dictionary:
	var pest: InfestationDef = _pest(base, setup)
	var difficulty: DifficultyDef = base if pest == null else pest.applied(base)
	var run: Dictionary = _start(difficulty, setup)
	var level: Dictionary = _levels_of(base)[_rng.randi() % LEVELS_EACH]
	var seconds: int = maxi(int(setup.get("seconds", RAID_SECONDS)), 1)
	var todo: Array[Array] = _plan(level, seconds)
	_plan_prize(todo, base, setup)
	for second: int in seconds:
		_second(run, todo[second])
		if run["threat"].rank() == 3:
			run["s_seconds"] += 1
			run["s_at"] = second if run["s_at"] < 0 else run["s_at"]
	run["threat"].lock()
	var before: int = run["kills"]
	run["picked"] = HORDE_PICKED
	for second: int in int(setup.get("pod_seconds", POD_SECONDS)):
		var cap: int = _crowd(difficulty, raid.horde_max_awake)
		var due: int = run["spawner"].horde(1.0, difficulty.spawn_scale)
		_arrive(run, mini(due, cap - run["awake"].size()))
		_fight(run)
	run["horde_kills"] = int(run["kills"]) - before
	run["peak"] = run["threat"].peak
	return run


func _start(difficulty: DifficultyDef, setup: Dictionary) -> Dictionary:
	## One roller for every run: sorting the tables is most of a run's time.
	_roller.excluded = { }
	_roller.top_tier = Rarity.index(difficulty.top_rarity)
	_roller.lucky_chance = difficulty.lucky_chance
	var kit: float = float(setup.get("kit", FREEBIE))
	return {
		"bits": 0.0,
		"items": { },
		"kills": 0,
		"nests": 0,
		## What was killed (id -> count), and how many of them after the pod was set off.
		"killed": { },
		"horde_kills": 0,
		"from": { },
		"s_at": -1,
		"threat": ThreatMeter.new(raid),
		"spawner": HordeSpawner.new(raid, _rng.randi()),
		"roller": _roller,
		"s_seconds": 0,
		"parts": PartDrops.new(_rituals, catalog, difficulty, 0, 0, _rng.randi()),
		"difficulty": difficulty,
		"kill_rate": lerpf(KILL_RATE_START, KILL_RATE_FULL, kit),
		"bits_scale": 1.0 + BITS_FULL * kit,
		"picked": PICKED,
		## Creatures awake and coming, oldest first.
		"awake": [],
		"owed": 0.0,
	}


func _pest(base: DifficultyDef, setup: Dictionary) -> InfestationDef:
	if setup.has("infestation"):
		return content.infestations.kinds.get(setup["infestation"])
	if _rng.randf() >= content.infestations.chance:
		return null
	var fits: Array[InfestationDef] = []
	for kind: InfestationDef in content.infestations.kinds.values():
		if base.danger >= kind.from_danger:
			fits.append(kind)
	return null if fits.is_empty() else fits[_rng.randi() % fits.size()]


## One second before the pod: what the rooms hold, what arrives, the kills.
func _second(run: Dictionary, events: Array) -> void:
	for event: String in events:
		_event(event, run)
	var threat: ThreatMeter = run["threat"]
	var room: int = (
		_crowd(run["difficulty"], run["spawner"].stream_cap(threat.value)) - run["awake"].size()
	)
	var scale: float = run["difficulty"].spawn_scale * _wave_pace(run)
	_arrive(run, mini(run["spawner"].stream(1.0, threat.value, scale), room))
	_fight(run)
	threat.held = threat.rank() >= 1
	threat.tick(1.0)


## From rank B the stream comes in waves, and a wave killed quickly brings the
## next one sooner (Draft 66). How much more that is than a plain stream.
func _wave_pace(run: Dictionary) -> float:
	if run["threat"].rank() < 1:
		return 1.0
	var size: float = run["spawner"].stream_rate(run["threat"].value) * waves.wave_seconds
	size *= run["difficulty"].spawn_scale
	var fight: float = clampf(
		size / run["kill_rate"],
		waves.least_fight_seconds,
		waves.fight_seconds,
	)
	var round_seconds: float = waves.warn_seconds + fight + waves.breath_seconds
	return waves.straggler_share + waves.wave_seconds / round_seconds


func _crowd(difficulty: DifficultyDef, base: int) -> int:
	return mini(roundi(base * difficulty.crowd), raid.horde_max_awake)


func _arrive(run: Dictionary, count: int) -> void:
	for k: int in count:
		run["awake"].append(_arrival(run["difficulty"]))


## Kills what is awake, as fast as the kit can.
func _fight(run: Dictionary) -> void:
	run["owed"] += run["kill_rate"]
	var able: int = mini(floori(run["owed"]), run["awake"].size())
	run["owed"] = minf(run["owed"] - able, run["kill_rate"])
	for k: int in able:
		_event("kill:" + run["awake"].pop_front(), run)


## Where a hulk of `base` holds a prize, when it is taken.
func _plan_prize(todo: Array[Array], base: DifficultyDef, setup: Dictionary) -> void:
	var prizes: Array = content.prizes.prizes.values()
	var prize: PrizeDef = prizes[_rng.randi() % prizes.size()]
	var times: int = prize.uses if _rng.randf() < TAKES_PRIZE else 0
	if setup.has("prize"):
		prize = content.prizes.prizes.get(setup["prize"])
		times = int(setup["prize_taken"])
	for k: int in times:
		todo[_rng.randi_range(todo.size() / 3, todo.size() - 1)].append("prize:" + prize.id)


## What the player meets each second: containers, sleepers and nests of the
## rooms they have time for.
func _plan(level: Dictionary, seconds: int) -> Array[Array]:
	var out: Array[Array] = []
	for second: int in seconds:
		out.append([])
	var share: float = minf(1.0, seconds / ROOM_SECONDS / float(level["rooms"]))
	_scatter(out, level["containers"], "break:", share * BREAKS)
	_scatter(out, level["enemies"], "wake:", share * WAKES)
	var nests: Array = []
	nests.resize(int(level["nests"]))
	nests.fill("nest")
	_scatter(out, nests, "kill:", share * BREAKS)
	return out


func _scatter(out: Array[Array], ids: Array, prefix: String, share: float) -> void:
	for id: String in ids:
		if _rng.randf() < share:
			out[_rng.randi() % out.size()].append(prefix + id)


func _arrival(difficulty: DifficultyDef) -> String:
	var tough: bool = _rng.randf() < difficulty.tough
	return DifficultyDef.roll_mix(difficulty.tough_arrivals if tough else difficulty.arrivals, _rng)


## "break:container:family", "wake:creature", "kill:creature" or "prize:id".
func _event(event: String, run: Dictionary) -> void:
	var id: String = event.get_slice(":", 1)
	var threat: ThreatMeter = run["threat"]
	match event.get_slice(":", 0):
		"wake":
			run["awake"].append(id)
		"break":
			threat.add(raid.threat_per_container)
			_drop(run, _container_table(id), "containers", 0.0, event.get_slice(":", 2))
		"prize":
			_take_prize(run, content.prizes.prizes[id])
		"kill":
			var enemy: EnemyDef = _enemy(id)
			threat.add(enemy.threat * raid.threat_kill_scale)
			run["kills"] += 1
			run["killed"][id] = int(run["killed"].get(id, 0)) + 1
			run["nests"] += 1 if id == "nest" else 0
			_take(run["items"], run["parts"].roll(enemy, "flesh"), 1)
			_drop(run, enemy.loot, "nests" if id == "nest" else enemy.loot)


## GameData reads the file each time, which is far too slow for every kill.
func _enemy(id: String) -> EnemyDef:
	if not _enemies.has(id):
		_enemies[id] = GameData.enemy(id)
	return _enemies[id]


func _container_table(id: String) -> String:
	if not _tables.has(id):
		_tables[id] = GameData.container(id).loot
	return _tables[id]


func _take_prize(run: Dictionary, prize: PrizeDef) -> void:
	run["threat"].add(prize.threat)
	if prize.holds_threat:
		run["threat"].steady = true
	for k: int in prize.rolls:
		_drop(run, prize.table, "prizes", prize.quality)


func _drop(
	run: Dictionary,
	table: String,
	source: String,
	more_quality: float = 0.0,
	family: String = "",
) -> void:
	if _rng.randf() >= run["picked"]:
		return
	var threat: ThreatMeter = run["threat"]
	var difficulty: DifficultyDef = run["difficulty"]
	var quality: float = minf(threat.quality() + difficulty.loot_bonus + more_quality, 100.0)
	var amount: float = threat.amount() * difficulty.loot_amount
	var drop: LootDrop = run["roller"].roll(catalog.table(table), quality, amount, family)
	var worth: float = drop.bits * run["bits_scale"]
	run["bits"] += worth
	for k: int in drop.ids.size():
		_take(run["items"], drop.ids[k], drop.counts[k])
		var item: ItemDef = catalog.item(drop.ids[k])
		if not item.is_run_power():
			worth += item.recycle_bits * drop.counts[k]
	run["from"][source] = run["from"].get(source, 0.0) + worth


## What a run brought back, in bits (the run log's loot_value).
func worth(run: Dictionary) -> float:
	var total: float = run["bits"]
	for id: String in run["items"]:
		var item: ItemDef = catalog.item(id)
		if not item.is_run_power():
			total += item.recycle_bits * int(run["items"][id])
	return total


func _take(items: Dictionary, id: String, count: int) -> void:
	if not id.is_empty():
		items[id] = int(items.get(id, 0)) + count
