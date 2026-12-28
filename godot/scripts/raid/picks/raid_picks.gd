class_name RaidPicks
extends RefCounted
## Pick one of three, in the raid (DESIGN §4, Draft 68): every third wave of
## the horde beaten lays three power-ups on the floor. Joins the rules
## (RunPicks), the offer (PickOffer) and the effects (PickEffects) to the raid
## scene, which ticks it and listens to `taken`.

signal taken(pick: PickDef)

var rules: PickRules
var held: RunPicks
var offer: PickOffer
var effects: PickEffects
## False: no picks come (the perf probes hold the player's load fixed).
var offering: bool = true

var _waves: int = 0


func _init(pick_rules: PickRules, rng_seed: int) -> void:
	rules = pick_rules
	held = RunPicks.new(rules, rng_seed)
	offer = PickOffer.new(rules)
	effects = PickEffects.new(held, rng_seed + 1)


## A wave was beaten and the breath began. True if a pick was laid out.
func on_breath(centre: Vector2, grid: RoomGrid) -> bool:
	_waves += 1
	return offering and held.is_due(_waves) and lay(centre, grid)


## Lays a pick out now.
func lay(centre: Vector2, grid: RoomGrid) -> bool:
	offer.lay(held.offer(), centre, grid)
	if offer.is_open():
		CueBus.play(&"pick_offer", centre)
	return offer.is_open()


## Moves the choice along; stepping on one takes it.
func step(delta: float, player: Vector2) -> void:
	var pick: PickDef = offer.step(delta, player)
	if pick != null and held.add(pick.id):
		CueBus.play(&"pick_take", player)
		taken.emit(pick)


## The cues the effects left this tick.
func emit_cues() -> void:
	for k: int in effects.cues.size():
		CueBus.play(effects.cues[k], effects.cue_at[k])
	effects.clear_cues()
