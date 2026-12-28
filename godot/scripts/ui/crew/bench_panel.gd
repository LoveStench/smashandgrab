class_name BenchPanel
extends VBoxContainer
## Mabel's BENCH on CREW (Drafts 51 and 67): learn the blueprints in the stash,
## and make what the known ones make, at the full recipe each time. It opens on
## what is READY; what you track is always in that list. Shut until the bench is
## bought.

const FILTERS: Array[String] = ["READY", "ALL", "GUNS", "MODS", "GEAR"]
const CARD := Vector2(338, 66)

var crew: Crew
var filter: String = "READY"


func show_bench(owner_crew: Crew) -> void:
	crew = owner_crew
	ScreenParts.clear(self)
	var screen: MothershipScreen = crew.screen
	if not screen.upgrades.has("bench"):
		ScreenParts.label(self, "Buy the bench first: it is under WORK.", UiStyle.MUTE)
		return
	for id: String in BenchRules.learnable(screen.profile, screen.catalog):
		_learn_row(id)
	_add_filters()
	var shown: Array[ItemDef] = _shown(BenchRules.craftable(screen.profile, screen.catalog))
	if shown.is_empty():
		var why: String = "Nothing here yet."
		if filter == "READY":
			why = "You have the parts for nothing. ALL shows every recipe you know."
		ScreenParts.label(self, why, UiStyle.MUTE)
	var grid := GridContainer.new()
	grid.columns = 2
	add_child(grid)
	for item: ItemDef in shown:
		_card(grid, item)


func set_filter(to: String) -> void:
	filter = to
	crew.screen.play(&"ui_select")
	show_bench(crew)


func _add_filters() -> void:
	var line: HBoxContainer = ScreenParts.row(self, 6)
	for choice: String in FILTERS:
		var button: Button = ScreenParts.button(line, choice, set_filter.bind(choice), &"TabButton")
		button.name = choice.capitalize()
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(70, 24)
		button.set_pressed_no_signal(choice == filter)


## What the filter lets through, best rarity first and what you track before all.
func _shown(all: Array[ItemDef]) -> Array[ItemDef]:
	var screen: MothershipScreen = crew.screen
	var found: Array[ItemDef] = all.filter(
		func(item: ItemDef) -> bool:
			match filter:
				"GUNS":
					return item.kind == "weapon"
				"MODS":
					return item.kind == "mod"
				"GEAR":
					return item.kind == "gear"
				"READY":
					return (
						screen.profile.tracked == item.id
						or BenchRules.can_craft(screen.profile, item, screen.catalog)
					)
			return true,
	)
	found.sort_custom(
		func(a: ItemDef, b: ItemDef) -> bool:
			if (a.id == screen.profile.tracked) != (b.id == screen.profile.tracked):
				return a.id == screen.profile.tracked
			return a.name < b.name if a.tier == b.tier else a.tier > b.tier,
	)
	return found


func _learn_row(id: String) -> void:
	var item: ItemDef = crew.screen.catalog.item(id)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", ScreenParts.strip_box(Rarity.color(item.tier)))
	add_child(plate)
	var line: HBoxContainer = ScreenParts.row(plate)
	add_picture(line, item, crew.screen.catalog)
	ScreenParts.label(line, item.name)
	var words: Label = ScreenParts.label(line, "learn it and it never drops again", UiStyle.MUTE)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var learn: Button = ScreenParts.button(line, "LEARN", crew.learn.bind(id), &"PrimarySmall")
	learn.name = "Learn"
	learn.custom_minimum_size = Vector2(90, 28)


func _card(grid: GridContainer, item: ItemDef) -> void:
	var screen: MothershipScreen = crew.screen
	var plate := PanelContainer.new()
	plate.custom_minimum_size = CARD
	plate.name = item.id
	plate.add_theme_stylebox_override("panel", ScreenParts.strip_box(Rarity.color(item.tier)))
	grid.add_child(plate)
	var line: HBoxContainer = ScreenParts.row(plate, 6)
	add_picture(line, item, screen.catalog, 44.0)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var title: Label = ScreenParts.styled(words, item.name.to_upper(), &"TitleS")
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = effect_text(item, screen.catalog)
	UpgradePanel.parts_labels(words, item.recipe, screen)
	if BenchRules.can_craft(screen.profile, item, screen.catalog):
		var make: Button = ScreenParts.button(line, "CRAFT", crew.craft.bind(item.id))
		make.name = "Craft"
		make.theme_type_variation = &"PrimarySmall"
		make.custom_minimum_size = Vector2(84, 34)
		make.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return
	_missing(line, item)


## TRACK, and BUY over it when the only part short is for sale and affordable.
func _missing(line: HBoxContainer, item: ItemDef) -> void:
	var screen: MothershipScreen = crew.screen
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(side)
	var short: Dictionary[String, int] = Tracking \
			.about(item.id, screen.profile, screen.catalog, screen.progression) \
			.missing(screen.profile.stash)
	if short.size() == 1:
		var part: String = short.keys()[0]
		var price: int = screen.deeds.price_of(part)
		var sold: bool = not screen.deeds.seller_of(part).is_empty()
		if sold and price <= screen.profile.bit_pool.bits:
			var buy: Button = ScreenParts.button(side, "BUY %d" % price, crew.buy_part.bind(part))
			buy.name = "BuyPart"
			buy.tooltip_text = "One %s" % screen.catalog.item(part).name.to_lower()
			buy.custom_minimum_size = Vector2(90, 26)
	var track: Button = UpgradePanel.track_button(side, screen, item.id)
	track.custom_minimum_size = Vector2(90, 24)


## What a piece of gear or a mod does; "" for anything else.
static func effect_text(item: ItemDef, catalog: ItemCatalog) -> String:
	if item.kind == "gear":
		return "%s, %d random buffs" % [
			GearRules.stat_text(item.stat, item.amount),
			catalog.gear.buff_count,
		]
	var mod: ModDef = catalog.mod(item.id)
	return "%s. %s" % [mod.text, ModText.where(mod, catalog)] if mod != null else ""


## What the item (or what its blueprint makes) looks like.
static func add_picture(
	line: Container,
	item: ItemDef,
	catalog: ItemCatalog,
	width: float = GunLooks.SIZE.x,
) -> void:
	var made: ItemDef = catalog.item(item.unlocks) if item.kind == "blueprint" else item
	var picture := TextureRect.new()
	picture.texture = GunLooks.picture(made)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(width, 32)
	line.add_child(picture)
