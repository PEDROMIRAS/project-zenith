extends SceneTree
# The title, moved with the keys as a player would.


func _initialize() -> void:
	# Autoloads enter the tree with the first frame.
	await process_frame
	var game: Node = root.get_node("Game")
	var ui: Node = root.get_node("UI")
	game.new_game()
	game.light = 50
	game.save()
	change_scene_to_file(game.TITLE)
	await scene_changed
	await _frames(10)
	var offers: bool = ui.in_menu and root.gui_get_focus_owner().text == "Continuar"

	# Nobody is playing yet: closing the window here must leave the save alone.
	game.light = 99
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var untouched: bool = game.load_save() and game.light == 50

	# Whatever is pressed while it darkens changes nothing: the valley is loaded once, without a page on top.
	var loads := [0]
	scene_changed.connect(func() -> void: loads[0] += 1)
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_DOWN, KEY_DOWN, KEY_ENTER]:
		await _key(key)
	await _frames(150)
	var once: bool = loads[0] == 1
	var playing: bool = current_scene.scene_file_path == game.WORLD and game.light == 50 and not ui.in_menu and not ui.full_screen and not ui.menu.visible
	DirAccess.remove_absolute(game.save_path)

	var results := { offers = offers, untouched = untouched, once = once, playing = playing }
	print(results)
	quit(1 if false in results.values() else 0)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = pressed
		Input.parse_input_event(key)
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
