class_name VendingDef
extends RefCounted
## One vending machine kind from data/vending/<id>.json (DESIGN §5, Draft
## 21): it sells one run-power item, one per press, for `price` bits.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"item": { "type": TYPE_STRING },
	"price": { "type": TYPE_INT, "min": 1.0, "max": 100000.0 },
}

var id: String = ""
var display_name: String = ""
var item: String = ""
var price: int = 1


static func from_dict(data: Dictionary) -> VendingDef:
	var def := VendingDef.new()
	DataSchema.apply(def, data)
	return def
