class_name EnemyDef
extends RefCounted
## One enemy type from data/enemies/<id>.json. Movement field and behaviour
## pick how the swarm moves it; each behaviour's own fields are optional in
## the schema and required by cross_check (the lint) when it is used.

## How wide a creature can get as an elite or a captain.
const GROWN_MOST := 24.0
const FIELDS: Array[String] = ["ground", "air"]
const BEHAVIOURS: Array[String] = [
	"chase",
	"hold_at_range",
	"burst",
	"lasso",
	"howl",
	"seed",
	"nest",
	"shoal",
	"stalker",
]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"max_health": { "type": TYPE_FLOAT, "min": 1.0 },
	"radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 32.0 },
	"move_speed": { "type": TYPE_FLOAT, "min": 0.0 },
	"contact_damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"attack_cooldown": { "type": TYPE_FLOAT, "min": 0.05 },
	"knockback_resist": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"field": { "type": TYPE_STRING, "values": FIELDS },
	"behaviour": { "type": TYPE_STRING, "values": BEHAVIOURS },
	"variants": { "type": TYPE_INT, "min": 1.0, "max": 3.0 },
	"threat": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"gibs": { "type": TYPE_INT, "min": 0.0, "max": 8.0 },
	"bulkhead_bash": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"container_bash": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0, "optional": true },
	"attack_range": { "type": TYPE_FLOAT, "min": 0.0, "max": 640.0, "optional": true },
	"shot_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 900.0, "optional": true },
	"shot_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0, "optional": true },
	"fire_interval": { "type": TYPE_FLOAT, "min": 0.1, "max": 20.0, "optional": true },
	"windup": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"shot_radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 24.0, "optional": true },
	"burst_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"burst_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 500.0, "optional": true },
	"burst_enemy_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 5000.0, "optional": true },
	"lasso_pull": { "type": TYPE_FLOAT, "min": 0.0, "max": 900.0, "optional": true },
	"lasso_break_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0, "optional": true },
	"scream_charge": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0, "optional": true },
	"scream_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0, "optional": true },
	"scream_rest": { "type": TYPE_FLOAT, "min": 0.0, "max": 300.0, "optional": true },
	"flee_range": { "type": TYPE_FLOAT, "min": 0.0, "max": 640.0, "optional": true },
	"seeds": { "type": TYPE_INT, "min": 0.0, "max": 24.0, "optional": true },
	"seed_ring": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"seed_grow": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0, "optional": true },
	"seed_health": { "type": TYPE_FLOAT, "min": 0.0, "max": 500.0, "optional": true },
	"milk": { "type": TYPE_BOOL, "optional": true },
	"bite_recoil": { "type": TYPE_FLOAT, "min": 0.0, "max": 128.0, "optional": true },
	"stops_pierce": { "type": TYPE_INT, "min": 0.0, "max": 1.0, "optional": true },
	"nest_spawn": { "type": TYPE_STRING, "optional": true },
	"nest_spawn_interval": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0, "optional": true },
	"nest_spawn_budget": { "type": TYPE_INT, "min": 0.0, "max": 255.0, "optional": true },
	"nest_spawn_alt": { "type": TYPE_STRING, "optional": true },
	"loot": { "type": TYPE_STRING, "optional": true },
	"elite_loot": { "type": TYPE_STRING, "optional": true },
	"loop_fps": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0, "optional": true },
	"nest_spawn_alt_every": { "type": TYPE_INT, "min": 0.0, "max": 255.0, "optional": true },
}
const RANGED_FIELDS: Array[String] = ["attack_range", "shot_speed", "shot_damage", "fire_interval"]
## Fields each behaviour needs above zero (cross_check).
const REQUIRED_BY_BEHAVIOUR := {
	"hold_at_range": RANGED_FIELDS,
	"burst": ["burst_radius"],
	"lasso": ["attack_range", "shot_speed", "fire_interval", "lasso_pull", "lasso_break_damage"],
	"howl": ["scream_charge", "scream_radius"],
	"nest": ["nest_spawn_interval", "nest_spawn_budget"],
	"seed": ["attack_range", "fire_interval", "seeds", "seed_ring", "seed_grow", "seed_health"],
}

