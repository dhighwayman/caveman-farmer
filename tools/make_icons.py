#!/usr/bin/env python3
"""Draws the HUD icons that no generated image gave us, into assets/ui/.

The other three counters came out of `import_art.py icons`, from art_src/. The
fish is here because asking a model for one 24x24 counter icon, keying out what
came back and fixing it is more work than placing 200 pixels — the same trade
`make_font.py` makes for its glyphs.

Written as one string per row, one character per pixel. Describing the shape as
geometry was tried first and abandoned: an ellipse and a wedge at this size come
out as a blob, because there are not enough pixels for a curve to be a curve.
Twenty rows you can read is better than a formula you cannot picture.

`import_art.py`'s `outline()` draws the border, which is why the art below is
22x22 and the file that lands is 24x24 — the outline grows it by one a side.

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

ICONS = [("icon_fish", FISH)]


def to_frame(rows):
    width = len(rows[0])
    assert all(len(row) == width for row in rows), "rows are not the same length"
    return [[PALETTE[ch] for ch in row] for row in rows]


def preview(rows):
    """Prints the art back with the transparent pixels blanked, so a row that is
    one character out is visible instead of merely wrong."""
    for row in rows:
        print("  " + row.replace(".", " "))


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "preview":
        for name, rows in ICONS:
            print(name)
            preview(rows)
        return
    for name, rows in ICONS:
        ink = ink_of([tone[:3] for key, tone in PALETTE.items() if key != "."])
        write_png(os.path.join(UI, name + ".png"), outline(to_frame(rows), ink))


if __name__ == "__main__":
    main()
