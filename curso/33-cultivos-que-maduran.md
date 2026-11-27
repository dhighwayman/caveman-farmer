# 33. Cultivos que maduran a la vista

Los cuatro cultivos eran tres dibujos quietos de 34x34 cada uno, salidos del
importador. Ahora son de PixelLab, como los árboles. Y la planta madura **se
mece**: un campo listo para cosechar se distingue de uno a punto de estarlo sin
ponerle brillos encima.

## El arte

Doce objetos de PixelLab, de 32x32: brote, tallo y planta madura de trigo,
cebada, lentejas y guisantes. La planta madura de cada uno lleva además una
animación, *ripe plant swaying gently*. Cópialos a `art_src/pixellab/objects/`
como `wheat_1`…`wheat_3`, `barley_*`, `lentil_*` y `pea_*`, y:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects crop.png \
 "wheat_1+wheat_2+wheat_3@swaying" "barley_1+barley_2+barley_3@swaying" \
 "lentil_1+lentil_2+lentil_3@swaying" "pea_1+pea_2+pea_3@swaying"
```

Una fila por cultivo, como antes. La diferencia es que ahora una fila son once
fotogramas: el brote, el tallo y nueve de la planta madura meciéndose.

## Cada pieza, sobre su propia base

La primera vez que se montó esta hoja, la celda salió de 30x38 con el `offset`
en -11: ocho píxeles por debajo de la base. El script alineaba **la fila**
entera por la base de su primer fotograma, el brote, y PixelLab no dibujó los
tres dibujos a la misma altura en el lienzo.

Ahora se alinea **cada pieza** por su propia base. Una fila puede ser tres
dibujos distintos, y cada uno tiene que pisar el suelo. Pero los fotogramas de
**una misma animación** conservan la posición en que los dibujó PixelLab: si
cada fotograma del vaivén se alineara por separado, la planta botaría. La celda
queda en 30x30, con los pies en el origen.

A la hoja de los árboles no le pasa nada. Cada pieza suya empieza en el mismo
dibujo quieto, así que sale idéntica, píxel a píxel.

## El vaivén

`crop.gd` gana dos números:

```gdscript
const SWAY := 9
const SWAY_FPS := 5.0
```

Antes `_process` se apagaba al madurar la planta. Ahora sigue funcionando y
avanza el vaivén: los fotogramas van desde la columna de la planta madura en
adelante. Va más despacio que el de los árboles porque una espiga pesa más que
una hoja, y se nota.

`_show` ya no multiplica por `STAGES`: usa `hframes`, el ancho real de la fila.
Así una fila más larga no rompe nada.

## Compruébalo

1. Labra, siembra trigo y espera. Sale un brote, luego tallos verdes y luego
   espigas doradas que se mecen.
2. Siembra los cuatro cultivos uno al lado del otro. Cada uno se distingue por
   su forma, no solo por el color.
3. Cosecha una planta madura: funciona igual que antes.

## Ficheros al terminar

**`tools/pixellab.py`**

```python
#!/usr/bin/env python3
"""Turns a PixelLab character export into something the game or the importer reads.

    python3 tools/pixellab.py <export dir>                                 # what is in it
    python3 tools/pixellab.py <export dir> <animation> <out.png> <dir> ... # a sheet, as drawn
    python3 tools/pixellab.py <export dir> <animation> <dir> ...           # strips to import
    python3 tools/pixellab.py tileset <godot png> <out.png>                # a ground tileset
    python3 tools/pixellab.py objects <dir> <out.png> <row> ...            # objects, one row each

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

`@` picks an animation by any word of its name - PixelLab cuts the folder names
at fifty characters and once spelled "leaves" as "leves", so a word is what
survives - and `#` one frame of it. What the frames *are* is the game's to say,
in `Harvestable.LOOKS`; this prints how many each piece gave, to copy there.

Every piece is lined up on its **base**, the lowest drawn row of its own first
frame, rather than on its canvas: a stump on a 48 canvas and a tree on a 96 one
have to stand on the same line, and that line is what the node's origin is. Per
piece and not per row, because a row can be three separate pictures - a sprout,
a stalk, a ripe ear - that PixelLab stood at three different heights, while the
frames of one animation must keep the offsets it drew them at or the sway would
bounce.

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


def piece(folder, spec):
    """The frames one piece of a row names: `name`, `name@word` or `name@word#k`."""
    name, _, rest = spec.partition("@")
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
    return frames_of(where, paths)


def opaque_rows(frame):
    return [y for y, line in enumerate(frame) if any(p[3] >= ALPHA_CUT for p in line)]


def objects(folder, target, specs):
    rows = []
    for spec in specs:
        frames, counts = [], []
        for part in spec.split("+"):
            got, dropped = piece(folder, part)
            base = opaque_rows(got[0])[-1] + 1
            frames += [(f, base) for f in got]
            counts.append(len(got))
            if dropped:
                print("  %s: %d px de sombra quitados" % (part, dropped))
        rows.append((spec, frames, counts))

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
    print("celda %dx%d, %d columnas, %d filas -> offset = (0, %d)"
          % (cell_w, cell_h, columns, len(rows), cell_h // 2 - above))


def main(argv):
    if not argv:
        raise SystemExit(__doc__)
    if argv[0] == "tileset":
        tileset(argv[1], argv[2])
        return
    if argv[0] == "objects":
        objects(argv[1], argv[2], argv[3:])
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
```

**`scripts/crop.gd`**

```gdscript
class_name Crop
extends Node2D

## What grows in a furrow: four crops, one scene and one table.
##
## They are the founder crops - wheat, barley, lentils and peas, the first four
## anybody sowed on purpose - and they differ in three numbers, so this is
## `Harvestable.KINDS` again with different columns. A kind's number is its *row*
## in crop.png, and a row is the sprout, the stalk and the ripe plant swaying, so
## a plant's frame is its kind's row plus how grown it is and there is nothing to
## keep in sync.
##
## **The grain is the seed.** You sow one and a ripe plant hands several back,
## which is how a field actually worked before anybody sold anything, and which
## saves the game a second set of counters: there is no "wheat seed" that is a
## different thing from "wheat". It is also the whole economy - a crop that gave
## back one would be a way to pass the time, and one that gives back four is a
## reason to clear ground.

## Emitted when the last stage is reached, so the field can say so without being
## asked every frame.
signal ripened

const TRIGO := 0
const CEBADA := 1
const LENTEJA := 2
const GUISANTE := 3

## No seed chosen. What `_sowing` holds before you have ever found one.
const NONE := -1

## How many stages of growth each crop is drawn in.
const STAGES := 3

## The ripe stage is not one picture but a sway, PixelLab's, of this many frames
## at this rate - which is what tells a field that is ready from one that is
## nearly ready at a glance, without a sparkle on top. Slower than the trees,
## because ears of grain are heavier than leaves, and it reads that way.
const SWAY := 9
const SWAY_FPS := 5.0

## Everything the four differ in: how long a stage takes and how many grains the
## ripe plant gives back for the one that went in.
##
## Fast and thin against slow and fat, which is the only decision a seed has to
## offer: barley is round in a day and a half, lentils take twice that and pay
## nearly double. `name` is what the workshop calls it.
##
## `tint` is the colour of its grain in the quick bar, and it is a column here for
## the same reason `chart` is a column in `World.ZONES`: a crop you add is a row,
## and a crop with no colour is a slot you cannot tell from the one beside it.
## Four grains drawn in four colours rather than four tiny pictures, because at 22
## pixels the four plants are four green smudges - which is the same finding that
## put a word in the HUD instead of an icon.
const KINDS := {
	TRIGO: {"name": "Trigo", "grows": 6.0, "gives": 3,
		"tint": Color(0.90, 0.74, 0.34)},
	CEBADA: {"name": "Cebada", "grows": 4.5, "gives": 3,
		"tint": Color(0.82, 0.80, 0.56)},
	LENTEJA: {"name": "Lentejas", "grows": 9.0, "gives": 5,
		"tint": Color(0.76, 0.45, 0.28)},
	GUISANTE: {"name": "Guisantes", "grows": 7.5, "gives": 4,
		"tint": Color(0.54, 0.70, 0.36)},
}

## How many grains a slot draws, and where each sits in the box as a fraction of
## it. Three rather than one, because one grain reads as a bug and a little heap
## reads as a handful of seed - and they are placed by hand rather than on a line,
## for the same reason the campfire's stones are.
const GRAINS := [
	{"at": Vector2(0.32, 0.36), "size": 1.00},
	{"at": Vector2(0.64, 0.46), "size": 0.92},
	{"at": Vector2(0.44, 0.68), "size": 1.06},
]

## How big one grain is, in pixels, and how much darker its crease is.
const GRAIN := Vector2(5.0, 7.0)
const CREASE := 0.62

## What a thing looks like when the action key is aimed at it, at the top and the
## bottom of its pulse.
##
## Warm rather than white: white washes the colour out of a sprite this small, and
## the point is to say "this one", not "this one, faded".
##
## And it pulses, because a steady tint on a tree in a wood full of trees is a
## tree that is slightly the wrong colour. The same reasoning the ripples on the
## water and the cross on the map were built on: at this size, movement is found
## before colour is.
const LIT := Color(1.55, 1.45, 1.10)
const LIT_LOW := Color(1.12, 1.08, 0.96)

## How long one breath of that pulse takes, one way.
const PULSE := 0.75

## Which of the four this is. Set it before adding the node to the tree.
@export var kind := TRIGO

@onready var _sprite: Sprite2D = $Sprite2D

var _stage := 0
var _elapsed := 0.0
var _swaying := 0.0
var _pulse: Tween


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	if ripe():
		_swaying += delta
		_show()
		return
	_elapsed += delta
	if _elapsed < KINDS[kind]["grows"]:
		return
	_elapsed = 0.0
	_stage += 1
	_show()
	if ripe():
		ripened.emit()


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## A tint on the sprite rather than an outline behind it: `modulate` multiplies,
## so lightening is the one thing it can do well and flattening to a silhouette is
## the one thing it cannot.
func highlight(on: bool) -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	if not on:
		_sprite.modulate = Color.WHITE
		return
	_sprite.modulate = LIT
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_sprite, "modulate", LIT_LOW, PULSE)
	_pulse.tween_property(_sprite, "modulate", LIT, PULSE)


## Whether there is anything to pull up. The field asks this before it charges
## for the effort, the same way a stripped bush is free to poke at.
func ripe() -> bool:
	return _stage >= STAGES - 1


## What pulling it up hands over, in grains of itself.
func harvest() -> int:
	return KINDS[kind]["gives"]


func _show() -> void:
	var sway := int(_swaying * SWAY_FPS) % SWAY if ripe() else 0
	_sprite.frame = kind * _sprite.hframes + _stage + sway


## Draws a little heap of one crop's grain into `box`, for whoever is drawing a
## slot. The mirror of `Toolkit.draw_icon`, and here rather than in the slot for
## the same reason: what a crop looks like is the crop's business.
##
## `faint` is how solid to draw it, so a slot for a crop you have no grain of can
## still show what belongs there.
static func draw_seeds(canvas: CanvasItem, crop: int, box: Rect2,
		faint := 1.0) -> void:
	var tint: Color = KINDS[crop]["tint"]
	tint.a *= faint
	var dark := Color(tint.r * CREASE, tint.g * CREASE, tint.b * CREASE, tint.a)
	for grain: Dictionary in GRAINS:
		var span: Vector2 = GRAIN * grain["size"]
		# Rounded, because a grain drawn on a half pixel is a grain with a soft
		# edge, and nothing else on this screen has one.
		var at: Vector2 = (box.position + box.size * grain["at"] - span * 0.5).round()
		# An oval built out of three courses rather than a polygon: at five pixels
		# across, a circle and a rounded rectangle are the same shape, and this one
		# lands on whole pixels by construction.
		canvas.draw_rect(Rect2(at + Vector2(1.0, 0.0),
			Vector2(span.x - 2.0, span.y)), tint)
		canvas.draw_rect(Rect2(at + Vector2(0.0, 1.0),
			Vector2(span.x, span.y - 2.0)), tint)
		# The crease down the middle, which is what makes it a seed and not a bead.
		canvas.draw_rect(Rect2(at + Vector2(roundf(span.x * 0.5) - 1.0, 2.0),
			Vector2(1.0, span.y - 4.0)), dark)
```

**`scenes/crop.tscn`**

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/crop.gd" id="1_crop"]
[ext_resource type="Texture2D" path="res://assets/crop.png" id="2_crop_tex"]

[node name="Crop" type="Node2D"]
script = ExtResource("1_crop")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture = ExtResource("2_crop_tex")
hframes = 11
vframes = 4
offset = Vector2(0, -15)
```
