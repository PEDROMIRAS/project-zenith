# Animals of the valley, from the models Čestmír Dammer made for Kelgar and the raven of OpenGameArt (CC0), to models/animals/*.glb.
# blender -b --disable-autoexec --python tools/animals.py -- FOLDER_OF_PACKS [animal ...]
import bpy, os, sys
import numpy as np
from mathutils import Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[sys.argv.index("--") + 1:]
PACKS = args[0]

# File, metres per unit, turn to look at -Y, and its movements: name -> action. Those that end in -loop repeat in Godot.
ANIMALS = {
	"stag": ("stag/deer1.blend", 0.27, 0, {"stand-loop": "Idle.000", "look-loop": "LookAround.000", "eat-loop": "Eat.001", "run-loop": "Run", "die": "Die.000"}),
	"doe": ("doe/doe.blend", 0.24, 0, {"stand-loop": "Idle.000", "look-loop": "LookAround.000", "eat-loop": "Eat.001", "run-loop": "Run"}),
	"rabbit": ("rabbit/rabbit.blend", 0.026, 0, {"stand-loop": "Sitting.000", "look-loop": "Guarding", "run-loop": "Running"}),
	"hen": ("hen/chickenV2.blend", 0.035, 0, {"stand-loop": "Idle1", "eat-loop": "Eating", "walk-loop": "Walk"}),
	"rooster": ("rooster/rooster.blend", 0.045, 0, {"stand-loop": "Idle1", "eat-loop": "Pecking.001", "walk-loop": "Walking"}),
	"raven": ("raven/raven_0.blend", 0.27, 180, {"stand-loop": "stand", "run-loop": "fly"}),
	"fish": ("fish/scardinius.blend", 0.036, 0, {"run-loop": "swim"}),
	"butterfly": ("butterfly/butterfly.blend", 0.011, 0, {"run-loop": "Flying"}),
}
# How much colour is left in the pictures, and what it is multiplied by: the deer came too red and the raven blue.
TONES = {"stag": (0.62, (0.92, 0.86, 0.78)), "doe": (0.55, (0.98, 0.88, 0.74)), "raven": (0.25, (0.42, 0.42, 0.46))}
# What each material is painted with: colour, relief.
SKINS = {
	"stag": {"Head": ("head", "deer-head-normal.png"), "Body": ("body", "deer-body-normal.png"), "Antlers": ("deer-antlers.png", "deer-antlers-normal.png")},
	"doe": {"body": ("doe-body", None), "head": ("doe-head", None)},
	"rabbit": {"Fur": ("Fur-skin", None), "Fur.001": ("rabbot-skinn", "rabbit-NORM")},
	"hen": {"*": ("UV-Texture.png", None)},
	"rooster": {"*": ("UV", None)},
	"raven": {"*": ("raven", None)},
	"fish": {"*": ("Fish", None)},
	"butterfly": {"*": ("butterfly-skin", None)},
}
CUTOUT = ("Fur", "Fish-PL", "Butterfly", "raven_mat")


def tone(image, left, tint):
	pixels = np.empty(len(image.pixels), np.float32)
	image.pixels.foreach_get(pixels)
	rows = pixels.reshape(-1, 4)
	grey = rows[:, :3] @ np.array([0.3, 0.59, 0.11], np.float32)
	rows[:, :3] = (grey[:, None] + (rows[:, :3] - grey[:, None]) * left) * np.array(tint, np.float32)
	image.pixels.foreach_set(pixels)
	image.update()
	image.pack()


def paint(material, colour, relief, cut):
	material.use_nodes = True
	tree = material.node_tree
	tree.nodes.clear()
	out = tree.nodes.new("ShaderNodeOutputMaterial")
	skin = tree.nodes.new("ShaderNodeBsdfPrincipled")
	tree.links.new(skin.outputs[0], out.inputs[0])
	skin.inputs["Roughness"].default_value = 0.85
	if colour is None:
		skin.inputs["Base Color"].default_value = (0.01, 0.007, 0.005, 1)
		skin.inputs["Roughness"].default_value = 0.12
		return
	picture = tree.nodes.new("ShaderNodeTexImage")
	picture.image = bpy.data.images[colour]
	tree.links.new(picture.outputs[0], skin.inputs["Base Color"])
	if cut:
		tree.links.new(picture.outputs[1], skin.inputs["Alpha"])
		material.use_backface_culling = False
	else:
		material.use_backface_culling = True
	if relief:
		bump = tree.nodes.new("ShaderNodeTexImage")
		bump.image = bpy.data.images[relief]
		bump.image.colorspace_settings.name = "Non-Color"
		normal = tree.nodes.new("ShaderNodeNormalMap")
		tree.links.new(bump.outputs[0], normal.inputs[1])
		tree.links.new(normal.outputs[0], skin.inputs["Normal"])


def export(name):
	file, size, turn, moves = ANIMALS[name]
	bpy.ops.wm.open_mainfile(filepath=os.path.join(PACKS, file), use_scripts=False)
	rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	meshes = [o for o in bpy.data.objects if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers)]
	# Some were saved in the middle of an edit, or in a hidden layer.
	for o in meshes + [rig]:
		if o.name not in bpy.context.scene.collection.objects:
			bpy.context.scene.collection.objects.link(o)
	bpy.context.view_layer.objects.active = rig
	if bpy.context.mode != "OBJECT":
		bpy.ops.object.mode_set(mode="OBJECT")
	for o in list(bpy.data.objects):
		if o != rig and o not in meshes:
			bpy.data.objects.remove(o)
	for o in meshes:
		o.hide_viewport = o.hide_render = False
		o.hide_set(False)
		for face in o.data.polygons:
			face.use_smooth = True
		for material in o.data.materials:
			if material:
				skin = SKINS[name].get(material.name, SKINS[name].get("*", (None, None)))
				if "Eye" in o.name or "Eye" in material.name:
					skin = (None, None) if name in ("stag", "doe") else skin
				paint(material, *skin, material.name in CUTOUT)
	rig.hide_set(False)
	if name in TONES:
		for colour in {skin[0] for skin in SKINS[name].values()} - {"deer-antlers.png"}:
			tone(bpy.data.images[colour], *TONES[name])
	rig.matrix_world = Matrix.Rotation(turn * 3.14159265 / 180, 4, "Z") @ Matrix.Scale(size, 4) @ rig.matrix_world
	data = rig.animation_data or rig.animation_data_create()
	data.action = None
	for track in list(data.nla_tracks):
		data.nla_tracks.remove(track)
	for move, action in moves.items():
		action = bpy.data.actions[action]
		track = data.nla_tracks.new()
		track.name = move
		start, end = action.frame_range
		strip = track.strips.new(move, 0, action)
		if action.slots:
			strip.action_slot = action.slots[0]
		strip.action_frame_start = start
		strip.action_frame_end = max(end, start + 1)
	for o in meshes + [rig]:
		o.select_set(True)
	target = os.path.join(ROOT, "models", "animals", name + ".glb")
	os.makedirs(os.path.dirname(target), exist_ok=True)
	bpy.ops.export_scene.gltf(filepath=target, export_format="GLB", use_selection=True, export_apply=False, export_animation_mode="NLA_TRACKS",
		export_image_format="JPEG" if name in ("stag", "doe", "hen", "rooster") else "AUTO", export_def_bones=False, export_optimize_animation_size=True)
	print("ANIMAL", name, os.path.getsize(target) // 1024, "KB")


for name in args[1:] or ANIMALS:
	export(name)
