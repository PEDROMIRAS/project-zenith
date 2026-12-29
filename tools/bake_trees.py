# Turns the original scans of trees of Poly Haven (CC0) into three versions each: near, middle and eight photographs for afar.
# blender -b -Y -P tools/bake_trees.py -- <folder of the .blend files> <output folder> <fir_a|fir_b|fir_c|young_a|young_b|young_c|broad|slim|floor>
# "floor" makes what grows and lies under them: fern, nettle, celandine and dry branches, and the photographs of grass.
# Writes <tree>_near.glb, <tree>_mid.glb and <tree>_far.png with <tree>_far_normal.png, and the leaves with their transparency.
import bpy, sys, math, os
import numpy as np
from mathutils import Vector, Matrix
folder, out, job = sys.argv[-3:]
rng = np.random.default_rng(4)
# scan, object, triangles kept of: trunk, branches, dead branches; pixels of a photograph
FIRS = {
    "fir_a": ("fir_tree_01", "fir_tree_01_a_LOD2", 2600, 4200, 900, (256, 768)), "fir_b": ("fir_tree_01", "fir_tree_01_b_LOD2", 2600, 3000, 900, (256, 640)),
    "fir_c": ("fir_tree_01", "fir_tree_01_c_LOD1", 2600, 3000, 900, (256, 640)),
    "young_a": ("fir_sapling_medium", "fir_sapling_medium_a_LOD2", 0, 2600, 500, (256, 512)), "young_b": ("fir_sapling_medium", "fir_sapling_medium_b_LOD2", 0, 2000, 500, (256, 512)),
    "young_c": ("fir_sapling_medium", "fir_sapling_medium_c_LOD2", 0, 1800, 500, (256, 384)),
}

# A soup of triangles: three corners each with place, normal, picture coordinates and how open to the sky it is.
class Soup:
    def __init__(self, p, n, uv, open_=None):
        self.p, self.n, self.uv = p.reshape(-1, 3, 3), n.reshape(-1, 3, 3), uv.reshape(-1, 3, 2)
        self.open = np.ones((len(self.p), 3)) if open_ is None else open_
        self.tone = np.ones(len(self.p))

def read(o, only=None):
    mesh = o.data; mesh.calc_loop_triangles(); count = len(mesh.loop_triangles)
    def get(source, field, kind, wide): a = np.empty(len(source) * wide, kind); source.foreach_get(field, a); return a.reshape(-1, wide) if wide > 1 else a
    m = np.array(o.matrix_world); v = get(mesh.vertices, "co", np.float32, 3) @ m[:3, :3].T + m[:3, 3]
    corner = get(mesh.loop_triangles, "vertices", np.int32, 3); loops = get(mesh.loop_triangles, "loops", np.int32, 3)
    normal = get(mesh.corner_normals, "vector", np.float32, 3) @ m[:3, :3].T; at = mesh.attributes["UVMap"]
    uv = get(at.data, "vector", np.float32, 2 if at.data_type == "FLOAT2" else 3)[:, :2]
    keep = np.ones(count, bool) if only is None else np.isin(get(mesh.loop_triangles, "material_index", np.int32, 1), only)
    return Soup(v[corner[keep]], normal[loops[keep]], uv[loops[keep]]), corner[keep]

def material(name, picture=None):
    m = bpy.data.materials.new(name)
    if picture: m["picture"] = picture
    return m

def build(name, soup, mat):
    count = len(soup.p); mesh = bpy.data.meshes.new(name)
    mesh.vertices.add(count * 3); mesh.vertices.foreach_set("co", soup.p.astype(np.float32).ravel())
    mesh.loops.add(count * 3); mesh.loops.foreach_set("vertex_index", np.arange(count * 3, dtype=np.int32))
    mesh.polygons.add(count); mesh.polygons.foreach_set("loop_start", np.arange(0, count * 3, 3, dtype=np.int32))
    mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", soup.uv.astype(np.float32).ravel())
    shade = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); c = np.ones((count * 3, 4), np.float32); c[:, :3] = soup.open.reshape(-1, 1); c[:, 1] *= np.repeat(soup.tone, 3); shade.data.foreach_set("color", c.ravel())
    mesh.update(); size = np.linalg.norm(soup.n, axis=2, keepdims=True); mesh.normals_split_custom_set((soup.n / np.maximum(size, 1e-6)).reshape(-1, 3).tolist())
    mesh.materials.append(mat); o = bpy.data.objects.new(name, mesh); bpy.context.scene.collection.objects.link(o); return o

