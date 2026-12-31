extends SceneTree

var game: Node
var ui: Node
var player: CharacterBody3D


func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	ui = root.get_node("UI")
	change_scene_to_file("res://main.tscn")
	await _begin()

	# Everything hidden in the valley can be reached: on the ground and not inside anything.
	var found := current_scene.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Pickup"))
	var reachable: bool = found.size() >= 10
	var space := player.get_world_3d().direct_space_state
	for thing: Node3D in found:
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = SphereShape3D.new()
		query.shape.radius = 0.4
		query.transform.origin = thing.position + Vector3.UP * 0.9
		var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(thing.position + Vector3.UP, thing.position + Vector3.DOWN))
		if not space.intersect_shape(query).is_empty() or below.is_empty() or absf(below.position.y - thing.position.y) > 0.3:
			reachable = false
			print(thing.id, " cannot be reached at ", thing.position)

	# Picking up, and keeping it in the save.
	var apple: Node = found.filter(func(n: Node) -> bool: return n.item == "apple")[0]
	var id: String = apple.id
	apple.interact()
	var picked: bool = game.items == { "apple": 1 } and id in game.taken
	game.save()
	game.load_save()
	var kept: bool = game.items == { "apple": 1 } and game.taken == [id]

	# An item is only spent if nothing interrupts it.
	player.health = 3
	player.use("apple")
	await _frames(10)
	player.take_damage(1)
	await _frames(70)
	var interrupted: bool = player.health == 2 and game.items == { "apple": 1 }
	player.use("apple")
	await _frames(70)
	var eaten: bool = player.health == 3 and game.items.is_empty()
	game.add_item("oil")
	player.use("oil")
	await _frames(70)
	var oiled: bool = player.oil > 50.0 and game.items.is_empty()

	# The bag holds a few of each; the chest, all that is left in it, also after loading. A click takes one across.
	game.items = { apple = 7 }
	var stored: bool = not game.fits("apple") and game.move_item("apple", true, 999) == 7 and game.items.is_empty()
	stored = stored and game.move_item("apple", false, 999) == game.STACK and game.stored == { "apple": 2 }
	stored = stored and game.move_item("apple", false) == 0
	game.save()
	game.load_save()
	stored = stored and game.stored == { "apple": 2 } and game.items == { "apple": 5 }
	var chest: Node3D = current_scene.get_node("Chest1")
	chest.interact()
	await _frames(40)
	var lid: Node3D = chest.get_node("Lid")
	stored = stored and lid.rotation.x < -1.5
	ui.bag_body.find_children("*", "Button", true, false)[0].pressed.emit()
	await _frames(3)
	stored = stored and game.stored == { "apple": 3 } and game.items == { "apple": 4 }
	ui.close_menu()
	await _frames(40)
	stored = stored and absf(lid.rotation.x) < 0.01 and not paused
	game.items = {}

	# The bag tells about what it holds.
	game.add_item("letter")
	ui.inventory()
	await _frames(3)
	var listed: bool = ui.bag.is_visible_in_tree() and "La letra es tuya" in ui.item_text.text and ui.item_model.mesh != null
	ui.close_menu()

	# In through the door, on a floor, and out again.
	await _use("Door2")
	var inside: bool = player.position.y < game.UNDERGROUND and player.is_on_floor() and ui.area == "El Rescoldo"
	await _use("Door1")
	var outside: bool = player.position.y > game.UNDERGROUND and player.is_on_floor() and ui.area == "Aldea de Alba"

	# Without light there is no bed; with it, one more point of life and waking up beside it.
	await _use("Door2")
	var before: int = game.max_health()
	game.light = 9
	current_scene.get_node("Bed1").interact()
	await _frames(3)
	var unpaid: bool = ui.options.get_child(0).disabled
	ui.chosen.emit(1)
	await _frames(3)
	game.light = 30
	current_scene.get_node("Bed1").interact()
	await _frames(3)
	ui.chosen.emit(0)
	await _frames(100)
	var dreams: bool = ui.in_dialogue and ui.speaker.text == "Sueñas"
	for i in game.DREAMS[0].size():
		ui.advanced.emit()
	await _begin()
	await _frames(100)
	var slept: bool = game.light == 20 and player.health == before + 1 and player.position.distance_to(game.BED_PLACE) < 0.5 and player.is_on_floor() and not ui.full_screen

	# Falling loses the comfort but the bed is still where one wakes up.
	player.take_damage(player.health)
	await _begin()
	var back: bool = player.health == before and player.position.distance_to(game.BED_PLACE) < 0.5
	DirAccess.remove_absolute(game.save_path)

	# What walks in the valley, right above, does not reach down here.
	current_scene.get_node("Creature1").global_position = Vector3(game.BED_PLACE.x, 0.2, game.BED_PLACE.z + 1.0)
	player.mercy = 0.0
	await _frames(90)
	var sheltered: bool = player.health == before

	var checks := {
		reachable = reachable, picked = picked, kept = kept, interrupted = interrupted, eaten = eaten, oiled = oiled, stored = stored, listed = listed,
		inside = inside, outside = outside, unpaid = unpaid, dreams = dreams, slept = slept, back = back, sheltered = sheltered,
	}
	print(checks)
	quit(1 if false in checks.values() else 0)


func _use(door: String) -> void:
	current_scene.get_node(door).interact()
	await _frames(130)


func _begin() -> void:
	await scene_changed
	await _frames(20)
	player = current_scene.get_node("Player")


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
