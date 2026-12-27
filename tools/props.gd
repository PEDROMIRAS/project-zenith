extends SceneTree
# Builds props/ (trees, rocks, houses, temple, market) and the textures of the world from the downloaded packs.
# PACKS as in build.sh; CARDS is the output of bake_plants.py. Pass "textures" to write only the textures, then import, then run again.
var packs := OS.get_environment("PACKS") + "/"
var cards := OS.get_environment("CARDS") + "/"
var village := packs + "x_medieval-village-megakit/Medieval Village MegaKit[Standard]/glTF/"
var fantasy := packs + "x_fantasy-props-megakit/Exports/glTF/"
var rng := RandomNumberGenerator.new()
var mats := {}
var cache := {}


func _initialize() -> void:
	rng.seed = 3
	for folder in ["props/meshes", "props/textures", "terrain/textures"]:
		DirAccess.make_dir_recursive_absolute("res://" + folder)
	if "textures" in OS.get_cmdline_user_args():
		textures()
	else:
		materials()
		nature()
		ruins()
		buildings()
		market()
	quit()


# --- textures

func textures() -> void:
	# Terrain3D wants colour with height, and normal with roughness, in two textures.
	# The numbers are brightness, contrast and saturation: green meadow, earthy path, grey cliffs.
	var ground := {
		grass = ["forrest_ground_01", Vector3(0.62, 1.1, 1.35)], dirt = ["rocky_trail", Vector3(0.75, 1.1, 1.15)], rock = ["cliff_side", Vector3(0.85, 1.05, 0.28)],
		leaves = ["forest_leaves_03", Vector3(1.15, 1.0, 0.95)], cobbles = ["mossy_cobblestone", Vector3(0.8, 1.05, 0.9)],
	}
	for n in ground:
		var source: String = packs + "ph/" + ground[n][0]
		pack(source + "_diff.jpg", source + "_disp.jpg", "res://terrain/textures/%s.webp" % n, ground[n][1])
		pack(source + "_nor.jpg", source + "_rough.jpg", "res://terrain/textures/%s_normal.webp" % n)
	var walls := { stone = "medieval_blocks_02", old_stone = "castle_wall_slates", wall_stone = "stone_wall", planks = "weathered_planks" }
	for n in walls:
		var source: String = packs + "ph/" + walls[n]
		shrink(source + "_diff.jpg", n, 1024)
		shrink(source + "_nor.jpg", n + "_normal", 1024)
		shrink(source + "_rough.jpg", n + "_rough", 1024)
	shrink(village + "T_VineLeaf_png.png", "vine", 512)
	var scans := {
		island_wood = "island_tree_02/textures/island_tree_02", island_twigs = "island_tree_02/textures/island_tree_02_branches",
		leaf_wood = "tree_small_02/textures/tree_small_02", leaf_twigs = "tree_small_02/textures/tree_small_02_branch",
		rock = "rock_moss_set_01/textures/rock_moss_set_01", stump = "tree_stump_01/textures/tree_stump_01", log = "dead_tree_trunk_02/textures/dead_tree_trunk_02",
		fire_pit = "stone_fire_pit/textures/stone_fire_pit", lantern = "wooden_lantern_01/textures/wooden_lantern_01", fern = "fern_02/textures/fern_02",
	}
	for n in scans:
		shrink(packs + "phm/%s_diff_1k.jpg" % scans[n], n, 1024 if n in ["rock", "island_wood", "leaf_wood"] else 512)
		shrink(packs + "phm/%s_nor_gl_1k.jpg" % scans[n], n + "_normal", 1024 if n in ["rock", "island_wood", "leaf_wood"] else 512)
	for n in ["grass", "fir_branch", "leaf_cluster", "island_cluster", "fir_far", "leaf_far", "island_far"]:
		shrink(cards + n + ".png", n, 1024 if n in ["grass", "fir_branch"] else 512)


func shrink(from: String, to: String, size: int) -> void:
	var image := Image.load_from_file(from)
	if image == null:
		push_error("missing " + from)
		return
	var scale := minf(1.0, float(size) / maxi(image.get_width(), image.get_height()))
	image.resize(int(image.get_width() * scale), int(image.get_height() * scale), Image.INTERPOLATE_LANCZOS)
	image.save_webp("res://props/textures/%s.webp" % to, true, 0.9)


func pack(colour: String, alpha: String, to: String, tone := Vector3.ONE) -> void:
	var a := Image.load_from_file(colour)
	var b := Image.load_from_file(alpha)
	a.resize(1024, 1024)
	b.resize(1024, 1024)
	if tone != Vector3.ONE:
		a.adjust_bcs(tone.x, tone.y, tone.z)
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_L8)
	var data := a.get_data()
	var grey := b.get_data()
	for i in grey.size():
		data[i * 4 + 3] = grey[i]
	Image.create_from_data(1024, 1024, false, Image.FORMAT_RGBA8, data).save_webp(to, true, 0.92)


# --- materials

func texture(n: String) -> Texture2D:
	return load("res://props/textures/%s.webp" % n)


