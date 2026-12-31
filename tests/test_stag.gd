extends SceneTree
# The withered stag: it charges whoever stands still, misses whoever rolls aside, and a tree in its way leaves it dazed.

const HERE := Vector3(0, 0, 22)

var player: CharacterBody3D
var stag: CharacterBody3D
var data: Object


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	game.new_game()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	player = current_scene.get_node("Player")
	data = current_scene.get_node("Terrain3D").data
	await _frames(30)
	var most: int = player.health

	# Those of the deep forest stand on its ground, calm.
	var wild := get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.name.begins_with("Stag"))
	var placed := wild.size() == 5
	for one: CharacterBody3D in wild:
		placed = placed and one.is_on_floor() and one.state == one.State.CALM and one.position.z < -360.0 and absf(one.position.y - data.get_height(one.position)) < 0.4
	for enemy in get_nodes_in_group("enemies"):
		if enemy.name != "Boss":
			enemy.free()

	# From far away it does nothing; near, it comes, warns and charges, once per blow.
	_bring(25.0)
	await _frames(60)
	var calm: bool = stag.state == stag.State.CALM
	stag.free()
	_bring(10.0)
	await _until(stag.State.READY)
	var warned := 0
	while stag.state == stag.State.READY and warned < 200:
		warned += 1
		await physics_frame
	await _until(stag.State.SKID)
	var charges: bool = warned > 40 and player.health == most - stag.CHARGE_DAMAGE

	# Rolling aside at the last moment avoids it, and it runs past.
	_bring(10.0)
	await _until(stag.State.CHARGE)
	for i in 60:
		if stag.position.distance_to(player.position) < 5.0:
			break
		await physics_frame
	player.facing = Vector3.RIGHT
	player.dodge = player.DODGE_TIME
	await _until(stag.State.SKID)
	var dodged: bool = player.health == most and stag.position.z > player.position.z + 2.0

	# A trunk between the two stops it for a good while.
	_bring(10.0)
	await _until(stag.State.CHARGE)
	var trunk := _trunk(HERE + Vector3(0, 0, -3))
	await _until(stag.State.DAZED)
	await _frames(100)
	var crashes: bool = stag.state == stag.State.DAZED and player.health == most
	trunk.free()

	# Side by side it uses the antlers, and then goes away to charge again.
	_bring(2.0)
	await _until(stag.State.GORE)
	await _until(stag.State.FLEE)
	var gores: bool = player.health == most - 1
	await _until(stag.State.READY)
	var again: bool = stag.position.distance_to(player.position) > stag.CHARGE_FROM

	# Any blow breaks its warning; once it runs, only a strong one.
	stag.take_damage(1, Vector3.BACK)
	var broken: bool = stag.state == stag.State.DAZED
	await _until(stag.State.CHARGE)
	stag.take_damage(1, Vector3.BACK)
	var goes_on: bool = stag.state == stag.State.CHARGE
	stag.take_damage(1, Vector3.BACK * 1.7)
	var stopped: bool = stag.state == stag.State.DAZED

	# It falls, leaves its light and the earth takes it.
	stag.take_damage(stag.MAX_HEALTH, Vector3.BACK)
	var falls: bool = not stag.is_in_group("enemies") and current_scene.get_children().any(func(n: Node) -> bool: return "amount" in n and n.amount == stag.LIGHT)
	await _frames(300)
	falls = falls and not is_instance_valid(stag)

	var results := {
		placed = placed, calm = calm, charges = charges, dodged = dodged, crashes = crashes, gores = gores, again = again,
		broken = broken, goes_on = goes_on, stopped = stopped, falls = falls,
	}
	print(results)
	quit(1 if false in results.values() else 0)


# A new stag north of the player, looking at them, and the player unhurt.
func _bring(distance: float) -> void:
	if is_instance_valid(stag):
		stag.free()
	player.health = root.get_node("Game").max_health()
	player.mercy = 0.0
	player.dodge = 0.0
	player.velocity = Vector3.ZERO
	player.position = _ground(HERE)
	stag = load("res://withered_stag.tscn").instantiate()
	stag.position = _ground(HERE + Vector3(0, 0, -distance))
	current_scene.add_child(stag)
	stag.rotation.y = 0.0


func _ground(spot: Vector3) -> Vector3:
	return Vector3(spot.x, data.get_height(spot) + 0.05, spot.z)


func _trunk(spot: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.height = 6.0
	body.add_child(shape)
	body.position = _ground(spot)
	current_scene.add_child(body)
	return body


func _until(state: int) -> void:
	for i in 600:
		if stag.state == state:
			return
		await physics_frame
	print("stuck in ", stag.state, " waiting for ", state, " at ", stag.position, " player ", player.position)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
