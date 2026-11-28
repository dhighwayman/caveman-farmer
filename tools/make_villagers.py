#!/usr/bin/env python3
"""Draws the twenty villagers, one sheet each, into assets/.

Every other character in this game came out of a generated image and through
`import_art.py`. These are drawn instead, for the same reason the fire and the
hut are drawn: twenty people is not twenty pictures, it is six decisions taken
twenty times - how old, how built, what colour, what hair, what they wear, what
they are for - and a table of those decisions cannot fall out of step with
itself the way twenty hand-made sheets can. It also makes a villager one row,
which is what the rest of the game's content already is.

    python3 tools/make_villagers.py             # writes assets/villager_NN.png
    python3 tools/make_villagers.py preview 3   # ...as text, to check the grid

Each sheet has exactly the shape `player_walk.png` has - eight frames of walk
across, `SIDE`, `FRONT`, `BACK` down, 26x36 cells, feet on the bottom edge - so
a villager needs no scene work of its own beyond what the player already has:
`hframes = 8`, `vframes = 3`, `offset = Vector2(0, -18)`.

One thing is deliberately better than the player's sheet. `Player.STANDING` is
`[2, 0, 2]`, three different pass frames, because the generator that drew him
put the legs together wherever it liked and the number had to be measured
afterwards. Here the phase is ours: the stride is a cosine, so the two contact
poses land on frames 0 and 4 - which is what `Player.FOOTFALLS` already
expects - and the pass lands on 2 and 6 in all three rows. A villager stands on
frame 2 whichever way it is facing.
"""

import math
import os
import sys

from import_art import blank, ink_of, outline, write_png

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")

# The cell as drawn, two pixels short in each direction of the 26x36 the game
# gets, because `outline()` adds the border afterwards. Same bargain as
# `make_icons.py`: the art never draws its own outline, so the outline is always
# exactly one pixel and always closes.
CELL_W, CELL_H = 24, 34
COLUMNS = 8
SIDE, FRONT, BACK = 0, 1, 2
ROWS = (SIDE, FRONT, BACK)

# Halfway across a 24-wide cell. Widths below are half-widths measured from
# here, so every body is an even number of pixels wide and none of them sits a
# pixel off centre - which would read as a limp once it is walking.
CX = 12

# The bottom row of the drawn cell. Feet land here and the sprite's offset does
# the rest, so a villager's feet are where its node is.
FLOOR = CELL_H - 1


# --------------------------------------------------------------------------
# Colour
# --------------------------------------------------------------------------

# Light comes from above, as it does in every other sprite here, so a tone is
# only ever needed three ways: the lit top of a surface, the surface, and the
# turn away from it. Deriving the other two by multiplying is what makes twenty
# palettes out of twenty colours instead of sixty.
def lit(colour, factor=1.22):
    return tuple(min(255, int(round(v * factor))) for v in colour)


def dim(colour, factor=0.68):
    return tuple(int(round(v * factor)) for v in colour)


# Skin, darkest to palest. Five and not twenty: a tone that only one villager
# has is a tone nobody reads as a tone, and at 26x36 two steps apart is already
# the difference between two people.
SKINS = [
    (96, 62, 44),
    (132, 88, 60),
    (168, 118, 82),
    (198, 150, 112),
    (224, 182, 148),
]

# Hair. `GREY` and `WHITE` are what age looks like from across a field, which is
# most of why the elders read as elders before you are close enough to see the
# stoop.
HAIR = {
    "black": (38, 32, 34),
    "dark": (62, 44, 36),
    "brown": (104, 68, 40),
    "chestnut": (134, 80, 44),
    "red": (156, 74, 38),
    "fair": (196, 158, 92),
    "grey": (132, 126, 120),
    "white": (198, 194, 186),
}

# What they wear: hide, fur and woven grass, which is the whole wardrobe this
# far back. Kept muted on purpose - the accent below is the only saturated thing
# on a villager, so it is the thing you pick out.
WEAR = {
    "hide": (128, 96, 66),
    "pale_hide": (164, 134, 98),
    "fur": (92, 74, 58),
    "dark_fur": (66, 54, 46),
    "grass": (124, 124, 78),
    "ochre": (158, 118, 58),
    "ash": (104, 100, 96),
}

