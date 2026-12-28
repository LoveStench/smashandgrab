class_name TestCannon
extends RefCounted
## Drives the launch cannon in flow tests (Stage 7a): quick numbers (no fade,
## a 0.05 s hold, no flash) and no mouse capture, then LAUNCH by Enter
## and a hold of the fire action over a hulk, as a player would.


static func quick(screen: MothershipScreen) -> void:
	screen.capture_cannon_mouse = false
	screen.cannon_def.open_seconds = 0.0
	screen.cannon_def.hold_seconds = 0.05
	screen.cannon_def.fire_flash_seconds = 0.0


## The LAUNCH BAY, Enter, aim at hulk `index` of the offer, hold fire until it goes.
static func fire(runner: GdUnitSceneRunner, screen: MothershipScreen, index: int = 1) -> void:
	quick(screen)
	screen.show_place(MothershipScreen.Place.LOAD_UP, false)
	runner.simulate_action_pressed("ui_accept")
	await _ticks(2)
	var cannon: CannonScreen = screen.cannon()
	if cannon == null:
		return
	cannon.aim.aim = cannon.aim.positions[index]
	runner.simulate_action_press("fire")
	for k: int in 120:
		await _frames(1)
		if not is_instance_valid(screen) or screen.cannon() == null or screen.cannon().is_firing():
			break
	runner.simulate_action_release("fire")
	await _frames(3)
	await _ticks(3)


static func _frames(count: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for i: int in count:
		await tree.process_frame


static func _ticks(count: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for i: int in count:
		await tree.physics_frame
