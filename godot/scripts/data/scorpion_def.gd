class_name ScorpionDef
extends RefCounted
## The numbers of the Scorpion, the stalker (Stage 16), from data/scorpion.json, tuned
## live (F3). Its health, size and walking speed are in data/enemies/scorpion.json.

## The fields that name what it drops.
const DROPS: Array[String] = ["club_drop", "gland_drop", "core_drop"]
const SCHEMA := {
	"hide_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"hide_worn": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"open_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"open_slash_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 40.0 },
	"piece_share": { "type": TYPE_FLOAT, "min": 0.1, "max": 1.0 },
	"later_hunts": { "type": TYPE_FLOAT, "min": 0.5, "max": 5.0 },
	"rest_seconds": { "type": TYPE_FLOAT, "min": 0.2, "max": 6.0 },
	"meaner": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.3 },
	"rest_meaner": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.45 },
	"last_hide": { "type": TYPE_FLOAT, "min": 0.1, "max": 2.0 },
	"press": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.5 },
	"press_meaner": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.7 },
	"lead_meaner": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.5 },
	"lead": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0 },
	"sweep_windup": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"sweep_reach": { "type": TYPE_FLOAT, "min": 40.0, "max": 240.0 },
	"sweep_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0 },
	"cut_windup": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"cut_reach": { "type": TYPE_FLOAT, "min": 40.0, "max": 240.0 },
	"cut_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0 },
	"stab_windup": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"stab_reach": { "type": TYPE_FLOAT, "min": 40.0, "max": 300.0 },
	"stab_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0 },
	"stuck_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"spray_windup": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"spray_shots": { "type": TYPE_INT, "min": 1, "max": 30 },
	"spray_speed": { "type": TYPE_FLOAT, "min": 50.0, "max": 600.0 },
	"spray_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"throw_windup": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"throw_radius": { "type": TYPE_FLOAT, "min": 10.0, "max": 150.0 },
	"throw_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0 },
	"ram_windup": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"ram_speed": { "type": TYPE_FLOAT, "min": 100.0, "max": 1200.0 },
	"ram_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0 },
	"flung_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"charge_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 5.0 },
	"horde_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"after_escapes": { "type": TYPE_INT, "min": 0, "max": 100 },
	"comes_from": { "type": TYPE_FLOAT, "min": 0.0, "max": 600.0 },
	"comes_by": { "type": TYPE_FLOAT, "min": 0.0, "max": 600.0 },
	"roar_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"roar_again_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"return_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 240.0 },
	"return_sooner": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.5 },
	"pod_return_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"club_drop": { "type": TYPE_STRING },
	"gland_drop": { "type": TYPE_STRING },
	"core_drop": { "type": TYPE_STRING },
}

## What gets through its plates, and how much more for each piece it has lost.
var hide_scale: float = 0.6
var hide_worn: float = 0.2
## What gets through while its blade is stuck; a slash then is worth far more.
var open_scale: float = 2.0
var open_slash_scale: float = 10.0
## A piece comes off at this share of the health one hunt costs it, if you keep to
## its side; otherwise the whole of that health takes the most hurt one.
var piece_share: float = 0.6
## The second and third hunts each cost it this many times the health of the first.
var later_hunts: float = 2.0
## Between two attacks.
var rest_seconds: float = 0.55
## Each piece it has lost makes it this much faster, and its warnings shorter by half as much.
var meaner: float = 0.2
## Each piece it has lost makes its rests this much shorter.
var rest_meaner: float = 0.35
## What gets through in the last hunt, whichever side you hit.
var last_hide: float = 0.7
## How much of its walking speed it keeps while it winds up a blow, and how much more
## for each piece it has lost.
var press: float = 0.35
var press_meaner: float = 0.25
## How much better it guesses where you are heading for each piece it has lost.
var lead_meaner: float = 0.15
## How well it guesses where you are heading (1 = exactly).
var lead: float = 0.7
## Each attack: its warning, how far it gets and what it does to you.
var sweep_windup: float = 0.8
var sweep_reach: float = 112.0
var sweep_damage: float = 22.0
var cut_windup: float = 0.6
var cut_reach: float = 96.0
var cut_damage: float = 16.0
var stab_windup: float = 0.75
var stab_reach: float = 124.0
var stab_damage: float = 30.0
## How long the blade is stuck in the floor after a stab.
var stuck_seconds: float = 1.3
var spray_windup: float = 0.7
var spray_shots: int = 7
var spray_speed: float = 230.0
var spray_damage: float = 8.0
var throw_windup: float = 0.9
var throw_radius: float = 44.0
var throw_damage: float = 18.0
var ram_windup: float = 0.85
var ram_speed: float = 520.0
var ram_damage: float = 24.0
## One of the swarm, knocked into you by the club.
var flung_damage: float = 8.0
## How much faster than its walk it charges in.
var charge_scale: float = 2.6
## The share of the usual horde that keeps coming while it hunts.
var horde_share: float = 0.24
## It is on no hulk until you have got out alive this often; then it first comes
## between these two, in seconds.
var after_escapes: int = 3
var comes_from: float = 30.0
var comes_by: float = 70.0
## It roars this long before it comes in, the first time and each time after.
var roar_seconds: float = 2.8
var roar_again_seconds: float = 1.5
## Fended off, it is gone this long, less this share of it each time after.
var return_seconds: float = 35.0
var return_sooner: float = 0.4
## With a pod set off it is back within this.
var pod_return_seconds: float = 8.0
## The parts it gives, and nothing else ever does: with its club, with its glands, and
## when it dies.
var club_drop: String = ""
var gland_drop: String = ""
var core_drop: String = ""


static func from_dict(data: Dictionary) -> ScorpionDef:
	var def := ScorpionDef.new()
	DataSchema.apply(def, data)
	return def


## What comes with piece `piece` (ScorpionBody.Piece).
func drop_of(piece: int) -> String:
	return club_drop if piece == ScorpionBody.Piece.CLUB else gland_drop