# Wood is welded and simplified; its picture coordinates survive. What cannot be simplified further loses its smallest branches.
def simpler(soup, triangles, least=0.0):
    import bmesh
    o = build("wood", soup, material("wood")); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.0008); b.to_mesh(o.data); b.free()
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1.0, max(least, triangles / max(1, len(o.data.polygons)))); bpy.ops.object.modifier_apply(modifier="d")
    for p in o.data.polygons: p.use_smooth = True
    bpy.context.view_layer.update(); result, corner = read(o); bpy.data.objects.remove(o)
    if len(corner) <= triangles * 1.2: return result
    piece = islands(corner); area = np.bincount(piece, np.linalg.norm(np.cross(result.p[:, 1] - result.p[:, 0], result.p[:, 2] - result.p[:, 0]), axis=1)); order = area.argsort()[::-1]
    many = np.bincount(piece)[order].cumsum(); keep = np.isin(piece, order[many <= max(triangles, many[0])]); return Soup(result.p[keep], result.n[keep], result.uv[keep])

# Pieces that share no vertex, by number.
def islands(corner):
    _, flat = np.unique(corner.ravel(), return_inverse=True); corner = flat.reshape(-1, 3); label = np.arange(corner.max() + 1)
    while True:
        low = label[corner].min(1); new = label.copy()
        for k in range(3): np.minimum.at(new, corner[:, k], low)
        if (new == label).all(): break
        label = new
    return np.unique(label[corner[:, 0]], return_inverse=True)[1]

# Leaves are lit as the crown they form: outwards, and a little towards the sky.
def soften(soup, own=0.35):
    middle = soup.p.reshape(-1, 3).mean(0); low, high = soup.p[..., 2].min(), soup.p[..., 2].max()
    way = soup.p - [middle[0], middle[1], 0]; way[..., 2] = (soup.p[..., 2] - low) / (high - low) * 1.3 - 0.2; way[..., :2] /= np.percentile(np.linalg.norm(way[..., :2], axis=2), 90)
    way /= np.maximum(np.linalg.norm(way, axis=2, keepdims=True), 1e-6)
    face = np.cross(soup.p[:, 1] - soup.p[:, 0], soup.p[:, 2] - soup.p[:, 0]); face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-9)
    # The front of every triangle looks outwards, so that the engine never has to turn the normal.
    back = (face * way.mean(1)).sum(1) < 0
    for a in (soup.p, soup.uv, way, soup.open): a[back] = a[back][:, ::-1]
    face[back] *= -1
    soup.n = way + face[:, None, :] * own

# How much sky reaches every corner, through the leaves gathered in cells.
def openness(soups, leaves, thick):
    cell = 0.4; area = np.linalg.norm(np.cross(leaves.p[:, 1] - leaves.p[:, 0], leaves.p[:, 2] - leaves.p[:, 0]), axis=1) / 2; at = leaves.p.mean(1)
    low = at.min(0) - cell * 2; shape = np.ceil((at.max(0) + cell * 2 - low) / cell).astype(int) + 1; grid = np.zeros(shape); np.add.at(grid, tuple(((at - low) / cell).astype(int).T), area / cell ** 2)
    ways = [(0, 0, 1)] + [(math.cos(a) * w, math.sin(a) * w, h) for w, h in ((0.7, 0.7), (0.97, 0.25)) for a in np.arange(6) * math.pi / 3]
    for soup in soups:
        p = soup.p.reshape(-1, 3); light = np.zeros(len(p))
        for way in ways:
            blocked = np.zeros(len(p))
            for step in range(1, 24):
                i = ((p + np.array(way) * cell * step - low) / cell).astype(int); fine = ((i >= 0) & (i < shape)).all(1)
                if not fine.any(): break
                blocked[fine] += grid[tuple(i[fine].T)]
            light += np.exp(-blocked * thick)
        soup.open = (0.12 + 0.88 * light / len(ways)).reshape(-1, 3)

