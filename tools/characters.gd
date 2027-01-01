extends SceneTree
# Builds models/ from the people made by people.py, in the folder PEOPLE, and the animations and sword of Quaternius (CC0), unpacked in PACKS.
# godot --headless --path . --script tools/characters.gd (with "-- stag", only the withered stag)
var packs := OS.get_environment("PACKS") + "/"
var people := OS.get_environment("PEOPLE") + "/"
var rng := RandomNumberGenerator.new()

const CLIPS := {
	1: { Idle_Loop = "idle", Walk_Loop = "walk", Jog_Fwd_Loop = "jog", Sprint_Loop = "sprint", Roll = "roll", Jump_Start = "jump", Jump_Loop = "air", Jump_Land = "jump_end", Hit_Chest = "hit", Hit_Head = "hit_head", Death01 = "death",
		Idle_Talking_Loop = "talk", Interact = "interact", Sitting_Idle_Loop = "sit", Sitting_Talking_Loop = "sit_talk", Sword_Idle = "guard", Sword_Attack = "slash", Punch_Cross = "punch",
		Spell_Simple_Idle_Loop = "cast", Fixing_Kneeling = "kneel", Walk_Formal_Loop = "stroll", Idle_Torch_Loop = "hold" },
	2: { Sword_Regular_A = "swing_a", Sword_Regular_A_Rec = "swing_a_end", Sword_Regular_B = "swing_b", Sword_Regular_B_Rec = "swing_b_end", Sword_Regular_C = "swing_c", Sword_Heavy_Combo = "heavy",
		Consume = "drink", Farm_Harvest = "harvest", Farm_Watering = "water", Idle_FoldArms_Loop = "arms", Idle_Rail_Loop = "lean", TreeChopping_Loop = "chop", Walk_Carry_Loop = "carry", Hit_Knockback = "knockback",
		LayToIdle = "rise", Zombie_Idle_Loop = "z_idle", Zombie_Scratch = "z_claw", Zombie_Walk_Fwd_Loop = "z_walk", OverhandThrow = "throw", Idle_Shield_Break = "stagger" },
}

# The pack folds the chest over the belly and looks at the ground in every clip. Degrees that each bone bows on its
# parent to stand tall: the chest opens, the neck and the eyes stay ahead and the arms hang as they did.
const TALL := { spine_03 = -20.0, neck_01 = 14.0, Head = -2.0, upperarm_l = 20.0, upperarm_r = 20.0 }
# Some clips stoop even more than that.
const TALLER := {
	Jog_Fwd_Loop = { spine_02 = -8.0, Head = 4.0 },
	Sprint_Loop = { spine_02 = -18.0, Head = 7.0 },
	Sword_Idle = { spine_03 = -8.0, Head = -5.0, upperarm_l = 8.0, upperarm_r = 8.0 },
}


func _initialize() -> void:
	# Names: only those.
	var only := OS.get_cmdline_user_args()
	rng.seed = 7
	if only.is_empty():
		animations()
		var sword: MeshInstance3D = read(packs + "x_fantasy-props-megakit/Exports/glTF/Sword_Bronze.gltf").find_children("*", "MeshInstance3D")[0]
		sword.name = "sword"
		keep("hero", sword, "steel")
	for file in DirAccess.get_files_at(people):
		if file.ends_with(".glb") and (only.is_empty() or file.get_basename() in only):
			person(file.get_basename())
	if only.is_empty() or "stag" in only:
		stag()
	quit()


func read(path: String) -> Node:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("cannot read " + path)
		return Node3D.new()
	return doc.generate_scene(state)


func animations() -> void:
	var library := AnimationLibrary.new()
	for pack in CLIPS:
		var folder := "x_universal-animation-library%s/Universal Animation Library%s[Standard]/Unreal-Godot/UAL%d_Standard.glb" % ["" if pack == 1 else "-2", "" if pack == 1 else " 2", pack]
		var scene := read(packs + folder)
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
		var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D")[0]
		for source in CLIPS[pack]:
			var clip: Animation = player.get_animation(source).duplicate()
			clip.loop_mode = Animation.LOOP_LINEAR if source.ends_with("_Loop") or source == "Sword_Idle" else Animation.LOOP_NONE
			for i in range(clip.get_track_count() - 1, -1, -1):
				# Scale never changes; dropping it lets each creature have its own proportions.
				if clip.track_get_type(i) == Animation.TYPE_SCALE_3D:
					clip.remove_track(i)
				else:
					clip.track_set_path(i, NodePath("Skeleton3D:" + clip.track_get_path(i).get_concatenated_subnames()))
			# The withered do stoop.
			if not source.begins_with("Zombie"):
				straighten(clip, skeleton, TALL)
			straighten(clip, skeleton, TALLER.get(source, {}))
			clip.optimize()
			library.add_animation(CLIPS[pack][source], clip)
	ResourceSaver.save(library, "res://models/animations.res", ResourceSaver.FLAG_COMPRESS)