# One band of colour per trade, worn across the chest. This is what `focus` is
# for until the roles arrive: twenty people in browns are twenty people you
# cannot tell apart at a glance, and a sash is cheaper than twenty silhouettes.
ACCENT = {
    "pesca": (74, 128, 150),
    "piedra": (118, 122, 134),
    "madera": (108, 84, 52),
    "campo": (112, 148, 76),
    "fuego": (186, 96, 48),
    "hierbas": (140, 160, 92),
    "caza": (150, 62, 58),
    "cuero": (172, 136, 84),
    "ninguno": None,
}


# --------------------------------------------------------------------------
# Bodies
# --------------------------------------------------------------------------

# How old, as the numbers that show at 26x36. `tall` is the whole figure,
# `head`/`wide` the head that sits on it - a child is not a small adult, it is
# nearly an adult's head on two thirds of the body - `legs` how much of what is
# left is leg, `stoop` how far the head hangs forward of the shoulders, and
# `narrow` how much of a grown body's width the rest of it gets.
AGES = {
    "nino": {"tall": 25, "head": 10, "wide": 5, "legs": 6, "stoop": 0,
        "narrow": 0.64},
    "joven": {"tall": 31, "head": 10, "wide": 5, "legs": 8, "stoop": 0,
        "narrow": 0.84},
    "adulto": {"tall": 34, "head": 11, "wide": 6, "legs": 9, "stoop": 0,
        "narrow": 1.0},
    "mayor": {"tall": 31, "head": 11, "wide": 6, "legs": 8, "stoop": 1,
        "narrow": 0.94},
}

# How built, as the three widths a walking figure shows: across the shoulders,
# across the hips, and how thick an arm and a leg are. Two columns and not
# one, because they are not the same thickness on anybody and the difference is
# most of what separates a heavy villager from a thin one: a leg carries the
# weight, so it is where the build shows, and a three-pixel arm on a
# four-pixel-wide body is a sleeve.
BUILDS = {
    "delgado": {"shoulder": 6, "hip": 5, "arm": 2, "leg": 3},
    "fibroso": {"shoulder": 7, "hip": 5, "arm": 2, "leg": 3},
    "recio": {"shoulder": 8, "hip": 7, "arm": 3, "leg": 4},
    "ancho": {"shoulder": 9, "hip": 8, "arm": 3, "leg": 5},
}


# --------------------------------------------------------------------------
# The twenty
# --------------------------------------------------------------------------

