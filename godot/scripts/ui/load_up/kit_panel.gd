class_name KitPanel
extends Control
## Your kit down the left of the LAUNCH BAY (Drafts 58 and 70): your character and
## what is worn, the switch between MY KIT and the FREEBIE, BEST GEAR, and two guns
## with their mods. Click a box and what fits it opens over the stash; or drag.
## Changes swap with the stash and autosave.
## Rules: Loadout, LoadoutEdit.

const LOCKED := "The freebie takes nothing extra"
const SWITCH := Rect2(16, 296, 152, 32)
const BEST := Rect2(172, 296, 84, 32)
const SWITCH_PX := 12

var screen: MothershipScreen
var desk: LoadUp
## The place picked, or null; and what could go there instead.
var selected: LoadoutPlace

var _switch: Array[FaceButton] = []
var _best: FaceButton

@onready var body: BodyPanel = $Body
@onready var guns: Array[GunPanel] = [$First, $Second]


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	screen = desk.screen
	body.setup(self)
	var does: Array[Callable] = [set_freebie.bind(false), set_freebie.bind(true)]
	for k: int in does.size():
		var at: Vector2 = SWITCH.position + Vector2(SWITCH.size.x * k / 2.0, 0.0)
		var half := Rect2(at, SWITCH.size * Vector2(0.5, 1.0))
		_switch.append(FaceButton.make(self, half, does[k], _draw_switch.bind(k)))
	_best = FaceButton.make(self, BEST, put_on_best, _draw_best)
	for k: int in guns.size():
		guns[k].setup(self, k)


func best_button() -> Button:
	return _best


## Grey while nothing in the stash is better than what you wear.
func _draw_best(it: FaceButton) -> void:
	var fill: Color = UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON
	it.draw_rect(it.area(), UiStyle.WELL if it.disabled else fill)
	var ink: Color = UiStyle.BLOCKED_TEXT if it.disabled else UiStyle.PAPER
	Ink.say(it, "BEST GEAR", it.area(), &"TitleS", ink, Ink.CENTRE, SWITCH_PX)


func put_on_best() -> void:
	desk.stash.clear_pick()
	var count: int = BestGear.put_on(screen.profile, screen.catalog, screen.upgrades)
	if count == 0:
		screen.play(&"kit_deny")
		return
	desk.say("%d on" % count)
	_done(LoadoutPlace.gun(0))


func my_kit_button() -> Button:
	return _switch[0]


func freebie_button() -> Button:
	return _switch[1]


func _draw_switch(it: FaceButton, k: int) -> void:
	var on: bool = (k == 1) == screen.loadout.freebie
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.WELL
	it.draw_rect(it.area(), UiStyle.PAPER if on else plain)
	var words: String = ["MY KIT", "FREEBIE"][k]
	var ink: Color = UiStyle.INK if on else UiStyle.PAPER
	Ink.say(it, words, it.area(), &"TitleS", ink, Ink.CENTRE, SWITCH_PX)


## Listens to one of the boxes.
func watch(cell: LoadoutCell) -> void:
	cell.pressed.connect(
		func() -> void:
			pick(cell.place),
	)
	cell.mouse_entered.connect(
		func() -> void:
			desk.point_at(LoadoutEdit.held(screen.profile, cell.place)),
	)
	cell.mouse_exited.connect(desk.point_at.bind(null))


func is_selected(place: LoadoutPlace) -> bool:
	return selected != null and selected.same_as(place)


func why_shut(place: LoadoutPlace) -> String:
	return LoadoutEdit.why_shut(screen.profile, place, screen.catalog, screen.upgrades)


## Picks a box and lists what fits it; the same box again puts it down.
func pick(place: LoadoutPlace) -> void:
	if is_selected(place):
		screen.play(&"ui_select")
		clear_selection()
		return
	var why: String = LOCKED if screen.loadout.freebie else why_shut(place)
	if not why.is_empty():
		desk.say(why)
		screen.play(&"kit_deny")
		return
	# A copy: a mod box changes hand when the pair's other gun is shown.
	selected = place.copy()
	screen.play(&"ui_select")
	desk.open_fits()


func clear_selection() -> void:
	selected = null
	desk.refresh()