func straighten(clip: Animation, skeleton: Skeleton3D, bows: Dictionary) -> void:
	for bone: String in bows:
		var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(skeleton.find_bone(bone))).basis.orthonormalized()
		var bow := Quaternion(parent.inverse() * Vector3.RIGHT, deg_to_rad(bows[bone]))
		var track := clip.find_track(NodePath("Skeleton3D:" + bone), Animation.TYPE_ROTATION_3D)
		for key in clip.track_get_key_count(track):
			clip.track_set_key_value(track, key, bow * clip.track_get_key_value(track, key))


# One of the people of tools/people.py. Their garments are already on the skeleton of the animations.
func person(name: String) -> void:
	var model := Node3D.new()
	model.name = name.to_pascal_case()
	var source := read(people + name + ".glb")
	var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(people + name + ".json"))
	var skeleton: Skeleton3D = source.find_children("*", "Skeleton3D")[0]
	skeleton.get_parent().remove_child(skeleton)
	own(model, model, skeleton)
	skeleton.name = "Skeleton3D"
	skeleton.scale = Vector3.ONE * notes.size
	var creature := name in ["withered", "beast"]
	var skin: Skin
	for mesh: MeshInstance3D in skeleton.get_children().filter(func(c): return c is MeshInstance3D):
		var part := String(mesh.name)
		skin = mesh.skin
		if creature and (part in ["Brows", "Lashes", "Teeth", "Tongue"] or part == "Eyes" and name == "beast"):
			mesh.free()
		elif creature and part == "Body":
			var neck: float = Growth.new(skeleton).place("Head").y + 0.03
			keep(name, mesh, "bark_skin", (func(p: Vector3) -> bool: return p.y < neck) if name == "beast" else Callable())
		else:
			keep(name, mesh, "ember" if creature and part == "Eyes" else person_material(notes[part]))
	if creature:
		monster(name, model, skeleton, skin)
	model.set_script(load("res://puppet.gd"))
	var player := AnimationPlayer.new()
	own(model, model, player)
	player.name = "AnimationPlayer"
	player.add_animation_library("", load("res://models/animations.res"))
	var scene := PackedScene.new()
	scene.pack(model)
	ResourceSaver.save(scene, "res://models/%s.tscn" % name)
	print(name, " ", skeleton.get_children().map(func(c): return c.name))


const FABRICS := { linen = 0.35, wool = 0.3, leather = 0.4 }

# Equal descriptions share one material; the file is named after its texture and colour.
func person_material(notes: Dictionary) -> String:
	var kind: String = notes.kind
	# Made by materials.gd.
	if kind == "suit":
		return notes.albedo
	var file: String = "%s_%s" % [notes.get("albedo", kind), notes.color]
	if notes.has("scale"):
		file += "_%d" % roundi(notes.scale * 100)
	var m := StandardMaterial3D.new()
	# Undyed textures have a mean of 0.6.
	var dye := Color(notes.color)
	# The sun of the valley is strong: colours are chosen as they should look under it.
	var worn := dye.srgb_to_linear() * (0.85 if kind == "skin" else 1.0 if kind == "eye" else 0.6 if kind == "teeth" else 0.55)
	dye = Color(worn, 1.0).linear_to_srgb()
	var even := Color(dye.srgb_to_linear() / Color(0.6, 0.6, 0.6).srgb_to_linear()).linear_to_srgb()
	m.albedo_color = dye if kind in ["skin", "eye", "teeth"] else Color(even, 1.0)
	var map: String = notes.get("albedo", "fabric_" + kind)
	m.albedo_texture = load("res://models/textures/%s.webp" % map)
	var relief: String = "res://models/textures/%s_normal.webp" % notes.get("normal", map).trim_suffix("_normal")
	if ResourceLoader.exists(relief):
		m.normal_enabled = true
		m.normal_texture = load(relief)
	match kind:
		"skin":
			m.roughness = 0.5
			m.metallic_specular = 0.4
			m.normal_scale = 0.6
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.25
			m.subsurf_scatter_skin_mode = true
		"teeth":
			m.roughness = 0.45
			m.metallic_specular = 0.25
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"eye":
			m.roughness = 0.08
		"hair":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.55
			m.metallic_specular = 0.3
		_:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.6 if kind == "leather" else 0.92
			if notes.has("scale"):
				m.uv1_scale = Vector3.ONE * notes.scale / FABRICS[kind]
	ResourceSaver.save(m, "res://models/materials/%s.tres" % file)
	return file


