# Who lives in the valley: shape, face, skin, hair and clothes, read by people.py.
# gender 0 woman, 1 man; age 0.5 is 25 years and 1.0 is 90; tall in metres without shoes or hair to spare.
# face takes the names of the MakeHuman targets, for both sides at once in eyes, cheeks and ears. Clothes go from the inside out.
LEGS = ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"]
TRUNK = ["spine_01", "spine_02", "upperarm_l", "upperarm_r"]


# The habit of a monk, cut above the knee unless it is a robe.
def tunic(color, hem=0.35, part="tunic"):
    return dict(asset="donitz_monk_robe", part=part, color=color, puff=0.008, hides=TRUNK + ["lowerarm_l", "lowerarm_r"]) | (dict(hem=hem) if part == "tunic" else {})


def trousers(color, cloth="wool"):
    return dict(asset="toigo_wool_pants", part="trousers", color=color, cloth=cloth, hides=LEGS)


def boots(color="4a382b"):
    return dict(asset="rehmanpolanski_viking_boots", part="boots", color=color, hides=["foot_l", "foot_r", "ball_l", "ball_r"])


def shirt(color):
    return dict(asset="joepal_crude_t-shirt_female", part="shirt", color=color, cloth="linen")


def work_shirt(color):
    return dict(asset="elvs_crude_t-shirt_male", part="shirt", color=color, cloth="linen", puff=0.004)


def sweater(color):
    return dict(asset="toigo_fisherman_sweater", part="shirt", color=color, hides=TRUNK + ["lowerarm_l", "lowerarm_r"])


def skirt(color):
    return dict(asset="toigo_long_full_skirt", part="skirt", color=color, cloth="wool", hides=LEGS)


def bodice(color, cloth="leather"):
    return dict(asset="toigo_bodice-style_top", part="bodice", color=color, cloth=cloth, puff=0.016)


# Over the shoulders of the habit, which it would cross otherwise.
def hood(color):
    return dict(asset="donitz_monk_robe_hood", part="hood", color=color, puff=0.02)


def hair(asset, part="hair"):
    return dict(asset=asset, part=part)


BEARD = hair("rehmanpolanski_beard_viking", "beard")
MOUSTACHE = hair("rehmanpolanski_moustache_viking", "moustache")

