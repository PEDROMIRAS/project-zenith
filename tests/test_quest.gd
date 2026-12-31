extends SceneTree

var main: Node
var npc: Node

var game: Node
var ui: Node

func _initialize() -> void:
	# Autoloads enter the tree with the first frame.
	await process_frame
	game = root.get_node("Game")
	ui = root.get_node("UI")
	await _start()
	var player: Node3D = main.get_node("Player")
	var objective: Label = ui.objective

	player.position = npc.position + Vector3(5, 0, 0)
	await _interact()
	var ignored_far: bool = not paused and game.quest == game.Quest.NOT_STARTED

	player.position = npc.position + Vector3(1.2, 0, 0)
	await _interact()
	var opened: bool = paused and ui.window.visible
	# Her lips move with the words and the view comes to her face, then goes back to the player.
	var widest := 0.0
	for i in 40:
		await process_frame
		widest = maxf(widest, npc.model.shapes.open)
	# Standing this near, the player would cover her.
	var close: bool = widest > 0.3 and root.get_camera_3d() == player.camera_rig.portrait and not player.model.visible
	await _finish_dialogue()
	await create_timer(1.0).timeout
	var parted: bool = npc.model.shapes.open < 0.05 and root.get_camera_3d() == player.camera_rig.get_node("Camera3D") and player.model.visible
	var accepted: bool = not paused and objective.text == "Derrota a la bestia del templo"

	# From now on she offers rest; the way out is the last option.
	await _interact()
	var offers_rest: bool = ui.options.visible and ui.options.get_child_count() == 4
	ui.chosen.emit(3)
	for i in 2:
		await process_frame
	var not_done_early: bool = game.quest == game.Quest.ACTIVE
	var tree: Node = main.get_node("LightTree")
	var still_withered: bool = not tree.restored

	await _kill_beast()
	# First the tree gives its power (test_memory.gd); then, back to her.
	var tree_hint := objective.text == "Toca el árbol de luz"
	game.has_slash = true
	for i in 2:
		await process_frame
	var return_hint := tree_hint and objective.text == "Vuelve con Alba"

	await _interact()
	await _finish_dialogue()
	var completed := not paused and objective.text == ""
	var tree_restored: bool = tree.restored and tree.get_node("Canopy").visible

	# Defeating the beast before talking must not block the quest.
	game.new_game()
	await _start()
	await _kill_beast()
	main.get_node("Player").position = npc.position + Vector3(1.2, 0, 0)
	for i in 2:
		await process_frame
	await _interact()
	await _finish_dialogue()
	var killed_first: bool = game.quest == game.Quest.COMPLETED

	var results := {
		ignored_far = ignored_far, opened = opened, close = close, parted = parted, accepted = accepted, offers_rest = offers_rest, not_done_early = not_done_early,
		return_hint = return_hint, completed = completed, killed_first = killed_first,
		still_withered = still_withered, tree_restored = tree_restored,
	}
	print(results)
	quit(1 if false in results.values() else 0)

func _start() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	main = current_scene
	npc = main.get_node("NPC")
	await process_frame

func _kill_beast() -> void:
	var boss: Node = main.get_node("Boss")
	boss.take_damage(boss.health, Vector3.RIGHT)
	# The objective and the tree react once it has fallen.
	while boss.is_in_group("quest_target"):
		await process_frame
	for i in 2:
		await process_frame

func _interact() -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		key.pressed = pressed
		Input.parse_input_event(key)
		for i in 2:
			await process_frame

func _finish_dialogue() -> void:
	for i in 10:
		if not paused:
			return
		await _interact()
