class_name GunBus
extends RefCounted
## The sound buses of the player's guns and of what they hit: each a bass
## lift, then a limiter, so a held trigger stays heavy without burying the
## warnings, which stay off them. Two buses, so a shotgun's pellets landing do
## not duck its own shot. Numbers from data/gun_bus.json.

const GUNS := &"Guns"
const IMPACTS := &"Impacts"
const SCHEMA := { "Guns": { "type": TYPE_DICTIONARY }, "Impacts": { "type": TYPE_DICTIONARY } }
const BUS_SCHEMA := {
	"bass_hz": { "type": TYPE_FLOAT, "min": 20.0, "max": 1000.0 },
	"bass_db": { "type": TYPE_FLOAT, "min": 0.0, "max": 24.0 },
	"limit_db": { "type": TYPE_FLOAT, "min": -40.0, "max": 0.0 },
	"limit_ratio": { "type": TYPE_FLOAT, "min": 1.0, "max": 48.0 },
	"attack_ms": { "type": TYPE_FLOAT, "min": 0.02, "max": 100.0 },
	"release_ms": { "type": TYPE_FLOAT, "min": 20.0, "max": 2000.0 },
	"volume_db": { "type": TYPE_FLOAT, "min": -40.0, "max": 12.0 },
}


## What is wrong with each bus's numbers.
static func check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for bus: StringName in [GUNS, IMPACTS]:
		for problem: String in DataSchema.validate(data.get(String(bus), { }), BUS_SCHEMA):
			problems.append("%s: %s" % [bus, problem])
	return problems


## Adds both buses, feeding `into`. Nothing if they are already there.
static func build(data: Dictionary, into: StringName) -> void:
	for bus: StringName in [GUNS, IMPACTS]:
		if AudioServer.get_bus_index(bus) < 0:
			_add(bus, data[String(bus)], into)


## A ceiling on everything, so guns, blasts and music together never clip.
static func cap_master() -> void:
	for k: int in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, k) is AudioEffectHardLimiter:
			return
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())


static func _add(name: StringName, data: Dictionary, into: StringName) -> void:
	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, name)
	AudioServer.set_bus_send(bus, into)
	AudioServer.set_bus_volume_db(bus, data["volume_db"])
	AudioServer.add_bus_effect(bus, bass(data))
	AudioServer.add_bus_effect(bus, limiter(data))


static func bass(data: Dictionary) -> AudioEffectLowShelfFilter:
	var shelf := AudioEffectLowShelfFilter.new()
	shelf.cutoff_hz = data["bass_hz"]
	shelf.gain = shelf_gain(data["bass_db"])
	return shelf


static func limiter(data: Dictionary) -> AudioEffectCompressor:
	var limit := AudioEffectCompressor.new()
	limit.threshold = data["limit_db"]
	limit.ratio = data["limit_ratio"]
	limit.attack_us = float(data["attack_ms"]) * 1000.0
	limit.release_ms = data["release_ms"]
	return limit


## Godot's shelf squares its gain, so it takes half the decibels.
static func shelf_gain(db: float) -> float:
	return db_to_linear(db * 0.5)