func own(model: Node, parent: Node, child: Node) -> void:
	child.owner = null
	parent.add_child(child)
	child.owner = model
	for grandchild in child.get_children():
		grandchild.owner = model


# Saves the mesh with levels of detail, optionally cutting away what the clothes cover.
func keep(owner_name: String, mesh: MeshInstance3D, material: String, inside := Callable()) -> void:
	var importer := ImporterMesh.new()
	for i in mesh.mesh.get_blend_shape_count():
		importer.add_blend_shape(mesh.mesh.get_blend_shape_name(i))
	importer.set_blend_shape_mode(mesh.mesh.blend_shape_mode)
	for s in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(s)
		for custom in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):
			arrays[custom] = null
		if inside.is_valid():
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var kept := PackedInt32Array()
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in range(0, index.size(), 3):
				if inside.call(points[index[i]]) and inside.call(points[index[i + 1]]) and inside.call(points[index[i + 2]]):
					kept.append_array([index[i], index[i + 1], index[i + 2]])
			arrays[Mesh.ARRAY_INDEX] = kept
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, mesh.mesh.surface_get_blend_shape_arrays(s), {}, null, mesh.name)
	importer.generate_lods(25, 60, [])
	var result := importer.get_mesh()
	var path := "res://models/meshes/%s_%s.res" % [owner_name, mesh.name.to_snake_case()]
	for s in result.get_surface_count():
		result.surface_set_material(s, load("res://models/materials/%s.tres" % material))
	ResourceSaver.save(result, path, ResourceSaver.FLAG_COMPRESS)
	mesh.mesh = load(path)


# --- creatures: a human body turned to bark, overgrown with roots

const SPINE := ["spine_01", "spine_02", "spine_03"]

func monster(name: String, model: Node3D, skeleton: Skeleton3D, skin: Skin) -> void:
	var huge := name == "beast"
	var roots := Growth.new(skeleton)
	overgrow(roots, huge)
	attach(model, skeleton, skin, name, "Roots", roots, "root")
	if huge:
		var horns := Growth.new(skeleton)
		antler(horns, 1.0)
		antler(horns, -1.0)
		var head := horns.place("Head")
		for side in [-1.0, 1.0]:
			for i in 5:
				horns.tube([head + Vector3(side * (0.052 - i * 0.005), 0.005, 0.13 + i * 0.05), head + Vector3(side * (0.05 - i * 0.005), -0.055, 0.135 + i * 0.05)], [0.011, 0.002], "Head", 5)
		attach(model, skeleton, skin, name, "Horns", horns, "bone")
		var skull := Growth.new(skeleton)
		skull.surface(skull_shape, AABB(Vector3(-0.2, -0.2, -0.22), Vector3(0.4, 0.45, 0.72)), 0.0125, head + Vector3(0, 0.080, 0), "Head")
		attach(model, skeleton, skin, name, "Skull", skull, "bone")
		var eyes := Growth.new(skeleton)
		for side in [-1.0, 1.0]:
			eyes.tube([head + Vector3(side * 0.07, 0.120, 0.07), head + Vector3(side * 0.088, 0.122, 0.095), head + Vector3(side * 0.09, 0.122, 0.097)], [0.024, 0.012, 0.001], "Head", 7)
		attach(model, skeleton, skin, name, "Eyes", eyes, "ember")
		# Ape-like: heavy arms and hands over short legs.
		for side in ["_l", "_r"]:
			skeleton.set_bone_pose_scale(skeleton.find_bone("upperarm" + side), Vector3.ONE * 1.3)
			skeleton.set_bone_pose_scale(skeleton.find_bone("hand" + side), Vector3.ONE * 1.45)
			skeleton.set_bone_pose_scale(skeleton.find_bone("thigh" + side), Vector3.ONE * 1.02)
		skeleton.set_bone_pose_scale(skeleton.find_bone("Head"), Vector3.ONE * 1.2)


