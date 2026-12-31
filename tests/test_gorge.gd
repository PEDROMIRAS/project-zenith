extends SceneTree
# The way out of the valley: what closes it, what opens it, what waits on the other side, and the creatures that come to the forest.

const BEFORE := Vector3(4.9, 0, -304)

var player: CharacterBody3D
var data: Object


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	game.new_game()
	await _begin()

	# With the tree still sick there are no groups in the forest.
	var alone := _packs().is_empty()
	game.tree_restored = true
	game.has_slash = true
	await _begin()
	var packs := _packs()
	await _frames(30)
	var six := packs.size() == 6
	for enemy: CharacterBody3D in packs:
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

	# On the other side one walks into the mist, and it ends there however much one jumps.
	await _run_north(BEFORE, 500, false)
	var reaches: bool = player.position.z < -330.0 and game.area_at(player.position) == "Bosque Profundo"
	var ends := true
	for turn: float in [0.0, 0.7, -0.7]:
		await _run_north(Vector3(player.position.x, 0, -332), 400, true, turn)
		ends = ends and player.position.z > -345.0 and player.position.y < 13.0
		print("against the end: ", player.position.round())

	DirAccess.remove_absolute(game.save_path)
	var results := {
		alone = alone, six = six, closed = closed, resists = resists, opens = opens, kept = kept, reaches = reaches, ends = ends,
	}
	print(results)
	quit(1 if false in results.values() else 0)


func _begin() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	player = current_scene.get_node("Player")
	data = current_scene.get_node("Terrain3D").data
	await _frames(5)


func _packs() -> Array:
	return get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.name.begins_with("Pack"))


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


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
