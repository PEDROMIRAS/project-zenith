extends Node
# Autoload "Game": everything that survives a death or a rest, its save file, and the feel of the blows.

enum Quest { NOT_STARTED, ACTIVE, COMPLETED }

const TITLE := "res://title.tscn"
const WORLD := "res://main.tscn"
# By the brazier where Alba watches: where the game resumes and the fallen come back.
const REST_PLACE := Vector3(-2.6, 0.1, -4.6)
# By the fire of Raigal, where Hedra watches.
const DEEP_REST_PLACE := Vector3(-10.4, 4.6, -430.0)
# By the bed of the inn, whose rooms are below the valley (see INSIDE in tools/world.gd).
const BED_PLACE := Vector3(12.8, -59.9, -15.6)
const UNDERGROUND := -30.0
# The surface of the lake, and how far from its middle there is water (LAKE in tools/world.gd).
const WATER := -0.7
const LAKE := Vector2(-34, -78)
const LAKE_RADIUS := 30.0
# The pool of the waterfall: x, z and surface as in tools/world.gd.
const POOL := Vector2(-24.7, 79.2)
const POOL_WATER := 4.0
const POOL_RADIUS := 10.5
# What rises from each kind of ground.
const EARTH := Color(0.5, 0.4, 0.28)
const STONE := Color(0.55, 0.52, 0.48)
# What each level costs; whoever sells it is written in villager.gd, npc.gd and hedra.gd.
const UPGRADES := {
	life = { title = "Vigor", effect = "Más vida máxima", costs = [60, 120, 200] },
	sword = { title = "Filo de la espada", effect = "Cada golpe hace más daño", costs = [80, 200] },
	flasks = { title = "Frasco de savia", effect = "Un trago más entre descansos", costs = [40, 80, 140] },
	charm = { title = "Amuleto de ámbar", effect = "Las criaturas sueltan la mitad más de luz", costs = [90] },
}
# What can be carried. Those with a price are sold by the villagers; size is how big they are drawn on the ground.
# What those that heal do is told by effect().
const ITEMS := {
	apple = { title = "Manzana del valle", text = "Pequeña y ácida. Las últimas del huerto de Elio.", heals = 1, price = 6, size = 2.2 },
	stew = { title = "Guiso de Bruna", text = "Aún humea. Nadie pregunta qué lleva, y nadie deja nada en el cuenco.", heals = 3, price = 15, size = 1.0 },
	oil = { title = "Aceite de brasa", effect = "La espada hace 1 más de daño durante un minuto", text = "Nerea lo destila de corteza quemada. No lo acerques a la cara.", price = 25, size = 1.6 },
	amber = { title = "Ámbar vivo", effect = "Al romperlo libera 40 de luz", text = "Una gota de luz que el árbol lloró y nadie recogió.", light = 40, size = 1.8 },
	fish = { title = "Pez del valle", effect = "Recién pescado", keepsake = true, text = "Frío, brillante y todavía con ganas de volver al agua.", size = 1.0 },
	medallion = { title = "Medio sol de bronce", effect = "Un recuerdo", keepsake = true, text = "Partido por la mitad con un solo golpe. Encaja en tu palma como si la conociera.", size = 1.4 },
	letter = { title = "Carta sin firma", effect = "Un recuerdo", keepsake = true, text = "«Si lees esto, es que has vuelto a olvidar. Empieza por Alba. No le digas que lo sabes.» La letra es tuya.", size = 2.0 },
}
# How many of each the bag holds; what is over goes to a chest.
const STACK := 5
# What has a key of its own, in the order of the screen, and its action.
const QUICK := { flask = "drink", apple = "quick_1", stew = "quick_2", oil = "quick_3", amber = "quick_4" }
const DREAMS := [
	["Un bosque de oro. Tienes las manos hundidas en la corteza, y no duele.", "Una voz sin boca dice tu nombre. Al despertar solo recuerdas que lo decía con cariño."],
	["Cinco figuras de pie ante un altar vacío. Una eres tú. Nadie reza.", "«Si dejáis de nombrarme —dice el altar—, tendré que comer otra cosa.»"],
	["Un árbol arde hacia dentro. Alguien lo sostiene para que no caiga, y se duerme sosteniéndolo.", "Se parece a ti. Se parece demasiado."],
]
const NO_DREAM := ["Duermes sin soñar. No sabías cuánto lo necesitabas."]
# From the village to the way out behind the temple, by how far north they end.
const AREAS := [[-34.0, "Aldea de Alba"], [-225.0, "Bosque del Susurro"], [-318.0, "Templo Marchito"], [-397.0, "Bosque Profundo"], [-458.0, "Raigal"], [-INF, "Bosque Profundo"]]