func pbr(n: String, map: String, roughness := 0.9, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(map)
	m.albedo_color = tint
	m.roughness = roughness
	if ResourceLoader.exists("res://props/textures/%s_normal.webp" % map):
		m.normal_enabled = true
		m.normal_texture = texture(map + "_normal")
	if ResourceLoader.exists("res://props/textures/%s_rough.webp" % map):
		m.roughness = 1.0
		m.roughness_texture = texture(map + "_rough")
	return keep(n, m)


# What stands between the camera and the player dissolves.
func keep(n: String, m: BaseMaterial3D) -> StandardMaterial3D:
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 0.6
	m.distance_fade_max_distance = 3.2
	ResourceSaver.save(m, "res://props/%s.tres" % n)
	mats[n] = load("res://props/%s.tres" % n)
	return mats[n]


func block_mat(n: String, map: String, scale: float, tint := Color.WHITE) -> void:
	var m := pbr(n, map, 0.95, tint)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	keep(n, m)


func leaf_mat(n: String, map: String, tint := Color.WHITE, brightness := 1.0, glow := 0.0, sway := 0.05) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://leaves.gdshader")
	m.set_shader_parameter("albedo", texture(map))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("brightness", brightness)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("sway", sway)
	ResourceSaver.save(m, "res://props/%s.tres" % n)
	mats[n] = load("res://props/%s.tres" % n)
	return m


func materials() -> void:
	for n in ["uneven_brick", "rock_trim", "brick", "island_wood", "island_twigs", "leaf_wood", "leaf_twigs", "rock", "stump", "log", "fire_pit", "lantern"]:
		pbr(n, n)
	for n in ["wood_trim", "round_tiles", "plaster"]:
		pbr(n, n)
	pbr("ornaments", "ornaments").metallic = 0.6
	pbr("light_wood", "island_wood", 0.8, Color(1.25, 1.2, 1.1))
	pbr("light_twigs", "island_twigs", 0.8, Color(1.25, 1.2, 1.1))
	block_mat("stone", "stone", 0.33, Color(0.66, 0.74, 0.76))
	block_mat("old_stone", "old_stone", 0.4, Color(0.8, 0.82, 0.82))
	block_mat("wall_stone", "wall_stone", 0.4)
	block_mat("planks", "planks", 0.6)
	leaf_mat("island_leaves", "island_cluster", Color(0.72, 0.85, 0.6), 1.25)
	leaf_mat("leaf_leaves", "leaf_cluster", Color(0.8, 0.85, 0.6), 1.15)
	leaf_mat("golden_leaves", "island_cluster", Color(1.0, 0.72, 0.26), 2.6, 0.9)
	leaf_mat("fir", "fir_branch", Color(0.72, 0.85, 0.72), 1.2, 0.0, 0.03)
	leaf_mat("fern_leaves", "fern", Color(0.85, 1.0, 0.7), 1.1, 0.0, 0.02)
	leaf_mat("vine", "vine", Color(0.7, 0.85, 0.6), 1.0, 0.0, 0.01)
	for n in ["fir_far", "leaf_far", "island_far"]:
		leaf_mat(n, n, Color(0.78, 0.88, 0.68), 1.2, 0.0, 0.0)
	var grass := leaf_mat("grass", "grass", Color(1.0, 0.97, 0.52), 1.7, 0.0, 0.09)
	grass.set_shader_parameter("ground", Color("6f6430"))
	grass.set_shader_parameter("rooted", true)
	grass.set_shader_parameter("fade_start", 45.0)
	grass.set_shader_parameter("fade_end", 58.0)
	ResourceSaver.save(grass, "res://props/grass.tres")
	var wheat := grass.duplicate()
	wheat.set_shader_parameter("tint", Color(1.0, 0.78, 0.36))
	wheat.set_shader_parameter("brightness", 4.2)
	wheat.set_shader_parameter("ground", Color("9a7a3a"))
	ResourceSaver.save(wheat, "res://props/wheat.tres")
	mats["wheat"] = load("res://props/wheat.tres")
	var bark: StandardMaterial3D = load("res://models/materials/root.tres").duplicate()
	bark.albedo_color = Color(0.85, 0.8, 0.78)
	keep("fir_bark", bark)
	var root := bark.duplicate()
	root.albedo_color = Color(0.36, 0.3, 0.42)
	root.uv1_scale = Vector3(2, 1.2, 1)
	keep("dark_root", root)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("2a2018")
	glass.emission_enabled = true
	glass.emission = Color("ff9d45")
	glass.emission_energy_multiplier = 0.9
	glass.roughness = 0.2
	keep("glass", glass)


# --- meshes

class Pile:
	# Gathers pieces by material, so that a whole house is a handful of draw calls.
	var tools := {}

	func tool(material: String) -> SurfaceTool:
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		return tools[material]

	# Loose triangles are kept apart, because appended meshes carry an index and they do not.
	func loose(material: String) -> SurfaceTool:
		return tool(material + "+")

	func join() -> void:
		for name in tools.keys().filter(func(k): return k.ends_with("+")):
			tools[name].index()
			tool(name.trim_suffix("+")).append_from(tools[name].commit(), 0, Transform3D.IDENTITY)
			tools.erase(name)

	func add(mesh: Mesh, surface: int, material: String, where: Transform3D) -> void:
		tool(material).append_from(mesh, surface, where)


func scan(path: String) -> Array:
	if not cache.has(path):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path, state) != OK:
			push_error("cannot read " + path)
			return []
		var scene := doc.generate_scene(state)
		var found := []
		for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D"):
			var where := mesh.transform
			var parent := mesh.get_parent()
			while parent is Node3D and parent != scene:
				where = parent.transform * where
				parent = parent.get_parent()
			for s in mesh.mesh.get_surface_count():
				var m := mesh.mesh.surface_get_material(s)
				found.append([mesh.mesh, s, m.resource_name if m else "", where])
		cache[path] = found
	return cache[path]


# Rebuilds the arrays plainly: append_from needs every piece of a material to have the same format.
func plain(mesh: Mesh, surface: int) -> ArrayMesh:
	var key := [mesh, surface]
	if not cache.has(key):
		var from := mesh.surface_get_arrays(surface)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			arrays[i] = from[i]
		if arrays[Mesh.ARRAY_TEX_UV] == null:
			var uv := PackedVector2Array()
			uv.resize(arrays[Mesh.ARRAY_VERTEX].size())
			arrays[Mesh.ARRAY_TEX_UV] = uv
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		cache[key] = result
	return cache[key]


func put(pile: Pile, path: String, where := Transform3D.IDENTITY, names := {}) -> void:
	for part in scan(path):
		var material: String = part[2]
		for from in names:
			if from == "" or from in material:
				material = names[from]
				break
		pile.add(plain(part[0], part[1]), 0, material, where * part[3])


func commit(n: String, pile: Pile) -> Mesh:
	var importer := ImporterMesh.new()
	pile.join()
	for material in pile.tools:
		var tool: SurfaceTool = pile.tools[material]
		tool.index()
		tool.generate_tangents()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, null, material)
	importer.generate_lods(30, 60, [])
	var mesh := importer.get_mesh()
	var i := 0
	for material in pile.tools:
		if not mats.has(material):
			mats[material] = load("res://models/materials/%s.tres" % material)
		mesh.surface_set_material(i, mats[material])
		i += 1
	var path := "res://props/meshes/%s.res" % n
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	return load(path)


func box(pile: Pile, material: String, size: Vector3, center: Vector3, turn := Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	pile.add(plain(mesh, 0), 0, material, Transform3D(Basis.from_euler(turn * PI / 180.0), center))


# A smooth tube along the points; v grows with the length so that bark does not stretch.
func tube(pile: Pile, material: String, points: Array, radii: Array, sides := 9) -> void:
	var tool := pile.loose(material)
	var rings := []
	var run := 0.0
	var x := Vector3.RIGHT
	for i in points.size():
		var ahead: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		x = (x - ahead * x.dot(ahead)).normalized() if absf(x.dot(ahead)) < 0.95 else ahead.cross(Vector3(0.3, 0.2, 1)).normalized()
		var z := x.cross(ahead)
		if i > 0:
			run += points[i].distance_to(points[i - 1])
		var ring := []
		for s in sides + 1:
			var out := x * cos(TAU * s / sides) + z * sin(TAU * s / sides)
			ring.append([points[i] + out * radii[i], out, Vector2(float(s) / sides * maxf(1.0, roundf(radii[0] * 4.0)), run)])
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			for v in [rings[i][s], rings[i][s + 1], rings[i + 1][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s]]:
				tool.set_normal(v[1])
				tool.set_uv(v[2])
				tool.add_vertex(v[0])


func card(pile: Pile, material: String, center: Vector3, right: Vector3, up: Vector3, normal: Vector3) -> void:
	var tool := pile.loose(material)
	for v in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(v[0] * 0.5 + 0.5, 0.5 - v[1] * 0.5))
		tool.add_vertex(center + right * v[0] + up * v[1])