# From afar fewer pieces, each larger about its middle.
def thin(soup, piece, part):
    count = piece.max() + 1; keep = rng.random(count) < part; grow = min(1.9, part ** -0.45); at = np.stack([np.bincount(piece, soup.p[:, :, k].mean(1)) for k in range(3)], 1) / np.bincount(piece)[:, None]
    some = keep[piece]; middle = at[piece[some]][:, None]
    result = Soup((soup.p[some] - middle) * grow + middle, soup.n[some], soup.uv[some], soup.open[some]); result.tone = soup.tone[some]
    return result, np.unique(piece[some], return_inverse=True)[1]

def export(name, parts):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath="%s/%s.glb" % (out, name), use_selection=True, export_image_format="NONE", export_yup=True, export_animations=False, export_vertex_color="ACTIVE")
    print("BT", name, sum(len(o.data.polygons) for o in parts), {o.name: len(o.data.polygons) for o in parts})

# Some scans keep their colour in a .jpg.
def load_picture(path): return bpy.data.images.load(path if os.path.exists(path) else path.replace(".png", ".jpg"), check_existing=True)

# what: colour, or the normal as seen by the camera.
def dress(objects, what):
    for o in objects:
        m = o.data.materials[0]; m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); new = lambda kind: nt.nodes.new("ShaderNode" + kind)
        end, light, hole, mix = new("OutputMaterial"), new("Emission"), new("BsdfTransparent"), new("MixShader"); base = m["picture"]; own = "_leaves%s" in base; colour = new("TexImage"); colour.image = load_picture(base % ("" if own else "diff"))
        if what == "colour":
            shade, times = new("VertexColor"), new("MixRGB"); shade.layer_name = "Color"; times.blend_type = "MULTIPLY"; times.inputs[0].default_value = 1.0
            nt.links.new(colour.outputs[0], times.inputs[1]); nt.links.new(shade.outputs[0], times.inputs[2]); nt.links.new(times.outputs[0], light.inputs[0])
        else:
            # The normal of the mesh, without turning it on the faces that look away.
            geometry, turn, sign, half = new("NewGeometry"), new("VectorTransform"), new("VectorMath"), new("VectorMath"); turn.vector_type = "NORMAL"; turn.convert_from = "WORLD"; turn.convert_to = "CAMERA"
            side, flip = new("Math"), new("VectorMath"); side.operation = "MULTIPLY_ADD"; side.inputs[1].default_value = -2.0; side.inputs[2].default_value = 1.0; flip.operation = "SCALE"
            nt.links.new(geometry.outputs["Backfacing"], side.inputs[0]); nt.links.new(geometry.outputs["Normal"], flip.inputs[0]); nt.links.new(side.outputs[0], flip.inputs["Scale"]); nt.links.new(flip.outputs[0], turn.inputs[0])
            sign.operation = "MULTIPLY"; sign.inputs[1].default_value = (0.5, 0.5, -0.5); half.operation = "ADD"; half.inputs[1].default_value = (0.5, 0.5, 0.5)
            nt.links.new(turn.outputs[0], sign.inputs[0]); nt.links.new(sign.outputs[0], half.inputs[0]); nt.links.new(half.outputs[0], light.inputs[0])
        if m.get("leafy"):
            clear, over = new("TexImage"), new("Math"); over.operation = "GREATER_THAN"; over.inputs[1].default_value = 0.4
            # Our own photographs carry their transparency; those of the scans keep it apart.
            if own: clear = colour
            else: clear.image = load_picture(base % "alpha"); clear.image.colorspace_settings.name = "Non-Color"
            nt.links.new(clear.outputs[1 if own else 0], over.inputs[0]); nt.links.new(over.outputs[0], mix.inputs[0]); nt.links.new(hole.outputs[0], mix.inputs[1]); nt.links.new(light.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], end.inputs[0])
        else: nt.links.new(light.outputs[0], end.inputs[0])
        m.surface_render_method = "DITHERED"

