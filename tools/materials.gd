extends SceneTree
# Materials of the props, the sword, the suit of the hero and the creatures. Run after textures.gd and an import.
func _initialize() -> void:
	for kind in ["props", "metal", "furniture", "cloth"]:
		cloth("trim_" + kind, "trim_" + kind)
	cloth("ranger_hero", "ranger")
	# The bronze of the pack, turned to steel by lowering its colour.
	var steel: ORMMaterial3D = load("res://models/materials/trim_props.tres").duplicate()
	steel.albedo_color = Color(0.86, 0.89, 0.93)
	save(steel, "steel")
	creature()
	quit()

func cloth(name: String, kind: String) -> void:
	var m := ORMMaterial3D.new()
	m.albedo_texture = texture(name)
	m.orm_texture = texture(kind + "_orm")
	m.normal_enabled = true
	m.normal_texture = texture(kind + "_normal")
	save(m, name)

func base(albedo: String, normal: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(albedo)
	if normal:
		m.normal_enabled = true
		m.normal_texture = texture(normal)
	return m

func texture(name: String) -> Texture2D:
	return load("res://models/textures/%s.webp" % name)

func save(m: Material, name: String) -> void:
	ResourceSaver.save(m, "res://models/materials/%s.tres" % name)


func creature() -> void:
	var bark := base("bark", "bark_normal")
	bark.albedo_color = Color("6f7484")
	bark.uv1_scale = Vector3(3, 3, 3)
	bark.normal_scale = 1.6
	bark.emission_enabled = true
	bark.emission_texture = texture("veins")
	bark.emission = Color("a040e0")
	bark.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	bark.emission_energy_multiplier = 2.5
	save(bark, "bark_skin")
	# The stag: its skin is cut in larger pieces and most of it is in the shade of the deep forest.
	var hide: StandardMaterial3D = bark.duplicate()
	hide.albedo_color = Color("77736b")
	hide.uv1_scale = Vector3(3.5, 3.5, 3.5)
	hide.emission_energy_multiplier = 0.3
	save(hide, "stag_hide")
	var root := base("bark", "bark_normal")
	root.albedo_color = Color("6b6470")
	root.uv1_scale = Vector3(1, 0.7, 1)
	root.cull_mode = BaseMaterial3D.CULL_DISABLED
	save(root, "root")
	var bone := base("bone", "")
	bone.roughness = 0.75
	bone.cull_mode = BaseMaterial3D.CULL_DISABLED
	save(bone, "bone")
	var old: StandardMaterial3D = bone.duplicate()
	old.albedo_color = Color("a39680")
	save(old, "old_bone")
	var antler: StandardMaterial3D = bone.duplicate()
	antler.albedo_color = Color("6f5f4c")
	save(antler, "antler")
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color("2a0b3a")
	ember.emission_enabled = true
	ember.emission = Color("c050ff")
	ember.emission_energy_multiplier = 5.0
	save(ember, "ember")
