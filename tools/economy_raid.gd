extends RefCounted
## One modelled raid (dev balance tool): the real levels, loot tables, threat
## meter and spawn rates, with a player who clears a room every ROOM_SECONDS.
## It is a model: the constants below are guesses until a real run log
## replaces them.

const LEVELS_EACH := 3
const RAID_SECONDS := 170
const POD_SECONDS := 35
const ROOM_SECONDS := 18.0
## Share of the containers in a cleared room that get broken.
const BREAKS := 0.8
## Kills a second the player can manage, and the share of horde loot picked up.
const KILL_RATE := 5.0
const HORDE_PICKED := 0.5
## Share of what comes or sleeps in reach that the player kills (nests and the
## rest get left behind when you keep moving).
const KILLS := 0.36

var catalog: ItemCatalog = GameData.catalog()
var raid: RaidDef = GameData.raid()
var difficulties: Array[DifficultyDef] = GameData.level_content().difficulties
var _levels: Dictionary[String, Array] = { }
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	var content: LevelContent = GameData.level_content()
	for difficulty: DifficultyDef in difficulties:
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


func _read(level: GeneratedLevel) -> Dictionary:
	var layout: LevelLayout = LevelLayout.parse(level.rows())
	return {
		"rooms": level.room_count(),
		"nests": level.nests.size(),
		"containers": layout.container_cells.values(),
		"enemies": layout.enemy_ids,
	}


## Plays one raid: { "bits", "items": id -> count, "kills", "nests", "parts",
## "rank" (at the pod) }.
func play(difficulty: DifficultyDef, setup: Dictionary) -> Dictionary:
	var level: Dictionary = _levels[difficulty.id][_rng.randi() % LEVELS_EACH]
	var threat := ThreatMeter.new(raid)
	var spawner := HordeSpawner.new(raid, _rng.randi())
	var roller := LootRoller.new(catalog, _rng.randi())
	roller.top_tier = Rarity.index(difficulty.top_rarity)
	roller.lucky_chance = difficulty.lucky_chance
	for id: String in setup["excluded"]:
		roller.excluded[id] = true
	var parts := PartDrops.new(
		GameData.rituals(),
		catalog,
		difficulty,
		setup["ritual"],
		setup["misses"],
		_rng.randi(),
	)
	var run := { "bits": 0, "items": { }, "kills": 0, "nests": 0, "threat": threat }
	var todo: Array[Array] = _plan(level)
	for second: int in RAID_SECONDS:
		for event: String in todo[second]:
			_event(event, run, roller, parts, difficulty, 1.0)
		for k: int in spawner.stream(1.0, threat.value, difficulty.spawn_scale * KILLS):
			_event("enemy:" + _arrival(difficulty), run, roller, parts, difficulty, 1.0)
		threat.tick(1.0)
	threat.lock()
	for second: int in POD_SECONDS:
		for k: int in mini(spawner.horde(1.0, difficulty.spawn_scale), int(KILL_RATE)):
			_event("enemy:" + _arrival(difficulty), run, roller, parts, difficulty, HORDE_PICKED)
	run["rank"] = threat.letter()
	run["peak"] = threat.peak
	return run


## What the player meets each second: containers, sleepers and nests of the
## rooms they have time for.
func _plan(level: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	for second: int in RAID_SECONDS:
		out.append([])
	var share: float = minf(1.0, RAID_SECONDS / ROOM_SECONDS / float(level["rooms"]))
	_scatter(out, level["containers"], "break:", share * BREAKS)
	_scatter(out, level["enemies"], "enemy:", share * KILLS)
	var nests: Array = []
	nests.resize(int(level["nests"]))
	nests.fill("nest")
	_scatter(out, nests, "enemy:", share * BREAKS)
	return out


func _scatter(out: Array[Array], ids: Array, prefix: String, share: float) -> void:
	for id: String in ids:
		if _rng.randf() < share:
			out[_rng.randi() % out.size()].append(prefix + id)


func _arrival(difficulty: DifficultyDef) -> String:
	var tough: bool = _rng.randf() < difficulty.tough
	return DifficultyDef.roll_mix(difficulty.tough_arrivals if tough else difficulty.arrivals, _rng)


func _event(
	event: String,
	run: Dictionary,
	roller: LootRoller,
	parts: PartDrops,
	difficulty: DifficultyDef,
	picked: float,
) -> void:
	var threat: ThreatMeter = run["threat"]
	var id: String = event.get_slice(":", 1)
	var table: String = ""
	if event.begins_with("break:"):
		table = GameData.container(id).loot
		threat.add(raid.threat_per_container)
	else:
		var enemy: EnemyDef = GameData.enemy(id)
		table = enemy.loot
		threat.add(enemy.threat * raid.threat_kill_scale)
		run["kills"] += 1
		run["nests"] += 1 if id == "nest" else 0
		_take(run["items"], parts.roll(enemy, "flesh"), 1)
	if _rng.randf() >= picked:
		return
	var quality: float = minf(threat.quality() + difficulty.loot_bonus, 100.0)
	var drop: LootDrop = roller.roll(catalog.table(table), quality, threat.amount())
	run["bits"] += drop.bits
	for k: int in drop.ids.size():
		_take(run["items"], drop.ids[k], drop.counts[k])


func _take(items: Dictionary, id: String, count: int) -> void:
	if not id.is_empty():
		items[id] = int(items.get(id, 0)) + count
