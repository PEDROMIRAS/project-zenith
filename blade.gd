extends MeshInstance3D
# The sword of the hero, whose blade can shine.

var heat := ShaderMaterial.new()
var blaze := OmniLight3D.new()


func _init() -> void:
	mesh = preload("res://models/meshes/hero_sword.res")
	heat.shader = preload("res://glow.gdshader")
	blaze.position.y = 0.6
	blaze.omni_range = 4.0
	blaze.light_color = Color(1, 0.82, 0.55)
	add_child(blaze)
	ignite(0.0)


# The blade shines and lights what is near, from 0 to 1.
func ignite(amount: float) -> void:
	material_overlay = heat if amount > 0.0 else null
	heat.set_shader_parameter("glow", Color(2.2, 1.7, 1.0, amount))
	blaze.light_energy = 2.0 * amount
	blaze.visible = amount > 0.0