# --- scenes

func body(n: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = n.to_pascal_case()
	return b


func add(parent: Node, child: Node, n: String) -> void:
	child.name = n
	parent.add_child(child)
	child.owner = parent if parent.owner == null else parent.owner


func shape(b: Node, s: Shape3D, where: Vector3, turn := 0.0) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = where
	c.rotation_degrees.y = turn
	add(b, c, "CollisionShape3D%d" % b.get_child_count())


func cylinder(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c


func block(s: Vector3) -> BoxShape3D:
	var c := BoxShape3D.new()
	c.size = s
	return c


func seen(b: Node, mesh: Mesh, n := "Mesh") -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	add(b, i, n)
	return i


func save(b: Node, n: String) -> void:
	var scene := PackedScene.new()
	scene.pack(b)
	ResourceSaver.save(scene, "res://props/%s.tscn" % n)


# --- nature

func nature() -> void:
	var size := 0.0
	for n in [["oak1", "island", 2.5, 0.0], ["oak2", "leaf", 2.1, 0.0], ["oak3", "island", 2.9, 130.0]]:
		var pile := Pile.new()
		var where := Transform3D(Basis(Vector3.UP, deg_to_rad(n[3])).scaled(Vector3.ONE * n[2]), Vector3(0, -0.15, 0))
		var names := { "leaves": n[1] + "_leaves", "branch": n[1] + "_twigs", "": n[1] + "_wood" }
		put(pile, cards + n[1] + "_tree.glb", where, names)
		var height: float = n[2] * (3.4 if n[1] == "island" else 4.55)
		size = n[2] * (4.3 if n[1] == "island" else 4.55 * 1.02)
		tree(n[0], pile, n[1] + "_far", size, height, 0.55)
	for n in 3:
		var pile := Pile.new()
		var h := 9.0 + n * 2.4
		fir(pile, h)
		tree("pine%d" % (n + 1), pile, "fir_far", h * 0.6, h, 0.35)
	for n in 6:
		var pile := Pile.new()
		put(pile, cards + "rock0%d.glb" % (n + 1), Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3.ZERO), { "": "rock" })
		solid("rock%d" % (n + 1), pile)
	for n in [["stump", "tree_stump_01", 1.0], ["log", "dead_tree_trunk_02", 1.5]]:
		var pile := Pile.new()
		put(pile, cards + n[1] + ".glb", Transform3D(Basis().scaled(Vector3.ONE * n[2]), Vector3(0, 0.1, 0)), { "": n[0] })
		solid(n[0], pile)
	var fern := Pile.new()
	put(fern, cards + "fern_02_c.glb", Transform3D(Basis().scaled(Vector3.ONE * 1.4), Vector3.ZERO), { "": "fern_leaves" })
	instanced("fern", [commit("fern", fern)])
	# Three crossed photographs of a tuft; their normals point up so that the meadow is lit like the ground.
	var tuft := Pile.new()
	for i in 3:
		var a := PI * i / 3 + 0.2
		card(tuft, "grass", Vector3(0, 0.27, 0), Vector3(cos(a), 0, sin(a)) * 0.6, Vector3.UP * 0.3, Vector3.UP)
	instanced("grass", [commit("grass", tuft)])
	var wheat := Pile.new()
	for i in 3:
		var a := PI * i / 3 + 0.2
		card(wheat, "wheat", Vector3(0, 0.45, 0), Vector3(cos(a), 0, sin(a)) * 0.42, Vector3.UP * 0.5, Vector3.UP)
	instanced("wheat", [commit("wheat", wheat)])
	roots()
	light_tree()


# A solid tree up close and its crossed photographs from afar; the same pair serves the slopes.
func tree(n: String, pile: Pile, photo: String, width: float, height: float, trunk: float) -> void:
	var near := commit(n, pile)
	var far_pile := Pile.new()
	var ratio := 0.586 if photo == "fir_far" else 1.0
	var tall := width / ratio if ratio < 1.0 else width
	for turn in [0.3, 0.3 + PI / 2]:
		card(far_pile, photo, Vector3(0, tall / 2 - 0.2, 0), Vector3(cos(turn), 0, sin(turn)) * tall * ratio / 2, Vector3.UP * tall / 2, Vector3(0, 0.8, 0.6))
	var far := commit(n + "_far", far_pile)
	var b := body(n)
	shape(b, cylinder(trunk, 6.0), Vector3(0, 3, 0))
	seen(b, near).visibility_range_end = 75.0
	var distant := seen(b, far, "Far")
	distant.visibility_range_begin = 75.0
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	save(b, n)
	instanced(n + "_slope", [near, far])


# What Terrain3D scatters: one mesh per level of detail.
func instanced(n: String, meshes: Array) -> void:
	var b := Node3D.new()
	b.name = n.to_pascal_case()
	for i in meshes.size():
		seen(b, meshes[i], "MeshLOD%d" % i)
	save(b, n)


func fir(pile: Pile, h: float) -> void:
	tube(pile, "fir_bark", [Vector3(0, -0.5, 0), Vector3(0, 0.4, 0), Vector3(0, h * 0.5, 0), Vector3(0, h, 0)], [h * 0.034, h * 0.024, h * 0.014, 0.01], 9)
	var y := h * 0.13
	var turn := 0.0
	while y < h * 0.98:
		var t := y / h
		var reach := (pow(1.0 - t, 0.85) * h * 0.29 + 0.3) * rng.randf_range(0.85, 1.1)
		var count := 7 if t < 0.8 else 5
		for i in count:
			var a := turn + TAU * i / count + rng.randf_range(-0.25, 0.25)
			var drop := lerpf(-0.32, 0.5, t) + rng.randf_range(-0.1, 0.1)
			var out := Vector3(cos(a), drop, sin(a)).normalized()
			var side := out.cross(Vector3.UP).normalized()
			var tilt := side.rotated(out, rng.randf_range(-0.35, 0.35))
			var center := Vector3(0, y, 0) + out * reach * 0.5
			card(pile, "fir", center, out * reach * 0.52, tilt * reach * 0.36, (Vector3.UP + out * 0.8).normalized())
			card(pile, "fir", center + Vector3.UP * reach * 0.05, out * reach * 0.47, tilt.rotated(out, 1.1) * reach * 0.27, (Vector3.UP * 0.6 + out).normalized())
		turn += 0.45
		y += h * 0.034 * (1.25 - 0.5 * t)


func solid(n: String, pile: Pile) -> void:
	var mesh := commit(n, pile)
	var b := body(n)
	shape(b, mesh.create_convex_shape(true, true), Vector3.ZERO)
	seen(b, mesh)
	save(b, n)


func roots() -> void:
	for n in 2:
		var pile := Pile.new()
		for k in 5:
			var a := rng.randf() * TAU
			var dir := Vector3(cos(a), 0, sin(a))
			var side := dir.cross(Vector3.UP)
			var start := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
			var span := rng.randf_range(2.2, 4.6)
			var high := rng.randf_range(0.6, 2.2)
			var r := rng.randf_range(0.13, 0.28)
			var points := []
			var radii := []
			for i in 17:
				var t := i / 16.0
				points.append(start + dir * span * t + side * sin(t * 5.0 + k) * 0.4 + Vector3.UP * (sin(t * PI) * high * (1.0 + 0.15 * sin(t * 21.0 + k)) - 0.4))
				radii.append(r * (1.15 - t * 0.95) * (1.0 + 0.12 * sin(t * 33.0)))
				if i in [4, 7, 10, 13]:
					var thorn: Vector3 = (Vector3.UP + side * rng.randf_range(-1.2, 1.2) + dir * 0.4).normalized() * rng.randf_range(0.3, 0.7)
					tube(pile, "dark_root", [points[i], points[i] + thorn * 0.55 + side * 0.05, points[i] + thorn], [r * 0.4, r * 0.22, 0.004], 6)
			tube(pile, "dark_root", points, radii, 10)
		var b := Node3D.new()
		b.name = "Root%d" % (n + 1)
		b.add_to_group("dark_roots", true)
		seen(b, commit("root%d" % (n + 1), pile))
		save(b, "root%d" % (n + 1))


# The same ancient tree, four times larger: bare wood, and the leaves apart for when the light returns.
func light_tree() -> void:
	var wood := Pile.new()
	var leaves := Pile.new()
	var where := Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * 3.6), Vector3(0, -0.5, 0))
	for part in scan(cards + "island_tree.glb"):
		if "leaves" in part[2]:
			leaves.add(plain(part[0], part[1]), 0, "golden_leaves", where * part[3])
		else:
			wood.add(plain(part[0], part[1]), 0, "light_twigs" if "branch" in part[2] else "light_wood", where * part[3])
	commit("light_tree", wood)
	commit("light_canopy", leaves)


