# Replaces the hand-painted textures of the kits with photographed materials, keeping the layout of each sheet.
# Run once after textures.gd, whose furniture and suit it reads and overwrites.
# blender -b -P tools/scans.py -- <PACKS> <project> [houses|furniture|fabrics|suit]
import bpy, sys
import numpy as np
packs, project, job = sys.argv[-3:]
kit = packs + "/x_medieval-village-megakit/Medieval Village MegaKit[Standard]/glTF/T_"
rng = np.random.default_rng(4)


def load(path, size=1024):
    image = bpy.data.images.load(path)
    w, h = image.size
    data = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(data)
    bpy.data.images.remove(image)
    data = data.reshape(h, w, 4)[::-1, :, :3]
    n = min(w, h) // size
    if n > 1:
        data = data[:size * n, :size * n].reshape(size, n, size, n, 3).mean((1, 3))
    elif (h, w) != (size, size):
        data = data[(np.arange(size) * h / size).astype(int)][:, (np.arange(size) * w / size).astype(int)]
    return data


def scan(name, size=1024):
    return [load("%s/ph/%s_%s.jpg" % (packs, name, part), size) for part in ["diff", "nor", "rough"]]


def save(data, path):
    size = data.shape[0]
    image = bpy.data.images.new("out", size, size)
    out = np.ones((size, size, 4), np.float32)
    out[..., :3] = np.clip(data if data.ndim == 3 else data[..., None], 0, 1)
    image.pixels.foreach_set(out[::-1].ravel())
    image.filepath_raw = "%s/%s.webp" % (project, path)
    image.file_format = "WEBP"
    image.save(quality=92)
    bpy.data.images.remove(image)


def light(data):
    return data @ np.array([0.3, 0.59, 0.11], np.float32)


def blur(data, radius):
    if data.ndim == 3:
        return np.dstack([blur(data[..., i], radius) for i in range(3)])
    f = np.fft.fftfreq(data.shape[0])[:, None] ** 2 + np.fft.rfftfreq(data.shape[1])[None] ** 2
    return np.fft.irfft2(np.fft.rfft2(data) * np.exp(-2 * (np.pi * radius) ** 2 * f), data.shape).astype(np.float32)


# The painted sheet only lends its dark joints; its strokes of light are dropped.
def joints(painted, floor=0.4):
    l = light(painted)
    return np.clip(blur(l, 1.5) / np.maximum(blur(l, 40), 0.02) * 1.05, floor, 1.0)[..., None]


# Colour of a scan with a new mean, and its contrast changed.
def tone(data, mean, contrast=1.0, saturation=1.0):
    grey = light(data)[..., None]
    data = grey + (data - grey) * saturation
    return np.array(mean, np.float32) * np.maximum(1 + (data / data.mean((0, 1)) - 1) * contrast, 0)


def quarter(part):
    colour, normal, rough = [np.rot90(p) for p in part]
    normal = np.dstack([1 - normal[..., 1], normal[..., 0], normal[..., 2]])
    return [colour, normal, rough]


def relief(painted, scanned, own=0.6, detail=1.0):
    n = (blur(painted, 1.2) - 0.5) * 2 * own + (scanned - 0.5) * 2 * detail
    n[..., 2] = 1
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


# Copies rows of one surface into another: v from a to b.
def put(sheet, part, a, b, shift=0):
    size = sheet[0].shape[0]
    rows = slice(int(a * size), int(b * size))
    n = rows.stop - rows.start
    take = (np.arange(n) + shift) % size
    for target, source in zip(sheet, part):
        target[rows] = source[take]


