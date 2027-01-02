class_name GenDef
extends RefCounted
## Level generator numbers from data/generator.json (Stage 4 plan). Budgets
## scale with a hulk's danger (its difficulty, 0-100) between their at_zero and
## at_hundred values. First pass; tune with F3 (the Generator tab applies on
## the next raid).

const SCHEMA := {
	"fill": { "type": TYPE_FLOAT, "min": 0.3, "max": 1.0 },
	"loop_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"vent_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bulkhead_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bulkhead_door_width": { "type": TYPE_INT, "min": 2.0, "max": 4.0 },
	"big_room_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"rooms_per_pod": { "type": TYPE_INT, "min": 2.0, "max": 50.0 },
	"min_pods": { "type": TYPE_INT, "min": 1.0, "max": 10.0 },
	"nest_min_distance": { "type": TYPE_INT, "min": 1.0, "max": 10.0 },
	"rooms_per_nest": { "type": TYPE_INT, "min": 1.0, "max": 50.0 },
	"nests_at_zero": { "type": TYPE_INT, "min": 0.0, "max": 20.0 },
	"nests_at_hundred": { "type": TYPE_INT, "min": 0.0, "max": 20.0 },
	"sleepers_at_zero": { "type": TYPE_INT, "min": 0.0, "max": 40.0 },
	"sleepers_at_hundred": { "type": TYPE_INT, "min": 0.0, "max": 40.0 },
	"sleepers_max": { "type": TYPE_INT, "min": 0.0, "max": 600.0 },
	"packs_at_zero": { "type": TYPE_INT, "min": 0.0, "max": 20.0 },
	"packs_at_hundred": { "type": TYPE_INT, "min": 0.0, "max": 20.0 },
	"sleeper_caps": { "type": TYPE_DICTIONARY },
	"container_fill": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"locker_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"prop_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"prop_weights": { "type": TYPE_DICTIONARY },
	"vending_count": { "type": TYPE_INT, "min": 0.0, "max": 12.0 },
	"bit_door_price": { "type": TYPE_INT, "min": 0.0, "max": 10000.0 },
	"hulk_width_min": { "type": TYPE_INT, "min": 3.0, "max": 12.0 },
	"hulk_width_max": { "type": TYPE_INT, "min": 3.0, "max": 12.0 },
	"hulk_height_min": { "type": TYPE_INT, "min": 3.0, "max": 10.0 },
	"hulk_height_max": { "type": TYPE_INT, "min": 3.0, "max": 10.0 },
	"hulk_names": { "type": TYPE_ARRAY, "min_items": 3 },
	"rooms_per_machine": { "type": TYPE_INT, "min": 1.0, "max": 50.0 },
	"machines_fewest": { "type": TYPE_INT, "min": 0.0, "max": 30.0 },
	"machines_most": { "type": TYPE_INT, "min": 0.0, "max": 30.0 },
	"attempts": { "type": TYPE_INT, "min": 1.0, "max": 50.0 },
}

## Share of the slot grid the room graph grows to.
var fill: float = 0.7
## Chance two neighbouring unlinked rooms get a doorway (a loop).
var loop_chance: float = 0.2
## Chance a neighbouring pair left unlinked gets a vent instead.
var vent_chance: float = 0.5
## Chance an ordinary doorway gets a bulkhead (zone borders always do).
var bulkhead_chance: float = 0.2
## Tiles a bulkhead doorway is narrowed to (walls fill the rest of the 4-tile
## doorway, centred), so a shut bulkhead funnels the swarm (Draft 28). Never
## below 2: brutes are 40 px across.
var bulkhead_door_width: int = 2
## Chance a plain room tries to grow into a multi-slot chunk.
var big_room_chance: float = 0.35
var rooms_per_pod: int = 9
var min_pods: int = 2
## Nests sit at least this many rooms from the dock.
var nest_min_distance: int = 2
## One nest for this many rooms, and never fewer than the hulk's danger asks for.
var rooms_per_nest: int = 6
var nests_at_zero: int = 2
var nests_at_hundred: int = 6
## Sleeping enemies per plain room.
var sleepers_at_zero: int = 2
var sleepers_at_hundred: int = 7
## Most sleepers in one level (Draft 28): room budgets are scaled down
## evenly past it, keeping big dangerous hulks near the test level's 300.
var sleepers_max: int = 300
var packs_at_zero: int = 1
var packs_at_hundred: int = 4
## Most sleepers of an enemy id per level; a roll past its cap becomes the
## biome's filler (its most common sleeper). Ids not listed are uncapped.
var sleeper_caps: Dictionary = { }
## Share of container spots that get a container (vaults fill every spot).
var container_fill: float = 0.55
## Share of placed containers that are lockers (where there is room).
var locker_share: float = 0.3
## Share of filled container spots that try a biome prop first (Draft 47),
## and how often each prop is picked (container id -> weight).
var prop_share: float = 0.0
var prop_weights: Dictionary = { }
var vending_count: int = 3
## Bits to open a bit door (the vault's).
var bit_door_price: int = 60
var hulk_width_min: int = 5
var hulk_width_max: int = 8
var hulk_height_min: int = 4
var hulk_height_max: int = 6
var hulk_names := PackedStringArray()
## The hulk's machines (MachineSpot, Draft 86): one to so many rooms, within
## these limits, and a hauler on top.
var rooms_per_machine: int = 6
var machines_fewest: int = 3
var machines_most: int = 8
## Seeds tried before a level is given up on (each retry shifts the seed).
var attempts: int = 8


