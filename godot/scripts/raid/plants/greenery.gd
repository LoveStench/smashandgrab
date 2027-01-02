class_name Greenery
extends RefCounted
## What grows on a Biodome hulk and can be cut (DESIGN §8, Draft 110): the tall
## plants, the Seeder's seeds and the First seed's vines. Guns, slashes, blasts
## and the boom each tell this once, and it tells them all.

## A shot that goes further than this in a tick is looked at in steps.
const STEP := 24.0

var plants: RaidPlants
var seeds: SeedBehaviour
## Null but on a hulk with the First seed.
var vines: RaidVines


## A shot went from `from` to `to`. Plants and vines take its damage and let it
## through (fire cuts plants at once); a seed stops it: then this is true.
func shot(from: Vector2, to: Vector2, damage: float, burns: bool) -> bool:
	var steps: int = maxi(ceili(from.distance_to(to) / STEP), 1)
	var was: Vector2i = RoomGrid.world_to_cell(from)
	for k: int in range(1, steps + 1):
		var at: Vector2 = from.lerp(to, float(k) / steps)
		var cell: Vector2i = RoomGrid.world_to_cell(at)
		if seeds != null and seeds.hit(cell, at, damage):
			return true
		if cell == was:
			continue
		was = cell
		plants.hurt(cell, INF if burns else damage)
		if vines != null:
			vines.hurt(cell, damage)
	return false


func blast(at: Vector2, radius: float) -> void:
	plants.cut_circle(at, radius)
	if seeds != null:
		seeds.crush(at, radius)
	if vines != null:
		vines.blast(at, radius)


## Returns how many things it cut.
func slash(origin: Vector2, facing: Vector2, reach: float, arc_degrees: float) -> int:
	var met: int = plants.cut_arc(origin, facing, reach, arc_degrees)
	if seeds != null:
		met += seeds.slash(origin, facing, reach, arc_degrees)
	if vines != null:
		met += vines.slash(origin, facing, reach, arc_degrees)
	return met


## Something with blades passed over `at`.
func mow(at: Vector2, radius: float) -> void:
	plants.cut_circle(at, radius)
	if seeds != null:
		seeds.crush(at, radius)
