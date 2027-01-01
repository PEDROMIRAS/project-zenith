extends SceneTree
# Writes the terrain (terrain/) and the scene of the valley (main.tscn). Run after props.gd.
# godot --headless --path . --script tools/world.gd
const LAKE := Vector2(-34, -78)
# Trodden earth: x, z and radius.
const YARDS: Array[Vector3] = [Vector3(15, 4, 7), Vector3(-15, -2, 6), Vector3(-12, 10, 6), Vector3(13, -13, 9), Vector3(20, 18, 10)]
const INSIDE := Vector3(20, -60, -14)
# Who lives there, kind of house, x, z, turn, and the way from its door to the plaza or the street.
const HOMES := [
	["tobar", "low", 29, -2, -88, [Vector2(20, -3.8), Vector2(10, -2.8)]],
	["nerea", "low", -26, -3, 86, [Vector2(-18.5, 0.8), Vector2(-14, 2.8), Vector2(-9, 2)]],
	["aldara", "tall", -29, -20, 57, [Vector2(-21, -14.5), Vector2(-14.5, -9.5), Vector2(-8.5, -6)]],
	["lia", "tall", 33, -22, -57, [Vector2(27.5, -20.5), Vector2(19.5, -24), Vector2(9, -23.6), Vector2(0, -24.5)]],
	["bren", "low", 14, -31, -25, [Vector2(9.5, -24)]],
	["iria", "low", -33, 13, 113, [Vector2(-24, 13.2), Vector2(-16, 15.5), Vector2(-7, 15.2), Vector2(0, 17)]],
	["elio", "tall", 34, 21, -123, [Vector2(28.2, 15), Vector2(24, 11), Vector2(17, 9.9), Vector2(8, 9), Vector2(0, 10)]],
]
# Raigal, the village of the deep forest: the same, but each way ends by its fire.
const RAIGAL := [
	["hedra", "tall_deep", -35, -432, 79, [Vector2(-24, -430), Vector2(-15, -426)]],
	["roi", "low_deep", -28, -410, 145, [Vector2(-21, -419), Vector2(-15, -425)]],
	["antia", "low_deep", -6, -405, 190, [Vector2(-7, -414), Vector2(-10, -423)]],
	["maruxa", "tall_deep", 9, -437, -75, [Vector2(0, -434), Vector2(-9, -428)]],
	["brais", "low_deep", -1.5, -448.5, -35, [Vector2(-7, -440), Vector2(-11, -432)]],
]
const TAVERN := ["", "", 20, -14, -58, [Vector2(13.8, -8.2), Vector2(9.5, -3)]]
const FIELD := Rect2(14, 13, 12, 12)
# The way out of the valley, behind the tree: where it begins, where its roots stand and where it opens to the deep forest.
const GORGE := -302.0
const GATE := -309.0
const GORGE_END := -347.0
# The deep forest on the other side: where it ends, its two clearings (x, z and radius; the first is that of Raigal) and the gully that crosses it.
const DEEP_END := -606.0
const GLADES: Array[Vector3] = [Vector3(-13, -428, 30), Vector3(4, -574, 23)]
const GULLY := -494.0
# The waterfall behind the village: the foot of its cliff, where it looks (into the morning sun), its pool and the height of the water.
const FALL := Vector2(-30, 83)
const AHEAD := Vector2(0.811, -0.585)
const POOL := Vector2(-24.7, 79.2)
const POOL_LEVEL := 4.0
# The surface of the lake, as in game.gd.
const WATER := -0.7
# The way from the street to the pool.
const TRAIL: Array[Vector2] = [Vector2(0, 34), Vector2(-1, 41), Vector2(-8, 50), Vector2(-13, 60), Vector2(-17, 69), Vector2(-19, 73)]
var rng := RandomNumberGenerator.new()
var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var ridge := FastNoiseLite.new()
var out := ""
var counts := {}
var taken: Array[Vector3] = []
var data: Object
# Scenes used by the layout, by name.
var used := {}
# From every door to the street, as in HOMES, or to the fire of Raigal.
var lanes: Array[PackedVector2Array] = []

# Where a mark of a house stands in the valley.
func mark(res: String, n: String, x: float, z: float, yaw: float) -> Vector3:
	return load("res://props/%s.tscn" % res).instantiate().get_node(n).position.rotated(Vector3.UP, deg_to_rad(yaw)) + Vector3(x, 0, z)
# Metres to the nearest way of a house.
func lane(x: float, z: float) -> float:
	var near := INF
	if z > -36.0 and absf(x) < 40.0 or raigal(x, z) < 0.0:
		var here := Vector2(x, z)
		for way in lanes:
			for i in way.size() - 1:
				near = minf(near, here.distance_to(Geometry2D.get_closest_point_to_segment(here, way[i], way[i + 1])))
	return near
# Metres to the way that leads to the waterfall.
func trail(x: float, z: float) -> float:
	var near := INF
	if z > 30.0 and z < 80.0:
		for i in TRAIL.size() - 1:
			near = minf(near, Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), TRAIL[i], TRAIL[i + 1])))
	return near
# Metres to the middle of the nearest house.
func home(x: float, z: float) -> float:
	return HOMES.map(func(h: Array) -> float: return Vector2(h[2] - x, h[3] - z).length()).min()
func path_x(z: float) -> float:
	return 20.0 * sin(PI * 3.0 * (-z - 35.0) / 200.0) if z < -35.0 and z > -235.0 else 0.0
func half_width(x: float, z: float) -> float:
	var w := lerpf(48.0, 66.0, smoothstep(-35.0, -65.0, z))
	w = lerpf(w, 50.0, smoothstep(-110.0, -140.0, z))
	w = lerpf(w, 34.0, smoothstep(-215.0, -245.0, z))
	return w + n1.get_noise_2d(signf(x) * 300.0, z * 1.6) * 16.0
func outside(x: float, z: float) -> float:
	return maxf(absf(x) - half_width(x, z), -304.0 - z + n1.get_noise_2d(x * 2.0, 900.0) * 6.0)
# The middle of the gorge, which bends so that its end is not seen from its mouth.
func gorge_x(z: float) -> float:
	return 4.0 + 4.5 * sin(maxf(GORGE - z, 0.0) * PI / 30.0)
# Metres to the middle of the gorge, uneven like its walls; far away anywhere else.
func gorge(x: float, z: float) -> float:
	return absf(x - gorge_x(z)) + n2.get_noise_2d(x * 1.5 + 40.0, z * 1.5) * 1.6 if z < GORGE + 6.0 and z > GORGE_END - 6.0 else INF
func height(x: float, z: float) -> float:
	var open := 1.0 - smoothstep(2.8, 6.6, gorge(x, z))
	if z < GORGE_END - 6.0:
		return deep_land(x, z)
	if z > 41.0:
		return lerpf(uncut(x, z), south(x, z), smoothstep(41.0, 49.0, z))
	var h := lerpf(uncut(x, z), lerpf(11.0, 9.4, smoothstep(GORGE - 4.0, -332.0, z)) + n2.get_noise_2d(x * 2.0, z * 2.0) * 0.25, open)
	return lerpf(h, deep_land(x, z), smoothstep(GORGE_END + 4.0, GORGE_END - 6.0, z)) if z < GORGE_END + 4.0 else h
# The middle of the way through the deep forest, from the gorge to the last clearing.
static func deep_x(z: float) -> float:
	var t := clampf((GORGE_END - z) / 227.0, 0.0, 1.0)
	return -0.5 + 4.5 * t + 26.0 * sin(PI * 3.0 * t) * smoothstep(0.0, 0.15, t)
# Metres to that way, measured across it; far away anywhere else.
func deep_path(x: float, z: float) -> float:
	return absf(x - deep_x(z)) / sqrt(1.0 + pow(deep_x(z + 0.5) - deep_x(z - 0.5), 2.0)) if z < GORGE_END + 8.0 and z > GLADES[1].y else INF
