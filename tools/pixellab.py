#!/usr/bin/env python3
"""Turns a PixelLab character export into something the game or the importer reads.

    python3 tools/pixellab.py <export dir>                                 # what is in it
    python3 tools/pixellab.py <export dir> <animation> <out.png> <dir> ... # a sheet, as drawn
    python3 tools/pixellab.py <export dir> <animation> <dir> ...           # strips to import
    python3 tools/pixellab.py tileset <godot png> <out.png>                # a ground tileset
    python3 tools/pixellab.py face <wang png> x,y <out.png>                 # one face as a whole set
    python3 tools/pixellab.py objects <dir> <out.png> <row> ...            # objects, one row each
    python3 tools/pixellab.py actions <export dir> <out.png> <word,...> <dir> ... # actions, a row per direction
    python3 tools/pixellab.py stores <dir> <room.png> <out.png> x,y,w,h <level> ... # a store, empty to full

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

**Objects** are the fourth, and they come out of PixelLab one per folder with no
directions: a picture, and the animations made from it. `objects` lays them out
one row per look, and a row is pieces joined with `+`:

    tree_pine@swaying+tree_pine@shaking+tree_pine@tips   # three animations, end to end
    grass_cut@grows#0                                    # one frame of one
    stump                                                # the picture itself
    boulder&boulder_worn_1                               # a state, on its source's canvas
    plain_small_purple_wildflowers@noddin!               # specks cleared, see below

`@` picks an animation by any word of its name - PixelLab cuts the folder names
at fifty characters and once spelled "leaves" as "leves", so a word is what
survives - and `#` one frame of it. What the frames *are* is the game's to say,
in `Harvestable.LOOKS`; this prints how many each piece gave, to copy there.
A `!` at the end clears that piece's specks (`despeck`), for the one animation
that set a stray pixel floating over a clump of grass: never the whole sheet,
because an object's sparks and smoke are made of exactly such specks.

Every piece is lined up on its **base**, the lowest drawn row of its own first
frame, rather than on its canvas: a stump on a 48 canvas and a tree on a 96 one
have to stand on the same line, and that line is what the node's origin is. Per
piece and not per row, because a row can be three separate pictures - a sprout,
a stalk, a ripe ear - that PixelLab stood at three different heights, while the
frames of one animation must keep the offsets it drew them at or the sway would
bounce. A piece joined with `&` instead keeps the base of the one before it: a
PixelLab *state* is the same object redrawn on the same canvas, so its canvas is
already the registration, and the boulder cracked open drops chips lower than
the boulder whole stood - lined up on its own lowest pixel, the rock would jump
up the moment you hit it.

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
    """Every animation in the export, by name: {name: {direction: [paths]}}.

    Plus `rotations`, the character standing, as an animation of one frame per
    direction: a template run has no standing frame of its own, and stacked as
    `rotations,running` the still and the run come out on one sheet, cut with
    one box."""
    found = {}
    for state in meta["states"]:
        found.update(state["frames"].get("animations", {}))
        still = state["frames"].get("rotations", {})
        if still and "rotations" not in found:
            found["rotations"] = {d: [p] for d, p in still.items()}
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


## Below this many pixels, a patch of a frame that touches nothing else is a
## speck rather than part of him. PixelLab's `v3` walks leave the odd one - a
## dash of outline a few pixels off his shoulder - and on a walk cycle a speck
## blinks. Only the character sheets are cleaned: an object's sparks and smoke
## are made of exactly such patches.
SPECK = 12


def despeck(frame):
    """Clears every patch of fewer than SPECK pixels that touches no other, and
    says how many pixels went. Eight-way neighbours, so a diagonal line is one
    patch, and a rod's thin shaft stays joined to the hand that holds it."""
    h, w = len(frame), len(frame[0])
    seen = [[False] * w for _ in range(h)]
    cleared = 0
    for y0 in range(h):
        for x0 in range(w):
            if seen[y0][x0] or frame[y0][x0][3] < ALPHA_CUT:
                continue
            patch, todo = [], [(x0, y0)]
            seen[y0][x0] = True
            while todo:
                x, y = todo.pop()
                patch.append((x, y))
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] \
                                and frame[ny][nx][3] >= ALPHA_CUT:
                            seen[ny][nx] = True
                            todo.append((nx, ny))
            if len(patch) < SPECK:
                for x, y in patch:
                    frame[y][x] = (0, 0, 0, 0)
                cleared += len(patch)
    return cleared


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


