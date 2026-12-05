#!/usr/bin/env python3
"""Draws the icons that no generated image gave us, into assets/ui/.

The other three counters came out of `import_art.py icons`, and three of the four
tools out of `import_art.py tool_icons`. The fish, the meat, the fishing rod, the hoe and the spear are here
because asking a model for one small icon, keying out what came back and fixing
it is more work than placing 200 pixels — the same trade `make_font.py` makes for
its glyphs.

The rod is here for a sharper reason than the fish, and it is worth knowing before
you try to generate one: **a hanging cord does not survive being scaled down.** The
generated rod was a fine drawing at 200 pixels and arrived at 20 as a stick with
three orphan specks beside it, because that is what a one-pixel thread quantises
to. Drawn at the size it is used, the cord is a deliberate line of pixels and the
float is a deliberate pair, so both are still there.

Written as one string per row, one character per pixel. Describing the shape as
geometry was tried first and abandoned: an ellipse and a wedge at this size come
out as a blob, because there are not enough pixels for a curve to be a curve.
Twenty rows you can read is better than a formula you cannot picture.

`import_art.py`'s `outline()` draws the border, which is why the art below is two
pixels smaller than the file that lands: the outline grows it by one a side. The
counters are 24x24 and the tools 20x20, which is the box `ToolSlot` gives them.

    python3 tools/make_icons.py            # write the PNGs
    python3 tools/make_icons.py preview    # print them as text instead

"""

import os
import sys

from import_art import ink_of, outline, write_png

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, "assets", "ui")

# Lit from above like every other sprite in the game: the pale belly along the
# bottom is what makes the fish read as round rather than as a leaf. Three flat
# bands and no ramp between them, because at this size a gradient is mud.
PALETTE = {
    ".": (0, 0, 0, 0),
    "d": (72, 130, 158, 255),    # back
    "s": (112, 178, 200, 255),   # flank
    "l": (176, 222, 234, 255),   # belly
    "e": (246, 250, 253, 255),   # eye
}

# Facing left, tail to the right. The fork in the tail is the one detail worth
# spending pixels on: it is what says "fish" rather than "pebble".
FISH = [
    "......................",
    "......................",
    "......................",
    "......................",
    "......................",
    "........ddd...........",
    "......ddddddd......ddd",
    "...ddddddddddd....dddd",
    "..ddddddddddddd..dddd.",
    ".sssesssssssssssss....",
    ".ssssssssssssssss.....",
    ".ssssssssssssssss.....",
    ".llllllllllllllllll...",
    "..lllllllllllll..llll.",
    "...lllllllllll....llll",
    "......lllllll......lll",
    "........lll...........",
    "......................",
    "......................",
    "......................",
    "......................",
    "......................",
]

# The four tones the imported tool icons came back with, so the four sit together
# as one set: the axe and the pick are made of these same browns.
TOOL_PALETTE = {
    ".": (0, 0, 0, 0),
    "w": (107, 67, 37, 255),     # the lit side of the pole
    "d": (82, 52, 30, 255),      # its shaded side
    "c": (176, 148, 118, 255),   # the line, and the lashing on the hoe
    "f": (132, 116, 100, 255),   # the float
    "s": (150, 146, 140, 255),   # the lit face of a stone blade
    "k": (96, 94, 92, 255),      # its shaded face
}

# Two pixels of pole is the least that still reads as a rod and not as a scratch,
# three at the butt because a rod tapers, and the line hangs clear of it — drawn
# against the pole it merges into the outline and the rod is a stick again. The
# float is three wide against the line's one for the same reason: with the outline
# on, a two-pixel bulge on a one-pixel thread is not a bulge, it is a thicker
# thread.
ROD = [
    "..................",
    "..................",
    "...............wd.",
    "..............wdc.",
    ".............wd.c.",
    "............wd..c.",
    "...........wd...c.",
    "..........wd....c.",
    ".........wd.....c.",
    "........wd......c.",
    ".......wd.......c.",
    "......wd.......cff",
    ".....wd........fff",
    "....wd............",
    "...wdd............",
    "..wdd.............",
    "..................",
    "..................",
]

# The hoe is here rather than in a generated batch for the same reason the rod is,
# and then one more: it arrived late. Regenerating `tool_icons` to add a fourth
# would have redrawn the axe, the pick and the fire along with it, because the
# batch is what shares a palette - three icons you are happy with are not worth
# risking on a fourth. Drawn against `TOOL_PALETTE` it sits with them anyway.
#
# It is read as a diagonal handle with a stone blade lashed across its foot. The
# blade is *wider than it is deep*, which is the one thing that stops it reading
# as a pick: a pick is a spike and a hoe is an edge, and at twenty pixels that
# difference is about four of them.
HOE = [
    "..................",
    "..............ww..",
    ".............wwd..",
    "............wwd...",
    "...........wwd....",
    "..........wwd.....",
    ".........wwd......",
    "........wwd.......",
    ".......wwd........",
    "......cwwd........",
    ".....ccwdc........",
    "....sscwd.........",
    "...ssssk..........",
    "..sssskk..........",
    "..sssskk..........",
    "...ssskk..........",
    "....skk...........",
    "..................",
]