# Metres past the foot of the mountains that close the deep forest; negative inside.
func deep(x: float, z: float) -> float:
	var t := clampf((GORGE_END - 2.0 - z) / 50.0, 0.0, 1.0)
	var wide := 5.0 + 59.0 * t * t * (3.0 - 2.0 * t) + n1.get_noise_2d(signf(x) * 700.0, z * 1.6) * 18.0 * t
	return maxf((absf(x) - wide) / sqrt(1.0 + pow(7.08 * t * (1.0 - t), 2.0)), DEEP_END - z + n1.get_noise_2d(x * 2.0, 1300.0) * 9.0)
# Metres to the bottom of the gully.
func gully(x: float, z: float) -> float:
	return absf(z - GULLY - 13.0 * sin(x * 0.05) - n2.get_noise_2d(x, 77.0) * 3.0)
# Metres beyond the edge of the nearest clearing; negative inside.
func glade(x: float, z: float) -> float:
	return minf(Vector2(x - GLADES[0].x, z - GLADES[0].y).length() - GLADES[0].z, Vector2(x - GLADES[1].x, z - GLADES[1].y).length() - GLADES[1].z)
# The same, only for that of Raigal.
func raigal(x: float, z: float) -> float:
	return Vector2(x - GLADES[0].x, z - GLADES[0].y).length() - GLADES[0].z
func deep_land(x: float, z: float) -> float:
	var d := deep(x, z)
	var fine := n2.get_noise_2d(x * 1.2, z * 1.2) * 5.0
	# Flat as far as the houses reach.
	var calm := minf(smoothstep(-4.0, 12.0, glade(x, z)), smoothstep(0.0, 12.0, raigal(x, z))) * smoothstep(GORGE_END - 4.0, -380.0, z)
	var h := lerpf(9.4, 4.5, smoothstep(-352.0, -400.0, z)) + 6.0 * smoothstep(-505.0, -560.0, z)
	h += (n1.get_noise_2d(x, z) * 9.0 + n2.get_noise_2d(x, z) * 0.9) * calm + n2.get_noise_2d(x * 2.0, z * 2.0) * 0.25 * smoothstep(0.0, 6.0, raigal(x, z))
	# Steep everywhere but where the way goes down to it.
	var bank := lerpf(21.0, 9.0, smoothstep(3.0, 11.0, deep_path(x, z)))
	h -= 6.0 * (1.0 - smoothstep(2.0, bank, gully(x, z))) * (1.0 - smoothstep(-3.0, 6.0, d))
	h += 14.0 * smoothstep(0.0, 5.0, d + n2.get_noise_2d(x * 1.5, z * 1.5))
	return h + smoothstep(5.0, 90.0, d) * (38.0 + 46.0 * absf(ridge.get_noise_2d(x, z))) + smoothstep(4.0, 14.0, d) * fine
# Metres past the foot of the mountain that closes the valley behind the village. To the west it comes closer, in a corner with the waterfall.
func beyond(x: float, z: float) -> float:
	var t := clampf((-16.0 - x) / 28.0, 0.0, 1.0)
	var away := smoothstep(6.0, 16.0, Vector2(x, z).distance_to(FALL))
	return (z - 96.0 + 26.0 * t * t * (3.0 - 2.0 * t)) / sqrt(1.0 + pow(5.57 * t * (1.0 - t), 2.0)) + (n1.get_noise_2d(x * 2.0, 400.0) * 12.0 + n2.get_noise_2d(x * 1.5, z * 1.5) * 2.0) * away
# Behind the village: a forest that climbs, a cliff with a waterfall, and the mountain.
func south(x: float, z: float) -> float:
	var here := Vector2(x, z)
	var side := absf(x) - half_width(x, z)
	var past := beyond(x, z)
	var calm := smoothstep(9.0, 20.0, here.distance_to(POOL)) * smoothstep(4.0, 12.0, here.distance_to(FALL))
	var fine := n2.get_noise_2d(x * 1.2, z * 1.2) * 5.0
	var crest := absf(ridge.get_noise_2d(x, z))
	var ground := 4.4 * smoothstep(47.0, 72.0, z) + (n1.get_noise_2d(x, z) * 4.0 + n2.get_noise_2d(x, z) * 0.8) * smoothstep(44.0, 58.0, z) * calm
	var flank := ground + 9.0 * smoothstep(0.0, 5.0, side + n2.get_noise_2d(x * 1.5, z * 1.5)) + smoothstep(5.0, 90.0, side) * (34.0 + 40.0 * crest) + smoothstep(4.0, 14.0, side) * fine
	# A bare cliff to the west; to the east it is lower, and the forest goes up.
	var back := ground + lerpf(23.0, 8.0, smoothstep(-10.0, 24.0, x)) * smoothstep(-1.0, 3.0, past) + smoothstep(3.0, 115.0, past) * (52.0 + 50.0 * crest) + smoothstep(4.0, 14.0, past) * fine * calm
	# Its summit, of bare rock above the trees.
	var summit := smoothstep(70.0, 150.0, past) * exp(-pow((x + 12.0) / 62.0, 2.0))
	back += summit * (62.0 + 45.0 * absf(ridge.get_noise_2d(x * 2.6 + 90.0, z * 2.6)) + fine * 2.0)
	var h := maxf(flank, back)
	# The bed of the stream above the cliff.
	var across := absf((here - FALL).dot(AHEAD.orthogonal()))
	h = lerpf(h, minf(h, POOL_LEVEL + 20.7 + maxf(past - 3.0, 0.0) * 0.3), (1.0 - smoothstep(1.8, 4.5, across)) * smoothstep(-2.0, 0.0, past) * (1.0 - smoothstep(25.0, 45.0, past)))
	# The pool, with a rim that holds the water.
	var pool := here.distance_to(POOL) + n2.get_noise_2d(x * 2.0, z * 2.0) * 1.5
	var foot := 1.0 - smoothstep(-1.5, 0.0, past)
	h = lerpf(h, POOL_LEVEL + 0.5, (1.0 - smoothstep(9.0, 14.0, pool)) * foot)
	return lerpf(h, POOL_LEVEL - 1.2, (1.0 - smoothstep(4.5, 8.5, pool)) * foot)
# The valley as it was before the gorge and the mountain of the south: what is sown at random depends on it.
func uncut(x: float, z: float) -> float:
	var wild := smoothstep(34.0, 60.0, Vector2(x, z).length()) * (1.0 - smoothstep(-225.0, -245.0, z))
	var lake := smoothstep(27.0, 13.0, Vector2(x, z).distance_to(LAKE) + n2.get_noise_2d(x, z) * 5.0)
	# Flat under the houses.
	if wild > 0.0 and z > -40.0:
		wild *= smoothstep(6.0, 10.0, home(x, z))
	var h := wild * (n1.get_noise_2d(x, z) * 5.0 + n2.get_noise_2d(x, z) * 0.7)
	h = lerpf(h, 0.0, smoothstep(50.0, 26.0, Vector2(x, z).distance_to(LAKE)))
	h = lerpf(h, -1.9, lake)
	h += 11.0 * smoothstep(-214.0, -246.0, z)
	var d := outside(x, z)
	h += 9.0 * smoothstep(0.0, 5.0, d + n2.get_noise_2d(x * 1.5, z * 1.5))
	h += smoothstep(5.0, 90.0, d) * (34.0 + 40.0 * absf(ridge.get_noise_2d(x, z))) + smoothstep(4.0, 14.0, d) * n2.get_noise_2d(x * 1.2, z * 1.2) * 5.0
	return lerpf(h, -16.0, smoothstep(43.0, 75.0, z) * (1.0 - smoothstep(-6.0, 20.0, d)))

