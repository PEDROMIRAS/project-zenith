extends Node3D
# Fishing from the shore of the lake or of the pool. It offers itself like a neighbour does while the player stands by the
# water: the line is cast, the fish bites and has to be struck in time, and then kept inside the zone until it tires.
# fishing_bar.gd draws the fight.

enum { IDLE, CAST, WAIT, BITE, REEL, SHOW }

# How far from the player the line falls, and how much water it needs.
const NEAR := 3
const FAR := 7
const DEPTH := 0.4
const CAST_TIME := 0.9
const STRIKE_TIME := 1.0
const SHOW_TIME := 1.8
# The fight, from 0 at the bottom to 1 at the top: how tall the zone is, how hard it is pulled up or falls, how fast the
# fish swims, and what is won and lost each second.
const ZONE := 0.3
const PULL := 1.5
const DART := 0.5
const GAIN := 0.2
const LOSS := 0.15
const START := 0.35
const ROD := 2.3
const PULLS := ["interact", "attack", "jump"]

var state := IDLE
# What is left of the state.
var time := 0.0
# Where the line falls.
var place := Vector3.INF
# The bottom of the zone and its speed, the fish, where it goes and for how long, and how near it is to being caught.
var zone := 0.0
var speed := 0.0
var fish := 0.0
var goal := 0.0
var goal_time := 0.0
var won := 0.0
var tilt := 0.0
var data: Object

var grip := Node3D.new()
var rod := MeshInstance3D.new()
var line := MeshInstance3D.new()
var bob := MeshInstance3D.new()
var catch := MeshInstance3D.new()

@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	top_level = true
	rod.mesh = CylinderMesh.new()
	rod.mesh.top_radius = 0.004
	rod.mesh.bottom_radius = 0.014
	rod.mesh.height = ROD
	rod.mesh.material = load("res://props/fir_bark.tres")
	bob.mesh = SphereMesh.new()
	bob.mesh.radius = 0.07
	bob.mesh.height = 0.14
	bob.mesh.material = StandardMaterial3D.new()
	bob.mesh.material.albedo_color = Color("a8322c")
	line.mesh = ImmediateMesh.new()
	line.material_override = StandardMaterial3D.new()
	line.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.material_override.albedo_color = Color("cfc8b8")
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	catch.mesh = load("res://props/meshes/item_fish.res")
	# Hanging from its mouth.
	catch.rotation.z = -PI / 2
	for thing: Node3D in [rod, line, bob, catch]:
		thing.top_level = true
		thing.hide()
		add_child(thing)
	(func() -> void: player.model.hold(grip, "hand_r")).call_deferred()


func invitation() -> String:
	return { IDLE: "Pescar", WAIT: "Recoger el sedal", BITE: "¡Ha picado! Tira", REEL: "Mantén para subir, suelta para bajar" }.get(state, "")


func interact() -> void:
	if state != IDLE:
		return
	if not Game.fits("fish"):
		UI.toast("No te caben más peces. Deja alguno en un cofre.")
		return
	player.begin_fishing((place - player.global_position).slide(Vector3.UP).normalized())
	_go(CAST, CAST_TIME)
	Sound.play("swing", player.global_position, 1.3)


# Also when a blow cuts it short.
func stop() -> void:
	state = IDLE
	for thing: Node3D in [rod, line, bob, catch]:
		thing.hide()


func _go(next: int, seconds := 0.0) -> void:
	state = next
	time = seconds


func _physics_process(delta: float) -> void:
	if state == IDLE:
		_offer()
		return
	time -= delta
	var tapped := PULLS.any(func(key: String) -> bool: return Input.is_action_just_pressed(key))
	var held := PULLS.any(func(key: String) -> bool: return Input.is_action_pressed(key))
	match state:
		CAST:
			if time <= 0.0:
				_splash(10)
				_go(WAIT, randf_range(2.0, 6.0))
		WAIT:
			if tapped:
				_leave()
			elif time <= 0.0:
				_splash(16)
				_go(BITE, STRIKE_TIME)
		BITE:
			if tapped:
				_hook()
			elif time <= 0.0:
				_go(WAIT, randf_range(2.0, 6.0))
		REEL:
			fight(delta, held)
			if won >= 1.0:
				_land()
			elif won <= 0.0:
				UI.toast("El pez se ha soltado")
				_leave()
		SHOW:
			if time <= 0.0:
				_leave()
	if state != IDLE:
		_draw_rod(delta)


# Nobody fishes with an enemy at their back.
func _offer() -> void:
	place = _water()
	var free: bool = place != Vector3.INF and player.is_on_floor() and player.health > 0 \
			and not get_tree().get_nodes_in_group("enemies").any(func(e: Node3D) -> bool: return e.global_position.distance_to(player.global_position) < player.DANGER)
	if free:
		# Anything else within reach is nearer than this.
		global_position = player.global_position + (place - player.global_position).slide(Vector3.UP).normalized() * 2.4
		add_to_group("talkers")
	elif is_in_group("talkers"):
		remove_from_group("talkers")