def picture(pixels, center, width, height, look, up):
    s = bpy.context.scene; cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); s.collection.objects.link(cam); s.camera = cam
    look = Vector(look).normalized(); side = look.cross(Vector(up)).normalized(); up = side.cross(look)
    cam.matrix_world = Matrix.Translation(Vector(center) - look * 60) @ Matrix((side, up, -look)).transposed().to_4x4()
    cam.data.type = "ORTHO"; cam.data.clip_end = 200; cam.data.sensor_fit = "HORIZONTAL"; cam.data.ortho_scale = width
    # EEVEE takes no notice of the shape of the pixels: they stay square, and the picture is fitted to its place afterwards.
    s.render.pixel_aspect_x = s.render.pixel_aspect_y = 1.0; s.render.resolution_x = across = max(pixels[0], math.ceil(pixels[1] * width / height)); s.render.resolution_y = tall = round(across * height / width)
    s.render.resolution_percentage = 100; s.render.film_transparent = True; s.view_settings.view_transform = "Raw" if s.get("raw") else "Standard"; s.render.engine = "BLENDER_EEVEE"; s.eevee.taa_render_samples = 24
    s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"; s.render.filepath = "%s/_%s.png" % (out, job); bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(s.render.filepath); a = np.array(im.pixels[:], np.float32).reshape(tall, across, 4); bpy.data.images.remove(im); bpy.data.objects.remove(cam)
    a[..., :3] *= a[..., 3:]
    for axis in (0, 1): a = fitted(a, pixels[1 - axis], axis)
    a[..., :3] /= np.maximum(a[..., 3:], 1e-6); return a

def fitted(a, size, axis):
    at = np.clip((np.arange(size) + 0.5) * a.shape[axis] / size - 0.5, 0, a.shape[axis] - 1); low = np.floor(at).astype(int); part = (at - low).astype(np.float32).reshape((-1, 1, 1) if axis == 0 else (1, -1, 1))
    return np.take(a, low, axis) * (1 - part) + np.take(a, np.minimum(low + 1, a.shape[axis] - 1), axis) * part

def write(name, a):
    # Empty places take the average of the leaves, or the edges would darken and turn brown from afar.
    solid = a[..., 3] > 0.5; green = solid & (a[..., 1] > a[..., 0]); a[~solid, :3] = a[green if green.any() and "normal" not in name else solid, :3].mean(0); im = bpy.data.images.new(name, a.shape[1], a.shape[0], alpha=True); im.colorspace_settings.name = "Non-Color" if "normal" in name else "sRGB"
    im.pixels = a.ravel(); im.file_format = "PNG"; im.filepath_raw = "%s/%s.png" % (out, name); im.save(); print("BT", name, a.shape, "covered %.2f" % solid.mean())

# Eight views around, in two rows of four; the first looks at the tree from +Y of Blender, which is -Z in Godot.
def photographs(name, objects, pixels):
    for o in bpy.context.scene.objects: o.hide_render = o not in objects
    p = np.concatenate([np.array([c for v in o.data.vertices for c in v.co]).reshape(-1, 3) for o in objects]); wide = np.linalg.norm(p[:, :2], axis=1).max() * 2.02; low, high = 0.0, p[:, 2].max() * 1.01
    for what in ("colour", "normal"):
        dress(objects, what); bpy.context.scene["raw"] = what == "normal"; sheet = np.zeros((pixels[1] * 2, pixels[0] * 4, 4), np.float32)
        for k in range(8):
            a = math.tau * k / 8; view = picture(pixels, (0, 0, (low + high) / 2), wide, high - low, (-math.sin(a), -math.cos(a), 0), (0, 0, 1)); row, column = 1 - k // 4, k % 4
            sheet[row * pixels[1]:(row + 1) * pixels[1], column * pixels[0]:(column + 1) * pixels[0]] = view
        write(name + "_far" + ("_normal" if what == "normal" else ""), sheet)
    print("BT size", name, "%.2f %.2f" % (wide, high))