# One row each, and the number is the file: villager 7 is `villager_07.png`, the
# same correspondence the tools and the crops have, so there is no table to keep
# in sync with a directory listing.
#
# `focus` is the only column nothing structural reads yet - it picks the sash -
# and it is here because the roles are coming and this is where they will hang.
#
# `sex` is not read by the drawing at all, and is here anyway. At 26x36 the
# honest differences between people are height, build, hair and dress, and those
# are the columns above; drawing a woman and a man differently at this size ends
# up as caricature rather than information. It is here because the moment anyone
# is redrawn by an image generator - see `tools/villager_prompts.py` - the prompt
# has to say who it is asking for, and a prompt that does not say comes back with
# a different person every time. Ten and ten.
VILLAGERS = [
    {"name": "Ameka", "sex": "f", "age": "adulto", "build": "fibroso", "skin": 1,
     "hair": ("largo", "black"), "wear": "hide", "focus": "pesca"},
    {"name": "Bruk", "sex": "m", "age": "adulto", "build": "ancho", "skin": 2,
     "hair": ("corto", "dark"), "wear": "fur", "focus": "piedra"},
    {"name": "Cira", "sex": "f", "age": "joven", "build": "delgado", "skin": 3,
     "hair": ("trenza", "chestnut"), "wear": "grass", "focus": "hierbas"},
    {"name": "Dorn", "sex": "m", "age": "mayor", "build": "recio", "skin": 1,
     "hair": ("calvo", "grey"), "wear": "dark_fur", "focus": "madera"},
    {"name": "Enna", "sex": "f", "age": "adulto", "build": "delgado", "skin": 4,
     "hair": ("recogido", "fair"), "wear": "pale_hide", "focus": "campo"},
    {"name": "Fesk", "sex": "m", "age": "nino", "build": "delgado", "skin": 2,
     "hair": ("revuelto", "brown"), "wear": "grass", "focus": "ninguno"},
    {"name": "Gala", "sex": "f", "age": "mayor", "build": "delgado", "skin": 3,
     "hair": ("largo", "white"), "wear": "ash", "focus": "fuego"},
    {"name": "Hurn", "sex": "m", "age": "adulto", "build": "recio", "skin": 0,
     "hair": ("revuelto", "black"), "wear": "hide", "focus": "caza"},
    {"name": "Ika", "sex": "f", "age": "joven", "build": "fibroso", "skin": 2,
     "hair": ("corto", "red"), "wear": "ochre", "focus": "cuero"},
    {"name": "Juno", "sex": "m", "age": "adulto", "build": "fibroso", "skin": 4,
     "hair": ("recogido", "brown"), "wear": "hide", "focus": "madera"},
    {"name": "Kesh", "sex": "m", "age": "nino", "build": "delgado", "skin": 1,
     "hair": ("corto", "black"), "wear": "pale_hide", "focus": "ninguno"},
    {"name": "Lira", "sex": "f", "age": "adulto", "build": "recio", "skin": 3,
     "hair": ("trenza", "dark"), "wear": "fur", "focus": "piedra"},
    {"name": "Mok", "sex": "m", "age": "mayor", "build": "ancho", "skin": 2,
     "hair": ("calvo", "white"), "wear": "ash", "focus": "cuero"},
    {"name": "Nara", "sex": "f", "age": "joven", "build": "delgado", "skin": 0,
     "hair": ("largo", "black"), "wear": "grass", "focus": "campo"},
    {"name": "Odro", "sex": "m", "age": "adulto", "build": "ancho", "skin": 1,
     "hair": ("corto", "chestnut"), "wear": "dark_fur", "focus": "fuego"},
    {"name": "Pila", "sex": "f", "age": "adulto", "build": "delgado", "skin": 2,
     "hair": ("revuelto", "fair"), "wear": "ochre", "focus": "hierbas"},
    {"name": "Quel", "sex": "m", "age": "joven", "build": "recio", "skin": 4,
     "hair": ("corto", "brown"), "wear": "hide", "focus": "caza"},
    {"name": "Rhea", "sex": "f", "age": "mayor", "build": "fibroso", "skin": 3,
     "hair": ("recogido", "grey"), "wear": "pale_hide", "focus": "hierbas"},
    {"name": "Suna", "sex": "f", "age": "nino", "build": "delgado", "skin": 3,
     "hair": ("trenza", "fair"), "wear": "grass", "focus": "ninguno"},
    {"name": "Turok", "sex": "m", "age": "adulto", "build": "recio", "skin": 2,
     "hair": ("largo", "brown"), "wear": "fur", "focus": "pesca"},
]


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------

def put(frame, x, y, colour):
    if 0 <= x < CELL_W and 0 <= y < CELL_H:
        frame[y][x] = colour + (255,)


def box(frame, x0, y0, x1, y1, colour):
    """An inclusive filled rectangle. Clipped, so callers may run off the cell."""
    for y in range(max(0, y0), min(CELL_H - 1, y1) + 1):
        for x in range(max(0, x0), min(CELL_W - 1, x1) + 1):
            frame[y][x] = colour + (255,)


def stride(phase):
    """How far through a step, from +1 to -1 and back over the eight frames.

    A cosine and not a sine, and that is the whole reason the standing frame is
    the same in all three rows: `cos` is at its extremes on frames 0 and 4,
    which are the two contact poses `Player.FOOTFALLS` already names, and
    crosses zero on 2 and 6, which are the two passes.
    """
    return math.cos(2.0 * math.pi * phase / COLUMNS)


