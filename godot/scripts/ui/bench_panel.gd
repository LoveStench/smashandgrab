class_name BenchPanel
extends VBoxContainer
## Mabel's BENCH on COMMS (Draft 51): learn the blueprints in the stash, and
## craft what the learned ones make, at the full recipe each time. Shut until
## the bench is bought.

## What the CRAFT list can be narrowed to.
const FILTERS: Array[String] = ["ALL", "GUNS", "MODS", "GEAR", "READY"]

signal said(news: String)

var screen: MothershipScreen
var filter: String = "ALL"


func show_bench(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	ScreenParts.clear(self)
	if not screen.upgrades.has("bench"):
		ScreenParts.label(self, "Buy the bench first (UPGRADES).", UiStyle.MUTE)
		return
	var to_learn: PackedStringArray = BenchRules.learnable(screen.profile, screen.catalog)
	var learn_head: HBoxContainer = ScreenParts.row(self)
	ScreenParts.styled(learn_head, "LEARN", &"TitleS")
	ScreenParts.label(learn_head, "uses the blueprint up, and it never drops again", UiStyle.MUTE)
	if to_learn.is_empty():
		ScreenParts.label(self, "No new blueprints in your stash", UiStyle.MUTE)
	for id: String in to_learn:
		var line: HBoxContainer = _row(id)
		ScreenParts.button(line, "LEARN", learn.bind(id)).custom_minimum_size = Vector2(90, 34)
	ScreenParts.styled(self, "CRAFT", &"TitleS")
	var craftable: Array[ItemDef] = _shown(BenchRules.craftable(screen.profile, screen.catalog))
	_add_filters()
	if craftable.is_empty():
		var why: String = "No recipes yet" if filter == "ALL" else "Nothing here"
		ScreenParts.label(self, why, UiStyle.MUTE)
	for item: ItemDef in craftable:
		var line: HBoxContainer = _row(item.id, item.recipe)
		var make: Button = ScreenParts.button(line, "CRAFT", craft.bind(item.id))
		make.custom_minimum_size = Vector2(90, 34)
		make.disabled = not BenchRules.can_craft(screen.profile, item, screen.catalog)


func set_filter(to: String) -> void:
	filter = to
	screen.play(&"ui_select")
	show_bench(screen)


func _add_filters() -> void:
	var line: HBoxContainer = ScreenParts.row(self, 4)
	for choice: String in FILTERS:
		var button: Button = ScreenParts.button(line, choice, set_filter.bind(choice), &"TabButton")
		button.toggle_mode = true
		button.set_pressed_no_signal(choice == filter)


## The craftables the filter lets through, best rarity first.
func _shown(all: Array[ItemDef]) -> Array[ItemDef]:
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
					return BenchRules.can_craft(screen.profile, item, screen.catalog)
			return true,
	)
	found.sort_custom(
		func(a: ItemDef, b: ItemDef) -> bool:
			return a.name < b.name if a.tier == b.tier else a.tier > b.tier,
	)
	return found


func learn(blueprint_id: String) -> void:
	if not BenchRules.learn(screen.profile, blueprint_id, screen.catalog):
		screen.play(&"kit_deny")
		return
	screen.play(&"blueprint_learn")
	said.emit("Learned: %s." % screen.item_name(blueprint_id))
	screen.changed(true)


func craft(item_id: String) -> void:
	var waiting: int = screen.profile.claims.size()
	if not BenchRules.craft(screen.profile, screen.catalog.item(item_id), screen.catalog):
		screen.play(&"kit_deny")
		return
	screen.play(&"craft_done")
	var where: String = "in the claim queue" if screen.profile.claims.size() > waiting else "in your stash"
	said.emit("Crafted: %s (%s)." % [screen.item_name(item_id), where])
	screen.changed(true)


func _row(item_id: String, recipe: Dictionary = { }) -> HBoxContainer:
	var line: HBoxContainer = ScreenParts.row(self)
	add_picture(line, screen.catalog.item(item_id), screen.catalog)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var item: ItemDef = screen.catalog.item(item_id)
	var named: HBoxContainer = ScreenParts.row(words)
	ScreenParts.label(named, screen.item_name(item_id))
	ScreenParts.chip(named, item.rarity.to_upper(), Rarity.color(item.tier))
	var does: String = effect_text(item, screen.catalog)
	if not does.is_empty():
		ScreenParts.label(words, does, UiStyle.MUTE, true)
	if not recipe.is_empty():
		var cost := HFlowContainer.new()
		cost.add_theme_constant_override("h_separation", 12)
		cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(cost)
		UpgradePanel.parts_labels(cost, recipe, screen)
	return line


## What a piece of gear or a mod does; "" for anything else.
static func effect_text(item: ItemDef, catalog: ItemCatalog) -> String:
	if item.kind == "gear":
		return "%s  ·  %d random buffs" % [
			GearRules.stat_text(item.stat, item.amount),
			catalog.gear.buff_count,
		]
	var mod: ModDef = catalog.mod(item.id)
	return "%s  ·  %s" % [mod.text, ModText.where(mod, catalog)] if mod != null else ""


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