def pixels_of(path):
    im = load_picture(path); a = np.array(im.pixels[:], np.float32).reshape(im.size[1], im.size[0], 4)
    # Pictures of 16 bits come in linear colour; those of 8, as they will be written.
    if im.is_float and im.colorspace_settings.name == "sRGB": a[..., :3] = np.where(a[..., :3] < 0.0031308, a[..., :3] * 12.92, 1.055 * np.maximum(a[..., :3], 1e-6) ** (1 / 2.4) - 0.055)
    return a

def finish(name, wood, leaves, piece, look, pixels, middle, thick):
    # Green over red: every twig has a tone of its own, some of them turning yellow.
    leaves.tone = np.clip(rng.normal(0.88, 0.08, piece.max() + 1), 0.65, 1.0)[piece]; soften(leaves); openness([leaves] + [w[1] for w in wood], leaves, thick); mats = {}
    for n, _, look_, _, _ in wood: mats[n] = mats.get(n) or material(n, look_)
    leaf = material("leaves", look); leaf["leafy"] = True
    near = [build(n, s, mats[n]) for n, s, _, _, _ in wood] + [build("leaves", leaves, leaf)]; export(name + "_near", near)
    mid = [build(n, simpler_mid(s, t, least), mats[n]) for n, s, _, t, least in wood] + [build("leaves", thin(leaves, piece, middle)[0], leaf)]; export(name + "_mid", mid)
    photographs(name, near, pixels)

def simpler_mid(soup, triangles, least):
    fresh = simpler(Soup(soup.p, soup.n, soup.uv), triangles, least); fresh.open[:] = soup.open.mean(); return fresh

def points(o):
    a = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", a); return a.reshape(-1, 3).astype(np.float64)

# Where every copy of a twig sits in the whole tree: a block of vertices is a copy when its distances to the first one keep a proportion.
def copies(whole, twig, used):
    many = len(twig); pick = np.unique(np.linspace(1, many - 1, 9).astype(int)); reach = np.linalg.norm(twig[pick] - twig[0], axis=1); longest = pick[reach.argmax()]
    start = np.arange(len(whole) - many + 1); base = np.linalg.norm(whole[start + longest] - whole[start], axis=1); fits = base > 1e-4
    for p, r in zip(pick, reach / reach.max()): fits &= np.abs(np.linalg.norm(whole[start + p] - whole[start], axis=1) - r * base) < 0.004 * base + 1e-5
    found = []
    for s in start[fits]:
        # The small leaves are also parts of the large twigs.
        if not used[s] and (not found or s >= found[-1] + many): found.append(s); used[s:s + many] = True
    found = np.array(found); pick = np.unique(np.linspace(0, many - 1, 32).astype(int)); a = twig[pick]; b = whole[found[:, None] + pick]; ma, mb = a.mean(0), b.mean(1, keepdims=True)
    u, _, vt = np.linalg.svd(np.einsum("nki,kj->nij", b - mb, a - ma)); turn = u @ vt; u[np.linalg.det(turn) < 0, :, 2] *= -1; turn = u @ vt
    size = np.linalg.norm(b - mb, axis=(1, 2)) / np.linalg.norm(a - ma); return turn * size[:, None, None], mb[:, 0] - np.einsum("nij,j->ni", turn, ma) * size[:, None]

