extends SceneTree
# The large map: opened with its key, dragged, walked and zoomed, and without what has not been opened yet.

var ui: Node


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	ui = root.get_node("UI")
	game.new_game()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	for i in 20:
		await process_frame
	var player: Node3D = current_scene.get_node("Player")

	_key(KEY_M)
	await _wait()
	var map: Control = ui.bag_body.get_child(0)
	var opens: bool = paused and ui.in_menu and map.size.x > 900.0 and map.spot(player.global_position).distance_to(map.size / 2.0) < 1.0
	var inside := Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(ui.bag.get_global_rect())

	# The wheel brings closer what is under the pointer, which stays there.
	var under := Vector2(200, 150)
	var place: Vector2 = map.centre + (under - map.size / 2.0) / map.zoom
	var before: float = map.zoom
	_mouse(map, under, MOUSE_BUTTON_WHEEL_UP)
	await _wait()
	var zooms: bool = map.zoom > before * 1.1 and map._at(place).distance_to(under) < 1.0
	before = map.zoom
	await _hold("camera_left")
	zooms = zooms and map.zoom < before
	for i in 40:
		_mouse(map, map.size / 2.0, MOUSE_BUTTON_WHEEL_DOWN)
	await _wait()
	zooms = zooms and map.zoom == map.FARTHEST

	# The land follows the hand, and the keys walk over it while the player stays.
	map.zoom = 3.0
	var centre: Vector2 = map.centre
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.relative = Vector2(60, -30)
	motion.position = map.global_position + map.size / 2.0
	root.push_input(motion, true)
	await _wait()
	var drags: bool = map.centre.distance_to(centre + Vector2(-20, 10)) < 0.1
	centre = map.centre
	var stood := player.position
	await _hold("move_right")
	var walks: bool = map.centre.x > centre.x + 1.0 and player.position == stood

	# Nothing beyond the gorge until it is open.
	map.centre = Vector2(0, -5000)
	await _wait()
	var hides: bool = map.centre.y == map.GATE
	game.gorge_open = true
	map.centre = Vector2(0, -5000)
	await _wait()
	hides = hides and map.centre.y == map.LAND.position.y

	_key(KEY_M)
	await _wait()
	var closes: bool = not paused and not ui.in_menu and not ui.menu.visible

	var checks := { opens = opens, inside = inside, zooms = zooms, drags = drags, walks = walks, hides = hides, closes = closes }
	print(checks)
	quit(1 if false in checks.values() else 0)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)


func _mouse(map: Control, at: Vector2, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = map.global_position + at
	root.push_input(event, true)


func _hold(action: String) -> void:
	Input.action_press(action)
	for i in 20:
		await process_frame
	Input.action_release(action)


func _wait() -> void:
	for i in 4:
		await process_frame