# The spear: the longest thing he carries, so the full diagonal of the box, with
# a knapped flint head lashed to the top. The head is a leaf - widest a third of
# the way up - which is what stops it reading as the pick's spike.
SPEAR = [
    "..............sss.",
    ".............sssk.",
    "............ssskk.",
    "...........ssskk..",
    "...........cskk...",
    "..........wcc.....",
    ".........wwd......",
    "........wwd.......",
    ".......wwd........",
    "......wwd.........",
    ".....wwd..........",
    "....wwd...........",
    "...wwd............",
    "..wwd.............",
    ".wwd..............",
    ".wd...............",
    "..................",
    "..................",
]

# A haunch: dark red meat round a pale knuckle of bone sticking out at the lower
# left, the shape every picture of meat in any game has, because it is the one
# that says "meat" and not "a red stone".
MEAT_PALETTE = {
    ".": (0, 0, 0, 0),
    "d": (128, 40, 34, 255),     # the meat in shadow
    "m": (176, 62, 48, 255),     # the meat
    "l": (214, 108, 84, 255),    # where the light catches it
    "f": (236, 214, 176, 255),   # the fat round its edge
    "b": (232, 226, 210, 255),   # bone
    "k": (188, 180, 160, 255),   # bone in shadow
}
MEAT = [
    "......................",
    "......................",
    "...........fffff......",
    ".........ffmmmmmff....",
    "........fmmllllmmmf...",
    ".......fmmlllllmmmdf..",
    "......fmmmlllmmmmmdf..",
    "......fmmmmmmmmmmmdf..",
    "......fmmmmmmmmmmddf..",
    ".......fmmmmmmmmmddf..",
    ".......fdmmmmmmmddf...",
    "........fdmmmmmddf....",
    ".......kbfdddddff.....",
    "......kbbbfffff.......",
    ".....bbbk.............",
    "...bbbbk..............",
    "..bbbbk...............",
    "..bbbk................",
    "...bk.................",
    "......................",
    "......................",
    "......................",
]

# The bin on a saved game's slot: a wicker basket, the one thing to throw
# something into that a cave would have, with a gnawed bone over the rim so it
# reads as rubbish rather than as a basket of anything worth keeping. Bands of
# light and dark weave, a darker cord every third row.
BASKET_PALETTE = {
    ".": (0, 0, 0, 0),
    "r": (122, 84, 46, 255),     # rim and foot
    "w": (214, 172, 104, 255),   # wicker in the light
    "m": (170, 124, 68, 255),    # wicker in shadow
    "d": (110, 74, 40, 255),     # the cord between bands
    "b": (232, 226, 210, 255),   # bone
    "k": (188, 180, 160, 255),   # bone in shadow
}
BASKET = [
    "......................",
    "......................",
    "...........bb.........",
    "..........bkkb........",
    "...........kb.........",
    "............bb........",
    "....rrrrrrrrbkrrrr....",
    "...rwwwwwwwwwwwwwwr...",
    "...rddddddddddddddr...",
    "....wmwmwmwmwmwmwm....",
    "....mwmwmwmwmwmwmw....",
    "....dddddddddddddd....",
    "....wmwmwmwmwmwmwm....",
    ".....wmwmwmwmwmwm.....",
    ".....dddddddddddd.....",
    ".....wmwmwmwmwmwm.....",
    ".....mwmwmwmwmwmw.....",
    ".....dddddddddddd.....",
    "......wmwmwmwmwm......",
    "......rrrrrrrrrr......",
    "......................",
    "......................",
]

# What a crop gives besides its seed, for the cantina: a sheaf of ears for the
# two cereals and a heap of pods for the two pulses. One drawing each, coloured
# per crop, the way a crop's seed is one heap of grain in four colours
# (`Crop.draw_seeds`); the sheaf is not the grain, so the shelf of what you
# harvested never reads as a second shelf of seed.
SHEAF = [
    "......................",
    "......................",
    "........e..e..e.......",
    ".......eEe.Ee.eE......",
    "......eEe.eEe.eEe.....",
    "......Ee.eEeEe.Ee.....",
    ".......EeEeEeEeE......",
    "........EeEeEeE.......",
    ".........sEsEs........",
    "..........sss.........",
    "..........sss.........",
    ".........ttttt........",
    "..........sss.........",
    ".........sssss........",
    "........ss.s.ss.......",
    ".......ss..s..ss......",
    "......ss...s...ss.....",
    "......................",
    "......................",
    "......................",
    "......................",
    "......................",
]
PODS = [
    "......................",
    "......................",
    "......................",
    "......................",
    "...........s..........",
    "..........s...........",
    ".......EEEEe..........",
    "......EeoeoeE.........",
    ".....EeoeoeoE..s......",
    ".....EEEEEEEE.s.......",
    "........EEEEEeE.......",
    ".......EeoeoeoeE......",
    "......EeoeoeoeoE......",
    "...EEEEEEEEEEEEE......",
    "..EeoeoeoeE...........",
    "..EeoeoeoeE...........",
    "...EEEEEEE............",
    "......................",
    "......................",
    "......................",
    "......................",
    "......................",
]


