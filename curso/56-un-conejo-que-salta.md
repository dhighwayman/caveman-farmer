# 56. Un conejo que salta

El conejo huía a saltos, pero no lo parecía. Al moverse usaba la carrera de la
plantilla de cuadrúpedo de PixelLab, que es un galope agachado: medía una cabeza
menos que el conejo sentado, así que encogía cada vez que se movía, y parecía
correr, no saltar. En esta lección le damos un salto de verdad.

## Un salto dibujado

PixelLab sabe animar un personaje a partir de una descripción (el modo `v3`). Al
conejo le pedimos un solo salto, de principio a fin:

> one big rabbit hop forward: crouches on its haunches, pushes off hard with its
> long hind legs, body stretched long in mid-air with front paws reaching forward
> and ears swept back, lands on its front paws and tucks the hind legs under,
> back to sitting

Ocho fotogramas, sin el de referencia (`keep_first_frame: false`), y en las ocho
direcciones. Ahora el conejo se agacha, se estira en el aire y vuelve a quedar
sentado, siempre a su tamaño.

## Lienzos de distinto tamaño

El conejo quieto está en un lienzo de 32 píxeles, pero `v3` dibuja en uno de 44,
para que el salto quepa. PixelLab pone al personaje justo en el centro, así que
`pixellab.py` tiene una función nueva, `centred`, que coloca cada fotograma en el
centro del lienzo más grande antes de recortar la hoja. El conejo sentado queda
justo donde empieza el salto:

```bash
python3 tools/pixellab.py art_src/pixellab/rabbit32 rotations,hop critter_rabbit.png \
    east south-east south south-west west north-west north north-east
```

## Moverse solo en el aire

Antes el conejo avanzaba durante todo el salto. Ahora el salto incluye el momento
en que se agacha y el momento en que se vuelve a sentar, y avanzar entonces
parecería que patina. Por eso cada fila de `Critter.KINDS` tiene dos columnas
nuevas:

- `air` dice qué parte del salto pasa en el aire. Para el conejo es del 25 % al
  75 %, y solo avanza en ese tramo, más deprisa (`speed` 230). La ardilla galopa
  y está en el aire todo el rato (`0` a `1`).
- `lift` dice cuánto se eleva en ese tramo.

`_bound` dice por dónde va del salto y `_flight` por dónde va del vuelo, o `-1`
si está en el suelo. El aplastamiento al caer (`SQUASH`) ahora es más suave,
porque la caída ya está dibujada.

## Una sombra

Visto desde arriba, algo que sube parece algo que se mueve hacia arriba en la
pantalla. Lo que dice «está en el aire» es la sombra: `_draw` pinta una elipse
oscura (`SHADOW`) en el suelo, que se queda donde están las patas y se encoge y
se aclara cuanto más alto va el conejo.

## Compruébalo

Acércate a un conejo. Se agacha, salta estirado sobre su sombra, cae, se sienta,
mira y vuelve a saltar hacia otro lado.

## Los ficheros

**`scripts/critter.gd`**

```gdscript
class_name Critter
extends Node2D

## A small animal that lives somewhere and runs off when you come near.
##
## Where they live is the world's to say, like everything else growing on it:
## `World.critter_at` answers which animal has its home on a cell, from a roll
## and the zone, without being asked first. `main.gd` brings them into being
## with the live square and lets them go with it, the way it does the props, and
## keeps the one thing the world cannot know - that this one has already run off
## today - in `_fled`.
##
## They are a row each in `KINDS`, the same as every other variant here. A rabbit
## sits in the open, nibbling and looking about, and when you get within `SCARE`
## it is off in fits and starts: a hop, a look round, a hop a different way,
## always more or less away from you, until it is off the edge of the screen. A squirrel lives beside a tree
## (`World.refuge`), and bolts *up* it: it runs to the trunk and vanishes into the
## canopy, which is where squirrels go. If the tree has been felled since, it
## runs off like a rabbit.
##
## Neither has a body. You cannot catch one, and an animal that stopped you was
## an animal you would walk round, which is the opposite of what it is for.

signal fled

const NONE := -1
const RABBIT := 0
const SQUIRREL := 1

## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second while its feet are off the ground; `climbs` whether it heads for its
## tree. `sheet` is a PixelLab character at 32 pixels, `pixellab.py <export>
## rotations,<move> ...`: eight rows of it standing, one per heading in
## `Player`'s order, then eight rows of the move. `air` is the part of each pass
## of the move it is airborne for, which is the only part it travels in: the
## rabbit's is a `v3` hop drawn whole - it gathers itself, leaps and sits back up
## - so it goes nowhere while crouching or settling; the squirrel's is a gallop,
## off the ground throughout.
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 230.0, "climbs": false, "air": Vector2(0.25, 0.75),
		"lift": 9.0, "sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true, "air": Vector2(0.0, 1.0),
		"lift": 4.0, "sheet": preload("res://assets/critter_squirrel.png")},
}

