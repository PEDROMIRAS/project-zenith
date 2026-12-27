extends SceneTree


func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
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

	# The eastern cliff must stop the player.
	player.position = Vector3(40, 1, 10)
	for i in 120:
		await physics_frame
	var blocked := player.position.x < 70.0 and player.is_on_floor()

	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await physics_frame

	var enemy: CharacterBody3D = main.get_node("Creature1")
	player.position = Vector3(0, 0, 10)
	enemy.position = Vector3(1.2, 0, 10)
	player.facing = Vector3.LEFT
	player.attack()
	var missed_behind: bool = enemy.health == 3

	player.facing = Vector3.RIGHT
	player.attack()
	var hit: bool = enemy.health == 2

	for i in 180:
		await physics_frame
	var hurt: bool = player.health < player.MAX_HEALTH

	Input.action_press("attack")
	for i in 180:
		await physics_frame
	Input.action_release("attack")
	var killed := not is_instance_valid(enemy)

	player.take_damage(player.health)
	for i in 3:
		await process_frame
	var restarted := not is_instance_valid(main) and current_scene != null

	var results := {
		on_ground = on_ground, moved = moved, blocked = blocked, missed_behind = missed_behind,
		hit = hit, hurt = hurt, killed = killed, restarted = restarted,
	}
	print(results)
	quit(1 if false in results.values() else 0)
