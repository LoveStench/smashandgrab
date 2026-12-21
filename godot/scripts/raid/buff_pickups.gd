class_name BuffPickups
extends Node2D
## Raid buffs in play (Draft 50): kills roll for a drop (BuffDrops), drops
## fly to the player (RaidPowerUps) and go into the run's buffs (RunBuffs).
## Draws each power-up as a diamond in its buff's colour with a pulsing halo
## (art_entry_power_up, placeholder), over the loot so it is never lost in
## a burst. Cues: power_up_drop as one pops out; power_up when one is taken,
## or buff_replaced when it pushed out the oldest slot.

signal taken(buff_id: String, result: RunBuffs.Added)

const TEXTURE := preload("res://assets/art/entry/power_up.png")
const HALO_RADIUS := 13.0

var buffs: RunBuffs
var drops: BuffDrops
var pickups: RaidPowerUps
## False: kills never drop power-ups (the perf probes).
var dropping: bool = true
var _clock: float = 0.0


func setup(raid_def: RaidDef, run_buffs: RunBuffs, seed_value: int) -> void:
	buffs = run_buffs
	var ids := PackedStringArray()
	for def: BuffDef in GameData.buffs():
		ids.append(def.id)
	drops = BuffDrops.new(ids, raid_def.buff_elite_chance, raid_def.buff_nest_chance, seed_value)
	pickups = RaidPowerUps.new(raid_def)


## A kill of `enemy` at `at`: true if it dropped a power-up.
func on_kill(enemy: EnemyDef, at: Vector2) -> bool:
	if not dropping or not pickups.add(at, drops.roll(enemy)):
		return false
	CueBus.play(&"power_up_drop", at)
	return true


## Moves the power-ups; each one that reaches `player` is added to the buffs.
func step(delta: float, player: Vector2) -> void:
	for id: String in pickups.step(delta, player):
		var result: RunBuffs.Added = buffs.add(id)
		CueBus.play(&"buff_replaced" if result == RunBuffs.Added.REPLACED else &"power_up", player)
		taken.emit(id, result)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var size: Vector2 = TEXTURE.get_size()
	var pulse: float = 0.5 + 0.5 * sin(_clock * 10.0)
	for i: int in pickups.count():
		var buff: BuffDef = buffs.buff_def(pickups.buffs[i])
		var colour := Color(buff.colour) if buff != null else Color.WHITE
		var at: Vector2 = pickups.positions[i]
		var halo := colour
		halo.a = 0.25 + 0.25 * pulse
		draw_circle(at, HALO_RADIUS + 3.0 * pulse, halo)
		draw_arc(at, HALO_RADIUS + 3.0 * pulse, 0.0, TAU, 20, Color(colour, 0.9), 1.5)
		draw_texture(TEXTURE, at - size / 2.0, colour)
