# Turns the original scans of trees of Poly Haven (CC0) into three versions each: near, middle and eight photographs for afar.
# blender -b -Y -P tools/bake_trees.py -- <folder of the .blend files> <output folder> <fir_a|fir_b|fir_c|young_a|young_b|young_c|broad|slim|bush|floor>
# "bush" makes a bush and a sapling. "floor" makes what grows and lies under the trees: fern, nettle, celandine and dry
# branches, and the photographs of grass.
# Writes <tree>_near.glb, <tree>_mid.glb, <tree>_shade.glb (only casts the shadow) and <tree>_far.png with <tree>_far_normal.png, and the leaves with their transparency.
import bpy, sys, math, os
import numpy as np
from mathutils import Vector, Matrix
folder, out, job = sys.argv[-3:]
rng = np.random.default_rng(4)
# scan, object, part of the leaves kept at middle distance, pixels of a photograph
FIRS = {
    "fir_a": ("fir_tree_01", "fir_tree_01_a_LOD2", 0.42, (256, 768)), "fir_b": ("fir_tree_01", "fir_tree_01_b_LOD2", 0.55, (256, 640)), "fir_c": ("fir_tree_01", "fir_tree_01_c_LOD1", 0.75, (256, 640)),
    "young_a": ("fir_sapling_medium", "fir_sapling_medium_a_LOD2", 0.7, (256, 512)), "young_b": ("fir_sapling_medium", "fir_sapling_medium_b_LOD2", 0.7, (256, 512)), "young_c": ("fir_sapling_medium", "fir_sapling_medium_c_LOD2", 0.7, (256, 384)),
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

# Trunks are welded and simplified; their picture coordinates survive.
def simpler(soup, triangles):
    import bmesh
    o = build("wood", soup, material("wood")); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.0008); b.to_mesh(o.data); b.free()
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1.0, triangles / max(1, len(o.data.polygons))); bpy.ops.object.modifier_apply(modifier="d")
    for p in o.data.polygons: p.use_smooth = True
    bpy.context.view_layer.update(); result, _ = read(o); bpy.data.objects.remove(o); return result

def heap(soups):
    s = Soup(*(np.concatenate([getattr(q, k) for q in soups]) for k in ("p", "n", "uv", "open"))); s.tone = np.concatenate([q.tone for q in soups]); return s

# Branches are drawn again as light tubes along their middle line, or the leaves would float; only the thin ones shorter than "short" are left out,
# because the photographs of the twigs bring their own. (way, radius) each.
def tubes(ways, sides, least, detail, short=0.0):
    soups = []
    for way, radius in ways:
        if radius.max() < 0.012 and np.linalg.norm(np.diff(way, axis=0), axis=1).sum() < short: continue
        keep = straight(way, radius, detail); way, radius = way[keep], np.maximum(radius[keep], least); many = 3 if radius.max() < 0.02 else sides + 2 if radius.max() > 0.05 else sides
        along = np.gradient(way, axis=0); along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-9); a = np.cross(along, np.eye(3)[np.abs(along.mean(0)).argmin()]); a /= np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9); b = np.cross(along, a)
        turn = np.arange(many + 1) * math.tau / many; n = a[:, None] * np.cos(turn)[None, :, None] + b[:, None] * np.sin(turn)[None, :, None]; p = way[:, None] + n * radius[:, None, None]
        far = np.concatenate([[0], np.linalg.norm(np.diff(way, axis=0), axis=1).cumsum()]); uv = np.stack(np.broadcast_arrays(turn / math.tau, far[:, None] * 0.7), -1)
        i, k = (x.ravel() for x in np.meshgrid(np.arange(len(way) - 1), np.arange(many), indexing="ij")); at = np.stack([np.stack([i, k]), np.stack([i, k + 1]), np.stack([i + 1, k + 1]), np.stack([i, k]), np.stack([i + 1, k + 1]), np.stack([i + 1, k])], 1).reshape(2, -1, order="F")
        soups.append(Soup(p[at[0], at[1]], n[at[0], at[1]], uv[at[0], at[1]]))
    return heap(soups)

