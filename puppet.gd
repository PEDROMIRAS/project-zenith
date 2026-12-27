class_name Puppet
extends Node3D
# A 3D character of models/: plays its clips, turns, flashes and holds things.

var overlay := ShaderMaterial.new()
var glowing := false

@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var skeleton: Skeleton3D = $Skeleton3D


func _ready() -> void:
	overlay.shader = preload("res://glow.gdshader")


# Keeps a clip going; calling it every frame is fine.
func loop(clip: String, speed := 1.0, blend := 0.18) -> void:
	if animation.assigned_animation != clip or not animation.is_playing():
		animation.play(clip, blend)
	animation.speed_scale = speed


# Plays a clip once, from the given second.
func act(clip: String, speed := 1.0, from := 0.0, blend := 0.07) -> void:
	animation.stop(true)
	animation.play(clip, blend)
	animation.seek(from, false)
	animation.speed_scale = speed


# Freezes on one moment of a clip.
func pose(clip: String, moment: float) -> void:
	if animation.assigned_animation != clip or animation.speed_scale != 0.0:
		act(clip, 0.0, moment, 0.3)


func face(direction: Vector3, delta := INF) -> void:
	if direction != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-16.0 * delta))


func glow(color: Color) -> void:
	overlay.set_shader_parameter("glow", color)
	if glowing != (color.a > 0.0):
		glowing = color.a > 0.0
		for mesh in skeleton.find_children("*", "MeshInstance3D", true, false):
			mesh.material_overlay = overlay if glowing else null


func hold(thing: Node3D, bone: String, where := Transform3D.IDENTITY) -> void:
	var grip := BoneAttachment3D.new()
	skeleton.add_child(grip)
	grip.bone_name = bone
	grip.add_child(thing)
	thing.transform = where


# Chooses among the clothes and hair of the model. Every key is optional.
func dress(look: Dictionary) -> void:
	var outfit: String = look.get("outfit", "Peasant")
	for mesh: MeshInstance3D in skeleton.get_children().filter(func(c): return c is MeshInstance3D):
		var part := String(mesh.name)
		if part.begins_with("Peasant") or part.begins_with("Ranger"):
			mesh.visible = part.begins_with(outfit) and not look.get("without", []).any(func(word): return part.contains(word))
			mesh.set_surface_override_material(0, _material(look.get("cloth", outfit.to_lower())))
		elif part.begins_with("Hair"):
			mesh.visible = part in look.get("hair", [])
		if part.begins_with("Hair") or part.begins_with("Eyebrows"):
			var material: String = mesh.mesh.surface_get_material(0).resource_path.get_file().get_basename()
			mesh.set_surface_override_material(0, _material("%s_%s" % [material.left(6), look.get("hair_color", "brown")]))
		elif part == "Head" and look.has("skin"):
			var skin: String = mesh.mesh.surface_get_material(0).resource_path.get_file().get_basename()
			mesh.set_surface_override_material(0, _material("%s_%s" % [skin, look.skin]))


func _material(material: String) -> Material:
	return load("res://models/materials/%s.tres" % material)
