extends Node
# Autoload "Game": everything that survives a death or a rest, its save file, and the feel of the blows.

enum Quest { NOT_STARTED, ACTIVE, COMPLETED }

const TITLE := "res://title.tscn"
const WORLD := "res://main.tscn"
# By the brazier where Alba watches: where the game resumes and the fallen come back.
const REST_PLACE := Vector3(-2.6, 0.1, -4.6)
# What each level costs; whoever sells it is written in villager.gd and npc.gd.
const UPGRADES := {
	life = { title = "Vigor", effect = "Un punto más de vida", costs = [60, 120, 200] },
	sword = { title = "Filo de la espada", effect = "Cada golpe hace más daño", costs = [80, 200] },
	flasks = { title = "Frasco de savia", effect = "Un trago más entre descansos", costs = [40, 80, 140] },
	charm = { title = "Amuleto de ámbar", effect = "Las criaturas sueltan la mitad más de luz", costs = [90] },
}
# From the village to the temple, by how far north they begin.
const AREAS := [[-34.0, "Aldea de Alba"], [-225.0, "Bosque del Susurro"], [-INF, "Templo Marchito"]]

var save_path := "user://partida.json"
var light := 0
var levels := { life = 0, sword = 0, flasks = 0, charm = 0 }
var quest := Quest.NOT_STARTED
var tree_restored := false
var lost_light := 0
var lost_place := Vector3.ZERO
# Whether the player appears by the brazier instead of at the entrance of the village.
var rested := false

var sensitivity := 1.0
var volume := 0.8
var invert_y := false


func _ready() -> void:
	# Tests run with --script and must never touch the real game.
	if "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args():
		save_path = "user://prueba.json"
	load_settings()


func max_health() -> int:
	return 5 + levels.life


func max_flasks() -> int:
	return 2 + levels.flasks


func damage() -> int:
	return 1 + levels.sword


# The price of the next level, or -1 when there is none left.
func price(upgrade: String) -> int:
	var costs: Array = UPGRADES[upgrade].costs
	return costs[levels[upgrade]] if levels[upgrade] < costs.size() else -1


func buy(upgrade: String) -> bool:
	var cost := price(upgrade)
	if cost < 0 or light < cost:
		return false
	light -= cost
	levels[upgrade] += 1
	save()
	return true


# Light left by a creature.
func earn(amount: int) -> void:
	light += amount * 3 / 2 if levels.charm else amount


func area_at(place: Vector3) -> String:
	for area in AREAS:
		if place.z > area[0]:
			return area[1]
	return AREAS[-1][1]


# --- resting, falling and saving

func rest() -> void:
	rested = true
	save()
	get_tree().change_scene_to_file(WORLD)


# Dying leaves the light where you fell; dying again before picking it up loses it for good.
func fall(place: Vector3) -> void:
	lost_light = light
	lost_place = place
	light = 0
	rest()


func new_game() -> void:
	light = 0
	for upgrade in levels:
		levels[upgrade] = 0
	quest = Quest.NOT_STARTED
	tree_restored = false
	lost_light = 0
	rested = false


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save() -> void:
	var data := {
		light = light, levels = levels, quest = quest, tree_restored = tree_restored,
		lost_light = lost_light, lost_place = [lost_place.x, lost_place.y, lost_place.z],
	}
	# Written apart first, so that a cut in the middle never ruins the previous save.
	var file := FileAccess.open(save_path + ".new", FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(data)):
		push_error("the game could not be saved: %s" % error_string(FileAccess.get_open_error()))
		UI.toast("No se ha podido guardar la partida")
		return
	file.close()
	DirAccess.rename_absolute(save_path + ".new", save_path)


# False when there is no save or it cannot be read; the current state is then a new game.
func load_save() -> bool:
	new_game()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path)) if has_save() else null
	if not data is Dictionary:
		return false
	light = maxi(0, int(data.get("light", 0)))
	for upgrade in levels:
		levels[upgrade] = clampi(int(data.get("levels", {}).get(upgrade, 0)), 0, UPGRADES[upgrade].costs.size())
	quest = clampi(int(data.get("quest", 0)), 0, Quest.COMPLETED) as Quest
	tree_restored = bool(data.get("tree_restored", false))
	lost_light = maxi(0, int(data.get("lost_light", 0)))
	var place: Array = data.get("lost_place", [])
	if place.size() == 3:
		lost_place = Vector3(place[0], place[1], place[2])
	rested = true
	return true


func load_settings() -> void:
	var file := ConfigFile.new()
	file.load("user://ajustes.cfg")
	sensitivity = clampf(file.get_value("ajustes", "sensitivity", sensitivity), 0.2, 3.0)
	volume = clampf(file.get_value("ajustes", "volume", volume), 0.0, 1.0)
	invert_y = file.get_value("ajustes", "invert_y", invert_y)
	AudioServer.set_bus_volume_db(0, linear_to_db(volume))


func save_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(volume))
	var file := ConfigFile.new()
	for setting in ["sensitivity", "volume", "invert_y"]:
		file.set_value("ajustes", setting, get(setting))
	file.save("user://ajustes.cfg")


# --- the weight of a blow

# Freezes the world for a moment, in real seconds.
func hit_stop(seconds: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


# Splinters of light flying from a blow.
func sparks(place: Vector3, color: Color, amount := 18, speed := 6.0) -> void:
	var burst: CPUParticles3D = preload("res://sparks.tscn").instantiate()
	burst.amount = amount
	burst.color = color
	burst.initial_velocity_max = speed
	burst.initial_velocity_min = speed * 0.3
	get_tree().current_scene.add_child(burst)
	burst.global_position = place
	burst.finished.connect(burst.queue_free)
	burst.restart()
