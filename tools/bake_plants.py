# Turns scans of Poly Haven (CC0) into light models: photographs of plants with a transparent background,
# real trunks with those photographs where the leaves were, and simplified rocks.
# blender -b -P tools/bake_plants.py -- <folder of the models> <output folder> <grass|fir|leaf|island|rocks>
import bpy, sys, math, random
import numpy as np
from mathutils import Vector, Matrix
folder, out, job = sys.argv[-3:]
random.seed(4)

# clear: the black background of the photographs is cut out, for those that came without transparency.
def load(name, clear=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath="%s/%s/%s.gltf" % (folder, name, name))
    bpy.context.view_layer.update()
    for mat in bpy.data.materials:
        nt = mat.node_tree
        tex = [n for n in nt.nodes if n.type == "TEX_IMAGE" and "diff" in n.image.name] if nt else []
        if tex:
            e = nt.nodes.new("ShaderNodeEmission")
            nt.links.new(tex[0].outputs[0], e.inputs[0])
            end = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
            nt.links.new(e.outputs[0], end.inputs[0])
            if clear:
                mix, hole, over = (nt.nodes.new("ShaderNode" + kind) for kind in ["MixShader", "BsdfTransparent", "Math"])
                over.operation = "GREATER_THAN"; over.inputs[1].default_value = 0.03
                nt.links.new(tex[0].outputs[0], over.inputs[0]); nt.links.new(over.outputs[0], mix.inputs[0])
                nt.links.new(hole.outputs[0], mix.inputs[1]); nt.links.new(e.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], end.inputs[0])
                mat.surface_render_method = "DITHERED"
    return [o for o in bpy.data.objects if o.type == "MESH"]

def points(o):
    a = np.empty(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", a)
    m = np.array(o.matrix_world)
    return a.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]

# Keeps the faces whose centre passes the test and returns the kept part as a new object.
def cut(o, test):
    p = points(o); mesh = o.data
    loops = np.empty(len(mesh.loops), np.int32); mesh.loops.foreach_get("vertex_index", loops)
    start = np.empty(len(mesh.polygons), np.int32); mesh.polygons.foreach_get("loop_start", start)
    mats = np.empty(len(mesh.polygons), np.int32); mesh.polygons.foreach_get("material_index", mats)
    uv = np.empty(len(mesh.loops) * 2, np.float32); mesh.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
    tri = np.stack([start, start + 1, start + 2], 1)
    keep = test(p[loops[tri]].mean(1)); tri = tri[keep]
    new = bpy.data.meshes.new("cut")
    new.vertices.add(len(tri) * 3); new.vertices.foreach_set("co", p[loops[tri]].reshape(-1))
    new.loops.add(len(tri) * 3); new.loops.foreach_set("vertex_index", np.arange(len(tri) * 3, dtype=np.int32))
    new.polygons.add(len(tri)); new.polygons.foreach_set("loop_start", np.arange(0, len(tri) * 3, 3, dtype=np.int32))
    layer = new.uv_layers.new(); layer.data.foreach_set("uv", uv[tri].reshape(-1))
    for m in mesh.materials: new.materials.append(m)
    new.polygons.foreach_set("material_index", mats[keep]); new.update()
    piece = bpy.data.objects.new("cut", new); bpy.context.collection.objects.link(piece)
    o.hide_render = True
    print("BK cut", len(tri)); return piece

# look: direction from the camera to the subject; up: what ends at the top of the picture.
def shoot(name, center, width, height, look, up, pixels):
    s = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); bpy.context.collection.objects.link(cam); s.camera = cam
    look = Vector(look).normalized(); up = Vector(up).normalized(); side = look.cross(up).normalized(); up = side.cross(look)
    cam.matrix_world = Matrix.Translation(Vector(center) - look * 30) @ Matrix((side, up, -look)).transposed().to_4x4()
    cam.data.type = "ORTHO"; cam.data.ortho_scale = max(width, height); cam.data.clip_end = 100
    s.render.resolution_x, s.render.resolution_y = pixels
    s.render.film_transparent = True; s.view_settings.view_transform = "Standard"; s.render.engine = "BLENDER_EEVEE"
    s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"
    s.render.filepath = "%s/%s.png" % (out, name); bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(s.render.filepath); px = np.array(im.pixels[:], np.float32).reshape(-1, 4); solid = px[:, 3] > 0.5
    # The empty part takes the average colour, or the edges would turn black from afar.
    px[~solid, :3] = px[solid, :3].mean(0); im.pixels = px.reshape(-1); im.save()
    print("BK", name, "covered %.2f" % solid.mean())
    bpy.data.objects.remove(cam)

