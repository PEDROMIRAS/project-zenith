extends Node3D
# What floats in the air around the camera: dust everywhere, dry leaves in the forest and spores by the tree of light.

const Grading := preload("res://grading.gd")
const VIOLET := Color(0.62, 0.3, 1.0)
const GOLD := Color(1.0, 0.72, 0.3)

@onready var tree: Node3D = $"../LightTree"


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	# Most of it before the lens.
	global_position = eye.global_position - eye.global_basis.z.slide(Vector3.UP).normalized() * 7.0
	var indoors := eye.global_position.y < Game.UNDERGROUND
	var forest: float = 0.0 if indoors else Grading.forest(eye.global_position) * (1.0 - tree.near)
	_share($Dust, 1.0 if indoors else lerpf(0.45, 1.0, forest))
	_share($Leaves, forest)
	_share($Spores, 0.0 if indoors else tree.near)
	$Spores.process_material.color = GOLD.lerp(VIOLET, tree.gloom / maxf(tree.near, 0.001))


func _share(cloud: GPUParticles3D, share: float) -> void:
	cloud.emitting = share > 0.01
	cloud.amount_ratio = maxf(share, 0.01)
