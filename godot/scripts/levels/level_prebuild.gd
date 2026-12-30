class_name LevelPrebuild
extends RefCounted
## Builds a hulk's level on a worker thread (Stage 7a plan): started at
## LAUNCH, so the ~3 s launch hides the build (the event hulk is the biggest
## there is). Besides the level it parses the layout, plans the floor and works out the
## minimap's shape, so
## the raid has next to nothing left to work out when the ship hits. The
## generator only reads its content, so this is safe. take() waits for the
## build if it has not finished.

var hulk: HulkDef
## Ready after take(); null if the level could not be built.
var layout: LevelLayout
var floor_plan: FloorPlan
var map: LevelMap

var _level: GeneratedLevel
var _task: int = -1


func start(content: LevelContent, for_hulk: HulkDef, tiles_def: HulkTilesDef) -> void:
	hulk = for_hulk
	_level = null
	_task = WorkerThreadPool.add_task(
		_build.bind(content, for_hulk, tiles_def),
		true,
		"level prebuild",
	)


func is_done() -> bool:
	return _task < 0 or WorkerThreadPool.is_task_completed(_task)


## The built level (waits for the worker if needed).
func take() -> GeneratedLevel:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	return _level


func _build(content: LevelContent, for_hulk: HulkDef, tiles_def: HulkTilesDef) -> void:
	_level = LevelGenerator.generate(content, for_hulk)
	if not _level.problems.is_empty():
		return
	layout = LevelLayout.parse(_level.rows())
	map = LevelMap.of(layout, _level)
	floor_plan = FloorPlan.build(layout.grid, _level, tiles_def, for_hulk.level_seed)
