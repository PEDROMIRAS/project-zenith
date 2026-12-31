extends SceneTree
# The slash of light: how it is charged, what it hurts and how it comes back.

const CHARGED := 45

var player: CharacterBody3D


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	change_scene_to_file("res://main.tscn")
	await scene_changed
	player = current_scene.get_node("Player")
	var enemies := get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.name.begins_with("Creature"))
	for enemy in enemies:
		enemy.set_physics_process(false)
	await _frames(30)

	# On the meadow, with two creatures in a row and the camera towards them.
	var spot := Vector3(0, 0, 22)
	await _stand(spot)
	enemies[0].position = spot + Vector3(5, 0, 0)
	enemies[1].position = spot + Vector3(9, 0, 0.4)
	await _hold(CHARGED)
	await _frames(60)
	var not_yet: bool = enemies[0].health == 3 and player.beams == 2

	game.has_slash = true
	await _hold(15)
	await _frames(60)
	var too_soon: bool = enemies[0].health == 3 and player.beams == 2
	enemies[1].health = 9
	await _hold(CHARGED)
	await _frames(90)
	var pierces: bool = not enemies[0].is_in_group("enemies") and enemies[1].health == 6 and player.beams == 1

	# Farther than its reach.
	enemies[1].position = spot + Vector3(18, 0, 0)
	await _hold(CHARGED)
	await _frames(90)
	var ends: bool = enemies[1].health == 6 and player.beams == 0
	# Without light nothing leaves.
	enemies[1].position = spot + Vector3(5, 0, 0)
	await _hold(CHARGED)
	await _frames(60)
	var empty: bool = enemies[1].health == 6

	# Three blows that land bring one back, and there is room for two.
	enemies[1].health = 99
	var earned := []
	for i in 9:
		await _stand(spot)
		enemies[1].position = spot + Vector3(1.2, 0, 0)
		player.facing = Vector3.RIGHT
		player.since_swing = 1.0
		player.attack()
		await _frames(50)
		earned.append(player.beams)
	var earns := earned == [0, 0, 1, 1, 1, 2, 2, 2, 2]
	enemies[1].position = spot + Vector3(-30, 0, 0)

	# A wound, a roll and a jump cancel it without spending it.
	var cancels := true
	for how: Callable in [func() -> void: player.take_damage(1), func() -> void: Input.action_press("dodge"), func() -> void: Input.action_press("jump")]:
		await _stand(spot)
		player.mercy = 0.0
		Input.action_press("slash")
		await _frames(CHARGED)
		cancels = cancels and player.charge > 0.0
		how.call()
		await _frames(2)
		Input.action_release("slash")
		Input.action_release("dodge")
		Input.action_release("jump")
		await _frames(60)
		cancels = cancels and player.beams == 2 and player.charge == 0.0

	# Let go while the world is stopped: it is not thrown on coming back.
	await _stand(spot)
	Input.action_press("slash")
	await _frames(CHARGED)
	paused = true
	await _frames(5)
	Input.action_release("slash")
	await _frames(5)
	paused = false
	await _frames(40)
	var forgets: bool = player.beams == 2

	# It follows the ground up the slope of the temple, goes through the villagers and stops at the wall of a house.
	var data = current_scene.get_node("Terrain3D").data
	var climbs: bool = await _travel(Vector3(0, 0, -224), Vector3.FORWARD, data) > 13.0
	var npc: Node3D = current_scene.get_node("NPC")
	var harmless: bool = await _travel(npc.position + Vector3(0, 0, 3), Vector3.FORWARD, data) > 5.0
	var walled: bool = await _travel(Vector3(-34, 0, -3), Vector3.RIGHT, data) < 6.0

	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var refilled: bool = current_scene.get_node("Player").beams == 2

	var results := {
		not_yet = not_yet, too_soon = too_soon, pierces = pierces, ends = ends, empty = empty, earns = earns,
		cancels = cancels, forgets = forgets, climbs = climbs, harmless = harmless, walled = walled, refilled = refilled,
	}
	print(results, " ", earned)
	quit(1 if false in results.values() else 0)


# How far a slash gets.
func _travel(from: Vector3, way: Vector3, data: Object) -> float:
	var slash: Node3D = load("res://light_slash.tscn").instantiate()
	slash.way = way
	slash.damage = 0
	from.y = data.get_height(from)
	slash.position = from
	current_scene.add_child(slash)
	var last := from
	for i in 120:
		await physics_frame
		if not is_instance_valid(slash):
			break
		last = slash.position
	print("travels ", snappedf(Vector2(last.x - from.x, last.z - from.z).length(), 0.1), " from ", from)
	return Vector2(last.x - from.x, last.z - from.z).length()


func _stand(spot: Vector3) -> void:
	player.position = spot + Vector3.UP * 0.1
	player.velocity = Vector3.ZERO
	player.camera_rig.rotation.y = -PI / 2
	await _frames(20)


func _hold(count: int) -> void:
	Input.action_press("slash")
	await _frames(count)
	Input.action_release("slash")


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
