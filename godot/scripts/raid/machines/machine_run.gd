class_name MachineRun
extends RefCounted
## One machine at work: where it stands, its beat, and who it has hit on this one.

const TILE := RoomGrid.TILE

var site: MachineSite
var def: MachineDef
var clock: MachineClock
## In pixels: what it stands on, and its middle.
var area: Rect2
var middle: Vector2
## What its kills are put down to (ProjectileSim.number_for).
var source: int = 0
## Creatures hit on this beat, by SwarmSim id.
var hit: Dictionary[int, bool] = { }
var hit_player: bool = false
## The boom: when its blades last hit each creature, in the raid's seconds.
var swept: Dictionary[int, float] = { }
## How many times it has hurt on this beat (those that hurt again and again).
var enemy_ticks: int = 0
var player_wait: float = 0.0


func _init(at: MachineSite, machine: MachineDef) -> void:
	site = at
	def = machine
	area = site.area()
	middle = area.get_center()
	clock = MachineClock.new(def.period, _tell(), _on(), site.offset * def.period)


## The numbers again, after F3 changed them.
func refresh() -> void:
	clock.period = def.period
	clock.tell = _tell()
	clock.on = _on()


## The boom is on all the way round.
func _tell() -> float:
	return 0.0 if def.turns() else def.tell


func _on() -> float:
	return def.period if def.turns() else def.on_seconds(run_length())


func run_length() -> float:
	return maxf(area.size.x, area.size.y) if def.speed > 0.0 else 0.0


func begin_beat() -> void:
	hit.clear()
	hit_player = false
	enemy_ticks = 0
	player_wait = 0.0


func is_on() -> bool:
	return clock.state == MachineClock.State.ON


## The way the hauler goes on this beat: 1 right or down, -1 back.
func way() -> int:
	return 1 if posmod(clock.beat, 2) == 0 else -1


## The hauler's car now. It comes out of one wall and leaves through the other,
## so part of it may lie outside `area`.
func car() -> Rect2:
	var gone: float = clock.since * def.speed
	var along: float = gone - def.length if way() > 0 else run_length() - gone
	if site.vertical:
		return Rect2(area.position + Vector2(0.0, along), Vector2(area.size.x, def.length))
	return Rect2(area.position + Vector2(along, 0.0), Vector2(def.length, area.size.y))


## Which way the boom's arm points now.
func arm() -> Vector2:
	return Vector2.from_angle(clock.progress * TAU)


## The way its blades are moving.
func arm_way() -> Vector2:
	return arm().orthogonal() * -1.0


## Where it hurts now: the car, the fire or the grate. Empty when it is not on.
func danger() -> Rect2:
	if not is_on():
		return Rect2()
	return car().intersection(area) if def.speed > 0.0 else area


## True if a body of `body` pixels at `at` is in it.
func reaches(at: Vector2, body: float) -> bool:
	if not is_on():
		return false
	if def.turns():
		var blades: Vector2 = Geometry2D.get_closest_point_to_segment(
			at,
			middle + arm() * def.inner,
			middle + arm() * def.radius,
		)
		return at.distance_to(blades) <= def.blade + body
	if def.radius > 0.0:
		return at.distance_to(middle) <= def.radius + body
	var box: Rect2 = danger()
	return box.has_area() and at.distance_to(at.clamp(box.position, box.end)) <= body


## The nearest way off the rail from `at`.
func off_rail(at: Vector2) -> Vector2:
	if site.vertical:
		return Vector2.RIGHT if at.x >= middle.x else Vector2.LEFT
	return Vector2.DOWN if at.y >= middle.y else Vector2.UP


## Out of the maw.
func outward(at: Vector2) -> Vector2:
	return middle.direction_to(at) if at.distance_squared_to(middle) > 1.0 else Vector2.DOWN