# A tree of broad leaves: its trunk and branches, and a slightly bent photograph in the place of every twig.
def broad(name, scan, pixels, slim):
    maps = "%s/%s/textures/%s" % (folder, scan, scan); whole = points(bpy.data.objects[scan + "_LOD0"]); used = np.zeros(len(whole), bool); leaves, piece = [], []; sheets = {}
    cells = {"a": (0, 0, 1024, 1024), "b": (1024, 0, 1024, 1024), "c": (0, 1024, 640, 512), "d": (640, 1024, 768, 512), "e": (1408, 1024, 640, 512)}  # largest first
    for letter, (x, y, w, h) in cells.items():
        twig = bpy.data.objects["%s_leaves_%s_LOD0" % (scan, letter)]; twig.matrix_world = Matrix.Identity(4); p = points(twig); middle = p.mean(0); axes = np.linalg.svd(p - middle, full_matrices=False)[2]
        flat = axes[2] * np.sign(axes[2][2] or 1.0); along = axes[1] if w < h else axes[0]; up = np.cross(flat, along); q = (p - middle) @ np.stack([along, up, flat], 1); low, high = q.min(0), q.max(0)
        center = middle + along * (low[0] + high[0]) / 2 + up * (low[1] + high[1]) / 2; wide, tall = (high[:2] - low[:2]) * 1.02
        parts = [build("twig" + str(i), read(twig, [i])[0], material("twig", maps + ("_leaves" if "leaves" in m.name else "_branches") + "_%s_1k.png")) for i, m in enumerate(twig.data.materials)]
        for o, m in zip(parts, twig.data.materials): o.data.materials[0]["leafy"] = "leaves" in m.name
        for o in bpy.context.scene.objects: o.hide_render = o not in parts
        for what in ("colour", "normal"):
            dress(parts, what); bpy.context.scene["raw"] = what == "normal"; sheet = sheets.setdefault(what, np.zeros((1536, 2048, 4), np.float32)); sheet[y:y + h, x:x + w] = picture((w, h), center, wide, tall, -flat, up)
        for o in parts: bpy.data.objects.remove(o)
        # The photograph bends as the twig does.
        rows = 3 if letter in "ab" else 2; corners = []
        for v in np.linspace(0, 1, rows):
            for u in (0, 1):
                at = np.array([(u - 0.5) * wide, (v - 0.5) * tall]); near = np.exp(-(((q[:, :2] - (low[:2] + high[:2]) / 2 - at) / (np.array([wide, tall]) * 0.35)) ** 2).sum(1)); corners.append((center + along * at[0] + up * at[1] + flat * (q[:, 2] * near).sum() / near.sum(), ((x + u * w) / 2048, (y + v * h) / 1536)))
        order = [i for r in range(rows - 1) for i in (r * 2, r * 2 + 1, r * 2 + 3, r * 2, r * 2 + 3, r * 2 + 2)]; shape = np.array([corners[i][0] for i in order]); uv = np.array([corners[i][1] for i in order])
        turn, move = copies(whole, p, used); print("BT twig", letter, len(turn), "%.2f x %.2f" % (wide, tall)); placed = np.einsum("nij,kj->nki", turn, shape) + move[:, None]
        leaves.append(Soup(placed, np.zeros_like(placed), np.tile(uv, (len(turn), 1)))); piece.append(np.repeat(np.arange(len(turn)), len(order) // 3) + (piece[-1].max() + 1 if piece else 0))
    for what, sheet in sheets.items(): write(name + "_leaves" + ("_normal" if what == "normal" else ""), sheet)
    leaves = Soup(np.concatenate([s.p for s in leaves]), np.concatenate([s.n for s in leaves]), np.concatenate([s.uv for s in leaves])); piece = np.concatenate(piece)
    if slim:
        # A tree that grew among others: narrow, tall and without low twigs; its leaves keep their shape.
        middle = np.stack([np.bincount(piece, leaves.p[:, :, k].mean(1)) for k in range(3)], 1) / np.bincount(piece)[:, None]; middle = middle[piece][:, None]
        leaves.p = (leaves.p - middle) * 0.62 + middle * [-0.5, 0.5, 0.85]; high = middle[:, 0, 2] > 6.0
        leaves = Soup(leaves.p[high], leaves.n[high], leaves.uv[high]); piece = np.unique(piece[high], return_inverse=True)[1]
    branches, trunk = bpy.data.objects[scan + "_geometry_nodes"], bpy.data.objects[scan + "_trunk_LOD1"]; radius = np.empty(len(branches.data.vertices), np.float32); branches.data.attributes["radius"].data.foreach_get("value", radius); print("BT radius", np.percentile(radius, [5, 25, 50, 75, 95]).round(3))
    for o in (branches, trunk): o.matrix_world = Matrix.Identity(4)
    if slim:
        # Mirrored too, so that it does not repeat the wide one.
        for o in (branches, trunk):
            o.data.vertices.foreach_set("co", (points(o) * [-0.5, 0.5, 0.85]).astype(np.float32).ravel()); o.data.flip_normals(); o.data.update()
    soup, corner = read(branches); thick = radius[corner].max(1) > np.percentile(radius, 40); soup = Soup(soup.p[thick], soup.n[thick], soup.uv[thick])
    wood = [("trunk", simpler(read(trunk)[0], 5000), maps + "_trunk_%s_1k.png", 1200, 0.0), ("bark", simpler(soup, 14000, 0.12), maps + "_branches_%s_1k.png", 2500, 0.0)]
    look = out + "/" + name + "_leaves%s.png"; leaves, piece = thin(leaves, piece, 0.7); finish(name, wood, leaves, piece, look, pixels, 0.22, 0.25)

# Plants of the floor, gathered in a clump of the given width; how: object, times, size.
def clump(name, scan, how, wide, small=1.0):
    parts = []
    for prefix, times, size in how:
        o = bpy.data.objects[prefix]; o.matrix_world = Matrix.Identity(4); soup = read(o)[0]; flat = soup.p.reshape(-1, 3); foot = flat[flat[:, 2] < np.percentile(flat[:, 2], 6)].mean(0); foot[2] = flat[:, 2].min()
        for _ in range(times):
            a = rng.uniform(0, math.tau); turn = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]); r = wide / 2 * math.sqrt(rng.random()) if len(how) > 1 or times > 1 else 0.0; b = rng.uniform(0, math.tau)
            p = (soup.p - foot) @ turn.T * size * rng.uniform(0.75, 1.2) + [r * math.cos(b), r * math.sin(b), 0]; part = Soup(p, soup.n, soup.uv); part.tone = np.full(len(p), np.clip(rng.normal(0.9, 0.07), 0.7, 1.0)); parts.append(part)
    s = Soup(np.concatenate([q.p for q in parts]), np.concatenate([q.n for q in parts]), np.concatenate([q.uv for q in parts])); s.tone = np.concatenate([q.tone for q in parts])
    s.open = 0.35 + 0.65 * np.clip(s.p[..., 2] / s.p[..., 2].max() * 1.4, 0, 1); way = s.p * [1, 1, 0.5] / max(wide, np.abs(s.p).max()) + [0, 0, 0.8]; face = np.cross(s.p[:, 1] - s.p[:, 0], s.p[:, 2] - s.p[:, 0]); face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-9)
    back = face[:, 2] < 0
    for a in (s.p, s.uv, way, s.open): a[back] = a[back][:, ::-1]
    face[back] *= -1; s.n = way + face[:, None, :] * 0.5; export(name, [build("leaves", s, material("leaves"))])