# --- ruins and stonework

# Rows of blocks; the top crumbles by the given amount.
func masonry(pile: Pile, material: String, width: float, height: float, depth: float, ruin: float) -> void:
	var tall := 0.42
	var rows := int((height + 0.8) / tall)
	var crumble := FastNoiseLite.new()
	crumble.seed = rng.randi()
	crumble.frequency = 0.07
	for row in rows:
		var x := -width / 2 + (0.0 if row % 2 else -0.45)
		while x < width / 2 - 0.05:
			var long := rng.randf_range(0.7, 1.15)
			var left := maxf(x, -width / 2)
			var right := minf(x + long, width / 2)
			var y := -0.8 + (row + 0.5) * tall
			if right - left > 0.12 and y < height * (1.0 - ruin * (0.5 + crumble.get_noise_1d(x * 2.0))):
				var jut := rng.randf_range(-0.05, 0.05)
				box(pile, material, Vector3(right - left - 0.015, tall - 0.015, depth + jut), Vector3((left + right) / 2, y, jut * 0.3), Vector3(0, rng.randf_range(-1.2, 1.2), 0))
			x += long


func ruins() -> void:
	for n in [["ruin_wall", "old_stone", 6.0, 4.6, 0.9, 0.75], ["village_wall", "wall_stone", 6.0, 1.25, 0.6, 0.12]]:
		var pile := Pile.new()
		masonry(pile, n[1], n[2], n[3], n[4], n[5])
		if n[0] == "ruin_wall":
			for i in 6:
				box(pile, n[1], Vector3(0.7, 0.4, 0.5) * rng.randf_range(0.6, 1.2), Vector3(rng.randf_range(-3, 3), 0.05, rng.randf_range(0.7, 1.6)), Vector3(rng.randf_range(-20, 20), rng.randf() * 180, rng.randf_range(-20, 20)))
		var b := body(n[0])
		shape(b, block(Vector3(n[2], n[3] + 2.0, n[4])), Vector3(0, n[3] / 2, 0))
		seen(b, commit(n[0], pile))
		save(b, n[0])
	for n in [["column", 7.0], ["column_broken", 3.6]]:
		var pile := Pile.new()
		box(pile, "old_stone", Vector3(2.3, 0.8, 2.3), Vector3(0, 0.1, 0))
		box(pile, "stone", Vector3(1.95, 0.3, 1.95), Vector3(0, 0.62, 0))
		shaft(pile, Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), n[1] - 0.75, 0.74, 0.6, n[0] == "column_broken")
		if n[0] == "column":
			box(pile, "stone", Vector3(1.55, 0.3, 1.55), Vector3(0, n[1] + 0.12, 0))
			box(pile, "old_stone", Vector3(2.1, 0.45, 2.1), Vector3(0, n[1] + 0.48, 0))
		var b := body(n[0])
		shape(b, cylinder(1.0, n[1] + 2.0), Vector3(0, n[1] / 2, 0))
		seen(b, commit(n[0], pile))
		save(b, n[0])
	var fallen := Pile.new()
	shaft(fallen, Transform3D(Basis.from_euler(Vector3(0, 0.12, PI / 2 + 0.03)), Vector3(3.2, 0.5, 0.2)), 3.0, 0.7, 0.66, true)
	shaft(fallen, Transform3D(Basis.from_euler(Vector3(0.2, -0.25, PI / 2 - 0.05)), Vector3(-0.4, 0.45, 0.3)), 2.8, 0.66, 0.62, true)
	for i in 8:
		box(fallen, "old_stone", Vector3(0.6, 0.4, 0.5) * rng.randf_range(0.5, 1.2), Vector3(rng.randf_range(-3, 3), 0.1, rng.randf_range(-1.6, 1.8)), Vector3(rng.randf_range(-25, 25), rng.randf() * 180, 10))
	var b := body("column_fallen")
	shape(b, block(Vector3(6.6, 2.6, 1.8)), Vector3(0, 0.6, 0.2))
	seen(b, commit("column_fallen", fallen))
	save(b, "column_fallen")


