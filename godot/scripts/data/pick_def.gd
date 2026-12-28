class_name PickDef
extends RefCounted
## One power-up of a pick (DESIGN §4, Draft 68), from "picks" in
## data/picks.json. Unlike the buffs it changes how you play, whatever gun you
## hold. Taking it again makes it stronger, once. What each one does is in
## PickEffects; the numbers here mean what fits it.

## Every id PickEffects knows; the lint refuses any other.
const KNOWN: Array[String] = [
	"hot_heels",
	"live_wire",
	"return_to_sender",
	"chain_reaction",
	"bone_splinters",
	"nothing_to_lose",
	"cash_back",
	"shoulder_charge",
]
const MOST := 2
## The words must be read in a glance under a token.
const LONGEST_TEXT := 24
const SCHEMA := {
	"name": { "type": TYPE_STRING },
	"text": { "type": TYPE_STRING },
	"icon": { "type": TYPE_INT, "min": 0.0, "max": 31.0 },
	"amount": { "type": TYPE_FLOAT, "min": 0.0, "max": 500.0 },
	"more": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"every": { "type": TYPE_INT, "min": 1.0, "max": 500.0, "optional": true },
	"count": { "type": TYPE_INT, "min": 1.0, "max": 12.0, "optional": true },
	"radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0, "optional": true },
	"below": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
}

var id: String = ""
var name: String = ""
## What it does, in a few words.
var text: String = ""
## Its frame in picks.png.
var icon: int = 0
## The main number: damage, damage a second, health, or a share.
var amount: float = 0.0
## The second one adds this share of `amount`.
var more: float = 0.0
## Hits, kills or bits between two goes.
var every: int = 1
## Targets, splinters, or creatures pierced.
var count: int = 1
var radius: float = 0.0
var seconds: float = 0.0
## nothing_to_lose: the share of health it starts at.
var below: float = 0.0


static func from_dict(pick_id: String, data: Dictionary) -> PickDef:
	var def := PickDef.new()
	DataSchema.apply(def, data)
	def.id = pick_id
	return def


## The main number with `held` of them.
func amount_at(held: int) -> float:
	return amount * (1.0 + more * maxi(held - 1, 0))