var id: String = ""
var max_health: float = 1.0
var radius: float = 8.0
var move_speed: float = 0.0
var contact_damage: float = 0.0
var attack_cooldown: float = 1.0
var knockback_resist: float = 0.0
## "ground" walks the ground field (gaps block it); "air" flies the air field.
var field: String = "ground"
## "chase" walks into contact; "hold_at_range" stops at attack_range with line of sight and shoots.
var behaviour: String = "chase"
## Looks only (same stats); rolled from the level seed.
var variants: int = 1
## Points added to the threat thermometer (0-100) per kill.
var threat: float = 0.0
## Chunks of the creature thrown into the gore on death.
var gibs: int = 0
## Damage to a closed bulkhead per contact attack, as a multiple of contact_damage.
var bulkhead_bash: float = 1.0
## Damage to a container it touches per contact attack, as a multiple of
## contact_damage; 0 = never (Draft 28: brutes smash the crates they stick on).
var container_bash: float = 0.0
## After a contact bite lands, the creature hops this far back from the
## player (pixels, 0 = stays on), then comes again after its cooldown.
var bite_recoil: float = 0.0
## 1: player shots that hit this creature stop in it, whatever their pierce
## (armoured creatures such as the brute).
var stops_pierce: int = 0
var attack_range: float = 0.0
var shot_speed: float = 0.0
var shot_damage: float = 0.0
var fire_interval: float = 1.0
## Seconds of tell before each shot.
var windup: float = 0.0
## Enemy shot size (hit radius, pixels); the sprite scales to match.
var shot_radius: float = 4.0
## Bloater ("burst"): bursts on contact or death; the blast hurts the player
## (burst_damage) and enemies (burst_enemy_damage) within burst_radius.
var burst_radius: float = 0.0
var burst_damage: float = 0.0
var burst_enemy_damage: float = 0.0
## Lasso: throws a tendril (attack_range, shot_speed) every fire_interval;
## a hit reels the player in at lasso_pull px/s until a dash or
## lasso_break_damage taken breaks it.
var lasso_pull: float = 0.0
var lasso_break_damage: float = 0.0
## Howler ("howl"): keeps flee_range away from the player, and screams after
## scream_charge seconds on screen and awake. A scream calls a whole wave on top
## of whatever is coming and wakes nests within scream_radius; then it rests
## for scream_rest seconds.
var scream_charge: float = 0.0
var scream_radius: float = 0.0
var scream_rest: float = 0.0
var flee_range: float = 0.0
## Seeder ("seed"): keeps flee_range away and every fire_interval throws `seeds`
## seeds in a ring seed_ring out from itself (attack_range: how close you must be).
## Each takes seed_health damage, and after seed_grow seconds a nest_spawn climbs out.
var seeds: int = 0
var seed_ring: float = 0.0
var seed_grow: float = 0.0
var seed_health: float = 0.0
## Full of the green milk the others feed on: it spills when it dies (looks only).
var milk: bool = false
## Nest: never moves; while active spits nest_spawn creatures every
## nest_spawn_interval (more as threat rises), nest_spawn_budget in all.
var nest_spawn: String = ""
var nest_spawn_interval: float = 0.0
var nest_spawn_budget: int = 0
## Every nest_spawn_alt_every-th creature a nest spits is nest_spawn_alt
## instead (0 or empty = never), so nests put out some shooters.
var nest_spawn_alt: String = ""
var nest_spawn_alt_every: int = 0
## Loot table rolled when this creature dies (data/loot/<loot>.json); the
## lint requires one for every enemy in the game data.
var loot: String = ""
## The table its elite rolls instead ("" = the same one, Draft 109).
var elite_loot: String = ""
## Frames a second its movement loop plays at while it is awake (looks only).
var loop_fps: float = 8.0
## Drawn this much bigger, and tinted if it is an elite (not data: set by elite_of).
var draw_scale: float = 1.0
var elite: bool = false
## The creature an elite was made from ("" for a plain one).
var base_id: String = ""


## `radius` made `size` times bigger, up to what fits through a door. What is wider
## already (a nest, which never moves) stays as it is.
static func grown(radius: float, size: float) -> float:
	return maxf(radius, minf(radius * size, GROWN_MOST))


## The elite of `base` (DESIGN §4, Draft 41): the same creature, bigger,
## tougher and worth more threat, by the raid's elite numbers.
static func elite_of(base: EnemyDef, raid: RaidDef) -> EnemyDef:
	var def: EnemyDef = base.copy_as(elite_id(base.id))
	def.elite = true
	def.draw_scale = raid.elite_size
	def.radius = grown(def.radius, raid.elite_size)
	def.max_health *= raid.elite_health
	def.move_speed *= raid.elite_speed
	def.contact_damage *= raid.elite_damage
	def.shot_damage *= raid.elite_damage
	def.threat *= raid.elite_threat
	if not base.elite_loot.is_empty():
		def.loot = base.elite_loot
	return def


## The same creature under another id, to change.
func copy_as(new_id: String) -> EnemyDef:
	var def := EnemyDef.new()
	for field_name: String in SCHEMA:
		def.set(field_name, get(field_name))
	def.id = new_id
	def.base_id = id
	return def


static func elite_id(base_id: String) -> String:
	return "elite_" + base_id


## The creature id a nest spits as its `nth` spawn (counted from 1).
func nest_spawn_for(nth: int) -> String:
	if nest_spawn_alt.is_empty() or nest_spawn_alt_every <= 0:
		return nest_spawn
	return nest_spawn_alt if nth % nest_spawn_alt_every == 0 else nest_spawn


static func from_dict(data: Dictionary) -> EnemyDef:
	var def := EnemyDef.new()
	DataSchema.apply(def, data)
	return def


## The id quests count a kill under: an elite brute is a brute.
func kill_id() -> String:
	return base_id if not base_id.is_empty() else id


func flies() -> bool:
	return field == "air"


## Brutes and nests: nothing shoves, nails or carries them off.
func is_big() -> bool:
	return knockback_resist >= 1.0


func is_ranged() -> bool:
	return behaviour == "hold_at_range"


func bursts() -> bool:
	return behaviour == "burst"


func is_anchored() -> bool:
	return behaviour == "nest"


## Moved by its own behaviour, not the flow field: the Scorpion (and the parked Shoal).
func is_driven() -> bool:
	return behaviour == "shoal" or behaviour == "stalker"


## Rules the schema cannot express; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var behaviour_name: String = data.get("behaviour", "")
	for field_name: String in REQUIRED_BY_BEHAVIOUR.get(behaviour_name, []):
		if float(data.get(field_name, 0.0)) <= 0.0:
			problems.append("behaviour '%s' needs '%s' above 0" % [behaviour_name, field_name])
	var spawns: bool = behaviour_name == "nest" or behaviour_name == "seed"
	if spawns and str(data.get("nest_spawn", "")).is_empty():
		problems.append("behaviour '%s' needs 'nest_spawn' (an enemy id)" % behaviour_name)
	return problems