# A fluted drum column; the broken ones end in a slant.
func shaft(pile: Pile, where: Transform3D, height: float, low: float, high: float, broken: bool) -> void:
	var tool := pile.loose("stone")
	var sides := 48
	var rows := 14
	var ring := func(row: int, s: int) -> Array:
		var t := float(row) / rows
		var a := TAU * s / sides
		var flute := 0.94 + 0.06 * absf(cos(a * 8.0))
		# Joints between drums.
		var joint := 0.97 if row % 4 == 0 else 1.0
		var r := lerpf(low, high, t * t) * flute * joint
		var y := t * height
		if broken and t > 0.7:
			y -= (t - 0.7) / 0.3 * (0.6 + 0.6 * cos(a + 1.0) + 0.25 * sin(a * 5.0))
		var slope := sin(a * 8.0) * signf(cos(a * 8.0)) * 0.35
		return [Vector3(cos(a) * r, y, sin(a) * r), (Vector3(cos(a), 0, sin(a)) + Vector3(-sin(a), 0, cos(a)) * slope).normalized()]
	for row in rows:
		for s in sides:
			for v in [ring.call(row, s), ring.call(row, s + 1), ring.call(row + 1, s), ring.call(row, s + 1), ring.call(row + 1, s + 1), ring.call(row + 1, s)]:
				tool.set_normal(where.basis * v[1])
				tool.set_uv(Vector2.ZERO)
				tool.add_vertex(where * v[0])
	for end in [0, rows]:
		var center := Vector3(0, 0.0 if end == 0 else height - (0.6 if broken else 0.0), 0)
		for s in sides:
			var a: Vector3 = ring.call(end, s)[0]
			var b: Vector3 = ring.call(end, s + 1)[0]
			for v in ([center, b, a] if end == 0 else [center, a, b]):
				tool.set_normal(where.basis * (Vector3.DOWN if end == 0 else Vector3.UP))
				tool.set_uv(Vector2.ZERO)
				tool.add_vertex(where * v)


# --- buildings, from the modular kit: walls of 2 x 3 metres facing +Z

const KIT := { WoodTrim = "wood_trim", Plaster = "plaster", UnevenBrick = "uneven_brick", RoundTiles = "round_tiles", RockTrim = "rock_trim", Brick = "brick", MetalOrnaments = "ornaments", WindowGlass = "glass", Vine = "vine" }

func kit(pile: Pile, piece: String, x: float, y: float, z: float, turn: float) -> void:
	put(pile, village + piece + ".gltf", Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z)), KIT)


# The ridge runs along X and the door looks to +Z. The letters of each floor are its front walls:
# D door, W window with shutters, w small window, . plain.
func house(n: String, span: int, fronts: Array, lower: String, upper: String, chimney: float) -> void:
	var pile := Pile.new()
	var long: int = fronts[0].length() * 2
	var half := long / 2.0
	var deep := span / 2.0
	for f in fronts.size():
		var style := lower if f == 0 else upper
		var y := f * 3.0
		for i in long / 2:
			var x := -half + 1 + i * 2
			wall(pile, style, fronts[f][i], x, y, deep, 0)
			wall(pile, style, "W" if (i + f) % 3 == 1 else ".", x, y, -deep, 180)
		for i in span / 2:
			var z := -deep + 1 + i * 2
			wall(pile, style, "w" if i % 2 == 0 else ".", half, y, z, 90)
			wall(pile, style, "w" if i % 2 == 1 else ".", -half, y, z, -90)
		for x in [-1, 1]:
			for z in [-1, 1]:
				kit(pile, "Corner_Exterior_Wood", x * half, y, z * deep, 0)
	var top := fronts.size() * 3.0
	kit(pile, "Roof_RoundTiles_%dx%d" % [span, long], 0, top, 0, 90)
	kit(pile, "Roof_Front_Brick%d" % span, half, top, 0, 90)
	kit(pile, "Roof_Front_Brick%d" % span, -half, top, 0, -90)
	kit(pile, "Prop_Chimney", half * chimney, top + span * 0.2, -deep * 0.45, 0)
	# Stone below the ground line, for uneven land.
	box(pile, "wall_stone", Vector3(long + 0.25, 1.6, span + 0.25), Vector3(0, -0.72, 0))
	box(pile, "wall_stone", Vector3(2.0, 0.24, 1.0), Vector3(-half + 1 + fronts[0].find("D") * 2, 0.0, deep + 0.6))
	var b := body(n)
	shape(b, block(Vector3(long + 0.5, 10, span + 0.5)), Vector3(0, 4, 0))
	seen(b, commit(n, pile))
	var smoke := Marker3D.new()
	smoke.position = Vector3(half * chimney, top + span * 0.2 + 3.1, -deep * 0.45)
	add(b, smoke, "Smoke")
	save(b, n)


func wall(pile: Pile, style: String, kind: String, x: float, y: float, z: float, turn: float) -> void:
	match kind:
		"D":
			kit(pile, "Wall_%s_Door_Round" % style, x, y, z, turn)
			kit(pile, "DoorFrame_Round_WoodDark", x, y, z, turn)
			var door := Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z)) * Transform3D(Basis.IDENTITY, Vector3(-0.51, 0, -0.08))
			put(pile, village + "Door_2_Round.gltf", door, KIT)
		"W":
			kit(pile, "Wall_%s_Window_Wide_Flat" % style, x, y, z, turn)
			kit(pile, "Window_Wide_Flat1", x, y, z, turn)
			kit(pile, "WindowShutters_Wide_Flat_Open", x, y, z, turn)
		"w":
			kit(pile, "Wall_%s_Window_Thin_Round" % style, x, y, z, turn)
			kit(pile, "Window_Thin_Round1", x, y, z, turn)
		_:
			kit(pile, "Wall_Plaster_WoodGrid" if style == "Plaster" else "Wall_%s_Straight" % style, x, y, z, turn)


