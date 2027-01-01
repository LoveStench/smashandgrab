class_name BenchRoom
extends Room
## The bench, in three pages (Drafts 70 and 88). CRAFT is this script: blueprints
## to learn first, then every recipe you know, bright when you have the parts. The
## panel shows the one picked, what it takes, and CRAFT or LEARN; before the bench
## is bought it sells the bench. TUNE is TunePage and FABRICATOR is RackPage, shut
## until its ritual level. Rules: BenchRules, ShipDeeds.

const BENCH: Texture2D = preload("res://assets/art/ui/bench.png")
## The plate a recipe hangs on, then a blueprint's sheet.
const PLATES: Texture2D = preload("res://assets/art/ui/bench_tiles.png")
const BENCH_NODE := "bench"
const CRAFT := "craft"
const TUNE := "tune"
const RACK := "rack"
const TABS: Array[String] = [CRAFT, TUNE, RACK]
const TAB_NAMES: Array[String] = ["CRAFT", "TUNE", "FABRICATOR"]
const TAB_BOXES: Array[Rect2] = [
	Rect2(24, 62, 84, 40),
	Rect2(112, 62, 76, 40),
	Rect2(192, 62, 148, 40),
]
const FILTERS: Array[String] = ["all", "ready", "weapon", "mod", "gear", "implant"]
const FILTER_ICONS: Array[String] = [
	"bench",
	"tick",
	"rifle",
	"quick_feed",
	"helmet_common",
	"heart_common",
]
const COLUMNS := 6
const GRID := Rect2(24, 114, 590, 336)
const TILE := Vector2(91, 76)
const STEP := Vector2(99, 84)
const PANEL := Rect2(638, 62, 298, 392)
const PAPER_FILL := Color("1d2f52")

var tab: String = CRAFT
var tune: TunePage
var rack: RackPage
var filter: String = "all"
var _tabs: Array[FaceButton] = []
var _shown: Array[ItemDef] = []
var _picked: String = ""
var _filters: Array[FaceButton] = []
var _tiles: Array[FaceButton] = []
var _scroll: ScrollContainer
var _grid: Control
var _go: Button
var _track: FaceButton


func build() -> void:
	for k: int in FILTERS.size():
		var box := Rect2(352 + 44 * k, 62, 40, 40)
		var does: Callable = set_filter.bind(FILTERS[k])
		_filters.append(FaceButton.make(self, box, does, _draw_filter.bind(k)))
	_scroll = ScrollContainer.new()
	_scroll.position = GRID.position - Vector2(4, 4)
	_scroll.size = GRID.size + Vector2(12, 8)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid = Control.new()
	_scroll.add_child(_grid)
	_go = yellow("CRAFT", Rect2(638, 466, 182, 56), act, 24)
	_track = track_button(Rect2(828, 466, 108, 56), _track_picked, _is_tracked)
	tune = TunePage.new()
	rack = RackPage.new()
	for page: Room in [tune, rack]:
		page.hide()
		add_child(page)
		page.setup(screen)
	# Last, so they lie over the pages.
	for k: int in TABS.size():
		var opens: Callable = open_tab.bind(TABS[k])
		_tabs.append(FaceButton.make(self, TAB_BOXES[k], opens, _draw_tab.bind(k)))


## Goes to a page of the bench. The fabricator says why while it is shut.
func open_tab(to: String) -> void:
	if to == RACK and not is_rack_open():
		screen.play(&"kit_deny")
		screen.say("Opens at ritual level %d" % screen.catalog.gear.fabricator_from_level)
		return
	screen.play(&"ui_select")
	tab = to
	if tab == RACK:
		rack.open()
	refresh()


## The page over the crafting one, or null.
func page() -> Room:
	match tab:
		TUNE:
			return tune
		RACK:
			return rack
	return null


## Which pictures the "i" shows (RoomList.HOW).
func how() -> String:
	return "bench" if page() == null else "bench_" + tab


func tab_button(id: String) -> Button:
	return _tabs[TABS.find(id)]


func is_modal_open() -> bool:
	return page() != null and page().is_modal_open()


func step_back() -> bool:
	return page() != null and page().step_back()


func is_open() -> bool:
	return BenchRules.is_open(screen.profile, screen.progression)


func is_rack_open() -> bool:
	return Fabricator.is_open(screen.profile, screen.catalog)


## Whether you have a piece of gear with lines, worn or not (the first run).
func has_lines() -> bool:
	return GearTune.owned(screen.profile, screen.catalog).any(
		func(piece: PodSlot) -> bool:
			return not piece.buffs.is_empty(),
	)


func shown() -> Array[ItemDef]:
	return _shown


func picked() -> ItemDef:
	return screen.catalog.item(_picked)


func tile(id: String) -> FaceButton:
	for k: int in _shown.size():
		if _shown[k].id == id:
			return _tiles[k]
	return null


func act_button() -> Button:
	return _go


func filter_button(id: String) -> Button:
	return _filters[FILTERS.find(id)]


func set_filter(to: String) -> void:
	filter = to
	_scroll.scroll_vertical = 0
	screen.play(&"ui_select")
	refresh()


