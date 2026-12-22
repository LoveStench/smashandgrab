class_name BenchPanel
extends VBoxContainer
## Mabel's BENCH on COMMS (Draft 51): learn the blueprints in the stash, and
## craft what the learned ones make, at the full recipe each time. Shut until
## the bench is bought.

signal said(news: String)

var screen: MothershipScreen


func show_bench(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	ScreenParts.clear(self)
	if not screen.upgrades.has("bench"):
		ScreenParts.label(self, "Buy the bench first (UPGRADES).", MothershipScreen.MUTE)
		return
	var to_learn: PackedStringArray = BenchRules.learnable(screen.profile, screen.catalog)
	ScreenParts.label(
		self,
		"LEARN · uses the blueprint up, and it never drops again",
		MothershipScreen.MUTE,
	)
	if to_learn.is_empty():
		ScreenParts.label(self, "No new blueprints in your stash", MothershipScreen.FAINT)
	for id: String in to_learn:
		var line: HBoxContainer = _row(id)
		ScreenParts.button(line, "LEARN", learn.bind(id)).custom_minimum_size = Vector2(80, 28)
	ScreenParts.label(self, "CRAFT", MothershipScreen.MUTE)
	var craftable: Array[ItemDef] = BenchRules.craftable(screen.profile, screen.catalog)
	if craftable.is_empty():
		ScreenParts.label(self, "Nothing learned yet", MothershipScreen.FAINT)
	for item: ItemDef in craftable:
		var line: HBoxContainer = _row(item.id, item.recipe)
		var make: Button = ScreenParts.button(line, "CRAFT", craft.bind(item.id))
		make.custom_minimum_size = Vector2(80, 28)
		make.disabled = not BenchRules.can_craft(screen.profile, item)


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
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	ScreenParts.label(words, screen.item_name(item_id), screen.rarity_color(item_id), 13)
	if not recipe.is_empty():
		var cost := HFlowContainer.new()
		cost.add_theme_constant_override("h_separation", 12)
		cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(cost)
		UpgradePanel.parts_labels(cost, recipe, screen)
	return line
