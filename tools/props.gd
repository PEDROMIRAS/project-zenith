extends SceneTree
# Builds props/ (trees, rocks, houses, temple, market) and the textures of the world from the downloaded packs.
# PACKS as in build.sh; CARDS is the output of bake_plants.py and bake_trees.py. Pass "textures" to write only the textures, then import, then run again; "nature" makes only the plants, "fish" the one of the bag and "homes" the houses, their doors and furniture, the chest and the inside of the tavern.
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
	elif "thick_roots" in OS.get_cmdline_user_args():
		materials()
		thick_roots()
	elif "waterfall" in OS.get_cmdline_user_args():
		waterfall()
	elif "fish" in OS.get_cmdline_user_args():
		fish()
	elif "homes" in OS.get_cmdline_user_args():
		materials()
		houses()
		tavern_inside()
		homes()
		woodpile()
	else:
		materials()
		nature()
		if not "nature" in OS.get_cmdline_user_args():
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
		rock = "rock_moss_set_01/textures/rock_moss_set_01", stump = "tree_stump_01/textures/tree_stump_01", log = "dead_tree_trunk_02/textures/dead_tree_trunk_02",
		fire_pit = "stone_fire_pit/textures/stone_fire_pit", lantern = "wooden_lantern_01/textures/wooden_lantern_01",
	}
	for n in scans:
		shrink(packs + "phm/%s_diff_1k.jpg" % scans[n], n, 1024 if n in ["rock", "island_wood"] else 512)
		shrink(packs + "phm/%s_nor_gl_1k.jpg" % scans[n], n + "_normal", 1024 if n in ["rock", "island_wood"] else 512)
	for n in ["grass", "island_cluster", "fir_leaves", "broad_leaves", "broad_leaves_normal", "bush_leaves", "bush_leaves_normal", "fern", "nettle", "celandine"]:
		shrink(cards + n + ".png", n, { grass = 2048, broad_leaves = 2048, broad_leaves_normal = 2048, bush_leaves = 2048, bush_leaves_normal = 2048, island_cluster = 512, celandine = 512 }.get(n, 1024))
	shrink(packs + "phb/dry_branches_medium_01/textures/dry_branches_medium_01_diff_1k.jpg", "twigs", 512)
	for n in ["fir_a", "fir_b", "fir_c", "young_a", "young_b", "young_c", "broad", "slim"] + UNDERGROWTH.keys():
		shrink(cards + n + "_far.png", n + "_far", 2048)
		shrink(cards + n + "_far_normal.png", n + "_far_normal", 2048)
	var trees := {
		fir_a_trunk = "fir_tree_01/textures/fir_tree_01_trunk_a", fir_b_trunk = "fir_tree_01/textures/fir_tree_01_trunk_b", fir_c_trunk = "fir_tree_01/textures/fir_tree_01_trunk_c",
		fir_wood = "fir_tree_01/textures/fir_tree_01_bark", broad_trunk = "jacaranda_tree/textures/jacaranda_tree_trunk", broad_wood = "jacaranda_tree/textures/jacaranda_tree_branches",
	}
	for n in trees:
		shrink(packs + "phb/%s_diff_1k.png" % trees[n], n, 1024 if "trunk" in n else 512)
		shrink(packs + "phb/%s_nor_gl_1k.png" % trees[n], n + "_normal", 1024 if "trunk" in n else 512)
	shrink(packs + "phb/fir_tree_01/textures/fir_tree_01_twig_nor_gl_1k.png", "fir_leaves_normal", 1024)
	shrink(packs + "phm/fern_02/textures/fern_02_nor_gl_1k.jpg", "fern_normal", 512)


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
	if ResourceLoader.exists("res://props/textures/%s_normal.webp" % map):
		m.set_shader_parameter("normals", texture(map + "_normal"))
	ResourceSaver.save(m, "res://props/%s.tres" % n)
	mats[n] = load("res://props/%s.tres" % n)
	return m


# Colour and brightness of the leaves, the same near and from afar.
const FIR := [Color(0.95, 1.0, 0.8), 1.25]
const BROAD := [Color(0.78, 0.95, 0.62), 1.0]
const SHRUB := [Color(0.88, 1.0, 0.62), 0.68]
# What grows under the trees: colour and brightness, size, and between which distances it thins out; world.gd shows it 23 m further.
const UNDERGROWTH := {
	"fern": [Color(0.95, 0.9, 0.5), 1.0, 1.3, 50.0, 100.0], "nettle": [Color(0.95, 0.95, 0.55), 1.3, 1.0, 50.0, 100.0], "celandine": [Color(0.85, 0.9, 0.75), 1.0, 1.0, 30.0, 70.0],
	"bush": [SHRUB[0], SHRUB[1], 1.0, 60.0, 120.0], "sapling": [SHRUB[0], SHRUB[1], 1.0, 80.0, 140.0],
}

