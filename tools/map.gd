extends "res://tools/world.gd"
# Photographs the valley from above for minimap.gd. It needs a screen; run after world.gd.
# godot --path . --script tools/map.gd
const TILE := 105
# Pixels per metre.
const SCALE := 4
# The same as LAND in minimap.gd: x and z of the corner, and size, in metres.
const LAND := Rect2i(-105, -645, 210, 840)

func _initialize() -> void:
	await process_frame
	root.get_node("UI").hide()
	root.size = Vector2i.ONE * TILE * SCALE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	change_scene_to_file("res://main.tscn")
	await scene_changed
	current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	var environment: Environment = current_scene.get_node("WorldEnvironment").environment
	environment.fog_enabled = false
	environment.volumetric_fog_enabled = false
	environment.glow_enabled = false
	# As it is once healed: the withered land is drawn by the minimap. People and creatures move.
	current_scene.get_node("LightTree/Withering").hide()
	for being in get_nodes_in_group("talkers") + get_nodes_in_group("enemies") + get_nodes_in_group("player"):
		being.hide()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = TILE
	camera.far = 200.0
	camera.rotation_degrees.x = -90
	camera.make_current()
	var terrain: Node3D = current_scene.find_children("*", "Terrain3D")[0]
	terrain.set_camera(camera)
	for i in terrain.assets.get_mesh_count():
		var asset: Resource = terrain.assets.get_mesh_asset(i)
		asset.lod0_range = 400.0
	# From this height the trees would not be drawn, or only as cards.
	for plant: GeometryInstance3D in current_scene.find_children("*", "GeometryInstance3D", true, false):
		plant.visible = plant.visible and plant.visibility_range_begin == 0.0
		plant.visibility_range_end = 0.0
	var map := Image.create(LAND.size.x * SCALE, LAND.size.y * SCALE, false, Image.FORMAT_RGB8)
	for x in LAND.size.x / TILE:
		for z in LAND.size.y / TILE:
			# The mountain of the south is higher than the rest.
			var high := 190.0 if z == LAND.size.y / TILE - 1 else 95.0
			camera.far = high + 105.0
			current_scene.get_node("Sun").directional_shadow_max_distance = high
			camera.position = Vector3(LAND.position.x + (x + 0.5) * TILE, high, LAND.position.y + (z + 0.5) * TILE)
			for i in 40:
				await process_frame
			await RenderingServer.frame_post_draw
			var photo := root.get_texture().get_image()
			photo.convert(Image.FORMAT_RGB8)
			map.blit_rect(photo, Rect2i(Vector2i.ZERO, photo.get_size()), Vector2i(x, z) * TILE * SCALE)
	_path(map)
	map.save_webp("res://terrain/map.webp", true, 0.85)
	print("map ", map.get_size())
	quit()

# The treetops hide the path: it is drawn again over them.
func _path(map: Image) -> void:
	for y in map.get_height():
		var z := LAND.position.y + (y + 0.5) / SCALE
		if z < GLADES[1].y or z > -355.0 and z < -245.0 or z > -35.0 and z < 34.0 or z > 75.0:
			continue
		for x in map.get_width():
			var at := LAND.position.x + (x + 0.5) / SCALE
			var side := trail(at, z) if z > 0.0 else deep_path(at, z) if z < -300.0 else absf(at - path_x(z))
			map.set_pixel(x, y, map.get_pixel(x, y).lerp(Color("c9ab7c"), 0.8 * (1.0 - smoothstep(1.0, 1.8, side))))
