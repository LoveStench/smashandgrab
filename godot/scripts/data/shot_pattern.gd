class_name ShotPattern
extends RefCounted
## One bullet pattern a group of shooters fires together (DESIGN §5, Draft 68),
## from "patterns" in data/patterns.json. Every one glows before it fires and
## leaves a gap that you fit through.

## fan: a spread of bullets at the player, the shooters taking turns.
## wall: a slow line across the room with one hole in it.
## ring: its creatures burst into a circle of bullets when they die.
## mark: circles on the floor where the player is going, then a blast.
const KINDS: Array[String] = ["fan", "wall", "ring", "mark"]
## No pattern may glow for less: that is what makes it fair.
const LEAST_TELL := 0.5
## The player and a little room on each side: what a gap must leave (pixels).
const LEAST_GAP := 30.0
const PLAYER_RADIUS := 10.0
const SCHEMA := {
	"kind": { "type": TYPE_STRING, "values": KINDS },
	"weight": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"least_danger": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
	"creature": { "type": TYPE_STRING },
	"group": { "type": TYPE_INT, "min": 1.0, "max": 8.0 },
	"tell_seconds": { "type": TYPE_FLOAT, "min": LEAST_TELL, "max": 4.0 },
	"volleys_low": { "type": TYPE_INT, "min": 1.0, "max": 8.0 },
	"volleys_high": { "type": TYPE_INT, "min": 1.0, "max": 8.0 },
	"volley_gap": { "type": TYPE_FLOAT, "min": 0.1, "max": 4.0 },
	"damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0 },
	"radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 160.0 },
	"shots": { "type": TYPE_INT, "min": 1.0, "max": 40.0, "optional": true },
	"speed": { "type": TYPE_FLOAT, "min": 10.0, "max": 600.0, "optional": true },
	"reach": { "type": TYPE_FLOAT, "min": 50.0, "max": 1200.0, "optional": true },
	"spread_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 90.0, "optional": true },
	"spacing": { "type": TYPE_FLOAT, "min": 4.0, "max": 200.0, "optional": true },
	"hole": { "type": TYPE_FLOAT, "min": 0.0, "max": 300.0, "optional": true },
	"lead_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0, "optional": true },
	"fuse_seconds": { "type": TYPE_FLOAT, "min": 0.5, "max": 5.0, "optional": true },
}

var id: String = ""
var kind: String = "fan"
var weight: float = 1.0
## Only on hulks at least this dangerous (difficulties' "danger").
var least_danger: int = 0
## Who fires it and how many of them come.
var creature: String = "spitter"
var group: int = 3
## The glow before the first volley.
var tell_seconds: float = LEAST_TELL
var volleys_low: int = 1
var volleys_high: int = 1
var volley_gap: float = 1.0
var damage: float = 0.0
## Size of a bullet, or of a marked blast.
var radius: float = 6.0
## Bullets in one volley (a wall uses as many as fit).
var shots: int = 1
var speed: float = 100.0
## How far a bullet flies.
var reach: float = 560.0
## fan: the angle between two bullets.
var spread_degrees: float = 15.0
## wall: pixels between two bullets, and half the width of the hole.
var spacing: float = 28.0
var hole: float = 50.0
## mark: how far ahead of the player it lands, and how long until it does.
var lead_seconds: float = 0.0
var fuse_seconds: float = 1.0


static func from_dict(pattern_id: String, data: Dictionary) -> ShotPattern:
	var pattern := ShotPattern.new()
	DataSchema.apply(pattern, data)
	pattern.id = pattern_id
	return pattern


## The most bullets one go of it puts in the air.
func most_bullets() -> int:
	if kind == "mark":
		return 0
	return shots * (group if kind == "ring" else volleys_high)


## Problems the schema cannot see: above all, that there is always a way through.
static func cross_check(pattern_id: String, data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var pattern: ShotPattern = from_dict(pattern_id, data)
	if pattern.volleys_high < pattern.volleys_low:
		problems.append("pattern '%s' volleys_high is below volleys_low" % pattern_id)
	if pattern.kind != "mark" and pattern.gap() < LEAST_GAP:
		problems.append(
			"pattern '%s' leaves a gap of %d px, the least is %d"
			% [pattern_id, roundi(pattern.gap()), roundi(LEAST_GAP)]
		)
	return problems


## Free pixels between two bullets where you would meet them: a fan and a ring
## at mid range, a wall at its hole.
func gap() -> float:
	const MEETS := 160.0
	match kind:
		"fan":
			return deg_to_rad(spread_degrees) * MEETS - radius * 2.0
		"ring":
			return TAU / shots * MEETS - radius * 2.0
		"wall":
			return (hole - radius) * 2.0
	return INF