func materials() -> void:
	for n in ["uneven_brick", "rock_trim", "brick", "island_wood", "island_twigs", "rock", "stump", "log", "fire_pit", "lantern"]:
		pbr(n, n)
	for n in ["wood_trim", "round_tiles", "plaster"]:
		pbr(n, n)
	# The roofs of Raigal, where the sun never dries them.
	pbr("mossy_tiles", "round_tiles", 0.9, Color(0.5, 0.8, 0.34))
	pbr("ornaments", "ornaments").metallic = 0.6
	pbr("light_wood", "island_wood", 0.8, Color(1.25, 1.2, 1.1))
	pbr("light_twigs", "island_twigs", 0.8, Color(1.25, 1.2, 1.1))
	block_mat("stone", "stone", 0.33, Color(0.66, 0.74, 0.76))
	block_mat("old_stone", "old_stone", 0.4, Color(0.8, 0.82, 0.82))
	block_mat("wall_stone", "wall_stone", 0.4)
	block_mat("planks", "planks", 0.6)
	# The wood of a tree darkens inside its crown.
	for n in ["fir_a_trunk", "fir_b_trunk", "fir_c_trunk", "fir_wood", "broad_trunk", "broad_wood"]:
		var wood := pbr(n, n)
		wood.vertex_color_use_as_albedo = true
		keep(n, wood)
		# Close to the camera it goes at once: half dissolved it was a mesh of dots.
		wood.distance_fade_min_distance = 2.2
		ResourceSaver.save(wood, "res://props/%s.tres" % n)
	# Colour, brightness, wind and how ragged they look from a distance.
	for n in [["fir_leaves", FIR[0], FIR[1], 0.03, 0.0], ["broad_leaves", BROAD[0], BROAD[1], 0.05, 0.45], ["bush_leaves", SHRUB[0], SHRUB[1], 0.04, 0.3], ["fern", UNDERGROWTH.fern[0], UNDERGROWTH.fern[1], 0.03, 0.0], ["nettle", UNDERGROWTH.nettle[0], UNDERGROWTH.nettle[1], 0.03, 0.0], ["celandine", UNDERGROWTH.celandine[0], UNDERGROWTH.celandine[1], 0.01, 0.0]]:
		var leaves := leaf_mat(n[0], n[0], n[1], n[2], 0.0, n[3])
		leaves.set_shader_parameter("fullness", 0.12)
		leaves.set_shader_parameter("ragged", n[4])
		leaves.set_shader_parameter("crown", n[0] in ["fir_leaves", "broad_leaves"])
		ResourceSaver.save(leaves, "res://props/%s.tres" % n[0])
	var twigs := leaf_mat("twigs", "twigs", Color.WHITE, 1.0, 0.0, 0.0)
	twigs.set_shader_parameter("fade_start", 30.0)
	twigs.set_shader_parameter("fade_end", 70.0)
	ResourceSaver.save(twigs, "res://props/twigs.tres")
	for n in ["fir_a", "fir_b", "fir_c", "young_a", "young_b", "young_c", "broad", "slim"] + UNDERGROWTH.keys():
		var look: Array = UNDERGROWTH.get(n, BROAD if n in ["broad", "slim"] else FIR)
		var far := ShaderMaterial.new()
		far.shader = load("res://distant_tree.gdshader")
		far.set_shader_parameter("albedo", texture(n + "_far"))
		far.set_shader_parameter("normals", texture(n + "_far_normal"))
		far.set_shader_parameter("tint", look[0])
		far.set_shader_parameter("brightness", look[1])
		if n in UNDERGROWTH:
			far.set_shader_parameter("fade_start", look[3])
			far.set_shader_parameter("fade_end", look[4])
		ResourceSaver.save(far, "res://props/%s_far.tres" % n)
		mats[n + "_far"] = load("res://props/%s_far.tres" % n)
	leaf_mat("golden_leaves", "island_cluster", Color(1.0, 0.72, 0.26), 2.6, 0.9)
	leaf_mat("vine", "vine", Color(0.7, 0.85, 0.6), 1.0, 0.0, 0.01)
	var grass := leaf_mat("grass", "grass", Color(1.0, 0.97, 0.45), 2.3, 0.0, 0.07)
	grass.set_shader_parameter("fullness", 0.05)
	grass.set_shader_parameter("ragged", 0.6)
	grass.set_shader_parameter("ground", Color("6f6430"))
	grass.set_shader_parameter("rooted", true)
	grass.set_shader_parameter("fade_start", 40.0)
	grass.set_shader_parameter("fade_end", 100.0)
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
	# The same violet light that runs under the skin of the creatures.
	root.emission_enabled = true
	root.emission_texture = load("res://models/textures/veins.webp")
	root.emission = Color("a040e0")
	root.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	root.emission_energy_multiplier = 3.0
	keep("dark_root", root)
	# Those that close the gorge do not live on that light: almost black, with a trace of it deep in the bark.
	var thick := root.duplicate()
	thick.albedo_color = Color(0.17, 0.15, 0.17)
	thick.uv1_scale = Vector3(1, 0.5, 1)
	thick.emission_energy_multiplier = 0.25
	keep("thick_root", thick)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("2a2018")
	glass.emission_enabled = true
	glass.emission = Color("ff9d45")
	glass.emission_energy_multiplier = 2.4
	glass.roughness = 0.2
	keep("glass", glass)
	# The flame of a candle.
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color.BLACK
	flame.emission_enabled = true
	flame.emission = Color("ffa040")
	flame.emission_energy_multiplier = 9.0
	keep("flame", flame)
	var pebbles := ShaderMaterial.new()
	pebbles.shader = load("res://pebbles.gdshader")
	pebbles.set_shader_parameter("albedo", load("res://terrain/textures/dirt.webp"))
	pebbles.set_shader_parameter("normals", load("res://terrain/textures/dirt_normal.webp"))
	pebbles.set_shader_parameter("fade_end", 75.0)
	ResourceSaver.save(pebbles, "res://props/pebbles.tres")
	mats["pebbles"] = load("res://props/pebbles.tres")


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
		# Only the trees of bake_trees.py are painted, and all of their pieces are.
		if from[Mesh.ARRAY_COLOR] != null:
			arrays[Mesh.ARRAY_COLOR] = from[Mesh.ARRAY_COLOR]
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


# Plants have versions of their own: the automatic ones would take their branches and leaves away.
func commit(n: String, pile: Pile, lighter := true) -> Mesh:
	var importer := ImporterMesh.new()
	pile.join()
	for material in pile.tools:
		var tool: SurfaceTool = pile.tools[material]
		tool.index()
		tool.generate_tangents()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, null, material)
	if lighter:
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


func card(pile: Pile, material: String, center: Vector3, right: Vector3, up: Vector3, normal: Vector3, part := Rect2(0, 0, 1, 1)) -> void:
	var tool := pile.loose(material)
	for v in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]:
		tool.set_normal(normal)
		tool.set_uv(part.position + part.size * Vector2(v[0] * 0.5 + 0.5, 0.5 - v[1] * 0.5))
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


func shape(b: Node, s: Shape3D, where: Vector3, turn := Vector3.ZERO) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = where
	c.rotation_degrees = turn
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


# Collision that follows the shape of a mesh, in convex pieces.
func fitted(b: Node, mesh: Mesh, pieces := 12) -> void:
	var from := MeshInstance3D.new()
	from.mesh = mesh
	var how := MeshConvexDecompositionSettings.new()
	how.max_convex_hulls = pieces
	how.max_concavity = 0.01
	how.resolution = 60000
	from.create_multiple_convex_collisions(how)
	for piece: CollisionShape3D in from.get_child(0).get_children():
		shape(b, piece.shape, Vector3.ZERO)
	from.free()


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

# How far the two versions of a tree with leaves are seen, in metres.
const NEAR := 17.0
const MIDDLE := 45.0

func nature() -> void:
	tree("oak1", "slim", "broad", 0.95, 0.5)
	tree("oak2", "broad", "broad", 0.62, 0.65)
	tree("oak3", "slim", "broad", 0.72, 0.4)
	for n in ["a", "b", "c"]:
		tree("pine%d" % (" abc".find(n)), "fir_" + n, "fir", 1.0, 0.25)
		tree("young%d" % (" abc".find(n)), "young_" + n, "fir", 0.8, 0.1)
	for n in 6:
		var pile := Pile.new()
		put(pile, cards + "rock0%d.glb" % (n + 1), Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3.ZERO), { "": "rock" })
		solid("rock%d" % (n + 1), pile)
	for n in [["stump", "tree_stump_01", 1.0], ["log", "dead_tree_trunk_02", 1.5]]:
		var pile := Pile.new()
		put(pile, cards + n[1] + ".glb", Transform3D(Basis().scaled(Vector3.ONE * n[2]), Vector3(0, 0.1, 0)), { "": n[0] })
		solid(n[0], pile)
	for n in UNDERGROWTH:
		instanced(n, versions(n, n, ["near"], UNDERGROWTH[n][2], -0.02, { "bark": "broad_wood", "": "bush_leaves" if n in ["bush", "sapling"] else n }))
	var fallen := Pile.new()
	put(fallen, cards + "twigs.glb", Transform3D(Basis(), Vector3(0, -0.02, 0)), { "": "twigs" })
	instanced("twigs", [commit("twigs", fallen, false)])
	# Photographs of tufts, some tall and some low, standing here and there: in line or all alike they looked planted. Their normals look up
	# so that the meadow is lit like the ground.
	for n in [["grass", 0.36, 0.58, 0.6, 8], ["wheat", 0.42, 0.6, 0.25, 5]]:
		var tuft := Pile.new()
		for i in n[4]:
			var a: float = PI * i / n[4] + rng.randf_range(-0.25, 0.25)
			var tall := rng.randf_range(0.7, 1.3)
			var at: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * n[3] * sqrt(rng.randf())
			var lean: Vector3 = Vector3(rng.randf_range(-0.12, 0.12), 1, rng.randf_range(-0.12, 0.12)) * n[2] * tall
			card(tuft, n[0], at + lean * 0.88, Vector3(cos(a), 0, sin(a)) * n[1] * tall * (1 if i % 2 else -1), lean, Vector3.UP, Rect2(i % 4 * 0.25, 0, 0.25, 1))
		instanced(n[0], [commit(n[0], tuft, false)])
	instanced("pebbles", [commit("pebbles", pebbles(), false)])
	# From here on the dice do not depend on the plants: changing these must not move a root nor a stone.
	rng.state = 5726802100820305193
	roots()
	light_tree()
	thick_roots()
	waterfall()