def floor():
    def scene(scan): bpy.ops.wm.open_mainfile(filepath="%s/%s/%s.blend" % (folder, scan, scan), load_ui=False, use_scripts=False); return "%s/%s/textures/%s" % (folder, scan, scan)
    def leaf(name, maps, diff, alpha): sheet = pixels_of(maps + diff); sheet[..., 3] = pixels_of(maps + alpha)[..., 0]; write(name, sheet)
    maps = scene("fern_02"); leaf("fern", maps, "_diff_1k.png", "_alpha_1k.png"); clump("fern_near", "fern_02", [("fern_02_b", 1, 1.0)], 0.0); clump("fern_mid", "fern_02", [("fern_02_a", 1, 1.6)], 0.0)
    maps = scene("nettle_plant"); leaf("nettle", maps, "_diff_1k.png", "_alpha_1k.png")
    clump("nettle_near", "nettle_plant", [("nettle_plant_tall_a_LOD2", 2, 4.0), ("nettle_plant_tall_b_LOD3", 2, 4.0), ("nettle_plant_medium_a_LOD3", 2, 4.0)], 0.9); clump("nettle_mid", "nettle_plant", [("nettle_plant_tall_a_LOD3", 3, 4.4), ("nettle_plant_tall_b_LOD3", 2, 4.4)], 0.9)
    maps = scene("celandine_01"); leaf("celandine", maps, "_diff_1k.png", "_alpha_1k.png"); clump("celandine_near", "celandine_01", [("celandine_01_%s_LOD2" % k, 2, 1.3) for k in "abcde"], 1.1)
    maps = scene("dry_branches_medium_01"); parts = []
    for k, x in (("a", 0.0), ("b", 0.35), ("c", -0.3)):
        s = simpler(read(bpy.data.objects["dry_branches_medium_01_" + k])[0], 420); s.p = (s.p - s.p.reshape(-1, 3).mean(0)) * 1.6; s.p[..., 2] -= s.p[..., 2].min(); a = x * 4.0
        s.p = s.p @ np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]).T + [x, x * 0.6, 0]; parts.append(build("wood" + k, s, material("wood")))
    export("twigs", parts)
    # Four clumps of grass seen from the side, side by side.
    maps = scene("grass_medium_01"); tufts = [o for o in bpy.data.objects if o.type == "MESH" and "_LOD0" in o.name and "geonodes" not in o.name]; print("BT tufts", [(o.name, [round(d, 2) for d in o.dimensions], len(o.data.polygons)) for o in tufts])
    sheet = np.zeros((512, 2048, 4), np.float32); mat = material("grass", maps + "_%s_1k.png"); mat["leafy"] = True
    for k in range(4):
        parts = []
        for _ in range(6):
            o = tufts[rng.integers(len(tufts))]; o.matrix_world = Matrix.Identity(4); s = read(o)[0]; p = s.p.reshape(-1, 3); foot = p[p[:, 2] < np.percentile(p[:, 2], 8)].mean(0); foot[2] = p[:, 2].min(); a = rng.uniform(0, math.tau); turn = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
            s.p = (s.p - foot) @ turn.T * rng.uniform(1.0, 1.7) * [0.85, 0.85, 1.35] + [rng.normal(0, 0.07), rng.normal(0, 0.05), -0.01]; s.open = 0.25 + 0.75 * np.clip(s.p[..., 2] / 0.22, 0, 1); parts.append(build("tuft", s, mat))
        for o in bpy.context.scene.objects: o.hide_render = o not in parts
        dress(parts[:1], "colour"); sheet[:, k * 512:(k + 1) * 512] = picture((512, 512), (0, 0, 0.26), 0.52, 0.52, (0, 1, -0.12), (0, 0, 1))
        for o in parts: bpy.data.objects.remove(o)
    write("grass", sheet)