static func from_dict(data: Dictionary) -> GenDef:
	var def := GenDef.new()
	DataSchema.apply(def, data)
	if data.has("hulk_names"):
		def.hulk_names = PackedStringArray(data["hulk_names"])
	return def


## A budget at `danger` (0-100) between its at_zero and at_hundred values.
static func scaled(at_zero: int, at_hundred: int, danger: float) -> int:
	return roundi(lerpf(at_zero, at_hundred, clampf(danger, 0.0, 100.0) / 100.0))


## Nests for a level of `rooms` rooms: by its size, or by its danger if that is more.
func nests_for(danger: float, rooms: int) -> int:
	return maxi(
		scaled(nests_at_zero, nests_at_hundred, danger),
		roundi(float(rooms) / rooms_per_nest),
	)


func sleepers_for(danger: float) -> int:
	return scaled(sleepers_at_zero, sleepers_at_hundred, danger)


func packs_for(danger: float) -> int:
	return scaled(packs_at_zero, packs_at_hundred, danger)


## Pods for a level of `rooms` rooms.
func pods_for(rooms: int) -> int:
	return maxi(min_pods, roundi(float(rooms) / rooms_per_pod))


## Machines for a level of `rooms` rooms, the hauler apart.
func machines_for(rooms: int) -> int:
	return clampi(roundi(float(rooms) / rooms_per_machine), machines_fewest, machines_most)


## Most sleepers of `id` per level, or -1 if uncapped.
func sleeper_cap(id: String) -> int:
	return int(sleeper_caps.get(id, -1))


## Min-max pairs must be in order and caps whole numbers; returns the problems.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for pair: Array in [
		["hulk_width_min", "hulk_width_max"],
		["hulk_height_min", "hulk_height_max"],
		["machines_fewest", "machines_most"],
	]:
		if float(data.get(pair[0], 0)) > float(data.get(pair[1], 0)):
			problems.append("%s is above %s" % [pair[0], pair[1]])
	problems.append_array(check_props(data.get("prop_weights", { })))
	var caps: Variant = data.get("sleeper_caps", { })
	if typeof(caps) == TYPE_DICTIONARY:
		for id: Variant in caps:
			var cap: Variant = caps[id]
			var number: bool = typeof(cap) == TYPE_FLOAT or typeof(cap) == TYPE_INT
			if not number or float(cap) < 0.0 or float(cap) != floorf(float(cap)):
				problems.append("sleeper_caps '%s' must be a whole number, 0 or more" % id)
	return problems


## Prop weights name props and are numbers, 0 or more (biomes have them too).
static func check_props(props: Variant) -> PackedStringArray:
	var problems := PackedStringArray()
	if typeof(props) != TYPE_DICTIONARY:
		return problems
	for id: Variant in props:
		if not LevelLayout.PROP_CHARS.values().has(id):
			problems.append("prop_weights '%s' is not a prop (LevelLayout.PROP_CHARS)" % id)
		var w: Variant = props[id]
		if typeof(w) not in [TYPE_INT, TYPE_FLOAT] or float(w) < 0.0:
			problems.append("prop_weights '%s' must be a number, 0 or more" % id)
	return problems