# The rings a branch needs to keep its shape within the given distance.
def straight(way, radius, detail):
    line = np.column_stack([way, radius]); keep = {0, len(line) - 1}; todo = [(0, len(line) - 1)]
    while todo:
        a, b = todo.pop()
        if b - a < 2: continue
        d = line[b] - line[a]; part = np.clip((line[a + 1:b] - line[a]) @ d / max(d @ d, 1e-12), 0, 1); off = np.linalg.norm(line[a + 1:b] - line[a] - part[:, None] * d, axis=1); k = a + 1 + off.argmax()
        if off.max() > detail: keep.add(k); todo += [(a, k), (k, b)]
    return sorted(keep)

# The branches of a tree grown by geometry nodes: rings of equal radius, one after another.
def strands(o):
    p = points(o); r = np.empty(len(p), np.float32); o.data.attributes["radius"].data.foreach_get("value", r); e = np.empty(len(o.data.edges) * 2, np.int32); o.data.edges.foreach_get("vertices", e); e = np.sort(e.reshape(-1, 2), 1)
    joined = set((e[:, 0].astype(np.int64) * 2 ** 24 + e[:, 1]).tolist()); linked = lambda a, b: a * 2 ** 24 + b in joined; ways, i, before = [], 0, None
    while i < len(p):
        size = next((s for s in range(4, 25, 2) if i + s <= len(p) and linked(i, i + s - 1) and r[i] == r[i + s - 1]), 0)
        if not size: i += 1; before = None; continue
        if before != size or not linked(i - size, i): ways.append(([], []))
        ways[-1][0].append(p[i:i + size].mean(0)); ways[-1][1].append(float(r[i])); before = size; i += size
    return [(np.array(w), np.array(q)) for w, q in ways if len(w) > 1]

