extends SceneTree
# Materials of the characters. Run after textures.gd and an import.
const HAIR := { black = "3a3230", brown = "7a5a42", red = "b0603a", blond = "e6c88a", grey = "c9c5c0" }

func _initialize() -> void:
	for kind in ["peasant", "ranger"]:
		for n in ["", "_2", "_3"]:
			cloth(kind + n, kind)
	cloth("ranger_hero", "ranger")
	cloth("ranger_alba", "ranger")
	for kind in ["props", "metal", "furniture", "cloth"]:
		cloth("trim_" + kind, "trim_" + kind)
	# The bronze of the pack, turned to steel by lowering its colour.
	var steel: ORMMaterial3D = load("res://models/materials/trim_props.tres").duplicate()
	steel.albedo_color = Color(0.86, 0.89, 0.93)
	save(steel, "steel")
	for sex in ["male", "female"]:
		for tone in { "": "ffffff", "_tan": "d9b08c", "_dark": "9a6a4c" }:
			var skin := base("skin_%s" % sex, "skin_%s_normal" % sex)
			skin.albedo_color = Color({ "": "ffffff", "_tan": "d9b08c", "_dark": "9a6a4c" }[tone])
			skin.roughness = 0.55
			skin.subsurf_scatter_enabled = true
			skin.subsurf_scatter_strength = 0.15
			save(skin, "skin_%s%s" % [sex, tone])
	save(base("eyes", ""), "eyes")
	for n in ["1", "2"]:
		for color in HAIR:
			var hair := base("hair_" + n, "hair_%s_normal" % n)
			hair.albedo_color = Color(HAIR[color])
			hair.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			hair.alpha_scissor_threshold = 0.4
			hair.cull_mode = BaseMaterial3D.CULL_DISABLED
			hair.roughness = 0.6
			save(hair, "hair_%s_%s" % [n, color])
		save(load("res://models/materials/hair_%s_brown.tres" % n).duplicate(), "hair_" + n)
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
	var root := base("bark", "bark_normal")
	root.albedo_color = Color("6b6470")
	root.uv1_scale = Vector3(1, 0.7, 1)
	root.cull_mode = BaseMaterial3D.CULL_DISABLED
	save(root, "root")
	var bone := base("bone", "")
	bone.roughness = 0.75
	bone.cull_mode = BaseMaterial3D.CULL_DISABLED
	save(bone, "bone")
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color("2a0b3a")
	ember.emission_enabled = true
	ember.emission = Color("c050ff")
	ember.emission_energy_multiplier = 5.0
	save(ember, "ember")
	var rags: Material = load("res://models/materials/peasant.tres").duplicate()
	rags.albedo_color = Color("6a5f70")
	save(rags, "rags")
