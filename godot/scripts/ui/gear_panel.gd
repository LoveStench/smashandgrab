class_name GearPanel
extends VBoxContainer
## The gear worn, on the LOADOUT tab (Draft 53): a row for helmet, armour,
## gauntlets and boots and a row of implant sockets. Click a place to choose
## what goes in it; hovering one says what it does. Sockets the Doctor has not
## opened yet are shut. With the freebie kit your gear stays home.

signal place_pressed(place: int)

const COLUMNS := 4
const CELL := Vector2(88, 44)
const ICON := 32.0
const SHUT := "SHUT"

var screen: MothershipScreen
var _cells: Array[Button] = []
var _icons: Array[TextureRect] = []
var _info: Label


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	add_theme_constant_override("separation", 4)
	ScreenParts.label(self, "GEAR  ·  lost on death", MothershipScreen.MUTE)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	add_child(grid)
	for place: int in GearRules.WORN_SLOTS:
		_add_cell(grid, place)
	_info = ScreenParts.label(self, "", MothershipScreen.FAINT, 12, true)
	_info.custom_minimum_size.y = 34.0


## Implant sockets open: the rules' plus the Doctor's.
func open_places() -> int:
	var sockets: int = screen.catalog.gear.implant_slots + screen.upgrades.count("implant_slots")
	return GearRules.PIECES.size() + mini(sockets, GearRules.MAX_IMPLANTS)


func cell(place: int) -> Button:
	return _cells[place]


func info_text() -> String:
	return _info.text


func refresh() -> void:
	for place: int in _cells.size():
		_refresh_cell(place)
	_say_default()


func describe(place: int) -> void:
	var piece: PodSlot = screen.profile.gear[place]
	if place >= open_places():
		_info.text = "%s: the Doctor can open this socket" % GearRules.place_name(place)
	elif piece == null:
		_info.text = "%s: nothing worn. Click to choose" % GearRules.place_name(place)
	else:
		_info.text = "%s: %s" % [
			screen.item_name(piece.item_id),
			GearText.plain(piece, screen.catalog),
		]


func _say_default() -> void:
	var worn: int = Wardrobe.worn_count(screen.profile.gear)
	if screen.loadout.freebie and worn > 0:
		_info.text = "The freebie kit takes no gear: yours stays home, safe"
	elif worn == 0:
		_info.text = "Nothing worn. Click a slot to put gear on"
	else:
		_info.text = "%d worn. Hover one to see what it does" % worn


func _add_cell(grid: GridContainer, place: int) -> void:
	var button := Button.new()
	button.custom_minimum_size = CELL
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 10)
	button.pressed.connect(place_pressed.emit.bind(place))
	button.mouse_entered.connect(describe.bind(place))
	button.mouse_exited.connect(_say_default)
	grid.add_child(button)
	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(ICON, ICON)
	icon.position = (CELL - icon.size) * 0.5
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	_cells.append(button)
	_icons.append(icon)


func _refresh_cell(place: int) -> void:
	var button: Button = _cells[place]
	var piece: PodSlot = screen.profile.gear[place]
	var shut: bool = place >= open_places()
	button.disabled = shut
	var kind: String = GearRules.place_name(place).get_slice(" ", 0)
	button.text = "" if piece != null else (SHUT if shut else kind)
	var item: ItemDef = screen.catalog.item(piece.item_id) if piece != null else null
	_icons[place].texture = GunLooks.picture(item)
	_icons[place].modulate.a = 0.35 if screen.loadout.freebie else 1.0
	var edge: Color = Rarity.color(item.tier) if item != null else MothershipScreen.FAINT
	LoadoutTab.set_edge(button, edge if not screen.loadout.freebie else MothershipScreen.FAINT)
