class_name MachineSite
extends RefCounted
## One of the hulk's machines where MachineSpot put it.

const NOWHERE := Vector2i(-1, -1)

var id: String = ""
## The tiles it stands on, and hurts on unless it is round.
var box := Rect2i()
## A rail that runs up and down, or a grate in a side doorway.
var vertical: bool = false
## The wall the fire pipe's valve is drawn on, or NOWHERE.
var valve := NOWHERE
## Its place in the beat when the raid starts, as a share of the beat (0 to 1).
var offset: float = 0.0


static func make(machine_id: String, tiles: Rect2i, runs_down: bool = false) -> MachineSite:
	var site := MachineSite.new()
	site.id = machine_id
	site.box = tiles
	site.vertical = runs_down
	return site


## In pixels.
func area() -> Rect2:
	return Rect2(Vector2(box.position) * RoomGrid.TILE, Vector2(box.size) * RoomGrid.TILE)


func middle() -> Vector2:
	return area().get_center()