func buildings() -> void:
	house("house_low", 6, ["WDW."], "Plaster", "Plaster", 0.6)
	house("house_tall", 6, ["wDW", "W.W"], "UnevenBrick", "Plaster", -0.55)
	forge()
	house("tavern", 8, ["WwDWW", "W.W.W"], "UnevenBrick", "Plaster", 0.7)
	var well := Pile.new()
	for row in 4:
		for i in 11:
			var a := TAU * (i + row * 0.5) / 11
			box(well, "wall_stone", Vector3(0.8, 0.3, 0.42), Vector3(cos(a) * 1.2, -0.15 + row * 0.31, sin(a) * 1.2), Vector3(0, 90 - rad_to_deg(a), rng.randf_range(-1, 1)))
	for x in [-1.15, 1.15]:
		box(well, "planks", Vector3(0.18, 2.6, 0.18), Vector3(x, 1.3, 0))
	tube(well, "planks", [Vector3(-1.3, 2.0, 0), Vector3(1.3, 2.0, 0)], [0.09, 0.09], 8)
	for side in [-1, 1]:
		for i in 7:
			box(well, "planks", Vector3(0.42, 0.05, 1.45), Vector3(-1.32 + i * 0.44, 2.75 + rng.randf_range(-0.01, 0.01), side * 0.55), Vector3(side * 36, 0, 0))
	put(well, fantasy + "Bucket_Wooden_1.gltf", Transform3D(Basis.IDENTITY, Vector3(0.75, 1.1, 0.9)), TRIM)
	var b := body("well")
	shape(b, cylinder(1.5, 4), Vector3(0, 1, 0))
	seen(b, commit("well", well))
	save(b, "well")
	var lamp := Pile.new()
	box(lamp, "planks", Vector3(0.16, 3.4, 0.16), Vector3(0, 1.4, 0))
	box(lamp, "planks", Vector3(0.95, 0.11, 0.11), Vector3(0.35, 2.95, 0))
	box(lamp, "planks", Vector3(0.07, 0.75, 0.07), Vector3(0.25, 2.65, 0), Vector3(0, 0, -40))
	put(lamp, cards + "wooden_lantern_01.glb", Transform3D(Basis().scaled(Vector3.ONE * 1.15), Vector3(0.7, 2.32, 0)), { "glass": "glass", "": "lantern" })
	b = body("lamp")
	shape(b, cylinder(0.15, 4), Vector3(0, 2, 0))
	seen(b, commit("lamp", lamp))
	var light := OmniLight3D.new()
	light.light_color = Color("ffab57")
	light.light_energy = 1.8
	light.omni_range = 9.0
	light.position = Vector3(0.7, 2.4, 0.25)
	add(b, light, "Light")
	save(b, "lamp")


# An open shed with a stone hearth at the back; the front is +Z.
func forge() -> void:
	var pile := Pile.new()
	for x in [-2.6, 2.6]:
		for z in [-1.9, 1.9]:
			box(pile, "planks", Vector3(0.24, 3.2 - z * 0.14, 0.24), Vector3(x, 1.5 - z * 0.07, z))
	for z in [-1.9, 1.9]:
		box(pile, "planks", Vector3(5.6, 0.2, 0.2), Vector3(0, 3.1 - z * 0.14, z))
	for i in 15:
		box(pile, "planks", Vector3(0.42, 0.06, 5.0), Vector3(-2.95 + i * 0.42, 3.28 + rng.randf_range(-0.015, 0.015), 0), Vector3(7.8, 0, rng.randf_range(-1, 1)))
	box(pile, "wall_stone", Vector3(5.4, 3.0, 0.4), Vector3(0, 0.9, -2.0))
	var b := body("forge")
	var hearth := Vector3(0, 0, -1.1)
	for side in [[Vector3(2.0, 0.85, 1.3), Vector3(0, 0.42, 0)], [Vector3(0.35, 1.0, 1.3), Vector3(-0.82, 1.3, 0)], [Vector3(0.35, 1.0, 1.3), Vector3(0.82, 1.3, 0)], [Vector3(2.0, 0.4, 1.4), Vector3(0, 1.95, 0)], [Vector3(1.1, 2.6, 0.9), Vector3(0, 3.3, -0.1)]]:
		box(pile, "wall_stone", side[0], hearth + side[1])
	for i in 26:
		box(pile, "glass" if i % 3 else "fir_bark", Vector3.ONE * rng.randf_range(0.08, 0.2), hearth + Vector3(rng.randf_range(-0.55, 0.55), 0.9, rng.randf_range(-0.45, 0.45)), Vector3(rng.randf() * 90, rng.randf() * 90, 0))
	shape(b, block(Vector3(5.6, 4, 2.4)), Vector3(0, 1.6, -1.0))
	seen(b, commit("forge", pile))
	var light := OmniLight3D.new()
	light.light_color = Color("ff7a2e")
	light.light_energy = 3.0
	light.omni_range = 7.0
	light.position = Vector3(0, 1.5, 0.2)
	add(b, light, "Light")
	save(b, "forge")
	var hammer := Pile.new()
	tube(hammer, "planks", [Vector3(0, -0.12, 0), Vector3(0, 0.3, 0)], [0.018, 0.018], 7)
	box(hammer, "steel", Vector3(0.18, 0.08, 0.08), Vector3(0, 0.32, 0))
	commit("hammer", hammer)


# --- market and work places

const TRIM := { Banner = "trim_cloth", Cloth = "trim_cloth", Furniture = "trim_furniture", Metal = "trim_metal", Props = "trim_props" }

func market() -> void:
	var files := {
		stall = "Stall_Empty", stall_cart = "Stall_Cart_Empty", barrel = "Barrel", apples = "Barrel_Apples", crate = "Crate_Wooden", crate_apples = "FarmCrate_Apple", crate_carrots = "FarmCrate_Carrot",
		bench = "Bench", table = "Table_Large", stool = "Stool", anvil = "Anvil_Log", workbench = "Workbench", weapons = "WeaponStand", dummy = "Dummy", cauldron = "Cauldron",
		shelf = "Shelf_Small_Bottles", bucket = "Bucket_Wooden_1", banner = "Banner_1_Cloth", chest = "Chest_Wood", bag = "Bag", cabinet = "Cabinet",
	}
	for n in files:
		var pile := Pile.new()
		put(pile, fantasy + files[n] + ".gltf", Transform3D.IDENTITY, TRIM)
		if n == "weapons":
			for i in 4:
				put(pile, fantasy + ("Sword_Bronze" if i < 3 else "Axe_Bronze") + ".gltf", Transform3D(Basis.from_euler(Vector3(-0.28, 0, PI)), Vector3(-0.42 + i * 0.28, 0.95, 0.1)), { "": "steel" })
		goods(n, pile, n not in ["bucket", "bag", "shelf", "banner"])
	var yard := { wagon = "Prop_Wagon", fence = "Prop_WoodenFence_Single" }
	for n in yard:
		var pile := Pile.new()
		put(pile, village + yard[n] + ".gltf", Transform3D.IDENTITY, KIT)
		goods(n, pile, true)
	var pit := Pile.new()
	put(pit, cards + "stone_fire_pit.glb", Transform3D(Basis().scaled(Vector3.ONE * 1.1), Vector3(0, 0.12, 0)), { "": "fire_pit" })
	for i in 5:
		var a := TAU * i / 5
		tube(pit, "fir_bark", [Vector3(cos(a) * 0.45, 0.1, sin(a) * 0.45), Vector3(cos(a + 2.8) * 0.12, 0.42, sin(a + 2.8) * 0.12)], [0.06, 0.05], 7)
	goods("fire_pit", pit, true)
	tavern_inside()
	items()


func goods(n: String, pile: Pile, blocks: bool) -> void:
	var mesh := commit(n, pile)
	var b := body(n)
	if blocks:
		var size := mesh.get_aabb()
		shape(b, block(size.size), size.get_center())
	seen(b, mesh)
	print(n, " ", mesh.get_aabb())
	save(b, n)


# --- the inside of the tavern: a common room of 12 x 8 metres and a bedroom to its left; the way out is at (1, 0, 4)

