class_name ShopRoom
extends Room
## The one shop (Drafts 70 and 84): you look into the machine, and what it sells
## stands on its shelves with the price on the shelf's edge. Two tabs. BUY: what is new this half hour, the bar
## until it changes, and the basic parts that never sell out (hold to keep buying);
## a click buys. Behind it are still the four shelves of ShopDef; one not open yet
## has its shutter down. SELL: your stash (SellSide), and your spares with one button.

enum Tab {
	BUY,
	SELL,
}

const MACHINE: Texture2D = preload("res://assets/art/ui/shop.png")
## The same machine with every shutter down.
const SHUTTERS: Texture2D = preload("res://assets/art/ui/shop_shut.png")
const COLUMNS := 6
## A place on a shelf, down to the shelf's edge.
const TILE := Vector2(108, 122)
const STEP := 111.0
const LEFT := 21.0
## Where things stand, from the top shelf down: two of lots, then the basics.
const SHELVES: Array[float] = [222.0, 343.0, 494.0]
const STAND := 96.0
const PRICE := Rect2(18, 103, 72, 18)
const GOODS := 4.0
const LIFT := 4.0
const TABS: Array[Rect2] = [Rect2(16, 54, 110, 34), Rect2(130, 54, 110, 34)]
const STASH_BAR := Rect2(284, 68, 320, 12)
const STASH_TEXT := Rect2(614, 60, 74, 28)
## The machine's own display: how long until it is filled again.
const TIMER := Rect2(746, 470, 176, 32)
const CARD_BUY := Vector2(718, 104)
const CARD_SELL := Vector2(712, 62)
const SPARES := Rect2(24, 474, 664, 48)
const MOST_SPARES := 9


## One tile: a lot of a shelf, or a basic part when `index` is below 0.
class Tile:
	extends RefCounted
	var npc: String = ""
	var index: int = -1
	var item: ItemDef
	var is_shut: bool = false


var side: Tab = Tab.BUY
var _tabs: Array[FaceButton] = []
var _selling: SellSide
var _tiles: Array[Tile] = []
var _buttons: Array[FaceButton] = []
var _basics: int = 0
var _card: ItemCard
var _sell: FaceButton
var _sale: SaleBox
var _short: Dictionary[String, int] = { }
var _repeat := HoldRepeat.new()
var _held: int = -1
var _second: int = -1
var _left: int = 0


func build() -> void:
	for k: int in TABS.size():
		_tabs.append(FaceButton.make(self, TABS[k], show_side.bind(k), _draw_tab.bind(k)))
	_selling = SellSide.new()
	add_child(_selling)
	_selling.setup(self)
	_make_tiles()
	_make_sale()


func _make_tiles() -> void:
	_tiles = _shelf()
	for k: int in _tiles.size():
		var made: FaceButton = FaceButton.make(self, _box_of(k), Callable(), _draw_tile.bind(k))
		made.mouse_entered.connect(_point.bind(k))
		made.mouse_exited.connect(_point.bind(-1))
		if _tiles[k].index < 0:
			made.button_down.connect(_hold.bind(k))
			made.button_up.connect(_let_go)
		else:
			made.pressed.connect(buy.bind(k))
		_buttons.append(made)


func _make_sale() -> void:
	_sell = FaceButton.make(self, Rect2(500, 483, 180, 34), ask_spares, _draw_sell)
	_card = ItemCard.new()
	add_child(_card)
	_sale = SaleBox.new()
	add_child(_sale)
	_sale.confirmed.connect(sell_spares)
	_sale.refused.connect(_close_sale)


## Every lot of every keeper, then each basic part once.
func _shelf() -> Array[Tile]:
	var found: Array[Tile] = []
	var basics: Array[Tile] = []
	var seen := PackedStringArray()
	for keeper: ShopKeeper in screen.shop_def.shops:
		for k: int in ShopStock.LOTS:
			found.append(_tile(keeper.npc, k))
		if keeper.quests_to_open > 0:
			continue
		for id: String in keeper.basics:
			if not seen.has(id):
				seen.append(id)
				var made: Tile = _tile(keeper.npc, -1)
				made.item = screen.catalog.item(id)
				basics.append(made)
	basics.sort_custom(
		func(a: Tile, b: Tile) -> bool:
			return a.item.tier < b.item.tier,
	)
	_basics = found.size()
	return found + basics


static func _tile(npc: String, index: int) -> Tile:
	var made := Tile.new()
	made.npc = npc
	made.index = index
	return made


func _box_of(k: int) -> Rect2:
	var basic: bool = k >= _basics
	var at: int = k - _basics if basic else k
	var shelf: int = SHELVES.size() - 1 if basic else at / COLUMNS
	return Rect2(Vector2(LEFT + STEP * (at % COLUMNS), SHELVES[shelf] - STAND), TILE)


func show_side(to: Tab) -> void:
	side = to
	_let_go()
	_card.show_item(null, screen.catalog)
	screen.play(&"ui_select")
	refresh()


func tab(which: Tab) -> FaceButton:
	return _tabs[which]