## How long the move is: the sheets' width, in frames, and how fast it plays.
## One pass of the eight is one bound, so a rabbit's spurt (`HOP`) is exactly
## one: gather, push off, fly, land, sit up.
const FRAMES := 8
const RUN_FPS := 14.0
## How high a bound lifts it off the ground is `lift` in the row, in pixels, over
## the airborne part of the bound. The drawing stretches it out, but seen from
## above a body that rises looks like one that moved up the screen; what says
## *off the ground* is the shadow (`SHADOW`) staying put underneath, and shrinking.
const SHADOW := Vector2(7.0, 2.5)
const SHADOW_TINT := Color(0.0, 0.0, 0.0, 0.22)
## How long the squash on touching down lasts, and how flat it goes. The landing
## is drawn, so this only adds the weight.
const LAND := 0.1
const SQUASH := Vector2(1.12, 0.88)
## How close you can get before it goes, in pixels.
const SCARE := 104.0
## A rabbit does not sprint off, it goes in spurts: a `HOP`-second bound,
## then a sit of somewhere in `PAUSE`, then the next spurt `SWERVE` radians
## either side of straight away from you. It keeps that up until it is off the
## screen, and is let go there; `BOLT` is the longest it is given to manage it,
## after which it fades where it is, and `FADE` is how long that takes. A squirrel
## running for its tree makes one dash of it.
const HOP := FRAMES / RUN_FPS
const PAUSE := Vector2(0.15, 0.5)
const SWERVE := 1.1
const BOLT := 20.0
const FADE := 0.25
## How far past the edge of the screen it has to be before it counts as gone.
const OFFSTAGE := 24.0
## How long, in game seconds, before one that ran off is back at home.
const HIDES := Clock.DAY * 0.5
## How long between looking round, sitting still.
const FIDGET := Vector2(1.5, 4.0)

var kind := RABBIT
## Where it lives, and the trunk it runs up, if it has one (`Vector2.INF` if not).
var home := Vector2i.ZERO
var refuge := Vector2.INF
## What it is afraid of. Read, never touched.
var watch: Node2D

var _sprite: Sprite2D
var _heading := Player.SOUTH
var _running := false
var _away := Vector2.ZERO
var _run_time := 0.0
var _fidget := 0.0
## How long is left of this spurt, or (below zero) of the sit after it.
var _spurt := 0.0
var _sit := 0.0
## How far through the current bound it is, 0 to 1.
var _stride := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = KINDS[kind]["sheet"]
	_sprite.hframes = FRAMES
	_sprite.vframes = Player.HEADINGS * 2
	# Standing on its feet, which are at the bottom of the cell.
	_sprite.offset.y = -_sprite.texture.get_height() / (Player.HEADINGS * 2.0) * 0.5
	add_child(_sprite)
	_heading = World.roll(home, 4001) % Player.HEADINGS
	_fidget = randf_range(FIDGET.x, FIDGET.y)
	_show()


func _process(delta: float) -> void:
	if _running:
		_run(delta)
		return
	if watch and watch.position.distance_to(position) < SCARE:
		_bolt()
		return
	# Sitting: now and then it turns to look somewhere else.
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(FIDGET.x, FIDGET.y)
		_heading = posmod(_heading + (1 if randf() < 0.5 else -1), Player.HEADINGS)
		_show()


## Off it goes: up its tree if it has one still standing, or else on the first
## hop away from you.
func _bolt() -> void:
	_running = true
	if refuge != Vector2.INF:
		_head((refuge - position).normalized())
		_spurt = INF
	else:
		_hop()


## The next spurt: away from wherever you are now, give or take `SWERVE`.
func _hop() -> void:
	var away := position - watch.position if watch else Vector2.RIGHT
	_head(away.normalized().rotated(randf_range(-SWERVE, SWERVE)))
	_spurt = HOP
	_sit = randf_range(PAUSE.x, PAUSE.y)
	_stride = 0.0


func _head(way: Vector2) -> void:
	_away = way
	_heading = wrapi(roundi(_away.angle() / (TAU / Player.HEADINGS)), 0, Player.HEADINGS)
	_show()


func _run(delta: float) -> void:
	_run_time += delta
	_spurt -= delta
	if _spurt <= 0.0:
		# Sitting between spurts, looking. You coming closer cuts it short.
		if _spurt <= -_sit \
				or (watch and watch.position.distance_to(position) < SCARE * 0.5):
			_hop()
		_sprite.frame_coords = Vector2i(0, _heading)
		_sprite.position.y = 0.0
	elif _aloft():
		var next: Vector2 = position + _away * KINDS[kind]["speed"] * delta
		# Into the water is the one way it will not go: it turns along the bank,
		# and the clock keeps running, so one cornered on a spit of sand still goes.
		if refuge == Vector2.INF and not World.walkable(Grid.world_to_cell(next)):
			_head(_away.rotated(PI * 0.5 * (1.0 if randf() < 0.5 else -1.0)))
		else:
			position = next
		_show()
	else:
		_show()
	var there := refuge != Vector2.INF and position.distance_to(refuge) < 6.0
	if refuge == Vector2.INF and _offstage():
		set_process(false)
		fled.emit()
		queue_free()
	elif there or _run_time >= BOLT:
		set_process(false)
		var fade := create_tween()
		if there:
			# Up the trunk: it rises as it goes.
			fade.parallel().tween_property(_sprite, "position:y", -22.0, FADE)
		fade.parallel().tween_property(self, "modulate:a", 0.0, FADE)
		await fade.finished
		fled.emit()
		queue_free()


