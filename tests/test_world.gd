extends SceneTree

# Winding path from the village, through the forest, to the temple.
const ROUTE: Array[Vector2] = [
	Vector2(0, -35), Vector2(14, -51), Vector2(20, -68), Vector2(14, -85), Vector2(0, -101), Vector2(-14, -118),
	Vector2(-20, -135), Vector2(-14, -152), Vector2(0, -168), Vector2(14, -185), Vector2(20, -201), Vector2(14, -218),
	# A root reaches the path there.
	Vector2(10, -224), Vector2(10, -228), Vector2(4.6, -231),
	Vector2(0, -235), Vector2(0, -268),
]
const DIRECTIONS := {
	move_left = Vector2.LEFT, move_right = Vector2.RIGHT, move_forward = Vector2.UP, move_back = Vector2.DOWN,
}
# From the street to the pool of the waterfall, and into it.
const TRAIL: Array[Vector2] = [Vector2(0, 41), Vector2(-8, 50), Vector2(-13, 60), Vector2(-17, 69), Vector2(-22, 77)]
const JUMP := 1.3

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
	# The beast stays, asleep: without it the tree would heal and call the groups of the forest.
	for enemy in get_nodes_in_group("enemies"):
		if enemy.name == "Boss":
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			enemy.free()

	var reached := true
	for point in ROUTE:
		reached = reached and await _walk_to(point)
	var enclosed := _is_enclosed(main.get_node("Terrain3D").data)
	var backed := _is_backed(main.get_node("Terrain3D").data)

	# From the plaza, or the fire of Raigal, to the hearth of every house: on a way without grass, through the door and up to the loft.
	for walker in get_nodes_in_group("talkers"):
		if walker.get("person") and walker.person.has("path"):
			walker.free()
	var homes := main.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("House"))
	var welcoming := homes.size() == 12
	for home: Node3D in homes:
		var step: Node3D = home.get_node_or_null("Doorstep")
		# The ground does not come up through the floor.
		var wide := 2.8 if "tall" in home.scene_file_path else 3.8
		for i in 25:
			var corner := home.to_global(Vector3((i % 5 / 2.0 - 1.0) * wide, 0.06, (i / 5 / 2.0 - 1.0) * 2.8))
			if main.get_node("Terrain3D").data.get_height(corner) > corner.y:
				welcoming = false
				print("ground inside ", home.name, " at ", corner)
				break
		var way := _way(main.get_node("Terrain3D").data, step.global_position, Vector2i.ZERO if home.position.z > -300.0 else Vector2i(-11, -426)) if step else []
		if way.is_empty():
			welcoming = false
			print("no way to ", home.name)
			continue
		var start := Vector3(way[0].x, home.position.y + 0.3, way[0].y)
		player.position = start
		# Closed, it lets nobody through.
		var door: Node3D = home.get_node("Door")
		var ahead := home.to_global(step.position + Vector3(0, 0, -2.0))
		if home == homes[0]:
			player.position = step.global_position + Vector3.UP * 0.2
			if await _walk_to(Vector2(ahead.x, ahead.z)):
				welcoming = false
				print("a closed door lets through")
			player.position = start
		door.interact()
		await create_timer(0.9).timeout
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

	# From the village one walks to the waterfall, into its pool and back.
	player.position = Vector3(0, 0.3, 30)
	var bathes := true
	for point in TRAIL:
		bathes = bathes and await _walk_to(point)
	bathes = bathes and player.in_water()
	bathes = bathes and await _walk_to(TRAIL[3]) and not player.in_water()

	var forest := main.get_children().filter(func(n: Node) -> bool: return "/oak" in n.scene_file_path or "/pine" in n.scene_file_path or "/young" in n.scene_file_path)
	var whole := forest.size() > 200 and forest.all(_seen_from_everywhere)
	var kinds := {}
	for tree in forest:
		kinds[tree.scene_file_path] = tree
	var branched: bool = kinds.values().all(_has_branches)
	var gradual := _grows_gradually(main.get_node("Terrain3D").assets)

	var rooted := _rooted(main.get_node("Terrain3D").data)

	print({ rooted = rooted, reached = reached, enclosed = enclosed, backed = backed, bathes = bathes, welcoming = welcoming, whole = whole, branched = branched, gradual = gradual })
	quit(0 if rooted and reached and enclosed and backed and bathes and welcoming and whole and branched and gradual else 1)


