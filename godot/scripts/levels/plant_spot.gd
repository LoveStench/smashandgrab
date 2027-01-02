class_name PlantSpot
extends RefCounted
## Which of the plants its chunks ask for a level keeps (DESIGN §8, Draft 110).
## They never hide anything you use: none stand on or just below a container, a
## vending machine or the prize, nor round a nest, a quest item or a machine.
## Runs last, once all of those have their places. Pure.

## Marks that plants may stand on, besides sleepers.
const FLOOR := ".SKk"


static func settle(level: GeneratedLevel) -> void:
	if level.plants.is_empty():
		return
	var bare: Dictionary[Vector2i, bool] = _bare(level)
	var kept: Array[Vector2i] = []
	for cell: Vector2i in level.plants:
		if not bare.has(cell) and _is_floor(level, cell):
			kept.append(cell)
	level.plants = kept


static func _is_floor(level: GeneratedLevel, cell: Vector2i) -> bool:
	var mark: String = level.char_at(cell)
	return FLOOR.contains(mark) or (LevelLayout.ENEMY_CHARS.has(mark) and mark != "N")


## The tiles that must stay clear so you can see what stands there.
static func _bare(level: GeneratedLevel) -> Dictionary[Vector2i, bool]:
	var bare: Dictionary[Vector2i, bool] = { }
	var nest: int = "N".unicode_at(0)
	var used := PackedByteArray()
	used.resize(256)
	for mark: String in LevelLayout.CONTAINER_CHARS.keys() + LevelLayout.VENDING_CHARS.keys():
		used[mark.unicode_at(0)] = 1
	for k: int in level.cells.size():
		if level.cells[k] == nest:
			_keep(bare, Rect2i(_cell(level, k), Vector2i.ONE).grow(1))
		elif used[level.cells[k]] == 1:
			bare[_cell(level, k) + Vector2i.DOWN] = true
	for cell: Vector2i in level.quest_items:
		_keep(bare, Rect2i(cell, Vector2i.ONE).grow(1))
	if level.prize_cell.x >= 0:
		_keep(bare, Rect2i(level.prize_cell, Vector2i.ONE).grow(2))
	for site: MachineSite in level.machines:
		_keep(bare, site.box.grow(1))
	return bare


static func _cell(level: GeneratedLevel, k: int) -> Vector2i:
	return Vector2i(k % level.width, floori(float(k) / level.width))


static func _keep(bare: Dictionary[Vector2i, bool], box: Rect2i) -> void:
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			bare[Vector2i(x, y)] = true