# A tree of bake_trees.py up close, a lighter one behind it and its photographs from afar; the slopes use the same three. A version that is
# never seen casts the shadow: the same shape on the ground for a small part of the work.
func tree(n: String, scanned: String, kind: String, size: float, trunk: float) -> void:
	# The scans bring a plate of earth under the trunk, which stays below the ground.
	var meshes := versions(n, scanned, ["near", "mid", "shade"], size, -0.3 * size, { "trunk": (scanned if kind == "fir" else kind) + "_trunk", "bark": kind + "_wood", "leaves": kind + "_leaves" })
	var shade: Mesh = meshes.pop_at(2)
	var b := body(n)
	shape(b, cylinder(trunk, 6.0), Vector3(0, 3, 0))
	for i in 3:
		var part := seen(b, meshes[i], ["Mesh", "Mid", "Far"][i])
		part.visibility_range_begin = [0.0, NEAR, MIDDLE][i]
		part.visibility_range_end = [NEAR, MIDDLE, 0.0][i]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow := seen(b, shade, "Shadow")
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end = MIDDLE
	save(b, n)
	if not n.begins_with("young"):
		instanced(n + "_slope", meshes)


# The versions of a plant made by bake_trees.py, and after them its photographs.
func versions(n: String, scanned: String, levels: Array, size: float, sunk: float, names: Dictionary) -> Array:
	var meshes := []
	var wide := 0.0
	var high := 0.0
	for level in levels:
		var pile := Pile.new()
		put(pile, cards + "%s_%s.glb" % [scanned, level], Transform3D(Basis().scaled(Vector3.ONE * size), Vector3(0, sunk, 0)), names)
		meshes.append(commit("%s_%s" % [n, level], pile, false))
	for part in scan(cards + scanned + "_near.glb"):
		for v: Vector3 in part[0].surface_get_arrays(part[1])[Mesh.ARRAY_VERTEX]:
			wide = maxf(wide, Vector2(v.x, v.z).length())
			high = maxf(high, v.y)
	# The same frame as in bake_trees.py.
	wide *= 1.01 * size
	high *= 1.01 * size
	var sheet := Pile.new()
	card(sheet, scanned + "_far", Vector3(0, high / 2 + sunk, 0), Vector3.RIGHT * wide, Vector3.UP * high / 2, Vector3.UP)
	meshes.append(commit(n + "_far", sheet, false))
	# The photograph turns to the camera, so it takes the room of the whole tree; and the engine measures the distance to the middle of
	# this room, which must be the same for the three, or there would be a stretch where none is seen.
	for mesh: ArrayMesh in meshes:
		mesh.custom_aabb = AABB(Vector3(-wide, sunk, -wide), Vector3(wide * 2, high, wide * 2))
		ResourceSaver.save(mesh, mesh.resource_path, ResourceSaver.FLAG_COMPRESS)
	return meshes


# What Terrain3D scatters: one mesh per level of detail.
func instanced(n: String, meshes: Array) -> void:
	var b := Node3D.new()
	b.name = n.to_pascal_case()
	for i in meshes.size():
		seen(b, meshes[i], "MeshLOD%d" % i)
	save(b, n)


# A handful of rounded stones, each with its own shape, tone and piece of the photograph.
func pebbles() -> Pile:
	var pile := Pile.new()
	var tool := pile.tool("pebbles")
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	var points: PackedVector3Array = ball.get_mesh_arrays()[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = ball.get_mesh_arrays()[Mesh.ARRAY_NORMAL]
	for i in 16:
		var r := rng.randf_range(0.02, 0.045) if i > 2 else rng.randf_range(0.055, 0.085)
		var form := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)).scaled_local(Vector3(r * rng.randf_range(1.0, 1.6), r * rng.randf_range(0.4, 0.65), r))
		var at := Vector3(rng.randf_range(-0.6, 0.6), r * 0.05, rng.randf_range(-0.6, 0.6))
		var patch := Vector2(rng.randf(), rng.randf())
		var tone := rng.randf_range(0.7, 1.2)
		var bend := rng.randf() * TAU
		for k in ball.get_mesh_arrays()[Mesh.ARRAY_INDEX]:
			var p := points[k] * (2.0 + 0.35 * sin(points[k].x * 5.0 + bend) * cos(points[k].z * 4.0 + bend))
			tool.set_color(Color(tone, tone, tone))
			tool.set_normal((form.inverse().transposed() * normals[k]).normalized())
			tool.set_uv(patch + Vector2(points[k].x, points[k].z) * r * 1.6)
			tool.add_vertex(form * p + at)
	return pile


func solid(n: String, pile: Pile) -> void:
	var mesh := commit(n, pile)
	var b := body(n)
	if n == "log":
		fitted(b, mesh)
	else:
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
		var b := body("root%d" % (n + 1))
		# Only the player bumps into them: the creatures were born of these roots.
		b.collision_layer = 4
		b.add_to_group("dark_roots", true)
		var mesh := commit("root%d" % (n + 1), pile)
		fitted(b, mesh, 24)
		seen(b, mesh)
		save(b, "root%d" % (n + 1))


# The thicket that closes the way out of the valley, 10 m wide, in two halves: what is below the cut of the slash and what is above.
func thick_roots() -> void:
	# With dice of its own, not to move the rest.
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var low := Pile.new()
	var high := Pile.new()
	var trunks := []
	for k in 40:
		var side := 1.0 if k % 2 else -1.0
		var points := []
		var radii := []
		var r := 0.0
		if k < 16:
			# The great ones: from the foot of one wall to the other, or out of the ground and into the rock.
			var crosses := k < 9
			var from := Vector3(side * (5.8 if crosses else dice.randf_range(0.0, 3.6)), dice.randf_range(-0.4, 3.0) if crosses else -0.6, dice.randf_range(-0.6, 0.6))
			var to := Vector3(-side * dice.randf_range(4.8, 6.0), dice.randf_range(0.0, 4.4), dice.randf_range(-0.5, 0.5))
			var bow := dice.randf_range(-0.5, 1.8)
			r = dice.randf_range(0.36, 0.66) if crosses else dice.randf_range(0.26, 0.48)
			for i in 41:
				var t := i / 40.0
				points.append(from.lerp(to, t) + Vector3(sin(t * 6.0 + k) * 0.3, sin(t * PI) * bow + sin(t * 8.0 + k) * 0.35, sin(t * 7.0 + k * 2.0) * 0.4))
				radii.append(r * (1.1 - t * 0.6) * (1.0 + 0.13 * sin(t * 23.0 + k) + 0.07 * sin(t * 61.0 + k * 3.0)))
			trunks.append([points, radii])
		else:
			# The thin ones climb winding around them.
			var trunk: Array = trunks[k % trunks.size()]
			var turns := dice.randf_range(1.5, 4.0) * side
			var start := dice.randf() * TAU
			r = dice.randf_range(0.06, 0.16)
			for i in 41:
				var t := i / 40.0
				var angle := start + t * turns * TAU
				var away: float = trunk[1][i] + r * 0.6 + 0.25 * maxf(0.0, sin(t * 11.0 + k))
				points.append(trunk[0][i] + Vector3(0, cos(angle), sin(angle)) * away)
				radii.append(r * (1.1 - t * 0.7))
		for i in range(4, 40, 9):
			var thorn := Vector3(dice.randf_range(-1, 1), dice.randf_range(-0.2, 1), dice.randf_range(-1, 1)).normalized() * dice.randf_range(0.35, 0.8)
			halves(low, high, [points[i], points[i] + thorn * 0.55, points[i] + thorn], [radii[i] * 0.4, radii[i] * 0.2, 0.004], 6)
		halves(low, high, points, radii, 12 if k < 16 else 7)
	commit("thick_roots_low", low)
	commit("thick_roots_high", high)


