class_name ShopKeeper
extends RefCounted
## One NPC's shop in data/shops.json (Draft 60): the basic parts always on the
## shelf, and what their changing lots are drawn from.

const SCHEMA := {
	"npc": { "type": TYPE_STRING },
	"basics": { "type": TYPE_ARRAY, "min_items": 1 },
	"sells": { "type": TYPE_ARRAY, "min_items": 1, "values": ShopStock.CATEGORIES },
	"parts": { "type": TYPE_ARRAY, "min_items": 1 },
	"locked": { "type": TYPE_DICTIONARY, "optional": true },
	"quests_to_open": { "type": TYPE_INT, "min": 0.0, "max": 10.0, "optional": true },
}

var npc: String = ""
## Parts that never sell out.
var basics: Array = []
## The kinds of complete item it stocks (ShopStock.CATEGORIES).
var sells: Array = []
## Rare and epic parts its lots can be.
var parts: Array = []
## Category -> the upgrade effect it needs before it is stocked.
var locked: Dictionary = { }
## Side quests to do for this NPC before the shop opens.
var quests_to_open: int = 0


static func from_dict(data: Dictionary) -> ShopKeeper:
	var def := ShopKeeper.new()
	DataSchema.apply(def, data)
	return def
