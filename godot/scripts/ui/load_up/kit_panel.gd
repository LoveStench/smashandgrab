class_name KitPanel
extends Control
## Your kit on the LAUNCH BAY (Drafts 58 and 67): YOUR GEAR or the FREEBIE, your
## character with a box over each part, two guns with their mods, and REBUILD
## LAST KIT. Click a box and what fits it opens on the right; or drag. A slot you
## have not opened is not drawn. Changes swap with the stash and autosave.
## Rules: Loadout, LoadoutEdit, LastKit.

const FREE := "Free. Get out alive and the guns are yours. Your own gear stays home, safe."
const LOCKED := "The freebie kit takes nothing extra."

var screen: MothershipScreen
var desk: LoadUp
## The place picked, or null; and what could go there instead.
var selected: LoadoutPlace

@onready var _your_gear: Button = $YourGear
@onready var _freebie: Button = $Freebie
@onready var _last_kit: Button = $LastKit
@onready var _totals: Button = $Totals
@onready var _risk: Label = $Risk
@onready var _free: Label = $Free
@onready var body: BodyPanel = $Body
@onready var guns: Array[GunPanel] = [$First, $Second]


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	screen = desk.screen
	_your_gear.pressed.connect(set_freebie.bind(false))
	_freebie.pressed.connect(set_freebie.bind(true))
	_last_kit.pressed.connect(rebuild_last)
	_totals.pressed.connect(desk.toggle_totals)
	_free.text = FREE
	body.setup(self)
	for k: int in guns.size():
		guns[k].setup(self, k)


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
		desk.say("There is nowhere to put that on.")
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
		desk.say("No room in the stash for what it replaces.")
		screen.play(&"kit_deny")
		return false
	var fitted: bool = place.kind == LoadoutPlace.Kind.MOD
	desk.say("%s fitted." % name if fitted else "%s on." % name)
	_done(place)
	return true


func take_off(place: LoadoutPlace) -> void:
	var held: PodSlot = LoadoutEdit.held(screen.profile, place)
	if held == null or not LoadoutEdit.take_off(screen.profile, place):
		desk.say("The stash is full.")
		screen.play(&"kit_deny")
		return
	desk.say("%s back in the stash." % screen.catalog.item(held.item_id).name)
	_done(place)


## After any change: your own things are what you launch with.
func _done(place: LoadoutPlace) -> void:
	var cues: Dictionary[int, StringName] = {
		LoadoutPlace.Kind.MOD: &"mod_fit",
		LoadoutPlace.Kind.OFF_HAND: &"gun_pair",
	}
	screen.play(cues.get(place.kind, &"equip"))
	if screen.loadout.freebie:
		_use_own()
	if selected != null and not why_shut(selected).is_empty():
		selected = null
	screen.changed(true)


func _use_own() -> void:
	screen.loadout.set_freebie(false)
	screen.loadout.cart.refill(screen.profile.last_kit)


func set_freebie(on: bool) -> void:
	if on:
		screen.loadout.set_freebie(true)
	else:
		_use_own()
	screen.play(&"ui_select")
	clear_selection()


## Puts on what you last launched with, from the stash, and fills the cart as it
## was. What is not there is named, and the rest still goes on.
func rebuild_last() -> void:
	var kit: LastKit = screen.profile.last_kit
	var missing: PackedStringArray = kit.rebuild(screen.profile, screen.catalog, screen.upgrades)
	_use_own()
	var armed: bool = screen.profile.guns[0] != null
	screen.play(&"equip" if armed else &"kit_deny")
	desk.say(_rebuilt_text(missing))
	selected = null
	screen.changed(true)


func _rebuilt_text(missing: PackedStringArray) -> String:
	if missing.is_empty():
		return "Your last kit is back on."
	var names := PackedStringArray()
	for id: String in missing:
		names.append(screen.catalog.item(id).name)
	return "Back on, bar what is not in the stash: %s." % ", ".join(names)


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
	var freebie: bool = screen.loadout.freebie
	_your_gear.set_pressed_no_signal(not freebie)
	_freebie.set_pressed_no_signal(freebie)
	var last: LastKit = screen.profile.last_kit
	_last_kit.visible = last != null and last.differs(screen.profile)
	_free.visible = freebie
	_risk.visible = not freebie
	_totals.visible = not freebie
	_totals.set_pressed_no_signal(desk.is_showing_totals())
	body.refresh()
	for panel: GunPanel in guns:
		panel.refresh()