## Shows `id` on the panel, whatever the page and the filter.
func pick(id: String) -> void:
	tab = CRAFT
	_picked = id
	if not _found().any(
		func(item: ItemDef) -> bool:
			return item.id == id,
	):
		filter = "all"
	refresh()


func _on_tile(k: int) -> void:
	_picked = _shown[k].id
	screen.play(&"ui_select")
	refresh()


func refresh() -> void:
	# A debug profile can shut the bench, or the fabricator, under an open page.
	if not is_open() or (tab == RACK and not is_rack_open()):
		tab = CRAFT
	tune.visible = tab == TUNE
	rack.visible = tab == RACK
	for button: FaceButton in _tabs:
		button.visible = is_open()
	for button: FaceButton in _filters:
		button.visible = tab == CRAFT
	_scroll.visible = tab == CRAFT
	if page() == null:
		_refresh_craft()
	else:
		_go.hide()
		_track.hide()
		page().refresh()
	redraw_faces()


func _refresh_craft() -> void:
	_shown = _found()
	if not _shown.has(picked()):
		_picked = _shown[0].id if not _shown.is_empty() else ""
	while _tiles.size() < _shown.size():
		var k: int = _tiles.size()
		var at := Vector2(4, 4) + STEP * Vector2(k % COLUMNS, k / COLUMNS)
		_tiles.append(FaceButton.make(_grid, Rect2(at, TILE), _on_tile.bind(k), _draw_tile.bind(k)))
	for k: int in _tiles.size():
		_tiles[k].visible = k < _shown.size()
		_tiles[k].queue_redraw()
	var rows: int = ceili(float(_shown.size()) / COLUMNS)
	_grid.custom_minimum_size = Vector2(GRID.size.x, STEP.y * rows)
	_refresh_buttons()


func _refresh_buttons() -> void:
	var item: ItemDef = picked()
	var plan: bool = item != null and item.kind == "blueprint"
	_go.visible = not is_open() or item != null
	_go.text = "CRAFT"
	if not is_open():
		_go.text = "BUY"
		_go.disabled = not _can_buy_bench()
	elif plan:
		_go.text = "LEARN"
		_go.disabled = false
	elif item != null:
		_go.disabled = not BenchRules.can_craft(screen.profile, item, screen.catalog)
	_track.visible = not is_open() or (item != null and not plan)


## Blueprints to learn, then the recipes the filter lets through: tracked first,
## then what can be made now, then the rarest.
func _found() -> Array[ItemDef]:
	var profile: Profile = screen.profile
	var plans: Array[ItemDef] = []
	if is_open():
		for id: String in BenchRules.learnable(profile, screen.catalog):
			var plan: ItemDef = screen.catalog.item(id)
			if _lets(screen.catalog.item(plan.unlocks)):
				plans.append(plan)
	var made: Array[ItemDef] = BenchRules.craftable(profile, screen.catalog).filter(_lets)
	made.sort_custom(
		func(a: ItemDef, b: ItemDef) -> bool:
			var first: int = _rank(a)
			var second: int = _rank(b)
			if first != second:
				return first > second
			return a.name < b.name if a.tier == b.tier else a.tier > b.tier,
	)
	return plans + made


func _rank(item: ItemDef) -> int:
	var rank: int = 2 if screen.profile.tracked.has(item.id) else 0
	return rank + (1 if BenchRules.can_craft(screen.profile, item, screen.catalog) else 0)


func _lets(item: ItemDef) -> bool:
	match filter:
		"all":
			return true
		"ready":
			return BenchRules.can_craft(screen.profile, item, screen.catalog)
	return item != null and ItemLook.category(item) == filter


## CRAFT, LEARN or, before there is a bench, BUY it.
func act() -> void:
	var item: ItemDef = picked()
	if not is_open():
		screen.deeds.buy_upgrade(_bench_node().id)
	elif item.kind == "blueprint":
		var made: String = item.unlocks
		if screen.deeds.learn(item.id):
			pick(made)
	else:
		screen.deeds.craft(item.id)


func confirm() -> void:
	if page() != null:
		page().confirm()
	elif _go.visible and not _go.disabled:
		act()


func _bench_node() -> UpgradeNode:
	for each: TreeDef in screen.progression.trees:
		for node: UpgradeNode in each.nodes:
			if node.effect == BENCH_NODE:
				return node
	return null


func _can_buy_bench() -> bool:
	var node: UpgradeNode = _bench_node()
	return screen.profile.bit_pool.bits >= node.bits and screen.profile.stash.has_all(node.parts)


func _wanted() -> String:
	return _picked if is_open() else _bench_node().id


func _is_tracked() -> bool:
	return screen.profile.tracked.has(_wanted())


func _track_picked() -> void:
	screen.deeds.track(_wanted())

# --- Drawing ---


