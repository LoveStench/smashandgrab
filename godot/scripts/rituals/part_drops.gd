class_name PartDrops
extends RefCounted
## Which kills leave a monster part (Draft 59), and which one: nests mostly,
## now and then a big creature or an elite. The hulk's difficulty caps the
## rarity; what the next ritual needs gets likelier with every extraction
## without it. Until you have brought the first one home every nest leaves one
## (Draft 106). Black hearts drop on hulks that hold them, once the last Major
## is done, for good: after the Deepenings they call the Scorpion, which never
## leaves one itself. Seeded, so a run's drops repeat.

var _def: RitualDef
var _catalog: ItemCatalog
var _cap: int = 0
var _hearts: bool = false
var _luck: float = 1.0
## The rarity tier the next Major needs, or -1.
var _needed: int = -1
## Every nest leaves one.
var _sure: bool = false
var _rng := RandomNumberGenerator.new()


func _init(
	def: RitualDef,
	catalog: ItemCatalog,
	difficulty: DifficultyDef,
	level: int,
	misses: int,
	seed_value: int,
	sure: bool = false,
) -> void:
	_sure = sure
	_def = def
	_catalog = catalog
	_cap = Rarity.index(difficulty.part_rarity)
	_hearts = difficulty.hearts and level >= def.last_major()
	_luck = 1.0 + def.pity * misses
	if level < def.last_major():
		_needed = Rarity.index(str(def.major_at(level + 1)["rarity"]))
	_rng.seed = hash([seed_value, "parts"])


## The chance a kill of `enemy` leaves a part.
func chance_for(enemy: EnemyDef) -> float:
	if _sure and enemy.behaviour == "nest":
		return 1.0
	var own: float = float(_def.part_chance.get(enemy.kill_id(), 0.0))
	return maxf(own, float(_def.part_chance.get("elite", 0.0))) if enemy.elite else own


## The part a kill in `biome` leaves, or "" for none.
func roll(enemy: EnemyDef, biome: String) -> String:
	var chance: float = chance_for(enemy)
	if chance <= 0.0 or _rng.randf() >= chance:
		return ""
	if (
		_hearts and enemy.kill_id() != Scorpion.ID
		and _rng.randf() < minf(_def.heart_chance * _luck, 1.0)
	):
		return _def.heart
	return _catalog.part_of(_strain(biome), _tier())


## Rarity weights here, with the luck in (tests).
func weights() -> Dictionary:
	var out: Dictionary = { }
	for rarity: String in _def.part_weights:
		var tier: int = Rarity.index(rarity)
		if tier <= _cap:
			out[rarity] = float(_def.part_weights[rarity]) * (_luck if tier == _needed else 1.0)
	return out


func _tier() -> int:
	return maxi(Rarity.index(DifficultyDef.roll_mix(weights(), _rng)), 0)


func _strain(biome: String) -> String:
	var home: String = str(_def.strains.find_key(biome)) if _def.strains.values().has(biome) else ""
	if not home.is_empty() and _rng.randf() < _def.strain_home:
		return home
	return str(_def.strains.keys()[_rng.randi_range(0, _def.strains.size() - 1)])
