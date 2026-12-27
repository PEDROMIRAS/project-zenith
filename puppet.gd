class_name Puppet
extends Node3D
# A 3D character of models/: plays its clips, turns, blinks, flashes and holds things.

var overlay := ShaderMaterial.new()
var glowing := false
var lids := []

@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var skeleton: Skeleton3D = $Skeleton3D


func _ready() -> void:
	overlay.shader = preload("res://glow.gdshader")
	lids = skeleton.get_children().filter(func(c): return c is MeshInstance3D and c.find_blend_shape_by_name("blink") >= 0)
	if lids:
		_blink()


func _blink() -> void:
	var tween := create_tween()
	tween.tween_interval(randf_range(1.5, 6.0))
	tween.tween_method(_close_eyes, 0.0, 1.0, 0.07)
	tween.tween_method(_close_eyes, 1.0, 0.0, 0.13)
	tween.finished.connect(_blink)


func _close_eyes(amount: float) -> void:
	for lid: MeshInstance3D in lids:
		lid.set_blend_shape_value(0, amount)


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