def centred(rows_of_frames):
    """Every frame on the largest canvas among them, centred on it.

    A `v3` animation is drawn on a canvas bigger than the character's own - room
    for a leap to stretch into - and PixelLab sets the character in the middle of
    it, so a still put in the middle of the same canvas stands exactly where the
    animation starts from."""
    w = max(len(f[0]) for frames in rows_of_frames for f in frames)
    h = max(len(f) for frames in rows_of_frames for f in frames)
    out = []
    for frames in rows_of_frames:
        row = []
        for f in frames:
            dx, dy = (w - len(f[0])) // 2, (h - len(f)) // 2
            big = [[(0, 0, 0, 0)] * w for _ in range(h)]
            for y, line in enumerate(f):
                big[dy + y][dx:dx + len(line)] = line
            row.append(big)
        out.append(row)
    return out


def sheet(rows_of_frames, measured=None):
    """One row per direction, every frame cut with the same box.

    The same box for all of them, not one per frame, and that is the whole trick:
    PixelLab puts every direction on the same canvas with the figure already
    registered on it, feet on one line and body on one centre, so cutting each
    frame to its own bounds would throw that registration away and the importer
    would have to guess it back. The box is the smallest that holds every opaque
    pixel of every frame, widened to be symmetric about the canvas centre - so
    the figure's centre is the cell's - and made even both ways so that the
    sprite's offset lands on whole pixels.

    `measured` is how many of the rows decide the box, all of them by default:
    rows added to a sheet later are cut with the box the sheet already has, so
    what was there before does not move by a pixel.
    """
    box = box_of(rows_of_frames[:measured])
    return cut(rows_of_frames, box), box[2], box[3], \
        max(len(frames) for frames in rows_of_frames)


def box_of(rows_of_frames):
    """(left, top, width, height) of `sheet`'s cell on these frames' canvas."""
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
    cell_h = (y1 - y0) + (y1 - y0) % 2
    # an odd height grows upwards: feet stay down
    return canvas_w // 2 - half, y1 - cell_h, half * 2, cell_h


def cut(rows_of_frames, box):
    left, top, cell_w, cell_h = box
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
    return out