# The foot of every plant follows the ground, also on the slopes: away from its middle it does not hang either.
func _rooted(data: Object) -> bool:
	var worst := 0.0
	var count := 0
	for location: Vector2i in data.get_region_locations():
		var corner: Vector3 = Vector3(location.x, 0, location.y) * data.get_region(location).region_size
		var instances: Dictionary = data.get_region(location).instances
		for id: int in instances:
			# The trees of the slopes stay straight.
			if id in [3, 4, 5]:
				continue
			for cell: Vector2i in instances[id]:
				var sown: Array = instances[id][cell][0]
				for i in range(0, sown.size(), 23):
					var plant: Transform3D = sown[i]
					for side: Vector3 in [Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
						var foot: Vector3 = corner + plant * side
						count += 1
						worst += 1.0 if foot.y - data.get_height(foot) > 0.12 else 0.0
	print("%d feet, %.2f %% in the air" % [count, 100.0 * worst / maxi(count, 1)])
	return count > 1000 and worst < count * 0.01


# Leaves do not float: there is wood by them, near and at middle distance.
func _has_branches(tree: Node) -> bool:
	for n in ["Mesh", "Mid"]:
		var mesh: Mesh = tree.get_node(n).mesh
		var wood := {}
		for s in mesh.get_surface_count():
			if not mesh.surface_get_material(s) is ShaderMaterial:
				var a := mesh.surface_get_arrays(s)
				var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				# Along every edge, because a light branch has few corners.
				for k in i.size():
					var from := p[i[k]]
					var to := p[i[k + 1 if k % 3 < 2 else k - 2]]
					for step in ceili(from.distance_to(to) / 0.3) + 1:
						wood[Vector3i((from.move_toward(to, step * 0.3) / 0.4).round())] = true
		var bare := 0
		var all := 0
		for s in mesh.get_surface_count():
			if mesh.surface_get_material(s) is ShaderMaterial:
				var a := mesh.surface_get_arrays(s)
				var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for k in range(0, i.size() - 2, 3 * 7):
					var near := false
					for corner in 3:
						var cell := Vector3i((p[i[k + corner]] / 0.4).round())
						for dx in [0, -1, 1]:
							for dy in [0, -1, 1]:
								for dz in [0, -1, 1]:
									near = near or wood.has(cell + Vector3i(dx, dy, dz))
					all += 1
					bare += 0 if near else 1
		if all == 0 or bare > all * 0.1:
			print("%s %s: %d %% of the leaves cannot have a branch" % [tree.scene_file_path.get_file(), n, 100 * bare / maxi(all, 1)])
			return false
	return true


# Terrain3D shows its plants by squares of 32 m, measured to their middle. Every plant must have shrunk to nothing
# before its square goes, or a whole square would appear at once.
func _grows_gradually(assets: Resource) -> bool:
	for id in assets.get_mesh_count():
		var plant: Resource = assets.get_mesh_asset(id)
		var scene: Node = plant.scene_file.instantiate()
		var look: Material = scene.get_child(plant.last_lod).mesh.surface_get_material(0)
		scene.free()
		var gone := 1000.0
		if look is ShaderMaterial and look.get_shader_parameter("fade_end"):
			gone = look.get_shader_parameter("fade_end")
		# The trees of the slopes end in the haze.
		if plant.get("lod%d_range" % plant.last_lod) < minf(gone + 16.0 * sqrt(2.0), 400.0):
			print("%s appears by squares" % plant.name)
			return false
	return true


# Every version of a tree begins where the one before it ends, and a light one casts the shadow until the photographs.
# The engine measures to the middle of each version, so they must share it, or the tree vanishes in between.
func _seen_from_everywhere(tree: Node) -> bool:
	var reach := 0.0
	for n in ["Mesh", "Mid", "Far"]:
		var version: MeshInstance3D = tree.get_node_or_null(n)
		if not version or version.visibility_range_begin != reach or not version.mesh.custom_aabb.has_volume() or version.mesh.custom_aabb != tree.get_node("Far").mesh.custom_aabb:
			return false
		reach = version.visibility_range_end
	return reach == 0.0 and tree.get_node("Shadow").visibility_range_end == tree.get_node("Far").visibility_range_begin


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


# The shortest free way over earth or cobbles from the plaza or a fire to a door, in metres; empty when there is only grass.
func _way(data: Object, door: Vector3, start: Vector2i) -> Array:
	var space := player.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = SphereShape3D.new()
	body.shape.radius = 0.45
	body.exclude = [player.get_rid()]
	var goal := Vector2i(roundi(door.x), roundi(door.z))
	var before := { start: start }
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty() and not before.has(goal):
		var cell: Vector2i = queue.pop_front()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			var place := Vector3(next.x, door.y, next.y)
			body.transform.origin = place + Vector3.UP
			if not before.has(next) and data.get_control_blend(place) > 0.4 and data.get_control_overlay_id(place) in [1, 4] and space.intersect_shape(body).is_empty():
				before[next] = cell
				queue.append(next)
	var way := []
	var cell := goal
	while before.has(cell) and cell != start:
		way.push_front(Vector2(cell))
		cell = before[cell]
	return way


# Flood fill over every slope the player can climb (45 degrees), and over every place to stand that a jump reaches.
# Behind the village there is always a mountain before the sky: seen from the plaza, at least 12 degrees high.
func _is_backed(data: Object) -> bool:
	for degrees in range(-40, 41, 2):
		var way := Vector2.DOWN.rotated(deg_to_rad(degrees))
		var highest := 0.0
		for far in range(45, 250, 3):
			highest = maxf(highest, atan2(data.get_height(Vector3(way.x * far, 0, way.y * far)) - 2.0, far))
		if highest < deg_to_rad(12):
			print("nothing behind the village at ", degrees, " degrees")
			return false
	return true


func _is_enclosed(data: Object) -> bool:
	var start := Vector2i(0, 14)
	var seen := { start: true }
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if absi(cell.x) > 100 or cell.y < -640 or cell.y > 125:
			print("escapes at ", cell)
			return false
		var height: float = data.get_height(Vector3(cell.x, 0, cell.y))
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if not seen.has(next) and data.get_height(Vector3(next.x, 0, next.y)) - height <= 1.0:
				seen[next] = true
				queue.append(next)
		for dx in range(-4, 5):
			for dy in range(-4, 5):
				var next := cell + Vector2i(dx, dy)
				if not seen.has(next) and data.get_height(Vector3(next.x, 0, next.y)) - height <= JUMP and data.get_normal(Vector3(next.x, 0, next.y)).y > 0.7:
					seen[next] = true
					queue.append(next)
	return true


func _release() -> void:
	for action in DIRECTIONS:
		Input.action_release(action)