def houses():
    v = np.arange(1024)[:, None] / 1024
    u = np.arange(1024)[None] / 1024
    out = {}
    out["plaster"] = scan("grey_plaster_02")
    out["plaster"][0] = tone(out["plaster"][0], [0.66, 0.6, 0.5], 0.75, 0.8)
    out["uneven_brick"] = scan("stone_wall")
    out["uneven_brick"][0] = tone(out["uneven_brick"][0], [0.47, 0.45, 0.4], 1.1, 0.8)
    slate = scan("rustic_stone_wall_02")
    slate[0] = tone(slate[0], [0.46, 0.43, 0.38], 1.05, 0.75)
    out["brick"] = slate
    smooth = scan("grey_plaster_02")
    smooth[0] = tone(smooth[0], [0.4, 0.39, 0.37], 0.7, 0.5)

    painted = load(kit + "RockTrim_BaseColor.png")
    trim = [p.copy() for p in slate]
    put(trim, smooth, 0.33, 0.58)
    trim[0][int(0.33 * 1024):int(0.58 * 1024)] *= joints(painted)[int(0.33 * 1024):int(0.58 * 1024)]
    out["rock_trim"] = trim

    wood = quarter(scan("rough_wood"))
    pale, dark = [[p.copy() for p in wood] for _ in range(2)]
    pale[0] = tone(wood[0], [0.36, 0.29, 0.22], 1.0, 1.0)
    dark[0] = tone(wood[0], [0.22, 0.165, 0.12], 1.0, 1.0)
    painted = load(kit + "WoodTrim_BaseColor.png")
    trim = [p.copy() for p in pale]
    put(trim, dark, 0.31, 0.62, 500)
    put(trim, smooth, 0.79, 1.0)
    band = slice(int(0.62 * 1024), int(0.79 * 1024))
    trim[0][band] *= joints(painted, 0.3)[band]
    normal = load(kit + "WoodTrim_Normal.png")
    trim[1][band] = relief(normal, trim[1])[band]
    # Bands end in a dark edge, as beams do.
    for edge in [0.0, 0.31, 0.62, 0.79]:
        trim[0] *= (1 - 0.35 * np.exp(-((v - edge) / 0.006) ** 2))[..., None]
    out["wood_trim"] = trim

    # Roof: six by four fired tiles, each from a different batch.
    painted = load(kit + "RoundTiles_BaseColor.png")
    green = np.clip((painted[..., 1] - painted[..., 0]) * 6, 0, 1)
    clay, clay_normal, clay_rough = scan("rust_coarse_01")
    grain = light(clay)
    grain = (grain / blur(grain, 30))[..., None]
    column = np.floor(u * 6).astype(int) % 6
    row = np.floor((v - 0.125 - 0.03 * (2 * (u * 6 % 1) - 1) ** 2) * 4).astype(int) % 4
    batch = np.array([[0.40, 0.235, 0.165], [0.45, 0.27, 0.19], [0.35, 0.215, 0.16], [0.43, 0.29, 0.215], [0.31, 0.205, 0.165]], np.float32)
    colour = (batch[rng.integers(0, 5, (4, 6))] * rng.uniform(0.88, 1.12, (4, 6, 1)))[row, column]
    dirt = blur(rng.standard_normal((1024, 1024)).astype(np.float32), 25)
    dirt = np.clip(dirt / dirt.std() * 0.5 + 0.2, 0, 1)[..., None]
    shade = light(painted) * (1 - green) + blur(light(painted), 20) * green
    shade = np.clip(blur(shade, 1.5) / shade.mean(), 0.3, 1.12)[..., None]
    colour = colour * (1 + (grain - 1) * 0.9) * shade
    colour = colour * (1 - dirt * 0.45) + np.array([0.23, 0.22, 0.17]) * dirt * 0.45 * shade
    moss = blur(green, 3)[..., None] * 0.7
    colour = colour * (1 - moss) + np.array([0.17, 0.19, 0.09]) * grain * moss
    out["round_tiles"] = [colour, relief(load(kit + "RoundTiles_Normal.png"), clay_normal, 0.9, 0.8), clay_rough * 0.3 + 0.65]

    iron, iron_normal, iron_rough = scan("rust_coarse_01")
    out["ornaments"] = [tone(iron, [0.2, 0.185, 0.17], 0.9, 0.45) * joints(load(kit + "MetalOrnaments_BaseColor.png")), iron_normal, iron_rough * 0.4 + 0.35]
    for name, (colour, normal, rough) in out.items():
        save(colour, "props/textures/" + name)
        save(normal, "props/textures/%s_normal" % name)
        save(light(rough), "props/textures/%s_rough" % name)


