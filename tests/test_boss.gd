extends SceneTree

var player: CharacterBody3D
var boss: CharacterBody3D


func _initialize() -> void:
	# Autoloads enter the tree with the first frame.
	await process_frame
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var main: Node = current_scene
	player = main.get_node("Player")
	boss = main.get_node("Boss")
	await _frames(30)
	var max_health: int = player.health
	var bar: Control = root.get_node("UI").boss_box
	var asleep: bool = boss.state == boss.State.SLEEP and not bar.visible

	_place(12.0)
	await _frames(5)
	var wakes: bool = boss.state == boss.State.ROAR and bar.visible

	# From afar it charges, and rolling sideways avoids it.
	await _until(boss.State.CHARGE)
	var charges: bool = boss.state == boss.State.CHARGE
	await _frames(55)
	player.facing = Vector3.RIGHT
	player.dodge = player.DODGE_TIME
	await _frames(60)
	var charge_dodged: bool = player.health == max_health

	# A swipe hurts exactly once.
	_place(2.2)
	await _begin(boss.State.SWIPE)
	await _until(boss.State.CHASE)
	var swiped: bool = player.health == max_health - 1

	# Standing still, the shockwave hurts once; rolling through it does not.
	player.health = max_health
	_place(6.0)
	await _begin(boss.State.SLAM)
	await _until(boss.State.CHASE)
	var wave_hurts: bool = player.health == max_health - 1
	player.health = max_health
	_place(6.0)
	await _begin(boss.State.SLAM)
	for i in 120:
		for wave in get_nodes_in_group("shockwaves"):
			if player.global_position.distance_to(wave.global_position) - wave.radius < 1.5 and player.dodge < -0.5:
				player.facing = Vector3.FORWARD
				player.dodge = player.DODGE_TIME
		await physics_frame
		if boss.state == boss.State.CHASE:
			break
	var wave_dodged: bool = player.health == max_health

	# Running away sends it home, healed.
	boss.take_damage(5, Vector3.ZERO)
	player.position = Vector3(0, 11.1, -235)
	await _until(boss.State.SLEEP)
	var gives_up: bool = boss.health == boss.MAX_HEALTH and not bar.visible

	_place(12.0)
	await _until(boss.State.CHASE)
	boss.take_damage((boss.MAX_HEALTH + 1) / 2, Vector3.ZERO)
	var enraged: bool = boss.enraged and boss.state == boss.State.ROAR
	player.health = 99
	_place(3.0)
	await _until(boss.State.CHASE)
	boss.close_attacks = 1
	var waves := 0
	for i in 240:
		for wave in get_nodes_in_group("shockwaves"):
			if not wave.has_meta("counted"):
				wave.set_meta("counted", true)
				waves += 1
		await physics_frame
		if waves > 0 and boss.state == boss.State.CHASE:
			break
	var slams_twice := waves == 2

	# The last blow freezes the world for as long as the beast asks, which is longer than any other blow.
	_place(2.2)
	player.facing = Vector3.FORWARD
	player.mercy = 99.0
	boss.health = 1
	player.attack()
	var frozen := 0
	for i in 90:
		await process_frame
		if Engine.time_scale < 1.0:
			frozen += 1
		elif boss.health <= 0:
			break
	var lingers := frozen >= 20
	var tree: Node = main.get_node("LightTree")
	await _frames(5)
	var falls_first: bool = not tree.restored and not bar.visible
	await _frames(360)
	var dies: bool = tree.restored and not is_instance_valid(boss)

	var results := {
		asleep = asleep, wakes = wakes, charges = charges, charge_dodged = charge_dodged, swiped = swiped,
		wave_hurts = wave_hurts, wave_dodged = wave_dodged, gives_up = gives_up, enraged = enraged, slams_twice = slams_twice,
		falls_first = falls_first, dies = dies, lingers = lingers,
	}
	print(results)
	quit(1 if false in results.values() else 0)


# Puts the beast in its lair and the player in front of it.
func _place(distance: float) -> void:
	boss.global_position = boss.home
	player.global_position = boss.home + Vector3(0, 0.1, distance)
	player.velocity = Vector3.ZERO


func _begin(attack: int) -> void:
	boss._enter(attack)
	await physics_frame


func _until(state: int) -> void:
	for i in 300:
		if boss.state == state:
			return
		await physics_frame


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