## Whether it is out of the picture: past the edge of what the camera shows.
func _offstage() -> bool:
	var seen := get_viewport().get_canvas_transform().affine_inverse() \
		* get_viewport().get_visible_rect()
	return not seen.grow(OFFSTAGE).has_point(position)


## Feet down: a moment squashed flat, then back up to its own shape. Scaled
## round the feet, which are the sprite's bottom edge, so it squats rather than
## sinking into the ground.
func _land() -> void:
	_sprite.position.y = 0.0
	var squat := create_tween()
	squat.tween_property(_sprite, "scale", Vector2.ONE, LAND).from(SQUASH)


## How far through the current bound it is, 0 to 1: a spurt is one bound start
## to end, a dash to a tree is bound after bound.
func _bound() -> float:
	return 1.0 - _spurt / HOP if _spurt != INF else fmod(_run_time / HOP, 1.0)


## Where in the airborne part of the bound it is, 0 to 1, or -1 on the ground.
func _flight(bound: float) -> float:
	var air: Vector2 = KINDS[kind]["air"]
	if not _running or _spurt <= 0.0 or bound < air.x or bound >= air.y:
		return -1.0
	return (bound - air.x) / (air.y - air.x)


func _aloft() -> bool:
	return _flight(_bound()) >= 0.0


func _show() -> void:
	if not _running:
		_sprite.frame_coords = Vector2i(0, _heading)
		return
	var bound := _bound()
	var air: Vector2 = KINDS[kind]["air"]
	# Feet down: the moment the airborne part ends, or a gallop wraps round.
	if (_stride < air.y and bound >= air.y) or bound < _stride:
		_land()
	_stride = bound
	_sprite.frame_coords = Vector2i(mini(int(bound * FRAMES), FRAMES - 1),
		Player.HEADINGS + _heading)
	var flight := _flight(bound)
	_sprite.position.y = -roundf(sin(maxf(flight, 0.0) * PI) * KINDS[kind]["lift"])
	queue_redraw()


## Its shadow, which stays on the ground when it leaves it, and shrinks.
func _draw() -> void:
	var high: float = -_sprite.position.y / KINDS[kind]["lift"] if _sprite else 0.0
	var size := SHADOW * (1.0 - 0.3 * high)
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x, Color(SHADOW_TINT, SHADOW_TINT.a * (1.0 - 0.4 * high)))
```

**`tools/pixellab.py`**

```python
#!/usr/bin/env python3
"""Turns a PixelLab character export into something the game or the importer reads.

    python3 tools/pixellab.py <export dir>                                 # what is in it
    python3 tools/pixellab.py <export dir> <animation> <out.png> <dir> ... # a sheet, as drawn
    python3 tools/pixellab.py <export dir> <animation> <dir> ...           # strips to import
    python3 tools/pixellab.py tileset <godot png> <out.png>                # a ground tileset
    python3 tools/pixellab.py objects <dir> <out.png> <row> ...            # objects, one row each
    python3 tools/pixellab.py actions <export dir> <out.png> <word,...> <dir> ... # actions, a row per direction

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


def main(argv):
    if not argv:
        raise SystemExit(__doc__)
    if argv[0] == "tileset":
        tileset(argv[1], argv[2])
        return
    if argv[0] == "objects":
        objects(argv[1], argv[2], argv[3:])
        return
    if argv[0] == "actions":
        actions(argv[1], argv[2], argv[3], argv[4:])
        return
    folder = argv[0]
    if len(argv) == 1:
        describe(folder)
        return
    # Several animations, comma-separated, are stacked: every direction of the
    # first, then every direction of the next. That is how the walk carries
    # each tool in his hands - six walks on one sheet, cut with one box.
    names = argv[1].split(",")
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
        frames, dropped = frames_of(folder, anims[name][d])
        specks = sum(despeck(f) for f in frames)
        print("%s %s: %d fotogramas, %d px de sombra y %d de motas quitados"
              % (name, d, len(frames), dropped, specks))
        if target:
            rows.append(frames)
        else:
            out = os.path.join(folder, "%s_%s.png" % (name, d))
            write_png(out, strip(frames))
            written.append(out)

    if target:
        pixels, cell_w, cell_h, columns = sheet(centred(rows))
        write_png(os.path.join(ASSETS, target), pixels)
        print("celda %dx%d, %d columnas, %d filas -> offset = (0, %d)"
              % (cell_w, cell_h, columns, len(rows), -cell_h // 2))
    else:
        print("\nlas tiras van en este orden a import_art.py, por ejemplo:")
        print("  python3 tools/import_art.py character " + " ".join(written))


if __name__ == "__main__":
    main(sys.argv[1:])
```