if job == "floor": floor(); sys.exit()
scan = "jacaranda_tree" if job in ("broad", "slim") else FIRS[job][0]
bpy.ops.wm.open_mainfile(filepath="%s/%s/%s.blend" % (folder, scan, scan), load_ui=False, use_scripts=False)
if job in ("broad", "slim"):
    broad(job, scan, *((512, 448), False) if job == "broad" else ((384, 512), True)); sys.exit()
scan, source, trunk, branches, dead, pixels = FIRS[job]; o = bpy.data.objects[source]; maps = "%s/%s/textures/" % (folder, scan); o.matrix_world = Matrix.Identity(4)
kinds = [m.name.replace(scan + "_", "") for m in o.data.materials]; wood = []
for i, kind in enumerate(kinds):
    if "twig" in kind: leaves, corner = read(o, [i]); look = maps + "%s_%s_%%s_1k.png" % (scan, kind); continue
    want = trunk if "trunk" in kind else dead if "dead" in kind else branches; name = "trunk" if "trunk" in kind else "bark"
    # The dead branches have no picture of their own.
    wood.append((name, simpler(read(o, [i])[0], want, 0.0 if name == "trunk" else 0.6), maps + "%s_%s_%%s_1k.png" % (scan, kind.replace("dead_branches", "bark").replace("_dead", "")), want // 5, 0.0 if name == "trunk" else 0.5))
finish(job, wood, leaves, islands(corner), look, pixels, 0.3, 0.35)
# The young ones share the twigs of the grown.
if job == "fir_a":
    sheet = pixels_of(look % "diff"); sheet[..., 3] = pixels_of(look % "alpha")[..., 0]; write("fir_leaves", sheet)
