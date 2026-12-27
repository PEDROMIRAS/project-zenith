extends SceneTree


func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	var player: CharacterBody3D = main.get_node("Player")
	var sprite: Sprite3D = player.get_node("Sprite3D")
	var rig: Node3D = player.get_node("CameraRig")
	await _frames(30)

	# Dodging while standing rolls forward, quicker than walking, and cannot be hurt.
	var start := player.position
	Input.action_press("dodge")
	await _frames(3)
	Input.action_release("dodge")
	player.take_damage(1)
	var untouchable: bool = player.health == player.MAX_HEALTH
	var rolling: bool = sprite.frame_coords.x >= player.ROLL
	await _frames(25)
	var rolled := player.position.z - start.z > 3.5
	player.take_damage(1)
	var vulnerable_after: bool = player.health == player.MAX_HEALTH - 1

	# One press, one roll, even while the button is held.
	await _frames(40)
	Input.action_press("dodge")
	await _frames(60)
	var single_roll: bool = player.dodge <= 0.0
	Input.action_release("dodge")

	# Walking follows the camera: after a quarter turn, forward is west.
	start = player.position
	rig.rotation.y = PI / 2
	Input.action_press("move_forward")
	await _frames(20)
	var follows_view := player.position.x < start.x - 1.0 and absf(player.position.z - start.z) < 0.2
	var shows_back: bool = sprite.frame_coords.y == 1 and sprite.frame_coords.x >= player.WALK
	Input.action_release("move_forward")

	var yaw := rig.rotation.y
	Input.action_press("camera_right")
	await _frames(20)
	Input.action_release("camera_right")
	var turns := rig.rotation.y < yaw - 0.3

	# Moving the mouse is enough to turn, until Esc frees the pointer.
	yaw = rig.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(200, 0)
	Input.parse_input_event(motion)
	await _frames(2)
	var mouse_turns := rig.rotation.y < yaw - 0.3
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await _frames(2)
	yaw = rig.rotation.y
	Input.parse_input_event(motion.duplicate())
	await _frames(2)
	var pointer_freed := rig.rotation.y > yaw - 0.3

	# The camera must stay above the ground when a cliff is behind the player.
	rig.rotation.y = 0.0
	player.position = Vector3(0, 11.1, -300)
	rig.rotation.y = PI
	await _frames(60)
	var camera: Vector3 = player.get_node("CameraRig/Camera3D").global_position
	var ray := PhysicsRayQueryParameters3D.create(camera + Vector3.UP * 50.0, camera + Vector3.DOWN * 50.0, 2)
	var ground: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
	var above_ground: bool = not ground.is_empty() and camera.y > ground.position.y + 0.2

	var results := {
		untouchable = untouchable, rolling = rolling, rolled = rolled, vulnerable_after = vulnerable_after,
		single_roll = single_roll, follows_view = follows_view, shows_back = shows_back, turns = turns,
		mouse_turns = mouse_turns, pointer_freed = pointer_freed, above_ground = above_ground,
	}
	print(results)
	quit(1 if false in results.values() else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