# The same from loose pieces of a scan: each one follows its longest direction, thinning towards its end.
def rods(soup, corner):
    piece = islands(corner); order = piece.argsort(kind="stable"); ways = []
    for part in np.split(order, np.bincount(piece).cumsum()[:-1]):
        p = np.unique(soup.p[part].reshape(-1, 3).round(5), axis=0)
        if len(p) < 5: continue
        axis = np.linalg.svd(p - p.mean(0), full_matrices=False)[2][0]; t = (p - p.mean(0)) @ axis; many = 5 if t.max() - t.min() > 1.5 else 3; at = np.linspace(t.min(), t.max(), many); way, radius = [], []
        for x in at:
            near = np.argsort(np.abs(t - x))[:max(3, len(p) // (many + 1))]; c = p[near].mean(0); off = p[near] - c; off -= (off @ axis)[:, None] * axis; way.append(c + axis * (x - t[near].mean())); radius.append(np.linalg.norm(off, axis=1).mean())
        ways.append((np.array(way), np.array(radius)))
    return ways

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

# From afar fewer twigs, each a little larger; they grow from where they leave the branch.
def thin(soup, piece, part, root):
    some = (rng.random(piece.max() + 1) < part)[piece]; foot = root[piece[some]][:, None]
    result = Soup((soup.p[some] - foot) * min(1.3, part ** -0.45) + foot, soup.n[some], soup.uv[some], soup.open[some]); result.tone = soup.tone[some]; result.piece = np.unique(piece[some], return_inverse=True)[1]; return result

# A twig leaves its branch by the end closest to the trunk.
def feet(soup, piece):
    p = soup.p.reshape(-1, 3); owner = np.repeat(piece, 3); order = np.lexsort((np.linalg.norm(p[:, :2], axis=1), owner)); return p[order[np.unique(owner[order], return_index=True)[1]]]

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
        end, light, hole, mix = new("OutputMaterial"), new("Emission"), new("BsdfTransparent"), new("MixShader"); base = m["picture"]; own = "_%s" not in base; colour = new("TexImage"); colour.image = load_picture(base % ("" if own else "diff"))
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

# wood: name, picture, and its soup up close, at middle distance and for the shadow; light: the leaves at middle distance, unless they are some of those up close.
def finish(name, wood, leaves, piece, look, pixels, middle=0.5, thick=0.3, light=None):
    # Green over red: every twig has a tone of its own, some of them turning yellow.
    leaves.tone = np.clip(rng.normal(0.88, 0.08, piece.max() + 1), 0.65, 1.0)[piece]; soften(leaves); mats = {}
    if light: light.tone = leaves.tone[np.unique(piece, return_index=True)[1]][light.piece]; soften(light); light.piece = np.unique(light.piece, return_inverse=True)[1]
    openness([leaves] + [s for w in wood for s in w[2:] if s] + ([light] if light else []), leaves, thick)
    for n, look_, *_ in wood: mats[n] = mats.get(n) or material(n, look_)
    leaf = material("leaves", look); leaf["leafy"] = True
    near = [build(n, s, mats[n]) for n, _, s, *_ in wood] + [build("leaves", leaves, leaf)]; export(name + "_near", near)
    if middle:
        light = light or thin(leaves, piece, middle, feet(leaves, piece)); export(name + "_mid", [build(n, s, mats[n]) for n, _, _, s, _ in wood] + [build("leaves", light, leaf)])
        export(name + "_shade", [build(n, s, mats[n]) for n, _, _, _, s in wood if s] + [build("leaves", thin(light, light.piece, 0.45, feet(light, light.piece)), leaf)])
    photographs(name, near, pixels)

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

# The frame of a direction, turned about it.
def frame(way, up, turn=0.0):
    way = way / np.linalg.norm(way); n = up - way * (up @ way); n /= np.linalg.norm(n); m = np.cross(way, n); return np.stack([way, n * math.cos(turn) + m * math.sin(turn), m * math.cos(turn) - n * math.sin(turn)], 1)

# A tree of broad leaves: its trunk and branches, and in the place of every twig a photograph from above, slightly bent, and one from the side.
def broad(name, scan, pixels, slim):
    maps = "%s/%s/textures/%s" % (folder, scan, scan); whole = points(bpy.data.objects[scan + "_LOD0"]); used = np.zeros(len(whole), bool); leaves, light, sheets, kept = [], [], {}, []
    cells = {"a": (0, 0, 1024, 1024), "b": (1024, 0, 1024, 1024), "c": (0, 1024, 640, 512), "d": (640, 1024, 768, 512), "e": (1408, 1024, 640, 512)}  # largest first
    edges = {"a": (0, 1536, 1024, 512), "b": (1024, 1536, 1024, 512)}
    for letter, (x, y, w, h) in cells.items():
        twig = bpy.data.objects["%s_leaves_%s_LOD0" % (scan, letter)]; twig.matrix_world = Matrix.Identity(4); p = points(twig); middle = p.mean(0); axes = np.linalg.svd(p - middle, full_matrices=False)[2]
        flat = axes[2] * np.sign(axes[2][2] or 1.0); along = axes[1] if w < h else axes[0]; up = np.cross(flat, along); q = (p - middle) @ np.stack([along, up, flat], 1); low, high = q.min(0), q.max(0)
        center = middle + along * (low[0] + high[0]) / 2 + up * (low[1] + high[1]) / 2; wide, tall = (high[:2] - low[:2]) * 1.02
        parts = [build("twig" + str(i), read(twig, [i])[0], material("twig", maps + ("_leaves" if "leaves" in m.name else "_branches") + "_%s_1k.png")) for i, m in enumerate(twig.data.materials)]
        for o, m in zip(parts, twig.data.materials): o.data.materials[0]["leafy"] = "leaves" in m.name
        for o in bpy.context.scene.objects: o.hide_render = o not in parts
        for what in ("colour", "normal"):
            dress(parts, what); bpy.context.scene["raw"] = what == "normal"; sheet = sheets.setdefault(what, np.zeros((2048, 2048, 4), np.float32)); sheet[y:y + h, x:x + w] = picture((w, h), center, wide, tall, -flat, up)
            if letter in edges: ex, ey, ew, eh = edges[letter]; deep = max(high[2] - low[2], wide * 0.2) * 1.02; level = center + flat * (low[2] + high[2]) / 2; sheet[ey:ey + eh, ex:ex + ew] = picture((ew, eh), level, wide, deep, up, flat)
        for o in parts: bpy.data.objects.remove(o)
        # The photograph bends as the twig does.
        def sheet_of(rows):
            corners = []
            for v in np.linspace(0, 1, rows):
                for u in (0, 1):
                    at = np.array([(u - 0.5) * wide, (v - 0.5) * tall]); near = np.exp(-(((q[:, :2] - (low[:2] + high[:2]) / 2 - at) / (np.array([wide, tall]) * 0.35)) ** 2).sum(1)); corners.append((center + along * at[0] + up * at[1] + flat * (q[:, 2] * near).sum() / near.sum(), ((x + u * w) / 2048, (y + v * h) / 2048)))
            order = [i for r in range(rows - 1) for i in (r * 2, r * 2 + 1, r * 2 + 3, r * 2, r * 2 + 3, r * 2 + 2)]
            if letter in edges:
                ex, ey, ew, eh = edges[letter]; first = len(corners); order += [first + i for i in (0, 1, 3, 0, 3, 2)]
                for v in (0, 1):
                    for u in (0, 1): corners.append((level + along * (u - 0.5) * wide + flat * (v - 0.5) * deep, ((ex + u * ew) / 2048, (ey + v * eh) / 2048)))
            return np.array([corners[i][0] for i in order]), np.array([corners[i][1] for i in order])
        turn, move = copies(whole, p, used); print("BT twig", letter, len(turn), "%.2f x %.2f x %.2f" % (wide, tall, high[2] - low[2]), "foot at", (((-middle) @ np.stack([along, up, flat], 1) - low) / (high - low)).round(2))
        # Every twig hangs a little to one side or the other, and in the narrow tree, mirrored, they are smaller.
        way = middle / np.linalg.norm(middle); a = rng.uniform(-0.6, 0.6, len(turn)); k = np.array([[0, -way[2], way[1]], [way[2], 0, -way[0]], [-way[1], way[0], 0]]); turn = turn @ (np.eye(3) + np.sin(a)[:, None, None] * k + (1 - np.cos(a))[:, None, None] * (k @ k))
        if slim: move = move * [-0.5, 0.5, 0.85]; turn = turn * 0.62; turn[:, 0] *= -1; stay = move[:, 2] > 5.0; turn, move = turn[stay], move[stay]
        # The small twigs are mostly hidden behind the large ones.
        if letter in "cde": stay = rng.random(len(turn)) < 0.6; turn, move = turn[stay], move[stay]
        first = sum(len(f) for f in kept); kept.append(move)
        for soups, (shape, uv), part in ((leaves, sheet_of(3 if letter == "a" else 2), 1.0), (light, sheet_of(2), 0.45 if letter in "ab" else 0.0)):
            some = np.where(rng.random(len(turn)) < part)[0]
            if not len(some): continue
            placed = np.einsum("nij,kj->nki", turn[some], shape * (1.0 if part == 1.0 else 1.3)) + move[some][:, None]; s = Soup(placed, np.zeros_like(placed), np.tile(uv, (len(some), 1))); s.piece = np.repeat(some, len(shape) // 3) + first; soups.append(s)
    for what, sheet in sheets.items(): write(name + "_leaves" + ("_normal" if what == "normal" else ""), sheet)
    piece = np.concatenate([s.piece for s in leaves]); leaves = heap(leaves); far = np.concatenate([s.piece for s in light]); light = heap(light); light.piece = far
    branches, trunk = bpy.data.objects[scan + "_geometry_nodes"], bpy.data.objects[scan + "_trunk_LOD1"]; trunk.matrix_world = Matrix.Identity(4); ways = strands(branches); print("BT strands", len(ways))
    if slim:
        # A tree that grew among others: narrow, tall, mirrored so that it does not repeat the wide one, and without low twigs.
        ways = [(w * [-0.5, 0.5, 0.85], r * 0.6) for w, r in ways]; trunk.data.vertices.foreach_set("co", (points(trunk) * [-0.5, 0.5, 0.85]).astype(np.float32).ravel()); trunk.data.flip_normals(); trunk.data.update()
    bark, look = maps + "_branches_%s_1k.png", out + "/" + name + "_leaves%s.png"; whole = read(trunk)[0]
    finish(name, [("trunk", maps + "_trunk_%s_1k.png", simpler(whole, 5000), simpler(whole, 1200), simpler(whole, 400)), ("bark", bark, tubes(ways, 4, 0.004, 0.05, 0.3), tubes(ways, 3, 0.014, 0.15, 0.7), tubes([w for w in ways if w[1].max() > 0.03], 3, 0.02, 0.3))], leaves, piece, look, pixels, 0.45, 0.25, light)

# A bush and a sapling: stems of a scanned shrub, photographed from two sides, out of the ground or out of a thin trunk.
def bush():
    bpy.ops.wm.open_mainfile(filepath="%s/shrub_04/shrub_04.blend" % folder, load_ui=False, use_scripts=False); maps = "%s/shrub_04/textures/shrub_04" % folder; stems = []; sheets = {}
    for k, letter in enumerate("abcd"):
        o = bpy.data.objects["shrub_04_%s_LOD0" % letter]; o.matrix_world = Matrix.Identity(4); s = read(o)[0]; p = s.p.reshape(-1, 3); foot = p[p[:, 2] < np.percentile(p[:, 2], 3)].mean(0); foot[2] = p[:, 2].min(); s.p = s.p - foot; p = s.p.reshape(-1, 3)
        part = build("stem", s, material("stem", maps + "_%s_1k.png")); part.data.materials[0]["leafy"] = True; size = max(p[:, 2].max(), np.abs(p[:, :2]).max() * 2) * 1.02; corners, uv = [], []
        for x in bpy.context.scene.objects: x.hide_render = x is not part
        for view, (look, side) in enumerate((((0, 1, 0), (1, 0, 0)), ((-1, 0, 0), (0, 1, 0)))):
            for what in ("colour", "normal"):
                dress([part], what); bpy.context.scene["raw"] = what == "normal"; sheets.setdefault(what, np.zeros((1024, 2048, 4), np.float32))[view * 512:view * 512 + 512, k * 512:k * 512 + 512] = picture((512, 512), (0, 0, size / 2), size, size, look, (0, 0, 1))
            for u, v in ((0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)): corners.append(np.array(side) * (u - 0.5) * size + np.array([0, 0, v * size])); uv.append(((k + u) / 4, (view + v) / 2))
        bpy.data.objects.remove(part); stems.append((np.array(corners) / size, np.array(uv)))
    for what, sheet in sheets.items(): write("bush_leaves" + ("_normal" if what == "normal" else ""), sheet)
    for plant, many, tall in (("bush", 22, 0.0), ("sapling", 40, 3.6)):
        soups = []; trunk = np.array([[0, 0, -0.2], [0.05, 0.02, tall * 0.35], [-0.04, 0.08, tall * 0.7], [0.03, 0.05, tall]])
        for i in range(many):
            shape, uv = stems[i % 4]; high = (i + 0.5) / many; a = i * 2.4 + rng.uniform(-0.3, 0.3); lift = rng.uniform(0.6, 1.45) if not tall else rng.uniform(0.2, 0.7) + high * 0.7; size = rng.uniform(0.7, 1.35) if not tall else rng.uniform(0.9, 1.25) * (1.0 - 0.4 * high)
            goal = np.array([math.cos(a) * math.cos(lift), math.sin(a) * math.cos(lift), math.sin(lift)]); foot = np.array([rng.normal(0, 0.16), rng.normal(0, 0.16), -0.05]) if not tall else np.array([np.interp(0.9 + high * (tall - 0.9), trunk[:, 2], trunk[:, k]) for k in range(3)])
            turn = frame(goal, np.array([0, 0, 1.0]), rng.uniform(0, math.pi)) @ frame(np.array([0, 0, 1.0]), np.array([0, 1.0, 0])).T; s = Soup(shape @ turn.T * size + foot, np.zeros_like(shape), uv); s.piece = np.full(len(s.p), i); soups.append(s)
        wood = [("bark", folder + "/jacaranda_tree/textures/jacaranda_tree_branches_%s_1k.png", tubes([(trunk, np.array([0.035, 0.03, 0.022, 0.01]))], 5, 0.004, 0.01))] if tall else []
        finish(plant, wood, heap(soups), np.concatenate([s.piece for s in soups]), out + "/bush_leaves%s.png", (192, 192) if not tall else (192, 320), 0, 0.3)

# Plants of the floor, gathered in a clump of the given width, and their photographs; how: object, times, size.
def clump(name, how, wide, pixels, share):
    parts = []
    for prefix, times, size in how:
        o = bpy.data.objects[prefix]; o.matrix_world = Matrix.Identity(4); soup = read(o)[0]; soup = simpler(soup, int(len(soup.p) * share)); flat = soup.p.reshape(-1, 3); foot = flat[flat[:, 2] < np.percentile(flat[:, 2], 6)].mean(0); foot[2] = flat[:, 2].min()
        for _ in range(times):
            a = rng.uniform(0, math.tau); turn = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]); r = wide / 2 * math.sqrt(rng.random()) if len(how) > 1 or times > 1 else 0.0; b = rng.uniform(0, math.tau)
            p = (soup.p - foot) @ turn.T * size * rng.uniform(0.75, 1.2) + [r * math.cos(b), r * math.sin(b), 0]; part = Soup(p, soup.n, soup.uv); part.tone = np.full(len(p), np.clip(rng.normal(0.9, 0.07), 0.7, 1.0)); parts.append(part)
    s = Soup(np.concatenate([q.p for q in parts]), np.concatenate([q.n for q in parts]), np.concatenate([q.uv for q in parts])); s.tone = np.concatenate([q.tone for q in parts])
    s.open = 0.35 + 0.65 * np.clip(s.p[..., 2] / s.p[..., 2].max() * 1.4, 0, 1); way = s.p * [1, 1, 0.5] / max(wide, np.abs(s.p).max()) + [0, 0, 0.8]; face = np.cross(s.p[:, 1] - s.p[:, 0], s.p[:, 2] - s.p[:, 0]); face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-9)
    back = face[:, 2] < 0
    for a in (s.p, s.uv, way, s.open): a[back] = a[back][:, ::-1]
    face[back] *= -1; s.n = way + face[:, None, :] * 0.5; leaf = material("leaves", out + "/" + name + "%s.png"); leaf["leafy"] = True; whole = [build("leaves", s, leaf)]; export(name + "_near", whole); photographs(name, whole, pixels)

