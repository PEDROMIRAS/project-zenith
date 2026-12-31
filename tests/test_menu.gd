extends SceneTree

var ui: Node


func _initialize() -> void:
	await process_frame
	ui = root.get_node("UI")
	var game := root.get_node("Game")
	change_scene_to_file("res://main.tscn")
	await scene_changed

	# Each page replaces the one before, with nothing left of the button that opened it.
	ui.pause_menu()
	await _press(ui.menu_box, "Ajustes")
	var replaced := _texts(ui.menu_box).has("Atrás") and not _texts(ui.menu_box).has("Ajustes")
	var inverted: bool = game.invert_y
	await _press(ui.menu_box, "Invertir")
	var label: String = "sí" if game.invert_y else "no"
	var toggles: bool = game.invert_y != inverted and _texts(ui.menu_box).any(func(text: String) -> bool: return text.ends_with(": " + label))
	# Back as it was: leaving the page saves the settings.
	game.invert_y = inverted
	await _press(ui.menu_box, "Atrás")
	var returned := _texts(ui.menu_box).has("Continuar") and not _texts(ui.menu_box).has("Atrás")
	await _press(ui.menu_box, "Continuar")
	var resumed: bool = not paused and not ui.in_menu

	# The same for the choices of a conversation that follows another.
	var answers := []
	_ask(answers)
	await _press(ui.options, "uno")
	var asked_again := _texts(ui.options) == ["tres", "cuatro"]
	await _press(ui.options, "cuatro")
	var answered := answers == [0, 1]

	# A blocked option can be pointed at, but the key does not take it.
	answers.clear()
	_ask_blocked(answers)
	await _frames(3)
	ui.options.get_child(0).grab_focus()
	# The first time it only finishes the sentence.
	for i in 2:
		await _key(KEY_E)
	var refused: bool = answers.is_empty() and ui.in_dialogue
	if refused:
		ui.options.get_child(1).grab_focus()
		await _key(KEY_E)
		refused = answers == [1]

	# The wheel turns no page, and the click that ends a conversation is not a blow.
	var player: CharacterBody3D = current_scene.get_node("Player")
	ui.say("Alba", ["uno", "dos"])
	for i in 2:
		await _click(MOUSE_BUTTON_WHEEL_DOWN)
	var stays: bool = ui.speech.text == "uno"
	while ui.in_dialogue and ui.speech.text == "uno":
		await _click(MOUSE_BUTTON_LEFT)
	var swung := false
	while ui.in_dialogue:
		swung = await _click(MOUSE_BUTTON_LEFT, func() -> bool: return not player.swing.is_empty())
	var peaceful := not swung

	# The key that opens the bag closes it, though it also moves between buttons.
	game.items = { apple = 1 }
	await _key(KEY_TAB)
	var bag: bool = ui.in_menu and ui.bag.is_visible_in_tree()
	await _key(KEY_TAB)
	bag = bag and not ui.in_menu and not paused

	var checks := { replaced = replaced, toggles = toggles, returned = returned, resumed = resumed, asked_again = asked_again, answered = answered,
		refused = refused, stays = stays, peaceful = peaceful, bag = bag }
	print(checks)
	quit(0 if checks.values().all(func(ok: bool) -> bool: return ok) else 1)


func _ask(answers: Array) -> void:
	answers.append(await ui.choose("Alba", "¿Primera?", ["uno", "dos"]))
	answers.append(await ui.choose("Alba", "¿Segunda?", ["tres", "cuatro"]))


func _ask_blocked(answers: Array) -> void:
	answers.append(await ui.choose("Alba", "¿Tercera?", ["cinco", "seis"], [0]))


func _texts(box: Node) -> Array:
	return box.get_children().filter(func(n: Node) -> bool: return n is Button).map(func(n: Node) -> String: return n.text)


func _press(box: Node, text: String) -> void:
	for child in box.get_children():
		if child is Button and child.text.begins_with(text):
			child.pressed.emit()
			break
	for i in 3:
		await process_frame


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		Input.parse_input_event(key)
		await _frames(3)


# Away from every button. Tells whether something happened at any moment of the click.
func _click(button: MouseButton, happened := func() -> bool: return false) -> bool:
	var seen := false
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = Vector2(5, 5)
		Input.parse_input_event(click)
		for i in 4:
			await physics_frame
			seen = seen or happened.call()
	return seen


func _frames(count: int) -> void:
	for i in count:
		await process_frame