func tavern_inside() -> void:
	var pile := Pile.new()
	for i in 24:
		box(pile, "planks", Vector3(16.4, 0.12, 0.33), Vector3(-2, -0.06 + rng.randf_range(-0.004, 0.004), -4.0 + i * 0.345))
	for i in 24:
		box(pile, "planks", Vector3(16.4, 0.08, 0.34), Vector3(-2, 4.64, -4.0 + i * 0.345))
	# Behind the joints of the boards.
	for y in [-0.17, 4.74]:
		box(pile, "planks", Vector3(17, 0.1, 8.8), Vector3(-2, y, 0))
	for i in 9:
		box(pile, "planks", Vector3(0.24, 0.26, 8.2), Vector3(-10 + i * 2, 4.48, 0))
	for i in 8:
		var x := -9.0 + i * 2
		var window := i in [0, 3, 6]
		inner_wall(pile, "Window_Wide_Flat" if window else "Straight", x, -4, 0)
		if i == 5:
			wall(pile, "Plaster", "D", x, 0, 4, 180)
		else:
			inner_wall(pile, "Window_Wide_Flat" if i in [2, 7] else "Straight", x, 4, 180)
	for i in 4:
		var z := -3.0 + i * 2
		kit(pile, "Wall_UnevenBrick_Straight", 6, 0, z, -90)
		inner_wall(pile, "Straight", -10, z, 90)
		if i == 2:
			kit(pile, "Wall_Plaster_Door_Flat", -6, 0, z, 90)
			kit(pile, "DoorFrame_Flat_WoodDark", -6, 0, z, 90)
		else:
			inner_wall(pile, "Straight", -6, z, 90)
	# A second row of walls, cut by the ceiling, and the beam that hides the joint.
	for i in 8:
		inner_wall(pile, "Straight", -9.0 + i * 2, -4, 0, 3)
		inner_wall(pile, "Straight", -9.0 + i * 2, 4, 180, 3)
	for i in 4:
		kit(pile, "Wall_UnevenBrick_Straight", 6, 3, -3.0 + i * 2, -90)
		inner_wall(pile, "Straight", -10, -3.0 + i * 2, 90, 3)
		inner_wall(pile, "Straight", -6, -3.0 + i * 2, 90, 3)
	for z in [-4, 4]:
		box(pile, "planks", Vector3(16.4, 0.22, 0.3), Vector3(-2, 3.0, z))
	for x in [-10, -6, 6]:
		box(pile, "planks", Vector3(0.36, 0.22, 8.2), Vector3(x, 3.0, 0))
	# Hearth on the right.
	for part in [[Vector3(0.9, 1.3, 0.4), Vector3(5.5, 0.65, -2.1)], [Vector3(0.9, 1.3, 0.4), Vector3(5.5, 0.65, 0.1)], [Vector3(1.0, 0.35, 2.7), Vector3(5.45, 1.45, -1)], [Vector3(0.8, 3.1, 2.0), Vector3(5.6, 3.15, -1)], [Vector3(1.3, 0.14, 2.6), Vector3(5.3, 0.05, -1)]]:
		box(pile, "wall_stone", part[0], part[1])
	for i in 4:
		tube(pile, "fir_bark", [Vector3(5.5, 0.2 + i * 0.05, -1.5 + i * 0.1), Vector3(5.4 + i * 0.05, 0.22 + i * 0.05, -0.5 - i * 0.12)], [0.08, 0.07], 7)
	var room := commit("tavern_room", pile)
	# The camera is always close to these walls: they must not dissolve like the rest.
	for i in room.get_surface_count():
		var solid := room.surface_get_material(i).duplicate()
		solid.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
		var path := "res://props/room_%s.tres" % pile.tools.keys()[i]
		ResourceSaver.save(solid, path)
		room.surface_set_material(i, load(path))
	ResourceSaver.save(room, room.resource_path, ResourceSaver.FLAG_COMPRESS)
	pile = Pile.new()
	# Counter.
	box(pile, "planks", Vector3(4.6, 1.0, 0.5), Vector3(-2.9, 0.5, -2.1))
	box(pile, "planks", Vector3(4.9, 0.09, 0.75), Vector3(-2.9, 1.05, -2.1))
	var things := [
		["Shelf_Small_Bottles", -1.2, 1.5, -3.75, 0], ["Shelf_Simple", -4.6, 1.5, -3.75, 0], ["Barrel_Holder", -4.6, 0, -3.5, 0], ["Barrel_Holder", 0.4, 0, -3.5, 0], ["Cauldron", 3.4, 0, -3.3, 20],
		["Mug", -4.4, 1.1, -2.0, 40], ["Mug", -4.1, 1.1, -2.2, 160], ["Mug", -1.3, 1.1, -1.95, 220], ["Bottle_1", -1.0, 1.1, -2.2, 0], ["CandleStick_Triple", -2.0, 1.1, -2.2, 10],
		["Table_Large", 3.4, 0, 1.9, 0], ["Table_Large", -3.4, 0, 1.6, 0], ["Bench", 3.4, 0, 0.85, 0], ["Bench", 3.4, 0, 2.95, 180], ["Bench", -3.4, 0, 0.55, 0], ["Bench", -3.4, 0, 2.65, 180], ["Bench", 3.6, 0, -1.2, 90],
		["Chandelier", 0, 4.5, 0.4, 0], ["Bed_Twin1", -8.9, 0, -2.65, 0], ["Nightstand_Shelf", -7.55, 0, -3.7, 0], ["Chest_Wood", -8.9, 0, 3.4, 180], ["Bookcase_2", -9.72, 0, 1.3, 90], ["Peg_Rack", -7.2, 1.7, 3.86, 180], ["Shield_Wooden", 5.15, 2.3, -1, -90],
		["Barrel", 5.3, 0, 3.4, 0], ["Barrel", 4.6, 0, 3.6, 50], ["Bag", 5.4, 0, -3.4, 10],
	]
	var top := scan(fantasy + "Table_Large.gltf").map(func(part: Array) -> float: return (part[3] * part[0].get_aabb()).end.y).max() as float
	for x in [3.4, -3.4]:
		var z := 1.9 if x > 0 else 1.6
		things.append_array([["CandleStick", x, top, z, 0], ["Mug", x - 0.5, top, z - 0.25, 60], ["Table_Plate", x + 0.5, top, z + 0.25, 0], ["Mug", x + 0.8, top, z + 0.2, 200], ["Table_Plate", x - 0.6, top, z + 0.3, 0]])
	for thing in things:
		put(pile, fantasy + thing[0] + ".gltf", Transform3D(Basis(Vector3.UP, deg_to_rad(thing[4])), Vector3(thing[1], thing[2], thing[3])), TRIM)
	var b := body("tavern_inside")
	# Also stops the camera.
	b.collision_layer = 3
	seen(b, room, "Room")
	seen(b, commit("tavern_inside", pile))
	for s in [
		[Vector3(17, 1, 9), Vector3(-2, -0.5, 0)], [Vector3(17, 1, 9), Vector3(-2, 5.05, 0)],
		[Vector3(17, 6, 0.5), Vector3(-2, 2.5, -4.2)], [Vector3(17, 6, 0.5), Vector3(-2, 2.5, 4.2)], [Vector3(0.5, 6, 9), Vector3(6.2, 2.5, 0)], [Vector3(0.5, 6, 9), Vector3(-10.2, 2.5, 0)],
		[Vector3(0.3, 6, 4.4), Vector3(-6, 2.5, -1.8)], [Vector3(0.3, 6, 2.4), Vector3(-6, 2.5, 2.8)],
		[Vector3(1.2, 5, 2.8), Vector3(5.5, 2.5, -1)], [Vector3(4.9, 1.1, 0.75), Vector3(-2.9, 0.55, -2.1)], [Vector3(5.6, 1.1, 2.0), Vector3(-3.2, 0.55, -3.2)],
		[Vector3(2.2, 0.9, 1.1), Vector3(3.4, 0.45, 1.9)], [Vector3(2.2, 0.9, 1.1), Vector3(-3.4, 0.45, 1.6)], [Vector3(1.9, 0.8, 2.4), Vector3(-8.9, 0.4, -2.65)], [Vector3(1.8, 1.0, 0.9), Vector3(5.1, 0.5, 3.5)],
	]:
		shape(b, block(s[0]), s[1])
	for l in [[Vector3(0, 3.0, 0.4), 2.2, 11.0], [Vector3(-2, 1.7, -2.4), 0.7, 5.0], [Vector3(-7.7, 1.5, -2.9), 1.1, 6.0], [Vector3(-3.4, 1.4, 1.6), 0.5, 4.0], [Vector3(3.4, 1.4, 1.9), 0.5, 4.0]]:
		var light := OmniLight3D.new()
		light.light_color = Color("ffb469")
		light.position = l[0]
		light.light_energy = l[1]
		light.omni_range = l[2]
		light.shadow_enabled = l[2] == 11.0
		add(b, light, "Light%d" % b.get_child_count())
	# Without this the open sky would light the room.
	var air := ReflectionProbe.new()
	air.size = Vector3(17, 5.6, 9)
	air.position = Vector3(-2, 2.2, 0)
	air.interior = true
	air.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	air.ambient_color = Color("6b5140")
	air.ambient_color_energy = 0.7
	air.intensity = 0.4
	add(b, air, "Air")
	save(b, "tavern_inside")