def crop_palette(light, dark, stalk, tie=(122, 84, 46, 255), seed=None):
    return {".": (0, 0, 0, 0), "e": light, "E": dark, "s": stalk, "t": tie,
            "o": seed or dark}


SHEAF_WHEAT = crop_palette((236, 196, 98, 255), (184, 136, 52, 255), (160, 132, 60, 255))
SHEAF_BARLEY = crop_palette((226, 220, 150, 255), (168, 160, 92, 255), (150, 146, 84, 255))
PODS_LENTIL = crop_palette((186, 146, 84, 255), (120, 88, 46, 255), (104, 120, 60, 255),
                           seed=(176, 96, 58, 255))
PODS_PEA = crop_palette((150, 196, 92, 255), (82, 128, 50, 255), (82, 128, 50, 255),
                        seed=(196, 228, 120, 255))

# A cooked dish, for the cantina: an earthenware bowl with the food heaped in
# it, steam over it. One bowl, four fillings - what tells them apart is the
# colour of what is in it, and its name beside it.
BOWL = [
    "......................",
    "......................",
    ".........v...v........",
    "........v...v.........",
    ".........v...v........",
    "........v...v.........",
    "......................",
    ".......ffffffff.......",
    ".....ffFfFffFfFff.....",
    "...ffFfFffFffFffFff...",
    "..rrrrrrrrrrrrrrrrrr..",
    "..cllllllllllllllllc..",
    "...cllllllllllllllc...",
    "...ccllllllllllllcc...",
    "....cccllllllllccc....",
    ".....cccccccccccc.....",
    ".......cccccccc.......",
    "........rrrrrr........",
    "......................",
    "......................",
    "......................",
    "......................",
]


def bowl_palette(food, lump):
    return {".": (0, 0, 0, 0), "v": (236, 232, 222, 150), "f": food, "F": lump,
            "r": (122, 70, 40, 255), "l": (196, 116, 64, 255), "c": (150, 84, 46, 255)}


BOWL_PORRIDGE = bowl_palette((238, 220, 170, 255), (204, 176, 112, 255))
BOWL_CAKE = bowl_palette((214, 168, 92, 255), (170, 118, 56, 255))
BOWL_MASH = bowl_palette((150, 196, 92, 255), (104, 150, 60, 255))
BOWL_STEW = bowl_palette((150, 92, 52, 255), (196, 228, 120, 255))

ICONS = [("icon_fish", FISH, PALETTE), ("icon_rod", ROD, TOOL_PALETTE),
         ("icon_hoe", HOE, TOOL_PALETTE), ("icon_spear", SPEAR, TOOL_PALETTE),
         ("icon_meat", MEAT, MEAT_PALETTE), ("icon_bin", BASKET, BASKET_PALETTE),
         ("icon_crop_0", SHEAF, SHEAF_WHEAT), ("icon_crop_1", SHEAF, SHEAF_BARLEY),
         ("icon_crop_2", PODS, PODS_LENTIL), ("icon_crop_3", PODS, PODS_PEA),
         ("icon_dish_0", BOWL, BOWL_PORRIDGE), ("icon_dish_1", BOWL, BOWL_CAKE),
         ("icon_dish_2", BOWL, BOWL_MASH), ("icon_dish_3", BOWL, BOWL_STEW)]


def to_frame(rows, palette):
    width = len(rows[0])
    assert all(len(row) == width for row in rows), "rows are not the same length"
    return [[palette[ch] for ch in row] for row in rows]


def preview(rows):
    """Prints the art back with the transparent pixels blanked, so a row that is
    one character out is visible instead of merely wrong."""
    for row in rows:
        print("  " + row.replace(".", " "))


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "preview":
        for name, rows, _ in ICONS:
            print(name)
            preview(rows)
        return
    for name, rows, palette in ICONS:
        ink = ink_of([tone[:3] for key, tone in palette.items() if key != "."])
        write_png(os.path.join(UI, name + ".png"),
                  outline(to_frame(rows, palette), ink))


if __name__ == "__main__":
    main()
