extends SceneTree

var game: Node
var ui: Node
var player: CharacterBody3D


func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	ui = root.get_node("UI")
	change_scene_to_file("res://main.tscn")
	await scene_changed
	player = current_scene.get_node("Player")
	await _frames(10)
	var neighbours := current_scene.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Villager"))
	var everyone: bool = neighbours.size() == neighbours[0].PEOPLE.size()

	# Nobody stoops: neither the whole back leans, nor the chest folds over, nor the eyes go to the ground.
	var upright := true
	for who in ["hero", "alba"] + neighbours[0].PEOPLE.keys():
		var model: Puppet = load("res://models/%s.tscn" % who).instantiate()
		root.add_child(model)
		for clip in ["idle", "walk", "sprint"]:
			model.animation.play(clip, 0.0)
			model.animation.seek(0.3, true)
			var back: Vector3 = model.skeleton.get_bone_global_pose(model.skeleton.find_bone("neck_01")).origin - model.skeleton.get_bone_global_pose(model.skeleton.find_bone("pelvis")).origin
			var stoop := { back = rad_to_deg(atan2(back.z, back.y)), chest = _bow(model.skeleton, "spine_03"), head = _bow(model.skeleton, "Head") }
			var most := { back = 22.0, chest = 35.0, head = 8.0 } if clip == "sprint" else { back = 9.0, chest = 10.0, head = 8.0 }
			if stoop.keys().any(func(part: String) -> bool: return stoop[part] > most[part]):
				upright = false
				print(who, " stoops in ", clip, " ", stoop)
		model.free()

	# Everyone stands on the ground, and no route crosses a wall or leaves the ground.
	var terrain: Node = current_scene.get_node("Terrain3D")
	var grounded := true
	var clear := true
	var space := player.get_world_3d().direct_space_state
	for one: Node3D in neighbours:
		if one.position.y < game.UNDERGROUND:
			continue
		var stops: Array = one.person.get("path", [Vector2(one.position.x, one.position.z)])
		for i in stops.size():
			var from: Vector2 = stops[i]
			var to: Vector2 = stops[(i + 1) % stops.size()]
			for step in 11:
				var spot := from.lerp(to, step / 10.0)
				var place := Vector3(spot.x, one.position.y, spot.y)
				if absf(terrain.data.get_height(place) - place.y) > 0.25:
					grounded = false
					print(one.who, " leaves the ground at ", place, " ", terrain.data.get_height(place))
			if from != to:
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = SphereShape3D.new()
				query.shape.radius = 0.35
				query.transform.origin = Vector3(from.x, one.position.y + 1.0, from.y)
				query.motion = Vector3(to.x - from.x, 0, to.y - from.y)
				query.exclude = [player.get_rid()] + neighbours.map(func(n: Node) -> RID: return n.get_rid())
				if space.cast_motion(query)[0] < 1.0:
					clear = false
					print(one.who, " is blocked between ", from, " and ", to)

	# Those who sit do it on something: thighs on the seat, neither floating behind it nor sunk into it.
	var seated := true
	for one: Node3D in neighbours.filter(func(n: Node) -> bool: return n.person.clip.begins_with("sit")):
		var skeleton: Skeleton3D = one.model.skeleton
		var hip := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("thigh_l")).origin
		var knee := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("calf_l")).origin
		var ray := PhysicsRayQueryParameters3D.create(one.global_position + Vector3.UP * 1.2, one.global_position)
		ray.exclude = [one.get_rid()]
		var seat := space.intersect_ray(ray)
		var back: float = one.to_local(hip).z
		if seat.is_empty() or absf(minf(hip.y, knee.y) - seat.position.y - 0.08) > 0.05 or absf(back) > 0.12:
			seated = false
			print(one.who, " is not on the seat: ", seat.get("position"), " hip ", hip, " knee ", knee, " back ", back)

	# Those with a route walk it, and stop for the player.
	var walker: Node3D = current_scene.get_node("VillagerLia")
	var before := walker.position
	await _frames(480)
	var strolls := walker.position.distance_to(before) > 1.0
	player.position = walker.position + Vector3(1.5, 0.1, 0)
	await _frames(5)
	before = walker.position
	await _frames(30)
	var waits := walker.position.distance_to(before) < 0.01

	# Shops take the light and give the upgrade; without light they do not.
	var smith: Node = current_scene.get_node("VillagerTobar")
	game.light = 80
	smith.interact()
	await _frames(3)
	ui.chosen.emit(0)
	await _frames(3)
	var sold: bool = game.levels.sword == 1 and game.light == 0
	# The shop stays open for another purchase.
	var blocked: bool = ui.options.get_child(0).disabled
	ui.chosen.emit(2)
	await _frames(3)
	game.light = 7
	current_scene.get_node("VillagerIria").interact()
	await _frames(3)
	ui.chosen.emit(1)
	await _frames(3)
	var provisions: bool = game.items == { "apple": 1 } and game.light == 1 and ui.options.get_child(1).disabled
	ui.chosen.emit(3)
	await _frames(3)

	# What they say changes once the tree is healed; in Raigal, where theirs is still withered, it does not.
	var changes := true
	game.tree_restored = true
	for one in neighbours:
		changes = changes and not one.person.after.is_empty() and not one.person.after_barks.is_empty() and one._relieved() != (one.position.z < -300.0)
	game.tree_restored = false

	var checks := { everyone = everyone, upright = upright, grounded = grounded, clear = clear, seated = seated, strolls = strolls, waits = waits, sold = sold, provisions = provisions, blocked = blocked, changes = changes }
	print(checks)
	quit(0 if checks.values().all(func(ok: bool) -> bool: return ok) else 1)


# Degrees that a bone bows forward from how it is at rest.
func _bow(skeleton: Skeleton3D, bone: String) -> float:
	var i := skeleton.find_bone(bone)
	return rad_to_deg(asin(-(skeleton.get_bone_global_pose(i).basis * skeleton.get_bone_global_rest(i).basis.inverse() * Vector3.BACK).normalized().y))


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