func _initialize() -> void:
	rng.seed = 12
	n1.seed = 5; n1.frequency = 0.012
	n2.seed = 8; n2.frequency = 0.06
	ridge.seed = 2; ridge.frequency = 0.011
	var t0 := Time.get_ticks_msec()
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true
	var assets: Resource = ClassDB.instantiate("Terrain3DAssets")
	var i := 0
	for n in ["grass", "dirt", "rock", "leaves", "cobbles"]:
		var ta: Resource = ClassDB.instantiate("Terrain3DTextureAsset")
		ta.name = n
		ta.id = i
		ta.albedo_texture = load("res://terrain/textures/%s.webp" % n)
		ta.normal_texture = load("res://terrain/textures/%s_normal.webp" % n)
		ta.uv_scale = [0.28, 0.22, 0.09, 0.45, 0.3][i]
		ta.detiling_rotation = [0.35, 0.25, 0.0, 0.4, 0.0][i]
		ta.detiling_shift = [0.3, 0.2, 0.0, 0.3, 0.0][i]
		ta.normal_depth = [0.8, 1.0, 1.4, 1.0, 1.2][i]
		assets.set_texture_asset(i, ta)
		i += 1
	i = 0
	# What is scattered: [scene, how far each level of detail is seen, shadows].
	# Terrain3D shows them by squares of 32 m, measured to their middle: those of the floor go 23 m beyond where the last plant has shrunk away.
	for n in [["grass", [123.0], 0], ["wheat", [123.0], 0], ["fern", [30.0, 123.0], 0], ["pine1_slope", [17.0, 45.0, 420.0], 0], ["pine2_slope", [17.0, 45.0, 420.0], 0], ["oak1_slope", [17.0, 45.0, 420.0], 0], ["nettle", [30.0, 123.0], 0], ["celandine", [26.0, 93.0], 0], ["twigs", [93.0], 0], ["bush", [34.0, 143.0], 0], ["sapling", [34.0, 163.0], 0], ["pebbles", [98.0], 0]]:
		var ma: Resource = ClassDB.instantiate("Terrain3DMeshAsset")
		ma.name = n[0]
		ma.id = i
		ma.scene_file = load("res://props/%s.tscn" % n[0])
		ma.last_lod = n[1].size() - 1
		for k in n[1].size():
			ma.set("lod%d_range" % k, n[1][k])
		ma.cast_shadows = n[2]
		assets.set_mesh_asset(i, ma)
		i += 1
	var t: Node3D = ClassDB.instantiate("Terrain3D")
	t.change_region_size(256)
	t.assets = assets
	root.add_child(t)
	await process_frame
	data = t.data
	for h in HOMES + [TAVERN] + RAIGAL:
		var door := mark("house_" + h[1] if h[1] else "tavern", "Doorstep", h[2], h[3], h[4])
		lanes.append(PackedVector2Array([Vector2(door.x, door.z)] + h[5]))
	for rx in [-1, 0]:
		for rz in [-3, -2, -1, 0]: data.add_region_blank(Vector2i(rx, rz), false)
	# Heights and textures are written per region as images: far faster than per pixel calls.
	for rx in [-1, 0]:
		for rz in [-3, -2, -1, 0]:
			var reg: Object = data.get_region(Vector2i(rx, rz))
			var hm: Image = reg.height_map
			for y in 256:
				for x in 256:
					hm.set_pixel(x, y, Color(height(rx * 256 + x, rz * 256 + y), 0, 0))
			reg.height_map = hm
	for z in range(-740, 250):
		for x in range(-150, 150):
			var p := Vector3(x, 0, z)
			var slope := Vector2(data.get_height(p + Vector3.RIGHT) - data.get_height(p + Vector3.LEFT), data.get_height(p + Vector3.BACK) - data.get_height(p + Vector3.FORWARD)).length() / 2.0
			var j := n2.get_noise_2d(x * 4.0, z * 4.0)
			var path := 1.0 - smoothstep(1.4, 3.6, absf(x - path_x(z)) + j * 2.0)
			path *= smoothstep(-250.0, -240.0, z) * (1.0 - smoothstep(36.0, 40.0, z))
			var cleft := gorge(x, z)
			path = maxf(path, 0.75 * (1.0 - smoothstep(0.9, 2.4, cleft + j)) * smoothstep(GORGE + 3.0, GORGE - 3.0, z))
			path = maxf(path, 0.8 * (1.0 - smoothstep(20.0, 29.0, Vector2(x, z).distance_to(LAKE) + j * 3.0)))
			for spot in YARDS:
				path = maxf(path, 0.9 * (1.0 - smoothstep(spot.z * 0.7, spot.z, Vector2(x, z).distance_to(Vector2(spot.x, spot.y)) + j * 2.5)))
			path = maxf(path, 1.0 - smoothstep(0.9, 1.9, lane(x, z) + j * 0.7))
			path = maxf(path, 1.0 - smoothstep(1.0, 2.4, trail(x, z) + j))
			path = maxf(path, 0.9 * (1.0 - smoothstep(1.0, 2.6, deep_path(x, z) + j * 1.4)) * smoothstep(GORGE_END + 2.0, GORGE_END - 3.0, z))
			var past := deep(x, z) if z < GORGE_END else INF
			# Trodden around the fire of Raigal, and worn among the ruins.
			if past < 0.0 and z < GULLY:
				path = maxf(path, (0.4 + j * 0.5) * (1.0 - smoothstep(-9.0, -2.0, glade(x, z) + j * 5.0)))
			path = maxf(path, 0.85 * (1.0 - smoothstep(9.0, 13.0, raigal(x, z) + GLADES[0].z + j * 4.0)))
			var plaza := 1.0 - smoothstep(9.5, 12.5, Vector2(x, z + 1).length() + j * 2.0)
			# The way from the wall to the plaza and out to the north is paved too.
			plaza = maxf(plaza, (1.0 - smoothstep(1.5, 2.6, absf(x - path_x(z)) + j)) * smoothstep(-34.0, -28.0, z) * (1.0 - smoothstep(34.0, 39.0, z)))
			var temple := 0.85 * smoothstep(12.0, 6.0, absf(x) + j * 5.0) * smoothstep(-240.0, -247.0, z) * smoothstep(-297.0, -291.0, z)
			var rock := smoothstep(0.65, 1.1, slope + j * 0.3)
			# Under the trees the meadow gives way to fallen leaves.
			var forest := smoothstep(-105.0, -130.0, z) * (1.0 - smoothstep(-225.0, -240.0, z)) + smoothstep(44.0, 52.0, z) * 0.8
			var over := [[2, rock], [4, maxf(plaza, temple)], [1, path]].filter(func(o): return o[1] > 0.12)
			data.set_control_auto(p, false)
			data.set_control_base_id(p, 3 if forest + j * 0.5 > 0.5 or cleft < 7.0 and z < GORGE - 3.0 + j * 4.0 or past < 4.0 + j * 6.0 else 0)
			data.set_control_overlay_id(p, over[0][0] if over else 1)
			data.set_control_blend(p, clampf(over[0][1], 0.0, 1.0) if over else 0.0)
	data.calc_height_range(true)
	data.update_maps(3, true, true)
	print("terrain ", Time.get_ticks_msec() - t0, " ms")
	layout()
	scatter(t)
	for r in data.get_regions_all().values(): r.modified = true
	ResourceSaver.save(assets, "res://terrain/assets.tres")
	data.save_directory("res://terrain")
	var head := "[gd_scene format=3]\n\n"
	for n in used:
		head += "[ext_resource type=\"PackedScene\" path=\"%s\" id=\"%s\"]\n" % [used[n], n]
	head += "[ext_resource type=\"Terrain3DAssets\" path=\"res://terrain/assets.tres\" id=\"assets\"]\n[ext_resource type=\"Texture2D\" path=\"res://assets/sky.hdr\" id=\"sky\"]\n[ext_resource type=\"Shader\" path=\"res://water.gdshader\" id=\"water\"]\n[ext_resource type=\"Script\" path=\"res://lake.gd\" id=\"lake\"]\n[ext_resource type=\"Script\" path=\"res://grading.gd\" id=\"grading\"]\n[ext_resource type=\"PackedScene\" path=\"res://air.tscn\" id=\"air\"]\n[ext_resource type=\"Shader\" path=\"res://motes.gdshader\" id=\"motes\"]\n\n"
	var f := FileAccess.open("res://main.tscn", FileAccess.WRITE)
	f.store_string(head + FileAccess.get_file_as_string("res://tools/world_head.txt") + out)
	f.close()
	print(counts, " total ms ", Time.get_ticks_msec() - t0)
	reach_check()
	quit()