func attach(model: Node, skeleton: Skeleton3D, skin: Skin, owner_name: String, part: String, growth: Growth, material: String) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = part
	mesh.mesh = growth.build()
	mesh.skin = skin
	own(model, skeleton, mesh)
	mesh.skeleton = NodePath("..")
	keep(owner_name, mesh, material)


func overgrow(g: Growth, huge: bool) -> void:
	var size := 1.0 if huge else 0.55
	# Spikes and dead branches out of the back and shoulders.
	for i in (26 if huge else 9):
		var bone: String = SPINE[rng.randi() % 3]
		var side := rng.randf_range(-0.17, 0.17)
		var from := g.place(bone) + Vector3(side, rng.randf_range(-0.03, 0.12), -0.07)
		var out := Vector3(side * 2.2, rng.randf_range(0.2, 0.9), -1.0).normalized()
		branch(g, from, out, rng.randf_range(0.2, 0.42) * size, 0.03 * size, bone, 2)
	for side in ["_l", "_r"]:
		var sign := 1.0 if side == "_l" else -1.0
		for i in (9 if huge else 4):
			var from := g.place("upperarm" + side) + Vector3(sign * rng.randf_range(-0.05, 0.12), 0.04, rng.randf_range(-0.05, 0.05))
			branch(g, from, Vector3(sign * rng.randf_range(0.0, 0.7), 1, rng.randf_range(-0.7, 0.4)).normalized(), rng.randf_range(0.14, 0.34) * size, 0.026 * size, "upperarm" + side, 2)
		# Roots winding around the limbs.
		for limb in [["upperarm", "lowerarm", 0.062], ["lowerarm", "hand", 0.052], ["thigh", "calf", 0.09], ["calf", "foot", 0.062]]:
			for turn in (3 if huge else 2):
				wind(g, limb[0] + side, g.place(limb[1] + side), limb[2], rng.randf() * TAU)
		if huge:
			for i in 4:
				var from := g.place("lowerarm" + side) + Vector3(sign * rng.randf_range(0.02, 0.2), 0.03, -0.03)
				branch(g, from, Vector3(-sign * 0.5, 0.7, -0.6).normalized(), rng.randf_range(0.1, 0.2), 0.02, "lowerarm" + side, 1)
			for finger in ["index", "middle", "ring", "pinky"]:
				var tip := g.place(finger + "_04_leaf" + side)
				g.tube([tip - Vector3(sign * 0.02, 0, 0), tip + Vector3(sign * 0.05, -0.005, 0), tip + Vector3(sign * 0.1, -0.04, 0)], [0.014, 0.011, 0.001], finger + "_03" + side, 6)
	# A ragged skirt of hanging roots.
	for i in (34 if huge else 12):
		var a := TAU * i / (34 if huge else 12)
		var from := g.place("pelvis") + Vector3(cos(a) * 0.17, 0.05, sin(a) * 0.12 + 0.02)
		var length := rng.randf_range(0.22, 0.45)
		var bone := "pelvis" if absf(cos(a)) < 0.3 else "thigh_l" if cos(a) > 0 else "thigh_r"
		g.tube([from, from + Vector3(cos(a) * 0.05, -length * 0.5, sin(a) * 0.05), from + Vector3(cos(a) * 0.04, -length, sin(a) * 0.08)], [0.016, 0.012, 0.002], bone, 5, "pelvis")
	if huge:
		# Mane around the neck, hiding where the skull meets the body.
		for i in 40:
			var a := TAU * i / 40.0
			var from := g.place("neck_01") + Vector3(cos(a) * 0.07, 0.05, sin(a) * 0.07 + 0.01)
			var out := Vector3(cos(a), -0.25, sin(a) * 0.8 - 0.15)
			g.tube([from, from + out * 0.12, from + out * rng.randf_range(0.2, 0.3) + Vector3.DOWN * 0.1], [0.022, 0.016, 0.002], "neck_01", 5, "spine_03")
	else:
		# Dead branches crowning the head.
		for i in 9:
			var a := TAU * i / 9.0
			branch(g, g.place("Head") + Vector3(cos(a) * 0.075, 0.13, sin(a) * 0.09 + 0.02), Vector3(cos(a) * 0.6, 1, sin(a) * 0.6 - 0.2).normalized(), rng.randf_range(0.1, 0.24), 0.014, "Head", 2)


