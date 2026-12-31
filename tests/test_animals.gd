extends SceneTree

var player: CharacterBody3D
var data: Object


func _initialize() -> void:
	await process_frame
	var game := root.get_node("Game")
	game.new_game()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	player = current_scene.get_node("Player")
	data = current_scene.get_node("Terrain3D").data
	await _frames(5)
	# Those of the deep forest, past the gorge, are always there.
	var north := func() -> int: return _of(["stag", "doe"]).filter(func(a: Node3D) -> bool: return a.position.z < 0 and a.position.z > -340).size()
	var absent: bool = north.call() == 0 and _of(["stag", "doe"]).size() == 8

	# The hens stay in their yard, on the ground and out of the walls, and step aside.
	player.position = Vector3(23, 0.2, 12)
	var hens := _of(["hen", "rooster"]).filter(func(a: Node3D) -> bool: return a.position.x > 0)
	var yard := hens.size() == 5
	for i in 40:
		await _frames(30)
		for hen: Node3D in hens:
			if hen.position.distance_to(hen.home) > 9.0 or absf(hen.position.y - data.get_height(hen.position)) > 0.15 or _in_a_wall(hen):
				yard = false
				print("astray: ", hen.kind, " ", hen.position)
	var strolled := hens.any(func(hen: Node3D) -> bool: return hen.position.distance_to(hen.home) > 0.5)
	player.position = hens[0].position + Vector3(0.8, 0.1, 0)
	await _frames(90)
	var aside: bool = hens[0].position.distance_to(player.position) > 1.6

	# A deer lets nobody near, and does not run through trees, into the water nor out of the valley.
	var deer: Node3D = _of(["stag"])[0]
	var flees := true
	for i in 6:
		# Each time from its meadow: driven on and on, it ends in a corner of the rocks.
		deer.position = deer.home
		player.position = deer.position + Vector3(8, 0, 0).rotated(Vector3.UP, i * 1.1)
		player.position.y = data.get_height(player.position) + 0.1
		# Nobody comes at it from inside the mountain.
		if absf(player.position.y - deer.position.y) > 3.0:
			continue
		for k in 10:
			await _frames(12)
			if _in_a_wall(deer) or absf(deer.position.y - data.get_height(deer.position)) > 0.6 or absf(deer.position.x) > 75 or deer.position.z > 105:
				flees = false
				print("astray: stag ", deer.position, " ground ", data.get_height(deer.position), " solid ", _in_a_wall(deer))
		if deer.position.distance_to(player.position) < 11.0:
			flees = false
			print("lets one near: ", deer.position, " player ", player.position)
	# Once nobody sees it, it is home again.
	player.position = Vector3(0, 0.2, -120)
	await _frames(60)
	var returns: bool = deer.position == deer.home

	# The ravens take off, circle and come back to their place.
	var raven: Node3D = _of(["raven"]).filter(func(a: Node3D) -> bool: return not a.aloft)[0]
	player.position = raven.home + Vector3(0, 0, 4)
	player.position.y = 0.2
	await _frames(240)
	var flies: bool = raven.position.y - raven.home.y > 4.0
	player.position = raven.home + Vector3(0, 0, 32)
	player.position.y = data.get_height(player.position) + 0.1
	for i in 60:
		await _frames(60)
		if raven.position == raven.home:
			break
	var lands: bool = raven.position == raven.home

	# Fish stay under the water.
	var swims := true
	for fish: Node3D in _of(["fish"]):
		swims = swims and data.get_height(fish.home) < fish.home.y - 0.4

	game.tree_restored = true
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _frames(5)
	var healed: bool = north.call() == 5
	game.new_game()

	var checks := { absent = absent, yard = yard, strolled = strolled, aside = aside, flees = flees, returns = returns, flies = flies, lands = lands, swims = swims, healed = healed }
	print(checks)
	quit(1 if false in checks.values() else 0)


func _of(kinds: Array) -> Array:
	return current_scene.get_children().filter(func(n: Node) -> bool: return n.get("kind") != null and n.kind in kinds)


# Whether something solid is where the middle of its body is.
func _in_a_wall(animal: Node3D) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = animal.position + Vector3.UP * animal.about.tall
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return not current_scene.get_world_3d().direct_space_state.intersect_point(query).is_empty()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
