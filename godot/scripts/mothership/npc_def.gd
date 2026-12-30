class_name NpcDef
extends RefCounted
## One of the crew, from data/npcs (Stage 5 step 6, Draft 32 D9):
## the name and title shown over the portrait, the portrait's placeholder
## initials, and the line used when they have nothing for you.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"title": { "type": TYPE_STRING },
	"portrait": { "type": TYPE_STRING },
	"line_idle": { "type": TYPE_STRING },
	"line_claims": { "type": TYPE_STRING },
	"line_talk": { "type": TYPE_STRING, "optional": true },
	"line_next": { "type": TYPE_STRING, "optional": true },
	"line_shop": { "type": TYPE_STRING, "optional": true },
}

var id: String = ""
var name: String = ""
var title: String = ""
## Manifest id of the portrait (a placeholder until the UI pass).
var portrait: String = ""
## In the mess hall with nothing to hand in (Draft 94).
var line_idle: String = ""
## When a reward waits in the claim queue.
var line_claims: String = ""
## Small talk, on TALK and UPGRADES ("" uses line_idle).
var line_talk: String = ""
## At a hand-in, when their next bounty is on the board ("" uses the quest's own
## line_done).
var line_next: String = ""
## On SHOP (Draft 60; "" uses line_talk).
var line_shop: String = ""


func talk() -> String:
	return line_talk if not line_talk.is_empty() else line_idle


func shop() -> String:
	return line_shop if not line_shop.is_empty() else talk()


static func from_dict(data: Dictionary) -> NpcDef:
	var def := NpcDef.new()
	DataSchema.apply(def, data)
	return def
