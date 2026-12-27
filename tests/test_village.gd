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

	# Nobody stoops: a body whose back does not turn where the animations expect leans forward.
	var upright := true
	for who in ["hero", "alba"] + neighbours[0].PEOPLE.keys():
		var model: Puppet = load("res://models/%s.tscn" % who).instantiate()
		root.add_child(model)
		model.animation.play("idle", 0.0)
		model.animation.seek(0.5, true)
		var back: Vector3 = model.skeleton.get_bone_global_pose(model.skeleton.find_bone("neck_01")).origin - model.skeleton.get_bone_global_pose(model.skeleton.find_bone("pelvis")).origin
		if rad_to_deg(atan2(back.z, back.y)) > 10.0:
			upright = false
			print(who, " leans ", rad_to_deg(atan2(back.z, back.y)))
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

	# What they say changes once the tree is healed.
	var changes := true
	for one in neighbours:
		changes = changes and not one.person.after.is_empty() and not one.person.after_barks.is_empty()

	var checks := { everyone = everyone, upright = upright, grounded = grounded, clear = clear, strolls = strolls, waits = waits, sold = sold, provisions = provisions, blocked = blocked, changes = changes }
	print(checks)
	quit(0 if checks.values().all(func(ok: bool) -> bool: return ok) else 1)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
