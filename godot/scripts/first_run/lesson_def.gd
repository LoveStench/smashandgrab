class_name LessonDef
extends RefCounted
## One lesson of the first run (data/first_run.json, Draft 94): where it shows and
## when, who says what, and the one part of the screen it leaves lit.

const WHERE: Array[String] = [
	"deck",
	"shop",
	"quests",
	"bench",
	"upgrades",
	"altar",
	"launch",
	"cannon",
	"raid",
	"pod",
]
## What has to be true; ShipGuide, RaidLessons and PodLesson know how to tell.
const WHEN: Array[String] = [
	"new",
	"died",
	"undressed",
	"has_better",
	"dressed",
	"first_hulk",
	"crate",
	"nest",
	"rank",
	"pod",
	"fits",
	"back",
	"can_sell",
	"on_sell_tab",
	"picked",
	"can_upgrade",
	"bounty",
	"bounty_ready",
	"doctor",
	"lee",
	"mabel",
	"umbra",
	"altar",
	"altar_parts",
	"bench",
	"plan",
	"can_make",
	"made",
	"tier",
	"new_shelf",
	"new_can_buy",
	"new_short",
	"everyone",
	"jobs_up",
	"nothing_up",
	"job_out",
	"bench_job",
	"no_jobs",
	"note_out",
	"remind:note",
	"remind:quests",
	"remind:upgrades",
	"remind:bench",
	"board:doctor",
	"board:lee",
	"board:umbra",
	"board:mabel",
	"paper:gideon",
	"paper:doctor",
	"paper:lee",
	"paper:umbra",
	"paper:mabel",
	"have:doctor",
	"have:lee",
	"have:umbra",
	"taken:doctor",
	"taken:lee",
	"taken:umbra",
	"done:gideon",
	"done:doctor",
	"done:lee",
	"done:umbra",
	"done:mabel",
	"rite:minor_full",
	"rite:major_ready",
	"rite:major_tab",
	"rite:major_lay",
	"rite:major_full",
	"rite:called_minor",
	"rite:called_major",
	"craft",
	"tune",
	"rack",
]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"where": { "type": TYPE_STRING, "values": WHERE },
	"when": { "type": TYPE_STRING, "values": WHEN },
	"after": { "type": TYPE_STRING, "optional": true },
	"light": { "type": TYPE_STRING, "optional": true },
	"hint": { "type": TYPE_BOOL, "optional": true },
	"who": { "type": TYPE_STRING },
	"words": { "type": TYPE_STRING },
	"at": { "type": TYPE_ARRAY, "min_items": 2 },
}
## Longest line that fits the box.
const MOST_LETTERS := 70

var id: String = ""
var where: String = ""
var when: String = ""
## The lesson that has to be seen first, or "".
var after: String = ""
## The part left lit ("deck:shop"); "" for one that is found in the raid, and on
## the ship for one where somebody only talks.
var light: String = ""
## It only stands there while it is true, and stops nothing (FirstRun.hint). It comes
## back as often as it is true.
var hint: bool = false
var who: String = ""
## "{interact}" stands for the key it is on (LessonMask).
var words: String = ""
## Where the box stands on the 960x540 screen.
var at := Vector2.ZERO


static func from_dict(data: Dictionary) -> LessonDef:
	var def := LessonDef.new()
	var plain: Dictionary = data.duplicate()
	plain.erase("at")
	DataSchema.apply(def, plain)
	var place: Array = data.get("at", [])
	if place.size() == 2:
		def.at = Vector2(float(place[0]), float(place[1]))
	return def