# Three sheets of water, one before another: along the stream, over the edge at y = 21 and down to the pool at y = 0.
func waterfall() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := sqrt(2.0 * 21.0 / 9.8)
	for sheet: Array in [[0.0, 1.9, 1.9, 0.0], [0.55, 1.2, 2.5, 0.5], [1.0, 2.2, 1.4, -0.7]]:
		var rows := []
		for i in 41:
			var t := lerpf(-3.5, last, i / 40.0)
			var fallen := maxf(t, 0.0)
			var row := []
			for k in 9:
				var u := k / 8.0
				var wide: float = lerpf(1.5, sheet[1], minf(fallen, 1.0)) * (1.0 + 0.16 * fallen)
				# Rounded: the middle goes ahead of the sides.
				var place := Vector3((u - 0.5) * 2.0 * wide + sheet[3] * fallen * 0.5, 21.15 - 4.9 * fallen * fallen - minf(t, 0.0) * 0.35, -2.4 + sheet[2] * t + 0.7 * fallen * (1.0 - pow(u * 2.0 - 1.0, 2.0)))
				row.append([place, Vector2(u, t), Vector2(sheet[0], maxf(t, 0.0) / last)])
			rows.append(row)
		for i in 40:
			for k in 8:
				for v in [rows[i][k], rows[i][k + 1], rows[i + 1][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]:
					tool.set_smooth_group(0)
					tool.set_uv(v[1])
					tool.set_uv2(v[2])
					tool.add_vertex(v[0])
	tool.index()
	tool.generate_normals()
	ResourceSaver.save(tool.commit(), "res://props/meshes/waterfall.res", ResourceSaver.FLAG_COMPRESS)


# A tube cut where the slash goes through, each part in its pile and with its ends closed.
func halves(low: Pile, high: Pile, points: Array, radii: Array, sides: int) -> void:
	var over := func(p: Vector3) -> float: return p.y - 0.85 - 0.1 * p.x
	var part := [points[0]]
	var wide := [radii[0]]
	for i in range(1, points.size() + 1):
		var ends: bool = i == points.size()
		var here: float = over.call(points[i - 1])
		if ends or here * over.call(points[i]) < 0.0:
			var share: float = 0.0 if ends else here / (here - over.call(points[i]))
			var edge: Vector3 = points[i - 1] if ends else points[i - 1].lerp(points[i], share)
			var thick: float = radii[i - 1] if ends else lerpf(radii[i - 1], radii[i], share)
			if not ends:
				part.append(edge)
				wide.append(thick)
			if part.size() > 1:
				var last: Vector3 = (part[-1] - part[-2]).normalized() * 0.02
				var first: Vector3 = (part[1] - part[0]).normalized() * 0.02
				tube(high if here > 0.0 else low, "thick_root", [part[0] - first] + part + [part[-1] + last], [0.002] + wide + [0.002], sides)
			part = [edge]
			wide = [thick]
		if not ends:
			part.append(points[i])
			wide.append(radii[i])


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
		shape(b, cylinder(0.75, n[1] + 2.0), Vector3(0, n[1] / 2, 0))
		shape(b, block(Vector3(2.3, 0.8, 2.3)), Vector3(0, 0.1, 0))
		shape(b, block(Vector3(1.95, 0.3, 1.95)), Vector3(0, 0.62, 0))
		seen(b, commit(n[0], pile))
		save(b, n[0])
	var fallen := Pile.new()
	shaft(fallen, Transform3D(Basis.from_euler(Vector3(0, 0.12, PI / 2 + 0.03)), Vector3(3.2, 0.5, 0.2)), 3.0, 0.7, 0.66, true)
	shaft(fallen, Transform3D(Basis.from_euler(Vector3(0.2, -0.25, PI / 2 - 0.05)), Vector3(-0.4, 0.45, 0.3)), 2.8, 0.66, 0.62, true)
	for i in 8:
		box(fallen, "old_stone", Vector3(0.6, 0.4, 0.5) * rng.randf_range(0.5, 1.2), Vector3(rng.randf_range(-3, 3), 0.1, rng.randf_range(-1.6, 1.8)), Vector3(rng.randf_range(-25, 25), rng.randf() * 180, 10))
	var b := body("column_fallen")
	var lying := commit("column_fallen", fallen)
	fitted(b, lying)
	seen(b, lying)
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

# Height of the floor of the houses over the ground.
const FLOOR := 0.06

func kit(pile: Pile, piece: String, x: float, y: float, z: float, turn: float) -> void:
	put(pile, village + piece + ".gltf", Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z)), KIT)


# The ridge runs along X and the door looks to +Z. The letters of each floor are its front walls:
# D door, O open door, W window with shutters, w small window, . plain. Those with an open door have a floor and a hearth;
# with two floors, also a loft: see homes() for what is inside.
func house(n: String, span: int, fronts: Array, lower: String, upper: String, chimney: float, tiles := "round_tiles") -> void:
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
	var flue := Vector3(half * chimney, top + 0.7, 0.6 - deep)
	kit(pile, "Prop_Chimney", flue.x, flue.y, flue.z, 0)
	var open: bool = "O" in fronts[0]
	var door: float = -half + 1 + maxi(fronts[0].find("O"), fronts[0].find("D")) * 2
	# Stone below the ground line, for uneven land.
	box(pile, "wall_stone", Vector3(long + 0.25, 1.6, span + 0.25), Vector3(0, -0.77, 0))
	box(pile, "wall_stone", Vector3(2.0, 0.24, 1.0), Vector3(door, -0.06, deep + 0.6))
	var b := body(n)
	# Also stops the camera.
	b.collision_layer = 3
	shape(b, block(Vector3(long + 0.5, 1, span + 0.5)), Vector3(0, FLOOR - 0.5, 0))
	shape(b, block(Vector3(long, top, 0.35)), Vector3(0, top / 2, 0.08 - deep))
	for x in [-1, 1]:
		shape(b, block(Vector3(0.35, top + span * 0.7, span)), Vector3(x * (half - 0.08), top / 2 + span * 0.35, 0))
	# The two slopes of the roof.
	var ridge := deep * 1.36 + 0.6
	for z in [-1, 1]:
		shape(b, block(Vector3(long + 1.6, 0.3, (deep + 1.1) * 1.69)), Vector3(0, top + ridge - 0.68 * (deep + 1.1), z * (deep + 1.1) / 2), Vector3(z * 53.7, 0, 0))
	if open:
		for part in [[-half, door - 0.56], [door + 0.56, half]]:
			shape(b, block(Vector3(part[1] - part[0], top, 0.35)), Vector3((part[0] + part[1]) / 2, top / 2, deep - 0.08))
		shape(b, block(Vector3(1.2, top - 2.4, 0.35)), Vector3(door, top / 2 + 1.2, deep - 0.08))
		var leaf: Node3D = load("res://house_door.tscn").instantiate()
		leaf.position = Vector3(door, 0, deep - 0.08)
		add(b, leaf, "Door")
		for i in span * 3:
			box(pile, "planks", Vector3(long - 0.2, 0.1, 0.331), Vector3(0, FLOOR - 0.05 - 0.004 * (i % 3), 0.17 - deep + i / 3.0))
		hearth(b, pile, Vector3(flue.x, FLOOR, 0.2 - deep), flue.y + 0.8)
		if fronts.size() > 1:
			loft(b, pile)
	else:
		shape(b, block(Vector3(long, top, 0.35)), Vector3(0, top / 2, deep - 0.08))
	if tiles != "round_tiles":
		pile.tools[tiles] = pile.tools.round_tiles
		pile.tools.erase("round_tiles")
	seen(b, lasting(n, pile))
	for mark in [["Smoke", flue + Vector3(0, 3.1, 0)], ["Doorstep", Vector3(door, 0, deep + 1.1)]]:
		var marker := Marker3D.new()
		marker.position = mark[1]
		add(b, marker, mark[0])
	save(b, n)


