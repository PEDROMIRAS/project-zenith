extends SceneTree


func _initialize() -> void:
	# Autoloads enter the tree with the first frame.
	await process_frame
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var main: Node = current_scene
	var game: Node = root.get_node("Game")
	var player: CharacterBody3D = main.get_node("Player")
	await _frames(30)
	var on_ground := player.is_on_floor()

	var start := player.position.x
	Input.action_press("move_right")
	await _frames(30)
	var moved := player.position.x > start + 1.0

	# The eastern cliff must stop the player.
	player.position = Vector3(40, 1, 10)
	await _frames(120)
	var blocked := player.position.x < 70.0 and player.is_on_floor()
	Input.action_release("move_right")
	await _frames(20)

	var enemy: CharacterBody3D = main.get_node("Creature1")
	player.position = Vector3(0, 0, 22)
	enemy.position = Vector3(1.2, 0, 22)
	enemy.stun = 60.0
	player.facing = Vector3.LEFT
	player.attack()
	await _frames(30)
	var missed_behind: bool = enemy.health == enemy.MAX_HEALTH

	# The blow lands when the edge arrives, not when the button is pressed.
	player.position = Vector3(0, 0, 22)
	player.facing = Vector3.RIGHT
	player.combo = -1
	player.since_swing = 1.0
	player.attack()
	var takes_time: bool = enemy.health == enemy.MAX_HEALTH
	await _frames(20)
	var hit: bool = enemy.health == enemy.MAX_HEALTH - 1
	var pushed := enemy.position.x > 1.25

	# Left alone it attacks, and a second blow cannot follow at once.
	await _frames(60)
	enemy.position = Vector3(1.0, 0, 22)
	player.position = Vector3(0, 0, 22)
	enemy.stun = 0.0
	for i in 240:
		await physics_frame
		if player.health < game.max_health():
			break
	var hurt: bool = player.health == game.max_health() - 1
	player.take_damage(1)
	var mercy: bool = player.health == game.max_health() - 1

	# Holding the button chains the three blows and leaves light behind.
	await _frames(30)
	Input.action_press("attack")
	var blows := {}
	for i in 240:
		await physics_frame
		blows[player.combo] = true
	Input.action_release("attack")
	var killed: bool = not is_instance_valid(enemy) or not enemy.is_in_group("enemies")
	var combo := blows.has(0) and blows.has(1) and blows.has(2)
	await _frames(60)
	var light: bool = game.light == 12

	# The flask heals, once per drink.
	player.health = 1
	Input.action_press("drink")
	await _frames(3)
	Input.action_release("drink")
	await _frames(70)
	var drank: bool = player.health == 4 and player.flasks == game.max_flasks() - 1

	var results := {
		on_ground = on_ground, moved = moved, blocked = blocked, missed_behind = missed_behind, takes_time = takes_time,
		hit = hit, pushed = pushed, hurt = hurt, mercy = mercy, killed = killed, combo = combo, light = light, drank = drank,
	}
	print(results)
	quit(1 if false in results.values() else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
