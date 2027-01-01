class_name WeaponDef
extends RefCounted
## One ranged weapon from data/weapons/<id>.json. No weapon uses ammo
## (Draft 40): rate, spread, range and volley pauses set them apart. `mode`
## says how it hurts (Draft 53): most throw shots (ProjectileSim), the rest
## strike at once or throw something that lands (GunRig). A flesh gun feeds:
## `fed` lists what changes at each of its three stages (FedMeter).

## What a shot looks like, in ProjectileView's order. After the first three,
## each has a picture assets/art/raid/bullet_<art>.png.
const SHOT_ARTS: Array[String] = [
	"round",
	"slug",
	"rocket",
	"nail",
	"flame",
	"saw",
	"harpoon",
	"shell",
	"dart",
	"needle",
	"grub",
]
## shots: projectiles. cone: everything in an arc. line: everything along the
## aim to the wall. chain: hops from body to body. tether: strings to the
## nearest, big ones first. lob: thrown to the cursor; `payload` lands.
## How the player holds it: a row of the player's sheet (PlayerSprite).
const HELD: Array[String] = [
	"pistol",
	"smg",
	"rifle",
	"shotgun",
	"launcher",
	"heavy",
	"sprayer",
	"living",
]
const MODES: Array[String] = ["shots", "cone", "line", "chain", "tether", "lob"]
const PAYLOADS: Array[String] = ["blast", "puddle", "mine", "turret"]
const FED_STAGES := 3
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"held": { "type": TYPE_STRING, "values": HELD, "optional": true },
	"damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"fire_rate": { "type": TYPE_FLOAT, "min": 0.1, "max": 60.0 },
	"projectile_speed": { "type": TYPE_FLOAT, "min": 1.0, "max": 1900.0 },
	"spread_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 90.0 },
	"max_range": { "type": TYPE_FLOAT, "min": 1.0 },
	"knockback": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0 },
	"pierce": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"shot_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 16.0 },
	"punch": { "type": TYPE_FLOAT, "min": 0.0, "max": 8.0 },
	"fire_cue": { "type": TYPE_STRING },
	"noise": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0, "optional": true },
	"pellets": { "type": TYPE_INT, "min": 1.0, "max": 24.0, "optional": true },
	"volley": { "type": TYPE_INT, "min": 1.0, "max": 16.0, "optional": true },
	"volley_pause": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"shot_art": { "type": TYPE_STRING, "values": SHOT_ARTS, "optional": true },
	"family": { "type": TYPE_STRING, "optional": true },
	"blast_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"blast_player_damage": { "type": TYPE_FLOAT, "min": 0.0, "optional": true },
	"blast_container_damage": { "type": TYPE_FLOAT, "min": 0.0, "optional": true },
	"blast_cue": { "type": TYPE_STRING, "optional": true },
	"mode": { "type": TYPE_STRING, "values": MODES, "optional": true },
	"payload": { "type": TYPE_STRING, "values": PAYLOADS, "optional": true },
	"colour": { "type": TYPE_STRING, "optional": true },
	"flies_over": { "type": TYPE_BOOL, "optional": true },
	"flesh": { "type": TYPE_BOOL, "optional": true },
	"fed": { "type": TYPE_DICTIONARY, "optional": true },
	"range_min": { "type": TYPE_FLOAT, "min": 0.0, "max": 2000.0, "optional": true },
	"move_scale": { "type": TYPE_FLOAT, "min": 0.1, "max": 1.0, "optional": true },
	"spin_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0, "optional": true },
	"spin_rate": { "type": TYPE_FLOAT, "min": 0.1, "max": 60.0, "optional": true },
	"charge_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0, "optional": true },
	"bounces": { "type": TYPE_INT, "min": 0.0, "max": 20.0, "optional": true },
	"rehit_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"homing": { "type": TYPE_FLOAT, "min": 0.0, "max": 40.0, "optional": true },
	"splinters": { "type": TYPE_INT, "min": 0.0, "max": 6.0, "optional": true },
	"splinter_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0, "optional": true },
	"burn_dps": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0, "optional": true },
	"burn_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0, "optional": true },
	"plague_dps": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0, "optional": true },
	"plague_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0, "optional": true },
	"plague_jumps": { "type": TYPE_INT, "min": 0.0, "max": 8.0, "optional": true },
	"plague_reach": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"slow_scale": { "type": TYPE_FLOAT, "min": 0.05, "max": 1.0, "optional": true },
	"pin_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0, "optional": true },
	"stick_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0, "optional": true },
	"stick_blast_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 10000.0, "optional": true },
	"stick_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 10000.0, "optional": true },
	"arc_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 360.0, "optional": true },
	"line_width": { "type": TYPE_FLOAT, "min": 0.0, "max": 64.0, "optional": true },
	"stab_every": { "type": TYPE_INT, "min": 2.0, "max": 9.0, "optional": true },
	"stab_scale": { "type": TYPE_FLOAT, "min": 0.1, "max": 20.0, "optional": true },
	"stab_reach": { "type": TYPE_FLOAT, "min": 1.0, "max": 400.0, "optional": true },
	"cuts_shots": { "type": TYPE_INT, "min": 0.0, "max": 30.0, "optional": true },
	"targets": { "type": TYPE_INT, "min": 1.0, "max": 16.0, "optional": true },
	"jump_reach": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"big_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 20.0, "optional": true },
	"heal_on_hit": { "type": TYPE_FLOAT, "min": 0.0, "max": 50.0, "optional": true },
	"flight_seconds": { "type": TYPE_FLOAT, "min": 0.05, "max": 5.0, "optional": true },
	"scatter": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0, "optional": true },
	"bomblets": { "type": TYPE_INT, "min": 0.0, "max": 12.0, "optional": true },
	"bomblet_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"bomblet_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 10000.0, "optional": true },
	"puddle_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0, "optional": true },
	"puddle_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0, "optional": true },
	"puddle_dps": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0, "optional": true },
	"max_out": { "type": TYPE_INT, "min": 1.0, "max": 24.0, "optional": true },
	"trigger_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0, "optional": true },
	"life_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0, "optional": true },
	"turret_rate": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0, "optional": true },
	"bonus_bits": { "type": TYPE_INT, "min": 0.0, "max": 100.0, "optional": true },
	"bonus_threat": { "type": TYPE_FLOAT, "min": 0.0, "max": 50.0, "optional": true },
	"one_handed": { "type": TYPE_BOOL, "optional": true },
	"crit_every": { "type": TYPE_INT, "min": 0.0, "max": 100.0, "optional": true },
	"crit_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0, "optional": true },
	"rush_bonus": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"rush_max": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0, "optional": true },
	"rush_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0, "optional": true },
	"pull_reach": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"dash_shove": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"spin_keep": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0, "optional": true },
	"wall_bounces": { "type": TYPE_INT, "min": 0.0, "max": 4.0, "optional": true },
	"daisy_reach": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"jackpot_every": { "type": TYPE_INT, "min": 0.0, "max": 1000.0, "optional": true },
	"jackpot_bits": { "type": TYPE_INT, "min": 0.0, "max": 1000.0, "optional": true },
	"bits_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"heal_every": { "type": TYPE_INT, "min": 0.0, "max": 1000.0, "optional": true },
	"hunger_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"fed_floor": { "type": TYPE_INT, "min": 1.0, "max": 3.0, "optional": true },
}

