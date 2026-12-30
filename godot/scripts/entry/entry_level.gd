class_name EntryLevel
extends Node2D
## The launch (DESIGN §2-§3, Draft 50): between the cannon and the raid. The
## drop ship flies at the target hulk and rams straight through its hull in
## about 2 s, in one shot up to the hull (EntrySequence): no bullet hell and no input. The
## raid then opens on the crash at the dock (InsertionIntro). Dying here is
## not possible and the launch costs nothing. Emits `finished` once.

signal finished
## The hull is hit and its frozen frame is on screen: whatever takes a moment
## to build (the raid) goes here, where a held frame reads as the hit-stop.
signal struck

const SCREEN := Vector2(960, 540)
## Each cut lands zoomed in and snaps back (owner, Draft 36). From the flight to
## the hull is one shot (Draft 90), so only the flight's start and the hit do.
const CUTS: Array[EntrySequence.Phase] = [
	EntrySequence.Phase.FLASH,
	EntrySequence.Phase.FLIGHT,
	EntrySequence.Phase.IMPACT,
]
const PUNCH_ZOOM := 0.16
const PUNCH_SECONDS := 0.1

## The hulk the ship flies at (its picture and seed); null in tests.
var hulk: HulkDef
var def: EntryDef
var sequence: EntrySequence
var seed_value: int = 1
## The target as the cannon drew it.
var picture: HulkPicture

var _sent: bool = false
## Frames drawn since the impact; -1 before it and once `struck` is out.
var _impact_frames: int = -1
var _backdrop: EntryBackdrop
var _hull: EntryHull
var _blur: EntryBlur
var _burner: EntryBurner
var _overlay: EntryOverlay
var _shake_rng := RandomNumberGenerator.new()


func _ready() -> void:
	def = GameData.entry()
	if hulk == null:
		hulk = HulkDef.new()
	seed_value = hulk.level_seed
	sequence = EntrySequence.new(def)
	picture = HulkPicture.new(hulk, Session.level_content())
	_shake_rng.seed = seed_value
	_backdrop = _add(EntryBackdrop.new(), "Backdrop")
	_hull = _add(EntryHull.new(), "Hull")
	_blur = _add(EntryBlur.new(), "Blur")
	_overlay = _add(EntryOverlay.new(), "Overlay")
	_burner = _add(EntryBurner.new(), "Burner")
	CueBus.play(&"entry_flight", SCREEN / 2.0)


func backdrop() -> EntryBackdrop:
	return _backdrop


func hull() -> EntryHull:
	return _hull


func blur() -> EntryBlur:
	return _blur


func burner() -> EntryBurner:
	return _burner


func overlay() -> EntryOverlay:
	return _overlay


## The biome you land in: the ship hits a section of it, through its hull. A
## level's first biome is always the one round the dock (LevelPlanner).
func landing() -> String:
	return hulk.biomes[0] if not hulk.biomes.is_empty() else ""


func _physics_process(delta: float) -> void:
	if sequence.is_done():
		_send()
		return
	if sequence.advance(delta):
		_on_phase()


func _process(delta: float) -> void:
	for layer: Node2D in [_backdrop, _hull, _blur, _overlay, _burner]:
		layer.call("sync", delta)
	var zoom: float = punch_zoom()
	scale = Vector2.ONE * (1.0 + zoom)
	position = _shake() - SCREEN / 2.0 * zoom
	_announce_strike()


## Emits `struck` one frame after the impact, so its frozen frame shows.
func _announce_strike() -> void:
	if _impact_frames < 0 or _sent:
		return
	_impact_frames += 1
	if _impact_frames > 1:
		_impact_frames = -1
		struck.emit()


func _on_phase() -> void:
	var centre: Vector2 = SCREEN / 2.0
	match sequence.phase:
		EntrySequence.Phase.WARNING:
			CueBus.play(&"insertion_warning", centre)
			CueBus.play(&"afterburner", centre)
		EntrySequence.Phase.RUSH:
			CueBus.play(&"entry_overdrive", centre)
		EntrySequence.Phase.IMPACT:
			_impact_frames = 0
			_overlay.burst()
			CueBus.play(&"hull_impact", centre)
		EntrySequence.Phase.DONE:
			_send()


func _send() -> void:
	if _sent:
		return
	_sent = true
	finished.emit()


## Extra zoom now: full on a cut, gone PUNCH_SECONDS later.
func punch_zoom() -> float:
	if not CUTS.has(sequence.phase) or sequence.frozen():
		return 0.0
	var left: float = 1.0 - clampf(sequence.time_in / PUNCH_SECONDS, 0.0, 1.0)
	return PUNCH_ZOOM * left * left


func _shake() -> Vector2:
	var strength: float = sequence.shake() * Settings.shake()
	if strength <= 0.0:
		return Vector2.ZERO
	return Vector2(
		roundf(_shake_rng.randf_range(-strength, strength)),
		roundf(_shake_rng.randf_range(-strength, strength)),
	)


func _add(node: Node2D, node_name: String) -> Variant:
	node.name = node_name
	add_child(node)
	node.call("setup", self)
	return node