## Puts on `item_id`'s best place: a double-click, or PUT ON.
func put_on_uid(uid: int) -> bool:
	var thing: PodSlot = _loose(uid)
	if thing == null:
		return false
	var place: LoadoutPlace = LoadoutEdit.place_for(
		screen.profile,
		thing.item_id,
		screen.catalog,
		screen.upgrades,
	)
	if place == null:
		desk.say("That does not go on")
		screen.play(&"kit_deny")
		return false
	return put_on(place, thing)


func _loose(uid: int) -> PodSlot:
	for thing: PodSlot in screen.profile.stash.slots:
		if thing.uid == uid:
			return thing
	return null


func put_on(place: LoadoutPlace, thing: PodSlot) -> bool:
	var name: String = screen.catalog.item(thing.item_id).name
	if not LoadoutEdit.put(screen.profile, place, thing.uid, screen.catalog):
		desk.say("No room in the stash")
		screen.play(&"kit_deny")
		return false
	var fitted: bool = place.kind == LoadoutPlace.Kind.MOD
	desk.say("%s fitted" % name if fitted else "%s on" % name)
	_done(place)
	return true


func take_off(place: LoadoutPlace) -> void:
	var held: PodSlot = LoadoutEdit.held(screen.profile, place)
	if held == null or not LoadoutEdit.take_off(screen.profile, place):
		desk.say("The stash is full")
		screen.play(&"kit_deny")
		return
	desk.say("%s is in the stash" % screen.catalog.item(held.item_id).name)
	_done(place)


## After any change: your own things are what you launch with.
func _done(place: LoadoutPlace) -> void:
	var cues: Dictionary[int, StringName] = {
		LoadoutPlace.Kind.MOD: &"mod_fit",
		LoadoutPlace.Kind.OFF_HAND: &"gun_pair",
	}
	screen.play(cues.get(place.kind, &"equip"))
	if screen.loadout.freebie:
		use_own()
	if selected != null and not why_shut(selected).is_empty():
		selected = null
	screen.changed(true)


func use_own() -> void:
	screen.loadout.set_freebie(false)
	screen.loadout.cart.refill(screen.profile.last_kit)


func set_freebie(on: bool) -> void:
	if on:
		screen.loadout.set_freebie(true)
	else:
		use_own()
	screen.play(&"ui_select")
	clear_selection()


## What a drag from `cell` carries ({} for nothing).
func drag_from(cell: LoadoutCell) -> Dictionary:
	if cell.choice != null and cell.choice != LoadoutEdit.held(screen.profile, cell.place):
		return { "thing": cell.choice }
	if screen.loadout.freebie or LoadoutEdit.held(screen.profile, cell.place) == null:
		return { }
	return { "from": cell.place.copy() }


## `cell` is null for the stash, where dropping takes a thing off.
func can_drop(cell: LoadoutCell, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if cell == null or cell.choice != null:
		return data.has("from")
	if not why_shut(cell.place).is_empty():
		return false
	if data.has("from"):
		return LoadoutEdit.can_move(screen.profile, data["from"], cell.place, screen.catalog)
	return (
		data.has("thing")
		and LoadoutEdit.accepts(screen.profile, cell.place, data["thing"], screen.catalog)
	)


func drop(cell: LoadoutCell, data: Dictionary) -> void:
	if cell == null or cell.choice != null:
		take_off(data["from"])
	elif data.has("thing"):
		put_on(cell.place, data["thing"])
	elif LoadoutEdit.move(screen.profile, data["from"], cell.place, screen.catalog):
		_done(cell.place)


## While something is dragged, the boxes it can go in light up.
func _notification(what: int) -> void:
	if screen == null or not is_node_ready():
		return
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		for cell: LoadoutCell in cells():
			cell.modulate = Color(1.5, 1.5, 1.5) if can_drop(cell, data) else Color(1, 1, 1, 0.4)
	elif what == NOTIFICATION_DRAG_END:
		for cell: LoadoutCell in cells():
			cell.modulate = Color.WHITE
		desk.refresh()


func cells() -> Array[LoadoutCell]:
	var all: Array[LoadoutCell] = body.cells().duplicate()
	for panel: GunPanel in guns:
		all.append_array(panel.cells())
	return all


func refresh() -> void:
	for face: FaceButton in _switch:
		face.queue_redraw()
	_best.disabled = BestGear.next(screen.profile, screen.catalog, screen.upgrades) == null
	_best.queue_redraw()
	body.refresh()
	for panel: GunPanel in guns:
		panel.refresh()