# The colour stays, flattened; the surface comes from the real material. Several repeats fill the sheet.
def dress(names, sheet, size, wooden=False):
    base = "%s/models/textures/" % project
    orm = load(base + sheet + "_orm.webp", size)
    normal = load(base + sheet + "_normal.webp", size)
    metal = np.clip(blur(orm[..., 2], 1.5) * 1.6 - 0.3, 0, 1)[..., None]
    def repeat(part, times):
        return [np.tile(p, (times, times, 1)) for p in part]
    linen = repeat(scan("rough_linen", size // 4), 4)
    iron = scan("rust_coarse_01", size)
    hide = [np.tile(load("%s/ph/brown_leather_%s.jpg" % (packs, p), size // 2), (2, 2, 1)) for p in ["nor", "rough"]]
    plank = quarter(scan("rough_wood", size))
    first = load(base + names[0] + ".webp", size)
    high, low = first.max(2), first.min(2)
    # Straw, gold and parchment are lighter than any wood here.
    brown = (light(first) < 0.42) & (first[..., 0] > first[..., 1] * 1.12) & (first[..., 1] > first[..., 2] * 1.05)
    if wooden:
        solid = blur((brown & (high > 0.08)).astype(np.float32), 2)[..., None]
        leather = np.zeros_like(solid)
    else:
        solid = np.zeros_like(metal)
        leather = np.clip((0.9 - blur(orm[..., 1], 2)) * 12, 0, 1)[..., None] * (1 - metal)
    solid = solid * (1 - metal)
    woven = 1 - np.clip(metal + leather + solid, 0, 1)

    def fine(data, radius, strength):
        l = light(data)
        return 1 + (np.clip(l / np.maximum(blur(l, radius), 0.02), 0.4, 1.8)[..., None] - 1) * strength
    # Leather has no photograph of its own: its creases are read from the relief.
    crease = 1 - 1.6 * np.abs(hide[0][..., :2] - 0.5).sum(2, keepdims=True)
    grain = metal * fine(iron[0], 40, 0.35) + leather * crease * fine(iron[0], 60, 0.5) + woven * fine(linen[0], 30, 1.3) + solid
    surface = metal * iron[1] + leather * hide[0] + woven * linen[1] + solid * plank[1]
    mean = lambda d: light(d)[..., None] / light(d).mean()
    worn = metal * mean(iron[2]) + leather * mean(hide[1]) + woven + solid * mean(plank[2])
    for name in names:
        paint = load(base + name + ".webp", size)
        flat = blur(paint, 1.5 * size / 1024)
        if sheet == "trim_cloth":
            # Wide strokes too, except on the drawings in the corner.
            drawings = flat[size // 2:, :size * 5 // 8].copy()
            flat = blur(paint, 6)
            flat[size // 2:, :size * 5 // 8] = drawings
        grey = light(flat)[..., None]
        # Paint is brighter and purer than cloth, leather or iron.
        flat = grey + (flat - grey) * (0.72 * (1 - metal) + 0.55 * metal)
        colour = np.where(metal > 0.5, np.minimum(flat, 0.62) * (0.5 if sheet == "trim_metal" else 0.9), flat) * grain
        timber = tone(plank[0], [0.27, 0.195, 0.135], 1.0, 1.1) * joints(paint, 0.35)
        save(colour * (1 - solid) + timber * solid, "models/textures/" + name)
    save(relief(normal, surface, 0.8, 0.9), "models/textures/%s_normal" % sheet)
    orm[..., 1] = np.clip(orm[..., 1:2] * worn, 0.12, 1)[..., 0]
    save(orm, "models/textures/%s_orm" % sheet)


# Undyed cloth and leather for the garments of people.py; as there, the mean is 0.6.
def fabrics():
    for name, source in [("linen", "rough_linen"), ("wool", "hessian_230")]:
        colour, normal, _ = scan(source)
        l = light(colour)
        l = 0.6 * (1 + (l / np.maximum(blur(l, 60), 0.02) - 1) * (0.8 if name == "linen" else 0.45))
        save(l, "models/textures/fabric_" + name)
        save(normal, "models/textures/fabric_%s_normal" % name)
    relief = load("%s/ph/brown_leather_nor.jpg" % packs)
    save(0.6 * (1.03 - np.abs(relief[..., :2] - 0.5).sum(2)), "models/textures/fabric_leather")
    save(relief, "models/textures/fabric_leather_normal")


if job == "houses":
    houses()
elif job == "fabrics":
    fabrics()
elif job == "suit":
    dress(["ranger_hero"], "ranger", 2048)
else:
    for name in ["props", "metal", "furniture", "cloth"]:
        dress(["trim_" + name], "trim_" + name, 1024, name != "cloth")
