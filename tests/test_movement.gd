extends SceneTree


func _initialize() -> void:
	# Autoloads enter the tree with the first frame.
	await process_frame
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var main: Node = current_scene
	var player: CharacterBody3D = main.get_node("Player")
	var animation: AnimationPlayer = player.get_node("Model/AnimationPlayer")
	var max_health: int = player.health
	var rig: Node3D = player.get_node("CameraRig")
	await _frames(30)

	# Dodging while standing rolls forward, quicker than walking, and cannot be hurt.
	var start := player.position
	Input.action_press("dodge")
	await _frames(3)
	Input.action_release("dodge")
	player.take_damage(1)
	var untouchable: bool = player.health == max_health
	var rolling: bool = animation.assigned_animation == "roll"
	await _frames(25)
	var rolled := player.position.distance_to(start) > 3.0
	player.take_damage(1)
	var vulnerable_after: bool = player.health == max_health - 1

	# One press, one roll, even while the button is held.
	await _frames(40)
	Input.action_press("dodge")
	await _frames(60)
	var single_roll: bool = player.dodge <= 0.0
	Input.action_release("dodge")

	# The jump leaves the ground, cannot be repeated in the air and ends on the feet.
	await _frames(30)
	var level := player.position.y
	var top := level
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	for i in 80:
		await physics_frame
		if i == 20:
			Input.action_press("jump")
		elif i == 22:
			Input.action_release("jump")
		top = maxf(top, player.position.y)
	var jumped: bool = top - level > 1.0 and top - level < 1.4 and player.is_on_floor() and absf(player.position.y - level) < 0.1

	# The wheel brings the camera closer and never goes past the player.
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var far: float = rig.spring_length
	for i in 20:
		Input.parse_input_event(wheel.duplicate())
		await physics_frame
	await _frames(60)
	var zooms: bool = far > 6.0 and absf(rig.spring_length - rig.NEAREST) < 0.1
	rig.reach = far

	# Walking follows the camera: after a quarter turn, forward is west.
	start = player.position
	rig.rotation.y = PI / 2
	Input.action_press("move_forward")
	await _frames(20)
	var follows_view := player.position.x < start.x - 1.0 and absf(player.position.z - start.z) < 0.2
	var faces_way: bool = absf(angle_difference(player.model.rotation.y, -PI / 2)) < 0.2 and animation.assigned_animation == "sprint"
	Input.action_release("move_forward")

	var yaw := rig.rotation.y
	Input.action_press("camera_right")
	await _frames(20)
	Input.action_release("camera_right")
	var turns := rig.rotation.y < yaw - 0.3

	# Moving the mouse is enough to turn, until Esc frees the pointer.
	yaw = rig.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(200, 0)
	Input.parse_input_event(motion)
	for i in 3:
		await process_frame
	var mouse_turns := rig.rotation.y < yaw - 0.3
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	for i in 3:
		await process_frame
	var paused_game := paused
	yaw = rig.rotation.y
	Input.parse_input_event(motion.duplicate())
	for i in 3:
		await process_frame
	var pointer_freed := rig.rotation.y > yaw - 0.3 and paused_game
	root.get_node("UI").close_menu()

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
		single_roll = single_roll, follows_view = follows_view, faces_way = faces_way, turns = turns,
		jumped = jumped, zooms = zooms, mouse_turns = mouse_turns, pointer_freed = pointer_freed, above_ground = above_ground,
	}
	print(results)
	quit(1 if false in results.values() else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