func selling() -> SellSide:
	return _selling


func tiles() -> Array[Tile]:
	return _tiles


func lot_button(npc: String, index: int) -> FaceButton:
	for k: int in _basics:
		if _tiles[k].npc == npc and _tiles[k].index == index:
			return _buttons[k]
	return null


func basic_button(id: String) -> FaceButton:
	for k: int in range(_basics, _tiles.size()):
		if _tiles[k].item.id == id:
			return _buttons[k]
	return null


## SELL SPARES.
func sell_button() -> Button:
	return _sell


func card() -> ItemCard:
	return _card


func sale() -> SaleBox:
	return _sale


func seconds_left() -> int:
	return _left


func refresh() -> void:
	for k: int in _basics:
		var tile: Tile = _tiles[k]
		var keeper: ShopKeeper = screen.shop_def.shop_of(tile.npc)
		tile.is_shut = not ShopRules.is_open(screen.profile, keeper, screen.progression)
		tile.item = ShopRules.lot(screen.profile, tile.npc, tile.index, screen.catalog)
		_buttons[k].disabled = tile.is_shut or tile.item == null
	_short = screen.deeds.tracked().short_of(screen.profile.stash)
	for button: FaceButton in _buttons:
		button.visible = side == Tab.BUY
	_selling.visible = side == Tab.SELL
	if side == Tab.SELL:
		_selling.refresh()
	_card.position = CARD_SELL if side == Tab.SELL else CARD_BUY
	_sell.visible = side == Tab.SELL and screen.deeds.spares_worth() > 0
	redraw_faces()


func _point(k: int) -> void:
	var item: ItemDef = _tiles[k].item if k >= 0 and not _tiles[k].is_shut else null
	show_card(PodSlot.make(0, item.id, 1) if item != null else null)


## The ticket of `thing`, or none, marked against what it would replace.
func show_card(thing: PodSlot) -> void:
	var worn: PodSlot = null
	if thing != null:
		var item: ItemDef = screen.catalog.item(thing.item_id)
		worn = ItemStats.worn_for(screen.profile, item, screen.catalog)
	_card.show_item(thing, screen.catalog, worn)


func buy(k: int) -> bool:
	var tile: Tile = _tiles[k]
	if tile.index < 0:
		return screen.deeds.buy_basic(tile.npc, tile.item.id)
	var done: bool = screen.deeds.buy_lot(tile.npc, tile.index)
	if done:
		_point(-1)
	return done

# --- Hold to keep buying a basic part ---


func _hold(k: int) -> void:
	_held = k
	_repeat = HoldRepeat.new()
	_step_hold(0.0)


func _let_go() -> void:
	_held = -1


func _step_hold(delta: float) -> void:
	var def: ShopDef = screen.shop_def
	if not _repeat.step(true, delta, def.repeat_delay, def.repeat_interval):
		return
	if not buy(_held):
		_let_go()


func _process(delta: float) -> void:
	if screen == null or not is_visible_in_tree():
		_let_go()
		return
	if _held >= 0:
		_step_hold(delta)
	_tick()


## Once a second: the bar; new stock comes in by itself while you look.
func _tick() -> void:
	var now: int = screen.now()
	if now == _second:
		return
	_second = now
	_left = ShopRules.seconds_left(screen.profile, screen.shop_def, now)
	queue_redraw()
	if _left <= 0:
		screen.play(&"shop_restock")
		screen.changed(false)
		_left = ShopRules.seconds_left(screen.profile, screen.shop_def, now)

# --- Spares ---


func ask_spares() -> void:
	screen.play(&"ui_select")
	var worth: String = "+%s" % MothershipScreen.group(screen.deeds.spares_worth())
	_sale.ask(screen.deeds.spare_rows(), worth)


func _close_sale() -> void:
	screen.play(&"ui_select")
	_sale.hide()


func sell_spares() -> void:
	_sale.hide()
	screen.deeds.sell_spares()


func is_modal_open() -> bool:
	return _sale.visible


func step_back() -> bool:
	if _sale.visible:
		_close_sale()
	elif side == Tab.SELL and not _selling.picked().is_empty():
		_selling.clear_pick()
		screen.play(&"ui_select")
	else:
		return false
	return true


func confirm() -> void:
	if _sale.visible:
		sell_spares()
	elif side == Tab.SELL and not _selling.picked().is_empty():
		_selling.sell()

# --- Drawing ---


func _draw() -> void:
	draw_rect(Rect2(0, TOP, 960, 494), UiStyle.HULL)
	if side == Tab.SELL:
		_draw_stash_bar()
		_draw_spares()
		return
	draw_texture(MACHINE, Vector2.ZERO)
	var share: float = float(_left) / screen.shop_def.window_seconds
	var clock := Rect2(TIMER.end.x - 60, TIMER.position.y, 60, TIMER.size.y)
	var rail := Rect2(TIMER.position + Vector2(0, 12), Vector2(TIMER.size.x - 70, 8))
	Ink.bar(self, rail, share, UiStyle.BRAND)
	var words: String = HulkReadout.clock(_left)
	Ink.say(self, words, clock, &"LargeText", UiStyle.PAPER, Ink.RIGHT)


