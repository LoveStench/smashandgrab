class_name KeyFocus
extends Control
## The arrow keys on a menu (Draft 67): a cream frame that steps from button to
## button and from cell to cell, to the nearest one that way. It finds what is
## there by looking, so a screen never lists its buttons: every visible button
## that can be pressed, and every filled cell of a PodGridView, under `root`.
## It shows only once an arrow is pressed, and a mouse click or Esc puts it away.


class Spot:
	extends RefCounted
	var node: Control
	## The cell of a grid, or -1 for a button.
	var cell: int = -1
	var box := Rect2()


const EDGE := UiStyle.PAPER
## Moving straight ahead beats moving sideways by this much.
const SIDEWAYS := 3.0

var root: Node
var _spot: Spot
## Where it was, so a rebuilt list keeps the place.
var _at := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 9


func is_on() -> bool:
	return _spot != null


func clear() -> void:
	_spot = null
	queue_redraw()


func box() -> Rect2:
	return _spot.box if is_on() else Rect2()


## Moves one step along `way` (Vector2.UP and so on). True if it moved.
func step(way: Vector2) -> bool:
	var spots: Array[Spot] = _spots()
	if spots.is_empty():
		return false
	if not is_on():
		_go(spots[0])
		return true
	var here: Rect2 = _nearest(spots).box
	var best: Spot = null
	var least: float = INF
	for spot: Spot in spots:
		var ahead: float = (spot.box.get_center() - here.get_center()).dot(way)
		if ahead <= 1.0:
			continue
		var cost: float = ahead + _apart(here, spot.box, way) * SIDEWAYS
		if cost < least:
			least = cost
			best = spot
	if best == null:
		return false
	_go(best)
	return true


## Presses what the frame is on. False if there is nothing.
func press() -> bool:
	if not is_on():
		return false
	var spots: Array[Spot] = _spots()
	if spots.is_empty():
		clear()
		return false
	var spot: Spot = _nearest(spots)
	var button := spot.node as Button
	if button != null:
		button.button_down.emit()
		button.button_up.emit()
		button.pressed.emit()
	else:
		var grid := spot.node as PodGridView
		grid.slot_clicked.emit(grid.uid_at(spot.cell), false)
	_settle.call_deferred()
	return true


## How far apart two boxes are across the way of travel; 0 if they overlap.
static func _apart(from: Rect2, to: Rect2, way: Vector2) -> float:
	if way.x != 0.0:
		return maxf(maxf(to.position.y - from.end.y, from.position.y - to.end.y), 0.0)
	return maxf(maxf(to.position.x - from.end.x, from.position.x - to.end.x), 0.0)


func _go(spot: Spot) -> void:
	_take(spot)
	var grid := spot.node as PodGridView
	if grid != null:
		grid.show_cell(spot.cell)
		grid.cell_hovered.emit(spot.cell)
	else:
		spot.node.mouse_entered.emit()
		_scroll_to(spot.node)
	_settle.call_deferred()


func _take(spot: Spot) -> void:
	_spot = spot
	_at = spot.box.get_center()
	queue_redraw()


func _scroll_to(node: Control) -> void:
	var parent: Node = node.get_parent()
	while parent != null and parent != root:
		if parent is ScrollContainer:
			(parent as ScrollContainer).ensure_control_visible(node)
			return
		parent = parent.get_parent()


## After a press or a scroll: the same thing where it is now, or the nearest.
func _settle() -> void:
	if not is_on() or not is_inside_tree():
		return
	await get_tree().process_frame
	var spots: Array[Spot] = _spots()
	if not is_on():
		return
	if spots.is_empty():
		clear()
	else:
		_take(_nearest(spots))


## The spot it is on if that is still there, else the one nearest to it.
func _nearest(spots: Array[Spot]) -> Spot:
	var best: Spot = spots[0]
	for spot: Spot in spots:
		if is_instance_valid(_spot.node) and spot.node == _spot.node and spot.cell == _spot.cell:
			return spot
		if spot.box.get_center().distance_to(_at) < best.box.get_center().distance_to(_at):
			best = spot
	return best


## Everything that can be pressed now, in tree order.
func _spots() -> Array[Spot]:
	var found: Array[Spot] = []
	if root != null:
		_look(root, found)
	return found


func _look(node: Node, found: Array[Spot]) -> void:
	var item := node as CanvasItem
	if item != null and not item.visible:
		return
	var grid := node as PodGridView
	if node is Button and not (node as Button).disabled:
		_add(found, node as Button, -1, Rect2(Vector2.ZERO, (node as Button).size))
	elif grid != null:
		var half := Vector2.ONE * PodGridView.CELL * 0.5
		for index: int in grid.slots.size():
			_add(found, grid, index, Rect2(grid.cell_center(index) - half, half * 2.0))
	for child: Node in node.get_children():
		_look(child, found)


func _add(found: Array[Spot], node: Control, cell: int, local: Rect2) -> void:
	var spot := Spot.new()
	spot.node = node
	spot.cell = cell
	spot.box = Rect2(node.global_position - global_position + local.position, local.size)
	found.append(spot)


func _draw() -> void:
	if is_on():
		draw_rect(_spot.box.grow(2.0), UiStyle.INK, false, 2.0)
		draw_rect(_spot.box.grow(1.0), EDGE, false, 2.0)
