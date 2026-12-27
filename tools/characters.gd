extends SceneTree
# Builds models/ from the free CC0 packs by Quaternius. PACKS is the folder where they were unpacked.
# godot --headless --path . --script tools/characters.gd
var packs := OS.get_environment("PACKS") + "/"
var outfits := packs + "x_modular-character-outfits-fantasy/Modular Character Outfits - Fantasy[Standard]/"
var bodies := packs + "x_universal-base-characters/Universal Base Characters[Standard]/"
var rng := RandomNumberGenerator.new()

const CLIPS := {
	1: { Idle_Loop = "idle", Walk_Loop = "walk", Jog_Fwd_Loop = "jog", Sprint_Loop = "sprint", Roll = "roll", Hit_Chest = "hit", Hit_Head = "hit_head", Death01 = "death",
		Idle_Talking_Loop = "talk", Interact = "interact", Sitting_Idle_Loop = "sit", Sitting_Talking_Loop = "sit_talk", Sword_Idle = "guard", Sword_Attack = "slash", Punch_Cross = "punch",
		Spell_Simple_Idle_Loop = "cast", Fixing_Kneeling = "kneel", Walk_Formal_Loop = "stroll", Idle_Torch_Loop = "hold" },
	2: { Sword_Regular_A = "swing_a", Sword_Regular_A_Rec = "swing_a_end", Sword_Regular_B = "swing_b", Sword_Regular_B_Rec = "swing_b_end", Sword_Regular_C = "swing_c", Sword_Heavy_Combo = "heavy",
		Consume = "drink", Farm_Harvest = "harvest", Farm_Watering = "water", Idle_FoldArms_Loop = "arms", Idle_Rail_Loop = "lean", TreeChopping_Loop = "chop", Walk_Carry_Loop = "carry", Hit_Knockback = "knockback",
		LayToIdle = "rise", Zombie_Idle_Loop = "z_idle", Zombie_Scratch = "z_claw", Zombie_Walk_Fwd_Loop = "z_walk", OverhandThrow = "throw", Idle_Shield_Break = "stagger" },
}


func _initialize() -> void:
	rng.seed = 7
	animations()
	var sword: MeshInstance3D = read(packs + "x_fantasy-props-megakit/Exports/glTF/Sword_Bronze.gltf").find_children("*", "MeshInstance3D")[0]
	sword.name = "sword"
	keep("hero", sword, "steel")
	person("hero", "Male", ["Ranger"], [])
	person("man", "Male", ["Peasant", "Ranger"], ["Hair_Buzzed", "Hair_SimpleParted", "Hair_Beard", "Eyebrows_Regular"])
	person("woman", "Female", ["Peasant", "Ranger"], ["Hair_Long", "Hair_Buns", "Hair_SimpleParted", "Eyebrows_Female"])
	monster("withered", false)
	monster("beast", true)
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
		var player: AnimationPlayer = read(packs + folder).find_children("*", "AnimationPlayer")[0]
		for source in CLIPS[pack]:
			var clip: Animation = player.get_animation(source).duplicate()
			clip.loop_mode = Animation.LOOP_LINEAR if source.ends_with("_Loop") or source == "Sword_Idle" else Animation.LOOP_NONE
			for i in range(clip.get_track_count() - 1, -1, -1):
				# Scale never changes; dropping it lets each creature have its own proportions.
				if clip.track_get_type(i) == Animation.TYPE_SCALE_3D:
					clip.remove_track(i)
				else:
					clip.track_set_path(i, NodePath("Skeleton3D:" + clip.track_get_path(i).get_concatenated_subnames()))
			clip.optimize()
			library.add_animation(CLIPS[pack][source], clip)
	ResourceSaver.save(library, "res://models/animations.res", ResourceSaver.FLAG_COMPRESS)


func person(name: String, sex: String, sets: Array, hairs: Array) -> void:
	var model := Node3D.new()
	model.name = name.to_pascal_case()
	var source := read(bodies + "Base Characters/Godot - UE/Superhero_%s_FullBody.gltf" % sex)
	var skeleton: Skeleton3D = source.find_children("*", "Skeleton3D")[0]
	skeleton.get_parent().remove_child(skeleton)
	own(model, model, skeleton)
	for mesh: MeshInstance3D in skeleton.get_children().filter(func(c): return c is MeshInstance3D):
		if mesh.name.containsn("superhero"):
			mesh.name = "Head"
			keep(name, mesh, "skin_" + sex.to_lower(), func(p: Vector3) -> bool: return p.y > 1.43 and absf(p.x) < (0.09 if p.y < 1.53 else 0.16) and (hairs or p.y < 1.75 and p.z > -0.03))
		elif mesh.name.containsn("brow"):
			mesh.free()
		else:
			keep(name, mesh, "eyes")
	for set_name in sets:
		var outfit := read(outfits + "Exports/glTF (Godot-Unreal)/Outfits/%s_%s.gltf" % [sex, set_name])
		for mesh: MeshInstance3D in outfit.find_children("*", "MeshInstance3D"):
			mesh.name = mesh.name.trim_prefix(sex + "_")
			adopt(model, skeleton, mesh)
			keep(name, mesh, "ranger_hero" if name == "hero" else set_name.to_lower())
	for hair in hairs:
		var piece := read(bodies + "Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/%s.gltf" % hair)
		for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D"):
			mesh.name = hair
			adopt(model, skeleton, mesh)
			keep(name, mesh, "hair_2" if "T_Hair_2" in str(mesh.mesh.surface_get_material(0).resource_name) + texture_name(mesh) else "hair_1")
	model.set_script(load("res://puppet.gd"))
	var player := AnimationPlayer.new()
	own(model, model, player)
	player.name = "AnimationPlayer"
	player.add_animation_library("", load("res://models/animations.res"))
	var scene := PackedScene.new()
	scene.pack(model)
	ResourceSaver.save(scene, "res://models/%s.tscn" % name)
	print(name, " ", skeleton.get_children().map(func(c): return c.name))


