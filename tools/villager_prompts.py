#!/usr/bin/env python3
"""Writes the Nano Banana 2 order for redrawing a villager, from its own row.

    python3 tools/villager_prompts.py               # the index of the twenty
    python3 tools/villager_prompts.py 13            # one villager, all three
    python3 tools/villager_prompts.py 13 lado       # just that one order, bare
    python3 tools/villager_prompts.py ref 13        # the reference to attach

Naming a view prints the order and nothing else - no heading, no rule, no
command to run afterwards - because that form is the one you actually use:

    python3 tools/villager_prompts.py 13 lado | pbcopy

Three orders printed together is a thing to read. One printed bare is a thing
to paste, and a heading pasted into an image model is a heading it will try to
draw.

The twenty villagers are drawn by `make_villagers.py` from a table. This builds
the prompt out of **the same table**, which is the whole point: a prompt typed
by hand is a prompt that says "dark hair" about somebody the placeholder drew
fair, and then the new sheet is a stranger who has taken over a name. Here the
description cannot disagree with the art, because there is only one of them.

The placeholder is not thrown away when the generated sheet arrives - it is what
you attach to the order. `assets/villager_NN.png` already holds this person's
palette, build, hair and dress at the exact size the game draws them, and the
appendix is emphatic that a reference image beats any amount of describing.

What comes back goes in through the importer:

    python3 tools/import_art.py villagers \\
        art_src/13_lado.png art_src/13_frente.png art_src/13_espalda.png 13 31

That last number is `frame_h`, and it is not optional - it is how old this
person is. It is printed with each order.
"""

import os
import sys

from import_art import decode_png, write_png
from make_villagers import AGES, VILLAGERS, WEAR

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

## How much to blow the reference up by before attaching it.
##
## The sheet the game uses is 208x108, which is the size of a postage stamp and
## is not a thing you can hand to an image model and expect it to read the
## colour of somebody's hair. Nearest neighbour and a whole factor, never
## smoothed: the point of the reference is the flat blocks of colour and the
## hard edges, and any interpolation at all turns those into exactly the soft
## rendering the order spends a paragraph forbidding.
ZOOM = 12

# How tall each age stands inside the 26x36 cell. The same `tall` column the
# drawing uses, which is what keeps a generated villager the same height as the
# nineteen drawn ones standing next to it.
FRAME_H = {name: age["tall"] for name, age in AGES.items()}

PERSON = {
    ("nino", "m"): "a small boy of about eight",
    ("nino", "f"): "a small girl of about eight",
    ("joven", "m"): "a young man of about seventeen",
    ("joven", "f"): "a young woman of about seventeen",
    ("adulto", "m"): "a grown man in his thirties",
    ("adulto", "f"): "a grown woman in her thirties",
    ("mayor", "m"): "an old man, well past sixty",
    ("mayor", "f"): "an old woman, well past sixty",
}

# Written without a pronoun, which is not tidiness: ten of the twenty are
# women, and a build line that says "he" about them is a line that quietly
# argues with the one above it - and an image model will take the argument.
BUILD = {
    "delgado": "Slight and narrow-shouldered, with thin arms and legs.",
    "fibroso": "Lean and wiry, not bulky, with long ropey limbs.",
    "recio": "Thickset and heavy, with a broad chest and solid legs.",
    "ancho": "Very broad and barrel-chested, the widest person in the village.",
}

SKIN = ["very dark brown", "dark brown", "mid brown", "light tan", "pale"]

HAIRSTYLE = {
    "calvo": "Bald on top, with a fringe of hair around the sides only.",
    "corto": "The hair is cropped short and close to the skull.",
    "revuelto": "The hair is short and sticking up in tufts.",
    "recogido": "The hair is gathered into a topknot above the forehead.",
    "largo": "The hair is long and loose, falling well past the shoulders.",
    "trenza": "The hair is pulled into one thick braid.",
}

HAIRCOLOUR = {
    "black": "black", "dark": "very dark brown", "brown": "brown",
    "chestnut": "reddish chestnut", "red": "bright rust red",
    "fair": "dirty blond", "grey": "iron grey", "white": "white",
}

DRESS = {
    "hide": "a plain brown hide wrap",
    "pale_hide": "a pale, almost sand-coloured hide wrap",
    "fur": "a heavy dark fur draped over one shoulder",
    "dark_fur": "a very dark, near-black fur",
    "grass": "a coarse skirt of woven dry grass, olive green",
    "ochre": "a hide dyed a strong yellow ochre",
    "ash": "a grey, ash-stained hide",
}