var save_path := "user://partida.json"
var settings_path := "user://ajustes.cfg"
var light := 0
var levels := { life = 0, sword = 0, flasks = 0, charm = 0 }
var quest := Quest.NOT_STARTED
var tree_restored := false
# The first power: the slash of light.
var has_slash := false
# Whether the roots that close the way out of the valley have been cut.
var gorge_open := false
var lost_light := 0
var lost_place := Vector3.ZERO
# Whether the guardian of the deep forest has spoken to the player.
var met_hedra := false
# Whether the player appears where they last rested instead of at the entrance of the village.
var rested := false
# Where the last rest was: the bed of the inn, the fire of Raigal or, with neither, the brazier.
var at_inn := false
var at_raigal := false
# One more point of life after sleeping in a bed, until the next fall.
var comfort := false
var dreams := 0
# How many of each item the player carries, and what has already been found in the valley.
var items := {}
var taken := []
# What is kept in the chests: all of them open onto the same things.
var stored := {}

var sensitivity := 1.0
var volume := 0.8
var invert_y := false
# The moment for which the world is frozen, or the last one it was.
var freeze: SceneTreeTimer


func _ready() -> void:
	# Tests run with --script and must never touch the real game.
	if "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args():
		# One for each script, so that they can run at once.
		var script := "_".join(Array(OS.get_cmdline_args()).filter(func(a: String) -> bool: return a.ends_with(".gd")).map(func(a: String) -> String: return a.get_file().get_basename()))
		save_path = "user://prueba_%s.json" % script
		settings_path = "user://prueba_%s.cfg" % script
	load_settings()


func max_health() -> int:
	return 5 + levels.life + int(comfort)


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


func add_item(item: String) -> void:
	items[item] = items.get(item, 0) + 1


func fits(item: String) -> bool:
	return items.get(item, 0) < STACK


# Between the bag and the chest, as many as asked and as fit. How many were moved.
func move_item(item: String, to_chest: bool, count := 1) -> int:
	var from := items if to_chest else stored
	var to := stored if to_chest else items
	count = mini(count, from.get(item, 0))
	if not to_chest:
		count = clampi(count, 0, maxi(STACK - to.get(item, 0), 0))
	if count > 0:
		to[item] = to.get(item, 0) + count
		from[item] -= count
		if from[item] == 0:
			from.erase(item)
	return count


func buy_item(item: String) -> bool:
	if light < ITEMS[item].price or not fits(item):
		return false
	light -= ITEMS[item].price
	add_item(item)
	save()
	return true


# Takes one away; false when there was none.
func spend_item(item: String) -> bool:
	if items.get(item, 0) <= 0:
		return false
	items[item] -= 1
	if items[item] == 0:
		items.erase(item)
	return true


# What an item does; life is told as a part of the whole, as in its bar.
func effect(item: String) -> String:
	var about: Dictionary = ITEMS[item]
	return "Cura un %d %% de la vida" % roundi(100.0 * about.heals / max_health()) if about.has("heals") else about.effect


# Light left by a creature.
func earn(amount: int) -> void:
	light += amount * 3 / 2 if levels.charm else amount


func area_at(place: Vector3) -> String:
	if place.y < UNDERGROUND:
		return "El Rescoldo"
	for area in AREAS:
		if place.z > area[0]:
			return area[1]
	return AREAS[-1][1]


# --- resting, falling and saving

func rest(raigal := false) -> void:
	at_inn = false
	at_raigal = raigal
	_wake()


func rest_place() -> Vector3:
	return BED_PLACE if at_inn else DEEP_REST_PLACE if at_raigal else REST_PLACE


func sleep() -> void:
	at_inn = true
	at_raigal = false
	comfort = true
	dreams += 1
	_wake()


func dream() -> Array:
	return DREAMS[dreams] if dreams < DREAMS.size() else NO_DREAM


func _wake() -> void:
	rested = true
	save()
	get_tree().change_scene_to_file(WORLD)


# Dying leaves the light where you fell; dying again before picking it up loses it for good.
func fall(place: Vector3) -> void:
	lost_light = light
	lost_place = place
	light = 0
	comfort = false
	_wake()


