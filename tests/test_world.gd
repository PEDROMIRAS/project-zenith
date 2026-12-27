extends SceneTree

# Winding path from the village, through the forest, to the temple.
const ROUTE: Array[Vector2] = [
	Vector2(0, -35), Vector2(14, -51), Vector2(20, -68), Vector2(14, -85), Vector2(0, -101), Vector2(-14, -118),
	Vector2(-20, -135), Vector2(-14, -152), Vector2(0, -168), Vector2(14, -185), Vector2(20, -201), Vector2(14, -218),
	Vector2(0, -235), Vector2(0, -268),
]
const DIRECTIONS := {
	move_left = Vector2.LEFT, move_right = Vector2.RIGHT, move_forward = Vector2.UP, move_back = Vector2.DOWN,
}
const SOUTH_WALL := 40

var player: CharacterBody3D


func _initialize() -> void:
	# Autoloads enter the tree with the first frame.
	await process_frame
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var main: Node = current_scene
	player = main.get_node("Player")
	# Groups are only filled once the scene has entered the tree.
	await physics_frame
	for enemy in get_nodes_in_group("enemies"):
		enemy.free()

	var reached := true
	for point in ROUTE:
		reached = reached and await _walk_to(point)
	var enclosed := _is_enclosed(main.get_node("Terrain3D").data)

	# The southern wall must hold.
	player.position = Vector3(12, 1, 34)
	Input.action_press("move_back")
	for i in 180:
		await physics_frame
	_release()
	var walled := player.position.z < SOUTH_WALL

	print({ reached = reached, enclosed = enclosed, walled = walled })
	quit(0 if reached and enclosed and walled else 1)


func _walk_to(point: Vector2) -> bool:
	for i in 600:
		var offset := point - Vector2(player.position.x, player.position.z)
		if offset.length() < 0.6:
			_release()
			return true
		for action in DIRECTIONS:
			Input.action_press(action, maxf(0.0, offset.normalized().dot(DIRECTIONS[action])))
		await physics_frame
	print("stuck at ", player.position, " going to ", point)
	_release()
	return false


# Flood fill over every slope the player can climb (45 degrees).
func _is_enclosed(data: Object) -> bool:
	var start := Vector2i(0, 14)
	var seen := { start: true }
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if absi(cell.x) > 100 or cell.y < -330:
			print("escapes at ", cell)
			return false
		var height: float = data.get_height(Vector3(cell.x, 0, cell.y))
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if next.y < SOUTH_WALL and not seen.has(next) and data.get_height(Vector3(next.x, 0, next.y)) - height <= 1.0:
				seen[next] = true
				queue.append(next)
	return true


func _release() -> void:
	for action in DIRECTIONS:
		Input.action_release(action)