PEOPLE = {
    "hero": dict(gender=1.0, age=0.54, muscle=1.0, weight=0.6, proportions=1.0, tall=1.8, skin="young_caucasian_male", eyes="grey", hair_color="2c211b",
        face={"measure-shoulder-dist-incr": 1.5, "torso-vshape-incr": 0.6, "measure-neck-height-incr": 1.0, "neck-scale-vert-incr": 0.2, "measure-neck-circ-incr": 0.7, "nose-hump-incr": 0.4, "chin-prominent-incr": 0.4, "cheek-bones-incr": 0.5}, clothes=[], hair=[hair("short02")], suit="Male_Ranger", suit_texture="ranger_hero"),
    "alba": dict(gender=0.0, age=0.52, muscle=0.5, weight=0.42, proportions=0.8, tall=1.72, skin="young_caucasian_female", eyes="ice", hair_color="d9c08c", brows="eyebrow009",
        face={"cheek-bones-incr": 0.5, "head-oval": 0.4, "eye-scale-incr": 0.25, "mouth-lowerlip-volume-incr": 0.4}, clothes=[boots("8a7760"), tunic("c9c2b2", part="robe")], hair=[hair("long01")]),
    "tobar": dict(gender=1.0, age=0.66, muscle=0.95, weight=0.66, tall=1.83, skin="middleage_caucasian_male", tone="ecd5c2", eyes="brown", hair_color="211a16", brows="eyebrow006",
        face={"nose-scale-horiz-incr": 0.6, "head-square": 0.6}, clothes=[trousers("4a4038"), boots(), work_shirt("8d7a5c")], hair=[hair("short04"), BEARD, MOUSTACHE]),
    "nerea": dict(gender=0.0, age=0.6, muscle=0.5, weight=0.48, tall=1.66, race={"african": 1.0}, skin="young_african_female", eyes="brown", hair_color="1a1412",
        clothes=[boots(), shirt("b8a98a"), skirt("4d5a3f"), bodice("4a3527")], hair=[hair("braid01")]),
    "iria": dict(gender=0.0, age=0.5, muscle=0.5, weight=0.45, tall=1.65, skin="toigo_light_skin_female_ginger", eyes="green", hair_color="a4512a", brows="eyebrow009",
        face={"nose-point-up": 0.5, "head-invertedtriangular": 0.4, "eye-scale-incr": 0.3, "mouth-angles-up": 0.4, "mouth-lowerlip-volume-incr": 0.4}, clothes=[boots(), shirt("d3c9b2"), skirt("6b3a2c"), bodice("3f4a35", "wool")], hair=[hair("long01")]),
    "bruna": dict(gender=0.0, age=0.64, muscle=0.5, weight=0.72, tall=1.64, skin="middleage_caucasian_female", tone="f3e2d4", eyes="brownlight", hair_color="5a3b26",
        face={"head-round": 0.6}, clothes=[boots(), shirt("cfc3a8"), skirt("6a332c"), bodice("4a3323")], hair=[hair("braid01")]),
    "elio": dict(gender=1.0, age=0.5, muscle=0.6, weight=0.45, tall=1.77, skin="toigo_light_skin_male_freckles", eyes="lightblue", hair_color="b8955a", brows="eyebrow009",
        face={"chin-height-decr": 0.4, "ear-wing-incr": 0.6}, clothes=[trousers("5b5040"), boots(), tunic("7c7350", 0.25)], hair=[hair("short02")]),
    "aldara": dict(gender=0.0, age=0.93, muscle=0.35, weight=0.5, tall=1.55, skin="old_caucasian_female", eyes="lightblue", hair_color="cfcac2", brows="eyebrow009",
        face={"nose-scale-vert-incr": 0.4, "mouth-angles-up": 0.4}, clothes=[boots(), tunic("5d5562", part="robe")], hair=[hair("ponytail01")]),
    "bren": dict(gender=1.0, age=0.68, muscle=0.8, weight=0.5, tall=1.82, skin="young_caucasian_male2", tone="ecd8c8", eyes="green", hair_color="4a3a2c",
        face={"nose-hump-incr": 0.8, "head-rectangular": 0.6}, clothes=[trousers("3b3a36"), boots(), tunic("4a4f3c", 0.45), hood("3c4232")], hair=[MOUSTACHE]),
    "lia": dict(gender=0.0, age=0.48, muscle=0.7, weight=0.42, tall=1.7, skin="toigo_light_skin_female_freckles", eyes="bluegreen", hair_color="7a3a1e",
        face={"cheek-bones-incr": 0.6, "chin-prominent-incr": 0.3}, clothes=[trousers("4b4334"), boots(), tunic("4f5b3a", 0.45)], hair=[hair("braid01")]),
    "mateo": dict(gender=1.0, age=0.86, muscle=0.5, weight=0.6, tall=1.7, skin="old_caucasian_male", eyes="blue", hair_color="b9b4ac",
        face={"nose-volume-incr": 0.6}, clothes=[trousers("4a4b4d"), boots(), sweater("56636e")], hair=[hair("short04"), BEARD, MOUSTACHE]),
    "vecino": dict(gender=1.0, age=0.7, muscle=0.5, weight=0.75, tall=1.74, skin="middleage_caucasian_male", eyes="brownlight", hair_color="5b4433",
        face={"head-round": 0.7, "nose-scale-horiz-incr": 0.4}, clothes=[trousers("54463a"), boots(), tunic("5a6050", 0.3)], hair=[hair("short02"), BEARD]),
    "vecina": dict(gender=0.0, age=0.56, muscle=0.5, weight=0.5, tall=1.67, skin="young_caucasian_female2", eyes="blue", hair_color="b5945f", brows="eyebrow009",
        clothes=[boots(), shirt("c9bfa6"), skirt("4a5566"), bodice("5a4a3a", "wool")], hair=[hair("toigo_curled_under_bob")]),
    "breixo": dict(gender=1.0, age=0.46, muscle=0.45, weight=0.4, tall=1.79, skin="young_caucasian_male2", eyes="brown", hair_color="1f1915",
        face={"head-oval": 0.5, "nose-scale-vert-incr": 0.4}, clothes=[trousers("3f3a44"), boots(), tunic("6b3b3a", 0.4)], hair=[hair("long01")]),
    "dora": dict(gender=0.0, age=0.8, muscle=0.6, weight=0.5, tall=1.69, skin="middleage_caucasian_female", eyes="grey", hair_color="9d968c",
        face={"head-rectangular": 0.5, "cheek-inner-decr": 0.5}, clothes=[trousers("44413a"), boots(), tunic("4a5a66", 0.3)], hair=[hair("ponytail01")]),
    "moza": dict(gender=0.0, age=0.44, muscle=0.5, weight=0.45, tall=1.63, race={"caucasian": 0.7, "african": 0.3}, skin="young_caucasian_female", tone="e2c3a6", eyes="brown", hair_color="3a261b",
        face={"mouth-angles-up": 0.4}, clothes=[boots(), shirt("d0c6ae"), skirt("6e6238"), bodice("5a3f2c")], hair=[hair("toigo_inverted_bob")]),
    # The people of Raigal, in the deep forest: darker clothes, and thicker.
    "hedra": dict(gender=0.0, age=0.73, muscle=0.6, weight=0.42, proportions=0.8, tall=1.81, skin="middleage_caucasian_female", tone="ecdcd4", eyes="green", hair_color="a39f99", brows="eyebrow009",
        face={"cheek-bones-incr": 0.9, "head-rectangular": 0.4, "cheek-inner-decr": 0.5, "chin-prominent-incr": 0.4, "nose-hump-incr": 0.3}, clothes=[boots("3a3029"), tunic("26352b", part="robe")], hair=[hair("long01")]),
    "roi": dict(gender=1.0, age=0.58, muscle=0.95, weight=0.62, tall=1.88, skin="young_caucasian_male2", tone="ead2c2", eyes="brown", hair_color="6e3a20", brows="eyebrow006",
        face={"head-square": 0.5, "nose-scale-horiz-incr": 0.3}, clothes=[trousers("3a3a33"), boots(), work_shirt("6e3b2c")], hair=[hair("short04"), BEARD]),
    "antia": dict(gender=0.0, age=0.72, muscle=0.5, weight=0.5, tall=1.67, race={"african": 1.0}, skin="middleage_african_female", eyes="brown", hair_color="3d3835",
        face={"head-oval": 0.5, "cheek-bones-incr": 0.4}, clothes=[boots("3a3029"), shirt("9c9078"), skirt("39443f"), bodice("3f2f26")], hair=[hair("braid01")]),
    "maruxa": dict(gender=0.0, age=0.84, muscle=0.5, weight=0.7, tall=1.58, skin="old_caucasian_female", eyes="brownlight", hair_color="a8a29a", brows="eyebrow009",
        face={"head-round": 0.7, "mouth-angles-up": 0.3}, clothes=[boots(), shirt("b3a78c"), skirt("4f3a30"), bodice("3d4436", "wool")], hair=[hair("toigo_curled_under_bob")]),
    "brais": dict(gender=1.0, age=0.52, muscle=0.85, weight=0.5, tall=1.84, race={"african": 1.0}, skin="young_african_male", eyes="brown", hair_color="15110f",
        face={"head-rectangular": 0.3, "chin-prominent-incr": 0.3}, clothes=[trousers("33352f"), boots("33291f"), tunic("3d4a36", 0.45), hood("2e3a2b")], hair=[hair("short02")]),
    "fiz": dict(gender=1.0, age=0.95, muscle=0.35, weight=0.4, tall=1.7, skin="old_caucasian_male", eyes="lightblue", hair_color="d6d2cb",
        face={"nose-scale-vert-incr": 0.5, "cheek-inner-decr": 0.6, "ear-wing-incr": 0.4}, clothes=[trousers("3f3a34"), boots(), tunic("4d463c", 0.25)], hair=[hair("short04"), BEARD, MOUSTACHE]),
    "noa": dict(gender=0.0, age=0.45, muscle=0.6, weight=0.44, tall=1.66, skin="toigo_light_skin_female_freckles", eyes="green", hair_color="24190f", brows="eyebrow009",
        face={"nose-point-up": 0.3, "eye-scale-incr": 0.2, "mouth-angles-up": 0.3}, clothes=[trousers("413a30"), boots(), sweater("6a5a3c")], hair=[hair("ponytail01")]),
    # A neighbour dried up by the roots, and the beast: characters.gd turns their skin to bark.
    "withered": dict(gender=1.0, age=0.82, muscle=0.35, weight=0.12, tall=1.8, skin="old_caucasian_male", face={"cheek-inner-decr": 1.0, "cheek-bones-incr": 1.0, "head-rectangular": 0.6},
        clothes=[trousers("2b272c"), tunic("38323a", 0.45)]),
    "beast": dict(gender=1.0, age=0.6, muscle=1.0, weight=0.75, tall=1.83, skin="old_caucasian_male", clothes=[]),
}