func new_game() -> void:
	light = 0
	for upgrade in levels:
		levels[upgrade] = 0
	quest = Quest.NOT_STARTED
	tree_restored = false
	has_slash = false
	gorge_open = false
	met_hedra = false
	lost_light = 0
	rested = false
	at_inn = false
	at_raigal = false
	comfort = false
	dreams = 0
	items = {}
	taken = []
	stored = {}


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save() -> void:
	var data := {
		light = light, levels = levels, quest = quest, tree_restored = tree_restored, has_slash = has_slash, gorge_open = gorge_open, met_hedra = met_hedra,
		lost_light = lost_light, lost_place = [lost_place.x, lost_place.y, lost_place.z],
		at_inn = at_inn, at_raigal = at_raigal, comfort = comfort, dreams = dreams, items = items, taken = taken, stored = stored,
	}
	# Written apart first, so that a cut in the middle never ruins the previous save.
	var file := FileAccess.open(save_path + ".new", FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(data)):
		push_error("the game could not be saved: %s" % error_string(FileAccess.get_open_error()))
		UI.toast("No se ha podido guardar la partida")
		return
	file.close()
	var error := DirAccess.rename_absolute(save_path + ".new", save_path)
	if error:
		push_error("the game could not be saved: %s" % error_string(error))
		UI.toast("No se ha podido guardar la partida")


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
	has_slash = bool(data.get("has_slash", false))
	gorge_open = bool(data.get("gorge_open", false))
	met_hedra = bool(data.get("met_hedra", false))
	lost_light = maxi(0, int(data.get("lost_light", 0)))
	var place: Array = data.get("lost_place", [])
	if place.size() == 3:
		lost_place = Vector3(place[0], place[1], place[2])
	at_inn = bool(data.get("at_inn", false))
	at_raigal = bool(data.get("at_raigal", false))
	comfort = bool(data.get("comfort", false))
	dreams = maxi(0, int(data.get("dreams", 0)))
	for item in ITEMS:
		for kept in [[items, "items"], [stored, "stored"]]:
			var count := int(data.get(kept[1], {}).get(item, 0))
			if count > 0:
				kept[0][item] = count
	taken = Array(data.get("taken", []))
	rested = true
	return true


func load_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	sensitivity = clampf(file.get_value("ajustes", "sensitivity", sensitivity), 0.2, 3.0)
	volume = clampf(file.get_value("ajustes", "volume", volume), 0.0, 1.0)
	invert_y = file.get_value("ajustes", "invert_y", invert_y)
	AudioServer.set_bus_volume_db(0, linear_to_db(volume))


func save_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(volume))
	var file := ConfigFile.new()
	for setting in ["sensitivity", "volume", "invert_y"]:
		file.set_value("ajustes", setting, get(setting))
	file.save(settings_path)


# --- the weight of a blow

# Freezes the world for a moment, in real seconds. A shorter one never cuts a longer one.
func hit_stop(seconds: float) -> void:
	if freeze and freeze.time_left > seconds:
		return
	var mine := get_tree().create_timer(seconds, true, false, true)
	freeze = mine
	Engine.time_scale = 0.05
	await mine.timeout
	if freeze == mine:
		Engine.time_scale = 1.0


# Dust that rises from the ground.
func puff(place: Vector3, color: Color, amount := 6, size := 0.6) -> void:
	var cloud: CPUParticles3D = preload("res://puff.tscn").instantiate()
	cloud.amount = amount
	cloud.color = color
	cloud.scale_amount_min = size * 0.6
	cloud.scale_amount_max = size
	cloud.emission_sphere_radius = size * 0.4
	cloud.initial_velocity_max = 0.6 + size
	get_tree().current_scene.add_child(cloud)
	cloud.global_position = place + Vector3.UP * 0.1
	cloud.finished.connect(cloud.queue_free)
	cloud.restart()


# Splinters of light flying from a blow.
func sparks(place: Vector3, color: Color, amount := 18, speed := 6.0, size := 1.0) -> void:
	var burst: CPUParticles3D = preload("res://sparks.tscn").instantiate()
	burst.amount = amount
	burst.color = color
	burst.scale_amount_min = size * 0.5
	burst.scale_amount_max = size
	burst.initial_velocity_max = speed
	burst.initial_velocity_min = speed * 0.3
	get_tree().current_scene.add_child(burst)
	burst.global_position = place
	burst.finished.connect(burst.queue_free)
	burst.restart()
