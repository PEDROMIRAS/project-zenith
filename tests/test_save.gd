extends SceneTree

var game: Node
var player: CharacterBody3D


func _initialize() -> void:
	# Autoloads enter the tree with the first frame.
	await process_frame
	game = root.get_node("Game")
	var apart: bool = game.save_path != "user://partida.json" and game.get("settings_path") not in [null, "user://ajustes.cfg"]
	if game.has_save():
		DirAccess.remove_absolute(game.save_path)
	change_scene_to_file("res://main.tscn")
	await _begin()
	var starts_away := player.position.distance_to(game.REST_PLACE) > 10.0

	# Upgrades need enough light, and there is a last level.
	game.light = 100
	var bought: bool = game.buy("sword") and game.light == 20 and game.damage() == 2
	var too_dear: bool = not game.buy("sword") and game.light == 20
	game.light = 1000
	var last: bool = game.buy("sword") and not game.buy("sword") and game.price("sword") == -1

	# Falling leaves the light behind and wakes the player by the brazier, healed.
	game.light = 70
	player.position = Vector3(3, 0.1, 20)
	await _frames(20)
	var fell_at := player.position
	player.flasks = 0
	player.take_damage(player.health)
	await _begin()
	var back := player.position.distance_to(game.REST_PLACE) < 1.0
	var healed: bool = player.health == game.max_health() and player.flasks == game.max_flasks()
	var lost: bool = game.light == 0 and game.lost_light == 70 and game.lost_place.distance_to(fell_at) < 1.0

	# Everything comes back from the file.
	game.quest = game.Quest.ACTIVE
	game.has_slash = true
	game.gorge_open = true
	game.save()
	game.new_game()
	var cleared: bool = not game.has_slash and not game.gorge_open and game.damage() == 1 and game.lost_light == 0
	var loaded: bool = game.load_save() and game.has_slash and game.gorge_open and game.damage() == 3 and game.lost_light == 70 and game.quest == game.Quest.ACTIVE

	# Walking over the lost light recovers it, without the bonus of the charm.
	game.levels.charm = 1
	player.position = game.lost_place
	await _frames(60)
	var recovered: bool = game.light == 70 and game.lost_light == 0

	# Closing the window saves, but not with the player on the ground: the file would keep the light that was lost.
	game.light = 71
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var closes: bool = game.load_save() and game.light == 71
	var health: int = player.health
	game.light = 72
	player.health = 0
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	player.health = health
	closes = closes and game.load_save() and game.light == 71

	# A save from before the power opens without it.
	FileAccess.open(game.save_path, FileAccess.WRITE).store_string('{ "light": 5, "tree_restored": true }')
	var old: bool = game.load_save() and game.tree_restored and not game.has_slash and not game.gorge_open and game.light == 5

	# A broken file must not break the game.
	FileAccess.open(game.save_path, FileAccess.WRITE).store_string("{ roto")
	var survives: bool = not game.load_save() and game.light == 0
	DirAccess.remove_absolute(game.save_path)

	# With a folder in its place the save cannot be written, and the player is told.
	var toasts: Control = root.get_node("UI").toasts
	var told := toasts.get_child_count()
	DirAccess.make_dir_absolute(game.save_path)
	game.save()
	var warns := toasts.get_child_count() > told
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".new")

	# With the tree restored the beast is gone and the roots too.
	game.tree_restored = true
	change_scene_to_file("res://main.tscn")
	await _begin()
	var stays_dead: bool = not current_scene.has_node("Boss") and current_scene.get_node("LightTree").restored and get_nodes_in_group("dark_roots").is_empty()

	var results := {
		apart = apart, starts_away = starts_away, bought = bought, too_dear = too_dear, last = last, back = back, healed = healed, lost = lost,
		cleared = cleared, loaded = loaded, recovered = recovered, survives = survives, old = old, stays_dead = stays_dead, closes = closes, warns = warns,
	}
	print(results)
	quit(1 if false in results.values() else 0)


func _begin() -> void:
	await scene_changed
	await _frames(20)
	player = current_scene.get_node("Player")


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