def bob(phase):
    """One pixel of rise, on the two frames the legs are together underneath.

    A walk with no bob reads as a figure being slid along the ground, and one
    pixel is the entire fix - the same amount of movement `Player.breath` gets
    away with for standing still.
    """
    return -1 if abs(stride(phase)) < 0.5 else 0


def head(frame, cx, top, w, h, skin, hair_style, hair_colour, row, elder):
    """The head, and the hair over it, as a box with the corners taken off.

    The corners are cut two pixels at the crown and one at the jaw rather than
    a pixel everywhere, because a head is an egg and an egg is narrower at the
    top than in the middle. At twelve pixels tall that difference is the whole
    of the shape.
    """
    mid, up, down = skin, lit(skin), dim(skin)
    for y in range(h):
        # Narrower at the crown than in the middle, and narrower again at the
        # jaw. A head drawn as a box with the top corners off is a helmet; the
        # two rows taken out of the bottom are the whole of the chin.
        inset = 2 if y == 0 else (1 if y in (1, h - 2) else (2 if y == h - 1
            else 0))
        x0, x1 = cx - w + inset, cx + w - 1 - inset
        # Lit along the top, turning away at the jaw, and one column of shadow
        # down the side the light does not reach.
        tone = up if y <= 1 else (down if y >= h - 2 else mid)
        box(frame, x0, top + y, x1, top + y, tone)
        # A face is not flat either. The far side of it turns away over two
        # columns and the near side catches the light on one, which is the only
        # thing that makes a head at this size read as round rather than as a
        # tile with two dots on it.
        if y > 1:
            put(frame, x1, top + y, down)
            put(frame, x1 - 1, top + y, dim(skin, 0.86))
            put(frame, x0, top + y, up)

    # Hair. Its depth over the crown is the style; what it does at the sides is
    # what tells two styles apart at this size, because the crown is three rows
    # of the same colour whatever you do to it.
    deep = {"calvo": 0, "corto": 3, "revuelto": 4,
            "recogido": 3, "largo": 3, "trenza": 3}[hair_style]
    hi, lo = lit(hair_colour), dim(hair_colour)
    for y in range(deep):
        inset = 2 if y == 0 else (1 if y == 1 else 0)
        box(frame, cx - w + inset, top + y, cx + w - 1 - inset, top + y,
            hi if y == 0 else hair_colour)
    if hair_style == "calvo":
        # Bald is not bare: the fringe above the ears is what stops a bald head
        # reading as a head drawn without hair at all.
        box(frame, cx - w, top + 2, cx - w, top + h - 3, hair_colour)
        box(frame, cx + w - 1, top + 2, cx + w - 1, top + h - 3, lo)
    if hair_style == "revuelto":
        # Three tufts on different columns. Even one pixel of silhouette above
        # the crown is more recognisable than any amount of colour inside it.
        for dx in (-w + 1, 0, w - 2):
            put(frame, cx + dx, top - 1, hair_colour)
    if hair_style in ("largo", "trenza"):
        # Down past the jaw on both sides, which is the one hair shape that
        # changes the body's outline and not just the head's.
        drop = h + 2 if hair_style == "largo" else h
        for y in range(2, min(drop, CELL_H - top)):
            put(frame, cx - w, top + y, hair_colour)
            put(frame, cx + w - 1, top + y, lo)
        if hair_style == "trenza" and row != FRONT:
            # A braid is only a braid from behind or turned; from the front it
            # is hair over the shoulder, which is what the columns above are.
            box(frame, cx - 1, top + h, cx, top + h + 3, hair_colour)
    if hair_style == "recogido":
        box(frame, cx - 2, top - 2, cx + 1, top - 1, hair_colour)
        box(frame, cx - 2, top - 2, cx + 1, top - 2, hi)

    if row == BACK:
        # From behind there is no face and the crown covers everything, so the
        # back of a head is hair with a nape under it.
        box(frame, cx - w + 1, top + 1, cx + w - 2, top + h - 3, hair_colour)
        box(frame, cx - w + 2, top + 1, cx + w - 3, top + 2, hi)
        return

    # Eyes. Two pixels, and a third of the way up from the jaw rather than
    # halfway: eyes any higher and every villager looks startled.
    eye = top + h - 5
    ink = dim(skin, 0.35)
    if row == FRONT:
        put(frame, cx - 2, eye, ink)
        put(frame, cx + 1, eye, ink)
    else:
        # Turned, not in profile - the side row of this game is a high three
        # quarters, so the far eye is still there, one pixel from the edge.
        put(frame, cx + 2, eye, ink)
        put(frame, cx - 1, eye, ink)
    # A brow, one row under the fringe. The hair sits on the head's lit band and
    # hides it, so without a shadow of its own the face is one flat tone from the
    # fringe to the jaw - and a flat tone at this size is not a face, it is a
    # tile. Elders get a second, heavier line, which is the only way age shows on
    # something eight pixels across.
    if deep:
        box(frame, cx - w + 1, top + deep, cx + w - 2, top + deep,
            dim(skin, 0.86))
    if elder:
        box(frame, cx - 2, eye - 1, cx + 1, eye - 1, dim(skin, 0.6))