var id: String = ""
var display_name: String = ""
var held: String = "rifle"
var damage: float = 0.0
var fire_rate: float = 1.0
var projectile_speed: float = 1.0
var spread_degrees: float = 0.0
var max_range: float = 1.0
var knockback: float = 0.0 ## Impulse along the shot on each enemy hit.
var pierce: int = 0 ## Extra enemies one shot passes through after the first.
var shot_radius: float = 2.0 ## Added to the enemy radius for hits (bigger = easier to hit).
var punch: float = 1.0 ## Scales the shot's feel: shake, camera kick, recoil, muzzle flash.
var fire_cue: String = ""
## Gunfire noise (Draft 28): firing wakes sleepers within this many pixels,
## through walls (louder guns reach further). 0 = silent.
var noise: float = 0.0
## Projectiles per shot, each with its own random angle inside the spread
## (the shotgun); 1 for everything else.
var pellets: int = 1
## Shots in one volley (the RPG's four rockets): one press fires them all,
## `fire_rate` a second, then the gun waits `volley_pause` seconds more.
## 1 for everything else.
var volley: int = 1
var volley_pause: float = 0.0
var shot_art: String = "round"
## What quests count it as ("" for its own id): the bay shotgun is a shotgun.
var family: String = ""
## Above 0: the shot explodes when it hits an enemy, a wall or a container,
## or at the end of its range (the RPG). damage is then what the blast does
## to every enemy in the radius (no separate direct hit), shoving them out.
var blast_radius: float = 0.0
var blast_player_damage: float = 0.0
var blast_container_damage: float = 0.0