# A fire against the back wall, with its stack up to the roof.
func hearth(b: Node, pile: Pile, at: Vector3, stack: float) -> void:
	for part in [[Vector3(0.38, 1.25, 0.7), Vector3(-0.8, 0.62, 0.35)], [Vector3(0.38, 1.25, 0.7), Vector3(0.8, 0.62, 0.35)], [Vector3(2.15, 0.3, 0.85), Vector3(0, 1.4, 0.42)], [Vector3(1.4, 1.3, 0.08), Vector3(0, 0.65, 0.04)], [Vector3(2.1, 0.1, 1.2), Vector3(0, 0.02, 0.6)], [Vector3(1.3, stack - 1.5, 0.7), Vector3(0, stack / 2 + 0.75, 0.35)], [Vector3(1.15, 2.0, 1.1), Vector3(0, stack + 0.45, 0.42)]]:
		box(pile, "wall_stone", part[0], at + part[1])
	for i in 4:
		tube(pile, "fir_bark", [at + Vector3(-0.45 + i * 0.05, 0.14 + i * 0.05, 0.3 + i * 0.06), at + Vector3(0.45 - i * 0.07, 0.16 + i * 0.05, 0.45 - i * 0.05)], [0.07, 0.06], 7)
	shape(b, block(Vector3(2.1, stack, 0.8)), at + Vector3(0, stack / 2, 0.4))
	var fire: Node3D = load("res://fire.tscn").instantiate()
	fire.position = at + Vector3(0, 0.25, 0.4)
	fire.scale = Vector3.ONE * 0.75
	add(b, fire, "Fire")
	b.set_editable_instance(fire, true)
	# The walls keep the light and the crackling inside.
	fire.get_node("Light").shadow_enabled = true
	fire.get_node("Light").position.z = 0.45
	fire.get_node("Crackle").max_distance = 7.0


# Half a floor over the back of a house of 6 x 6 metres, and the stairs along its right wall.
func loft(b: Node, pile: Pile) -> void:
	for i in 9:
		box(pile, "planks", Vector3(3.75, 0.08, 0.345), Vector3(-0.92, 2.96 + FLOOR, -2.65 + i * 0.35))
	for i in 3:
		box(pile, "planks", Vector3(1.9, 0.08, 0.36), Vector3(1.85, 2.96 + FLOOR, -2.65 + i * 0.36))
	for z in [-0.9, 0.35]:
		box(pile, "planks", Vector3(3.75, 0.2, 0.18), Vector3(-0.92, 2.82 + FLOOR, z))
	put(pile, village + "Stair_Interior_Solid.gltf", Transform3D(Basis().scaled(Vector3(1, 1, 0.72)), Vector3(1.87, FLOOR, 1.43)), KIT)
	for rail in [[Vector3(3.7, 0.08, 0.1), Vector3(-0.9, 0.95, 0.42)], [Vector3(3.7, 0.06, 0.06), Vector3(-0.9, 0.5, 0.42)], [Vector3(0.1, 0.08, 2.1), Vector3(0.92, 0.95, -0.63)], [Vector3(0.06, 0.06, 2.1), Vector3(0.92, 0.5, -0.63)]]:
		box(pile, "planks", rail[0], rail[1] + Vector3(0, 3.0 + FLOOR, 0))
	for post in [Vector2(-1.7, 0.42), Vector2(-0.4, 0.42), Vector2(0.92, 0.42), Vector2(0.92, -0.6), Vector2(0.92, -1.62)]:
		box(pile, "planks", Vector3(0.11, 1.0, 0.11), Vector3(post.x, 3.5 + FLOOR, post.y))
	shape(b, block(Vector3(3.75, 0.2, 3.2)), Vector3(-0.92, 2.9 + FLOOR, -1.2))
	shape(b, block(Vector3(1.9, 0.2, 1.1)), Vector3(1.85, 2.9 + FLOOR, -2.28))
	shape(b, block(Vector3(3.75, 1.0, 0.1)), Vector3(-0.92, 3.5 + FLOOR, 0.42))
	shape(b, block(Vector3(0.1, 1.0, 2.1)), Vector3(0.92, 3.5 + FLOOR, -0.63))
	var ramp := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for x in [0.98, 2.76]:
		points.append_array([Vector3(x, FLOOR - 0.02, 1.7), Vector3(x, 3.0 + FLOOR, -1.73), Vector3(x, FLOOR - 0.02, -1.73)])
	ramp.points = points
	shape(b, ramp, Vector3.ZERO)


func wall(pile: Pile, style: String, kind: String, x: float, y: float, z: float, turn: float) -> void:
	match kind:
		"D", "O":
			kit(pile, "Wall_%s_Door_Round" % style, x, y, z, turn)
			kit(pile, "DoorFrame_Round_WoodDark", x, y, z, turn)
			# The one that opens is a scene of its own: house_door.tscn.
			if kind == "D":
				put(pile, village + "Door_2_Round.gltf", Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z)) * Transform3D(Basis.IDENTITY, Vector3(-0.51, 0, -0.08)), KIT)
		"W":
			kit(pile, "Wall_%s_Window_Wide_Flat" % style, x, y, z, turn)
			kit(pile, "Window_Wide_Flat1", x, y, z, turn)
			kit(pile, "WindowShutters_Wide_Flat_Open", x, y, z, turn)
		"w":
			kit(pile, "Wall_%s_Window_Thin_Round" % style, x, y, z, turn)
			kit(pile, "Window_Thin_Round1", x, y, z, turn)
		_:
			kit(pile, "Wall_%s_Straight" % style, x, y, z, turn)


# What opens and closes is seen from house_door.tscn and chest.tscn.
func houses() -> void:
	var pile := Pile.new()
	put(pile, village + "Door_2_Round.gltf", Transform3D.IDENTITY, KIT)
	lasting("door", pile)
	var chest := [Pile.new(), Pile.new()]
	var parts := scan(fantasy + "Chest_Wood.gltf")
	for i in parts.size():
		# The second half is the lid, which turns on its hinge.
		var lid := i >= parts.size() / 2
		var material: String = "trim_metal" if "Metal" in parts[i][2] else "trim_furniture"
		chest[int(lid)].add(plain(parts[i][0], parts[i][1]), 0, material, Transform3D(Basis.IDENTITY, -Vector3(0, 0.4286, -0.3143) if lid else Vector3.ZERO) * parts[i][3])
	commit("chest", chest[0])
	commit("chest_lid", chest[1])
	house("house_low", 6, ["WOW."], "Plaster", "Plaster", 0.6)
	house("house_tall", 6, ["wOW", "W.W"], "UnevenBrick", "Plaster", -0.55)
	# Those of the deep forest: all stone, under moss.
	house("house_low_deep", 6, ["wOW."], "UnevenBrick", "UnevenBrick", 0.6, "mossy_tiles")
	house("house_tall_deep", 6, ["WOw", "w.w"], "UnevenBrick", "UnevenBrick", -0.55, "mossy_tiles")


