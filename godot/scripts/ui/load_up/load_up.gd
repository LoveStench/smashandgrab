class_name LoadUp
extends Control
## The LAUNCH BAY (Drafts 67 and 70): what to take, what you own, what is out there,
## and LAUNCH, on one screen with nothing to scroll. The hulk is picked in the
## cannon, not here. The parts are KitPanel, SupplyStrip, StashSide, FitPanel and
## HulkBoard; this holds what they share: what is pointed at, whose ticket stands
## over the hulks, and which list is open over the stash.

enum Column {
	STASH,
	FITS,
	BUFFS,
	TOTALS,
}

## The room: lockers for the stash, the stand, and your ship in the cannon, open
## to the rift.
const ROOM: Texture2D = preload("res://assets/art/ui/launch_bay.png")
## The open end of the cannon, on the picture.
const SHIP := Rect2(720, 212, 220, 190)
const RIFT_AT := Vector2(850, 300)
const TAG := Rect2(712, 404, 232, 26)

var screen: MothershipScreen
var side: Column = Column.STASH
var _pointed: PodSlot
var _time: float = 0.0
var _buffs: Dictionary[String, BuffDef] = { }

@onready var hulks: HulkBoard = $Hulks
@onready var kit: KitPanel = $Kit
@onready var supplies: SupplyStrip = $Supplies
@onready var stash: StashSide = $Stash
@onready var fits: FitPanel = $Fits
@onready var _launch: ActionButton = $Launch
@onready var _card: ItemCard = $Card


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	for def: BuffDef in GameData.buffs():
		_buffs[def.id] = def
	hulks.setup(self)
	kit.setup(self)
	supplies.setup(self)
	stash.setup(self)
	fits.setup(self)
	_launch.pressed.connect(launch)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The rift outside moves.
func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func buff(id: String) -> BuffDef:
	return _buffs[id]


func launch_button() -> ActionButton:
	return _launch


func is_modal_open() -> bool:
	return false


## The stash changed under us: its grid is laid out again.
func rebuild() -> void:
	stash.rebuild()


func refresh() -> void:
	if side == Column.FITS and kit.selected == null:
		side = Column.STASH
	hulks.refresh()
	kit.refresh()
	supplies.refresh()
	stash.visible = side == Column.STASH
	fits.visible = side != Column.STASH
	match side:
		Column.STASH:
			stash.refresh()
		Column.FITS:
			fits.show_place(kit.selected)
		Column.BUFFS:
			fits.show_buffs()
		Column.TOTALS:
			fits.show_totals()
	_refresh_launch()
	queue_redraw()

# --- The right-hand column ---


func open_fits() -> void:
	side = Column.FITS
	stash.clear_pick()
	refresh()


func close_side() -> void:
	screen.play(&"ui_select")
	side = Column.STASH
	kit.selected = null
	refresh()


func toggle_totals() -> void:
	_toggle(Column.TOTALS)


func toggle_buffs() -> void:
	_toggle(Column.BUFFS)


func _toggle(to: Column) -> void:
	screen.play(&"ui_select")
	side = Column.STASH if side == to else to
	kit.selected = null
	refresh()


func is_showing_totals() -> bool:
	return side == Column.TOTALS


func is_showing_buffs() -> bool:
	return side == Column.BUFFS


## Picks a start buff, or puts it back; "" puts them all back. With every slot
## full the oldest makes room.
func pick_buff(id: String) -> void:
	var buffs: StartBuffs = screen.loadout.start_buffs
	if id.is_empty():
		buffs.picked.clear()
		screen.play(&"start_buff_pick")
		refresh()
		return
	var full: bool = buffs.picked.size() >= buffs.slots and not buffs.picked.has(id)
	var made_room: String = buffs.picked.pop_front() if full and buffs.slots > 0 else ""
	var left: int = screen.profile.bit_pool.bits - screen.loadout.cost()
	var result: StartBuffs.Pick = buffs.toggle(id, left)
	if result == StartBuffs.Pick.SHORT:
		if not made_room.is_empty():
			buffs.picked.push_front(made_room)
		say("Not enough bits")
		screen.play(&"kit_deny")
	else:
		screen.play(&"start_buff_pick")
	refresh()


## Makes `item_id` and puts it straight on.
func make_for(place: LoadoutPlace, item_id: String) -> void:
	if not screen.deeds.craft(item_id):
		return
	for thing: PodSlot in LoadoutEdit.choices(screen.profile, place, screen.catalog):
		if thing.item_id == item_id:
			kit.put_on(place, thing)
			refresh()
			return
	refresh()

# --- What is picked, and the ticket ---


func put_on_uid(uid: int) -> void:
	stash.clear_pick()
	kit.put_on_uid(uid)
	refresh()


func put_on_picked() -> void:
	var picked: Array[PodSlot] = stash.picked()
	if picked.size() == 1:
		put_on_uid(picked[0].uid)


func card() -> ItemCard:
	return _card


## The thing under the mouse, or null; `worn` is what its bars are marked with,
## by default what it would replace.
func point_at(thing: PodSlot, worn: PodSlot = null) -> void:
	if _pointed == thing:
		return
	_pointed = thing
	if thing != null and worn == null:
		worn = ItemStats.worn_for(
			screen.profile,
			screen.catalog.item(thing.item_id),
			screen.catalog,
		)
	_card.show_item(thing, screen.catalog, worn)


func say(text: String) -> void:
	screen.say(text)


func place_for(item_id: String) -> LoadoutPlace:
	return LoadoutEdit.place_for(screen.profile, item_id, screen.catalog, screen.upgrades)

# --- LAUNCH ---


func _refresh_launch() -> void:
	var why: String = screen.why_not_launch()
	if why.is_empty():
		_launch.unblock()
	else:
		_launch.block(why)


## The red words over LAUNCH while the stash has no room for a full pod, and what
## is waiting for room.
func stash_tag() -> String:
	if screen.stash_warning().is_empty():
		return ""
	var waiting: int = screen.profile.claims.size()
	var words: String = "STASH " + stash.head_text()
	return words + (" +%d" % waiting if waiting > 0 else "")


func _draw() -> void:
	if screen == null:
		return
	SpacePicture.draw_sky(self, Vector2(_time * 4.0, 0.0))
	SpacePicture.draw_rift(self, RIFT_AT, 1.0, _time)
	draw_texture(ROOM, Vector2.ZERO)
	var cost: int = screen.loadout.cost()
	if cost > 0:
		var words: String = "-" + MothershipScreen.group(cost)
		var box := Rect2(0, SHIP.end.y - 26, Ink.bits_wide(words, false) + 16.0, 26)
		box.position.x = SHIP.end.x - box.size.x
		draw_rect(box, UiStyle.SHADOW)
		Ink.bits(self, words, box, false, UiStyle.BITS, Ink.CENTRE)
	if not stash_tag().is_empty():
		draw_rect(TAG, UiStyle.DANGER)
		Ink.say(self, stash_tag(), TAG, &"TitleS", Color.WHITE, Ink.CENTRE)


func launch() -> void:
	if _launch.disabled:
		screen.play(&"kit_deny")
		return
	screen.enter_cannon()


## Esc: puts down what is picked, then closes the column. False when there is
## nothing left to put down.
func step_back() -> bool:
	if side != Column.STASH:
		close_side()
	elif not stash.picked().is_empty():
		stash.clear_pick()
		screen.play(&"ui_select")
		refresh()
	else:
		return false
	return true


## Enter: the yellow button.
func confirm() -> void:
	launch()
