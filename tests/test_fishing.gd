extends SceneTree
# Fishing in the lake and in the pool: where it is offered, the bite, the fight and what is won.

const SHORE := Vector3(-13.5, 0, -69)

var player: CharacterBody3D
var fishing: Node3D
var ui: Node
var game: Node


func _initialize() -> void:
	await process_frame
	seed(4)
	game = root.get_node("Game")
	ui = root.get_node("UI")
	game.new_game()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	player = current_scene.get_node("Player")
	fishing = player.fishing
	await _frames(30)
	var dry: bool = ui.talker != fishing and not fishing.is_in_group("talkers")
	await _stand(Vector3(-17, 0, 86))
	var pool: bool = ui.talker == fishing and absf(fishing.place.y - game.POOL_WATER) < 0.01
	await _stand(SHORE)
	var lake: bool = ui.talker == fishing and ui.prompt.visible and absf(fishing.place.y - game.WATER) < 0.01

	# With a full bag, or an enemy near, there is no fishing.
	game.items = { fish = game.STACK }
	fishing.interact()
	var full: bool = fishing.state == fishing.IDLE
	game.items = {}
	var enemy: Node3D = current_scene.get_node("Creature1")
	var lair := enemy.position
	enemy.position = player.position + Vector3(5, 0, 0)
	enemy.stun = 60.0
	await _frames(3)
	var wary: bool = not fishing.is_in_group("talkers")
	enemy.position = lair
	await _frames(3)

	# The line is cast and nobody walks meanwhile. A bite that is not struck is lost, and another comes.
	var from := player.position
	fishing.interact()
	Input.action_press("move_right")
	var bites: bool = await _until(fishing.BITE)
	var warned: bool = ui.prompt_text.text.begins_with("¡Ha picado!") and ui.fishing_bar.visible
	bites = bites and await _until(fishing.WAIT) and await _until(fishing.BITE)
	Input.action_release("move_right")
	var still := player.position.distance_to(from) < 0.2
	await _tap("jump")
	var hooked: bool = fishing.state == fishing.REEL and ui.fishing_bar.icon.visible

	# Who does nothing loses it; who follows it takes it home, and the button that was held gives no blow at the end.
	var idle: bool = await _until(fishing.IDLE) and game.items.is_empty()
	fishing.interact()
	await _until(fishing.BITE)
	await _tap("attack")
	for i in 60 * 40:
		if fishing.state != fishing.REEL:
			break
		_pull(_chases())
		await physics_frame
	var caught: bool = fishing.state == fishing.SHOW and game.items == { fish = 1 }
	_pull(true)
	await _frames(150)
	var quiet: bool = fishing.state == fishing.SHOW and player.swing.is_empty()
	_pull(false)
	await _frames(5)
	quiet = quiet and fishing.state == fishing.IDLE and player.swing.is_empty() and not fishing.rod.visible and not fishing.catch.visible

	# A blow cuts it short, and the button takes the line back before the bite.
	fishing.interact()
	await _until(fishing.WAIT)
	player.take_damage(1)
	var cut: bool = fishing.state == fishing.IDLE and not fishing.rod.visible
	await _frames(60)
	fishing.interact()
	await _until(fishing.WAIT)
	await _tap("interact")
	await _frames(3)
	var leaves: bool = fishing.state == fishing.IDLE and game.items == { fish = 1 }

	# Neither a gift nor impossible: with the reflexes of a person most are caught, and holding or letting go, almost none.
	fishing.set_physics_process(false)
	var rates := [_rate(16), _rate(-1), _rate(-2)]
	print("CHECK caught with reflexes, never pulling, always pulling: ", rates)
	var fair: bool = rates[0] > 0.6 and rates[0] < 0.98 and rates[1] < 0.12 and rates[2] < 0.12

	var results := {
		dry = dry, pool = pool, lake = lake, full = full, wary = wary, bites = bites, warned = warned, still = still, hooked = hooked,
		idle = idle, caught = caught, quiet = quiet, cut = cut, leaves = leaves, fair = fair,
	}
	print(results)
	quit(1 if false in results.values() else 0)


# The part of 300 fights won by someone who sees everything late, this many frames; -1 never pulls and -2 always does.
func _rate(late: int) -> float:
	var wins := 0
	for n in 300:
		fishing._hook()
		var seen := []
		while fishing.won > 0.0 and fishing.won < 1.0:
			seen.append(_chases())
			fishing.fight(1.0 / 60, late == -2 or late >= 0 and seen.size() > late and seen[-1 - late])
		wins += int(fishing.won >= 1.0)
	fishing.stop()
	return wins / 300.0


# Whether to pull now: the middle of the zone, a moment from now, would be below the fish.
func _chases() -> bool:
	return fishing.zone + fishing.ZONE / 2 + fishing.speed * 0.35 < fishing.fish


func _pull(on: bool) -> void:
	if on:
		Input.action_press("attack")
	else:
		Input.action_release("attack")


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(1)


func _stand(place: Vector3) -> void:
	place.y = current_scene.get_node("Terrain3D").data.get_height(place) + 0.1
	player.position = place
	await _frames(40)


func _until(state: int) -> bool:
	for i in 60 * 12:
		if fishing.state == state:
			await _frames(1)
			return true
		await physics_frame
	return false


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
