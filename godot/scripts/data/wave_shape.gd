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
	return problems