def floor():
    def scene(scan): bpy.ops.wm.open_mainfile(filepath="%s/%s/%s.blend" % (folder, scan, scan), load_ui=False, use_scripts=False); return "%s/%s/textures/%s" % (folder, scan, scan)
    def leaf(name, maps, diff, alpha): sheet = pixels_of(maps + diff); sheet[..., 3] = pixels_of(maps + alpha)[..., 0]; write(name, sheet)
    maps = scene("fern_02"); leaf("fern", maps, "_diff_1k.png", "_alpha_1k.png"); clump("fern", [("fern_02_b", 1, 1.0)], 0.0, (192, 96), 0.4)
    maps = scene("nettle_plant"); leaf("nettle", maps, "_diff_1k.png", "_alpha_1k.png")
    clump("nettle", [("nettle_plant_tall_a_LOD3", 2, 4.0), ("nettle_plant_tall_b_LOD3", 2, 4.0), ("nettle_plant_medium_a_LOD3", 1, 4.0)], 0.9, (160, 128), 0.45)
    maps = scene("celandine_01"); leaf("celandine", maps, "_diff_1k.png", "_alpha_1k.png"); clump("celandine", [("celandine_01_%s_LOD2" % k, 2, 1.3) for k in "abcde"], 1.1, (192, 64), 0.45)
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

