class_name CannonAim
extends RefCounted
## Aiming the launch cannon (DESIGN §2, Drafts 43-45), without the screen:
## where the hulks sit in the field, where the aim is, which hulk is under
## the reticle, and the hold to fire. Moving the mouse moves the aim (the
## reticle stays in the middle of the keyhole). Holding over a hulk locks the
## aim to its centre and charges; letting go empties the charge and leaves
## the aim where it is. A full charge fires at the locked hulk. Pure.

var def: CannonDef
var positions: Array[Vector2] = []
var radii := PackedFloat32Array()
var aim := Vector2.ZERO
var charge: float = 0.0
var holding: bool = false
## The hulk the aim is locked to while holding (-1 for none).
var locked: int = -1
## The hulk the last full charge fired at (-1 until then).
var fired_at: int = -1


func _init(cannon_def: CannonDef, hulks: Array[HulkDef]) -> void:
	def = cannon_def
	positions = layout(hulks, cannon_def)
	for hulk: HulkDef in hulks:
		radii.append(cannon_def.event_radius if hulk.is_event else cannon_def.small_radius)


## The event hulk in the centre; small hulks spread round it at seeded
## angles and distances, so the same offer always looks the same.
static func layout(hulks: Array[HulkDef], cannon_def: CannonDef) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	var seed_value: int = 0
	for hulk: HulkDef in hulks:
		seed_value = seed_value * 31 + hulk.level_seed
	rng.seed = seed_value
	var smalls: int = hulks.filter(
		func(h: HulkDef) -> bool:
			return not h.is_event,
	).size()
	var base: float = rng.randf() * TAU
	var placed: Array[Vector2] = []
	var k: int = 0
	for hulk: HulkDef in hulks:
		if hulk.is_event:
			placed.append(Vector2.ZERO)
			continue
		var angle: float = base + k * TAU / maxi(smalls, 1) + rng.randf_range(-0.35, 0.35)
		var reach: float = rng.randf_range(cannon_def.small_orbit_min, cannon_def.small_orbit_max)
		placed.append(Vector2.from_angle(angle) * reach * cannon_def.field_radius)
		k += 1
	return placed


## The mouse moved by `relative` (ignored while locked). The aim stays in the field.
func move(relative: Vector2) -> void:
	if locked >= 0:
		return
	aim += relative * def.sensitivity
	aim = aim.limit_length(def.field_radius)


## The hulk under the reticle (the nearest one it is on), or -1.
func hovered() -> int:
	var best: int = -1
	var best_dist: float = INF
	for k: int in positions.size():
		var off: Vector2 = positions[k] - aim
		var dist: float = Vector2(off.x, off.y / def.hover_height).length()
		if dist <= radii[k] and dist < best_dist:
			best = k
			best_dist = dist
	return best


## The fire button went down: lock to the hulk under the reticle, if any.
func press() -> void:
	holding = true
	locked = hovered()


## The fire button came up. True if a charge was under way (it empties).
func release() -> bool:
	var was_charging: bool = charge > 0.0
	holding = false
	locked = -1
	charge = 0.0
	return was_charging


## Advances the hold; true on the step a full charge fires (see fired_at).
func step(delta: float) -> bool:
	if not holding or locked < 0:
		return false
	aim = aim.lerp(positions[locked], minf(1.0, delta * def.lock_speed))
	charge += delta
	if charge < def.hold_seconds:
		return false
	fired_at = locked
	holding = false
	locked = -1
	charge = 0.0
	aim = positions[fired_at]
	return true


## 0 to 1.
func charge_fraction() -> float:
	return clampf(charge / maxf(def.hold_seconds, 0.001), 0.0, 1.0)


## Hulks whose centre is outside the keyhole (they get edge arrows).
func out_of_view() -> PackedInt32Array:
	var out := PackedInt32Array()
	for k: int in positions.size():
		if aim.distance_to(positions[k]) > def.keyhole_radius:
			out.append(k)
	return out
