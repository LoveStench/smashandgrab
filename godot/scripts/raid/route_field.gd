class_name RouteField
extends FlowField
## How far it is to walk to one thing in the level, for a player (Draft 102): one
## search from the thing, then a lookup a step. Costs are its own (RouteGuide), so a
## crate in the way or a shut door is a price and not a wall.

var _own_costs: PackedByteArray


func _init(grid: RoomGrid, own_costs: PackedByteArray) -> void:
	super(grid)
	_own_costs = own_costs


func _costs() -> PackedByteArray:
	return _own_costs


## Unlike build(), the target may be solid: a prize stands on its own tile.
func search_from(target: Vector2i) -> void:
	target_cell = target
	box = Rect2i(0, 0, _grid.width, _grid.height)
	_search(target.y * _width + target.x)