func put(n: String, res: String, x: float, z: float, yaw := 0.0, s := 1.0, sink := 0.0, clear := 3.0, extra := "", above := 0.0) -> void:
	used[res] = "res://%s.tscn" % res if ResourceLoader.exists("res://%s.tscn" % res) else "res://props/%s.tscn" % res
	counts[n] = counts.get(n, 0) + 1
	taken.append(Vector3(x, clear, z))
	var b := Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * s)
	var steep := slope(x, z)
	if n in ["Rock", "Stump"]:
		# They lie on the slope.
		b = Basis(Quaternion(Vector3.UP, Vector3(-steep.x, 1, -steep.y).normalized())) * b
	elif n in ["Oak", "Pine", "Young"]:
		# Trunks are straight: deeper, so that the lower side is not in the air.
		sink += steep.length() * 0.45 * s
	var y: float = data.get_height(Vector3(x, 0, z)) - sink + above
	var v := [b.x.x, b.y.x, b.z.x, b.x.y, b.y.y, b.z.y, b.x.z, b.y.z, b.z.z, x, y, z]
	var name := n if n in ["Player", "NPC", "Hedra", "LightTree", "Boss", "Well", "Tavern", "Forge"] or n.begins_with("Villager") else n + str(counts[n])
	out += "\n[node name=\"%s\" parent=\".\" instance=ExtResource(\"%s\")]\ntransform = Transform3D(%s)\n%s" % [name, res, ", ".join(v.map(func(f): return str(snappedf(f, 0.001)))), extra]

# Like put, but at an exact place instead of on the ground.
func place(n: String, res: String, at: Vector3, yaw := 0.0, extra := "") -> void:
	put(n, res, at.x, at.z, yaw, 1.0, 0.0, 0.0, extra, at.y - data.get_height(Vector3(at.x, 0, at.z)))

# The rooms of the tavern lie below the valley; Game.BED_PLACE depends on this.
func tavern_rooms() -> void:
	place("TavernInside", "tavern_inside", INSIDE)
	place("Fire", "fire", INSIDE + Vector3(5.4, 0.3, -1))
	place("Bed", "bed", INSIDE + Vector3(-7.9, 0, -2.2))
	place("Chest", "chest", INSIDE + Vector3(-8.9, 0, 3.4), 180)
	place("Door", "door", INSIDE + Vector3(1, 0, 3.6), 0, "text = \"Salir a la aldea\"\ntarget = Vector3(14.6, %.2f, -10.6)\nway = Vector3(-0.848, 0, 0.53)\n" % (data.get_height(Vector3(14.6, 0, -10.6)) + 0.1))
	put("Door", "door", 16.1, -11.55, 0, 1, 0, 1.0, "text = \"Entrar en El Rescoldo\"\ntarget = Vector3(%.2f, %.2f, %.2f)\nway = Vector3(0, 0, -1)\n" % [INSIDE.x + 1, INSIDE.y + 0.1, INSIDE.z + 2.6])
	var inside := { "bruna": [-2.6, -2.95, 0], "breixo": [3.6, -1.2, 90], "dora": [-3.4, 0.5, 0] }
	for who in inside:
		place("Villager" + who.capitalize(), "villager", INSIDE + Vector3(inside[who][0], 0, inside[who][1]), inside[who][2], "who = \"%s\"\n" % who)

# Things to find: item, x and z.
func treasure() -> void:
	for t in [["apple", -10.0, 14.2], ["oil", 21.5, 7.5], ["apple", 26.8, 26.5], ["medallion", -13.2, -71.5], ["apple", 4.5, -96], ["amber", 13, -141], ["oil", -15, -160], ["amber", -19, -188], ["apple", 9, -212], ["amber", 15.5, -268], ["letter", -13.5, -286.5]]:
		put("Pickup", "pickup", t[1], t[2], 0, 1, 0, 1.5, "item = \"%s\"\nid = \"%s_%d\"\n" % [t[0], t[0], int(-t[2])])

func free_at(x: float, z: float, r: float) -> bool:
	for t in taken:
		if Vector2(t.x - x, t.z - z).length() < t.y + r: return false
	return true

func layout() -> void:
	put("Player", "player", 0, 14)
	put("NPC", "npc", -5, -6, 35, 1, 0, 6)
	place("Waterfall", "waterfall", Vector3(FALL.x, POOL_LEVEL, FALL.y), rad_to_deg(atan2(AHEAD.x, AHEAD.y)))
	put("LightTree", "light_tree", 0, -289, 0, 1.0, 0, 9)
	put("Oak", "oak2", -11, -18, 40, 1.35, 0.1, 6)
	put("Boss", "boss", 0, -272)
	for e in [[9, -246], [-8, -112], [-22, -128], [6, -158], [22, -170], [20, -205], [-6, -238]]: put("Creature", "enemy", e[0], e[1])
	for h in HOMES:
		house("House", "house_" + h[1], h[2], h[3], h[4])
		put("Home", "home_" + h[0], h[2], h[3], h[4], 1, 0, 0, "", preload("res://tools/props.gd").FLOOR)
	house("Tavern", "tavern", TAVERN[2], TAVERN[3], TAVERN[4])
	for way in lanes:
		for i in way.size() - 1:
			for step in 5:
				var at := way[i].lerp(way[i + 1], step / 5.0)
				taken.append(Vector3(at.x, 1.0, at.y))
	village()
	tavern_rooms()
	treasure()
	put("Well", "well", 8, -6, 20, 1, 0, 3)
	for l in [[-8, 7, 0], [11, 5, 180], [4.5, -22, 180], [-5, -36, 0], [7, 30, 180]]: put("Lamp", "lamp", l[0], l[1], l[2], 1, 0, 1.5)
	# Where the trees keep away from the end of the street, and once stood a wall: without it, all that is sown would change.
	for k in 24: taken.append(Vector3(-69 + k * 6, 3.0, 40))
	# Temple
	var i := 0
	for z in [-248, -256, -264, -272, -280]:
		for side in [-1, 1]:
			var kind: String = ["column", "column_broken", "column", "column", "column_broken", "column", "column", "column_broken", "column", "column"][i]
			put("Column", kind, side * 10.5, z, i * 31, 1.0, 0.0, 2.5); i += 1
	for x in [-17, -11, 11, 17]: put("RuinWall", "ruin_wall", x, -290, 180 if x > 0 else 0, 1.0, 0.0, 3.5)
	for w in [[-20, -284, 90], [-20, -276, 90], [20, -284, 90], [20, -262, 90], [-20, -254, 90]]: put("RuinWall", "ruin_wall", w[0], w[1], w[2], 1.0, 0.6, 3.5)
	for c in [[4, -251, 25], [-15, -266, 70], [14, -242, -30]]: put("Fallen", "column_fallen", c[0], c[1], c[2], 1, 0, 3.5)
	for r in [[5, -225], [-8, -231], [7, -243], [-7, -249], [-13, -262], [6, -262], [13, -274], [-6, -277], [5, -281], [-18, -240], [-5, -294], [7, -291], [-9, -287], [16, -252], [-24, -270], [25, -276], [-14, -222], [17, -231], [2, -298], [-12, -296], [12, -297]]:
		put("Root", "root%d" % (1 + counts.get("Root", 0) % 2), r[0], r[1], rng.randf() * 360, rng.randf_range(0.8, 1.7), 0, 1.0)
	# Forest, groves and rocks inside the valley
	for gz in range(-300, 40, 5):
		for gx in range(-72, 73, 5):
			var x := gx + rng.randf_range(-2.0, 2.0); var z := gz + rng.randf_range(-2.0, 2.0)
			var d := outside(x, z)
			if d > -2.0 or absf(x - path_x(z)) < 5.0: continue
			var lake := Vector2(x, z).distance_to(LAKE)
			if lake < 25.0: continue
			var forest := smoothstep(-105.0, -135.0, z) * (1.0 - smoothstep(-222.0, -236.0, z))
			var chance := maxf(forest * 0.72, 0.55 * smoothstep(-12.0, -3.0, d) * (1.0 if z < -30 else 0.6))
			chance = maxf(chance, 0.4 * smoothstep(0.15, 0.4, n1.get_noise_2d(x * 2.4 + 500, z * 2.4)) * smoothstep(-42.0, -55.0, z))
			if z < -240.0: chance = 0.25 * smoothstep(-10.0, -4.0, d)
			var roll := rng.randf()
			if roll < chance and free_at(x, z, 1.2):
				var pine := rng.randf() < lerpf(0.3, 0.7, smoothstep(-110.0, -200.0, z))
				put("Pine" if pine else "Oak", ("pine%d" if pine else "oak%d") % (1 + rng.randi() % 3), x, z, rng.randf() * 360, rng.randf_range(0.8, 1.2), 0.1, 1.5)
			# Young firs fill the gaps, away from the path and from the camera.
			elif roll < chance + forest * 0.24 and absf(x - path_x(z)) > 6.0 and free_at(x, z, 1.0):
				put("Young", "young%d" % (1 + rng.randi() % 3), x, z, rng.randf() * 360, rng.randf_range(0.45, 1.0), 0.05, 1.0)
			elif roll > 0.965 and Vector2(x, z).length() > 18.0 and free_at(x, z, 2.0):
				put("Rock", "rock%d" % (1 + rng.randi() % 6), x, z, rng.randf() * 360, rng.randf_range(0.6, 1.3), 0.1, 2.0)
			elif roll > 0.955 and z < -60.0 and free_at(x, z, 2.0):
				put("Stump", ["stump", "log"][rng.randi() % 2], x, z, rng.randf() * 360, 1.0, 0.05, 2.0)
	way_out()
	woods()
	animals()
	deep_forest()
	# Three creatures each, in the way of whoever comes back with the light of the tree.
	for z in [-145, -186]: put("Pack", "pack", path_x(z), z, 0, 1, 0, 0)