def layer(rows, boxed, folders, target, directions):
    """Something worn over a walk - PixelLab equipment, one transparent picture a
    frame and heading in `folder/<direction>/frame_NNN.png`, registered on the
    walk's own canvas - cut on that canvas the way the walk is. Several folders,
    comma-separated, are stacked a block of headings each, on one cell.

    Its cell is its own (a sack sticks out past him), but placed by the same
    canvas, so the offset printed puts it on him exactly: the walk is not
    re-cut, and its sheet's offset is what this one's is worked out from.

    Except where the sheet in the game is not the export any more: six of the
    eight bare-handed rows of `player_walk.png` stand two pixels lower and two
    to the right of the same rows cut from today's export (they were cut when
    those headings had a smaller canvas). So each heading is moved by however
    far the game's sheet has him from the export's, measured, frame by frame,
    on the target's neighbour `player_walk.png` - the walk the layer is worn
    over - as the shift that lays the most of one figure on the other. It used
    to be only the top of his head, which found the drop and missed the step
    sideways, and the sack hung two pixels off his back."""
    worn = []
    for folder in folders.split(","):
        for d in directions:
            paths = sorted(os.listdir(os.path.join(folder, d)))
            frames = [decode_png(os.path.join(folder, d, p))[2] for p in paths]
            for f in frames:
                despeck(f)
            worn.append(frames)
    both = centred(rows + worn)
    body = box_of(both[:boxed] if boxed else both[:len(rows)])
    worn = both[len(rows):]
    _, _, game = decode_png(os.path.join(ASSETS, "player_walk.png"))
    ours = cut(both[:len(directions)], body)
    for r, d in enumerate(directions):
        moves = [_shift(game, ours, r, c, body) for c in range(len(worn[r]))]
        dx, dy = max(set(moves), key=moves.count)
        if not (dx or dy):
            continue
        print("%s: %+d, %+d px, como la hoja del juego" % (d, dx, dy))
        for row in range(r, len(worn), len(directions)):
            worn[row] = [_moved(f, dx, dy) for f in worn[row]]
    own = box_of(worn)
    write_png(os.path.join(ASSETS, target), cut(worn, own))
    shift = own[1] + own[3] // 2 - (body[1] + body[3] // 2)
    print("celda %dx%d, %d filas -> offset = (0, %d)"
          % (own[2], own[3], len(worn), -body[3] // 2 + shift))


def _shift(game, ours, row, column, box, reach=3):
    """How far one cell of `ours` has to move to lie on the same cell of `game`:
    the (dx, dy) within `reach` that lays the most opaque pixels on opaque ones."""
    _, _, w, h = box

    def figure(pixels):
        return {(x, y) for y in range(h) for x in range(w)
                if pixels[row * h + y][column * w + x][3] >= ALPHA_CUT}
    theirs, mine = figure(game), figure(ours)
    moves = [(dx, dy) for dy in range(-reach, reach + 1) for dx in range(-reach, reach + 1)]
    # Ties go to the smallest move, so a figure that already fits stays put.
    moves.sort(key=lambda m: abs(m[0]) + abs(m[1]))
    return max(moves, key=lambda m: len({(x + m[0], y + m[1]) for x, y in mine} & theirs))


def _moved(frame, dx, dy):
    """A frame moved right `dx` and down `dy` pixels on its own canvas."""
    width = len(frame[0])
    empty = (0, 0, 0, 0)
    lines = [[empty] * width] * dy + frame[:-dy] if dy > 0 else \
        frame[-dy:] + [[empty] * width] * -dy if dy < 0 else frame
    if dx > 0:
        return [[empty] * dx + line[:-dx] for line in lines]
    if dx < 0:
        return [line[-dx:] + [empty] * -dx for line in lines]
    return lines


## The Godot blob layout## The Godot blob layout: twelve tiles by four, each this many pixels square.
BLOB_TILE = 64
BLOB_GRID = (12, 4)


def tileset(source, target):
    width, height, rows = decode_png(source)
    want = (BLOB_GRID[0] * BLOB_TILE, BLOB_GRID[1] * BLOB_TILE)
    if (width, height) != want:
        raise SystemExit("%s mide %dx%d, y un tileset de Godot de PixelLab mide %dx%d"
                         % (source, width, height, want[0], want[1]))
    write_png(os.path.join(ASSETS, target), rows)


def face(source, at, target):
    """A blob-layout sheet with one terrain on every tile: the 64-pixel tile at
    `at` of a PixelLab Wang sheet (the one whose four corners are that
    terrain), repeated. For a ground of which only one face is ever drawn - the
    rocky path, whose edges are `ground.gd`'s - and whose Wang set is not in
    the blob layout the game's tilesets are."""
    _, _, rows = decode_png(source)
    x, y = (int(n) for n in at.split(","))
    tile = [line[x:x + BLOB_TILE] for line in rows[y:y + BLOB_TILE]]
    out = [[p for _ in range(BLOB_GRID[0]) for p in tile[r % BLOB_TILE]]
           for r in range(BLOB_GRID[1] * BLOB_TILE)]
    write_png(os.path.join(ASSETS, target), out)


def piece(folder, spec):
    """The frames one piece of a row names: `name`, `name@word` or `name@word#k`,
    any of them with a `!` to clear its specks."""
    clean = spec.endswith("!")
    name, _, rest = spec.rstrip("!").partition("@")
    word, _, pick = rest.partition("#")
    where = os.path.join(folder, name)
    if not word:
        shots = sorted(os.listdir(os.path.join(where, "rotations")))
        paths = [os.path.join("rotations", shots[0])]
    else:
        found = [a for a in sorted(os.listdir(os.path.join(where, "animations")))
                 if word in a]
        if len(found) != 1:
            raise SystemExit("%s: %r casa con %d animaciones" % (name, word, len(found)))
        frames = os.path.join("animations", found[0], "unknown")
        paths = [os.path.join(frames, f)
                 for f in sorted(os.listdir(os.path.join(where, frames)))]
        if pick:
            paths = [paths[int(pick)]]
    got, dropped = frames_of(where, paths)
    if clean:
        specks = sum(despeck(f) for f in got)
        print("  %s: %d px de motas quitados" % (name, specks))
    return got, dropped


def opaque_rows(frame):
    return [y for y, line in enumerate(frame) if any(p[3] >= ALPHA_CUT for p in line)]


def objects(folder, target, specs):
    rows = []
    for spec in specs:
        frames, counts = [], []
        for group in spec.split("+"):
            for n, part in enumerate(group.split("&")):
                got, dropped = piece(folder, part)
                if n == 0:
                    base = opaque_rows(got[0])[-1] + 1
                frames += [(f, base) for f in got]
                counts.append(len(got))
                if dropped:
                    print("  %s: %d px de sombra quitados" % (part, dropped))
        rows.append((spec, frames, counts))
    lay_out(rows, target)


def actions(folder, target, words, directions):
    """A character's animations, a row per direction each, laid out like objects.

    `words` is a comma-separated list, one per animation, in the order the game
    numbers its actions: the sheet is every direction of the first, then every
    direction of the second, so an action's rows start at its number times the
    number of directions. One sheet for all of them, so they share one cell and
    one offset and the sprite never has to be told which it is showing.

    The same layout and for the same reason: each row stands on the base of its
    own first frame, which for every action PixelLab drew is the caveman standing
    with his feet on the ground before he moves. That is what lines the action up
    with the walk - not the canvas, which is 84 here and 64 there, and on which
    the feet are two pixels lower than the centring would put them.
    """
    anims = animations(load(folder))
    rows = []
    for word in words.split(","):
        found = [a for a in anims if word in a]
        if len(found) != 1:
            raise SystemExit("%r casa con %d animaciones: %s" % (word, len(found), found))
        for d in directions:
            got, dropped = frames_of(folder, anims[found[0]][d])
            base = opaque_rows(got[0])[-1] + 1
            rows.append(("%s %s" % (word, d), [(f, base) for f in got], [len(got)]))
    lay_out(rows, target)


def lay_out(rows, target):

    # Above and below each piece's own base, and how far either side of its
    # canvas centre, across every frame - the cell is the largest of each.
    above = below = half = 0
    for _, frames, _ in rows:
        for f, base in frames:
            centre = len(f[0]) // 2
            drawn = opaque_rows(f)
            if not drawn:
                continue
            above = max(above, base - drawn[0])
            below = max(below, drawn[-1] + 1 - base)
            for line in f:
                xs = [x for x, p in enumerate(line) if p[3] >= ALPHA_CUT]
                if xs:
                    half = max(half, centre - xs[0], xs[-1] + 1 - centre)
    cell_w, cell_h = half * 2, above + below + (above + below) % 2
    columns = max(len(frames) for _, frames, _ in rows)
    out = [[(0, 0, 0, 0)] * (cell_w * columns) for _ in range(cell_h * len(rows))]
    for r, (spec, frames, counts) in enumerate(rows):
        for c, (f, base) in enumerate(frames):
            centre = len(f[0]) // 2
            for y in range(cell_h):
                sy = base - above + y
                if not 0 <= sy < len(f):
                    continue
                for x in range(cell_w):
                    sx = centre - half + x
                    if 0 <= sx < len(f[0]):
                        out[r * cell_h + y][c * cell_w + x] = f[sy][sx]
        print("fila %d: %s -> %s" % (r, spec, "+".join(str(n) for n in counts)))
    write_png(os.path.join(ASSETS, target), out)
    print("celda %dx%d, %d columnas, %d filas -> offset = (0, %d), base a %d px de arriba"
          % (cell_w, cell_h, columns, len(rows), cell_h // 2 - above, above))


def store_level(folder, room, box, spec):
    """One picture of a store: `room` is the room's own picture cut at `box`,
    a name is a PixelLab inpainting of that cut (`<name>.png` in `folder`),
    and `a+b@x,y,w,h` is `a` with that rectangle of `b` laid over it - the
    fishing hut half full is the empty baskets with the full ones' bottom
    two, which no generator would draw in the same place twice."""
    over = None
    if "+" in spec:
        spec, _, rest = spec.partition("+")
        name, _, rect = rest.partition("@")
        over = (store_level(folder, room, box, name), [int(n) for n in rect.split(",")])
    if spec == "room":
        x, y, w, h = box
        out = [line[x:x + w] for line in room[y:y + h]]
    else:
        width, height, out = decode_png(os.path.join(folder, spec + ".png"))
        if (width, height) != (box[2], box[3]):
            raise SystemExit("%s mide %dx%d y el corte %dx%d" % (spec, width, height, box[2], box[3]))
    out = [list(line) for line in out]
    if over:
        top, (x, y, w, h) = over
        for j in range(y, y + h):
            out[j][x:x + w] = top[j][x:x + w]
    return out


def stores(folder, picture, target, box, specs):
    """A store's heap at every level, side by side, each the size of `box`:
    the part of the room's picture it is drawn over (`Interior.ROOMS`'
    `levels`). The room is painted with its store full, or for the cantina
    with its pots bare, so one of the levels is usually `room` itself."""
    box = [int(n) for n in box.split(",")]
    _, _, room = decode_png(picture)
    levels = [store_level(folder, room, box, spec) for spec in specs]
    out = [sum((level[y] for level in levels), []) for y in range(box[3])]
    write_png(os.path.join(ASSETS, target), out)
    print("%d niveles de %dx%d en %s" % (len(levels), box[2], box[3], target))


# A rope pixel in the grey frames: pale, and warmer than the wood (red well over
# blue). The wood's greys are never more than about 20 apart; the hemp's are 28
# and up. Read off the panel's palette.
ROPE_WARMTH = 26
ROPE_LIGHT = 130
# The rope's mean lightness, which the tint is given at: lighter strands come
# out lighter, darker ones darker, so the twist of the rope survives.
ROPE_MIDDLE = 165


def crop(source, target, box, rope=None):
    """A piece of a PixelLab picture as it is, `box` (x,y,w,h) of it: the UI
    frames, cut out of the one sheet they were drawn on together. With `rope`
    ("r,g,b"), the rope's pixels are dyed that colour at their own lightness and
    the wood is left grey: colour on the lashings only."""
    x, y, w, h = [int(n) for n in box.split(",")]
    _, _, pixels = decode_png(source)
    piece = [list(line[x:x + w]) for line in pixels[y:y + h]]
    if rope:
        dye = [int(n) for n in rope.split(",")]
        for line in piece:
            for i, (r, g, b, a) in enumerate(line):
                if a and r - b >= ROPE_WARMTH and (r + g + b) / 3 >= ROPE_LIGHT:
                    k = (r + g + b) / 3 / ROPE_MIDDLE
                    line[i] = tuple(min(255, round(c * k)) for c in dye) + (a,)
    write_png(os.path.join(ASSETS, target), piece)


def balloon(source, slab, tail, box, gap):
    """A speech balloon in two pieces, for `Speech` to stretch: `box` (x,y,w,h)
    is the slab with its tail, `gap` (x,y,w,h) the tail and the stretch of
    border it breaks through. The slab is written with that stretch mended - each
    of its columns the column just left of it - so stretching it sideways never
    stretches the tail with it; the tail is written alone, to be drawn back over
    the mended border wherever the middle of the balloon ends up."""
    x, y, w, h = [int(n) for n in box.split(",")]
    gx, gy, gw, gh = [int(n) for n in gap.split(",")]
    _, _, pixels = decode_png(source)
    piece = [list(line[x:x + w]) for line in pixels[y:y + h]]
    for row in range(gy - y, h):
        for col in range(gx - x, gx - x + gw):
            piece[row][col] = piece[row][gx - x - 1]
    write_png(os.path.join(ASSETS, slab), piece)
    write_png(os.path.join(ASSETS, tail), [list(line[gx:gx + gw]) for line in pixels[gy:gy + gh]])


def main(argv):
    if not argv:
        raise SystemExit(__doc__)
    if argv[0] == "tileset":
        tileset(argv[1], argv[2])
        return
    if argv[0] == "face":
        face(argv[1], argv[2], argv[3])
        return
    if argv[0] == "objects":
        objects(argv[1], argv[2], argv[3:])
        return
    if argv[0] == "actions":
        actions(argv[1], argv[2], argv[3], argv[4:])
        return
    if argv[0] == "stores":
        stores(argv[1], argv[2], argv[3], argv[4], argv[5:])
        return
    if argv[0] == "balloon":
        balloon(argv[1], argv[2], argv[3], argv[4], argv[5])
        return
    if argv[0] == "crop":
        rope = argv[argv.index("--rope") + 1] if "--rope" in argv else None
        crop(argv[1], argv[2], argv[3], rope)
        return
    folder = argv[0]
    if len(argv) == 1:
        describe(folder)
        return
    # Several animations, comma-separated, are stacked: every direction of the
    # first, then every direction of the next. That is how the walk carries
    # each tool in his hands - six walks on one sheet, cut with one box.
    names = argv[1].split(",")
    # `--box N`: only the first N animations decide the cell (see `sheet`).
    boxed = None
    if "--box" in argv:
        at = argv.index("--box")
        boxed = int(argv[at + 1])
        argv = argv[:at] + argv[at + 2:]
    # `--frames N`: only the first N frames of each. A v3 walk is its standing
    # frame plus eight, and a villager's sheet is eight columns, so the laden
    # walks drop the last stride frame, which is the first one again anyway.
    keep = None
    if "--frames" in argv:
        at = argv.index("--frames")
        keep = int(argv[at + 1])
        argv = argv[:at] + argv[at + 2:]
    # `--pick a,b,c...`: these frames of each, in this order, repeats allowed.
    # A v3 clip of a gesture often stands still for its first frames; a bench
    # loop wants only the gesture, and played there and back it wants the
    # strike held at the far end.
    pick = None
    if "--pick" in argv:
        at = argv.index("--pick")
        pick = [int(n) for n in argv[at + 1].split(",")]
        argv = argv[:at] + argv[at + 2:]
    # `--layer FOLDER`: not the walks, but what is worn over the first of them,
    # cut so that it sits on the sheet the walks make (see `layer`).
    worn = None
    if "--layer" in argv:
        at = argv.index("--layer")
        worn = argv[at + 1]
        argv = argv[:at] + argv[at + 2:]
    target = next((a for a in argv[2:] if a.lower().endswith(".png")), None)
    directions = [a for a in argv[2:] if a != target]
    anims = animations(load(folder))
    for name in names:
        if name not in anims:
            raise SystemExit("no hay animacion %r; hay: %s" % (name, ", ".join(sorted(anims))))
        for d in directions:
            if d not in anims[name]:
                raise SystemExit("%s no tiene la direccion %r; tiene: %s"
                                 % (name, d, ", ".join(sorted(anims[name]))))

    rows, written = [], []
    for name, d in [(n, d) for n in names for d in directions]:
        paths = anims[name][d][:keep]
        if pick:
            paths = [paths[n] for n in pick]
        frames, dropped = frames_of(folder, paths)
        specks = sum(despeck(f) for f in frames)
        print("%s %s: %d fotogramas, %d px de sombra y %d de motas quitados"
              % (name, d, len(frames), dropped, specks))
        if target:
            rows.append(frames)
        else:
            out = os.path.join(folder, "%s_%s.png" % (name, d))
            write_png(out, strip(frames))
            written.append(out)

    if worn:
        layer(rows, boxed * len(directions) if boxed else None, worn, target, directions)
    elif target:
        pixels, cell_w, cell_h, columns = sheet(
            centred(rows), boxed * len(directions) if boxed else None)
        write_png(os.path.join(ASSETS, target), pixels)
        print("celda %dx%d, %d columnas, %d filas -> offset = (0, %d)"
              % (cell_w, cell_h, columns, len(rows), -cell_h // 2))
    else:
        print("\nlas tiras van en este orden a import_art.py, por ejemplo:")
        print("  python3 tools/import_art.py character " + " ".join(written))


if __name__ == "__main__":
    main(sys.argv[1:])
