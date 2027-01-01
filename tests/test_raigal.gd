extends SceneTree
# The village of the deep forest: its guardian, resting by her fire, coming back there, and nothing wild reaching it.

var game: Node
var ui: Node
var player: CharacterBody3D


func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	ui = root.get_node("UI")
	game.new_game()
	game.quest = game.Quest.COMPLETED
	game.tree_restored = true
	game.has_slash = true
	change_scene_to_file("res://main.tscn")
	await _begin()

	# She is only looked for once the way is open.
	var hedra: Node3D = current_scene.get_node("Hedra")
	var hidden: bool = ui.objective.text == "" and ui.minimap.goal == null
	game.gorge_open = true
	await _frames(3)
	var sought: bool = "guardiana" in ui.objective.text and ui.minimap.goal == hedra

	# She stands on the ground, by a fire where nothing dangerous sees whoever rests.
	var data: Object = current_scene.get_node("Terrain3D").data
	var grounded: bool = absf(data.get_height(hedra.position) - hedra.position.y) < 0.1
	var houses := current_scene.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("House") and n.position.z < -300.0)
	var safe := houses.size() == 5
	for enemy: Node3D in get_nodes_in_group("enemies"):
		for spot: Vector3 in houses.map(func(h: Node3D) -> Vector3: return h.position) + [game.DEEP_REST_PLACE]:
			if enemy.position.distance_to(spot) < enemy.SIGHT + 4.0:
				safe = false
				print(enemy.name, " is too close to ", spot)

	# The first time she speaks; from then on, the fire, as with Alba.
	player.position = game.DEEP_REST_PLACE
	await _frames(20)
	var named: bool = ui.area == "Raigal" and ui.talker == hedra
	hedra.interact()
	for i in hedra.WELCOME.size():
		await _frames(3)
		named = named and ui.speaker.text == "Hedra"
		ui.advanced.emit()
	await _frames(3)
	var met: bool = game.met_hedra and not ui.in_dialogue and ui.objective.text == ""
	player.health = 1
	hedra.interact()
	await _frames(3)
	ui.chosen.emit(0)
	await _begin()
	var rests: bool = _here() and player.health == game.max_health()

	# Falling brings back here, and so does opening the save.
	player.position = Vector3(20, 6, -470)
	await _frames(5)
	player.mercy = 0.0
	player.take_damage(player.health)
	await _begin()
	var back := _here()
	game.new_game()
	var kept: bool = game.load_save() and game.at_raigal and game.met_hedra
	change_scene_to_file("res://main.tscn")
	await _begin()
	kept = kept and _here()

	# With the back to a wall of a house, the camera does not see the head from inside.
	var home: Node3D = current_scene.get_node("House9")
	var seen: bool = player.model.visible
	player.position = home.to_global(Vector3(-1.0, 0.2, 2.1))
	player.camera_rig.rotation = Vector3(0, home.rotation.y, 0)
	await _frames(30)
	seen = seen and not player.model.visible

	# Resting with Alba again, one comes back to the valley.
	game.rest()
	await _begin()
	var valley := player.position.distance_to(game.REST_PLACE) < 1.0
	DirAccess.remove_absolute(game.save_path)

	var checks := { hidden = hidden, sought = sought, grounded = grounded, safe = safe, named = named, met = met, rests = rests, back = back, kept = kept, seen = seen, valley = valley }
	print(checks)
	quit(1 if false in checks.values() else 0)


func _here() -> bool:
	return player.position.distance_to(game.DEEP_REST_PLACE) < 0.6 and player.is_on_floor()


func _begin() -> void:
	await scene_changed
	await _frames(20)
	player = current_scene.get_node("Player")


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