# The forest between the village and the waterfall. With dice of its own, not to move the rest.
func woods() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 91
	for gz in range(45, 100, 5):
		for gx in range(-60, 61, 5):
			var x := gx + dice.randf_range(-2.0, 2.0)
			var z := gz + dice.randf_range(-2.0, 2.0)
			var roll := dice.randf()
			var pine := dice.randf() < 0.65
			var kind := 1 + dice.randi() % 3
			var turn := dice.randf() * 360.0
			var s := dice.randf_range(0.8, 1.25)
			if absf(x) - half_width(x, z) > -1.0 or beyond(x, z) > -2.5 or trail(x, z) < 3.0 or not in_view(x, z):
				continue
			if roll < 0.62:
				put("Pine" if pine else "Oak", ("pine%d" if pine else "oak%d") % kind, x, z, turn, s, 0.1, 1.5)
			elif roll < 0.85:
				put("Young", "young%d" % kind, x, z, turn, s * 0.7, 0.05, 1.0)
	# Boulders that fell around the pool.
	for k in 16:
		var angle := TAU * k / 16.0 + dice.randf_range(-0.15, 0.15)
		var at := POOL + Vector2.from_angle(angle) * dice.randf_range(7.0, 9.5)
		if beyond(at.x, at.y) < 0.5 and trail(at.x, at.y) > 3.0:
			put("Boulder", "rock%d" % (1 + dice.randi() % 6), at.x, at.y, dice.randf() * 360.0, dice.randf_range(0.7, 1.6), 0.3, 1.0)

# The village of the deep forest: five houses around a fire, what they live on and who lives there.
func raigal_village() -> void:
	var c := GLADES[0]
	for h in RAIGAL:
		house("House", "house_" + h[1], h[2], h[3], h[4])
		put("Home", "home_" + h[0], h[2], h[3], h[4], 1, 0, 0, "", preload("res://tools/props.gd").FLOOR)
	put("FirePit", "props/fire_pit", c.x, c.y, 20, 1, 0, 2)
	put("Fire", "fire", c.x, c.y, 0, 1, 0, 0, "", 0.25)
	put("Hedra", "hedra", c.x + 0.8, c.y - 3.2, 64, 1, 0, 1.0)
	put("Chest", "chest", c.x - 4.6, c.y - 3.4, 50, 1, 0, 1.2)
	for p in [
		["bench", -15.8, -429.4, 62], ["bench", -11.4, -425.2, 210], ["log", -16.6, -425.4, 130],
		["woodpile", -21.2, -411.6, 55], ["woodpile", -33.4, -414.6, 145], ["stump", -20.6, -415.6, 0], ["log", -24.6, -417.4, 40],
		["table", -11.6, -410.6, 190], ["shelf", -11.6, -410.6, 190, 0.81], ["cabinet", -10.9, -407.6, 190], ["bag", -13.2, -409.0, 40], ["barrel", -1.0, -409.6, 0],
		["cauldron", 2.6, -429.6, 20], ["table", 5.0, -430.4, 15], ["crate_carrots", 3.2, -432.2, 100], ["apples", 6.6, -431.6, 0], ["crate", 12.2, -431.6, 20],
		["weapons", -9.4, -446.2, 145], ["dummy", -11.6, -444.2, 160], ["barrel", 4.2, -445.6, 0], ["barrel", 3.5, -444.8, 50], ["bucket", -24.6, -435.6, 0], ["crate", -30.6, -438.0, 15], ["wagon", 3.4, -412.4, 62],
	]:
		put(p[0].to_pascal_case(), "props/" + p[0], p[1], p[2], p[3], 1, 0, 1.2, "", p[4] if p.size() > 4 else 0.0)
	for l in [[5.4, -415.6, 200], [-23.8, -421.4, 90], [-18.0, -441.0, 0], [-1.6, -430.6, 250]]: put("Lamp", "lamp", l[0], l[1], l[2], 1, 0, 1.5)
	var neighbours := {
		"roi": [-20.0, -416.4, -37], "antia": [-11.45, -409.7, 190], "maruxa": [2.3, -430.6, 17], "brais": [-15.6, -446.4, 200], "fiz": [-15.74, -429.37, 62], "noa": [-7, -419, 0],
	}
	for who in neighbours:
		var at: Array = neighbours[who]
		put("Villager" + who.capitalize(), "villager", at[0], at[1], at[2], 1, 0, 1.0, "who = \"%s\"\n" % who)

# The deep forest: old firs, Raigal, the ruins at the end, and what lives there. With dice of its own, not to move the rest.
func deep_forest() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 117
	raigal_village()
	var ruins := GLADES[1]
	for k in 10:
		var angle := TAU * (k + 0.5) / 10.0 + PI / 2
		# Open to the south, where the way comes in.
		put("Column", ["column", "column_broken", "column_broken"][k % 3], ruins.x + cos(angle) * 14.0, ruins.y + sin(angle) * 14.0, k * 37, 1.0, 0.1, 2.5)
	for c in [[5, 4, 30], [-7, -3, 100], [8, -8, -40]]:
		put("Fallen", "column_fallen", ruins.x + c[0], ruins.y + c[1], c[2], 1, 0, 3.5)
	for c in [[-6, -19, 8], [0, -20, 0], [6, -19, -8], [-19, -5, 80], [19, -3, -82]]:
		put("RuinWall", "ruin_wall", ruins.x + c[0], ruins.y + c[1], c[2], 1, 0.4, 3.5)
	for t in [["apple", 24, -391], ["oil", -47, -402], ["amber", 38, -446], ["apple", -44, -462], ["amber", -19, -493], ["oil", 33, -520], ["apple", -30, -548], ["amber", 4, -589]]:
		put("Pickup", "pickup", t[1], t[2], 0, 1, 0, 1.5, "item = \"%s\"\nid = \"%s_%d\"\n" % [t[0], t[0], int(-t[2])])
	for e in [[31, -398], [30, -462], [-2, -474], [34, -508], [12, -586]]: put("Stag", "withered_stag", e[0], e[1])
	# Far enough from the houses.
	for z in [-470, -526, -570]: put("Lair", "pack", deep_x(z), z, 0, 1, 0, 0)
	# The giants, first: the rest grows where they leave room.
	for k in 420:
		var x := dice.randf_range(-76, 76)
		var z := dice.randf_range(DEEP_END, -362.0)
		var kind := 1 + dice.randi() % 2
		var turn := dice.randf() * 360.0
		var s := dice.randf_range(2.3, 3.0)
		if deep(x, z) < -3.0 and deep_path(x, z) > 5.0 and glade(x, z) > 1.5 and free_at(x, z, 8.5):
			put("Pine", "pine%d" % kind, x, z, turn, s, 0.1, 3.5)
	for gz in range(int(DEEP_END) - 2, int(GORGE_END), 6):
		for gx in range(-84, 85, 6):
			var x := gx + dice.randf_range(-2.4, 2.4)
			var z := gz + dice.randf_range(-2.4, 2.4)
			var roll := dice.randf()
			var kind := 1 + dice.randi() % 3
			var turn := dice.randf() * 360.0
			var s := dice.randf_range(0.0, 1.0)
			var way := deep_path(x, z)
			if deep(x, z) > -1.5 or way < 3.2 or glade(x, z) < 0.5:
				continue
			if roll < 0.52 and way > 3.8 and free_at(x, z, 1.4):
				put("Pine", "pine%d" % kind, x, z, turn, 1.0 + 0.7 * s * s, 0.15, 1.8)
			elif roll < 0.58 and free_at(x, z, 1.4):
				put("Oak", "oak%d" % kind, x, z, turn, 1.0 + 0.4 * s, 0.1, 1.8)
			elif roll < 0.76 and way > 5.0 and free_at(x, z, 1.0):
				put("Young", "young%d" % kind, x, z, turn, 0.5 + 0.7 * s, 0.05, 1.0)
			elif roll < 0.83 and free_at(x, z, 2.2):
				put("Rock", "rock%d" % (kind + 3 * (gx & 1)), x, z, turn, 0.8 + 1.3 * s, 0.25, 2.2)
			elif roll < 0.88 and free_at(x, z, 2.2):
				put("Stump", ["stump", "log"][kind % 2], x, z, turn, 1.0 + 0.6 * s, 0.08, 2.2)
	for a in [["stag", 44, -420], ["doe", 40, -424], ["doe", 47, -426], ["stag", -42, -520], ["doe", -38, -525], ["rabbit", 14, -372], ["rabbit", -46, -424], ["rabbit", 20, -545], ["raven", 9, -566], ["raven", -5, -580], ["raven", 0, -574, 16, "aloft = true\n"]]:
		put("Animal", "animal", a[1], a[2], 0, 1, 0, 0, "kind = \"%s\"\n%s" % [a[0], a[4] if a.size() > 4 else ""], a[3] if a.size() > 3 else 0.0)