func buildings() -> void:
	houses()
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
	for x in [-2.6, 2.6]:
		for z in [-1.9, 1.9]:
			shape(b, cylinder(0.17, 4), Vector3(x, 1.6, z))
	shape(b, block(Vector3(5.4, 4, 0.5)), Vector3(0, 1.6, -2.0))
	shape(b, block(Vector3(2.0, 4, 1.35)), hearth + Vector3(0, 1.6, 0))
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


# Walls that stop the camera, which is always close to them: they must not dissolve like the rest.
func lasting(n: String, pile: Pile) -> Mesh:
	var mesh := commit(n, pile)
	for i in mesh.get_surface_count():
		var solid := mesh.surface_get_material(i).duplicate()
		if solid is BaseMaterial3D:
			solid.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
		var path := "res://props/room_%s.tres" % pile.tools.keys()[i]
		ResourceSaver.save(solid, path)
		mesh.surface_set_material(i, load(path))
	ResourceSaver.save(mesh, mesh.resource_path, ResourceSaver.FLAG_COMPRESS)
	return mesh


# --- market and work places

const TRIM := { Banner = "trim_cloth", Cloth = "trim_cloth", Furniture = "trim_furniture", Metal = "trim_metal", Props = "trim_props", Page = "plaster" }

# Where a piece of furniture goes. The seats of the pack are too high for the people.
func stand(piece: String, at: Vector3, turn := 0.0) -> Transform3D:
	var low := Vector3(1, 0.8, 1) if piece in ["Bench", "Stool"] else Vector3.ONE
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)).scaled_local(low), at)


# Where the wicks are; a plain candlestick comes empty and gets a candle.
const WICKS := {
	"Candle_1": [Vector3(0, 0.13, 0)], "CandleStick": [Vector3(0, 0.165, 0)],
	"CandleStick_Triple": [Vector3(0.003, 0.46, 0), Vector3(-0.17, 0.338, 0), Vector3(0.172, 0.338, 0)],
	"Chandelier": [Vector3(0.578, -0.91, 0), Vector3(0.406, -0.97, 0.406), Vector3(0, -0.945, 0.575), Vector3(-0.408, -0.91, 0.412), Vector3(-0.578, -0.91, 0), Vector3(-0.41, -0.97, -0.409), Vector3(0, -0.945, -0.57), Vector3(0.408, -0.91, -0.407)],
}

# Pieces of furniture: name, place and turn. Those on the floor, or on that of a loft, are solid.
func furnish(b: Node, pile: Pile, things: Array) -> void:
	for thing in things:
		var where := stand(thing[0], Vector3(thing[1], thing[2], thing[3]), thing[4])
		put(pile, fantasy + thing[0] + ".gltf", where, TRIM)
		if thing[0] == "CandleStick":
			put(pile, fantasy + "Candle_1.gltf", where * Transform3D(Basis().scaled(Vector3.ONE * 0.7), Vector3(0, 0.07, 0)), TRIM)
		for wick: Vector3 in WICKS.get(thing[0], []):
			var foot := where * wick
			tube(pile, "flame", [foot, foot + Vector3(0, 0.014, 0), foot + Vector3(0, 0.032, 0), foot + Vector3(0, 0.062, 0)], [0.003, 0.011, 0.008, 0.001], 7)
		var bulk := AABB()
		for part in scan(fantasy + thing[0] + ".gltf"):
			var held: AABB = part[3] * part[0].get_aabb()
			bulk = bulk.merge(held) if bulk.size else held
		if thing[2] in [0, 3] and bulk.size.y > 0.3:
			shape(b, block(bulk.size * where.basis.get_scale()), where * bulk.get_center(), Vector3(0, thing[4], 0))


func market() -> void:
	var files := {
		stall = "Stall_Empty", stall_cart = "Stall_Cart_Empty", barrel = "Barrel", apples = "Barrel_Apples", crate = "Crate_Wooden", crate_apples = "FarmCrate_Apple", crate_carrots = "FarmCrate_Carrot",
		bench = "Bench", table = "Table_Large", stool = "Stool", anvil = "Anvil_Log", workbench = "Workbench", weapons = "WeaponStand", dummy = "Dummy", cauldron = "Cauldron",
		shelf = "Shelf_Small_Bottles", bucket = "Bucket_Wooden_1", banner = "Banner_1_Cloth", bag = "Bag", cabinet = "Cabinet",
	}
	for n in files:
		var pile := Pile.new()
		put(pile, fantasy + files[n] + ".gltf", stand(files[n], Vector3.ZERO), TRIM)
		if n == "weapons":
			for i in 4:
				put(pile, fantasy + ("Sword_Bronze" if i < 3 else "Axe_Bronze") + ".gltf", Transform3D(Basis.from_euler(Vector3(-0.28, 0, PI)), Vector3(-0.42 + i * 0.28, 0.95, 0.1)), { "": "steel" })
		goods(n, pile, n not in ["shelf", "banner"])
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
	homes()
	woodpile()
	items()