func branch(g: Growth, from: Vector3, direction: Vector3, length: float, radius: float, bone: String, forks: int) -> void:
	var bend := (direction + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.5), rng.randf_range(-0.5, 0.5))).normalized()
	var middle := from + direction * length * 0.5
	var tip := middle + bend * length * 0.5
	g.tube([from - direction * radius, middle, tip], [radius, radius * 0.65, 0.002 if forks == 0 else radius * 0.35], bone, 6)
	for i in forks:
		branch(g, middle.lerp(tip, 0.4 * i + 0.3), (bend + Vector3(rng.randf_range(-1, 1), rng.randf_range(0, 0.8), rng.randf_range(-1, 1))).normalized(), length * 0.55, radius * 0.5, bone, forks - 1)


func wind(g: Growth, bone: String, end: Vector3, radius: float, phase: float) -> void:
	var start := g.place(bone)
	var axis := (end - start).normalized()
	var x := axis.cross(Vector3.FORWARD).normalized()
	var points := []
	var radii := []
	for i in 9:
		var t := i / 8.0
		var a := phase + t * 5.0
		points.append(start.lerp(end, t) + (x * cos(a) + axis.cross(x) * sin(a)) * radius * (1.0 - 0.25 * t))
		radii.append(0.014 * (1.0 - 0.5 * t))
	g.tube(points, radii, bone, 5)


func antler(g: Growth, side: float) -> void:
	var root := g.place("Head") + Vector3(side * 0.055, 0.190, -0.03)
	var beam := [root, root + Vector3(side * 0.1, 0.09, -0.07), root + Vector3(side * 0.26, 0.2, -0.1), root + Vector3(side * 0.36, 0.38, -0.03), root + Vector3(side * 0.34, 0.56, 0.08), root + Vector3(side * 0.27, 0.68, 0.17)]
	g.tube(beam, [0.026, 0.024, 0.021, 0.017, 0.011, 0.002], "Head", 8)
	for tine in [[1, Vector3(0.02, 0.1, 0.17)], [2, Vector3(0.06, 0.2, 0.09)], [3, Vector3(0.15, 0.16, 0.04)], [3, Vector3(0.03, 0.15, -0.13)], [4, Vector3(0.12, 0.13, 0.03)]]:
		var from: Vector3 = beam[tine[0]]
		var way: Vector3 = tine[1] * Vector3(side, 1, 1)
		g.tube([from, from + way * 0.55 + Vector3.DOWN * 0.012, from + way], [0.016, 0.011, 0.002], "Head", 6)


# Signed distance to a deer skull looking along +Z.
func skull_shape(p: Vector3) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	var d := ball(q, Vector3(0, 0.055, -0.04), Vector3(0.088, 0.085, 0.12))
	d = blend(d, capsule(q, Vector3(0.012, 0.03, 0.05), Vector3(0.006, -0.055, 0.37), 0.07, 0.03), 0.045)
	d = blend(d, ball(q, Vector3(0.082, 0.045, 0.06), Vector3(0.035, 0.032, 0.055)), 0.025)
	d = blend(d, capsule(q, Vector3(0.075, 0.0, 0.03), Vector3(0.045, -0.04, 0.17), 0.018, 0.016), 0.02)
	d = maxf(d, -ball(q, Vector3(0.095, 0.042, 0.088), Vector3(0.034, 0.03, 0.036)))
	d = maxf(d, -ball(q, Vector3(0.0, 0.0, 0.345), Vector3(0.017, 0.03, 0.055)))
	d = maxf(d, -ball(q, Vector3(0.062, -0.005, 0.2), Vector3(0.018, 0.02, 0.06)))
	return minf(d, capsule(q, Vector3(0.07, -0.05, -0.0), Vector3(0.012, -0.155, 0.31), 0.02, 0.014))


func ball(p: Vector3, center: Vector3, radii: Vector3) -> float:
	var q := (p - center) / radii
	return (q.length() - 1.0) * minf(radii.x, minf(radii.y, radii.z))


func capsule(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a.lerp(b, t)) - lerpf(ra, rb, t)


