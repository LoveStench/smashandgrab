class_name LootDrop
extends RefCounted
## The result of one loot roll: bits, plus item ids with counts (merged by id).

var bits: int = 0
var ids := PackedStringArray()
var counts := PackedInt32Array()
## Holds something better than the hulk's difficulty normally gives (Draft 41).
var lucky: bool = false


func add(item_id: String, count: int) -> void:
	if count <= 0 or item_id.is_empty():
		return
	var at: int = ids.find(item_id)
	if at >= 0:
		counts[at] += count
	else:
		ids.append(item_id)
		counts.append(count)


func count_of(item_id: String) -> int:
	var at: int = ids.find(item_id)
	return counts[at] if at >= 0 else 0


func is_empty() -> bool:
	return bits <= 0 and ids.is_empty()