var blast_cue: String = "rocket_blast"
var mode: String = "shots"
var payload: String = "blast"
## The gun's effects (hex): beams, rings, blasts.
var colour: String = "ffcc33"
## Shots pass over creatures and burst only at the end of their range.
var flies_over: bool = false
## A flesh gun: it feeds, and its blueprint waits on the Doctor.
var flesh: bool = false
## Field -> its value at stages 1, 2 and 3.
var fed: Dictionary = { }
## Above 0: each shot's range is random from this to max_range (flames).
var range_min: float = 0.0
## The player's speed while firing (or spinning) this gun.
var move_scale: float = 1.0
## Above 0: the gun winds up over this long, from spin_rate to fire_rate.
var spin_seconds: float = 0.0
var spin_rate: float = 1.0
## Above 0: hold this long for each shot; letting go loses the charge.
var charge_seconds: float = 0.0
## Walls a shot skates off before one stops it.
var bounces: int = 0
## Above 0: the shot passes through everything (brutes too) and cuts all it
## touches again this often.
var rehit_seconds: float = 0.0
## How hard a shot turns towards the nearest creature (radians a second).
var homing: float = 0.0
## Small shots thrown off by each hit, each doing splinter_damage.
var splinters: int = 0
var splinter_damage: float = 0.0
## Not a gun of yours but what a power-up or a line on gear does: it never sets
## creatures alight by chance. Not in the data.
var is_effect: bool = false
## What a hit leaves behind: burning, plague, slowed creatures.
var burn_dps: float = 0.0
var burn_seconds: float = 0.0
var plague_dps: float = 0.0
var plague_seconds: float = 0.0
## A plagued creature that dies passes it to this many within plague_reach.
var plague_jumps: int = 0
var plague_reach: float = 0.0
## Speed left to a creature standing in the puddle (1 = no slow).
var slow_scale: float = 1.0
## Above 0: a hit carries a small creature off and pins it to the wall.
var pin_seconds: float = 0.0
## Above 0: the shot sticks in a big creature and goes off this much later,
## doing stick_damage to it and stick_blast_damage to all in blast_radius.
var stick_seconds: float = 0.0
var stick_damage: float = 0.0
var stick_blast_damage: float = 0.0
## Cone guns: the whole width of the arc.
var arc_degrees: float = 0.0
## Line guns: half the width of the line.
var line_width: float = 0.0
## Swung cone guns (BladeCombo): every so many blows is a stab instead, along a line this
## long, for this many times the damage; and each blow cuts this many enemy bullets.
var stab_every: int = 0
var stab_scale: float = 1.0
var stab_reach: float = 0.0
var cuts_shots: int = 0
## Chain and tether guns: the most creatures struck at once.
var targets: int = 1
## Chain guns: the furthest hop.
var jump_reach: float = 0.0
## Tether guns: damage to big creatures is this many times more.
var big_scale: float = 1.0
## Health back for each bite that lands (the Maw, once fed).
var heal_on_hit: float = 0.0
## Lobs: time in the air, and how far off the cursor one can land.
var flight_seconds: float = 0.4
var scatter: float = 0.0
## Blasts thrown out by a shell that bursts, and what each does. A mine, or
## a turret whose time is up, bursts as one of these.
var bomblets: int = 0
var bomblet_radius: float = 0.0
var bomblet_damage: float = 0.0
## Puddles: size, life and damage a second.
var puddle_radius: float = 0.0
var puddle_seconds: float = 0.0
var puddle_dps: float = 0.0
## Mines and turrets out at once; one more sets off the oldest.
var max_out: int = 1
## Mines: how close a creature sets one off.
var trigger_radius: float = 0.0
## Turrets: how long one lasts and how fast it fires. Its shots use the
## gun's own damage, spread, speed and range.
var life_seconds: float = 0.0
var turret_rate: float = 0.0
## Greed guns: extra bits and extra threat for each kill.
var bonus_bits: int = 0
var bonus_threat: float = 0.0
## Can be carried as a pair (Draft 58).
var one_handed: bool = false
## What mods add (Draft 58). Every `crit_every`th shot does `crit_scale` times
## the damage.
var crit_every: int = 0
var crit_scale: float = 1.0
## Each kill fires this much faster, up to rush_max, until rush_seconds pass
## without one.
var rush_bonus: float = 0.0
var rush_max: float = 0.0
var rush_seconds: float = 0.0
## A kill pulls the loot this close to it over to the player.
var pull_reach: float = 0.0
## A dash with the gun in hand shoves everything this close.
var dash_shove: float = 0.0
## Stays wound up this long after the trigger is let go.
var spin_keep: float = 0.0
## A beam turns back off this many walls.
var wall_bounces: int = 0
## A mine going off sets off its neighbours this close.
var daisy_reach: float = 0.0
## Every `jackpot_every`th kill throws out `jackpot_bits`.
var jackpot_every: int = 0
var jackpot_bits: int = 0
## Extra bits per kill, on average.
var bits_share: float = 0.0
## Every so many kills give back 1 health.
var heal_every: int = 0
## A flesh gun goes hungry this many times as fast, and never drops below this
## feeding stage.
var hunger_scale: float = 1.0
var fed_floor: int = 1
## What tells this gun's shots from another's with different mods
## (ProjectileSim.source_of).
var source_key: String = ""