func goods(n: String, pile: Pile, blocks: bool) -> void:
	var mesh := commit(n, pile)
	var b := body(n)
	if blocks:
		fitted(b, mesh)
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
	var room := lasting("tavern_room", pile)
	pile = Pile.new()
	# Counter.
	box(pile, "planks", Vector3(4.6, 1.0, 0.5), Vector3(-2.9, 0.5, -2.1))
	box(pile, "planks", Vector3(4.9, 0.09, 0.75), Vector3(-2.9, 1.05, -2.1))
	var things := [
		["Shelf_Small_Bottles", -1.2, 1.5, -3.75, 0], ["Shelf_Simple", -4.6, 1.5, -3.75, 0], ["Barrel_Holder", -4.6, 0, -3.5, 0], ["Barrel_Holder", 0.4, 0, -3.5, 0], ["Cauldron", 3.4, 0, -3.3, 20],
		["Mug", -4.4, 1.1, -2.0, 40], ["Mug", -4.1, 1.1, -2.2, 160], ["Mug", -1.3, 1.1, -1.95, 220], ["Bottle_1", -1.0, 1.1, -2.2, 0], ["CandleStick_Triple", -2.0, 1.1, -2.2, 10],
		["Table_Large", 3.4, 0, 1.9, 0], ["Table_Large", -3.4, 0, 1.6, 0], ["Bench", 3.4, 0, 0.85, 0], ["Bench", 3.4, 0, 2.95, 180], ["Bench", -3.4, 0, 0.55, 0], ["Bench", -3.4, 0, 2.65, 180], ["Bench", 3.6, 0, -1.2, 90],
		["Chandelier", 0, 4.5, 0.4, 0], ["Bed_Twin1", -8.9, 0, -2.65, 0], ["Nightstand_Shelf", -7.55, 0, -3.7, 0], ["Bookcase_2", -9.72, 0, 1.3, 90], ["Peg_Rack", -7.2, 1.7, 3.86, 180], ["Shield_Wooden", 5.15, 2.3, -1, -90],
		["Barrel", 5.3, 0, 3.4, 0], ["Barrel", 4.6, 0, 3.6, 50], ["Bag", 5.4, 0, -3.4, 10],
	]
	var top := scan(fantasy + "Table_Large.gltf").map(func(part: Array) -> float: return (part[3] * part[0].get_aabb()).end.y).max() as float
	for x in [3.4, -3.4]:
		var z := 1.9 if x > 0 else 1.6
		things.append_array([["CandleStick", x, top, z, 0], ["Mug", x - 0.5, top, z - 0.25, 60], ["Table_Plate", x + 0.5, top, z + 0.25, 0], ["Mug", x + 0.8, top, z + 0.2, 200], ["Table_Plate", x - 0.6, top, z + 0.3, 0]])
	var b := body("tavern_inside")
	furnish(b, pile, things)
	# Also stops the camera.
	b.collision_layer = 3
	seen(b, room, "Room")
	seen(b, commit("tavern_inside", pile))
	for s in [
		[Vector3(17, 1, 9), Vector3(-2, -0.5, 0)], [Vector3(17, 1, 9), Vector3(-2, 5.05, 0)],
		[Vector3(17, 6, 0.5), Vector3(-2, 2.5, -4.2)], [Vector3(17, 6, 0.5), Vector3(-2, 2.5, 4.2)], [Vector3(0.5, 6, 9), Vector3(6.2, 2.5, 0)], [Vector3(0.5, 6, 9), Vector3(-10.2, 2.5, 0)],
		[Vector3(0.3, 6, 4.4), Vector3(-6, 2.5, -1.8)], [Vector3(0.3, 6, 2.4), Vector3(-6, 2.5, 2.8)],
		[Vector3(1.2, 5, 2.8), Vector3(5.5, 2.5, -1)], [Vector3(4.9, 1.1, 0.75), Vector3(-2.9, 0.55, -2.1)], [Vector3(5.6, 1.1, 2.0), Vector3(-3.2, 0.55, -3.2)],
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
	air.ambient_color_energy = 0.4
	air.intensity = 0.4
	add(b, air, "Air")
	# Smoke of the hearth and the candles, which their light shines through.
	var haze := FogVolume.new()
	haze.size = Vector3(17, 5.4, 9)
	haze.position = Vector3(-2, 2.4, 0)
	haze.material = FogMaterial.new()
	haze.material.density = 0.022
	haze.material.albedo = Color("ffe2c0")
	add(b, haze, "Haze")
	save(b, "tavern_inside")


# What each neighbour keeps at home: piece, place and turn. It stands inside house_low (7.4 x 5.4 metres, the hearth at the back
# on the right) or house_tall (5.4 x 5.4, the hearth at the back on the left, a loft at 3 metres and stairs on the right).
func homes() -> void:
	var table: float = 0.81
	var low := [
		["Bed_Twin1", -2.7, 0, -1.5, 0], ["Nightstand_Shelf", -1.35, 0, -2.55, 0], ["Table_Large", 1.35, 0, 0.7, 90], ["CandleStick", 1.35, table, 0.6, 20], ["Pot_1", 1.4, table, 1.25, 0],
		["Table_Plate", 1.15, table, 0.1, 0], ["Mug", 1.55, table, 0.25, 70], ["Chair_1", 0.45, 0, 0.3, 90], ["Chest_Wood", -3.3, 0, 1.6, 90], ["Candle_1", -1.35, 1.2, -2.55, 0], ["Book_5", -1.35, 0.7, -2.5, 15],
	]
	var tall := [
		["Bed_Twin2", -1.5, 3, -0.75, 90], ["CandleStick", -2.5, 3, -1.9, 0], ["Table_Large", -1.95, 0, 1.1, 90], ["CandleStick", -1.95, table, 1.0, 20], ["Pot_1", -1.9, table, 1.6, 0],
		["Table_Plate", -1.75, table, 0.5, 0], ["Mug", -2.15, table, 0.7, 70], ["Stool", -1.1, 0, 0.8, 0], ["Chest_Wood", 0.2, 0, -2.35, 0],
	]
	var own := {
		tobar = low + [["Workbench", 3.15, 0, 1.55, -90], ["Whetstone", 0.1, 0, -2.2, 90], ["Shield_Wooden", 3.79, 1.9, 0, -90], ["Pickaxe_Bronze", 3.6, 0.5, -0.4, 80], ["Crate_Metal", 2.6, 0, 2.45, 0], ["Bucket_Metal", 0.6, 0, -1.5, 0], ["Shelf_Simple", 3.0, 1.9, 2.79, 180], ["Pot_1", 3.1, 2.02, 2.6, 0], ["Stool", 2.25, 0, 0.7, 0], ["Anvil", 3.3, 0, -0.3, 80]],
		nerea = low + [["Cabinet", 3.55, 0, 1.5, -90], ["Shelf_Small_Bottles", 3.0, 1.5, 2.79, 180], ["Shelf_Arch", 3.79, 1.7, 0, -90], ["Cauldron", 0.6, 0, -2.1, 20], ["Vase_4", 3.4, 0, -0.4, 0], ["Vase_2", 3.3, 0, 0.35, 0], ["BookStand", 2.6, 0, 2.3, 150], ["SmallBottles_1", 1.2, table, 1.7, 40], ["Potion_4", 1.55, table, 1.8, 0], ["Potion_1", 1.65, table, 1.55, 0], ["Stool", 2.25, 0, 0.7, 0], ["Potion_2", 3.5, 1.0, 1.7, 0]],
		bren = low + [["WeaponStand", 3.1, 0, 1.5, -90], ["Shield_Wooden", 3.79, 1.9, 0, -90], ["Banner_1", -0.4, 2.55, -2.72, 0], ["Barrel", 3.3, 0, 0.1, 0], ["Peg_Rack", 3.0, 1.8, 2.79, 180], ["Crate_Wooden", 2.9, 0, 2.3, 8], ["Rope_1", 0.6, 0, -2.2, 0], ["Stool", 2.25, 0, 0.5, 0], ["Bucket_Wooden_1", 0.9, 0, -1.7, 0]],
		iria = low + [["Crate_Wooden", 3.15, 0, 2.2, 10], ["FarmCrate_Apple", 3.35, 0, 1.2, 80], ["FarmCrate_Carrot", 3.3, 0, 0.5, 100], ["Bag", 2.35, 0, 2.4, 30], ["Bag", 3.4, 0, -0.3, 80], ["Coin_Pile", 1.45, table, 1.75, 0], ["Coin_Pile_2", 1.2, table, 1.65, 60], ["Pouch_Large", 1.6, table, 1.5, 200], ["Barrel_Apples", 0.5, 0, -2.3, 0], ["Shelf_Simple", 3.79, 1.8, 0, -90], ["Vase_4", 3.6, 1.9, 0.2, 0], ["Potion_2", 3.62, 1.92, -0.3, 0], ["Vase_2", 1.05, 0, -2.4, 0]],
		aldara = tall + [["Bookcase_2", -0.3, 3, -2.58, 0], ["BookGroup_Medium_1", -0.3, 3.76, -2.55, 0], ["BookGroup_Medium_2", -0.3, 4.16, -2.55, 0], ["BookGroup_Medium_3", -0.3, 4.54, -2.55, 0], ["Scroll_2", -0.4, 4.94, -2.55, 0], ["BookGroup_Small_1", -0.3, 3.16, -2.55, 0], ["BookGroup_Small_2", -2.65, 1.84, 2.1, 90], ["BookStand", 0.35, 3, 0.0, -160], ["Book_Stack_1", -2.1, table, 1.95, 30], ["Book_7", -1.7, table, 1.95, 80], ["CandleStick_Stand", -2.45, 0, 2.45, 0], ["Chair_1", -0.75, 0, -1.2, -120], ["Vase_4", 0.7, 0.7, -2.4, 0], ["Shelf_Arch", -2.79, 1.7, 2.0, 90]],
		lia = tall + [["Nightstand_Shelf", -0.45, 3, -2.55, 0], ["Cage_Small", 0.75, 0.72, -2.35, 30], ["Rope_2", 0.4, 0, -1.4, 0], ["Shield_Wooden", -2.79, 1.9, 2.0, 90], ["Barrel", -2.4, 0, 2.45, 0], ["Bag", 0.5, 3, -0.1, 40], ["Rope_1", 0.45, 3, -2.3, 0]],
		elio = tall + [["Nightstand_Shelf", -0.45, 3, -2.55, 0], ["FarmCrate_Carrot", 0.6, 0.7, -2.35, 0], ["Bag", 0.55, 0, -1.4, 60], ["Bag", -0.1, 0, -1.55, 10], ["Pickaxe_Bronze", 2.6, 0.55, 2.55, 40], ["Barrel_Apples", -2.4, 0, 2.45, 0], ["Vase_2", 0.45, 3, -0.1, 0], ["FarmCrate_Empty", 0.45, 3, -2.4, 90], ["Shelf_Simple", -2.79, 1.7, 2.0, 90], ["Vase_4", -2.62, 1.8, 2.1, 0]],
		# Raigal.
		hedra = tall + [["Bookcase_2", -0.3, 3, -2.58, 0], ["BookGroup_Medium_2", -0.3, 3.76, -2.55, 0], ["BookGroup_Small_3", -0.3, 4.16, -2.55, 0], ["Scroll_1", -0.4, 4.54, -2.55, 0], ["CandleStick_Stand", -2.45, 0, 2.45, 0], ["Banner_2", -2.72, 2.5, 1.2, 90], ["Chair_1", -0.75, 0, -1.2, -120], ["Shield_Wooden", -2.79, 1.9, -0.2, 90], ["Vase_2", 0.7, 0.7, -2.4, 0], ["Cauldron", 0.55, 0, -1.35, 30]],
		roi = low + [["Workbench", 3.15, 0, 1.55, -90], ["Axe_Bronze", 3.1, 1.0, 1.5, 30], ["Whetstone", 0.1, 0, -2.2, 90], ["Crate_Wooden", 2.6, 0, 2.4, 12], ["Rope_2", 3.3, 0, 0.2, 0], ["Barrel", 3.3, 0, -0.5, 0], ["Peg_Rack", 3.0, 1.8, 2.79, 180], ["Stool", 2.25, 0, 0.7, 0], ["Bucket_Wooden_1", 0.7, 0, -1.6, 0]],
		antia = low + [["Cabinet", 3.55, 0, 1.5, -90], ["Shelf_Arch", 3.79, 1.7, 0, -90], ["Shelf_Small_Bottles", 3.0, 1.5, 2.79, 180], ["Cauldron", 0.6, 0, -2.1, 20], ["Barrel", 3.3, 0, 0.0, 0], ["Vase_4", 3.3, 0, -0.7, 0], ["Book_Stack_2", 1.55, table, 1.75, 30], ["Potion_2", 1.2, table, 1.7, 0], ["SmallBottles_1", 3.5, 1.0, 1.7, 40], ["Stool", 2.25, 0, 0.7, 0], ["Bag", 2.5, 0, 2.4, 30]],
		maruxa = tall + [["Nightstand_Shelf", -0.45, 3, -2.55, 0], ["Cauldron", 0.55, 0, -1.35, 30], ["Barrel_Apples", -2.4, 0, 2.45, 0], ["Shelf_Simple", -2.79, 1.7, 2.0, 90], ["Pot_1", -2.62, 1.8, 2.1, 0], ["Vase_4", -2.62, 1.8, 1.7, 0], ["FarmCrate_Carrot", 0.6, 0.7, -2.35, 0], ["Bag", 0.5, 3, -0.1, 40], ["Chair_1", -0.75, 0, -1.2, -120]],
		brais = low + [["WeaponStand", 3.1, 0, 1.5, -90], ["Shield_Wooden", 3.79, 1.9, 0, -90], ["Banner_2", -0.4, 2.55, -2.72, 0], ["Crate_Metal", 2.7, 0, 2.4, 8], ["Barrel", 3.3, 0, 0.1, 0], ["Rope_1", 0.6, 0, -2.2, 0], ["Stool", 2.25, 0, 0.5, 0], ["Chain_Coil", 3.3, 0, -0.6, 0]],
	}
	for who in own:
		var pile := Pile.new()
		var b := body("home_" + who)
		furnish(b, pile, own[who])
		seen(b, commit("home_" + who, pile))
		var candle := OmniLight3D.new()
		candle.light_color = Color("ffb469")
		candle.light_energy = 0.6
		candle.omni_range = 3.5
		candle.position = Vector3(1.35, 1.25, 0.6) if own[who][0][0] == "Bed_Twin1" else Vector3(-2.3, 3.9, -1.7)
		add(b, candle, "Candle")
		save(b, "home_" + who)


# What Roi has cut, and what he cuts it with.
func woodpile() -> void:
	var pile := Pile.new()
	for row in 5:
		for i in 9 - row % 2:
			var at := Vector3((i - (8 - row % 2) / 2.0) * 0.27, 0.13 + row * 0.235, 0.05 * sin(i * 2.3 + row))
			tube(pile, "fir_bark", [at - Vector3(0, 0, 0.55), at + Vector3(0, 0, 0.55)], [0.13, 0.135], 8)
			# Where the saw went through.
			for end in [-1, 1]:
				tube(pile, "planks", [at + Vector3(0, 0, 0.55 * end), at + Vector3(0, 0, 0.556 * end)], [0.125, 0.001], 8)
	for x in [-1.3, 1.3]:
		for z in [-0.4, 0.4]:
			box(pile, "planks", Vector3(0.1, 1.5, 0.1), Vector3(x, 0.7, z))
	goods("woodpile", pile, true)
	var axe := Pile.new()
	put(axe, fantasy + "Axe_Bronze.gltf", Transform3D.IDENTITY, { "": "steel" })
	commit("axe", axe)
	print("axe ", load("res://props/meshes/axe.res").get_aabb())


func inner_wall(pile: Pile, kind: String, x: float, z: float, turn: float, y := 0.0) -> void:
	kit(pile, "Wall_Plaster_" + kind, x, y, z, turn)
	if kind.begins_with("Window"):
		kit(pile, "Window_Wide_Flat1", x, 0, z, turn)
		box(pile, "glass", Vector3(1.5, 1.6, 0.02), Vector3(x, 1.7, z) + Vector3(0, 0, -0.12).rotated(Vector3.UP, deg_to_rad(turn)), Vector3(0, turn, 0))


# The one of the lake, on its side.
func fish() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://models/animals/fish_Fish.png")
	skin.roughness = 0.35
	keep("fish_skin", skin)
	var pile := Pile.new()
	# Without the scale of its skeleton (animals.py): 36 cm long.
	put(pile, "res://models/animals/fish.glb", Transform3D(Basis(Vector3.UP, -PI / 2).scaled(Vector3.ONE / 0.036)), { "": "fish_skin" })
	commit("item_fish", pile)


# What the player can carry.
func items() -> void:
	fish()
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