def decimate(o, faces):
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1.0, faces / max(1, len(o.data.polygons))); bpy.ops.object.modifier_apply(modifier="d")

def weld(o):
    import bmesh
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.0005)
    b.to_mesh(o.data); b.free()

def export(name, obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.hide_render = False; o.select_set(True)
    bpy.ops.export_scene.gltf(filepath="%s/%s.glb" % (out, name), use_selection=True, export_image_format="NONE", export_yup=True, export_animations=False)
    print("BK model", name, sum(len(o.data.polygons) for o in obs))

if job == "grass":
    obs = load("grass_medium_01", True)
    tufts = [o for o in obs if any(k in o.name for k in ("tall", "mid", "large"))]
    for o in obs: o.hide_render = True
    for k in range(34):
        t = random.choice(tufts); c = t.copy(); c.hide_render = False; bpy.context.collection.objects.link(c)
        p = points(t); mid = (p.min(0) + p.max(0)) / 2; size = random.uniform(1.0, 1.9) if "tall" in t.name else random.uniform(0.9, 1.5)
        c.matrix_world = Matrix.Translation((random.uniform(-0.42, 0.42), random.uniform(-0.1, 0.1), -0.01)) @ Matrix.Rotation(random.uniform(0, 6.28), 4, "Z") @ Matrix.Scale(size, 4) @ Matrix.Translation((-mid[0], -mid[1], 0)) @ t.matrix_world
    shoot("grass", (0, 0, 0.25), 1.0, 0.5, (0, 1, -0.05), (0, 0, 1), (1024, 512))
elif job == "fir":
    obs = load("fir_sapling_medium"); a = next(o for o in obs if "_a_" in o.name)
    for o in obs: o.hide_render = o != a
    shoot("fir_far", (0, 0, 4.35), 5.2, 8.9, (0, 1, 0), (0, 0, 1), (600, 1024))
    p = points(a)
    # The longest branch of a slice, seen from above with its base at the left edge.
    best = None
    for low in np.arange(1.4, 4.0, 0.2):
        slab = p[(p[:, 2] > low) & (p[:, 2] < low + 0.5)]; reach = np.hypot(slab[:, 0], slab[:, 1]); tip = slab[reach.argmax()]
        way = tip[:2] / reach.max(); along = slab[:, :2] @ way; across = np.abs(slab[:, 0] * way[1] - slab[:, 1] * way[0])
        score = ((along > 0.4) & (across < 0.35)).sum() * reach.max()
        if best is None or score > best[0]: best = (score, low, way, reach.max())
    _, low, way, length = best; print("BK branch", low, way, length)
    piece = cut(a, lambda q: (q[:, 2] > low - 0.25) & (q[:, 2] < low + 0.6) & (q[:, :2] @ way > 0.12) & (np.abs(q[:, 0] * way[1] - q[:, 1] * way[0]) < 0.12 + 0.5 * np.clip(q[:, :2] @ way / length, 0, 1)))
    left = Vector((-way[1], way[0], 0))
    shoot("fir_branch", (way[0] * length / 2, way[1] * length / 2, low), length, length / 2, (0, 0, -1), left, (1024, 512))
elif job == "rocks":
    for name, faces in [("rock_moss_set_01", 1800), ("tree_stump_01", 2600), ("dead_tree_trunk_02", 3600), ("stone_fire_pit", 4000), ("wooden_lantern_01", 9000), ("fern_02", 9000)]:
        for o in load(name):
            decimate(o, faces); p = points(o); mid = (p.min(0) + p.max(0)) / 2
            if name != "wooden_lantern_01": o.matrix_world = Matrix.Translation((-mid[0], -mid[1], 0)) @ o.matrix_world
        obs = [o for o in bpy.data.objects if o.type == "MESH"]
        if name in ("wooden_lantern_01", "stone_fire_pit"): export(name, obs)
        else:
            for o in obs: export(o.name.replace("rock_moss_set_01_", ""), [o])
else:
    name = {"leaf": "tree_small_02", "island": "island_tree_02"}[job]
    o = load(name)[0]; p = points(o); lo, hi = p.min(0), p.max(0); mid = (lo + hi) / 2
    size = max(hi[0] - lo[0], hi[2] - lo[2]) * 1.02
    shoot(job + "_far", (mid[0], mid[1], (lo[2] + hi[2]) / 2), size, size, (0, 1, 0), (0, 0, 1), (1024, 1024))
    mesh = o.data; mats = np.empty(len(mesh.polygons), np.int32); mesh.polygons.foreach_get("material_index", mats)
    middles = np.empty(len(mesh.polygons) * 3, np.float32); mesh.polygons.foreach_get("center", middles); w = np.array(o.matrix_world)
    middles = middles.reshape(-1, 3) @ w[:3, :3].T + w[:3, 3]
    leaf = next(i for i, m in enumerate(mesh.materials) if "leaves" in m.name)
    leaves = middles[mats == leaf]
    # A thin slice through a full part of the crown becomes the photograph of a cluster: leaves with gaps between them.
    r = {"leaf": 0.27, "island": 0.27}[job]
    cells, count = np.unique((leaves / r).round().astype(int), axis=0, return_counts=True); c = cells[count.argsort()[int(len(count) * 0.97)]] * r
    deep = {"leaf": 0.24, "island": 0.27}[job]
    def slice(q):
        d = q - c; ragged = r * (0.8 + 0.2 * np.sin(np.arctan2(d[:, 2], d[:, 0]) * 7.0))
        return (np.hypot(d[:, 0], d[:, 2]) < ragged) & (np.abs(d[:, 1]) < deep) & (mats == leaf)
    piece = cut(o, slice)
    shoot(job + "_cluster", c, r * 2.05, r * 2.05, (0, 1, 0), (0, 0, 1), (1024, 1024)); bpy.data.objects.remove(piece)
    # Wood: drop the thinnest twigs, then simplify.
    big = [i for i, m in enumerate(mesh.materials) if i != leaf]
    wood = []
    for i in big:
        keep = mats == i
        part = cut(o, lambda q: keep); part.name = mesh.materials[i].name; weld(part); decimate(part, 5200 if "branch" not in part.name else 4200)
        part.data.materials.clear(); part.data.materials.append(mesh.materials[i]); part.data.polygons.foreach_set("material_index", np.zeros(len(part.data.polygons), np.int32))
        wood.append(part)
    # Crossed photographs wherever the scan had enough leaves.
    step = {"leaf": 0.34, "island": 0.32}[job]
    cells, inverse, count = np.unique((leaves / step).round().astype(int), axis=0, return_inverse=True, return_counts=True); inverse = inverse.ravel()
    spots = [leaves[inverse == i].mean(0) for i in range(len(cells)) if count[i] > count.max() * 0.08]
    crown = leaves.mean(0); verts, uvs, normals = [], [], []
    for spot in spots:
        for k in range(4):
            x = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 0.45))).normalized(); y = x.cross(Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 0.5)))).normalized()
            size = step * random.uniform(0.75, 1.05); at = Vector(spot) + Vector([random.gauss(0, 0.1) for _ in range(3)])
            normal = ((at - Vector(crown)).normalized() + Vector((0, 0, 0.5))).normalized()
            for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
                verts.append(at + x * size * (u * 2 - 1) + y * size * (v * 2 - 1)); uvs += [u, v]; normals.append(normal)
    m = bpy.data.meshes.new("leaves"); m.from_pydata(verts, [], [(i, i + 1, i + 2, i + 3) for i in range(0, len(verts), 4)]); m.uv_layers.new().data.foreach_set("uv", uvs)
    m.normals_split_custom_set_from_vertices(normals); m.materials.append(mesh.materials[leaf]); cards = bpy.data.objects.new("leaves", m); bpy.context.collection.objects.link(cards)
    print("BK clusters", len(spots)); export(job + "_tree", wood + [cards])
