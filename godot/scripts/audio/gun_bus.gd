class_name GunBus
extends RefCounted
## The sound bus the player's guns and what they hit share: a bass lift, then
## a limiter, so a held trigger stays heavy without clipping or burying the
## warnings, which stay off it. Numbers from data/gun_bus.json.

const NAME := &"Guns"
const SCHEMA := {
	"bass_hz": { "type": TYPE_FLOAT, "min": 20.0, "max": 1000.0 },
	"bass_db": { "type": TYPE_FLOAT, "min": 0.0, "max": 24.0 },
	"limit_db": { "type": TYPE_FLOAT, "min": -40.0, "max": 0.0 },
	"limit_ratio": { "type": TYPE_FLOAT, "min": 1.0, "max": 48.0 },
	"attack_ms": { "type": TYPE_FLOAT, "min": 0.02, "max": 100.0 },
	"release_ms": { "type": TYPE_FLOAT, "min": 20.0, "max": 2000.0 },
	"volume_db": { "type": TYPE_FLOAT, "min": -40.0, "max": 12.0 },
}


## Adds the bus, feeding `into`. Nothing if it is already there.
static func build(data: Dictionary, into: StringName) -> void:
	if AudioServer.get_bus_index(NAME) >= 0:
		return
	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, NAME)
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
