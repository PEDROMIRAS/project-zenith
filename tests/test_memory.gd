extends SceneTree
# The healed tree is touched, gives a memory back and with it the slash of light.

var game: Node
var ui: Node
var tree: Node3D
var player: CharacterBody3D


func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	ui = root.get_node("UI")
	game.new_game()
	game.quest = game.Quest.ACTIVE
	await _enter()
	var withered: bool = not tree.is_in_group("talkers")

	# The tree heals, and only then it can be touched.
	var boss: Node = current_scene.get_node("Boss")
	boss.take_damage(boss.health, Vector3.RIGHT)
	while not tree.restored:
		await process_frame
	await create_timer(tree.RESTORE_TIME + 1.0).timeout
	var offers: bool = tree.is_in_group("talkers") and not game.has_slash
	var told: bool = ui.objective.text == "Toca el árbol de luz"
	await _near()
	var asks: bool = ui.prompt.visible and ui.prompt_text.text == "Tocar el árbol"

	# A game saved with the tree already healed offers it too.
	game.save()
	game.load_save()
	await _enter()
	var old_save: bool = tree.is_in_group("talkers") and not game.has_slash
	await _near()
	var start := player.global_position

	# The world waits until the end, whatever is pressed.
	await _press(KEY_E)
	var waits: bool = paused and ui.full_screen
	var seen := false
	var golden := false
	var lines := []
	for i in 1500:
		await process_frame
		if not paused:
			break
		waits = waits and not ui.in_menu and not game.has_slash
		# Not in the last glare: once it is over, they open the menus as always.
		for key in [KEY_ESCAPE, KEY_I] if lines.size() < 2 else []:
			await _press(key)
		var memory: Node = tree.get_child(-1)
		if memory.get("camera") and memory.camera.current:
			seen = true
			golden = golden or tree.memory == 1.0
		if ui.in_dialogue:
			if ui.speech.text not in lines:
				lines.append(ui.speech.text)
			await _press(KEY_E)
	var spoke: bool = lines.size() == 2
	for i in 2:
		await process_frame
	var given: bool = game.has_slash and player.beams == 2 and player.sword.blaze.visible
	await create_timer(2.0).timeout
	var back: bool = not paused and not ui.full_screen and ui.curtain.modulate.a == 0.0 and ui.curtain.color == Color.BLACK \
			and root.get_camera_3d() == player.camera_rig.get_node("Camera3D") and tree.memory == 0.0 \
			and player.global_position.distance_to(start) < 0.3 and not tree.get_children().any(func(n: Node) -> bool: return n.get("guardian") != null)

	# Only once, and it is kept.
	await _press(KEY_E)
	var once: bool = not paused and not tree.is_in_group("talkers") and ui.objective.text != "Toca el árbol de luz"
	game.has_slash = false
	game.load_save()
	await _enter()
	var kept: bool = game.has_slash and not tree.is_in_group("talkers")
	await create_timer(4.5).timeout
	var fades: bool = not player.sword.blaze.visible

	var results := {
		withered = withered, offers = offers, told = told, asks = asks, old_save = old_save, waits = waits, seen = seen, golden = golden,
		spoke = spoke, given = given, back = back, once = once, kept = kept, fades = fades,
	}
	print(results, " ", lines)
	DirAccess.remove_absolute(game.save_path)
	quit(1 if false in results.values() else 0)


func _enter() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	tree = current_scene.get_node("LightTree")
	player = current_scene.get_node("Player")
	ui.full_screen = false
	for i in 3:
		await process_frame


# As near as the trunk lets one walk.
func _near() -> void:
	player.position = tree.position + Vector3(0.4, 0.1, 2.3)
	for i in 30:
		await physics_frame


func _press(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