TRADE = {
    "pesca": "pesca", "piedra": "piedra", "madera": "madera",
    "campo": "campo", "fuego": "fuego", "hierbas": "hierbas",
    "caza": "caza", "cuero": "cuero", "ninguno": "sin oficio",
}

# The band, named rather than left to the reference image. The reference does
# carry it, and the order does say to match the reference - but a colour that is
# eight pixels wide in a 26x36 sheet is a colour a model can miss, and naming it
# costs a clause. These are `make_villagers.ACCENT` said out loud.
BAND = {
    "pesca": "muted slate blue",
    "piedra": "cool blue-grey",
    "madera": "dark wood brown",
    "campo": "leaf green",
    "fuego": "burnt orange",
    "hierbas": "pale olive green",
    "caza": "deep blood red",
    "cuero": "tan leather brown",
}

# Shared by all sixty sheets, and lifted nearly whole from the caveman's own
# order in the appendix, because it is the part that was won by failing twice.
# The last sentence of it is the entire brief.
CARTOON = """This is a CARTOON CHARACTER, not a realistic human. Exaggerate:
- The head, including the hair, is about one third of the total height. It is
  deliberately too big for the body.
- The hair is one solid rounded mass with a clear outline, not individual
  strands.
- The hands and feet are simple rounded shapes, not drawn finger by finger.
- Two dark dots and a line are enough for the face.

Draw with flat areas of colour and hard edges: about four tones for skin and
four for the clothing, each a clear shape with a visible boundary. No muscle
definition, no soft shading inside a limb, no rendering of individual fibres or
hairs. Detail here means clearer shapes, not more of them."""

# Also from the appendix, also unchanged, also earned: two batches came back
# with a second row of legs underneath and with labels written across them.
CYCLE = """Draw 8 frames in ONE horizontal row, left to right: a complete walk
cycle.
1. contact: right leg forward heel down, left leg back toe down, arms opposite
2. down: weight over the front leg, body at its lowest, knees bent
3. pass: legs together, the back leg swinging through, body rising
4. up: body at its highest, pushing off the back toe
5. contact again, mirrored
6. down, mirrored
7. pass, mirrored
8. up, mirrored

Frame 8 leads back into frame 1. The head bobs down in frames 2 and 6 and up in
4 and 8, by a small amount.

The stride has to be BIG. On the contact frames 1 and 5 the two feet are at
least a third of the whole figure's height apart from each other. On the pass
frames 3 and 7 the legs are together and the two feet touch or overlap, so that
you can see only one leg. A walk where the feet stay the same distance apart in
all eight frames is not a walk, it is a figure being slid along the ground.

In every frame the body stays centred on the same vertical line, and the bottom
of the lower foot sits on one common horizontal line across the whole row.

Draw EXACTLY 8 figures. Not 9, not 10, not 12. Count them before you finish.

The canvas must be TALLER than the figure. Leave a wide band of empty
background above the top of the hair and below the soles of the feet: nothing
may touch the top edge or the bottom edge of the image anywhere in the row. If
the figure is 400 pixels tall, the canvas is at least 600 pixels tall.

Draw nothing else anywhere on the canvas: no second row, no extra legs, no
ground shadow, no contact shadow under the feet, no labels, no text."""

VIEWS = {
    "lado": """Seen from the SIDE, walking to the right. This is a profile: the
shoulders are in line with each other, one arm is in front of the body and the
other is hidden behind it, and you can see only ONE eye and ONE ear. The nose is
in silhouette. NOT facing the viewer.""",
    "frente": """Seen from the FRONT, walking towards the viewer. Both eyes are
visible, both arms are at the sides and swing past the hips.""",
    "espalda": """Seen from BEHIND, walking away from the viewer. No face is
visible at all - the back of the head and the hair fill it. Both arms swing at
the sides.""",
}


def describe(v):
    """The person, in the words an image model takes."""
    who = PERSON[(v["age"], v["sex"])]
    style, colour = v["hair"]
    lines = [
        "%s, a stone age villager." % who.capitalize(),
        BUILD[v["build"]],
        "Skin is %s." % SKIN[v["skin"]],
        "%s The hair is %s." % (HAIRSTYLE[style], HAIRCOLOUR[colour]),
        "Wearing %s." % DRESS[v["wear"]],
    ]
    if v["focus"] != "ninguno":
        # A band and not a held object, and that is a real constraint rather
        # than a preference: anything carried changes the silhouette frame by
        # frame, which breaks both the width the importer measures and the
        # anchor it centres on. These sheets are walking, nothing else.
        lines.append("Wearing a narrow %s band across the chest, from one"
                     " shoulder to the opposite hip. Carrying NOTHING in either"
                     " hand - no tools, no baskets, no weapons."
                     % BAND[v["focus"]])
    return "\n".join(lines)


