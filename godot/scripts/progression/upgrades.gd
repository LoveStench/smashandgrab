class_name Upgrades
extends RefCounted
## What the owned upgrades add up to (Drafts 51 and 52): one total per effect.
## The numbers elsewhere stay as they are in data: pod(), mothership(),
## player() and offer() hand back changed *copies*, because F3 tuning writes
## the originals back to disk. With nothing owned they hand back the original.

var _totals: Dictionary[String, float] = { }
## How many nodes are owned (dev run log).
var owned: int = 0


## Every node of `content` that `profile` owns, summed.
static func of(profile: Profile, content: ProgressionContent) -> Upgrades:
	var out := Upgrades.new()
	for tree: TreeDef in content.trees:
		for node: UpgradeNode in tree.nodes:
			if profile.unlocks.has(node.id):
				out.add(node)
	return out


func add(node: UpgradeNode) -> void:
	_totals[node.effect] = total(node.effect) + node.amount
	owned += 1


## The summed amount of `effect` (0 with none).
func total(effect: String) -> float:
	return _totals.get(effect, 0.0)


func has(effect: String) -> bool:
	return total(effect) > 0.0


func count(effect: String) -> int:
	return roundi(total(effect))


func pod(base: PodDef) -> PodDef:
	if not has("pod_slots"):
		return base
	var def: PodDef = _copy(base, PodDef.new(), PodDef.SCHEMA)
	def.pod_capacity += count("pod_slots")
	return def


func offer(base: OfferDef) -> OfferDef:
	if not has("reroll_discount"):
		return base
	var def: OfferDef = _copy(base, OfferDef.new(), OfferDef.SCHEMA)
	def.reroll_bits = maxi(def.reroll_bits - count("reroll_discount"), 0)
	return def


## The caps the quartermaster sells up to.
func player(base: PlayerDef) -> PlayerDef:
	if not has("stim_cap"):
		return base
	var def: PlayerDef = _copy(base, PlayerDef.new(), PlayerDef.SCHEMA)
	def.stim_cap += count("stim_cap")
	return def


func mothership(base: MothershipDef) -> MothershipDef:
	if not (has("freebie_stims") or has("freebie_grenades") or has("freebie_shotgun")):
		return base
	var def: MothershipDef = _copy(base, MothershipDef.new(), MothershipDef.SCHEMA)
	def.freebie_stims += count("freebie_stims")
	def.freebie_grenades += count("freebie_grenades")
	def.second_issued = has("freebie_shotgun")
	return def


## How much longer you last than without upgrades, for the dev run log only
## (Draft 52: the 1.25x goal is judged by feel): max health plus the healing
## carried in, against the same without them.
func power(base: PlayerDef, stim_heal: float, stims: int) -> float:
	var healing: float = stims * stim_heal
	var now: float = (base.max_health + total("max_health") + healing * (1.0 + total("stim_heal")))
	return now / maxf(base.max_health + healing, 1.0)


static func _copy(from: Object, to: Object, schema: Dictionary) -> Object:
	for field: String in schema:
		to.set(field, from.get(field))
	return to
