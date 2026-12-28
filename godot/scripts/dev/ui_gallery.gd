class_name UiGallery
extends Control
## Every part of the UI design system on one 960x540 page (docs/ui-style.md).
## Run `scenes/dev/ui_gallery.tscn` (F6) to see and try them. Not in the game.


func _ready() -> void:
	var back := ColorRect.new()
	back.color = UiStyle.HULL
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_signs()
	_buttons()
	_paper()
	_type()


func _signs() -> void:
	var pod: CompanySign = _sign("POD", Vector2(12, 12))
	UiMotion.slap(pod, pod.position)
	var names: Array[String] = ["HARDWARE", "HOME & GARDEN", "MEAT COUNTER", "TROLLEY RETURN"]
	var notes: Array[String] = ["Lee. knock first.", "guns", "the Doctor is IN", "mind the trolley"]
	for k: int in names.size():
		var at := Vector2(180 + (k % 2) * 384, 12 + int(k / 2.0) * 84)
		var made: CompanySign = _sign(names[k], at)
		made.aisle = k + 1
		made.accent = UiStyle.DEPARTMENTS.values()[k]
		_tape(notes[k], at + Vector2(110, 50), -2.0 if k % 2 == 0 else 2.0)


func _buttons() -> void:
	var primary := ActionButton.new()
	primary.text = "RECYCLE"
	_put(primary, Rect2(12, 196, 160, 48))
	var blocked := ActionButton.new()
	blocked.text = "LAUNCH"
	_put(blocked, Rect2(184, 196, 160, 64))
	blocked.block("Recycle 2 more")
	_button("CLEAR", &"", Rect2(356, 196, 120, 36))
	var down: Button = _button("PRESSED", &"PrimaryButton", Rect2(708, 234, 160, 40))
	down.toggle_mode = true
	down.button_pressed = true
	_button("DELETE", &"DangerButton", Rect2(488, 196, 120, 36))
	for k: int in 3:
		var tab: Button = _button(
			["LOAD UP", "CREW", "BENCH"][k],
			&"TabButton",
			Rect2(620 + k * 100, 196, 96, 32),
		)
		tab.toggle_mode = true
		tab.button_pressed = k == 0


func _paper() -> void:
	var ticket := ItemTicket.new()
	_put(ticket, Rect2(12, 280, 400, 92))
	var catalog: ItemCatalog = GameData.catalog()
	ticket.show_item(PodSlot.make(1, "gyro_core", 3), catalog, 90)
	var receipt := Receipt.new()
	_put(receipt, Rect2(716, 384, 232, 150))
	var rows: Array[PackedStringArray] = [
		PackedStringArray(["Parts x12", "24"]),
		PackedStringArray(["Weapons x1", "15"]),
	]
	receipt.print_sum(rows, "+39", SaleLines.FOOT)
	var rank := PriceBurst.new()
	rank.big = "RANK A"
	rank.small = "All loot x2"
	rank.points = 16
	_put(rank, Rect2(436, 272, 248, 108))
	UiMotion.stamp(rank)
	var plate := PanelContainer.new()
	_put(plate, Rect2(708, 280, 240, 92))
	var words := VBoxContainer.new()
	plate.add_child(words)
	_label("TAKE HOME", &"TitleS", words)
	_label("Pod 48. Stash 71 free.", &"MuteText", words)
	_label("2 too many", &"WarnText", words)


func _type() -> void:
	_at(_label("LAUNCH 1,240", &"TitleXL", self), Vector2(12, 390))
	_at(_label("Cluster mortar +18 damage", &"LargeText", self), Vector2(12, 446))
	var line: String = "One shell goes up. Seven come down. 34/60 slots. 0123456789"
	_at(_label(line, &"Label", self), Vector2(12, 486))
	var bar := LevelBar.new()
	bar.position = Vector2(12, 508)
	add_child(bar)
	bar.show_value(60)
	_at(_label("Lay down", &"AltarTitle", self), Vector2(480, 396))
	_tape("do not trust this scale", Vector2(490, 480), -2.0)


func _sign(title: String, at: Vector2) -> CompanySign:
	var made := CompanySign.new()
	made.title = title
	add_child(made)
	_at(made, at)
	return made


func _tape(words: String, at: Vector2, tilt: float) -> void:
	var made := TapeNote.new()
	made.words = words
	made.tilt = tilt
	add_child(made)
	_at(made, at)


func _button(words: String, kind: StringName, area: Rect2) -> Button:
	var made := Button.new()
	made.text = words
	made.theme_type_variation = kind
	made.focus_mode = Control.FOCUS_NONE
	_put(made, area)
	return made


func _label(words: String, kind: StringName, parent: Node) -> Label:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = kind
	parent.add_child(made)
	return made


func _put(node: Control, area: Rect2) -> void:
	add_child(node)
	node.position = area.position
	node.size = area.size


func _at(node: Control, at: Vector2) -> void:
	node.position = at
	node.size = node.get_combined_minimum_size()
