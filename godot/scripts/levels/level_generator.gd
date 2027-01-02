class_name LevelGenerator
extends RefCounted
## Builds a hulk's level from authored chunks (Stage 4 plan D2): grow a room
## graph on the slot grid from the dock (west edge, middle row), add loops
## and vents, plan the rooms (LevelPlanner), place and stitch chunks
## (ChunkPlacer), fill the spots (SpotFiller) and check it is solvable
## (LevelCheck). Pure and seeded: the same content and hulk give the same
## level on every platform. A try that fails is retried with the next seed
## in the stream, up to the generator's attempts.


static func generate(content: LevelContent, hulk: HulkDef) -> GeneratedLevel:
	var level: GeneratedLevel
	for attempt: int in maxi(content.gen.attempts, 1):
		level = build(content, hulk, attempt)
		if level.problems.is_empty():
			return level
	return level


## One try. `attempt` shifts the seed.
static func build(content: LevelContent, hulk: HulkDef, attempt: int) -> GeneratedLevel:
	var rng := RandomNumberGenerator.new()
	rng.seed = hulk.level_seed * 1000003 + attempt * 7919
	var size := Vector2i(hulk.width_slots, hulk.height_slots)
	var level := GeneratedLevel.new()
	level.hulk = hulk
	level.attempt = attempt
	level.setup(size)
	level.dock = Vector2i(0, floori(size.y / 2.0))
	level.graph = SlotGraph.new(size)
	var target: int = maxi(4, roundi(size.x * size.y * content.gen.fill))
	level.graph.grow(rng, level.dock, target)
	level.graph.add_loops(rng, content.gen.loop_chance, content.gen.vent_chance)
	level.problems.append_array(LevelPlanner.new(content, rng, level).plan())
	if level.problems.is_empty():
		level.problems.append_array(ChunkPlacer.new(content, rng, level).place())
	if level.problems.is_empty():
		SpotFiller.new(content, rng, level).fill()
		PrizeSpot.place(content, level)
		MachineSpot.place(content, level)
		PlantSpot.settle(level)
		level.problems.append_array(LevelCheck.problems(level))
	return level
