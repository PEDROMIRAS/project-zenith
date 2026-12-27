extends SceneTree


func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	var player: CharacterBody3D = main.get_node("Player")
	for i in 30:
		await physics_frame
	var on_ground := player.is_on_floor()

	var key := InputEventKey.new()
	key.physical_keycode = KEY_D
	key.pressed = true
	Input.parse_input_event(key)
	for i in 30:
		await physics_frame
	var moved := player.position.x > 1.0

	# The east wall must stop the player.
	player.position = Vector3(18, 0, 10)
	for i in 120:
		await physics_frame
	var blocked := player.position.x < 19.5 and player.is_on_floor()

	print("on_ground=%s moved=%s blocked=%s" % [on_ground, moved, blocked])
	quit(0 if on_ground and moved and blocked else 1)
