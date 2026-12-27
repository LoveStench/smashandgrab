class_name PodDef
extends RefCounted
## Pod screen numbers from data/pod.json (DESIGN §9, Stage 3b plan D3). First
## pass, tuned live (F3): the pod upgrades through the Spacers ship tree and
## the stash at the mothership later.

const SCHEMA := {
	"pod_capacity": { "type": TYPE_INT, "min": 1.0, "max": 200.0 },
	"stash_capacity": { "type": TYPE_INT, "min": 1.0, "max": 2000.0 },
	"recycle_rate": { "type": TYPE_FLOAT, "min": 0.0, "max": 4.0 },
}

## Slots the pod carries home.
var pod_capacity: int = 12
## Slots in the stash at home.
var stash_capacity: int = 60
## Bits paid per recycled unit, as a share of the item's value
## (recycle_bits). Shops pay the full value (Draft 60).
var recycle_rate: float = 0.25


static func from_dict(data: Dictionary) -> PodDef:
	var def := PodDef.new()
	DataSchema.apply(def, data)
	return def