func _draw_tab(it: FaceButton, k: int) -> void:
	var on: bool = tab == TABS[k]
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE
	it.draw_rect(it.area(), UiStyle.BONE if on else plain)
	var shut: bool = TABS[k] == RACK and not is_rack_open()
	var ink: Color = UiStyle.INK if on else UiStyle.MUTE if shut else UiStyle.PAPER
	var words := Rect2(Vector2.ZERO, it.size - Vector2(24 if shut else 0, 0))
	Ink.say(it, TAB_NAMES[k], words, &"TitleS", ink, Ink.CENTRE)
	if shut:
		Ink.icon(it, "lock", Vector2(it.size.x - 14.0, it.size.y * 0.5), 1.0)
	elif TABS[k] == RACK and not on and not Fabricator.missing(screen.profile).is_empty():
		it.draw_rect(Rect2(it.size.x - 12.0, 4, 8, 8), UiStyle.DANGER)


func _draw_filter(it: FaceButton, k: int) -> void:
	var on: bool = filter == FILTERS[k]
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE
	it.draw_rect(it.area(), UiStyle.SEAM if on else plain)
	Ink.icon(it, FILTER_ICONS[k], it.size * 0.5)
	if on:
		it.draw_rect(Rect2(0, it.size.y - 4, it.size.x, 4), UiStyle.BONE)


func _draw_tile(it: FaceButton, k: int) -> void:
	if k >= _shown.size():
		return
	var item: ItemDef = _shown[k]
	var on: bool = item.id == _picked
	var plan: bool = item.kind == "blueprint"
	var ready: bool = plan or BenchRules.can_craft(screen.profile, item, screen.catalog)
	var light: Color = Color(1.25, 1.25, 1.25) if on or it.is_hovered() else Color.WHITE
	var plate := Rect2(Vector2(TILE.x if plan else 0.0, 0), TILE)
	it.draw_texture_rect_region(PLATES, it.area(), plate, light)
	Ink.item(it, item, screen.catalog, TILE * 0.5, 3.0, 1.0 if ready and is_open() else 0.5)
	if screen.profile.tracked.has(item.id):
		Ink.corner(it, Vector2.ZERO)
	if plan:
		it.draw_rect(Rect2(TILE - Vector2(12, 12), Vector2(8, 8)), UiStyle.QUEST)
	elif ready and is_open():
		Ink.icon(it, "tick", TILE - Vector2(14, 13), 1.0)
	if on:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


func _draw() -> void:
	draw_texture(BENCH, Vector2.ZERO)
	if not is_open():
		_draw_shut()
	elif page() == null and picked() != null:
		_draw_picked()


## The bench itself, for sale.
func _draw_shut() -> void:
	var node: UpgradeNode = _bench_node()
	var well := Rect2(PANEL.position + Vector2(16, 16), Vector2(266, 104))
	draw_rect(well, UiStyle.SHADOW)
	Ink.icon(self, "bench", well.get_center(), 6.0)
	Ink.say(self, "Bench", Rect2(654, 194, 266, 28), &"LargeText")
	var bits: String = MothershipScreen.group(node.bits)
	var poor: bool = node.bits > screen.profile.bit_pool.bits
	var ink: Color = UiStyle.WARN_TEXT if poor else UiStyle.BITS
	Ink.bits(self, bits, Rect2(654, 226, 266, 28), true, ink)
	draw_parts(node.parts, 330.0)


func _draw_picked() -> void:
	var item: ItemDef = picked()
	var plan: bool = item.kind == "blueprint"
	var made: ItemDef = screen.catalog.item(item.unlocks) if plan else item
	var well := Rect2(PANEL.position + Vector2(16, 16), Vector2(266, 104))
	draw_rect(well, PAPER_FILL if plan else UiStyle.SHADOW)
	ItemCard.draw_picture(self, made, screen.catalog, well.get_center(), 4.0)
	var large: bool = Ink.wide(made.name, &"LargeText") <= 176.0
	var head := Rect2(654, 194, 266, 28)
	Ink.say(self, made.name, head, &"LargeText" if large else &"TitleS")
	var tint: Color = ItemCard.text_colour(made.tier)
	Ink.say(self, ItemStats.type_line(made), head, &"Label", tint, Ink.RIGHT)
	var y: float = 226.0
	y += Ink.wrap(self, made.flavour, Rect2(654, y, 266, 34), &"Label", UiStyle.TAPE)
	y = _draw_stats(made, y + 4.0)
	draw_parts(made.recipe, maxf(y + 34.0, 350.0))


## Bars, or what a mod does. Returns where they end.
func _draw_stats(item: ItemDef, y: float) -> float:
	var thing: PodSlot = PodSlot.make(0, item.id, 1)
	var worn: PodSlot = ItemStats.worn_for(screen.profile, item, screen.catalog)
	for row: ItemStats.Row in ItemStats.rows(thing, worn, screen.catalog):
		ItemCard.draw_row(self, row, Rect2(654, y, 266, 20))
		y += 20.0
	var line: String = ItemStats.line(thing, screen.catalog)
	if not line.is_empty():
		y += Ink.wrap(self, line, Rect2(654, y, 266, 40), &"Label", UiStyle.PAPER, Ink.LEFT, 3)
	var of_set: PackedStringArray = screen.catalog.gear.set_lines(item)
	if not of_set.is_empty():
		y += ItemCard.draw_set(self, of_set, Rect2(654, y + 2.0, 266, 20))
	return y