if job in ("floor", "bush"): globals()[job](); sys.exit()
scan = "jacaranda_tree" if job in ("broad", "slim") else FIRS[job][0]
bpy.ops.wm.open_mainfile(filepath="%s/%s/%s.blend" % (folder, scan, scan), load_ui=False, use_scripts=False)
if job in ("broad", "slim"):
    broad(job, scan, *((512, 448), False) if job == "broad" else ((384, 512), True)); sys.exit()
scan, source, middle, pixels = FIRS[job]; o = bpy.data.objects[source]; maps = "%s/%s/textures/" % (folder, scan); o.matrix_world = Matrix.Identity(4)
kinds = [m.name.replace(scan + "_", "") for m in o.data.materials]; wood = []
for i, kind in enumerate(kinds):
    if "twig" in kind: leaves, corner = read(o, [i]); look = maps + "%s_%s_%%s_1k.png" % (scan, kind); continue
    s, at = read(o, [i]); picture_ = maps + "%s_%s_%%s_1k.png" % (scan, kind.replace("dead_branches", "bark").replace("_dead", ""))  # the dead branches have no picture of their own
    if "trunk" in kind: wood.append(("trunk", picture_, simpler(s, 2600), simpler(s, 600), simpler(s, 200)))
    else: ways = rods(s, at); print("BT rods", kind, len(ways)); wood.append(("bark", picture_, tubes(ways, 3, 0.004, 0.01), tubes(ways, 3, 0.012, 0.06), None))
finish(job, wood, leaves, islands(corner), look, pixels, middle, 0.35)
# The young ones share the twigs of the grown.
if job == "fir_a":
    sheet = pixels_of(look % "diff"); sheet[..., 3] = pixels_of(look % "alpha")[..., 0]; write("fir_leaves", sheet)
