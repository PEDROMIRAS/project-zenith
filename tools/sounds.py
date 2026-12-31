# Prepares sounds/ from recordings: cuts them, removes rumble and hiss and gives every kind the same loudness.
# blender -b -P tools/sounds.py -- <folder with the downloaded packs> sounds
import aud, os, sys
import numpy as np
source, out = sys.argv[-2:]
RATE = 44100

files = {}
for folder, _, names in os.walk(source):
    if "__MACOSX" not in folder:
        for name in names:
            if name.lower().endswith((".wav", ".ogg", ".flac", ".mp3")):
                files.setdefault(name, os.path.join(folder, name))


def read(name, start=0.0, end=None):
    sound = aud.Sound.file(files[name])
    data, rate = sound.data().mean(1), sound.specs[0]
    data = data[int(start * rate):int(end * rate) if end else None]
    return stretch(data, rate / RATE)


# Faster and higher when above 1, as with a tape.
def stretch(data, speed):
    count = int(len(data) / speed)
    return np.interp(np.arange(count) * speed, np.arange(len(data)), data)


def band(data, low, high):
    spectrum = np.fft.rfft(data)
    f = np.fft.rfftfreq(len(data), 1 / RATE)
    gain = 1 / (1 + (low / np.maximum(f, 1)) ** 6) ** 0.5 / (1 + (f / high) ** 6) ** 0.5
    return np.fft.irfft(spectrum * gain, len(data))


def envelope(data, size=441):
    return np.sqrt(np.convolve(data ** 2, np.ones(size) / size, "same") + 1e-12)


# Drops the silence around the sound.
def trim(data, floor=0.02):
    loud = np.nonzero(envelope(data) > envelope(data).max() * floor)[0]
    return data[max(loud[0] - 220, 0):loud[-1] + 2200]


# Each separate event of a long recording, loudest first.
def events(data, gap=0.18, shortest=0.25):
    loud = envelope(data, 2205) > envelope(data, 2205).max() * 0.12
    edges = np.flatnonzero(np.diff(np.concatenate([[0], loud.astype(int), [0]])))
    parts = []
    for a, b in edges.reshape(-1, 2):
        if parts and a - parts[-1][1] < gap * RATE:
            parts[-1][1] = b
        else:
            parts.append([a, b])
    parts = [data[max(a - 400, 0):b + 1500] for a, b in parts if b - a > shortest * RATE]
    return sorted(parts, key=lambda p: -envelope(p).max())


# Loudness of the part that is heard, in dB; peaks are rounded instead of cut.
def level(data, loudness):
    e = envelope(data, 2205)
    data = data * 10 ** (loudness / 20) / np.sqrt((data[e > e.max() * 0.25] ** 2).mean())
    return np.tanh(data * 1.1) / 1.1