# Animals: kind, x, z, how far above the ground and what else. The deer stay by the waterfall until the tree is healed.
func animals() -> void:
	var healed := "after = true\n"
	var sky := "aloft = true\n"
	for a in [
		["hen", 28, 14], ["hen", 29.5, 15.5], ["hen", 27, 12.5], ["hen", 25.5, 13.5], ["rooster", 28.5, 17], ["hen", -20, 1], ["hen", -18.5, 2], ["hen", -21, 3],
		["stag", -20, 62], ["doe", -16.5, 57], ["doe", -23, 58], ["stag", -12, -150, 0, healed], ["doe", -9, -146, 0, healed], ["doe", -14, -144, 0, healed], ["doe", 4, -92, 0, healed], ["doe", 8, -95, 0, healed],
		["rabbit", -5, 46], ["rabbit", -12, 57], ["rabbit", 3, -44], ["rabbit", 17, -57], ["rabbit", 15, -88], ["rabbit", 14, 34],
		["raven", 15.5, 25, 1.0], ["raven", 17.2, 25, 1.0], ["raven", 26, 18.5, 1.0], ["raven", 3, -240], ["raven", 5.5, -243], ["raven", -4, -246],
		["raven", 5, 0, 14, sky], ["raven", -15, 60, 12, sky], ["raven", 0, -262, 12, sky], ["raven", 8, -255, 9, sky],
		["butterfly", 6, -46, 1.5], ["butterfly", -7, -44, 1.5], ["butterfly", 18, -61, 1.5], ["butterfly", -13, 15, 1.5], ["butterfly", 9, 27, 1.5], ["butterfly", -6, 48, 1.5], ["butterfly", -17, 69, 1.5],
	]:
		var at := Vector2(a[1], a[2])
		# The nearest place without trees, for the large ones.
		for ring in 60 if a[0] in ["stag", "doe"] else 0:
			var near := at + Vector2.from_angle(ring * 2.4) * ring * 0.15
			if free_at(near.x, near.y, 1.6):
				at = near
				break
		put("Animal", "animal", at.x, at.y, 0, 1, 0, 0, "kind = \"%s\"\n%s" % [a[0], a[4] if a.size() > 4 else ""], a[3] if a.size() > 3 else 0.0)
	for f in [[-19.5, -79], [-20.5, -74], [-20, -84], [-23, -78], [-24, -70], [-24.7, 77], [-22.5, 80]]:
		var level: float = POOL_LEVEL if f[1] > 0 else WATER
		place("Animal", "animal", Vector3(f[0], level - 0.25, f[1]), 0, "kind = \"fish\"\n")

# Whether something tall may grow there without hiding the waterfall from the plaza and the street.
func in_view(x: float, z: float) -> bool:
	var here := Vector2(x, z)
	return here.distance_to(POOL) > 12.0 and [Vector2(0, 0), Vector2(0, 30)].all(func(eye: Vector2) -> bool:
		return here.distance_to(Geometry2D.get_closest_point_to_segment(here, eye, FALL)) > 6.0)

# The gorge behind the tree, closed by the thick roots. With dice of its own, not to move the rest.
func way_out() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	var turn := rad_to_deg(atan2(gorge_x(GATE - 1.0) - gorge_x(GATE + 1.0), -2.0))
	put("ThickRoots", "thick_roots", gorge_x(GATE), GATE, turn + 180.0, 1.0, 0.2)
	for k in 33:
		var z := GORGE - 1.0 - k * 1.35
		if absf(z - GATE) < 2.0: continue
		# Fallen from the walls: where the ground begins to climb.
		var side := 1.0 if k % 2 else -1.0
		var x := gorge_x(z) + side * 2.2
		var ground: float = data.get_height(Vector3(gorge_x(z), 0, z))
		while data.get_height(Vector3(x, 0, z)) < ground + 0.5 and absf(x - gorge_x(z)) < 6.0:
			x += side * 0.1
		var s := dice.randf_range(0.35, 0.9)
		put("Crag", "rock%d" % (1 + dice.randi() % 6), x, z, dice.randf() * 360.0, s, 0.4 * s, 1.0, "", ground - data.get_height(Vector3(x, 0, z)))

func house(n: String, res: String, x: float, z: float, yaw: float) -> void:
	put(n, res, x, z, yaw, 1.0, 0.0, 6.5)
	var at := mark(res, "Smoke", x, z, yaw)
	put("Smoke", "smoke", at.x, at.z, 0, 1, 0, 0, "", at.y)

