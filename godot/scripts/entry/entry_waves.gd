class_name EntryWaves
extends RefCounted
## The entry's wave timeline from data/entry_waves.json: at `at` seconds into
## the shmup, `count` foes of one kind enter one after another (`spacing`
## seconds apart) at lane `x` (0 = left edge, 1 = right), each `spread` lanes
## to the right of the last, on a path: dive (straight down), sweep (down,
## weaving `amp` px either side) or hover (down to `stop_y` of the height,
## hold `hold` seconds, then away). A wave's last `carriers` foes always
## drop a power-up (the set enemies, D10). Base threat changes the count of
## every wave (never below 1) except `fixed` ones, and a wave with
## `min_threat` only comes at that base threat or above; the seed nudges each lane a little, so one hulk always plays the
## same entry.

const PATHS: Array[String] = ["dive", "sweep", "hover"]
const JITTER := 0.02

const SCHEMA := { "waves": { "type": TYPE_ARRAY, "min_items": 1 } }

const WAVE_SCHEMA := {
	"at": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0 },
	"foe": { "type": TYPE_STRING },
	"count": { "type": TYPE_INT, "min": 1.0, "max": 40.0 },
	"x": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"path": { "type": TYPE_STRING, "values": PATHS },
	"spacing": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0, "optional": true },
	"spread": { "type": TYPE_FLOAT, "min": -1.0, "max": 1.0, "optional": true },
	"amp": { "type": TYPE_FLOAT, "min": 0.0, "max": 400.0, "optional": true },
	"stop_y": { "type": TYPE_FLOAT, "min": 0.05, "max": 0.9, "optional": true },
	"hold": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0, "optional": true },
	"carriers": { "type": TYPE_INT, "min": 0.0, "max": 40.0, "optional": true },
	"fixed": { "type": TYPE_BOOL, "optional": true },
	"min_threat": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0, "optional": true },
}

var waves: Array[Dictionary] = []


static func from_dict(data: Dictionary) -> EntryWaves:
	var loaded := EntryWaves.new()
	for wave: Variant in data.get("waves", []):
		if wave is Dictionary:
			loaded.waves.append(wave)
	return loaded


## Every wave checked against WAVE_SCHEMA, and its foe among `foe_ids`.
static func cross_check(data: Dictionary, foe_ids: PackedStringArray) -> PackedStringArray:
	var problems := PackedStringArray()
	var index: int = 0
	for wave: Variant in data.get("waves", []):
		if not wave is Dictionary:
			problems.append("wave %d must be an object" % index)
		else:
			for problem: String in DataSchema.validate(wave, WAVE_SCHEMA):
				problems.append("wave %d: %s" % [index, problem])
			var foe: String = str((wave as Dictionary).get("foe", ""))
			if not foe.is_empty() and not foe_ids.has(foe):
				problems.append("wave %d: foe '%s' has no file in entry_foes" % [index, foe])
		index += 1
	return problems


## The spawns in time order for a run at `base_threat`, each wave `boost`
## bigger (or smaller, below 0) and nudged by `seed_value`.
func spawns(boost: float, seed_value: int, base_threat: int = 0) -> Array[EntrySpawn]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[EntrySpawn] = []
	for wave: Dictionary in waves:
		if base_threat < float(wave.get("min_threat", 0.0)):
			continue
		var scale: float = 1.0 if wave.get("fixed", false) else 1.0 + boost
		var count: int = maxi(roundi(int(wave["count"]) * scale), 1)
		for k: int in count:
			out.append(_spawn(wave, k, count, rng))
	out.sort_custom(
		func(a: EntrySpawn, b: EntrySpawn) -> bool:
			return a.at < b.at,
	)
	return out


func _spawn(wave: Dictionary, k: int, count: int, rng: RandomNumberGenerator) -> EntrySpawn:
	var spawn := EntrySpawn.new()
	spawn.at = float(wave["at"]) + k * float(wave.get("spacing", 0.0))
	spawn.foe = str(wave["foe"])
	var lane: float = float(wave["x"]) + k * float(wave.get("spread", 0.0))
	spawn.x = clampf(lane + rng.randf_range(-JITTER, JITTER), 0.04, 0.96)
	spawn.path = str(wave["path"])
	spawn.amp = float(wave.get("amp", 70.0))
	spawn.stop_y = float(wave.get("stop_y", 0.25))
	spawn.hold = float(wave.get("hold", 2.0))
	spawn.carrier = k >= count - int(wave.get("carriers", 0))
	return spawn
