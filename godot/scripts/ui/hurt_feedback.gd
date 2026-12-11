class_name HurtFeedback
extends RefCounted
## What the HUD shows when the player is hurt (Stage 4 playtest, Draft 29):
## a red full-screen flash sized by the hit, a health bar whose lost chunk
## lingers then drains, and a low-health warning (heartbeat beats and a
## pulse) below `feel.low_health_fraction`. Scene-free; reads the live FeelDef
## each tick so F3 edits apply at once.

var feel: FeelDef
## Health as a fraction of max (0..1), and the lagging chunk above it.
var fraction: float = 1.0
var trail: float = 1.0
## Current hit flash strength (0..1 of feel.hurt_flash_alpha).
var flash: float = 0.0
## Current stim pulse strength (0..1 of feel.stim_flash_alpha; Draft 29).
var stim_flash: float = 0.0
## Beats due since the caller last cleared it (the HUD plays one cue each).
var beats: int = 0

var _trail_wait: float = 0.0
var _beat_wait: float = 0.0
var _time: float = 0.0


func _init(feel_def: FeelDef) -> void:
	feel = feel_def


## New health. A drop starts the flash and holds the lost chunk; a rise (a
## heal) moves the chunk with it.
func set_health(health: float, max_health: float) -> void:
	var next: float = clampf(health / maxf(max_health, 0.001), 0.0, 1.0)
	if next < fraction:
		flash = clampf(feel.hurt_flash_min + (fraction - next) * feel.hurt_flash_scale, 0.0, 1.0)
		trail = maxf(trail, fraction)
		_trail_wait = feel.hurt_lag_delay
	else:
		trail = maxf(trail, next)
	fraction = next


## A stim was used: a blue pulse, like the hit flash.
func stim() -> void:
	stim_flash = 1.0


func tick(delta: float) -> void:
	_time += delta
	if feel.stim_flash_time > 0.0:
		stim_flash = maxf(stim_flash - delta / feel.stim_flash_time, 0.0)
	else:
		stim_flash = 0.0
	if feel.hurt_flash_time > 0.0:
		flash = maxf(flash - delta / feel.hurt_flash_time, 0.0)
	else:
		flash = 0.0
	if _trail_wait > 0.0:
		_trail_wait -= delta
	else:
		trail = maxf(trail - feel.hurt_lag_drain * delta, fraction)
	_tick_beats(delta)


## True below the low-health line (and alive).
func is_low() -> bool:
	return fraction > 0.0 and fraction <= feel.low_health_fraction


## The low-health pulse (0..1), peaking on each beat; 0 when not low.
func pulse() -> float:
	if not is_low() or feel.low_health_beat <= 0.0:
		return 0.0
	return clampf(_beat_wait / feel.low_health_beat, 0.0, 1.0)


func _tick_beats(delta: float) -> void:
	if not is_low() or feel.low_health_beat <= 0.0:
		_beat_wait = 0.0
		return
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		beats += 1
		_beat_wait += feel.low_health_beat
