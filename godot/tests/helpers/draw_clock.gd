class_name DrawClock
extends RefCounted
## Times every _draw() under a node (performance pass, 2026-12-31). The frame probes' game CPU stops at
## the views' sync(), and Godot draws after that, so its cost was in no number. The
## draw signal comes just before a node's own _draw, so each lasts until the next one,
## and the last until the frame goes to the renderer.

var frame_ms := PackedFloat32Array()

var _by_node: Dictionary[String, int] = { }
var _open: String = ""
var _since: int = 0
var _frame_usec: int = 0


func _init(root: Node) -> void:
	for node: Node in root.find_children("*", "CanvasItem", true, false):
		(node as CanvasItem).draw.connect(_began.bind(_name_of(node)))
	RenderingServer.frame_pre_draw.connect(_frame_done)


func stop() -> void:
	RenderingServer.frame_pre_draw.disconnect(_frame_done)


## The dearest nodes, in ms a frame.
func top(count: int) -> PackedStringArray:
	var names: Array[String] = _by_node.keys()
	names.sort_custom(
		func(a: String, b: String) -> bool:
			return _by_node[a] > _by_node[b],
	)
	var lines := PackedStringArray()
	for each: String in names.slice(0, count):
		lines.append("%s %.3f" % [each, _by_node[each] / 1000.0 / maxi(frame_ms.size(), 1)])
	return lines


func _began(node_name: String) -> void:
	_close()
	_open = node_name
	_since = Time.get_ticks_usec()


func _close() -> void:
	if _open.is_empty():
		return
	var took: int = Time.get_ticks_usec() - _since
	_by_node[_open] = _by_node.get(_open, 0) + took
	_frame_usec += took
	_open = ""


func _frame_done() -> void:
	_close()
	frame_ms.append(_frame_usec / 1000.0)
	_frame_usec = 0


static func _name_of(node: Node) -> String:
	var script: Script = node.get_script()
	return script.resource_path.get_file() if script != null else node.get_class()