var _stages: Array[WeaponDef] = []
var _splinter: WeaponDef
var _crit: WeaponDef
var _bomblet: WeaponDef


## True for a shot that explodes (the RPG).
func explodes() -> bool:
	return blast_radius > 0.0


## The gun a kill is put down to in quest objectives.
func kill_id() -> String:
	return family if not family.is_empty() else id


## Index into SHOT_ARTS; whatever explodes is a rocket unless it says.
func shot_style() -> int:
	if explodes() and shot_art == SHOT_ARTS[0]:
		return 2
	return maxi(SHOT_ARTS.find(shot_art), 0)


func tint() -> Color:
	return Color(colour)


## The gun as it is at feeding stage 1-3; itself if it does not feed.
func at_stage(stage: int) -> WeaponDef:
	if fed.is_empty():
		return self
	if _stages.is_empty():
		for k: int in FED_STAGES:
			_stages.append(_grown(k))
	return _stages[clampi(stage, 1, FED_STAGES) - 1]


## Forgets the worked-out stages (F3 changed the gun).
func refresh() -> void:
	_stages.clear()
	_splinter = null
	_crit = null
	_bomblet = null


## The small shot each hit throws off: it spreads no fire or plague.
func splinter() -> WeaponDef:
	if _splinter == null:
		_splinter = _copy()
		_splinter.splinters = 0
		_splinter.damage = splinter_damage
		_splinter.max_range = 90.0
		_splinter.pierce = 0
		_splinter.rehit_seconds = 0.0
		_splinter.burn_seconds = 0.0
		_splinter.plague_seconds = 0.0
	return _splinter


