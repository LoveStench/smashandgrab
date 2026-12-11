class_name EntryShip
extends RefCounted
## The player's ship in the entry (DESIGN §3, Draft 34): WASD moves it inside
## the field; holding the laser halves its speed for precise weaving (D9).
## Its hitbox is the small core. Defence pulses (were "bombs") go off on
## their own when it is hit: a pulse clears the bullets and guards the ship
## for a moment. Hit with none left, it is exposed: the run loses its newest
## buff (D5) and the ship is guarded again. The entry never kills the ship.

enum Hit {
	GUARDED, ## A guard was up; nothing happens.
	PULSE, ## A defence pulse went off.
	EXPOSED, ## No pulses left.
}

var def: EntryDef
var position := Vector2.ZERO
var pulses: int = 0
var guard: float = 0.0
var lasering: bool = false

var _fire_cooldown: float = 0.0


func _init(entry_def: EntryDef) -> void:
	def = entry_def
	pulses = def.pulses
	position = Vector2(def.field_width / 2.0, def.field_height * 0.85)


## Moves by `input` (length clamped to 1) for `delta` seconds, kept inside
## the field less the margin. `laser`: the laser is held (half speed).
func move(input: Vector2, laser: bool, delta: float) -> void:
	lasering = laser
	var speed: float = def.ship_speed * (def.laser_speed_scale if laser else 1.0)
	var at: Vector2 = position + input.limit_length(1.0) * speed * delta
	var m: float = def.ship_margin
	position = Vector2(clampf(at.x, m, def.field_width - m), clampf(at.y, m, def.field_height - m))


func tick(delta: float) -> void:
	guard = maxf(guard - delta, 0.0)
	_fire_cooldown = maxf(_fire_cooldown - delta, -1.0 / 60.0)


func is_guarded() -> bool:
	return guard > 0.0


## The ship is hit: a pulse if one is left, else exposed (see Hit).
func hit() -> Hit:
	if is_guarded():
		return Hit.GUARDED
	if pulses > 0:
		pulses -= 1
		guard = def.pulse_guard_seconds
		return Hit.PULSE
	guard = def.lose_buff_guard_seconds
	return Hit.EXPOSED


## True when a spread volley is due (holding fire); starts the cooldown.
func spread_due() -> bool:
	if _fire_cooldown > 0.0:
		return false
	_fire_cooldown += 1.0 / def.spread_fire_rate
	return true


## The spread volley's directions: spread_shots across spread_degrees, up.
func spread_directions() -> Array[Vector2]:
	return BulletPatterns.fan(-PI / 2.0, def.spread_shots, def.spread_degrees)
