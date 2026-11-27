#!/usr/bin/env python3
"""Turns a PixelLab character export into something the game or the importer reads.

    python3 tools/pixellab.py <export dir>                                 # what is in it
    python3 tools/pixellab.py <export dir> <animation> <out.png> <dir> ... # a sheet, as drawn
    python3 tools/pixellab.py <export dir> <animation> <dir> ...           # strips to import
    python3 tools/pixellab.py tileset <godot png> <out.png>                # a ground tileset

    python3 tools/pixellab.py art_src/pixellab/caveman Walking player_walk.png \\
        east south-east south south-west west north-west north north-east

PixelLab hands out a zip of single frames, one PNG per frame per direction, and
a `metadata.json` that says which file is which. There are two things to do
with them, and which one depends on whether the drawing is already the size the
game wants.

**A sheet** is for when it is. The frames go into `assets/` exactly as PixelLab
drew them - no resampling, no new palette, no redrawn outline - one row per
direction in the order given. This is what the caveman uses: he is drawn at
PixelLab's own size, about sixty pixels, because every step `import_art.py`
takes to make a big painting into small pixel art is a step that throws detail
away, and this art is pixel art already. It is also why nothing here scales at
draw time: a sprite shrunk on screen shimmers as it moves.

**Strips** are for when it is not - something that has to stand in a cell this
export was not drawn for. One horizontal strip per direction, which is the shape
`import_art.py` reads, and it does the rest: scale per source, one palette
across the batch, anchoring on the head.

It is a script of its own rather than a mode of the importer because the
importer is copied whole into the course, and a lesson should not have to change
because one more website exists.

The frames are read through the metadata rather than by globbing the folders,
because the metadata is what holds the order: `frame_000` sorts before
`frame_010`, but only by luck of the zero padding, and the animation names on
disk are cut to fifty characters while the metadata's keys are not.

**A tileset** is the third thing, and it is not a zip: PixelLab's tileset tool
hands out one PNG per pair of grounds, and its Godot export is laid out as
Godot's "blob" template - twelve by four tiles of 64 pixels, every way the upper
ground can sit against the lower. `World.BLOB` is the table of which tile is
which, and it is the layout rather than the drawing, so this only has to check
the size: a tileset that is not twelve by four is not that layout, and the table
would put every edge on the wrong side.

Unzip the export into `art_src/pixellab/<name>/` first. `art_src/` is not in git;
strips are written next to the export they came from, sheets into `assets/`.
"""

import json
import os
import sys

from import_art import ALPHA_CUT, ASSETS, decode_png, write_png

## The flat grey PixelLab sometimes draws under the feet, and only sometimes: of
## the caveman's walk it put one under the front view and none under the side or
## the back. Left in, it is a shadow that appears when he walks down the screen
## and vanishes when he turns, flickering, because it is not in every frame
## either. It is one exact colour that nothing else in a character uses, so it
## is removed by colour - and counted, so a new export whose shadow is some other
## grey says so instead of quietly keeping it.
SHADOW = (127, 126, 127)

## Empty space around every frame of a strip, above and below as well as
## between. Between, because `find_frames` splits on empty columns, and a frame
## whose arm reaches the edge of its 64-pixel canvas would touch the next one and
## come back as a single, very wide caveman. Above and below, because PixelLab
## draws the figure right up to the edge - the top of the hair in the front walk
## is on row 0 - and `load_keyed` floods inwards from the image border through
## anything dark and neutral, which is exactly what an outline is. It ate the top
## of his head.
GAP = 8


def load(folder):
    with open(os.path.join(folder, "metadata.json")) as f:
        return json.load(f)


def animations(meta):
    """Every animation in the export, by name: {name: {direction: [paths]}}."""
    found = {}
    for state in meta["states"]:
        found.update(state["frames"].get("animations", {}))
    return found


def describe(folder):
    meta = load(folder)
    for state in meta["states"]:
        c = state["character"]
        print("%s: %dx%d, vista %s, %d direcciones" % (c["name"],
            c["size"]["width"], c["size"]["height"], c["view"], c["directions"]))
    for name, dirs in sorted(animations(meta).items()):
        counts = sorted({len(v) for v in dirs.values()})
        print("  %-52s %d direcciones, %s fotogramas" % (name, len(dirs),
            "/".join(str(n) for n in counts)))


def frames_of(folder, paths):
    """The frames as drawn, shadow removed, and how many pixels of it there were."""
    frames, dropped = [], 0
    for rel in paths:
        _, _, rows = decode_png(os.path.join(folder, rel))
        for line in rows:
            for x, px in enumerate(line):
                if px[3] >= ALPHA_CUT and px[:3] == SHADOW:
                    line[x] = (0, 0, 0, 0)
                    dropped += 1
        frames.append(rows)
    return frames, dropped


