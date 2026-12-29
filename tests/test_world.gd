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

	# From the plaza to the hearth of every house: on a way without grass, through the door and up to the loft.
	for walker in get_nodes_in_group("talkers"):
		if walker.get("person") and walker.person.has("path"):
			walker.free()
	var homes := main.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("House"))
	var welcoming := homes.size() == 7
	for home: Node3D in homes:
		var step: Node3D = home.get_node_or_null("Doorstep")
		var way := _way(main.get_node("Terrain3D").data, step.global_position) if step else []
		if way.is_empty():
			welcoming = false
			print("no way to ", home.name)
			continue
		player.position = Vector3(way[0].x, 0.3, way[0].y)
		var inside := []
		var tall := "tall" in home.scene_file_path
		for spot: Vector3 in [step.position + Vector3(0, 0, -2.0)] + ([Vector3(0.3, 0, 2.2), Vector3(1.85, 0, 2.2), Vector3(1.85, 0, -2.3), Vector3(0.4, 0, -1.8), Vector3(0.4, 0, -0.9)] if tall else [Vector3(-0.8, 0, -1.2)]):
			var place := home.to_global(spot)
			inside.append(Vector2(place.x, place.z))
		for point: Vector2 in way + inside:
			if not await _walk_to(point):
				welcoming = false
				print("on the way to ", home.name)
				break
		var floor_height: float = player.position.y - home.position.y
		if not player.is_on_floor() or absf(floor_height - (3.0 if tall else 0.0)) > 0.3:
			welcoming = false
			print(home.name, " ends at height ", floor_height)

	# The southern wall must hold.
	player.position = Vector3(12, 1, 34)
	Input.action_press("move_back")
	for i in 180:
		await physics_frame
	_release()
	var walled := player.position.z < SOUTH_WALL

	var forest := main.get_children().filter(func(n: Node) -> bool: return "/oak" in n.scene_file_path or "/pine" in n.scene_file_path or "/young" in n.scene_file_path)
	var whole := forest.size() > 200 and forest.all(_seen_from_everywhere)

	print({ reached = reached, enclosed = enclosed, walled = walled, welcoming = welcoming, whole = whole })
	quit(0 if reached and enclosed and walled and welcoming and whole else 1)


# Every version of a tree begins where the one before it ends, and up close a light one casts the shadow.
# The engine measures to the middle of each version, so they must share it, or the tree vanishes in between.
func _seen_from_everywhere(tree: Node) -> bool:
	var reach := 0.0
	for n in ["Mesh", "Mid", "Far"]:
		var version: MeshInstance3D = tree.get_node_or_null(n)
		if not version or version.visibility_range_begin != reach or not version.mesh.custom_aabb.has_volume() or version.mesh.custom_aabb != tree.get_node("Far").mesh.custom_aabb:
			return false
		reach = version.visibility_range_end
	var shadow: MeshInstance3D = tree.get_node("Shadow")
	return reach == 0.0 and shadow.visibility_range_end == tree.get_node("Mid").visibility_range_begin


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


# The shortest free way over earth or cobbles from the plaza to a door, in metres; empty when there is only grass.
func _way(data: Object, door: Vector3) -> Array:
	var space := player.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = SphereShape3D.new()
	body.shape.radius = 0.45
	body.exclude = [player.get_rid()]
	var goal := Vector2i(roundi(door.x), roundi(door.z))
	var before := { Vector2i.ZERO: Vector2i.ZERO }
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty() and not before.has(goal):
		var cell: Vector2i = queue.pop_front()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			var place := Vector3(next.x, 0, next.y)
			body.transform.origin = place + Vector3.UP
			if not before.has(next) and data.get_control_blend(place) > 0.4 and data.get_control_overlay_id(place) in [1, 4] and space.intersect_shape(body).is_empty():
				before[next] = cell
				queue.append(next)
	var way := []
	var cell := goal
	while before.has(cell) and cell != Vector2i.ZERO:
		way.push_front(Vector2(cell))
		cell = before[cell]
	return way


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
