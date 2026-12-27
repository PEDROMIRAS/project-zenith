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

	var checks := { replaced = replaced, toggles = toggles, returned = returned, resumed = resumed, asked_again = asked_again, answered = answered }
	print(checks)
	quit(0 if checks.values().all(func(ok: bool) -> bool: return ok) else 1)


func _ask(answers: Array) -> void:
	answers.append(await ui.choose("Alba", "¿Primera?", ["uno", "dos"]))
	answers.append(await ui.choose("Alba", "¿Segunda?", ["tres", "cuatro"]))


func _texts(box: Node) -> Array:
	return box.get_children().filter(func(n: Node) -> bool: return n is Button).map(func(n: Node) -> String: return n.text)


func _press(box: Node, text: String) -> void:
	for child in box.get_children():
		if child is Button and child.text.begins_with(text):
			child.pressed.emit()
			break
	for i in 3:
		await process_frame
