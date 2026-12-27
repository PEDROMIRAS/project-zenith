extends SceneTree


func _initialize() -> void:
	await process_frame
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game: Node = root.get_node("Game")
	var ui: Node = root.get_node("UI")
	var player: CharacterBody3D = current_scene.get_node("Player")
	var map: Control = ui.minimap
	await _frames(30)
	var full: bool = ui.life.ratio == 1.0

	# The bar tells the part of the life that is left; what was lost takes longer to go.
	player.take_damage(1)
	await _frames(10)
	var trails: bool = ui.lost_life.value > ui.life.value
	await _frames(50)
	var hurt: bool = ui.life_text.text == "80 %" and ui.lost_life.value == ui.life.value
	var length: float = ui.life.size.x
	game.levels.life = 1
	await _frames(30)
	var longer: bool = ui.life.size.x > length
	game.levels.life = 0

	# A key uses its item, once for each one carried.
	game.items = { apple = 1 }
	await _press("quick_1")
	var ate: bool = player.health == 5 and game.items.is_empty()
	player.health = 3
	await _press("quick_1")
	var needs_one: bool = player.health == 3
	game.items = { stew = 1, oil = 1 }
	await _press("quick_3")
	var each_its_own: bool = player.oil > 0.0 and game.items == { stew = 1 }

	# One can run while using something, which goes from the hand to the mouth.
	player.health = 1
	game.items = { apple = 3 }
	player.position = Vector3(0, 0, 22)
	var start := player.position
	Input.action_press("move_right")
	Input.action_press("quick_1")
	await _frames(24)
	Input.action_release("quick_1")
	var runs: bool = player.drink > 0.0 and player.position.distance_to(start) > 1.0 and player.model.animation.assigned_animation == "sprint"
	var skull: Skeleton3D = player.model.skeleton
	var head := skull.global_transform * skull.get_bone_global_pose(skull.find_bone("Head")).origin
	var lifts: bool = player.model.used.visible and player.model.used.global_position.distance_to(head) < 0.3
	Input.action_release("move_right")
	await _frames(40)
	# Pressed during a roll or a blow, it waits for its end.
	var waits: bool = player.health == 2
	for clumsy: Callable in [player._roll.bind(Vector3.RIGHT), player.attack]:
		clumsy.call()
		await _press("quick_1")
		await _frames(30)
	waits = waits and player.health == 4 and game.items.is_empty() and not player.model.used.visible

	var told: bool = game.effect("apple") == "Cura un 20 % de la vida"

	# Whatever the camera looks at is above the centre of the map.
	var ahead := true
	for turn: float in [0.0, 1.0, -2.5]:
		player.camera_rig.rotation.y = turn
		var at: Vector2 = map.spot(player.global_position - player.camera_rig.global_basis.z * Vector3(1, 0, 1) * 10.0)
		ahead = ahead and absf(at.x) < 0.1 and at.y < -1.0
	var guides: bool = map.goal == current_scene.get_node("NPC")
	game.quest = game.Quest.ACTIVE
	await _frames(2)
	guides = guides and map.goal.is_in_group("quest_target")
	# The size of the picture is the one minimap.gd believes.
	var true_size: bool = is_equal_approx(map.PICTURE.get_size().aspect(), map.LAND.size.aspect())
	var over: bool = map.visible
	player.position = game.BED_PLACE
	await _frames(5)
	var hides_inside: bool = over and not map.visible

	var results := {
		full = full, trails = trails, hurt = hurt, longer = longer, ate = ate, needs_one = needs_one, each_its_own = each_its_own,
		runs = runs, lifts = lifts, waits = waits, told = told, ahead = ahead, guides = guides, true_size = true_size, hides_inside = hides_inside,
	}
	print(results)
	quit(1 if false in results.values() else 0)


func _press(action: String) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(70)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