func blend(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


# --- the withered stag: the one of animals.py, larger, with bark for skin, a bare skull and roots on its back

# What it does besides the movements of the living one, over its run or over the way it stands: seconds, and for each
# moment how many degrees the neck and the head bow, turn and lean.
const STAG_MOVES := {
	charge = { over = "run", neck = [[0.0, Vector3(52, 0, 0)]], head = [[0.0, Vector3(14, 0, 0)]] },
	ready = { over = "stand", long = 0.9, neck = [[0.0, Vector3.ZERO], [0.3, Vector3(62, 0, 0)], [0.9, Vector3(66, 0, 0)]], head = [[0.0, Vector3.ZERO], [0.3, Vector3(16, 0, 0)]],
		paw = [[0.25, 0.0], [0.4, -48.0], [0.52, 12.0], [0.62, -48.0], [0.74, 12.0], [0.85, 0.0]] },
	gore = { over = "stand", long = 1.1, neck = [[0.0, Vector3.ZERO], [0.42, Vector3(74, 0, 0)], [0.5, Vector3(70, 0, 0)], [0.64, Vector3(-16, 0, 14)], [1.1, Vector3.ZERO]], head = [[0.0, Vector3.ZERO], [0.42, Vector3(18, 0, 0)], [0.64, Vector3(-24, 0, 0)], [1.1, Vector3.ZERO]] },
	hit = { over = "stand", long = 0.5, neck = [[0.0, Vector3.ZERO], [0.08, Vector3(-14, 24, 10)], [0.5, Vector3.ZERO]], head = [[0.0, Vector3.ZERO], [0.1, Vector3(-10, 16, 0)], [0.5, Vector3.ZERO]] },
	daze = { over = "stand", long = 1.6, neck = [[0.0, Vector3(58, -14, 0)], [0.4, Vector3(66, 0, 10)], [0.8, Vector3(58, 14, 0)], [1.2, Vector3(66, 0, -10)], [1.6, Vector3(58, -14, 0)]], head = [[0.0, Vector3(6, -10, 0)], [0.8, Vector3(6, 10, 0)], [1.6, Vector3(6, -10, 0)]] },
	death = { over = "die", neck = [[0.0, Vector3.ZERO], [0.3, Vector3(20, 0, 0)], [0.67, Vector3(68, 12, 0)]], head = [[0.0, Vector3.ZERO], [0.67, Vector3(-30, 0, 14)]] },
}
const STAG_SIZE := 1.5


func stag() -> void:
	rng.seed = 11
	var model := Node3D.new()
	model.name = "WitheredStag"
	var source: Node = load("res://models/animals/stag.glb").instantiate()
	var skeleton: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0]
	var frame: Transform3D = skeleton.get_parent().transform * skeleton.transform
	skeleton.get_parent().remove_child(skeleton)
	own(model, model, skeleton)
	skeleton.transform = frame.scaled(Vector3.ONE * STAG_SIZE)
	var skin: Skin
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		skin = mesh.skin
		if mesh.name in ["Body", "Horns"]:
			keep("withered_stag", mesh, "stag_hide" if mesh.name == "Body" else "antler")
		else:
			mesh.free()

	var skull := Growth.new(skeleton, frame)
	var face := Vector3(0, 1.245, 0.61)
	skull.surface(skull_shape, AABB(Vector3(-0.2, -0.2, -0.22), Vector3(0.4, 0.45, 0.72)), 0.0125, face, "Head_2")
	attach(model, skeleton, skin, "withered_stag", "Skull", skull, "old_bone")
	var eyes := Growth.new(skeleton, frame)
	for side in [-1.0, 1.0]:
		eyes.tube([face + Vector3(side * 0.07, 0.04, 0.07), face + Vector3(side * 0.088, 0.042, 0.095), face + Vector3(side * 0.09, 0.042, 0.097)], [0.024, 0.012, 0.001], "Head_2", 7)
	attach(model, skeleton, skin, "withered_stag", "Eyes", eyes, "ember")

	var roots := Growth.new(skeleton, frame)
	# Dead branches out of the back, taller over the shoulders.
	for i in 24:
		var z := rng.randf_range(-0.5, 0.26)
		var x := rng.randf_range(-0.11, 0.11)
		branch(roots, Vector3(x, 0.98, z), Vector3(x * 4.0, 1, -0.7).normalized(), rng.randf_range(0.14, 0.24) + maxf(z, 0.0) * 0.4, 0.016, "Hip" if z < -0.4 else "Backbone" if z < 0.05 else "Backbone.001", 2)
	# Roots hanging from the belly and, as a mane, from the neck.
	for i in 22:
		var z := rng.randf_range(-0.4, 0.3)
		var from := Vector3(rng.randf_range(-0.1, 0.1), 0.68, z)
		var long := rng.randf_range(0.12, 0.3)
		roots.tube([from, from + Vector3(from.x * 0.3, -long * 0.5, 0.02), from + Vector3(0, -long, -0.03)], [0.012, 0.009, 0.001], "Backbone" if z < 0.05 else "Backbone.001", 5)
	for i in 34:
		var up := rng.randf()
		var a := rng.randf() * TAU
		var from := Vector3(cos(a) * lerpf(0.1, 0.06, up), lerpf(0.86, 1.16, up), lerpf(0.33, 0.56, up) + sin(a) * 0.07)
		var out := Vector3(cos(a) * 0.5, -1, sin(a) * 0.5)
		roots.tube([from, from + out * 0.09, from + Vector3(cos(a) * 0.05, -rng.randf_range(0.16, 0.3), sin(a) * 0.05)], [0.013, 0.009, 0.001], "Backbone.002", 5)
	for side in ["_L", "_R"]:
		for limb in [["Frontleg", ".001", 0.055], ["Frontleg%s.001", ".002", 0.034], ["Backleg", ".001", 0.07], ["Backleg%s.001", ".002", 0.036]]:
			var bone: String = limb[0] % side if "%s" in limb[0] else limb[0] + side
			for turn in 2:
				wind(roots, bone, roots.place(limb[0].get_slice("%", 0) + side + limb[1]), limb[2], rng.randf() * TAU)
	attach(model, skeleton, skin, "withered_stag", "Roots", roots, "root")

	var library := AnimationLibrary.new()
	var living: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: String in ["stand", "look", "run", "die"]:
		var moves: Animation = living.get_animation(clip).duplicate(true)
		for i in range(moves.get_track_count() - 1, -1, -1):
			moves.track_set_path(i, NodePath("Skeleton3D:" + moves.track_get_path(i).get_concatenated_subnames()))
			if moves.track_get_type(i) == Animation.TYPE_SCALE_3D:
				moves.remove_track(i)
		library.add_animation(clip, moves)
	for clip: String in STAG_MOVES:
		var about: Dictionary = STAG_MOVES[clip]
		var moves: Animation = library.get_animation(about.over).duplicate(true)
		if about.has("long"):
			moves = still(moves, about.long)
		moves.loop_mode = Animation.LOOP_LINEAR if clip in ["charge", "daze"] else Animation.LOOP_NONE
		bow(moves, skeleton, "Backbone.002", about.neck)
		bow(moves, skeleton, "Head_2", about.head)
		if about.has("paw"):
			bow(moves, skeleton, "Frontleg_R", about.paw.map(func(k: Array) -> Array: return [k[0], Vector3(k[1], 0, 0)]))
			bow(moves, skeleton, "Frontleg_R.001", about.paw.map(func(k: Array) -> Array: return [k[0], Vector3(maxf(-k[1], 0.0) * 1.5, 0, 0)]))
		library.add_animation(clip, moves)
	library.remove_animation("die")
	ResourceSaver.save(library, "res://models/stag_moves.res", ResourceSaver.FLAG_COMPRESS)
	source.free()

	model.set_script(load("res://puppet.gd"))
	var player := AnimationPlayer.new()
	own(model, model, player)
	player.name = "AnimationPlayer"
	player.add_animation_library("", load("res://models/stag_moves.res"))
	var scene := PackedScene.new()
	scene.pack(model)
	ResourceSaver.save(scene, "res://models/withered_stag.tscn")
	print("withered_stag ", skeleton.get_children().map(func(c): return c.name))


