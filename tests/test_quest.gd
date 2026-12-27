extends SceneTree

var main: Node
var npc: Node

func _initialize() -> void:
	await _start()
	var player: Node3D = main.get_node("Player")
	var objective: Label = npc.get_node("HUD/Objective")

	player.position = npc.position + Vector3(5, 0, 0)
	await _interact()
	var ignored_far: bool = not paused and npc.quest == npc.Quest.NOT_STARTED

	player.position = npc.position + Vector3(1.2, 0, 0)
	await _interact()
	var opened: bool = paused and npc.get_node("HUD/Dialogue").visible
	await _finish_dialogue()
	var accepted: bool = not paused and objective.text == "Misión: derrota a la bestia del templo"

	await _interact()
	await _finish_dialogue()
	var not_done_early: bool = npc.quest == npc.Quest.ACTIVE
	var tree: Node = main.get_node("LightTree")
	var still_withered: bool = not tree.restored

	await _kill_beast()
	var return_hint := objective.text == "Misión: vuelve con Alba"

	await _interact()
	await _finish_dialogue()
	var completed := not paused and objective.text == "Misión completada"
	var tree_restored: bool = tree.restored and tree.get_node("Canopy").visible

	# Defeating the beast before talking must not block the quest.
	main.free()
	await _start()
	await _kill_beast()
	main.get_node("Player").position = npc.position + Vector3(1.2, 0, 0)
	for i in 2:
		await process_frame
	await _interact()
	var killed_first: bool = npc.quest == npc.Quest.COMPLETED

	var results := {
		ignored_far = ignored_far, opened = opened, accepted = accepted, not_done_early = not_done_early,
		return_hint = return_hint, completed = completed, killed_first = killed_first,
		still_withered = still_withered, tree_restored = tree_restored,
	}
	print(results)
	quit(1 if false in results.values() else 0)

func _start() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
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
