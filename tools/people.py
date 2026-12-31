# Builds realistic people from MakeHuman data (base mesh, shapes and weights of the MPFB extension, CC0) and its CC0 asset packs.
# Each one becomes <out>/<name>.glb on the skeleton of the animations, plus <name>.json with its materials; characters.gd does the rest.
# blender -b -P tools/people.py -- <PACKS> <project> <out> [names]
import bpy, glob, gzip, importlib, json, os, struct, sys
import numpy as np
from mathutils.kdtree import KDTree
packs, project, out, *names = sys.argv[sys.argv.index("--") + 1:]
sys.path.insert(0, project + "/tools")
from cast import PEOPLE
mpfb = importlib.import_module("bl_ext.blender_org.mpfb.services")
DATA = os.path.join(os.path.dirname(os.path.dirname(mpfb.__file__)), "data")
BODY = 13380


# --- MakeHuman data: decimetres, Y up, looking along +Z

def read_obj(path):
    points, uvs, faces, corners = [], [], [], []
    for line in open(path, errors="replace"):
        w = line.split()
        if not w:
            continue
        if w[0] == "v":
            points.append([float(x) for x in w[1:4]])
        elif w[0] == "vt":
            uvs.append([float(x) for x in w[1:3]])
        elif w[0] == "f":
            ids = [c.split("/") for c in w[1:]]
            for i in range(1, len(ids) - 1):
                tri = [ids[0], ids[i], ids[i + 1]]
                faces.append([int(c[0]) - 1 for c in tri])
                corners.append([int(c[1]) - 1 if len(c) > 1 and c[1] else 0 for c in tri])
    return np.array(points), np.array(uvs or [[0, 0]]), np.array(faces), np.array(corners)


BASE, BASE_UV, BASE_FACES, BASE_CORNERS = read_obj(DATA + "/3dobjs/base.obj")
RIG = json.load(open(DATA + "/rigs/standard/rig.game_engine.json"))
GROUPS = json.load(open(DATA + "/mesh_metadata/basemesh_vertex_groups.json"))
MODEL = json.load(open(glob.glob(packs + "/x_universal-base-characters/*/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf")[0]))
JOINTS = MODEL["skins"][0]["joints"]
BONES = [MODEL["nodes"][j]["name"] for j in JOINTS]
PARENT = [next((p for p, q in enumerate(JOINTS) if j in MODEL["nodes"][q].get("children", [])), -1) for j in JOINTS]


def target(name):
    found = glob.glob(DATA + "/targets/**/%s.target.gz" % (name if name.startswith("units/") else name.split("/")[-1]), recursive=True)
    move = np.zeros_like(BASE)
    for line in gzip.open(found[0], "rt"):
        w = line.split()
        if len(w) == 4 and w[0] != "#":
            move[int(w[0])] = [float(x) for x in w[1:]]
    return move


