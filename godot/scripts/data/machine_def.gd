class_name MachineDef
extends RefCounted
## One of the hulk's machines from data/machines/<id>.json (DESIGN §8, Draft
## 86): it runs on a fixed beat, looks at nothing, and hurts you and the swarm
## alike. Nobody can start, stop or break one. What each does is in
## RaidMachines. Enemy damage grows with the hulk's toughness.

const HAULER := "hauler"
const FIRE_PIPE := "fire_pipe"
const ARC_COIL := "arc_coil"
const MAW := "maw"
const BOOM := "boom"
## Every id RaidMachines knows; the lint refuses any other.
const KNOWN: Array[String] = [HAULER, FIRE_PIPE, ARC_COIL, MAW, BOOM]
const SCHEMA := {
	"id": { "type": TYPE_STRING, "values": KNOWN },
	"name": { "type": TYPE_STRING },
	"biome": { "type": TYPE_STRING },
	"period": { "type": TYPE_FLOAT, "min": 1.0, "max": 60.0 },
	"tell": { "type": TYPE_FLOAT, "min": 0.3, "max": 10.0, "optional": true },
	"on": { "type": TYPE_FLOAT, "min": 0.05, "max": 20.0, "optional": true },
	"player_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0 },
	"player_every": { "type": TYPE_FLOAT, "min": 0.05, "max": 5.0, "optional": true },
	"enemy_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 5000.0 },
	"enemy_every": { "type": TYPE_FLOAT, "min": 0.05, "max": 5.0, "optional": true },
	"burn_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0, "optional": true },
	"burn_dps": { "type": TYPE_FLOAT, "min": 0.0, "max": 500.0, "optional": true },
	"shove": { "type": TYPE_FLOAT, "min": 0.0, "max": 1200.0, "optional": true },
	"radius": { "type": TYPE_FLOAT, "min": 8.0, "max": 300.0, "optional": true },
	"inner": { "type": TYPE_FLOAT, "min": 0.0, "max": 300.0, "optional": true },
	"blade": { "type": TYPE_FLOAT, "min": 2.0, "max": 40.0, "optional": true },
	"jump": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0, "optional": true },
	"most_jumps": { "type": TYPE_INT, "min": 0.0, "max": 40.0, "optional": true },
	"speed": { "type": TYPE_FLOAT, "min": 60.0, "max": 900.0, "optional": true },
	"length": { "type": TYPE_FLOAT, "min": 32.0, "max": 600.0, "optional": true },
	"min_tiles": { "type": TYPE_INT, "min": 6.0, "max": 80.0, "optional": true },
}

var id: String = ""
var name: String = ""
## It only stands in rooms of this biome.
var biome: String = ""
## Seconds from one beat to the next, of which this many warn and this many hurt
## (the hauler takes as long as its rail is).
var period: float = 6.0
var tell: float = 1.0
var on: float = 1.0
## Damage once a beat; or, with an `every`, again and again while it is on.
var player_damage: float = 0.0
var player_every: float = 0.0
var enemy_damage: float = 0.0
var enemy_every: float = 0.0
var burn_seconds: float = 0.0
var burn_dps: float = 0.0
## How hard it throws you off.
var shove: float = 0.0
## Round machines hurt this far from their middle.
var radius: float = 0.0
## The boom never stops: one turn a period. Its blades start this far out and
## reach half this far to each side of the arm.
var inner: float = 0.0
var blade: float = 0.0
## The coil's bolt goes on to bodies this close, so many times at most.
var jump: float = 0.0
var most_jumps: int = 0
## The hauler: pixels a second, how long the car is, and its shortest rail.
var speed: float = 0.0
var length: float = 0.0
var min_tiles: int = 0


static func from_dict(data: Dictionary) -> MachineDef:
	var def := MachineDef.new()
	DataSchema.apply(def, data)
	return def


## It goes round and round, with no beat and no warning but itself.
func turns() -> bool:
	return id == BOOM


## Seconds it hurts for on each beat; `run` is the hauler's rail in pixels.
func on_seconds(run: float = 0.0) -> float:
	return (run + length) / speed if speed > 0.0 else on


## Its warning and its hurting must fit in a beat, in a biome there is.
static func cross_check(data: Dictionary, biomes: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	var def: MachineDef = from_dict(data)
	if not biomes.has(def.biome):
		problems.append("biome '%s' has no biome file" % def.biome)
	if def.turns():
		if def.inner >= def.radius or def.blade <= 0.0:
			problems.append("blades need 'inner' below 'radius' and a 'blade'")
		return problems
	if not data.has("tell"):
		problems.append("needs 'tell': it must warn before it hurts")
	var busy: float = def.tell + def.on_seconds(def.min_tiles * RoomGrid.TILE)
	if busy >= def.period:
		problems.append("the beat (%s s) is shorter than warning and hurting" % def.period)
	return problems
