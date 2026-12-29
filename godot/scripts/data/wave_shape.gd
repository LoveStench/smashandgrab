class_name WaveShape
extends RefCounted
## One shape a wave of the horde can take (DESIGN §5, Draft 66), from "shapes"
## in data/waves.json: which ways into the fight it uses, how its bodies are
## bunched, and how they move once they come.

## How a shape picks from the ways in.
const USES: Array[String] = ["one", "opposite", "all_but_one"]
const SCHEMA := {
	"weight": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"needs_ways": { "type": TYPE_INT, "min": 1.0, "max": 8.0 },
	"uses": { "type": TYPE_STRING, "values": USES },
	"size": { "type": TYPE_FLOAT, "min": 0.1, "max": 4.0 },
	"pack_low": { "type": TYPE_INT, "min": 1.0, "max": 40.0 },
	"pack_high": { "type": TYPE_INT, "min": 1.0, "max": 40.0 },
	"spread": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0 },
	"trail_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 6.0 },
	"one_spot": { "type": TYPE_BOOL, "optional": true },
	"small_kind": { "type": TYPE_STRING, "optional": true },
	"flank": { "type": TYPE_FLOAT, "min": 0.0, "max": 4.0, "optional": true },
	"rush": { "type": TYPE_FLOAT, "min": 1.0, "max": 3.0, "optional": true },
	"from_rank": { "type": TYPE_INT, "min": 1.0, "max": 3.0, "optional": true },
	"least_danger": { "type": TYPE_INT, "min": 0.0, "max": 100.0, "optional": true },
	"front_kind": { "type": TYPE_STRING, "optional": true },
	"front": { "type": TYPE_INT, "min": 0.0, "max": 12.0, "optional": true },
	"back_kind": { "type": TYPE_STRING, "optional": true },
	"back": { "type": TYPE_INT, "min": 0.0, "max": 20.0, "optional": true },
}
## Ways a shape needs so that one is always left open to run through.
const LEAST_WAYS := { "one": 1, "opposite": 3, "all_but_one": 3 }

var id: String = ""
var weight: float = 1.0
## It is only thrown where the player can be reached by this many ways.
var needs_ways: int = 1
var uses: String = "one"
## Bodies, as a multiple of the wave's size.
var size: float = 1.0
## Bodies in each loose pack, and how far a pack is scattered (pixels).
var pack_low: int = 4
var pack_high: int = 8
var spread: float = 48.0
## From the first pack to the last (seconds).
var trail_seconds: float = 1.0
## Every pack starts from the same place, so they come as a column.
var one_spot: bool = false
## What its small creatures are ("" keeps the hulk's own mix).
var small_kind: String = ""
## How wide its bodies swing round the player, as a multiple of the usual.
var flank: float = 1.0
## Above 1 they rush in at this many times their speed, and near the player
## they commit: they run on through where the player was.
var rush: float = 1.0
## It is only thrown from this rank (index into ThreatMeter.RANKS), on hulks at
## least this dangerous.
var from_rank: int = 1
var least_danger: int = 0
## Its first bodies are `front` of front_kind, then `back` of back_kind; the
## rest are the hulk's own mix. The shield: brutes, with spitters behind them.
var front_kind: String = ""
var front: int = 0
var back_kind: String = ""
var back: int = 0


static func from_dict(shape_id: String, data: Dictionary) -> WaveShape:
	var shape := WaveShape.new()
	DataSchema.apply(shape, data)
	shape.id = shape_id
	return shape


## Problems the schema cannot see.
static func cross_check(shape_id: String, data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if float(data.get("pack_high", 1)) < float(data.get("pack_low", 1)):
		problems.append("shape '%s' pack_high is below pack_low" % shape_id)
	var least: int = LEAST_WAYS.get(data.get("uses", "one"), 1)
	if float(data.get("needs_ways", 1)) < least:
		problems.append(
			"shape '%s' needs_ways must be at least %d, so one way stays open" % [shape_id, least]
		)
	for side: String in ["front", "back"]:
		if data.has(side) != data.has(side + "_kind"):
			problems.append("shape '%s' needs both %s and %s_kind" % [shape_id, side, side])
	return problems


## What the `nth` body in (from 0) must be, or "" for the hulk's own mix.
func kind_of(nth: int) -> String:
	if nth < front:
		return front_kind
	return back_kind if nth < front + back else ""


## Whether it may be thrown at this rank, on this hulk, with `ways` ways in.
func fits(ways: int, rank: int, danger: int) -> bool:
	return weight > 0.0 and ways >= needs_ways and rank >= from_rank and danger >= least_danger