def order(which, view):
    v = VILLAGERS[which]
    return "\n\n".join([
        "Pixel-art sprite sheet on a PURE BLACK background.",
        describe(v),
        VIEWS[view],
        CARTOON,
        CYCLE,
        # The number that the appendix says is the one to fix, because a barrel
        # and a stick cannot look like the same person once both are scaled to
        # the same height.
        "Measured across the widest point including the arms, the figure is 0.6"
        " times as wide as it is tall. If it is 400 pixels from the sole of the"
        " foot to the top of the hair, it is about 240 pixels wide.",
        "No checkerboard, no transparency, no colour swatches, no legend, no"
        " labels, no text, no border, no drop shadow, no shadow on the ground.",
        # Long hair at 36 pixels tall is a black cape if you let it be one.
        # The first sheet that came back had it swallowing the whole figure
        # from the front, which is a person-shaped hole rather than a person.
        "The hair must not hide the body. The shoulders, both arms and the"
        " outline of the torso stay clearly visible and clearly separate from"
        " the hair, whatever the hairstyle is.",
        "Match the attached reference exactly for palette, build, hair and"
        " clothing: it is the same person.",
    ])


def one(which):
    v = VILLAGERS[which]
    tall = FRAME_H[v["age"]]
    print("=" * 72)
    print("%02d  %s - %s, %s, %s, %s" % (which, v["name"], v["age"],
        "mujer" if v["sex"] == "f" else "hombre", v["build"],
        TRADE[v["focus"]]))
    print("=" * 72)
    print("Adjunta como referencia: assets/villager_%02d.png" % which)
    print("Al volver:")
    print("  python3 tools/import_art.py villagers \\")
    print("      art_src/%02d_lado.png art_src/%02d_frente.png \\" % (which, which))
    print("      art_src/%02d_espalda.png %d %d" % (which, which, tall))
    print("  (%d es frame_h: la altura de un %s)" % (tall, v["age"]))
    for view in ("lado", "frente", "espalda"):
        print("\n--- %s ---\n" % view)
        print(order(which, view))
    print()


def index():
    print("Los veinte. `villager_prompts.py <n>` saca los tres encargos de uno.\n")
    print(" n   nombre   quien                              alto  banda")
    for which, v in enumerate(VILLAGERS):
        print("%2d   %-7s  %-33s  %2d    %s" % (which, v["name"],
            PERSON[(v["age"], v["sex"])], FRAME_H[v["age"]], v["focus"]))


## The reference card: who this person is, blown up big enough to read.
##
## Front and back only, and the side row deliberately left out. The drawn
## villagers are honest about most things and not about that one: their "side"
## is barely narrower than their front, because a generator drawing a true
## profile at 26x36 was not worth the columns. Attaching it would be teaching
## the model the exact mistake the appendix records as the first one the
## caveman's own sheets made - three views that all faced the camera, so
## walking right and walking down looked the same. The order describes the
## profile in words instead, which is what fixed it the first time.
##
## One frame each, the standing one, because this card is not saying how to
## walk - the order spends a whole paragraph on that. It is saying who.
def reference(which):
    src = os.path.join(ROOT, "assets", "villager_%02d.png" % which)
    width, height, rows = decode_png(src)
    cell_w, cell_h = width // 8, height // 3
    pad = 4
    card = []
    for y in range(cell_h):
        line = []
        for row in (1, 2):                      # FRONT, BACK
            top = row * cell_h + y
            for x in range(cell_w * 2, cell_w * 3):   # the standing frame
                line.append(rows[top][x])
            line.extend([(0, 0, 0, 0)] * pad)
        card.append(line)
    big = [[card[y // ZOOM][x // ZOOM] for x in range(len(card[0]) * ZOOM)]
           for y in range(cell_h * ZOOM)]
    out = os.path.join(ROOT, "art_src", "ref_%02d.png" % which)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    write_png(out, big)
    print("adjunta este fichero al encargo: es esta persona de frente y de")
    print("espaldas. La vista de lado va descrita con palabras a proposito.")


def main(argv):
    if argv and argv[0] == "ref":
        reference(int(argv[1]))
    elif len(argv) > 1:
        if argv[1] not in VIEWS:
            raise SystemExit("la vista es %s" % ", ".join(VIEWS))
        print(order(int(argv[0]), argv[1]))
    elif argv:
        one(int(argv[0]))
    else:
        index()


if __name__ == "__main__":
    main(sys.argv[1:])
