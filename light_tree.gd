extends StaticBody3D

# The land is withered up to this distance from the tree.
const BLIGHT := 72.0
# How far the healing wave travels.
const RADIUS := 100.0
const RESTORE_TIME := 6.0
# Width of the soft border in the shader; starting behind it withers the tree itself too.
const EDGE := 3.0
const DEAD_MIST := Color(0.2, 0.12, 0.32)
# How thick the mist lies on the floor of the temple, withered and healed.
const THICK := 0.035
const THIN := 0.006
const LIVE_MIST := Color(0.5, 0.6, 0.72)
const OLD_MIST := Color(1.0, 0.72, 0.36)

var restored := false
var radius := -EDGE
# How close the camera is to the tree, how withered the land looks from there and whether it is seen as it was,
# in a memory; grading.gd reads the three.
var near := 0.0
var gloom := 0.0
var memory := 0.0

@onready var withering: ShaderMaterial = $Withering.material_override
@onready var mist: FogMaterial = $"../TempleMist".material
@onready var environment: Environment = get_world_3d().environment


func _ready() -> void:
	withering.set_shader_parameter("center", global_position)
	withering.set_shader_parameter("blight", BLIGHT)
	withering.set_shader_parameter("max_radius", RADIUS)
	if Game.tree_restored:
		restored = true
		radius = RADIUS
		$Canopy.show()
		$Motes.emitting = true
		$Light.light_energy = 3.0
		_offer()
		get_tree().call_group.call_deferred("dark_roots", "queue_free")


func _process(delta: float) -> void:
	if not restored and get_tree().get_nodes_in_group("quest_target").is_empty():
		_restore()
	# Sky and mist darken as the camera enters the withered land.
	var offset := get_viewport().get_camera_3d().global_position - global_position
	near = 1.0 - smoothstep(BLIGHT - 25.0, BLIGHT + 10.0, Vector2(offset.x, offset.z).length())
	gloom = near * clampf(1.0 - radius / RADIUS, 0.0, 1.0)
	mist.density = lerpf(THICK, THIN, clampf(radius / RADIUS, 0.0, 1.0))
	environment.fog_light_color = LIVE_MIST.lerp(DEAD_MIST, gloom).lerp(OLD_MIST, memory)
	withering.set_shader_parameter("gloom", gloom)
	Sound.ambience(gloom, delta)
	withering.set_shader_parameter("radius", radius)


func _restore() -> void:
	restored = true
	Game.tree_restored = true
	Game.save()
	get_tree().call_group("packs", "wake")
	Sound.play("bloom")
	UI.victory("La luz ha vuelto")
	$Canopy.show()
	$Canopy.scale = Vector3.ONE * 0.01
	$Motes.emitting = true
	var camera_rig := get_viewport().get_camera_3d().get_parent()
	if global_position.distance_to(camera_rig.global_position) < BLIGHT:
		camera_rig.show_place(global_position, deg_to_rad(12), 3.0)
	var tween := create_tween().set_parallel()
	tween.tween_property($Canopy, "scale", Vector3.ONE, 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property($Light, "light_energy", 3.0, 2.0)
	tween.tween_property(self, "radius", RADIUS, RESTORE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for root in get_tree().get_nodes_in_group("dark_roots"):
		# Each root dies as the wave reaches it.
		var delay := RESTORE_TIME * sqrt(minf(global_position.distance_to(root.global_position) / RADIUS, 1.0))
		tween.tween_property(root, "scale", Vector3.ONE * 0.01, 0.6).set_delay(delay)
		tween.tween_callback(root.queue_free).set_delay(delay + 0.6)
	tween.chain().tween_callback(_offer)


# Healed, it can be touched until it has given what it keeps.
func _offer() -> void:
	$Withering.hide()
	if not Game.has_slash:
		add_to_group("talkers")


func invitation() -> String:
	return "Tocar el árbol"


func interact() -> void:
	remove_from_group("talkers")
	add_child(preload("res://memory.gd").new())