def strip(frames):
    """The frames side by side on one transparent row, with room round each."""
    height = max(len(f) for f in frames) + GAP * 2
    width = sum(len(f[0]) for f in frames) + GAP * (len(frames) + 1)
    out = [[(0, 0, 0, 0)] * width for _ in range(height)]
    x = GAP
    for f in frames:
        for y, line in enumerate(f):
            out[GAP + y][x:x + len(line)] = line
        x += len(f[0]) + GAP
    return out


def sheet(rows_of_frames):
    """One row per direction, every frame cut with the same box.

    The same box for all of them, not one per frame, and that is the whole trick:
    PixelLab puts every direction on the same canvas with the figure already
    registered on it, feet on one line and body on one centre, so cutting each
    frame to its own bounds would throw that registration away and the importer
    would have to guess it back. The box is the smallest that holds every opaque
    pixel of every frame, widened to be symmetric about the canvas centre - so
    the figure's centre is the cell's - and made even both ways so that the
    sprite's offset lands on whole pixels.
    """
    canvas_w = len(rows_of_frames[0][0][0])
    x0, y0, x1, y1 = canvas_w, None, 0, 0
    for frames in rows_of_frames:
        for f in frames:
            for y, line in enumerate(f):
                for x, px in enumerate(line):
                    if px[3] >= ALPHA_CUT:
                        x0, x1 = min(x0, x), max(x1, x + 1)
                        y0 = y if y0 is None else min(y0, y)
                        y1 = max(y1, y + 1)
    half = max(canvas_w // 2 - x0, x1 - canvas_w // 2)
    left = canvas_w // 2 - half
    cell_w = half * 2
    cell_h = (y1 - y0) + (y1 - y0) % 2
    top = y1 - cell_h               # an odd height grows upwards: feet stay down
    columns = max(len(frames) for frames in rows_of_frames)
    out = [[(0, 0, 0, 0)] * (cell_w * columns)
           for _ in range(cell_h * len(rows_of_frames))]
    for r, frames in enumerate(rows_of_frames):
        for c, f in enumerate(frames):
            for y in range(cell_h):
                sy = top + y
                if 0 <= sy < len(f):
                    out[r * cell_h + y][c * cell_w:(c + 1) * cell_w] = \
                        f[sy][left:left + cell_w]
    return out, cell_w, cell_h, columns


## The Godot blob layout: twelve tiles by four, each this many pixels square.
BLOB_TILE = 64
BLOB_GRID = (12, 4)


def tileset(source, target):
    width, height, rows = decode_png(source)
    want = (BLOB_GRID[0] * BLOB_TILE, BLOB_GRID[1] * BLOB_TILE)
    if (width, height) != want:
        raise SystemExit("%s mide %dx%d, y un tileset de Godot de PixelLab mide %dx%d"
                         % (source, width, height, want[0], want[1]))
    write_png(os.path.join(ASSETS, target), rows)


def main(argv):
    if not argv:
        raise SystemExit(__doc__)
    if argv[0] == "tileset":
        tileset(argv[1], argv[2])
        return
    folder = argv[0]
    if len(argv) == 1:
        describe(folder)
        return
    name = argv[1]
    target = next((a for a in argv[2:] if a.lower().endswith(".png")), None)
    directions = [a for a in argv[2:] if a != target]
    anims = animations(load(folder))
    if name not in anims:
        raise SystemExit("no hay animacion %r; hay: %s" % (name, ", ".join(sorted(anims))))
    for d in directions:
        if d not in anims[name]:
            raise SystemExit("%s no tiene la direccion %r; tiene: %s"
                             % (name, d, ", ".join(sorted(anims[name]))))

    rows, written = [], []
    for d in directions:
        frames, dropped = frames_of(folder, anims[name][d])
        print("%s %s: %d fotogramas, %d px de sombra quitados"
              % (name, d, len(frames), dropped))
        if target:
            rows.append(frames)
        else:
            out = os.path.join(folder, "%s_%s.png" % (name, d))
            write_png(out, strip(frames))
            written.append(out)

    if target:
        pixels, cell_w, cell_h, columns = sheet(rows)
        write_png(os.path.join(ASSETS, target), pixels)
        print("celda %dx%d, %d columnas, %d filas -> offset = (0, %d)"
              % (cell_w, cell_h, columns, len(rows), -cell_h // 2))
    else:
        print("\nlas tiras van en este orden a import_art.py, por ejemplo:")
        print("  python3 tools/import_art.py character " + " ".join(written))


if __name__ == "__main__":
    main(sys.argv[1:])
