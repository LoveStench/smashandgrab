class_name MachineFloorView
extends Node2D
## The part of the hulk's machines that lies under the creatures (Draft 86, art
## bible art_machine_*): rails, grates, the maw's hole, and the coil with its
## ring. Drawn over the blood, so the edge of where it hurts is never hidden.
## Lamps are dark, then amber for the warning, then red.

const ART := "res://assets/art/raid/machines/"
const RAIL := preload(ART + "rail.png")
const RAIL_MOUTH := preload(ART + "rail_mouth.png")
const GRATE := preload(ART + "fire_grate.png")
const GRATE_SIDE := preload(ART + "fire_grate_v.png")
const VALVE := preload(ART + "valve.png")
const COIL := preload(ART + "coil.png")
const COIL_RING := preload(ART + "coil_ring.png")
const MAW := preload(ART + "maw.png")
const TILE := RoomGrid.TILE
const RAIL_TILE := Vector2(32, 64)
const MOUTH_COLUMN := 3
const GRATE_SIZE := Vector2(128, 32)
## The coil's frame; the middle of its base is this far down it.
const COIL_FRAME := Vector2(64, 112)
const COIL_FOOT := 80.0
const COIL_LAMPS := 4
const RING_SIZE := 256.0
## The reach the ring was drawn for.
const RING_RADIUS := 122.0
const MAW_FRAME := 96.0
const BLINKS := 9.0
## Scraped into the floor where the boom's blades pass.
const TRACK := Color(0.02, 0.04, 0.03, 0.38)
## Drawn this far past the screen.
const MARGIN := 40.0

var machines: RaidMachines
var player: RaidPlayer
## Where the coil's top is drawn again, over the creatures.
var tops: PropTops

var _coil_frames: Dictionary[MachineRun, int] = { }


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if machines == null:
		return
	var seen: Rect2 = view_of(player)
	for run: MachineRun in machines.machines:
		if not run.area.grow(maxf(run.def.radius, TILE) + MARGIN).intersects(seen):
			continue
		match run.def.id:
			MachineDef.HAULER:
				_draw_rail(run, seen)
			MachineDef.FIRE_PIPE:
				_draw_grate(run)
			MachineDef.ARC_COIL:
				_draw_coil(run)
			MachineDef.MAW:
				_draw_maw(run)
			MachineDef.BOOM:
				_draw_track(run)


## The part of the raid on screen.
static func view_of(who: RaidPlayer) -> Rect2:
	var half := Vector2(480, 270)
	return Rect2(who.camera.get_screen_center_position() - half, half * 2.0)


## 0 dark, 1 warning (blinking), 2 on.
static func lamp(run: MachineRun) -> int:
	match run.clock.state:
		MachineClock.State.ON:
			return 2
		MachineClock.State.TELL:
			return 1 - int(run.clock.since * BLINKS) % 2
	return 0


## The lamps light one after another the way the car will come.
static func rail_lamp(run: MachineRun, along: float) -> int:
	if run.clock.state != MachineClock.State.TELL:
		return lamp(run)
	var share: float = along if run.way() > 0 else 1.0 - along
	var front: float = run.clock.progress * 1.25
	if share > front:
		return 0
	return 1 if share < front - 0.25 else lamp(run)