# Shops, tables, field and neighbours.
func village() -> void:
	put("FirePit", "props/fire_pit", -3.4, -7.4, 20, 1, 0, 2)
	put("Fire", "fire", -3.4, -7.4, 0, 1, 0, 0, "", 0.25)
	put("Embers", "embers", 18.6, 4.5, 0, 1, 0, 0, "", 1.0)
	for c in [
		["forge", 17.5, 4.5, -90], ["anvil", 14.2, 5.4, -60], ["workbench", 15.0, 1.0, 180], ["weapons", 12.6, 8.0, 200], ["bucket", 13.6, 6.5, 0], ["dummy", 11.8, 11.5, 215],
		["stall", -15.6, -2.0, 90], ["cauldron", -14.4, -5.0, 30], ["shelf", -15.55, -2.0, 90], ["cabinet", -16.8, -4.2, 90], ["bag", -15.8, 0.2, 40],
		["stall_cart", -13.0, 9.4, 125], ["apples", -11.0, 11.6, 0], ["crate_apples", -13.9, 11.4, 30], ["crate_carrots", -12.6, 12.6, -20], ["crate", -15.2, 7.6, 15], ["crate", -15.6, 8.7, 48], ["barrel", -14.6, 6.4, 0],
		["table", 11.5, -11.0, 32], ["bench", 10.95, -11.9, 32], ["bench", 12.05, -10.1, 212], ["table", 9.0, -16.5, 80], ["bench", 8.0, -16.7, 80], ["bench", 10.0, -16.3, 260], ["barrel", 16.6, -8.2, 0], ["barrel", 17.2, -7.6, 40], ["barrel", 16.4, -7.3, 90],
		["wagon", 10.2, 19.5, 70], ["bag", 12.4, 17.2, 10], ["bag", 12.7, 17.9, 80], ["bench", -8.0, 4.0, 118], ["log", -9.5, -72.0, 60], ["bucket", -12.2, -73.6, 0], ["crate", -9.8, -74.8, 20],
	]:
		var lift := 0.0
		if c[0] == "shelf":
			lift = 0.9
		put(c[0].to_pascal_case() if c[0] != "forge" else "Forge", "props/" + c[0], c[1], c[2], c[3], 1, 0, 1.2, "", lift)
	put("Smoke", "smoke", 18.6, 4.5, 0, 0.8, 0, 0, "", 4.6)
	put("Chest", "chest", -8.8, -8.9, 50, 1, 0, 1.2)
	for i in 6:
		for side in [[FIELD.position.x + 1 + i * 2, FIELD.position.y, 0], [FIELD.position.x + 1 + i * 2, FIELD.end.y, 0], [FIELD.end.x, FIELD.position.y + 1 + i * 2, 90], [FIELD.position.x, FIELD.position.y + 1 + i * 2, 90]]:
			# The gate of the field.
			if not (side[2] == 90 and side[0] == FIELD.position.x and i == 2):
				put("Fence", "props/fence", side[0], side[1], side[2], 1, 0, 0.6)
	var neighbours := {
		"tobar": [13.3, 4.5, 118], "nerea": [-13.6, -3.6, 80], "iria": [-11.6, 8.6, 125], "elio": [18.5, 17.0, 160], "aldara": [-7.95, 4.05, 118],
		"bren": [2.9, -20.5, 180], "lia": [6.0, 9.0, 0], "mateo": [-11.0, -75.0, -100], "vecino": [10.95, -11.95, 32], "vecina": [12.1, -10.05, 212], "moza": [5.4, -4.2, 0],
	}
	for who in neighbours:
		var at: Array = neighbours[who]
		put("Villager" + who.capitalize(), "villager", at[0], at[1], at[2], 1, 0, 1.0, "who = \"%s\"\n" % who)

func scatter(t: Node3D) -> void:
	var lists := range(12).map(func(_i): return [])
	for k in 340000:
		var x := rng.randf_range(-75, 75)
		var z := rng.randf_range(-305, 46)
		var j := n2.get_noise_2d(x * 1.3, z * 1.3)
		var forest := smoothstep(-105.0, -130.0, z) * (1.0 - smoothstep(-225.0, -240.0, z))
		if not grows(x, z, j) or j < -0.35 - 0.15 * (1.0 - forest) or rng.randf() < forest * 0.6:
			continue
		# In the sun of the meadow it grows taller, in waves.
		add_to(lists[0], x, z, rng.randf_range(0.32, 0.72) * (1.0 + j * 0.5) * (1.0 + (0.3 + maxf(j, 0.0)) * (1.0 - forest)))
	for k in 5200:
		add_to(lists[1], rng.randf_range(FIELD.position.x + 0.5, FIELD.end.x - 0.5), snappedf(rng.randf_range(FIELD.position.y + 0.5, FIELD.end.y - 0.5), 0.55) + rng.randf_range(-0.08, 0.08), rng.randf_range(0.85, 1.2))
	for k in 14000:
		var x := rng.randf_range(-70, 70)
		var z := rng.randf_range(-240, -100)
		if outside(x, z) < -1.0 and absf(x - path_x(z)) > 3.0 and n2.get_noise_2d(x * 1.1 + 70, z * 1.1) > rng.randf_range(-0.25, 0.15):
			add_to(lists[2], x, z, rng.randf_range(0.7, 1.4))
	# Under the trees: nettles in patches, carpets of celandine where some light falls, and fallen branches.
	for k in 20000:
		var x := rng.randf_range(-72, 72)
		var z := rng.randf_range(-238, -98)
		if outside(x, z) > -0.5 or absf(x - path_x(z)) < 2.8 or Vector2(x, z).distance_to(LAKE) < 24.0:
			continue
		var j := n2.get_noise_2d(x * 0.9 - 90, z * 0.9)
		if j > 0.2:
			add_to(lists[6], x, z, rng.randf_range(0.7, 1.3))
		elif j < -0.12:
			add_to(lists[7], x, z, rng.randf_range(0.7, 1.4))
		elif k % 9 == 0:
			add_to(lists[8], x, z, rng.randf_range(0.7, 1.5))
	# In the meadow, patches of flowers and a few thickets, away from the ways and the doors.
	for k in 16000:
		var x := rng.randf_range(-72, 72)
		var z := rng.randf_range(-105, 44)
		var j := n2.get_noise_2d(x * 1.6 + 500, z * 1.6)
		if j > 0.22 and grows(x, z, 0.0):
			add_to(lists[7], x, z, rng.randf_range(0.6, 1.1))
		elif j < -0.3 and k % 5 == 0 and grows(x, z, 0.0, 2.2) and home(x, z) > 7.0:
			add_to(lists[9 if k % 3 else 10], x, z, rng.randf_range(0.6, 1.1))
	# Bushes and saplings: in thickets inside the forest, and here and there along the foot of the rocks.
	for k in 9000:
		var x := rng.randf_range(-72, 72)
		var z := rng.randf_range(-238, -30)
		var d := outside(x, z)
		var forest := smoothstep(-102.0, -120.0, z) * (1.0 - smoothstep(-225.0, -238.0, z))
		var thicket := smoothstep(-0.2, 0.35, n2.get_noise_2d(x * 0.8 + 300, z * 0.8))
		if d > 0.0 or absf(x - path_x(z)) < 4.2 or Vector2(x, z).distance_to(LAKE) < 25.0 or rng.randf() > maxf(forest * thicket, 0.35 * smoothstep(-9.0, -2.0, d)):
			continue
		add_to(lists[9 if k % 4 else 10], x, z, rng.randf_range(0.7, 1.35))
	for k in 9000:
		var x := rng.randf_range(-190, 190)
		var z := rng.randf_range(-440, 60)
		var d := outside(x, z)
		if d < 7.0 or d > 110.0 or rng.randf() < d / 130.0:
			continue
		var p := Vector3(x, 0, z)
		var slope := absf(before(p + Vector3.RIGHT) - before(p)) + absf(before(p + Vector3.BACK) - before(p))
		if slope > 1.1:
			continue
		# Trees stay straight, and deeper the steeper it is.
		var kind: int = 3 + [0, 0, 1, 1, 2][rng.randi() % 5]
		var size := rng.randf_range(0.8, 1.4)
		var turn := rng.randf() * TAU
		if gorge(x, z) < 8.5 or z > 41.0 or z < GORGE_END + 5.0:
			continue
		lists[kind].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, data.get_height(p) - slope * 0.45 * size, z)))
	# Stones washed up along the shore, and loose ones on the paths and among the ruins. With dice of their own, not to move the rest.
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	for k in 150000:
		var x := dice.randf_range(-62, 40)
		var z := dice.randf_range(-298, 36)
		var ground: float = data.get_height(Vector3(x, 0, z))
		var chance := 0.1 * (1.0 - smoothstep(1.2, 3.4, absf(absf(x - path_x(z)) - 2.2))) * float(z < -36.0)
		if z < -238.0:
			chance *= 0.4
		if Vector2(x, z).distance_to(LAKE) < 30.0:
			chance = maxf(chance, 1.0 - smoothstep(0.15, 0.6, absf(ground + 0.65)))
		if dice.randf() < chance:
			var s := dice.randf_range(0.5, 1.3)
			lists[11].append(rooted(x, z, dice.randf() * TAU, s))
	# In the gorge: ferns, nettles and loose stones by the walls, and a little grass where the light still falls.
	dice.seed = 57
	for k in 2600:
		var z := dice.randf_range(GORGE_END, GORGE)
		var x := gorge_x(z) + dice.randf_range(-5.0, 5.0)
		var away := gorge(x, z)
		var id: int = [2, 2, 0, 0, 0, 11, 11, 6][k % 8]
		var spin := dice.randf() * TAU
		var s := dice.randf_range(0.6, 1.2)
		if away < (0.4 if id == 11 else 1.5) or away > 4.0 or absf(z - GATE) < 1.5 or dice.randf() > away / 3.4 or slope(x, z).length() > 0.7:
			continue
		lists[id].append(rooted(x, z, spin, s * (0.5 if id == 0 else 1.0)))
	# The forest and the mountain behind the village.
	dice.seed = 73
	for k in 9000:
		var x := dice.randf_range(-170, 170)
		var z := dice.randf_range(42, 235)
		var past := maxf(absf(x) - half_width(x, z), beyond(x, z))
		var kind: int = 3 + [0, 0, 1, 1, 2][k % 5]
		var size := dice.randf_range(0.8, 1.4)
		var turn := dice.randf() * TAU
		var steep := slope(x, z)
		if past < 5.0 or dice.randf() < past / 150.0 or absf(steep.x) + absf(steep.y) > 1.15 or Vector2(x, z).distance_to(FALL) < 9.0 or data.get_height(Vector3(x, 0, z)) > dice.randf_range(66.0, 84.0):
			continue
		lists[kind].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, data.get_height(Vector3(x, 0, z)) - (absf(steep.x) + absf(steep.y)) * 0.45 * size, z)))
	for k in 16000:
		var x := dice.randf_range(-60, 60)
		var z := dice.randf_range(41.5, 98)
		var id: int = [0, 0, 0, 0, 2, 2, 6, 9, 10][k % 9]
		var s := dice.randf_range(0.7, 1.4)
		var turn := dice.randf() * TAU
		if maxf(absf(x) - half_width(x, z), beyond(x, z)) > 0.0 or slope(x, z).length() > 0.9 or Vector2(x, z).distance_to(POOL) < 9.0 or trail(x, z) < 1.9 or id >= 9 and (k % 27 > 9 or not in_view(x, z)):
			continue
		lists[id].append(rooted(x, z, turn, s * (0.6 if id == 0 else 1.0)))
	deep_floor(lists)
	for id in lists.size():
		var typed: Array[Transform3D] = []
		typed.assign(lists[id])
		t.instancer.add_transforms(id, typed)
		counts["inst%d" % id] = typed.size()