def draw(v, row, phase):
    """One frame: a villager, facing `row`, `phase` frames into its stride."""
    frame = blank(CELL_W, CELL_H)

    age, build = AGES[v["age"]], BUILDS[v["build"]]
    skin = SKINS[v["skin"]]
    hair_style, hair_name = v["hair"]
    hair_colour = HAIR[hair_name]
    cloth = WEAR[v["wear"]]
    sash = ACCENT[v["focus"]]
    elder = v["age"] == "mayor"

    # Being turned is narrower, because a body seen from the side shows its
    # depth and not its width. `narrow` on top of that is what makes a child a
    # child rather than a short adult.
    across = age["narrow"] * (0.78 if row == SIDE else 1.0)
    shoulder = max(3, int(round(build["shoulder"] * across)))
    hip = max(2, int(round(build["hip"] * across)))
    arm_w = max(2, int(round(build["arm"] * age["narrow"])))
    leg_w = max(2, int(round(build["leg"] * age["narrow"])))

    head_h = age["head"]
    top = FLOOR - age["tall"] + 1
    lift = bob(phase)
    swing = stride(phase)
    # Note that `lift` moves the head and the collar while the hips stay put, so
    # the bob is the torso stretching by a pixel rather than the whole figure
    # hopping. That is the right way round: the feet are on the ground.

    # One clear row between the jaw and the collar, or the neck pixels below
    # land inside the head and the two shapes weld together.
    neck_y = top + head_h + 1 + lift
    hip_y = FLOOR - age["legs"]

    # Legs first, so the tunic hangs over them rather than the other way round.
    # Both feet stay on `FLOOR`: a walk cycle this short cannot afford to lift
    # one, and a raised foot at 26x36 reads as a stumble.
    #
    # Turned and facing are two different walks and the first version drew them
    # as one, which crossed the legs straight through each other on the contact
    # frames and made the whole figure a blob for five frames out of eight.
    #
    # Facing you, a stride is the legs **scissoring apart and back together**:
    # the offset is `abs(swing)`, always outwards, so they are furthest apart on
    # the two contacts, touch at the pass, and can never swap sides.
    #
    # Turned, a stride is one leg in front of the other, both of them under the
    # middle of the body: the offset is `swing` itself, signed, and the near leg
    # is drawn over the far one in a lighter tone. At the pass they nearly
    # coincide, which is exactly what a pass looks like from the side.
    # Scaled past one so that rounding gives three positions and not two.
    # At plain `abs(swing)` six of the eight frames round to the same pixel and
    # a villager walking towards you is a two-pose flicker.
    spread = abs(swing) * 1.6
    for near in (False, True):
        if row == SIDE:
            reach = int(round(swing * 3.0)) * (1 if near else -1)
            x0 = CX - leg_w // 2 + reach - (0 if near else 1)
            tone = skin if near else dim(skin, 0.78)
        else:
            sign = 1 if near else -1
            x0 = (CX + 1 if near else CX - 1 - leg_w) \
                + sign * int(round(spread))
            tone = skin
        x0 = min(CELL_W - leg_w - 1, max(1, x0))
        box(frame, x0, hip_y, x0 + leg_w - 1, FLOOR - 1, tone)
        box(frame, x0, hip_y, x0, FLOOR - 1, dim(tone))
        # The foot, a pixel longer the way it is going, so the bottom row reads
        # as a foot and not as the end of a post.
        toe = 1 if row == SIDE else 0
        ahead = reach if row == SIDE else 0
        box(frame, x0 - (toe if ahead < 0 else 0), FLOOR,
            x0 + leg_w - 1 + (toe if ahead > 0 else 0), FLOOR, dim(tone, 0.8))

    # Torso: a trapezoid from the shoulders to the hips, drawn row by row so the
    # taper happens a pixel at a time instead of stepping in the middle. It runs
    # two rows past the hips, and that overhang is the whole reason the legs are
    # drawn first - a tunic with a hem hanging over the top of the thighs is what
    # stops a villager reading as a body with two sticks screwed into it.
    hem = 2 if v["age"] != "nino" else 1
    waist = {}
    for y in range(neck_y, hip_y + hem + 1):
        t = (y - neck_y) / float(max(1, hip_y - neck_y))
        w = int(round(shoulder + (hip - shoulder) * min(1.0, t)))
        # Shoulders slope. The widest the body gets is two rows below the
        # collar, not at it, and squaring that off was most of what made the
        # first version read as a box with a head on top - a straight line from
        # the neck out to the full width of the shoulders is not a shoulder, it
        # is a shelf.
        if y - neck_y < 2:
            w = max(2, w - (2 - (y - neck_y)))
        waist[y] = w
    for y in range(neck_y, hip_y + hem + 1):
        w = waist[y]
        box(frame, CX - w, y, CX + w - 1, y, cloth)
        # Lit down the side the light comes from, turning away on the other,
        # which is the same three-tone treatment every other sprite here gets.
        # One flat tint over fourteen rows is a slab, and a slab is what a
        # tunic is not.
        box(frame, CX - w, y, CX - w + 1, y, lit(cloth))
        box(frame, CX + w - 2, y, CX + w - 1, y, dim(cloth))
        if y <= neck_y + 1:
            box(frame, CX - w + 1, y, CX + w - 2, y, lit(cloth))
        if y == hip_y + hem:
            # The hem, darker: the underside of a flap of hide is the one edge
            # on a villager that is not lit from above.
            box(frame, CX - w, y, CX + w - 1, y, dim(cloth, 0.78))

    # Neck, and nothing else: two pixels of throat under the jaw are what say
    # the head sits on a body rather than on the tunic.
    box(frame, CX - 1, neck_y - 1, CX, neck_y - 1, dim(skin, 0.85))

    if sash:
        # Across the chest from one shoulder, so it is a thing worn rather than
        # a stripe painted on a shirt - and it crosses the other way on the back
        # row, because that is what the same strap does behind you.
        #
        # Two rows thick and a shallow slope. One row on a steep slope is what
        # this had first, and a one-pixel diagonal over six rows is not a strap,
        # it is a scattering of coloured pixels down the front of a tunic.
        band = neck_y + max(2, (hip_y - neck_y) // 2)
        for i in range(-shoulder, shoulder):
            y = band + (i // 5 if row != BACK else -i // 5)
            put(frame, CX + i, y, lit(sash))
            put(frame, CX + i, y + 1, sash)

    # Arms, swinging against the legs, and ending at the hips: an arm that
    # reaches the hem is an arm that reads as hanging down past the knee.
    #
    # Each row of an arm is placed against the torso's width at *that* row
    # rather than at the shoulder. Hanging both arms straight down from the
    # shoulders is what a real arm does, and on a tapering body it opens a gap
    # at the waist that `outline()` then draws a border down - so the arms come
    # away from the body and walk along beside it.
    #
    # Antiphase with the legs, which is what stops a walk looking like a march:
    # turned, the near arm goes back as the near leg comes forward; facing you,
    # the arms come away from the body at the pass, when the legs have closed.
    # From below the shoulder slope down to the hem. Starting them at the
    # collar hung them off the two narrow rows above the shoulders, and an arm
    # that starts inside the body and steps outwards a row later is not an arm
    # hanging from a shoulder, it is a stub coming out of a chest.
    arm_top = neck_y + 2
    arm_end = hip_y + 1
    for sign in (-1, 1):
        near = row != SIDE or sign > 0
        if row == SIDE:
            step = -int(round(swing * 2.0)) * sign
        else:
            step = sign * int(round(max(0.0, 1.0 - spread)))
        for y in range(arm_top, arm_end + 1):
            w = waist.get(y, hip)
            x0 = (CX - w - arm_w) if sign < 0 else (CX + w)
            x0 = min(CELL_W - arm_w, max(0, x0 + step))
            hand = y >= arm_end - 1
            if not near and not hand:
                # The far arm on a turned body is behind the torso, so only the
                # hand comes out from under it - which is what stops a three
                # quarter figure looking like it has one arm.
                continue
            # Two rows of sleeve at the top, bare arm under it, hand at the
            # bottom - which is the only detail an arm three pixels wide has
            # room for and the one that says the tunic is worn over a body.
            tone = cloth if (not hand and y < arm_top + 2) else skin
            box(frame, x0, y, x0 + arm_w - 1, y, tone)
            put(frame, x0, y, dim(tone))

    head(frame, CX, top + lift + age["stoop"], age["wide"], head_h,
         skin, hair_style, hair_colour, row, elder)
    return frame


def sheet(v):
    """The whole 26x36-cell sheet for one villager, outline and all."""
    ink = ink_of([skin_or_cloth for skin_or_cloth in
                  (SKINS[v["skin"]], WEAR[v["wear"]], HAIR[v["hair"][1]])])
    out = blank(COLUMNS * (CELL_W + 2), len(ROWS) * (CELL_H + 2))
    for row in ROWS:
        for phase in range(COLUMNS):
            cell = outline(draw(v, row, phase), ink)
            for y, line in enumerate(cell):
                for x, px in enumerate(line):
                    if px[3] > 0:
                        out[row * (CELL_H + 2) + y][phase * (CELL_W + 2) + x] = px
    return out


def preview(which):
    """The three standing frames as text, which is how the grid gets checked."""
    v = VILLAGERS[which]
    print("%02d %s - %s, %s, pelo %s, %s, %s" % (
        which, v["name"], v["age"], v["build"], v["hair"][0],
        v["wear"], v["focus"]))
    cells = [outline(draw(v, row, 2), (0, 0, 0, 255)) for row in ROWS]
    # Five steps and not three, spread over the range this villager actually
    # uses. Absolute thresholds showed a dark-skinned figure as one flat shape
    # and hid every bit of the shading the drawing is made of.
    tones = sorted(set(sum(px[:3]) for cell in cells for row in cell
                       for px in row if px[3] >= 128))
    ramp = ".:-=+*#%@"

    def glyph(px):
        if px[3] < 128:
            return " "
        if not tones or tones[-1] == tones[0]:
            return "@"
        at = (sum(px[:3]) - tones[0]) / float(tones[-1] - tones[0])
        return ramp[min(len(ramp) - 1, int(at * len(ramp)))]

    for y in range(CELL_H + 2):
        print("  " + "  ".join("".join(glyph(px) for px in cell[y])
                               for cell in cells))


## The villagers whose sheet now comes from PixelLab, at the player's 48-pixel
## canvas and in his eight-row layout (`pixellab.py <export> Walking
## villager_NN.png ...`). A bare run must not draw over them: the placeholder this
## script makes is three rows of a different size and would no longer fit the
## sprite that shows it.
FROM_PIXELLAB = {0, 1}


def main(argv):
    if argv and argv[0] == "preview":
        for which in ([int(argv[1])] if len(argv) > 1 else range(len(VILLAGERS))):
            preview(which)
        return
    for which, v in enumerate(VILLAGERS):
        if which in FROM_PIXELLAB:
            continue
        write_png(os.path.join(ASSETS, "villager_%02d.png" % which), sheet(v))


if __name__ == "__main__":
    main(sys.argv[1:])
