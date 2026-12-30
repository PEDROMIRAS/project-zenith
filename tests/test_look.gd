extends SceneTree
# The mirror of the lake and the colour of each place.


func _initialize() -> void:
	await process_frame
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var main: Node = current_scene
	var lake: Node3D = main.get_node("Lake")
	var world: Node = main.get_node("WorldEnvironment")

	# A thing and its reflection must fall on the same place of both pictures, turned left to right.
	var eye := Transform3D(Basis.from_euler(Vector3(-0.3, 1.1, 0)), Vector3(-10, 3, -60))
	var under: Transform3D = lake.reflected(eye, -0.7)
	var thing := Vector3(-40, 6, -90)
	var seen := eye.affine_inverse() * Vector3(thing.x, -1.4 - thing.y, thing.z)
	var mirrored := (under.affine_inverse() * thing).is_equal_approx(seen * Vector3(-1, 1, 1)) and under.basis.determinant() > 0.0

	# From the village nobody can tell, so the second camera must rest.
	for i in 3:
		await process_frame
	var rests: bool = lake.view.render_target_update_mode == SubViewport.UPDATE_DISABLED

	var village: Array = world.look_at_place(Vector3(0, 2, 0), 0.0, 0.0)
	var graded: bool = _alike(village, world.VALLEY) and _alike(world.look_at_place(Vector3(0, 2, -170), 0.0, 0.0), world.FOREST) \
			and _alike(world.look_at_place(Vector3(0, 13, -280), 1.0, 1.0), world.WITHERED) and _alike(world.look_at_place(Vector3(0, 13, -280), 1.0, 0.0), world.HEALED) \
			and _alike(world.look_at_place(Vector3(20, -58, -14), 0.0, 0.0), world.INDOORS)
	var applied: bool = is_equal_approx(world.environment.adjustment_contrast, village[3]) and world.ramp.get_color(2).is_equal_approx(village[2])

	print({ mirrored = mirrored, rests = rests, graded = graded, applied = applied })
	quit(0 if mirrored and rests and graded and applied else 1)


func _alike(a: Array, b: Array) -> bool:
	return range(a.size()).all(func(i: int) -> bool: return a[i].is_equal_approx(b[i]) if a[i] is Color else is_equal_approx(a[i], b[i]))