func texture_name(mesh: MeshInstance3D) -> String:
	return mesh.mesh.surface_get_material(0).resource_name.replace("MI_Hair", "T_Hair")


func own(model: Node, parent: Node, child: Node) -> void:
	child.owner = null
	parent.add_child(child)
	child.owner = model
	for grandchild in child.get_children():
		grandchild.owner = model


func adopt(model: Node, skeleton: Skeleton3D, mesh: MeshInstance3D) -> void:
	mesh.get_parent().remove_child(mesh)
	own(model, skeleton, mesh)
	mesh.skeleton = NodePath("..")


# Saves the mesh with levels of detail, optionally cutting away what the clothes cover.
func keep(owner_name: String, mesh: MeshInstance3D, material: String, inside := Callable()) -> void:
	var importer := ImporterMesh.new()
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
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, mesh.name)
	importer.generate_lods(25, 60, [])
	var result := importer.get_mesh()
	var path := "res://models/meshes/%s_%s.res" % [owner_name, mesh.name.to_snake_case()]
	for s in result.get_surface_count():
		result.surface_set_material(s, load("res://models/materials/%s.tres" % material))
	ResourceSaver.save(result, path, ResourceSaver.FLAG_COMPRESS)
	mesh.mesh = load(path)


# --- creatures: a human body turned to bark, overgrown with roots

const SPINE := ["spine_01", "spine_02", "spine_03"]

func monster(name: String, huge: bool) -> void:
	var model := Node3D.new()
	model.name = name.to_pascal_case()
	var source := read(bodies + "Base Characters/Godot - UE/Superhero_Male_FullBody.gltf")
	var skeleton: Skeleton3D = source.find_children("*", "Skeleton3D")[0]
	skeleton.get_parent().remove_child(skeleton)
	own(model, model, skeleton)
	var skin: Skin
	for mesh: MeshInstance3D in skeleton.get_children().filter(func(c): return c is MeshInstance3D):
		if mesh.name.containsn("superhero"):
			skin = mesh.skin
			mesh.name = "Body"
			keep(name, mesh, "bark_skin", (func(p: Vector3) -> bool: return p.y < 1.62) if huge else Callable())
		elif huge or mesh.name.containsn("brow"):
			mesh.free()
		else:
			keep(name, mesh, "ember")
	if not huge:
		var outfit := read(outfits + "Exports/glTF (Godot-Unreal)/Outfits/Male_Peasant.gltf")
		for mesh: MeshInstance3D in outfit.find_children("*", "MeshInstance3D"):
			if mesh.name.contains("Legs") or mesh.name.contains("Body"):
				mesh.name = mesh.name.trim_prefix("Male_")
				adopt(model, skeleton, mesh)
				keep(name, mesh, "rags")
	var roots := Growth.new(skeleton)
	overgrow(roots, huge)
	attach(model, skeleton, skin, name, "Roots", roots, "root")
	if huge:
		var horns := Growth.new(skeleton)
		antler(horns, 1.0)
		antler(horns, -1.0)
		for side in [-1.0, 1.0]:
			for i in 5:
				horns.tube([Vector3(side * (0.052 - i * 0.005), 1.605, 0.13 + i * 0.05), Vector3(side * (0.05 - i * 0.005), 1.545, 0.135 + i * 0.05)], [0.011, 0.002], "Head", 5)
		attach(model, skeleton, skin, name, "Horns", horns, "bone")
		var skull := Growth.new(skeleton)
		skull.surface(skull_shape, AABB(Vector3(-0.2, -0.2, -0.22), Vector3(0.4, 0.45, 0.72)), 0.0125, Vector3(0, 1.68, 0), "Head")
		attach(model, skeleton, skin, name, "Skull", skull, "bone")
		var eyes := Growth.new(skeleton)
		for side in [-1.0, 1.0]:
			eyes.tube([Vector3(side * 0.07, 1.72, 0.07), Vector3(side * 0.088, 1.722, 0.095)], [0.024, 0.012], "Head", 7)
		attach(model, skeleton, skin, name, "Eyes", eyes, "ember")
		# Ape-like: heavy arms and hands over short legs.
		for side in ["_l", "_r"]:
			skeleton.set_bone_pose_scale(skeleton.find_bone("upperarm" + side), Vector3.ONE * 1.3)
			skeleton.set_bone_pose_scale(skeleton.find_bone("hand" + side), Vector3.ONE * 1.45)
			skeleton.set_bone_pose_scale(skeleton.find_bone("thigh" + side), Vector3.ONE * 1.02)
		skeleton.set_bone_pose_scale(skeleton.find_bone("Head"), Vector3.ONE * 1.2)
	model.set_script(load("res://puppet.gd"))
	var player := AnimationPlayer.new()
	own(model, model, player)
	player.name = "AnimationPlayer"
	player.add_animation_library("", load("res://models/animations.res"))
	var scene := PackedScene.new()
	scene.pack(model)
	ResourceSaver.save(scene, "res://models/%s.tscn" % name)
	print(name, " ", skeleton.get_children().map(func(c): return c.name))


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
	var root := Vector3(side * 0.055, 1.79, -0.03)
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


# Collects geometry that follows the bones of a skeleton.
class Growth:
	var skeleton: Skeleton3D
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()

	func _init(owner: Skeleton3D) -> void:
		skeleton = owner

	func place(bone: String) -> Vector3:
		return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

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