func inner_wall(pile: Pile, kind: String, x: float, z: float, turn: float, y := 0.0) -> void:
	kit(pile, "Wall_Plaster_" + kind, x, y, z, turn)
	if kind.begins_with("Window"):
		kit(pile, "Window_Wide_Flat1", x, 0, z, turn)
		box(pile, "glass", Vector3(1.5, 1.6, 0.02), Vector3(x, 1.7, z) + Vector3(0, 0, -0.12).rotated(Vector3.UP, deg_to_rad(turn)), Vector3(0, turn, 0))


# What the player can carry.
func items() -> void:
	for m in [["apple_skin", Color("7d1f17"), 0.4, 0.0], ["amber", Color("d9761a"), 0.1, 0.5], ["bronze", Color("a8763a"), 0.35, 0.0], ["broth", Color("7a4420"), 0.3, 0.0], ["sap", Color("d99a2b"), 0.15, 0.35]]:
		var skin := StandardMaterial3D.new()
		skin.albedo_color = m[1]
		skin.roughness = m[2]
		skin.metallic = 0.7 if m[0] == "bronze" else 0.0
		skin.emission_enabled = m[3] > 0.0
		skin.emission = m[1]
		skin.emission_energy_multiplier = m[3]
		keep(m[0], skin)
	var apple := Pile.new()
	tube(apple, "apple_skin", [Vector3(0, 0.012, 0), Vector3(0, 0.0, 0), Vector3(0, 0.012, 0.0), Vector3(0, 0.035, 0), Vector3(0, 0.055, 0), Vector3(0, 0.072, 0), Vector3(0, 0.076, 0), Vector3(0, 0.066, 0)], [0.001, 0.014, 0.03, 0.04, 0.041, 0.03, 0.014, 0.001], 16)
	tube(apple, "fir_bark", [Vector3(0, 0.064, 0), Vector3(0.006, 0.098, 0)], [0.003, 0.002], 5)
	commit("item_apple", apple)
	var amber := Pile.new()
	tube(amber, "amber", [Vector3(0, 0, 0), Vector3(0, 0.05, 0), Vector3(0.01, 0.1, 0), Vector3(0, 0.15, 0)], [0.001, 0.045, 0.035, 0.001], 6)
	commit("item_amber", amber)
	var medallion := Pile.new()
	# Half a disc with its rays.
	for i in 9:
		box(medallion, "bronze", Vector3(0.025, 0.09, 0.014), Vector3(sin(PI * i / 8.0 - PI / 2) * 0.05, 0.02 + cos(PI * i / 8.0 - PI / 2) * 0.05, 0), Vector3(0, 0, -rad_to_deg(PI * i / 8.0 - PI / 2)))
		box(medallion, "bronze", Vector3(0.008, 0.05, 0.01), Vector3(sin(PI * i / 8.0 - PI / 2) * 0.12, 0.02 + cos(PI * i / 8.0 - PI / 2) * 0.12, 0), Vector3(0, 0, -rad_to_deg(PI * i / 8.0 - PI / 2)))
	commit("item_medallion", medallion)
	var stew := Pile.new()
	put(stew, fantasy + "Pot_1.gltf", Transform3D.IDENTITY, TRIM)
	tube(stew, "broth", [Vector3(0, 0.12, 0), Vector3(0, 0.15, 0), Vector3(0, 0.152, 0)], [0.17, 0.17, 0.001], 16)
	commit("item_stew", stew)
	var flask := Pile.new()
	put(flask, fantasy + "Potion_1.gltf", Transform3D.IDENTITY, { "Props": "sap" })
	tube(flask, "fir_bark", [Vector3(0, 0.118, 0), Vector3(0, 0.15, 0), Vector3(0, 0.151, 0)], [0.025, 0.025, 0.001], 10)
	commit("item_flask", flask)
	for pair in [["oil", "Potion_2"], ["letter", "Scroll_1"]]:
		var pile := Pile.new()
		put(pile, fantasy + pair[1] + ".gltf", Transform3D.IDENTITY, { "Page": "plaster", "Banner": "trim_cloth", "Furniture": "trim_furniture", "Metal": "trim_metal", "Props": "trim_props" })
		commit("item_" + pair[0], pile)
