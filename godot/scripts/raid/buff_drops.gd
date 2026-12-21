class_name BuffDrops
extends RefCounted
## Which kills drop a raid buff (owner, Draft 50: the bullet hell is cut, so
## buffs come from the raid's big kills): a destroyed nest by `nest_chance`,
## an elite by `elite_chance`, anything else never. The kind is picked evenly
## from every buff. Seeded, so a run's drops repeat.

var elite_chance: float = 0.0
var nest_chance: float = 0.0

var _ids := PackedStringArray()
var _rng := RandomNumberGenerator.new()


func _init(buff_ids: PackedStringArray, elite: float, nest: float, seed_value: int) -> void:
	_ids = buff_ids
	elite_chance = clampf(elite, 0.0, 1.0)
	nest_chance = clampf(nest, 0.0, 1.0)
	_rng.seed = seed_value


## The chance a kill of `enemy` drops a buff.
func chance_for(enemy: EnemyDef) -> float:
	if enemy == null:
		return 0.0
	if enemy.behaviour == "nest":
		return nest_chance
	return elite_chance if enemy.elite else 0.0


## The buff kind this kill drops, or "" for none.
func roll(enemy: EnemyDef) -> String:
	var chance: float = chance_for(enemy)
	if chance <= 0.0 or _ids.is_empty():
		return ""
	if chance < 1.0 and _rng.randf() >= chance:
		return ""
	return _ids[_rng.randi_range(0, _ids.size() - 1)]