# The first moment of a clip, held for some seconds.
func still(clip: Animation, seconds: float) -> Animation:
	var held := Animation.new()
	held.length = seconds
	for i in clip.get_track_count():
		var track := held.add_track(clip.track_get_type(i))
		held.track_set_path(track, clip.track_get_path(i))
		held.track_insert_key(track, 0.0, clip.track_get_key_value(i, 0))
	return held


# Bows, turns and leans a bone on top of what the clip already does with it. Keys: [second, degrees].
func bow(clip: Animation, skeleton: Skeleton3D, bone: String, keys: Array) -> void:
	var id := skeleton.find_bone(bone)
	var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(id)).basis.orthonormalized()
	var track := clip.find_track(NodePath("Skeleton3D:" + bone), Animation.TYPE_ROTATION_3D)
	if track < 0:
		track = clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath("Skeleton3D:" + bone))
		clip.rotation_track_insert_key(track, 0.0, skeleton.get_bone_rest(id).basis.get_rotation_quaternion())
	var frames := ceili(clip.length * 24.0)
	var turned := []
	for i in frames + 1:
		var t := clip.length * i / frames
		var k := 0
		while k < keys.size() - 1 and keys[k + 1][0] <= t:
			k += 1
		var degrees: Vector3 = keys[k][1]
		if k < keys.size() - 1:
			degrees = degrees.lerp(keys[k + 1][1], smoothstep(keys[k][0], keys[k + 1][0], t))
		var turn := Basis.from_euler(degrees * PI / 180.0)
		turned.append([t, (parent.inverse() * turn * parent).get_rotation_quaternion() * clip.rotation_track_interpolate(track, t)])
	for i in range(clip.track_get_key_count(track) - 1, -1, -1):
		clip.track_remove_key(track, i)
	for key: Array in turned:
		clip.rotation_track_insert_key(track, key[0], key[1])