## The gun's one shot in every `crit_every` that hits harder.
func crit() -> WeaponDef:
	if _crit == null:
		_crit = _copy()
		_crit.punch = minf(punch * 1.5, 8.0)
		_crit.shot_radius = shot_radius * 1.6
		for field: String in ModDef.GROUPS["damage"]:
			_crit.set(field, float(get(field)) * crit_scale)
	return _crit


## The small bombs a rocket splits into: quieter, and kinder to the player.
func bomblet() -> WeaponDef:
	if _bomblet == null:
		_bomblet = _copy()
		_bomblet.blast_cue = "small_blast"
		_bomblet.colour = "ff8a1e"
		_bomblet.blast_player_damage = blast_player_damage * 0.3
		_bomblet.blast_container_damage = blast_container_damage * 0.3
	return _bomblet


## A copy to work mods into, feeding stages and all.
func modded_copy() -> WeaponDef:
	var def: WeaponDef = _copy()
	def.fed = fed.duplicate(true)
	return def


## What ProjectileSim numbers its shots by.
func source() -> String:
	return source_key if not source_key.is_empty() else id


func _grown(index: int) -> WeaponDef:
	var def: WeaponDef = _copy()
	for field: String in fed:
		var value: Variant = (fed[field] as Array)[index]
		def.set(field, int(value) if typeof(def.get(field)) == TYPE_INT else float(value))
	return def


func _copy() -> WeaponDef:
	var def := WeaponDef.new()
	for field: String in SCHEMA:
		if field != "fed":
			def.set(field, get(field))
	def.source_key = source_key
	return def


static func from_dict(data: Dictionary) -> WeaponDef:
	var def := WeaponDef.new()
	DataSchema.apply(def, data)
	return def


## Rules the schema cannot express; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if data.has("colour") and not Color.html_is_valid(str(data["colour"])):
		problems.append("colour '%s' is not a hex colour" % data["colour"])
	var needs := { "cone": "arc_degrees", "line": "line_width", "chain": "jump_reach" }
	var how: String = str(data.get("mode", "shots"))
	if needs.has(how) and not data.has(needs[how]):
		problems.append("a %s gun needs '%s'" % [how, needs[how]])
	if data.has("stab_every") and not (how == "cone" and data.has_all(["line_width", "stab_reach"])):
		problems.append("'stab_every' is for a cone gun with 'line_width' and 'stab_reach'")
	if how == "lob" and not data.has("payload"):
		problems.append("a lob gun needs 'payload'")
	if bool(data.get("flesh", false)) != data.has("fed"):
		problems.append("a flesh gun feeds: 'flesh' and 'fed' go together")
	if data.get("fed") is Dictionary:
		_check_fed(data["fed"], problems)
	return problems


static func _check_fed(stages: Dictionary, problems: PackedStringArray) -> void:
	for field: Variant in stages:
		var rule: Dictionary = SCHEMA.get(field, { })
		if rule.get("type") not in [TYPE_FLOAT, TYPE_INT]:
			problems.append("fed: '%s' is not a number a gun has" % field)
			continue
		var values: Variant = stages[field]
		if not values is Array or (values as Array).size() != FED_STAGES:
			problems.append("fed: '%s' needs %d values" % [field, FED_STAGES])
			continue
		for value: Variant in values:
			for problem: String in DataSchema.validate({ field: value }, { field: rule }):
				problems.append("fed: %s" % problem)