# The height without the gorge, the deep forest nor the mountain of the south: what grows on the slopes was sown before them.
func before(p: Vector3) -> float:
	if gorge(p.x, p.z) > 12.0 and p.z < 40.0 and p.z > GORGE_END + 5.0:
		return data.get_height(p)
	var x := floorf(p.x)
	var z := floorf(p.z)
	return lerpf(lerpf(uncut(x, z), uncut(x + 1, z), p.x - x), lerpf(uncut(x, z + 1), uncut(x + 1, z + 1), p.x - x), p.z - z)

# What covers the floor of the deep forest, and the firs of its mountains. With dice of its own, not to move the rest.
func deep_floor(lists: Array) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 131
	for k in 90000:
		var x := dice.randf_range(-82, 82)
		var z := dice.randf_range(DEEP_END - 8.0, GORGE_END)
		var s := dice.randf_range(0.7, 1.45)
		var turn := dice.randf() * TAU
		var luck := dice.randf()
		var j := n2.get_noise_2d(x * 0.9 + 40, z * 0.9)
		var way := deep_path(x, z)
		var open := glade(x, z)
		if deep(x, z) > -0.3 or way < 1.8 + j or open < -7.0 + j * 5.0 and z < GULLY and j < -0.1 or raigal(x, z) + GLADES[0].z < 11.0 + j * 4.0 or lane(x, z) < 1.35 + j * 0.5 or indoors(x, z) or slope(x, z).length() > 1.0:
			continue
		# Seas of fern, nettles in the hollows, grass where some light comes in, and dead branches everywhere.
		var id := -1
		if open < 5.0 or way < 3.6:
			id = [0, 0, 0, 0, 7, 11][k % 6] if open < -2.0 else [0, 0, 0, 2, 7, 11][k % 6]
		elif j > luck * 0.5 - 0.2:
			id = [2, 2, 2, 2, 8, 10][k % 6] if k % 2 else -1
		elif j < -0.25:
			id = [6, 6, 7][k % 3] if k % 3 else 9
		elif k % 5 == 0:
			id = [8, 2, 0, 11][k / 5 % 4]
		if id in [9, 10] and (way < 4.2 or open < 2.0 or k % 4):
			continue
		if id >= 0:
			lists[id].append(rooted(x, z, turn, s * (0.6 if id == 0 else 1.0)))
	for k in 15000:
		var x := dice.randf_range(-200, 200)
		var z := dice.randf_range(-745, GORGE_END + 5.0)
		var size := dice.randf_range(0.9, 1.7)
		var turn := dice.randf() * TAU
		var luck := dice.randf()
		var d := deep(x, z) if z < GORGE_END - 6.0 else maxf(gorge(x, z), 6.0)
		var steep := slope(x, z)
		var rise := absf(steep.x) + absf(steep.y)
		if d < 5.0 or gorge(x, z) < 9.0 or luck < d / 170.0 or rise > 1.15:
			continue
		lists[3 + k % 2].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, data.get_height(Vector3(x, 0, z)) - rise * 0.45 * size, z)))

# Whether the ground is free there: not the path, the plaza, the lake, a yard, the field, a lane, a house nor the temple. "room" keeps wide plants further.
func grows(x: float, z: float, j: float, room := 0.0) -> bool:
	var at := Vector2(x, z)
	if outside(x, z) > 1.0 - room or absf(x - path_x(z)) < 2.6 + j + room or Vector2(x, z + 1).length() < 11.5 + j + room or at.distance_to(LAKE) < 22.5 + j * 2.0 + room:
		return false
	if YARDS.any(func(yard): return at.distance_to(Vector2(yard.x, yard.y)) < yard.z * 0.85 + j * 2.0 + room) or FIELD.grow(room).has_point(at):
		return false
	if z > -40.0 and (lane(x, z) < 1.35 + j * 0.5 + room or home(x, z) < 6.0 and indoors(x, z)):
		return false
	return absf(x) >= 9.0 or z >= -243.0


func indoors(x: float, z: float) -> bool:
	return (HOMES + RAIGAL).any(func(h: Array) -> bool:
		var at := Vector2(x - h[2], z - h[3]).rotated(deg_to_rad(h[4]))
		return absf(at.x) < (4.3 if h[1].begins_with("low") else 3.3) and absf(at.y) < 3.3)
func add_to(list: Array, x: float, z: float, s: float) -> void:
	list.append(rooted(x, z, rng.randf() * TAU, s))

# Metres that the ground rises for each one to the east and to the south.
func slope(x: float, z: float) -> Vector2:
	return Vector2(data.get_height(Vector3(x + 0.5, 0, z)) - data.get_height(Vector3(x - 0.5, 0, z)), data.get_height(Vector3(x, 0, z + 0.5)) - data.get_height(Vector3(x, 0, z - 0.5)))

# A plant whose foot follows the slope while it still grows upwards.
func rooted(x: float, z: float, turn: float, s: float) -> Transform3D:
	var steep := slope(x, z)
	var lean := Basis(Vector3(1, steep.x, 0), Vector3.UP, Vector3(0, steep.y, 1))
	var ground: float = data.get_height(Vector3(x, 0, z))
	# Where the slope breaks, as deep as it takes for no side to be in the air.
	var gap := 0.0
	for side: Vector2 in [Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
		side *= s
		gap = maxf(gap, ground + side.dot(steep) - data.get_height(Vector3(x + side.x, 0, z + side.y)))
	return Transform3D(lean * Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), Vector3(x, ground - minf(gap, 0.6), z))

# Flood fill over walkable slopes: the valley must be sealed.
func reach_check() -> void:
	var seen := { Vector2i(0, 14): true }
	var queue := [Vector2i(0, 14)]
	var bad := 0
	var lo := Vector2i.ZERO; var hi := Vector2i.ZERO
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		lo = lo.min(c); hi = hi.max(c)
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dir
			if seen.has(n) or n.y > 200 or absi(n.x) > 180 or n.y < -700: continue
			if height(n.x, n.y) - height(c.x, c.y) > 1.0: continue
			seen[n] = true; queue.append(n)
	print("reachable ", seen.size(), " from ", lo, " to ", hi)
