class_name RaidKit
extends RefCounted
## The player's stims (Q) and frag grenades (G) in a raid, scene-free
## (DESIGN §5, Draft 20). A stim is refused at full health, while one is
## still healing, or with none left; a grenade is refused with none left or
## too many in the air. Refusals spend nothing.

var def: KitDef
var consumables: Consumables
var grenades: GrenadeSim
## Stims heal this much more (the Doctor's upgrade).
var heal_scale: float = 1.0
## Gear: grenades burst this much wider.
var blast_scale: float = 1.0


func _init(kit_def: KitDef, player_def: PlayerDef) -> void:
	def = kit_def
	consumables = Consumables.new(player_def.stim_cap, player_def.grenade_cap)
	consumables.add_stims(player_def.starting_stims)
	consumables.add_grenades(player_def.starting_grenades)
	grenades = GrenadeSim.new(kit_def)


## Uses a stim on `state` if allowed. Returns true if one was used.
func use_stim(state: PlayerState) -> bool:
	if state.is_dead() or state.is_full_health() or state.is_healing():
		return false
	if not consumables.use_stim():
		return false
	return state.start_heal(def.stim_heal * heal_scale, def.stim_seconds)


## Throws a grenade from `from` at `target` if allowed. True if thrown.
func throw_grenade(from: Vector2, target: Vector2, grid: RoomGrid) -> bool:
	if consumables.grenades <= 0 or grenades.count() >= def.grenade_max_in_air:
		return false
	consumables.use_grenade()
	return grenades.throw(from, target, grid)


## Pixels a grenade reaches.
func grenade_radius() -> float:
	return def.grenade_radius * blast_scale


func step(delta: float) -> void:
	grenades.step(delta)
