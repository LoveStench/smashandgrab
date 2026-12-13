class_name LevelPrebuild
extends RefCounted
## Builds a hulk's level on a worker thread (Stage 7a plan): started at
## LAUNCH, so the entry's 20 seconds hide the build (the event hulk is the
## biggest there is). The generator only reads its content, so this is safe.
## take() waits for the build if it has not finished.

var hulk: HulkDef
var _level: GeneratedLevel
var _task: int = -1


func start(content: LevelContent, for_hulk: HulkDef) -> void:
	hulk = for_hulk
	_level = null
	_task = WorkerThreadPool.add_task(_build.bind(content, for_hulk), false, "level prebuild")


func is_done() -> bool:
	return _task < 0 or WorkerThreadPool.is_task_completed(_task)


## The built level (waits for the worker if needed).
func take() -> GeneratedLevel:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	return _level


func _build(content: LevelContent, for_hulk: HulkDef) -> void:
	_level = LevelGenerator.generate(content, for_hulk)