def fade(data, begin=0.003, end=0.06):
    a, b = int(begin * RATE), min(int(end * RATE), len(data) // 2)
    data = data.copy()
    data[:a] *= np.linspace(0, 1, a)
    data[-b:] *= np.linspace(1, 0, b) ** 2
    return data


# The end melts into the beginning so that it can repeat.
def loop(data, seconds=3.0):
    n = int(seconds * RATE)
    t = np.linspace(0, np.pi / 2, n)
    data = data.copy()
    data[:n] = data[:n] * np.sin(t) + data[-n:] * np.cos(t)
    return data[:-n]


def join(first, second, seconds=0.5):
    n = int(seconds * RATE)
    t = np.linspace(0, np.pi / 2, n)
    return np.concatenate([first[:-n], first[-n:] * np.cos(t) + second[:n] * np.sin(t), second[n:]])


def mix(*parts):
    total = np.zeros(max(int(at * RATE) + len(d) for d, at in parts))
    for d, at in parts:
        total[int(at * RATE):int(at * RATE) + len(d)] += d
    return total


def write(name, data):
    path = os.path.join(out, name + ".ogg")
    aud.Sound.buffer(data.astype(np.float32).reshape(-1, 1).copy(order="C"), RATE).write(path, RATE, 1, aud.FORMAT_S16, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 128000)
    e = envelope(data, 2205)
    print("%-16s %5.2f s  peak %.2f  loud %.1f" % (name, len(data) / RATE, np.abs(data).max(), 20 * np.log10(np.sqrt((data[e > e.max() * 0.25] ** 2).mean()))))


def many(name, takes, loudness, low=60, high=14000, speed=1.0, longest=2.5):
    for i, data in enumerate(takes):
        if isinstance(data, str):
            data = read(data)
        data = trim(band(stretch(data, speed), low, high))[:int(longest * RATE)]
        write("%s_%d" % (name, i + 1), fade(level(data, loudness), end=min(0.25, len(data) / RATE / 3)))


for old in os.listdir(out):
    if old.endswith((".ogg", ".wav")):
        os.remove(os.path.join(out, old))

# Steps, by ground
many("step_stone", ["Fantozzi-Stone%s.ogg" % n for n in ["L1", "R1", "L2", "R2", "L3", "R3"]], -30, 90, 9000)
many("step_earth", ["Fantozzi-Sand%s.ogg" % n for n in ["L1", "R1", "L2", "R2", "L3", "R3"]], -31, 90, 9000)
many("step_wood", ["boots-leather-step-0%d.wav" % n for n in [1, 2, 3, 4]], -30, 70, 7000)
# Sword
many("swing", ["swish-%d.wav" % n for n in [5, 7, 9, 12]], -25, 150, 9000, 0.75)
many("heavy", ["swish-%d.wav" % n for n in [3, 11]], -22, 100, 8000, 0.55)
many("cut", ["knifeSlice.ogg", "knifeSlice2.ogg"], -21, 200, 10000, 0.9)
many("wood", ["hit12.mp3.flac", "hit16.mp3.flac", "hit23.mp3.flac", "hit25.mp3.flac"], -17, 60, 9000, 0.95, 0.8)
many("crack", ["bfh1_wood_hit_01.ogg", "bfh1_wood_hit_02.ogg", "bfh1_wood_hit_03.ogg", "chop.ogg"], -20, 80, 9000)
# Player
many("roll", ["cloth1.ogg", "cloth3.ogg", "dropLeather.ogg"], -25, 100, 9000)
many("hurt", ["3grunt1.wav", "3grunt4.wav", "3grunt5.wav"], -21, 100, 8000, 1.0, 0.9)
many("drink", ["burble_01.ogg"], -25, 100, 7000)
# Water: a handful of the river that dies away, over a bubble
def plunge(at, seconds):
    water = band(read("river.wav", at, at + seconds), 250, 9000)
    bubble = trim(read("burble_01.ogg"))[:int(seconds * RATE)]
    return mix((water / envelope(water).max() * np.exp(-np.arange(len(water)) / RATE * 7), 0), (fade(bubble / envelope(bubble).max(), 0.02, 0.2) * 0.5, 0.04))


many("splash", [plunge(2.0, 0.7), plunge(5.0, 0.55)], -24, 150, 9000)
# The withered: snarls of an animal, lowered
snarls = events(read("monster-snarls-2_0.ogg")) + events(read("monster-snarls_0.ogg"))
many("growl", snarls[:4], -24, 70, 6000, 0.8, 1.8)
many("lash", ["monster.2.ogg", "monster.3.ogg", "monster.5.ogg"], -21, 80, 7000, 0.75, 1.2)
many("die", ["monster.6.ogg", "monster.9.ogg"], -21, 70, 6000, 0.65, 2.2)
# Animals
many("cluck", events(read("hens_demanding_food.ogg"), 0.12)[:3], -27, 200, 9000, 1.0, 1.6)
many("caw", events(band(read("common_raven.mp3"), 300, 9000), 0.9, 0.08)[:3], -24, 200, 9000, 1.0, 1.8)
# The beast: a bear and an animal at once, slowed down
bear = trim(read("bear_02.ogg"))


def beast(snarl, speed, seconds):
    low, high = stretch(bear, speed), stretch(snarl, speed)[:int(seconds * RATE)]
    return mix((low / envelope(low).max(), 0), (fade(high / envelope(high).max(), 0.05, 0.4) * 0.8, 0.05))


many("beast_attack", [beast(s, 0.7, 1.2) for s in snarls[1:3]], -17, 55, 7000)
many("beast_hurt", [beast(s, 0.95, 0.6) for s in snarls[2:4]], -20, 60, 7000, 1.0, 0.9)
many("beast_die", [beast(snarls[0], 0.45, 3.5)], -16, 45, 6000, 1.0, 4.5)
many("roar", [beast(snarls[3], 0.55, 3.0)], -15, 50, 8000, 1.0, 4.5)
many("stones", ["bfh1_rock_falling_01.ogg", "bfh1_rock_falling_04.ogg"], -20, 60, 9000)
many("crash", ["bfh1_rock_breaking_01.ogg", "bfh1_rock_breaking_02.ogg"], -17, 50, 9000, 0.8)
many("thump", ["hit22.mp3.flac", "hit35.mp3.flac"], -15, 35, 5000, 0.8, 1.2)
# Village
many("hammer", ["blacksmithhammer.wav", read("forger.ogg", 0.65), read("forger.ogg", 0.05, 0.39)], -28, 200, 7000)
many("coins", ["handleCoins.ogg", "handleCoins2.ogg"], -24, 200, 9000)
many("door", ["doorOpen_1.ogg", "doorOpen_2.ogg"], -22, 60, 8000)
many("pickup", ["handleSmallLeather.ogg", "handleSmallLeather2.ogg"], -24, 100, 9000)
# Menus
many("move", ["bookFlip2.ogg"], -38, 200, 7000)
many("accept", ["bookPlace1.ogg"], -30, 100, 7000)
# Light and rest: a small bell, at different speeds
ding = trim(band(read("bell_ding3.wav"), 150, 9000), 0.01)
soft = trim(band(read("bell_ding4.wav"), 150, 6000), 0.01)
many("light", [stretch(soft, 1.5)], -34, 200, 6000)
many("heal", [mix((soft, 0), (stretch(soft, 1.5), 0.12))], -30, 200, 6000)
many("rest", [stretch(ding, 0.5)], -27, 90, 4000, 1.0, 4.0)
many("bell", [stretch(ding, 0.25)], -20, 50, 3500, 1.0, 7.0)
many("bloom", [mix(*[(stretch(ding, s) * 0.8, i * 0.45) for i, s in enumerate([0.375, 0.5, 0.63, 0.75, 1.0])])], -22, 90, 6000, 1.0, 9.0)
# Around
write("birds", level(loop(band(read("birds.wav"), 2300, 9000)), -36))
# People talk near the microphone in the first twenty seconds, and something clicks at 27.
breeze = join(read("wind.wav", 21, 26.5), read("wind.wav", 27.5))
write("wind", level(loop(band(breeze, 130, 1800)), -34))
write("river", level(loop(band(read("river.wav"), 200, 8000)), -30))
write("fire", level(loop(band(read("fire.wav"), 250, 9000)), -30))
moan = stretch(band(read("qubodup-GhostMoan03.wav"), 50, 700), 0.5)
air = stretch(band(breeze, 90, 700), 0.5)[:30 * RATE]
gloom = air / air.std()
for at in [3.0, 17.0]:
    n = int(at * RATE)
    piece = moan[:len(gloom) - n]
    gloom[n:n + len(piece)] += piece / piece.std() * 0.5
write("gloom", level(loop(gloom), -28))
