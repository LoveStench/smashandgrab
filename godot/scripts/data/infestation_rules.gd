class_name InfestationRules
extends RefCounted
## data/infestations.json: how often a small hulk is infested, and with what.

const SCHEMA := {
	"chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"kinds": { "type": TYPE_DICTIONARY },
}

var chance: float = 0.0
## In file order.
var kinds: Dictionary[String, InfestationDef] = { }


static func from_dict(data: Dictionary) -> InfestationRules:
	var rules := InfestationRules.new()
	rules.chance = float(data.get("chance", 0.0))
	var raw: Dictionary = data.get("kinds", { })
	for kind_id: String in raw:
		rules.kinds[kind_id] = InfestationDef.from_dict(kind_id, raw[kind_id])
	return rules


## Settles whether `hulk` is infested, from its own seed (so it stays so), and
## changes its difficulty if it is. The big event hulk never is.
func settle(hulk: HulkDef) -> void:
	if hulk.is_event:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([hulk.level_seed, "infestation"]))
	if rng.randf() >= chance:
		return
	var fits: Array[InfestationDef] = []
	for kind: InfestationDef in kinds.values():
		if hulk.danger >= kind.from_danger:
			fits.append(kind)
	if fits.is_empty():
		return
	var kind: InfestationDef = fits[rng.randi_range(0, fits.size() - 1)]
	hulk.infestation = kind.id
	hulk.difficulty = kind.applied(hulk.difficulty)


## Problems with the whole file. `enemies` are the creature ids there are.
static func check_all(data: Dictionary, enemies: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	for kind_id: String in data.get("kinds", { }):
		var raw: Variant = data["kinds"][kind_id]
		if typeof(raw) != TYPE_DICTIONARY:
			problems.append("infestation '%s' must be an object" % kind_id)
			continue
		for problem: String in DataSchema.validate(raw, InfestationDef.SCHEMA):
			problems.append("infestation '%s' %s" % [kind_id, problem])
		if not enemies.has(raw.get("creature")):
			problems.append("infestation '%s' creature has no enemy file" % kind_id)
		if SpotFiller.enemy_mark(str(raw.get("creature", ""))).is_empty():
			problems.append("infestation '%s' creature cannot sleep in a level" % kind_id)
	return problems