func _draw_rail(run: MachineRun, seen: Rect2) -> void:
	var tiles: int = roundi(run.run_length() / TILE)
	# Drawn along x; a rail that runs down is turned a quarter to the right.
	var turn: float = PI * 0.5 if run.site.vertical else 0.0
	var from: Vector2 = run.area.position
	if run.site.vertical:
		from.x += run.area.size.x
	draw_set_transform(from, turn)
	for k: int in tiles:
		var box := Rect2(Vector2(k * TILE, 0), RAIL_TILE)
		var place: Vector2 = run.area.position + (Vector2.DOWN if turn > 0.0 else Vector2.RIGHT) * (
			k * TILE
		)
		if seen.grow(RAIL_TILE.y).has_point(place):
			var column: int = rail_lamp(run, (k + 0.5) / tiles)
			draw_texture_rect_region(RAIL, box, Rect2(Vector2(column * TILE, 0), RAIL_TILE))
	var hatch := Rect2(Vector2(MOUTH_COLUMN * TILE, 0), RAIL_TILE)
	draw_texture_rect_region(RAIL, Rect2(Vector2(tiles * TILE, 0), RAIL_TILE), hatch)
	if not run.site.vertical:
		var back := Rect2(Vector2(-TILE, 0), Vector2(-RAIL_TILE.x, RAIL_TILE.y))
		draw_texture_rect_region(RAIL, back, hatch)
	draw_set_transform(Vector2.ZERO)
	if run.site.vertical:
		draw_texture(RAIL_MOUTH, run.area.position + Vector2(0, -TILE))


func _draw_grate(run: MachineRun) -> void:
	var frame: int = lamp(run)
	if run.site.vertical:
		var size := Vector2(GRATE_SIZE.y, GRATE_SIZE.x)
		draw_texture_rect_region(GRATE_SIDE, run.area, Rect2(Vector2(frame * size.x, 0), size))
	else:
		var from := Rect2(Vector2(0, frame * GRATE_SIZE.y), GRATE_SIZE)
		draw_texture_rect_region(GRATE, run.area, from)
	if run.site.valve != MachineSite.NOWHERE:
		var box := Rect2(Vector2(run.site.valve) * TILE, Vector2.ONE * TILE)
		draw_texture_rect_region(VALVE, box, Rect2(mini(frame, 1) * TILE, 0, TILE, TILE))


func _draw_coil(run: MachineRun) -> void:
	var lit: bool = run.clock.state != MachineClock.State.QUIET
	var size := Vector2.ONE * RING_SIZE
	var drawn: Vector2 = size * run.def.radius / RING_RADIUS
	draw_texture_rect_region(
		COIL_RING,
		Rect2(run.middle - drawn * 0.5, drawn),
		Rect2(Vector2(RING_SIZE if lit else 0.0, 0), size),
	)
	PropTops.draw_shadow(self, run.area)
	var frame: int = coil_frame(run)
	var rect := Rect2(run.middle - Vector2(COIL_FRAME.x * 0.5, COIL_FOOT), COIL_FRAME)
	var from := Rect2(Vector2(frame * COIL_FRAME.x, 0), COIL_FRAME)
	draw_texture_rect_region(COIL, rect, from)
	if _coil_frames.get(run, -1) != frame:
		_coil_frames[run] = frame
		tops.put(
			StringName("coil_%s" % run.site.box.position),
			COIL,
			rect,
			from,
			run.area.position.y,
		)


## Its four corners light one by one, and then it fires.
static func coil_frame(run: MachineRun) -> int:
	match run.clock.state:
		MachineClock.State.ON:
			return COIL_LAMPS + 1
		MachineClock.State.TELL:
			return mini(1 + floori(run.clock.progress * COIL_LAMPS), COIL_LAMPS)
	return 0


func _draw_maw(run: MachineRun) -> void:
	var from := Rect2(maw_frame(run) * MAW_FRAME, 0, MAW_FRAME, MAW_FRAME)
	draw_texture_rect_region(MAW, run.area, from)


## The ring its blades sweep, so you know where not to stand.
func _draw_track(run: MachineRun) -> void:
	for edge: float in [run.def.inner - run.def.blade * 0.5, run.def.radius]:
		draw_arc(run.middle, edge, 0.0, TAU, 72, TRACK, 2.0)


## Open; its teeth shake and lean in; shut for a moment; then it opens again.
static func maw_frame(run: MachineRun) -> int:
	match run.clock.state:
		MachineClock.State.ON:
			return 3
		MachineClock.State.TELL:
			return 2 if run.clock.progress > 0.8 else int(run.clock.since * 16.0) % 2
	if run.clock.since < MachineView.SHUT_SECONDS:
		return 3
	return 2 if run.clock.since < MachineView.SHUT_SECONDS + 0.15 else 0