def quaternion(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def rest():
    turn, place = [], []
    for i, j in enumerate(JOINTS):
        node = MODEL["nodes"][j]
        r, t = quaternion(node.get("rotation", [0, 0, 0, 1])), np.array(node.get("translation", [0, 0, 0]), float)
        p = PARENT[i]
        turn.append(r if p < 0 else turn[p] @ r)
        place.append(t if p < 0 else place[p] + turn[p] @ t)
    return np.array(turn), np.array(place)


TURN, PLACE = rest()


def weights():
    w = np.zeros((len(BASE), len(BONES)))
    for bone, pairs in json.load(open(DATA + "/rigs/standard/weights.game_engine.json"))["weights"].items():
        for v, x in pairs:
            w[v, BONES.index({"head": "Head", "Root": "root"}.get(bone, bone))] += x
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


WEIGHTS = weights()


def shape(person):
    macro = mpfb.TargetService.get_default_macro_info_dict()
    macro.update({k: person[k] for k in ["gender", "age", "muscle", "weight", "proportions", "height", "cupsize", "firmness"] if k in person})
    macro["race"] = dict.fromkeys(["asian", "caucasian", "african"], 0.0) | person.get("race", {"caucasian": 1.0})
    points = BASE.copy()
    for name, x in mpfb.TargetService.calculate_target_stack_from_macro_info_dict(macro):
        points += target(name) * x
    for name, x in person.get("face", {}).items():
        for full in (["l-" + name, "r-" + name] if name.startswith(("eye-", "cheek-", "ear-")) else [name]):
            points += target(full) * x
    return points


# What the face can do; puppet.gd mixes them.
FACE = {
    "blink": {"eye-left-closure": 1, "eye-right-closure": 1},
    "open": {"mouth-open": 0.55},
    "round": {"mouth-pursing": 0.8, "mouth-open": 0.2},
    "joy": {"mouth-corner-puller": 0.9, "eye-left-slit": 0.25, "eye-right-slit": 0.25, "eyebrows-left-up": 0.2, "eyebrows-right-up": 0.2},
    "stern": {"eyebrows-left-down": 0.9, "eyebrows-right-down": 0.9, "mouth-compression": 0.3, "eye-left-slit": 0.2, "eye-right-slit": 0.2},
    "sorrow": {"eyebrows-left-inner-up": 1, "eyebrows-right-inner-up": 1, "mouth-depression": 0.6},
}


def expressions(points, person):
    race = max(person.get("race", {"caucasian": 1}).items(), key=lambda r: r[1])[0]
    return {name: points + sum(target("units/%s/%s" % (race, unit)) * x for unit, x in units.items()) for name, units in FACE.items()}


# --- from the pose of MakeHuman to the T of the animations

def least_turn(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


def frame(a, b):
    x = a / np.linalg.norm(a)
    z = np.cross(x, b)
    z /= np.linalg.norm(z)
    return np.column_stack([x, np.cross(z, x), z])


def pose(points):
    at = {}
    for bone, info in RIG.items():
        a, b = GROUPS[info["head"]["cube_name"]][0]
        at[{"head": "Head", "Root": "root"}.get(bone, bone)] = points[a:b + 1].mean(0)
    to = dict(zip(BONES, PLACE))
    # The animations bend the back where their own skeleton does: with other pivots the same turns make everybody stoop.
    back, theirs = at["neck_01"] - at["pelvis"], to["neck_01"] - to["pelvis"]
    for bone in ["spine_01", "spine_02", "spine_03"]:
        at[bone] = at["pelvis"] + least_turn(theirs, back) @ (to[bone] - to["pelvis"]) * np.linalg.norm(back) / np.linalg.norm(theirs)
    turns = [np.eye(3)] * len(BONES)
    new = [np.zeros(3)] * len(BONES)
    for i, bone in enumerate(BONES):
        p = PARENT[i]
        if bone in at:
            new[i] = at[bone] if p < 0 or BONES[p] == "root" else new[p] + turns[p] @ (at[bone] - at[BONES[p]])
        else:
            new[i] = new[p] + (PLACE[i] - PLACE[p]) * 10
        base, side = bone[:-2], bone[-2:]
        following = {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}.get(base)
        for finger in ["thumb", "index", "middle", "ring", "pinky"]:
            if base in [finger + "_01", finger + "_02"]:
                following = finger + "_0%d" % (int(base[-1]) + 1)
        turns[i] = turns[p] if p >= 0 and base not in ["thigh"] else np.eye(3)
        if base == "hand":
            turns[i] = frame(to["middle_01" + side] - to[bone], to["index_01" + side] - to["pinky_01" + side]) @ frame(at["middle_01" + side] - at[bone], at["index_01" + side] - at["pinky_01" + side]).T
        elif base == "foot":
            # Soles stay flat: the foot only turns to point ahead.
            ahead = at["ball" + side] - at[bone]
            turns[i] = least_turn(np.array([ahead[0], 0, ahead[2]]), np.array([0, 0, 1.0]))
        elif base == "ball":
            turns[i] = turns[p]
        elif following:
            way = at[following + side] - at[bone]
            turns[i] = least_turn(turns[i] @ way, to[following + side] - to[bone]) @ turns[i]
    # The forearm takes half of the twist of the wrist, as real ones do.
    for side in ["_l", "_r"]:
        arm, hand = BONES.index("lowerarm" + side), BONES.index("hand" + side)
        axis = to["hand" + side] - to["lowerarm" + side]
        axis /= np.linalg.norm(axis)
        twist = turns[hand] @ turns[arm].T
        sine = np.array([twist[2, 1] - twist[1, 2], twist[0, 2] - twist[2, 0], twist[1, 0] - twist[0, 1]]) @ axis / 2
        angle = np.arctan2(sine, (np.trace(twist) - 1) / 2) * 0.5
        k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
        turns[arm] = (np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k) @ turns[arm]
    old = np.array([at.get(b, new[i]) for i, b in enumerate(BONES)])
    return np.array(turns), old, np.array(new)


def skin(points, w, rig):
    turns, old, new = rig
    moved = np.einsum("bij,vbj->vbi", turns, points[:, None] - old[None]) + new[None]
    return (moved * w[..., None]).sum(1)


# --- garments, hair and eyes

class Piece:
    def __init__(self, asset):
        found = [f for f in glob.glob(packs + "/mh/x_*/*/%s/*.mhclo" % asset)]
        path = found[0]
        self.folder = os.path.dirname(path)
        text = open(path, errors="replace").read()
        # The site calls everything CC0, but a few files say otherwise inside.
        head = text[:2500].lower().replace("cc-0", "cc0")
        assert "cc0" in head and "agpl" not in head and "cc by" not in head, asset + " is not CC0"
        self.scale, self.refs, self.hidden, mode = {}, [], set(), ""
        for line in text.split("\n"):
            w = line.split()
            if not w or w[0].startswith("#"):
                continue
            if w[0] in ["x_scale", "y_scale", "z_scale"]:
                self.scale[w[0][0]] = (int(w[1]), int(w[2]), float(w[3]))
            elif w[0] == "obj_file":
                self.obj = read_obj(os.path.join(self.folder, w[1]))
            elif w[0] == "verts":
                mode = "v"
            elif w[0] == "delete_verts":
                mode = "d"
            elif not w[0].isdigit() and w[0] != "material":
                mode = ""
            elif mode == "v" and w[0].isdigit():
                n = [float(x) for x in w]
                self.refs.append([n[0]] * 3 + [1, 0, 0, 0, 0, 0] if len(n) == 1 else n)
            elif mode == "d" and w[0].isdigit():
                i = 0
                while i < len(w):
                    if i + 2 < len(w) and w[i + 1] == "-":
                        self.hidden.update(range(int(w[i]), int(w[i + 2]) + 1))
                        i += 3
                    else:
                        self.hidden.add(int(w[i]))
                        i += 1
        self.refs = np.array(self.refs)

    def fit(self, points):
        ids, share = self.refs[:, :3].astype(int), self.refs[:, 3:6]
        size = [abs(points[self.scale[a][0], i] - points[self.scale[a][1], i]) / self.scale[a][2] if a in self.scale else 1.0 for i, a in enumerate("xyz")]
        return (points[ids] * share[..., None]).sum(1) + self.refs[:, 6:9] * size

    def bones(self):
        ids, share = self.refs[:, :3].astype(int), np.abs(self.refs[:, 3:6])
        w = (WEIGHTS[ids] * share[..., None]).sum(1)
        return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


# Points in the same place, as on the seams of a garment, share their normal so that it does not open.
def normals(points, faces):
    n = np.zeros_like(points)
    a, b, c = points[faces].transpose(1, 0, 2)
    flat = np.cross(b - a, c - a)
    for i in range(3):
        np.add.at(n, faces[:, i], flat)
    _, same = np.unique(points.round(4), axis=0, return_inverse=True)
    whole = np.zeros_like(n)
    np.add.at(whole, same.ravel(), n)
    n = whole[same.ravel()]
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


# Pushes what is worn below to the inside of what is worn above, but not what comes out beyond its edges.
def tuck(below, above, faces, gap, reach, joined=None, free=None):
    n = normals(above, faces)
    # The middles of faces and edges too: large faces would leave points of the fabric out of reach.
    corners = [faces, faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]]
    n = np.concatenate([n] + [n[c].mean(1) for c in corners])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    above = np.concatenate([above] + [above[c].mean(1) for c in corners])
    tree = KDTree(len(above))
    for i, p in enumerate(above):
        tree.insert(p, i)
    tree.balance()
    moved = below.copy()
    for i, p in enumerate(below):
        _, near, distance = tree.find(p)
        if distance < reach and (free is None or not free[i]):
            out = (p - above[near]) @ n[near]
            if out > -gap and distance ** 2 - out ** 2 < 0.09:
                moved[i] -= n[near] * (out + gap)
    if joined is None:
        return moved
    # The fabric around follows, so that it sinks without a fold.
    _, same = np.unique(below.round(3), axis=0, return_inverse=True)
    same = same.ravel()
    a, b = same[joined[:, [0, 1, 2, 1, 2, 0]]].ravel(), same[joined[:, [1, 2, 0, 0, 1, 2]]].ravel()
    move = np.zeros((same.max() + 1, 3))
    move[same] = moved - below
    free = np.linalg.norm(move, axis=1) < 1e-9
    count = np.maximum(np.bincount(a, minlength=len(move)), 1)[:, None]
    for _ in range(16):
        total = np.zeros_like(move)
        np.add.at(total, a, move[b])
        move[free] = (total / count)[free] * 0.9
    return below + move[same]


# --- suits of Quaternius (CC0), made in the T of the animations for the body of MODEL

def read_gltf(path):
    doc = json.load(open(path))
    blob = open(os.path.join(os.path.dirname(path), doc["buffers"][0]["uri"]), "rb").read()

    def get(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        kind = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        assert v.get("byteStride", 0) in [0, wide * kind().nbytes]
        return np.frombuffer(blob, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)

    for node in doc["nodes"]:
        if "mesh" in node:
            names = [doc["nodes"][j]["name"] for j in doc["skins"][node["skin"]]["joints"]]
            for part in doc["meshes"][node["mesh"]]["primitives"]:
                at = part["attributes"]
                points = get(at["POSITION"]).astype(float)
                w = np.zeros((len(points), len(BONES)))
                for bones, share in zip(get(at["JOINTS_0"]).T, get(at["WEIGHTS_0"]).T):
                    np.add.at(w, (np.arange(len(points)), [BONES.index(names[b]) for b in bones]), share)
                yield node["name"], points, get(at["NORMAL"]).astype(float), get(at["TEXCOORD_0"]).astype(float), get(part["indices"]).reshape(-1, 3).astype(int), w


# How much thicker than its own body the suit is made, for a strong one: from one joint to another, where, and how much.
BRAWN = [("pelvis", "neck_01", 0.2, 1.0), ("pelvis", "neck_01", 0.42, 1.04), ("pelvis", "neck_01", 0.68, 1.2)]
for _side in ["_l", "_r"]:
    BRAWN += [(a + _side, b + _side, along, more) for a, b, along, more in [
        ("upperarm", "lowerarm", 0.25, 1.32), ("upperarm", "lowerarm", 0.6, 1.36), ("lowerarm", "hand", 0.3, 1.26), ("lowerarm", "hand", 0.75, 1.1),
        ("thigh", "calf", 0.35, 1.18), ("thigh", "calf", 0.7, 1.16), ("calf", "foot", 0.3, 1.15), ("calf", "foot", 0.75, 1.04)]]


# The breast of the suit, sunken on this body: forward from the collar to the belt, and more in the furrow of the middle.
# "places" are the joints, whose trunk gives the measure.
def swell(points, n, places):
    low, high = places[BONES.index("pelvis")], places[BONES.index("neck_01")]
    long = high[1] - low[1]
    x, y, z = points.T
    tall = (y - low[1] - 0.74 * long) / (0.23 * long)
    # Only the front, and not the arms.
    ahead = np.clip((z - places[BONES.index("spine_03")][2]) / (0.12 * long), 0, 1)
    broad, furrow = np.exp(-(x / (0.3 * long)) ** 4), np.exp(-(x / (0.06 * long)) ** 2)
    rise = np.exp(-tall ** 2) * ahead
    push = long * rise * (0.06 * broad + 0.03 * furrow)
    # The slope of the push turns the normals.
    dx = long * rise * (0.06 * broad * -4 * x ** 3 / (0.3 * long) ** 4 + 0.03 * furrow * -2 * x / (0.06 * long) ** 2)
    dy = push * -2 * tall / (0.23 * long)
    n = n - np.stack([dx, dy, np.zeros_like(x)], 1) * n[:, 2:]
    return points + np.stack([np.zeros_like(x), np.zeros_like(x), push], 1), n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


# Carries it to another body: joints, neck and head go to theirs, trunk and limbs take the thickness of BRAWN, and the
# space between bends smoothly, so that pieces worn one on top of another stay so.
def suit(asset, body, places):
    head = BONES.index("Head")
    _, old, _, _, _, w = max(read_gltf(glob.glob(packs + "/x_universal-base-characters/*/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf")[0]), key=lambda m: len(m[1]))
    pelvis = BONES.index("pelvis")
    size = (places[pelvis][1] - body[:, 1].min()) / PLACE[pelvis][1]
    skull, other = old[w[:, head] > 0.5], body[WEIGHTS[:len(body), head] > 0.5]

    # Four points around a limb, on the original and on the new body.
    def girth(a, b, along, more):
        a, b = BONES.index(a), BONES.index(b)
        way = PLACE[b] - PLACE[a]
        middle, long = PLACE[a] + way * along, np.linalg.norm(way)
        flesh = w[:, a] > 0.5 if a != pelvis else w[:, [i for i, bone in enumerate(BONES) if bone.startswith(("pelvis", "spine"))]].sum(1) > 0.5
        near = old[(np.abs((old - middle) @ way) < 0.1 * long * long) & flesh] - middle
        across = np.cross(way / long, [0, 0, 1.0])
        across /= np.linalg.norm(across)
        ring = np.array([side * edge(near @ side) for side in [across, np.cross(across, way / long)] for edge in [np.min, np.max]])
        return middle + ring, places[a] + (places[b] - places[a]) * along + ring * size * more

    def marks(points, w, places, skull):
        middle = (places[BONES.index("neck_01")] + places[head]) / 2
        neck = points[(np.abs(points[:, 1] - middle[1]) < 0.02 * np.ptp(skull[:, 1]) / 0.25) & (w[:, [head, BONES.index("neck_01")]].sum(1) > 0.5)]
        ring = lambda p, y: [[p[:, 0].min(), y, p[:, 2].mean()], [p[:, 0].max(), y, p[:, 2].mean()], [0, y, p[:, 2].min()], [0, y, p[:, 2].max()]]
        # With some air around.
        air = lambda r, more=0.06: np.array(r) + (np.array(r) - np.mean(r, 0)) * more * (points is body)
        return np.concatenate([places, air(ring(neck, middle[1]), 0.16), air(ring(skull, skull[:, 1].max() * 0.4 + places[head][1] * 0.6)), [[0, skull[:, 1].max() + 0.06 * (points is body), skull[:, 2].mean()]]])
    was, now = marks(old, w, PLACE, skull), marks(body, WEIGHTS[:len(body)], places, other)
    rings = [girth(*brawn) for brawn in BRAWN]
    was, now = np.concatenate([was] + [r[0] for r in rings]), np.concatenate([now] + [r[1] for r in rings])
    _, once = np.unique(was.round(4), axis=0, return_index=True)
    was, now = was[once], now[once]
    distances = lambda p: np.linalg.norm(p[:, None] - was[None], axis=2)
    bend = np.linalg.solve(distances(was), now - was * size)
    pieces = list(read_gltf(glob.glob(packs + "/x_modular-character-outfits-fantasy/*/Exports/glTF (Godot-Unreal)/Outfits/%s.gltf" % asset)[0]))
    cloth = next(p for p in pieces if p[0].endswith("_Body"))
    for name, points, n, uv, faces, w in pieces:
        if name.endswith("_Belts"):
            # They move with the cloth right under them: with bones of their own they sink in it.
            w = cloth[5][[np.linalg.norm(cloth[1] - p, axis=1).argmin() for p in points]]
        elif name.endswith("_Pauldron"):
            # It stays over the shoulder when the arm hangs, instead of turning all the way with it.
            w = np.zeros_like(w)
            w[:, [BONES.index("clavicle_l"), BONES.index("upperarm_l")]] = 0.5
        points, n = swell(points * size + distances(points) @ bend, n, places)
        if name.endswith("_Body"):
            # A low collar, that lets the neck be seen and does not touch the throat.
            axis = places[BONES.index("neck_01")]
            foot = axis[1]
            long = foot - places[pelvis][1]
            near = np.clip((points[:, 1] - foot) / (0.08 * long) + 1, 0, 1) * np.exp(-(points[:, 0] / (0.17 * long)) ** 4)
            points[:, [0, 2]] += (points[:, [0, 2]] - axis[[0, 2]]) * near[:, None] * [0.08, 0.28]
            points[:, 1] = np.minimum(points[:, 1], foot + (points[:, 1] - foot) * 0.4)
        yield name[len(asset) - 6:].strip("_"), points, n, uv, faces, w


# Neighbouring points share their bones, so that a skirt sways instead of splitting between the legs.
def smooth(w, points, faces, times):
    _, same = np.unique(points.round(3), axis=0, return_inverse=True)
    same = same.ravel()
    a = same[np.concatenate([faces[:, 0], faces[:, 1], faces[:, 2]])]
    b = same[np.concatenate([faces[:, 1], faces[:, 2], faces[:, 0]])]
    count = np.maximum(np.bincount(np.concatenate([a, b]), minlength=same.max() + 1), 1)[:, None]
    joined = np.zeros((same.max() + 1, w.shape[1]))
    joined[same] = w
    for _ in range(times):
        total = np.zeros_like(joined)
        np.add.at(total, a, joined[b])
        np.add.at(total, b, joined[a])
        joined = joined * 0.4 + total / count * 0.6
    return joined[same]


# --- textures, all in models/textures

done = set()


def load(path):
    image = bpy.data.images.load(path)
    w, h = image.size
    data = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(data)
    bpy.data.images.remove(image)
    return data.reshape(h, w, 4)[::-1]


def save(data, name, size):
    h, w = data.shape[:2]
    n = max(1, min(h, w) // size)
    data = data[:h // n * n, :w // n * n].reshape(h // n, n, w // n, n, 4).mean((1, 3))
    image = bpy.data.images.new("out", data.shape[1], data.shape[0], alpha=True)
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels.foreach_set(np.clip(data, 0, 1)[::-1].astype(np.float32).ravel())
    image.filepath_raw = "%s/models/textures/%s.webp" % (project, name)
    image.file_format = "WEBP"
    image.save(quality=90)
    bpy.data.images.remove(image)


def light(data):
    return data[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)


# Without colour and with an even brightness: the material dyes it.
def undyed(path, name, size, hairy=False):
    if name not in done:
        done.add(name)
        data = load(path)
        l = light(data)
        solid = data[..., 3] > 0.5
        if hairy:
            # Locks, without the large patches of light painted on some.
            f = np.fft.fftfreq(l.shape[0])[:, None] ** 2 + np.fft.rfftfreq(l.shape[1])[None] ** 2
            wide = np.exp(-2 * (np.pi * max(l.shape) / 40) ** 2 * f)
            blur = lambda x: np.fft.irfft2(np.fft.rfft2(x) * wide, l.shape)
            l = l / np.maximum(blur(l * solid) / np.maximum(blur(solid * 1.0), 1e-3), 0.02)
        l = np.clip(0.6 + (l / l[solid].mean() - 1) * 0.6 * (0.6 if hairy else 0.9), 0, 1)
        save(np.dstack([l, l, l, data[..., 3]]), name, size)


def complexion(path, name):
    if name not in done:
        done.add(name)
        data = load(path)
        save(data, name, 2048)
        # Pores and wrinkles, read from the photograph.
        l = light(data)[::data.shape[0] // 2048, ::data.shape[1] // 2048]
        f = np.fft.fftfreq(l.shape[0])[:, None] ** 2 + np.fft.rfftfreq(l.shape[1])[None] ** 2
        l = np.fft.irfft2(np.fft.rfft2(l) * (np.exp(-2 * (np.pi * 0.8) ** 2 * f) - np.exp(-2 * (np.pi * 9) ** 2 * f)), l.shape)
        n = np.dstack([np.roll(l, 1, 1) - np.roll(l, -1, 1), np.roll(l, -1, 0) - np.roll(l, 1, 0), np.full_like(l, 0.09)])
        n = n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5
        save(np.dstack([n, np.ones_like(l)]), name + "_normal", 2048)


# --- one person

def build(name, person):
    points = shape(person)
    faces_made = expressions(points, person)
    rig = pose(points)
    pieces, hidden, notes = [], set(), {}
    clothes = person["clothes"]
    boots = 0.0
    fitted = []
    for spec in clothes + person.get("hair", []):
        piece = Piece(spec["asset"])
        at = piece.fit(points)
        hidden |= piece.hidden
        fitted.append([spec, piece, at])
        if spec.get("part") == "boots":
            boots = at[:, 1].max()
    # Clothes are listed from the inside out.
    layers = [f for f in fitted if f[0]["part"] not in ["beard", "moustache"]]
    for i, (spec, piece, at) in enumerate(fitted):
        puff = spec.get("puff", 0.0) * 10
        if spec["part"] == "hood":
            # Only what falls on the shoulders opens, not what surrounds the face.
            puff = puff * np.clip((at[:, 1:2].min() + 1.6 - at[:, 1:2]) / 0.8, 0, 1)
        fitted[i][2] = at + normals(at, piece.obj[2]) * puff
    order = [f for f in layers if f[0]["part"] == "hair"] + [f for f in layers if f[0]["part"] != "hair"]
    for i, under in enumerate(order):
        for over in order[i + 1:]:
            loose = under[0]["part"] == "hair"
            if loose and over[0]["part"] == "hood":
                under[2] = tuck(under[2], over[2], over[1].obj[2], 0.06, 1.2, under[1].obj[2])
            elif not loose and over[0]["part"] != "hood":
                # A sleeve hangs close to the side of a bodice, but not below it: pushed inwards, it folds at the armpit.
                sleeve = under[1].bones()[:, [i for i, b in enumerate(BONES) if b.startswith(("upperarm", "lowerarm", "hand"))]].sum(1) > 0.15
                under[2] = tuck(under[2], over[2], over[1].obj[2], 0.15 if under[0]["part"] in ["trousers", "skirt"] else 0.06, 0.35 if over[0]["part"] == "bodice" else 0.7, under[1].obj[2], sleeve)
            elif loose:
                # Long hair falls over the clothes: seen from inside out, it is the hair that is pushed.
                under[2] = tuck(under[2], over[2], over[1].obj[2][:, ::-1], 0.25, 1.0, under[1].obj[2])
    figure = points
    for spec, piece, at in order:
        if spec["part"] not in ["hair", "hood"]:
            figure = tuck(figure, at, piece.obj[2], 0.05, 0.4)
    covered = np.zeros(len(BASE), bool)
    covered[[v for v in hidden if v < len(BASE)]] = True
    # Only what is joined to the head, the hands or the feet is in sight; the rest are patches that the clothes forgot to hide.
    seen = WEIGHTS[:, [i for i, b in enumerate(BONES) if b.startswith(("Head", "hand", "foot"))]].sum(1) > 0.5
    open_skin = BASE_FACES[(BASE_FACES < BODY).all(1) & ~covered[BASE_FACES].all(1)]
    for _ in range(200):
        seen[open_skin[seen[open_skin].any(1) & ~covered[open_skin].any(1)]] = True
    covered |= ~seen
    # Skin that shows stays as it is.
    bare = WEIGHTS[:, [i for i, b in enumerate(BONES) if b.startswith(("neck", "Head", "hand"))]].sum(1) > 0.3
    bare &= ~covered
    figure[bare] = points[bare]
    knee, hip = rig[1][BONES.index("calf_l")][1], rig[1][BONES.index("thigh_l")][1]

    # What is already in the T of the animations brings its own normals.
    def add(part, at, uv, faces, corners, w, material, moving=None, own=None, shift=0):
        posed = skin(at, w, rig) + shift if own is None else at
        n = normals(posed, faces) if own is None else own
        keys, back = np.unique(np.stack([faces.ravel(), corners.ravel()], 1), axis=0, return_inverse=True)
        extra = {}
        for shape_name, changed in (moving or {}).items():
            moved = skin(changed, w, rig) + shift
            extra[shape_name] = [(moved - posed)[keys[:, 0]], (normals(moved, faces) - n)[keys[:, 0]]]
        pieces.append([part, posed[keys[:, 0]], n[keys[:, 0]], uv[keys[:, 1]], back.reshape(-1, 3), w[keys[:, 0]], extra])
        notes[part] = material

    worn = list(suit(person["suit"], skin(points, WEIGHTS, rig)[:BODY], rig[2])) if "suit" in person else []

    # How far something has to go to be inside a part of the suit, of which only the outer side counts.
    def inside(at, w, part):
        if not worn:
            return 0
        _, over, _, _, faces, _ = next(p for p in worn if p[0].endswith(part))
        a, b, c = over[faces].transpose(1, 0, 2)
        middle = over[faces].mean(1) - (rig[2][BONES.index("Head")] + [0, 1, 0] if part == "Hood" else rig[2][BONES.index("neck_01")] * [1, 0, 1])
        faces = faces[(np.cross(b - a, c - a) * middle * [1, part == "Hood", 1]).sum(1) > 0]
        posed = skin(at, w, rig)
        return tuck(posed, over, faces, 0.08, 1.0) - posed

    shift = inside(figure, WEIGHTS, "_Body") * (WEIGHTS[:, [BONES.index("Head")]] < 0.5)

    body = (BASE_FACES < BODY).all(1)
    # A strip of skin goes on below the edges of the clothes, so that no gap opens there.
    for _ in range(1):
        covered[np.unique(BASE_FACES[~covered[BASE_FACES].all(1)])] = False
    body &= ~covered[BASE_FACES].all(1)
    # What the clothes hide without saying so.
    under = [BONES.index(bone) for spec in clothes for bone in spec.get("hides", [])]
    if "suit" in person:
        under = [i for i, bone in enumerate(BONES) if bone not in ["Head", "neck_01"]]
    body &= ~(WEIGHTS[:, sorted(set(under))].sum(1) > 0.5)[BASE_FACES].all(1)
    if worn:
        # Below its collar the suit is closed, except for the slit of the throat.
        x, y, _ = (skin(figure, WEIGHTS, rig) + shift).T
        foot, long = rig[2][BONES.index("neck_01")][1], rig[2][BONES.index("neck_01")][1] - rig[2][BONES.index("pelvis")][1]
        body &= ~(y < foot - 0.13 * long * (np.abs(x) < 0.07 * long))[BASE_FACES].any(1)
    skin_name = person["skin"]
    folder = glob.glob(packs + "/mh/x_*/skins/%s" % skin_name)[0]
    assert not any("agpl" in open(f, errors="replace").read().lower() for f in glob.glob(folder + "/*.mhmat")), skin_name + " is not CC0"
    complexion(next(f for f in glob.glob(folder + "/*") if f.lower().endswith((".png", ".jpg")) and "normal" not in f.lower()), "face_" + skin_name)
    # The inside of the mouth is not skin: it is dark and red.
    teeth = Piece("teeth_base")
    bite = teeth.fit(points)
    low, high = bite.min(0) - [0.1, 0.06, 1.2], bite.max(0) + [0.1, 0.2, -0.02]
    middle = points[BASE_FACES].mean(1)
    # Its faces look towards the middle of the bite, those of the cheeks away from it.
    a, b, c = points[BASE_FACES].transpose(1, 0, 2)
    inward = (np.cross(b - a, c - a) * (middle - bite.mean(0))).sum(1) < 0
    mouth = body & inward & ((middle > low) & (middle < high)).all(1)
    body &= ~mouth
    moving = {k: v + figure - points for k, v in faces_made.items()}
    add("Body", figure, BASE_UV, BASE_FACES[body], BASE_CORNERS[body], WEIGHTS, {"kind": "skin", "albedo": "face_" + skin_name, "color": person.get("tone", "ffffff")}, moving, None, shift)
    add("Mouth", figure, BASE_UV, BASE_FACES[mouth], BASE_CORNERS[mouth], WEIGHTS, {"kind": "teeth", "albedo": "tongue", "color": "5a2c28"}, moving)

    for part, asset, kind in [("Eyes", "low-poly", "eye"), ("Teeth", "teeth_base", "teeth"), ("Tongue", "tongue01", "teeth"), ("Lashes", person.get("lashes", "eyelashes01"), "hair"), ("Brows", person.get("brows", "eyebrow001"), "hair")]:
        piece = Piece(asset)
        _, uv, faces, corners = piece.obj
        if part == "Eyes":
            iris = person.get("eyes", "brown")
            if iris not in done:
                done.add(iris)
                save(load(packs + "/mh/x_makehuman_system_assets/eyes/materials/%s_eye.png" % iris), "eye_" + iris, 512)
            material = {"kind": "eye", "albedo": "eye_" + iris, "color": "ffffff"}
        elif kind == "teeth":
            if part not in done:
                done.add(part)
                save(load(glob.glob(piece.folder + "/*.png")[0]), part.lower(), 512)
            material = {"kind": "teeth", "albedo": part.lower(), "color": "a89c8c" if part == "Teeth" else "8a6a64"}
        else:
            undyed(piece.folder + "/%s.png" % asset, asset, 512, True)
            material = {"kind": "hair", "albedo": asset, "color": "181210" if part == "Lashes" else person.get("hair_color", "4a3426")}
        at, moving = piece.fit(points), {k: piece.fit(v) for k, v in faces_made.items()}
        if part == "Teeth":
            # A narrower bite than the original, which came out at the corners of a smile, with the lower row behind the lip.
            lower = (at - moving["open"])[:, 1:2] > 0.05
            center = at.mean(0)
            settle = (at - center) * [-0.14, 0, 0] + np.where(lower, [0, -0.07, -0.05], [0, -0.09, -0.02])
            at, moving = at + settle, {k: v + settle for k, v in moving.items()}
        add(part, at, uv, faces, corners, piece.bones(), material, None if part == "Eyes" else moving)

    for spec, piece, at in fitted:
        _, uv, faces, corners = piece.obj
        w = piece.bones()
        if spec["part"] in ["skirt", "robe", "tunic"]:
            w = smooth(w, at, faces, 150 if spec["part"] == "skirt" else 40 if spec["part"] == "robe" else 3)
        if "hem" in spec:
            low = knee + (hip - knee) * spec["hem"]
            keep = (at[faces][:, :, 1] > low).any(1)
            near = np.unique(faces[keep])
            at[near, 1] = np.maximum(at[near, 1], low)
            # Arms hang below the hem in this pose: they are not cut.
            arm = w[:, [i for i, b in enumerate(BONES) if b.startswith(("upperarm", "lowerarm", "hand"))]].sum(1) > 0.5
            keep |= arm[faces].all(1)
            faces, corners = faces[keep], corners[keep]
        if spec.get("part") == "trousers" and boots:
            keep = (at[faces][:, :, 1] > boots - 0.4).any(1)
            faces, corners = faces[keep], corners[keep]
        part = spec["part"].capitalize()
        kind = spec.get("cloth", "own")
        color = spec.get("color", person.get("hair_color") if spec["part"] in ["hair", "beard", "moustache"] else "ffffff")
        if kind == "own":
            source = next(f for f in glob.glob(piece.folder + "/*") if f.lower().endswith((".png", ".jpg")) and not any(x in f.lower() for x in ["norm", "nrm", "spec", "bump"]))
            texture = "mh_" + spec["asset"].split("_", 1)[-1].replace("-", "_")
            hairy = spec["part"] in ["hair", "beard", "moustache"]
            undyed(source, texture, 1024, hairy)
            material = {"kind": "hair" if hairy else "own", "albedo": texture, "color": color}
            relief = [f for f in glob.glob(piece.folder + "/*") if any(x in f.lower() for x in ["-norm", "__normal"])]
            if relief:
                if texture + "_normal" not in done:
                    done.add(texture + "_normal")
                    save(load(relief[0]), texture + "_normal", 1024)
                material["normal"] = texture + "_normal"
        else:
            # Threads of the same size on every garment.
            a, b, c = at[faces].transpose(1, 0, 2) / 10
            p, q, r = uv[corners].transpose(1, 0, 2)
            area = np.linalg.norm(np.cross(b - a, c - a), axis=1).sum()
            flat = np.abs((q - p)[:, 0] * (r - p)[:, 1] - (q - p)[:, 1] * (r - p)[:, 0]).sum()
            material = {"kind": kind, "color": color, "scale": float((area / max(flat, 1e-9)) ** 0.5)}
        add(part, at, uv, faces, corners, w, material, {k: at + piece.fit(v) - piece.fit(points) for k, v in faces_made.items()} if spec["part"] in ["beard", "moustache"] else None, None, inside(at, w, "Hood") if spec["part"] == "hair" else 0)

    for part, at, n, uv, faces, w in worn:
        add(part, at, uv * [1, -1] + [0, 1], faces, faces, w, {"kind": "suit", "albedo": person["suit_texture"]}, None, n)

    # Feet on the ground and the hips at the height the animations expect.
    floor = min(p[1][:, 1].min() for p in pieces)
    turns, old, new = rig
    scale = PLACE[BONES.index("pelvis")][1] / (new[BONES.index("pelvis")][1] - floor)
    for p in pieces:
        p[1] = (p[1] - [0, floor, 0]) * scale
        for change in p[6].values():
            change[0] = change[0] * scale
    places = (new - [0, floor, 0]) * scale
    places[0] = 0
    write(name, pieces, places)
    notes["size"] = person["tall"] / (pieces[0][1][:, 1].max() + 0.0)
    json.dump(notes, open("%s/%s.json" % (out, name), "w"), indent=1)
    print("%-10s %.2f m, scale %.2f  %d triangles  %s" % (name, person["tall"], notes["size"], sum(len(p[4]) for p in pieces), " ".join(p[0] for p in pieces)))


def write(name, pieces, places):
    blob, views, accessors = bytearray(), [], []

    def store(data, kind, component, bounds=False):
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes})
        blob.extend(data.tobytes())
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(data) if kind != "SCALAR" else data.size, "type": kind})
        if bounds:
            accessors[-1] |= {"min": data.min(0).tolist(), "max": data.max(0).tolist()}
        return len(accessors) - 1

    nodes = []
    for i, bone in enumerate(BONES):
        p = PARENT[i]
        local = TURN[i] if p < 0 else TURN[p].T @ TURN[i]
        move = places[i] if p < 0 else TURN[p].T @ (places[i] - places[p])
        node = {"name": bone, "translation": move.tolist(), "rotation": MODEL["nodes"][JOINTS[i]].get("rotation", [0, 0, 0, 1])}
        children = [c for c, q in enumerate(PARENT) if q == i]
        if children:
            node["children"] = children
        nodes.append(node)
    inverse = np.zeros((len(BONES), 4, 4))
    inverse[:, 3, 3] = 1
    for i in range(len(BONES)):
        inverse[i, :3, :3] = TURN[i].T
        inverse[i, :3, 3] = -TURN[i].T @ places[i]
    skin_view = store(inverse.transpose(0, 2, 1).astype(np.float32).copy(order="C"), "MAT4", 5126)
    meshes = []
    for part, p, n, uv, faces, w, extra in pieces:
        best = np.argsort(-w, 1)[:, :4]
        share = np.take_along_axis(w, best, 1)
        share /= np.maximum(share.sum(1, keepdims=True), 1e-9)
        uv = np.column_stack([uv[:, 0], 1 - uv[:, 1]])
        primitive = {"attributes": {"POSITION": store(p.astype(np.float32), "VEC3", 5126, True), "NORMAL": store(n.astype(np.float32), "VEC3", 5126), "TEXCOORD_0": store(uv.astype(np.float32), "VEC2", 5126),
            "JOINTS_0": store(best.astype(np.uint16).copy(order="C"), "VEC4", 5123), "WEIGHTS_0": store(share.astype(np.float32).copy(order="C"), "VEC4", 5126)}, "indices": store(faces.astype(np.uint32).ravel(), "SCALAR", 5125)}
        mesh = {"name": part, "primitives": [primitive]}
        if extra:
            primitive["targets"] = [{"POSITION": store(move.astype(np.float32), "VEC3", 5126, True), "NORMAL": store(turn.astype(np.float32), "VEC3", 5126)} for move, turn in extra.values()]
            mesh |= {"weights": [0] * len(extra), "extras": {"targetNames": list(extra)}}
        nodes.append({"name": part, "mesh": len(meshes), "skin": 0})
        meshes.append(mesh)
    count = len(BONES)
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0] + list(range(count, len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accessors, "bufferViews": views,
        "buffers": [{"byteLength": len(blob)}], "skins": [{"joints": list(range(count)), "skeleton": 0, "inverseBindMatrices": skin_view}]}).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    with open("%s/%s.glb" % (out, name), "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)


os.makedirs(out, exist_ok=True)
for name in names or PEOPLE:
    build(name, PEOPLE[name])