func _draw_stash_bar() -> void:
	var stash: Stash = screen.profile.stash
	var over: bool = not screen.stash_warning().is_empty()
	var fill: Color = UiStyle.DANGER if over else UiStyle.PAPER
	Ink.bar(self, STASH_BAR, float(stash.used()) / stash.capacity, fill)
	var words: String = "%d/%d" % [stash.used(), stash.capacity]
	Ink.say(self, words, STASH_TEXT, &"LargeText", UiStyle.PAPER, Ink.RIGHT)


func _draw_tab(it: FaceButton, k: int) -> void:
	var on: bool = k == side
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE
	it.draw_rect(it.area(), UiStyle.BRAND if on else plain)
	var ink: Color = UiStyle.INK if on else UiStyle.PAPER
	Ink.say(it, "BUY" if k == Tab.BUY else "SELL", it.area(), &"TitleS", ink, Ink.CENTRE)


func _draw_spares() -> void:
	draw_rect(SPARES, UiStyle.WELL)
	var spare: Dictionary[String, int] = screen.deeds.spares()
	var x: float = SPARES.position.x + 24.0
	for id: String in spare.keys().slice(0, MOST_SPARES):
		var at := Vector2(x, SPARES.get_center().y)
		Ink.item(self, screen.catalog.item(id), screen.catalog, at)
		draw_count(self, spare[id], at + Vector2(20, 22))
		x += 48.0


## A small number on a dark tab, its bottom right corner at `end`.
static func draw_count(on: CanvasItem, count: int, end: Vector2) -> void:
	if count < 2:
		return
	var wide: float = Ink.wide(str(count)) + 4.0
	var tab := Rect2(end - Vector2(wide, 14), Vector2(wide, 14))
	on.draw_rect(tab, UiStyle.SHADOW)
	Ink.say(on, str(count), tab, &"Label", UiStyle.PAPER, Ink.CENTRE)


func _draw_sell(it: FaceButton) -> void:
	it.draw_rect(it.area(), UiStyle.SHADOW)
	var face := Rect2(Vector2.ZERO, it.size - Vector2(0, 4))
	it.draw_rect(face, UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON)
	Ink.say(it, "SELL SPARES", Rect2(12, 0, 110, face.size.y), &"TitleS")
	var worth: String = MothershipScreen.group(screen.deeds.spares_worth())
	Ink.bits(it, worth, face.grow_side(SIDE_RIGHT, -12), false, UiStyle.BITS, Ink.RIGHT)


## What is on sale stands on the shelf; a shelf not open yet has its shutter down,
## and one that is sold out is bare.
func _draw_tile(it: FaceButton, k: int) -> void:
	var tile: Tile = _tiles[k]
	if tile.is_shut:
		it.draw_texture_rect_region(SHUTTERS, it.area(), Rect2(it.position, it.size))
		Ink.icon(it, "lock", Vector2(TILE.x * 0.5, 46), 2.0)
		return
	if tile.item == null:
		return
	var tint: Color = Rarity.color(tile.item.tier)
	if tile.item.tier >= Rarity.EPIC:
		it.draw_rect(Rect2(14, 4, TILE.x - 28, STAND - 4), Color(tint, 0.22))
	var up: float = LIFT if it.is_hovered() else 0.0
	it.draw_rect(Rect2(26, STAND, 56, 4), Color(UiStyle.SHADOW, 0.5))
	_draw_goods(it, tile.item, Vector2(TILE.x * 0.5, STAND - 28.0 - up))
	_draw_price(it, tile.item, tint)
	if _short.has(tile.item.id):
		Ink.corner(it, Vector2(3, 0))
	if it.is_hovered():
		Ink.edge(it, it.area(), UiStyle.BRAND, 3.0)


## The thing itself; a blueprint is a sheet with what it teaches on it.
func _draw_goods(it: FaceButton, item: ItemDef, at: Vector2) -> void:
	Ink.icon(it, item.icon, at, GOODS)
	if item.kind == "blueprint":
		Ink.loot(it, ItemLook.icon_frame(item, screen.catalog), at, 2.0)


## A paper tag on the shelf's edge: how rare, and what it costs.
func _draw_price(it: FaceButton, item: ItemDef, tint: Color) -> void:
	var price: int = ShopRules.price(screen.shop_def, item)
	var poor: bool = price > screen.profile.bit_pool.bits
	it.draw_rect(PRICE, UiStyle.PAPER)
	it.draw_rect(Rect2(PRICE.position, Vector2(8, PRICE.size.y)), tint.darkened(0.1))
	var words := Rect2(PRICE.position, PRICE.size - Vector2(5, 0))
	var ink: Color = UiStyle.PAPER_WARN if poor else UiStyle.INK
	Ink.say(it, MothershipScreen.group(price), words, &"Label", ink, Ink.RIGHT)
