extends SceneTree
# The way out of the valley: what closes it, what opens it, the deep forest on the other side, and the creatures that come to the forest.

const BEFORE := Vector3(4.9, 0, -304)
const World := preload("res://tools/world.gd")

var player: CharacterBody3D
var data: Object


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	game.new_game()
	await _begin()

	# With the tree still sick there are no groups in the forest.
	var alone := _packs("Pack").is_empty() and _packs("Lair").is_empty()
	game.tree_restored = true
	game.has_slash = true
	await _begin()
	var packs := _packs("Pack")
	await _frames(30)
	var six := packs.size() == 6
	var lairs := _packs("Lair")
	six = six and lairs.size() == 9
	for enemy: CharacterBody3D in packs + lairs:
		six = six and enemy.is_on_floor() and absf(enemy.position.y - data.get_height(enemy.position)) < 0.4

	for enemy in get_nodes_in_group("enemies"):
		enemy.free()

	# Neither running nor jumping against the roots gets through, and steel does nothing to them.
	await _run_north(BEFORE, 240, false)
	var closed := player.position.z > -309.0
	await _run_north(BEFORE, 400, true)
	closed = closed and player.position.z > -309.0
	var roots: Node3D = get_first_node_in_group("thick_roots")
	await _stand(Vector3(5, 0, -307))
	for i in 3:
		player.facing = Vector3.FORWARD
		player.since_swing = 1.0
		player.attack()
		await _frames(50)
	var resists: bool = roots.told and not game.gorge_open and player.beams == 2

	# The slash of light opens the way, for good.
	await _stand(BEFORE)
	Input.action_press("slash")
	await _frames(45)
	Input.action_release("slash")
	await _frames(180)
	var opens: bool = game.gorge_open and not is_instance_valid(roots)
	game.new_game()
	var kept: bool = not game.gorge_open and game.load_save() and game.gorge_open
	await _begin()
	kept = kept and get_nodes_in_group("thick_roots").is_empty()
	for enemy in get_nodes_in_group("enemies"):
		enemy.free()

	# On the other side the way goes on through the deep forest, down to the gully and up again, to the ruins at its end, and back.
	await _run_north(BEFORE, 500, false)
	var reaches: bool = player.position.z < -340.0 and game.area_at(player.position) == "Bosque Profundo"
	var crosses := true
	for z: int in range(-350, -566, -6) + range(-560, -346, 6):
		crosses = crosses and await _walk_to(Vector2(World.deep_x(z), z))

	# Whoever falls into the gully away from the way finds how to get out.
	for x: int in [-58, 58]:
		var z := -494.0 + 13.0 * sin(x * 0.05)
		await _stand(Vector3(x, 0, z))
		for step in range(1, 9):
			var side := lerpf(x, World.deep_x(-494), step / 8.0)
			crosses = crosses and await _walk_to(Vector2(side, -494.0 + 13.0 * sin(side * 0.05)))
		for north: int in range(-500, -524, -6):
			crosses = crosses and await _walk_to(Vector2(World.deep_x(north), north))

	DirAccess.remove_absolute(game.save_path)
	var results := {
		alone = alone, six = six, closed = closed, resists = resists, opens = opens, kept = kept, reaches = reaches, crosses = crosses,
	}
	print(results)
	quit(1 if false in results.values() else 0)


func _begin() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	player = current_scene.get_node("Player")
	data = current_scene.get_node("Terrain3D").data
	await _frames(5)


func _packs(place: String) -> Array:
	return get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.name.begins_with(place))


func _stand(spot: Vector3) -> void:
	spot.y = data.get_height(spot) + 0.1
	player.position = spot
	player.velocity = Vector3.ZERO
	player.camera_rig.rotation.y = 0.0
	player.facing = Vector3.FORWARD
	await _frames(20)


# Pushes north following the middle of the gorge, or towards the given side.
func _run_north(from: Vector3, count: int, jumping: bool, turn := INF) -> void:
	await _stand(from)
	Input.action_press("move_forward")
	for i in count:
		var ahead := player.position.z - 1.5
		var middle := 4.0 + 4.5 * sin(maxf(-302.0 - ahead, 0.0) * PI / 30.0)
		player.camera_rig.rotation.y = atan2(player.position.x - middle, 1.5) if turn == INF else turn
		if jumping and i % 8 == 0:
			Input.action_press("jump")
		elif jumping and i % 8 == 2:
			Input.action_release("jump")
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("jump")


# Runs straight there, jumping over what is in the way.
func _walk_to(point: Vector2) -> bool:
	Input.action_press("move_forward")
	var there := false
	for i in 400:
		var way := point - Vector2(player.position.x, player.position.z)
		there = way.length() < 1.2
		if there:
			break
		# After a while in the same place it goes round.
		player.camera_rig.rotation.y = atan2(-way.x, -way.y) + (0.0 if i < 120 else 1.1 * signf(sin(i / 40.0)))
		await physics_frame
	Input.action_release("move_forward")
	if not there:
		print("stuck at ", player.position, " going to ", point)
	return there


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