# The nearest deep water towards the middle of the lake or of the pool.
func _water() -> Vector3:
	if data == null:
		data = player.get_node("../Terrain3D").data
	var here := player.global_position
	for basin in [[Game.LAKE, Game.LAKE_RADIUS, Game.WATER], [Game.POOL, Game.POOL_RADIUS, Game.POOL_WATER]]:
		var way := Vector3(basin[0].x - here.x, 0, basin[0].y - here.z)
		# Neither from the water itself nor from the top of a rock.
		if way.length() > basin[1] + FAR or here.y < basin[2] - 0.3 or here.y > basin[2] + 2.5:
			continue
		for far in range(NEAR, FAR + 1):
			var at := here + way.normalized() * far
			if data.get_height(at) < basin[2] - DEPTH:
				return Vector3(at.x, basin[2], at.z)
	return Vector3.INF


func _hook() -> void:
	zone = 0.0
	speed = 0.0
	fish = ZONE / 2
	goal = fish
	goal_time = 0.6
	won = START
	Sound.play("roll", player.global_position, 1.3)
	_go(REEL)


# One moment of the fight: the zone rises while a button is held and falls when it is let go.
func fight(delta: float, held: bool) -> void:
	speed += (PULL if held else -PULL) * delta
	zone += speed * delta
	if zone < 0.0 or zone > 1.0 - ZONE:
		zone = clampf(zone, 0.0, 1.0 - ZONE)
		speed *= -0.3
	goal_time -= delta
	if goal_time <= 0.0:
		goal_time = randf_range(0.6, 1.8)
		# Rarely so low that it could be caught without doing anything.
		goal = randf_range(0.12, 1.0)
	fish += clampf((goal - fish) * 3.0, -DART, DART) * delta
	won = clampf(won + (GAIN if inside() else -LOSS) * delta, 0.0, 1.0)


func inside() -> bool:
	return fish >= zone and fish <= zone + ZONE


func _land() -> void:
	Game.add_item("fish")
	Sound.play("pickup")
	UI.toast("%s   (I: inventario)" % Game.ITEMS.fish.title)
	_splash(24)
	_go(SHOW, SHOW_TIME)


# Back to walking, once the button is let go: held, it would be a blow or a jump.
func _leave() -> void:
	if PULLS.any(func(key: String) -> bool: return Input.is_action_pressed(key)):
		if state != SHOW:
			bob.hide()
			line.hide()
			_go(SHOW)
		return
	stop()


func _splash(amount: int) -> void:
	Sound.play("splash", place)
	Game.sparks(place, Color(0.4, 0.5, 0.55), amount, 2.5, 0.3)


# --- what is seen

func _draw_rod(delta: float) -> void:
	var cast := 1.0 - time / CAST_TIME
	# From the horizontal: back over the shoulder and forward to cast, bent by the fish, and up with it.
	var lean: float = { CAST: 2.0 if cast < 0.4 else 0.4, WAIT: 0.45, BITE: 0.25, REEL: 0.85 + 0.12 * sin(Time.get_ticks_msec() * 0.011), SHOW: 1.2 }[state]
	tilt = lerpf(tilt, lean, 1.0 - exp(-11.0 * delta))
	var way: Vector3 = player.facing * cos(tilt) + Vector3.UP * sin(tilt)
	rod.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), grip.global_position + way * (ROD / 2 - 0.25))
	rod.show()
	var tip := grip.global_position + way * (ROD - 0.25)
	var sag := 0.0
	match state:
		CAST:
			var flown := clampf((cast - 0.45) / 0.55, 0.0, 1.0)
			bob.global_position = (tip + Vector3.DOWN * 0.3).lerp(place, flown) + Vector3.UP * sin(flown * PI) * 1.2
		WAIT:
			sag = 0.5
			bob.global_position = place + Vector3.UP * sin(Time.get_ticks_msec() * 0.002) * 0.02
		BITE:
			bob.global_position = place + Vector3.DOWN * (0.1 + 0.05 * sin(Time.get_ticks_msec() * 0.03))
		REEL:
			var side: Vector3 = player.facing.cross(Vector3.UP)
			bob.global_position = place + side * (fish - 0.5) * 2.0 + Vector3.DOWN * 0.05
		SHOW:
			if bob.visible:
				bob.hide()
				catch.show()
			catch.global_position = tip + Vector3.DOWN * 0.9
	if state != SHOW:
		bob.show()
		line.show()
	var end := bob.global_position if state != SHOW else catch.global_position + Vector3.UP * 0.18
	line.mesh.clear_surfaces()
	line.mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 13:
		var t := i / 12.0
		line.mesh.surface_add_vertex(tip.lerp(end, t) + Vector3.DOWN * sag * sin(t * PI))
	line.mesh.surface_end()