# Collects geometry that follows the bones of a skeleton.
class Growth:
	var skeleton: Skeleton3D
	# From the measures of the bones to those of the meshes.
	var frame: Transform3D
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()

	func _init(owner: Skeleton3D, to_mesh := Transform3D.IDENTITY) -> void:
		skeleton = owner
		frame = to_mesh

	func place(bone: String) -> Vector3:
		return frame * skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

	func vertex(p: Vector3, n: Vector3, uv: Vector2, bone: int, other: int, share: float) -> void:
		points.append(p)
		normals.append(n)
		uvs.append(uv)
		bones.append_array([bone, other, 0, 0])
		weights.append_array([share, 1.0 - share, 0.0, 0.0])

	# A tapering tube; with `root` it starts tied to that bone and ends following `bone`.
	func tube(path: Array, radii: Array, bone: String, sides: int, root := "") -> void:
		var main := skeleton.find_bone(bone)
		var base := skeleton.find_bone(root) if root else main
		var start := points.size()
		var along := 0.0
		for i in path.size():
			var way: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
			var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
			var y := way.cross(x)
			if i > 0:
				along += path[i].distance_to(path[i - 1])
			for s in sides + 1:
				var a := TAU * s / sides
				var n := x * cos(a) + y * sin(a)
				vertex(path[i] + n * radii[i], n, Vector2(float(s) / sides, along * 5.0), main, base, float(i) / (path.size() - 1) if root else 1.0)
		for i in path.size() - 1:
			for s in sides:
				var a := start + i * (sides + 1) + s
				var b := a + sides + 1
				index.append_array([a, b, a + 1, a + 1, b, b + 1])

	# Surface nets over a signed distance function.
	func surface(shape: Callable, box: AABB, cell: float, offset: Vector3, bone: String) -> void:
		var size := Vector3i((box.size / cell).ceil())
		var field := {}
		for x in size.x + 1:
			for y in size.y + 1:
				for z in size.z + 1:
					field[Vector3i(x, y, z)] = shape.call(box.position + Vector3(x, y, z) * cell)
		var at := {}
		var id := skeleton.find_bone(bone)
		for x in size.x:
			for y in size.y:
				for z in size.z:
					var c := Vector3i(x, y, z)
					var sum := Vector3.ZERO
					var crossings := 0
					for axis in 3:
						for u in 2:
							for v in 2:
								var a := c
								a[(axis + 1) % 3] += u
								a[(axis + 2) % 3] += v
								var b := a
								b[axis] += 1
								if (field[a] < 0.0) != (field[b] < 0.0):
									sum += Vector3(a).lerp(Vector3(b), field[a] / (field[a] - field[b]))
									crossings += 1
					if crossings:
						var p := box.position + sum / crossings * cell
						var e := cell * 0.5
						var n := Vector3(shape.call(p + Vector3(e, 0, 0)) - shape.call(p - Vector3(e, 0, 0)), shape.call(p + Vector3(0, e, 0)) - shape.call(p - Vector3(0, e, 0)), shape.call(p + Vector3(0, 0, e)) - shape.call(p - Vector3(0, 0, e))).normalized()
						at[c] = points.size()
						vertex(p + offset, n, Vector2(p.x + p.y, p.z) * 4.0, id, id, 1.0)
		for c: Vector3i in at:
			for axis in 3:
				var b := c
				b[axis] += 1
				if not field.has(b) or (field[c] < 0.0) == (field[b] < 0.0):
					continue
				var u := Vector3i.ZERO
				u[(axis + 1) % 3] = 1
				var v := Vector3i.ZERO
				v[(axis + 2) % 3] = 1
				if at.has(c - u) and at.has(c - v) and at.has(c - u - v):
					var quad := [at[c], at[c - u], at[c - u - v], at[c - v]]
					if field[c] < 0.0:
						quad.reverse()
					index.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])

	func build() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = index
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.generate_tangents()
		return tool.commit()
