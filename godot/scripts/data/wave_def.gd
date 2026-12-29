class_name WaveDef
extends RefCounted
## How the horde comes in waves from rank B (DESIGN §5, Draft 66), from
## data/waves.json: the beat of warning, fight and breath, how big a wave is,
## and the shapes it can take. Rank C and the horde a life pod angers do not
## use it. The numbers are tuned live (F3).

const SCHEMA := {
	"warn_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"fight_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 60.0 },
	"least_fight_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"breath_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"wave_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 60.0 },
	"straggler_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"smallest": { "type": TYPE_INT, "min": 1.0, "max": 100.0 },
	"size_low": { "type": TYPE_FLOAT, "min": 0.1, "max": 3.0 },
	"size_high": { "type": TYPE_FLOAT, "min": 0.1, "max": 3.0 },
	"calm_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bite_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bite_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bite_after_low": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"bite_after_high": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"camp_distance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0 },
	"camp_noose_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"approach_cells": { "type": TYPE_INT, "min": 2.0, "max": 20.0 },
	"longest_walk": { "type": TYPE_FLOAT, "min": 320.0, "max": 6400.0 },
	"longest_wait": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"double_from_rank": { "type": TYPE_INT, "min": 1.0, "max": 4.0 },
	"double_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"overlap_from_rank": { "type": TYPE_INT, "min": 1.0, "max": 4.0 },
	"overlap_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"captain_from_rank": { "type": TYPE_INT, "min": 1.0, "max": 4.0 },
	"captain_size": { "type": TYPE_FLOAT, "min": 1.0, "max": 3.0 },
	"captain_bits": { "type": TYPE_INT, "min": 0.0, "max": 50.0 },
	"shapes": { "type": TYPE_DICTIONARY },
}

## Arrows at the screen's edge show the ways a wave takes this long before it.
var warn_seconds: float = 1.0
## The breath comes when most of the wave is dead (calm_share of it left),
## never before least_fight_seconds and never later than fight_seconds.
var fight_seconds: float = 8.0
var least_fight_seconds: float = 3.5
var calm_share: float = 0.2
## Threat cannot fall in the breath, and only stragglers come.
var breath_seconds: float = 3.0
## A wave holds this many seconds of the stream, times a roll between
## size_low and size_high, and never fewer than `smallest`.
var wave_seconds: float = 12.0
var smallest: int = 10
var size_low: float = 0.8
var size_high: float = 1.3
## What the stream drops to while waves come: the ones and twos in between.
var straggler_share: float = 0.25
## How often a wave has a smaller second bite, its share of the wave, and how
## long after the first it comes.
var bite_chance: float = 0.5
var bite_share: float = 0.3
var bite_after_low: float = 2.6
var bite_after_high: float = 4.6
## A player who moved less than camp_distance since the last wave gets a noose
## this often, where one fits.
var camp_distance: float = 90.0
var camp_noose_chance: float = 0.6
## Ways in are told apart by where their path is this many cells from the
## player; places further than longest_walk (pixels, walking) are not used.
var approach_cells: int = 6
var longest_walk: float = 1500.0
## A pack that is closer waits for the others, at most this long.
var longest_wait: float = 2.5
## Rank S (3; a rank of 4 is never): a wave is two shapes at once, the second
## with this share of its bodies.
var double_from_rank: int = 3
var double_share: float = 0.4
## And this share of it waits to come in while the shooters' bullets are in the
## air. Turn it down if that cannot be read.
var overlap_from_rank: int = 3
var overlap_share: float = 0.25
## And a captain leads it: drawn this many times bigger, and worth this many
## bits for every bullet in the air when it dies.
var captain_from_rank: int = 3
var captain_size: float = 1.5
var captain_bits: int = 2
var shapes: Array[WaveShape] = []


static func from_dict(data: Dictionary) -> WaveDef:
	var def := WaveDef.new()
	var plain: Dictionary = data.duplicate()
	plain.erase("shapes")
	DataSchema.apply(def, plain)
	var raw: Dictionary = data.get("shapes", { })
	for shape_id: String in raw:
		def.shapes.append(WaveShape.from_dict(shape_id, raw[shape_id]))
	return def


## Problems the schema cannot see. `enemy_ids` are the creatures there are.
static func cross_check(data: Dictionary, enemy_ids: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	for pair: Array in [["size_low", "size_high"], ["bite_after_low", "bite_after_high"]]:
		if float(data.get(pair[1], 0)) < float(data.get(pair[0], 0)):
			problems.append("%s is below %s" % [pair[1], pair[0]])
	if typeof(data.get("shapes")) != TYPE_DICTIONARY:
		return problems
	var fits_anywhere: bool = false
	for shape_id: String in data["shapes"]:
		var raw: Variant = data["shapes"][shape_id]
		if typeof(raw) != TYPE_DICTIONARY:
			problems.append("shape '%s' must be an object" % shape_id)
			continue
		var shape: Dictionary = raw
		for problem: String in DataSchema.validate(shape, WaveShape.SCHEMA):
			problems.append("shape '%s' %s" % [shape_id, problem])
		problems.append_array(WaveShape.cross_check(shape_id, shape))
		for field: String in ["small_kind", "front_kind", "back_kind"]:
			if shape.has(field) and not enemy_ids.has(shape[field]):
				problems.append("shape '%s' %s has no enemy file" % [shape_id, field])
		if WaveShape.from_dict(shape_id, shape).fits(1, 1, 0):
			fits_anywhere = true
	if not fits_anywhere:
		problems.append(
			"no shape fits a dead end (one with needs_ways 1, a weight, and no from_rank or least_danger)"
		)
	return problems


func shape(shape_id: String) -> WaveShape:
	for each: WaveShape in shapes:
		if each.id == shape_id:
			return each
	return null
