class_name BuffDef
extends RefCounted
## One raid buff from data/buffs/<id>.json (D3, Draft 34): collected as a
## power-up dropped in the raid (Draft 50), it lasts the whole raid. Each stack adds `amount`
## to one stat: damage, fire_rate, move_speed and magnet are fractions (0.1 =
## +10%), max_health is health points and oxygen is seconds. Buffs are run
## power: never items and never saved.

const STATS: Array[String] = ["damage", "fire_rate", "move_speed", "magnet", "max_health", "oxygen"]
## Stats whose amount is a fraction shown as a percentage.
const PERCENT_STATS: Array[String] = ["damage", "fire_rate", "move_speed", "magnet"]
const SHORT_MAX := 8

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"short": { "type": TYPE_STRING },
	"stat": { "type": TYPE_STRING, "values": STATS },
	"amount": { "type": TYPE_FLOAT, "min": 0.001, "max": 1000.0 },
	"colour": { "type": TYPE_STRING },
}

var id: String = ""
var name: String = ""
## The HUD's label ("DMG"), at most SHORT_MAX characters.
var short: String = ""
var stat: String = ""
var amount: float = 0.0
## The power-up diamond's colour (hex).
var colour: String = "a66bff"


static func from_dict(data: Dictionary) -> BuffDef:
	var def := BuffDef.new()
	DataSchema.apply(def, data)
	return def


## Rules the schema cannot express; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if str(data.get("short", "")).length() > SHORT_MAX:
		problems.append("short is longer than %d characters" % SHORT_MAX)
	if not Color.html_is_valid(str(data.get("colour", ""))):
		problems.append("colour '%s' is not a hex colour" % data.get("colour", ""))
	var stat: String = str(data.get("stat", ""))
	if PERCENT_STATS.has(stat) and float(data.get("amount", 0.0)) > 1.0:
		problems.append("a %s amount is a fraction (0.1 = +10%%), at most 1" % stat)
	return problems


## What `stacks` of this buff add, as the HUD shows it: "+10%", "+15", "+20 s".
func bonus_text(stacks: int) -> String:
	var total: float = amount * stacks
	if PERCENT_STATS.has(stat):
		return "+%d%%" % roundi(total * 100.0)
	if stat == "oxygen":
		return "+%d s" % roundi(total)
	return "+%d" % roundi(total)


## The HUD and side-panel line: "DMG +20%".
func label(stacks: int) -> String:
	return "%s %s" % [short, bonus_text(stacks)]
