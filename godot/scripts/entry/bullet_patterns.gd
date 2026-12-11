class_name BulletPatterns
extends RefCounted
## Fires one volley of a foe's pattern into a BulletField (see EntryFoeDef):
## aimed (a fan aimed at the ship), fan (straight down), ring (evenly round,
## turning with age) and spiral (arms turning spin_degrees a second).
## Deterministic: the same inputs give the same bullets.


## Fires one volley from `origin`; returns the bullets spawned.
static func fire(
	field: BulletField,
	def: EntryFoeDef,
	origin: Vector2,
	target: Vector2,
	age: float,
	speed_scale: float = 1.0,
) -> int:
	var speed: float = def.bullet_speed * maxf(speed_scale, 0.0)
	var dirs: Array[Vector2] = directions(def, origin, target, age)
	var spawned: int = 0
	for dir: Vector2 in dirs:
		if field.spawn(origin, dir * speed):
			spawned += 1
	return spawned


## The unit directions of one volley.
static func directions(
	def: EntryFoeDef,
	origin: Vector2,
	target: Vector2,
	age: float,
) -> Array[Vector2]:
	match def.pattern:
		"aimed":
			var to_ship: Vector2 = target - origin
			var aim: float = to_ship.angle() if to_ship != Vector2.ZERO else PI / 2.0
			return fan(aim, def.bullets, def.spread_degrees)
		"fan":
			return fan(PI / 2.0, def.bullets, def.spread_degrees)
		"ring", "spiral":
			return ring(deg_to_rad(def.spin_degrees * age), def.bullets)
	return []


## `n` directions spread evenly across `degrees`, centred on `centre` (radians).
static func fan(centre: float, n: int, degrees: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if n <= 0:
		return out
	var width: float = deg_to_rad(degrees)
	for k: int in n:
		var t: float = 0.0 if n == 1 else float(k) / float(n - 1) - 0.5
		out.append(Vector2.from_angle(centre + t * width))
	return out


## `n` directions evenly round the circle, the first at `start` (radians).
static func ring(start: float, n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k: int in n:
		out.append(Vector2.from_angle(start + TAU * float(k) / float(maxi(n, 1))))
	return out
