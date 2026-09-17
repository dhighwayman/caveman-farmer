# 22. El mapa, pintado

El mapa de la lección 18 es honesto y es feo. Muestrea `World.zone_at` cada dos
casillas y pinta cada una del color de su zona, así que lo que sale son manchas
planas con el borde escalonado. Esta lección lo cambia por un cuadro.

Y es la única lección del curso donde **se pierde algo a cambio**, así que lo
contamos entero en vez de disimularlo.

## Lo que se pierde

El mapa muestreado *era* el mundo. La misma función que decide qué pisas decidía
de qué color era ese píxel, así que mover el río movía el mapa y una zona nueva
salía en él por el hecho de existir.

Un cuadro es **una segunda descripción del mundo**, y una segunda descripción
puede contradecir a la primera. A partir de esta lección, si cambias `RIVER_Y` el
juego tendrá un río nuevo y un mapa del río viejo, y nada te avisará.

Eso no lo arregla ningún truco. Lo que sí se puede hacer es que **volver a
dibujarlo sea un trabajo repetible en vez de una adivinanza**, y de eso va la
mitad de esta lección.

## Lo que se conserva, que es lo que importaba

Nada de lo que va **encima** del mapa está en el cuadro. Tú, la casa, las hogueras
y los puentes se colocan desde coordenadas del mundo:

```gdscript
func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
```

`STEP` y `ZOOM` dejan de decidir **cómo se ve** el mapa y pasan a decidir **dónde
cae una casilla en él**. Dos y tres: una casilla son 1,5 píxeles de mapa, así que
el mundo de 280 casillas es el cuadrado de 420 píxeles al que se importó el
cuadro.

De ahí sale la regla más importante del encargo, y es la que parece decoración y
no lo es: **el cuadro tiene que llenar su cuadrado de borde a borde**, sin marco,
sin pergamino, sin margen propio. Un borde decorativo de veinte píxeles desplaza
todas las casillas hacia dentro y pone la cruz de «estás aquí» en el sitio
equivocado, sin que nada falle ni salte ningún error.

## Importarlo

Un modo nuevo, que es `cmd_screen` con otro destino:

```
python3 tools/import_art.py map art_src/mapa.png
```

Sale `assets/ui/map.png` a 420x420, que es exactamente el tamaño al que se dibuja.
Eso importa más aquí que en ninguna otra parte del proyecto: **es la única pieza
de arte del juego que no es pixel art**, y una pintura reescalada por segunda vez
al dibujarla se ablanda de una forma que un tile no.

En `chart.gd`, el muestreo entero —`_survey`, la `Image`, el `ImageTexture`— se
va, y queda:

```gdscript
const MAP := preload("res://assets/ui/map.png")
...
	draw_texture(MAP, at)
```

Borrar `_survey` en vez de dejarlo por si acaso es deliberado: código muerto que
dice una verdad que ya no se usa es peor que la verdad perdida, porque el
siguiente que lo lea creerá que el mapa se sigue generando.

## Lo que el cuadro destapó de las marcas

Al ponerlo, la cruz de «estás aquí» **salió entera negra**, y llevaba cuatro
lecciones así sin que se notara:

```gdscript
	for arm in [Vector2(5.0, 1.0), Vector2(1.0, 5.0)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), OSCURO)
		draw_rect(Rect2(middle - arm + Vector2.ONE,
			arm * 2.0 - Vector2.ONE * 2.0), YOU)
```

El brazo horizontal mide `1.0` de medio grosor, o sea 2 píxeles de alto. El
relleno dorado se metía un píxel por cada lado: **2 menos 2 es cero**. La cruz era
el contorno y nada más. Sobre manchas planas de color, una cruz negra se ve
perfectamente y nadie mira dos veces; sobre un bosque pintado, desaparece.

El arreglo no es engordar el brazo, es dar la vuelta al orden:

```gdscript
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0).grow(EDGE), OUTLINE)
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), YOU)
```

**Contornear hacia fuera y rellenar después.** Crecer el rectángulo oscuro hacia
fuera no puede comerse el claro por fino que sea el brazo; meter el claro dentro
del oscuro sí puede, y eso hacía.

Las marcas de la casa y de las hogueras pasan por lo mismo: un cuadradito marrón
de tres píxeles se encontraba de sobra sobre colores planos y se pierde del todo
sobre hierba pintada, porque **es el mismo marrón**. Ahora son de cuatro y llevan
contorno oscuro. Una marca tiene que leerse como marca sobre lo que sea que esté
encima.

## Volver a dibujarlo cuando cambie la geografía

Esta es la parte que hace que el cambio sea aceptable. El cuadro no se pidió
describiendo el mundo con palabras: se pidió **adjuntando el mundo**.

`art_src/referencia_mapa.png` es el mapa muestreado, en grande, y se genera desde
el propio juego. Si mueves el río, regeneras la referencia, se la vuelves a pasar
al generador con el mismo prompt y el cuadro nuevo tiene la forma nueva.

El apéndice lleva el prompt y el guion de tres líneas que exporta la referencia.
Guárdalos juntos: **el prompt de un mapa dibujado es parte del código fuente del
mapa**, igual que lo es el `.png`.

**`scripts/chart.gd`**

```gdscript
class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's `chart` colour, which was free, always correct, and honestly rather
## ugly - flat blocks of colour with stepped edges. It is a painting now, and that
## is a trade worth stating plainly rather than quietly:
##
## **What was lost.** The map was the same function the ground is, asked more
## coarsely, so moving the river moved the map. A painting is a second description
## of the world, and a second description can disagree with the first: change the
## geography and this is now a picture of a place that no longer exists. The
## appendix keeps the recipe for regenerating the reference the painting was made
## from, which turns redrawing it into a repeatable job rather than a guess.
##
## **What was kept, and it is the part that mattered.** Nothing on top of the map
## is in the painting. You, the house, the fires and the bridges are placed from
## world coordinates, so they stay exactly right however the map is drawn - which
## is also why the painting had to fill its square edge to edge, with no frame and
## no margin of its own. A decorative border would have shifted every cell inwards
## and put the cross in the wrong place.

## The painting, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` no longer decide what the map looks like - they decide where
## a cell lands on it. Two and three means a cell is 1.5 pixels of map, so the
## whole 280 cell world is the 420 pixel square the painting was imported at. The
## painting is drawn at exactly its own size and never scaled: it is the one piece
## of art in this game that is not pixel art, and resampling a painting at draw
## time is how it goes soft.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## became a painting. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into painted grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## The cross, in half-arms: six long, one and a half thick. The thickness has to
## be more than one, and that is not a taste: drawn a single pixel thick, the
## outline eats it from both sides and the whole marker comes out black.
const ARM := Vector2(6.0, 1.5)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const YOU := Color(1.00, 0.87, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
const HOUSE := Color(0.85, 0.55, 0.30)
const FIRE := Color(1.00, 0.52, 0.16)
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0

## How fast the marker blinks. A dot that does not move is hard to find on a map
## with this much detail in it; one that comes and goes is the only thing on the
## screen doing anything.
const BLINK := 3.4

var _you := Vector2i.ZERO
var _house_at := []
var _fires := []
var _decks := []
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array) -> void:
	_you = you
	_house_at = house
	_fires = fires
	_decks = decks
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var span := MAP.get_size()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	draw_texture(MAP, at)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		_mark(at, fire, FIRE)
	for cell: Vector2i in _house_at:
		_mark(at, cell, HOUSE)
	_mark_you(at)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "M o Esc para cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, as a blinking cross rather than a dot. A dot the size of the house is the
## house; a cross is the one shape on the map that nothing in the world draws.
##
## Both arms are outlined first and filled second, rather than filled inside an
## outline. Growing the dark rectangle outwards cannot eat the bright one however
## thin the arm is; insetting the bright one inside the dark one can, and did.
func _mark_you(at: Vector2) -> void:
	if sin(_time * BLINK) < -0.4:
		return
	var middle := at + Vector2(_you / STEP) * ZOOM
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		var box := Rect2(middle - arm, arm * 2.0)
		draw_rect(box.grow(EDGE), OUTLINE)
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), YOU)
```

## Compruébalo

Pulsa F5 y luego `M`.

1. Sale un mapa pintado, con copas de árbol una a una, la cantera cuarteada, el
   delta trenzado y el mar con oleaje.
2. La cruz es **dorada con contorno oscuro** y se encuentra a la primera, estés
   sobre el bosque o sobre la nieve.
3. Busca los dos vados: son los dos pasos de grava clara que cruzan el río, y
   están donde están en el juego. Vete a uno y compruébalo.
4. Levanta la casa y enciende una hoguera: aparecen las dos, contorneadas.
5. Compara con la lección 18: lo único que cambió de sitio es nada. Las marcas
   caen igual porque nunca dependieron del dibujo.

## Ficheros al terminar

**`scripts/chart.gd`**

```gdscript
class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's `chart` colour, which was free, always correct, and honestly rather
## ugly - flat blocks of colour with stepped edges. It is a painting now, and that
## is a trade worth stating plainly rather than quietly:
##
## **What was lost.** The map was the same function the ground is, asked more
## coarsely, so moving the river moved the map. A painting is a second description
## of the world, and a second description can disagree with the first: change the
## geography and this is now a picture of a place that no longer exists. The
## appendix keeps the recipe for regenerating the reference the painting was made
## from, which turns redrawing it into a repeatable job rather than a guess.
##
## **What was kept, and it is the part that mattered.** Nothing on top of the map
## is in the painting. You, the house, the fires and the bridges are placed from
## world coordinates, so they stay exactly right however the map is drawn - which
## is also why the painting had to fill its square edge to edge, with no frame and
## no margin of its own. A decorative border would have shifted every cell inwards
## and put the cross in the wrong place.

## The painting, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` no longer decide what the map looks like - they decide where
## a cell lands on it. Two and three means a cell is 1.5 pixels of map, so the
## whole 280 cell world is the 420 pixel square the painting was imported at. The
## painting is drawn at exactly its own size and never scaled: it is the one piece
## of art in this game that is not pixel art, and resampling a painting at draw
## time is how it goes soft.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## became a painting. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into painted grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## The cross, in half-arms: six long, one and a half thick. The thickness has to
## be more than one, and that is not a taste: drawn a single pixel thick, the
## outline eats it from both sides and the whole marker comes out black.
const ARM := Vector2(6.0, 1.5)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const YOU := Color(1.00, 0.87, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
const HOUSE := Color(0.85, 0.55, 0.30)
const FIRE := Color(1.00, 0.52, 0.16)
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0

## How fast the marker blinks. A dot that does not move is hard to find on a map
## with this much detail in it; one that comes and goes is the only thing on the
## screen doing anything.
const BLINK := 3.4

var _you := Vector2i.ZERO
var _house_at := []
var _fires := []
var _decks := []
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array) -> void:
	_you = you
	_house_at = house
	_fires = fires
	_decks = decks
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var span := MAP.get_size()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	draw_texture(MAP, at)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		_mark(at, fire, FIRE)
	for cell: Vector2i in _house_at:
		_mark(at, cell, HOUSE)
	_mark_you(at)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "M o Esc para cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, as a blinking cross rather than a dot. A dot the size of the house is the
## house; a cross is the one shape on the map that nothing in the world draws.
##
## Both arms are outlined first and filled second, rather than filled inside an
## outline. Growing the dark rectangle outwards cannot eat the bright one however
## thin the arm is; insetting the bright one inside the dark one can, and did.
func _mark_you(at: Vector2) -> void:
	if sin(_time * BLINK) < -0.4:
		return
	var middle := at + Vector2(_you / STEP) * ZOOM
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		var box := Rect2(middle - arm, arm * 2.0)
		draw_rect(box.grow(EDGE), OUTLINE)
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), YOU)
```

**`tools/import_art.py`**

```python
#!/usr/bin/env python3
"""Turns raw AI-generated art in art_src/ into game-ready sprites in assets/.

Every asset in the game comes through here. No dependencies: it decodes the
source PNG, keys out the painted-in backdrop, separates the individual frames -
by the gaps between them for a sheet on a grid, by how close their pixels are
for a row of loose objects - then downscales each with area averaging and a
hard alpha cut so the result is crisp pixel art again.

Every command's defaults are the sizes this game actually uses, so a bare
invocation reproduces the committed asset.

  python3 tools/import_art.py inspect <file.png>
  python3 tools/import_art.py character <file.png>
  python3 tools/import_art.py tiles <file.png>
  python3 tools/import_art.py crops <file.png>
  python3 tools/import_art.py actions <file.png>
  python3 tools/import_art.py tools <file.png>      (the same actions, tool in hand)
  python3 tools/import_art.py long  <file.png>      (resting, and waiting for a bite)
  python3 tools/import_art.py props <file.png>
  python3 tools/import_art.py ground <file.png>
  python3 tools/import_art.py terrain <file.png>    (the five grounds beyond the plain)
  python3 tools/import_art.py house  <file.png>
  python3 tools/import_art.py screen <file.png>
  python3 tools/import_art.py map   <file.png>      (the painted world map)
  python3 tools/import_art.py emblem <file.png>
  python3 tools/import_art.py icons <file.png>
  python3 tools/import_art.py tool_icons <file.png>   (the four quick-bar tools)
  python3 tools/import_art.py button_icons <file.png> (the six on-screen buttons)
  python3 tools/import_art.py edges          (no file: built from the ground tiles)
"""

import os
import struct
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")

ALPHA_CUT = 128


# --------------------------------------------------------------------------
# PNG encoding and decoding
# --------------------------------------------------------------------------

def write_png(path, pixels):
    """pixels: list of rows, each row a list of (r, g, b, a)."""
    height = len(pixels)
    width = len(pixels[0])
    raw = b"".join(
        b"\x00" + b"".join(struct.pack("BBBB", *px) for px in row) for row in pixels
    )

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    blob = b"\x89PNG\r\n\x1a\n"
    blob += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
    blob += chunk(b"IDAT", zlib.compress(raw, 9))
    blob += chunk(b"IEND", b"")
    with open(path, "wb") as handle:
        handle.write(blob)
    print("wrote %s (%dx%d)" % (os.path.relpath(path), width, height))


def decode_png(path):
    """Returns (width, height, rows) where rows is a list of lists of RGBA."""
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("%s is not a PNG" % path)

    pos = 8
    idat = []
    width = height = depth = ctype = None
    palette = trns = None
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        tag = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            width, height, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
            if depth != 8 or interlace != 0:
                raise ValueError("only 8-bit non-interlaced PNGs are supported")
        elif tag == b"PLTE":
            palette = chunk
        elif tag == b"tRNS":
            trns = chunk
        elif tag == b"IDAT":
            idat.append(chunk)
        elif tag == b"IEND":
            break

    raw = zlib.decompress(b"".join(idat))
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    stride = width * channels

    out = []
    prev = bytearray(stride)
    pos = 0
    for _ in range(height):
        filt = raw[pos]
        pos += 1
        line = bytearray(raw[pos:pos + stride])
        pos += stride
        if filt == 1:
            for x in range(channels, stride):
                line[x] = (line[x] + line[x - channels]) & 255
        elif filt == 2:
            for x in range(stride):
                line[x] = (line[x] + prev[x]) & 255
        elif filt == 3:
            for x in range(stride):
                left = line[x - channels] if x >= channels else 0
                line[x] = (line[x] + ((left + prev[x]) >> 1)) & 255
        elif filt == 4:
            for x in range(stride):
                a = line[x - channels] if x >= channels else 0
                b = prev[x]
                c = prev[x - channels] if x >= channels else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pred = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[x] = (line[x] + pred) & 255
        out.append(line)
        prev = line

    return width, height, [_to_rgba(line, ctype, channels, palette, trns) for line in out]


def _to_rgba(line, ctype, channels, palette, trns):
    row = []
    for i in range(0, len(line), channels):
        if ctype == 6:
            row.append(tuple(line[i:i + 4]))
        elif ctype == 2:
            row.append((line[i], line[i + 1], line[i + 2], 255))
        elif ctype == 4:
            g = line[i]
            row.append((g, g, g, line[i + 1]))
        elif ctype == 0:
            g = line[i]
            row.append((g, g, g, 255))
        elif ctype == 3:
            idx = line[i]
            r, g, b = palette[idx * 3:idx * 3 + 3]
            a = trns[idx] if trns and idx < len(trns) else 255
            row.append((r, g, b, a))
    return row


# --------------------------------------------------------------------------
# Background keying
# --------------------------------------------------------------------------

SAT_TOL = 16      # how neutral a pixel must be to count as background
BRIGHT_TOL = 13   # wobble allowed around each background brightness level


def _neutral(px):
    return max(px[0], px[1], px[2]) - min(px[0], px[1], px[2]) <= SAT_TOL


def key_background(rows, width, height):
    """Removes the flat backdrop image generators paint behind sprites.

    Asking for transparency usually returns an opaque checkerboard *drawn* into
    the pixels, and asking for black returns two near-black tones. Both are
    neutral grey while the artwork is warm, so we sample the border to learn
    the background tones and flood-fill inwards from the edges. Flooding rather
    than thresholding the whole image matters: it cannot eat the dark neutral
    outlines *inside* a sprite, only pixels actually connected to the outside.
    """
    border = []
    for x in range(0, width, 7):
        border += [rows[0][x], rows[height - 1][x]]
    for y in range(0, height, 7):
        border += [rows[y][0], rows[y][width - 1]]
    levels = sorted({sum(p[:3]) // 3 for p in border if _neutral(p)})
    if not levels:
        return 0

    def is_background(px):
        if px[3] == 0 or not _neutral(px):
            return False
        bright = (px[0] + px[1] + px[2]) // 3
        return any(abs(bright - level) <= BRIGHT_TOL for level in levels)

    stack = [(x, 0) for x in range(width)] + [(x, height - 1) for x in range(width)]
    stack += [(0, y) for y in range(height)] + [(width - 1, y) for y in range(height)]
    seen = bytearray(width * height)
    keyed = 0
    while stack:
        x, y = stack.pop()
        index = y * width + x
        if seen[index]:
            continue
        seen[index] = 1
        if not is_background(rows[y][x]):
            continue
        rows[y][x] = (0, 0, 0, 0)
        keyed += 1
        if x > 0:
            stack.append((x - 1, y))
        if x < width - 1:
            stack.append((x + 1, y))
        if y > 0:
            stack.append((x, y - 1))
        if y < height - 1:
            stack.append((x, y + 1))
    return keyed


def key_backdrop(rows, width, height, tol=30):
    """Removes a flat backdrop of *any* colour, by measuring what it actually is.

    `key_background` assumes the backdrop is neutral, which is what generators
    return most of the time and what every asset in this game was imported with.
    Sometimes one comes back on a warm grey instead - the shelter sheet's is
    (149, 137, 121), a spread of 28 - and the neutral test rejects it, so nothing
    gets keyed and the whole image arrives as one frame.

    Rather than widening `SAT_TOL` for everybody, which would let the flood eat
    the warm browns *inside* the props and character sheets, this takes the
    border's median colour as the backdrop and floods what matches it per channel.
    Measuring beats assuming; it just cannot be the default without re-importing
    every asset in the game and checking each one by eye.
    """
    border = []
    for x in range(0, width, 7):
        border += [rows[0][x], rows[height - 1][x]]
    for y in range(0, height, 7):
        border += [rows[y][0], rows[y][width - 1]]
    if not border:
        return 0
    base = [sorted(p[c] for p in border)[len(border) // 2] for c in range(3)]

    def is_backdrop(px):
        return px[3] != 0 and all(abs(px[c] - base[c]) <= tol for c in range(3))

    stack = [(x, 0) for x in range(width)] + [(x, height - 1) for x in range(width)]
    stack += [(0, y) for y in range(height)] + [(width - 1, y) for y in range(height)]
    seen = bytearray(width * height)
    keyed = 0
    while stack:
        x, y = stack.pop()
        index = y * width + x
        if seen[index]:
            continue
        seen[index] = 1
        if not is_backdrop(rows[y][x]):
            continue
        rows[y][x] = (0, 0, 0, 0)
        keyed += 1
        if x > 0:
            stack.append((x - 1, y))
        if x < width - 1:
            stack.append((x + 1, y))
        if y > 0:
            stack.append((x, y - 1))
        if y < height - 1:
            stack.append((x, y + 1))
    return keyed


def load_backdrop_keyed(path, tol=30):
    """Decodes a source image and removes its flat backdrop, whatever colour."""
    width, height, rows = decode_png(path)
    keyed = key_backdrop(rows, width, height, tol)
    print("keyed out %.1f%% as backdrop" % (100.0 * keyed / (width * height)))
    return width, height, rows


def has_flat_background(rows):
    """True if the image corners look like a painted-in backdrop."""
    return all(_neutral(p) for p in (rows[0][0], rows[0][-1], rows[-1][0]))


# --------------------------------------------------------------------------
# Frame detection
# --------------------------------------------------------------------------

def _runs(occupied, min_len):
    """Turns a boolean occupancy list into (start, end) runs, ignoring specks."""
    runs = []
    start = None
    for i, value in enumerate(occupied):
        if value and start is None:
            start = i
        elif not value and start is not None:
            if i - start >= min_len:
                runs.append((start, i))
            start = None
    if start is not None and len(occupied) - start >= min_len:
        runs.append((start, len(occupied)))
    return runs


def find_frames(rows, width, height):
    """Finds sprite frames laid out on a grid separated by transparent gaps."""
    frames = []
    row_occupied = [any(px[3] >= ALPHA_CUT for px in rows[y]) for y in range(height)]
    for (top, bottom) in _runs(row_occupied, height // 20):
        col_occupied = [
            any(rows[y][x][3] >= ALPHA_CUT for y in range(top, bottom))
            for x in range(width)
        ]
        for (left, right) in _runs(col_occupied, width // 40):
            box = _tighten(rows, left, top, right, bottom)
            if box:
                frames.append(box)
    return frames


def _tighten(rows, left, top, right, bottom):
    x0, y0, x1, y1 = right, bottom, left, top
    for y in range(top, bottom):
        for x in range(left, right):
            if rows[y][x][3] >= ALPHA_CUT:
                x0, x1 = min(x0, x), max(x1, x + 1)
                y0, y1 = min(y0, y), max(y1, y + 1)
    return (x0, y0, x1, y1) if x1 > x0 and y1 > y0 else None


def find_shapes(rows, width, height, gap=16):
    """Finds free-standing objects in a row, each cropped and isolated.

    `find_frames` splits on empty rows and columns, which is right for frames on
    a grid and wrong for a row of loose objects: a tree's canopy hangs over the
    log pile beside it, so no empty column separates the two and they come back
    as a single frame.

    So group by how close the *pixels* are instead. Opaque pixels are bucketed
    into a coarse grid of `gap`-sized cells and touching buckets are joined,
    which is a cheap stand-in for dilating the mask. Three pebbles scattered a
    few pixels apart stay one object, while the tree and the logs - far apart,
    but overlapping in x - come out separate.

    `gap` is the knob: raise it if one object comes apart into pieces, lower it
    if two objects arrive fused. Anything closer than `gap` is certainly joined
    and anything further than twice it is certainly not.

    Returns one image per object, cropped to it, with any neighbour's pixels that
    happened to fall inside the crop cleared.
    """
    cols = (width + gap - 1) // gap
    lines = (height + gap - 1) // gap
    filled = bytearray(cols * lines)
    for y in range(height):
        row = rows[y]
        base = (y // gap) * cols
        for x in range(width):
            if row[x][3] >= ALPHA_CUT:
                filled[base + x // gap] = 1

    owner = [-1] * (cols * lines)
    clusters = []
    for seed in range(cols * lines):
        if not filled[seed] or owner[seed] >= 0:
            continue
        index = len(clusters)
        owner[seed] = index
        stack = [seed]
        cells = []
        while stack:
            cell = stack.pop()
            cells.append(cell)
            cx, cy = cell % cols, cell // cols
            for ny in range(max(0, cy - 1), min(lines, cy + 2)):
                for nx in range(max(0, cx - 1), min(cols, cx + 2)):
                    near = ny * cols + nx
                    if filled[near] and owner[near] < 0:
                        owner[near] = index
                        stack.append(near)
        clusters.append(cells)

    found = []
    for index, cells in enumerate(clusters):
        x0 = min(c % cols for c in cells) * gap
        x1 = min(width, (max(c % cols for c in cells) + 1) * gap)
        y0 = min(c // cols for c in cells) * gap
        y1 = min(height, (max(c // cols for c in cells) + 1) * gap)
        # A coarse cell belongs to exactly one cluster, so ownership per cell is
        # enough to strip a neighbour that reaches into this crop.
        crop = [[rows[y][x] if owner[(y // gap) * cols + x // gap] == index
                 else (0, 0, 0, 0)
                 for x in range(x0, x1)]
                for y in range(y0, y1)]
        box = _tighten(crop, 0, 0, x1 - x0, y1 - y0)
        if box:
            found.append((x0 + box[0], crop_box(crop, box)))
    found.sort()
    return [image for _, image in found]


def crop_box(rows, box):
    x0, y0, x1, y1 = box
    return [row[x0:x1] for row in rows[y0:y1]]


# --------------------------------------------------------------------------
# Scaling
# --------------------------------------------------------------------------

def sample(rows, sx0, sy0, sx1, sy1):
    """Alpha-weighted average of a source rectangle."""
    r = g = b = a = 0.0
    count = 0
    for y in range(int(sy0), max(int(sy0) + 1, int(sy1))):
        if y < 0 or y >= len(rows):
            continue
        line = rows[y]
        for x in range(int(sx0), max(int(sx0) + 1, int(sx1))):
            if x < 0 or x >= len(line):
                continue
            px = line[x]
            weight = px[3] / 255.0
            r += px[0] * weight
            g += px[1] * weight
            b += px[2] * weight
            a += px[3]
            count += 1
    if count == 0:
        return (0, 0, 0, 0)
    alpha = a / count
    if alpha < 1.0:
        return (0, 0, 0, 0)
    scale = (a / 255.0) or 1.0
    return (int(r / scale), int(g / scale), int(b / scale), int(alpha))


def resample(rows, box, out_w, out_h):
    x0, y0, x1, y1 = box
    step_x = (x1 - x0) / out_w
    step_y = (y1 - y0) / out_h
    result = []
    for j in range(out_h):
        line = []
        for i in range(out_w):
            px = sample(rows, x0 + i * step_x, y0 + j * step_y,
                        x0 + (i + 1) * step_x, y0 + (j + 1) * step_y)
            line.append(px if px[3] >= ALPHA_CUT else (0, 0, 0, 0))
        result.append(line)
    return result


def blank(w, h):
    return [[(0, 0, 0, 0)] * w for _ in range(h)]


# --------------------------------------------------------------------------
# Making it look drawn rather than shrunk
# --------------------------------------------------------------------------

def _median_cut(counts, want):
    """Splits a colour histogram into `want` buckets, returning one tone each.

    Repeatedly takes the bucket with the widest spread and cuts it at the
    *median* of its widest channel, so a bucket splits where its colours
    actually are rather than at the midpoint of an empty gap. Population weights
    the choice, which keeps a large flat area from being lumped in with a
    handful of stray highlight pixels.
    """
    boxes = [list(counts.items())]
    while len(boxes) < want:
        target, best = None, -1.0
        for box in boxes:
            if len(box) < 2:
                continue
            spread = max(max(c[ch] for c, _ in box) - min(c[ch] for c, _ in box)
                         for ch in range(3))
            weight = spread * sum(n for _, n in box) ** 0.5
            if weight > best:
                target, best = box, weight
        if target is None:
            break
        channel = max(range(3), key=lambda ch: max(c[ch] for c, _ in target)
                      - min(c[ch] for c, _ in target))
        target.sort(key=lambda item: item[0][channel])
        half = sum(n for _, n in target) / 2.0
        running, cut = 0, 1
        for i, (_, n) in enumerate(target):
            running += n
            if running >= half:
                cut = max(1, min(len(target) - 1, i))
                break
        boxes.remove(target)
        boxes += [target[:cut], target[cut:]]

    palette = []
    for box in boxes:
        total = sum(n for _, n in box) or 1
        palette.append(tuple(
            int(round(sum(c[ch] * n for c, n in box) / total)) for ch in range(3)))
    return palette


def quantise(frames, want):
    """Puts every frame on one shared palette of at most `want` colours.

    This is the step that makes the difference between pixel art and a shrunk
    photograph. Area-averaging a 1400-pixel source down to 30 leaves almost
    every pixel a slightly different colour - measured on this project's art,
    2250 opaque pixels came out as 1818 distinct colours - so nothing reads as a
    surface and the sprite looks soft however many pixels it has. Collapsing
    them onto a couple of dozen tones restores the flat areas the artwork was
    drawn with.

    One palette for the whole sheet, not one per frame, so a walk cycle cannot
    shimmer between frames and the six props stay in the same world.
    """
    counts = {}
    for frame in frames:
        for row in frame:
            for px in row:
                if px[3] >= ALPHA_CUT:
                    counts[px[:3]] = counts.get(px[:3], 0) + 1
    if not counts or len(counts) <= want:
        return frames, list(counts)

    palette = _median_cut(counts, want)
    nearest = {}
    for colour in counts:
        nearest[colour] = min(palette, key=lambda p: sum(
            (p[ch] - colour[ch]) ** 2 for ch in range(3)))
    out = []
    for frame in frames:
        out.append([[nearest[px[:3]] + (255,) if px[3] >= ALPHA_CUT else (0, 0, 0, 0)
                     for px in row] for row in frame])
    return out, palette


def ink_of(palette):
    """A near-black in the sprite's own family, for its outline."""
    darkest = min(palette, key=sum) if palette else (0, 0, 0)
    return tuple(int(round(v * 0.45)) for v in darkest) + (255,)


def outline(frame, colour):
    """Grows a one-pixel border of `colour` around the frame's opaque pixels.

    The source art is drawn with outlines, but at these reductions they average
    away, and without one a sprite dissolves into ground of a similar tone.
    Redrawing it at the target size is both crisper and cheaper than trying to
    preserve the original.
    """
    height, width = len(frame), len(frame[0])
    out = blank(width + 2, height + 2)
    for y in range(height):
        for x in range(width):
            if frame[y][x][3] >= ALPHA_CUT:
                out[y + 1][x + 1] = frame[y][x]

    # Decide from a snapshot: painting into `out` while also reading it would let
    # each new outline pixel seed the next, and the whole box would fill in.
    solid = [[px[3] >= ALPHA_CUT for px in row] for row in out]
    for y in range(height + 2):
        for x in range(width + 2):
            if solid[y][x]:
                continue
            if any(0 <= y + dy <= height + 1 and 0 <= x + dx <= width + 1
                   and solid[y + dy][x + dx]
                   for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                out[y][x] = colour
    return out


def blit(dest, src, ox, oy):
    for y, line in enumerate(src):
        for x, px in enumerate(line):
            if px[3] > 0 and 0 <= oy + y < len(dest) and 0 <= ox + x < len(dest[0]):
                dest[oy + y][ox + x] = px


# --------------------------------------------------------------------------
# Commands
# --------------------------------------------------------------------------

def load_keyed(path):
    """Decodes a source image and removes any baked-in checkerboard."""
    width, height, rows = decode_png(path)
    if has_flat_background(rows):
        keyed = key_background(rows, width, height)
        print("keyed out %.1f%% as background" % (100.0 * keyed / (width * height)))
    return width, height, rows


def cmd_inspect(path):
    width, height, rows = load_keyed(path)
    opaque = sum(1 for line in rows for px in line if px[3] >= ALPHA_CUT)
    print("%s: %dx%d, %.1f%% opaque" % (os.path.basename(path), width, height,
                                        100.0 * opaque / (width * height)))
    frames = find_frames(rows, width, height)
    print("%d frames detected:" % len(frames))
    for i, (x0, y0, x1, y1) in enumerate(frames):
        print("  %2d  x=%4d y=%4d  %3dx%3d" % (i, x0, y0, x1 - x0, y1 - y0))


def _band_centre(frame, top_fraction, bottom_fraction):
    """Horizontal centre of mass of a horizontal band of the frame."""
    height = len(frame)
    first = int(height * top_fraction)
    last = max(first + 1, int(height * bottom_fraction))
    total = weighted = 0
    for y in range(first, min(last, height)):
        for x, px in enumerate(frame[y]):
            if px[3] >= ALPHA_CUT:
                weighted += x
                total += 1
    return (weighted / total) if total else len(frame[0]) / 2.0


def head_anchor(frame):
    """Centre of the head and shoulders.

    Aligning on this rather than the bounding box keeps the body still while
    the arms and legs swing - otherwise the walk cycle slides side to side.
    """
    return _band_centre(frame, 0.0, 0.4)


def base_anchor(frame):
    """Centre of the bottom of the frame - a plant's stem where it meets soil.

    Growth stages get wider and bushier as they grow, so centring on the
    bounding box would make the plant drift sideways as it matures. The stem
    stays put.
    """
    return _band_centre(frame, 0.8, 1.0)


def cmd_character(paths, frame_h=32, columns=8, first=0, last=-1, colours=16):
    """Extracts walk frames, aligned by head and feet in a uniform cell.

    Give it one source per direction - side, front, back - and they come out as
    one sheet of three rows. They have to be imported together rather than one
    after another, or each direction would get its own palette and the caveman
    would change complexion every time he turned a corner. The scale, on the
    other hand, is measured per source: see `per_source` in `_build_sheet`.
    """
    _build_sheet(paths, "player_walk.png", head_anchor, frame_h, columns, first, last,
                 colours=colours, per_source=True)


def cmd_crops(path, frame_h=30, columns=3, first=0, last=-1, colours=14):
    """Extracts crop growth stages, rooted at a common stem position."""
    _build_sheet(path, "crop.png", base_anchor, frame_h, columns, first, last,
                 colours=colours)


def cmd_actions(path, frame_h=36, columns=4, first=0, last=-1, colours=16):
    """Extracts the action poses: swing, pick and plant, four frames each.

    Anchored on the feet, not the head - the opposite of the walk cycle. There
    the feet move and the head is the still point; here he crouches, so the head
    drops and the feet are what stay put.

    `frame_h` sizes the *tallest* frame, and the tallest here is the one with
    both arms overhead rather than a standing pose, so it is not simply the
    character's height. It is set so that his standing height matches the walk
    sheet's: 36 for a source drawn 259 tall at full stretch and 228 standing.
    """
    _build_sheet(path, "player_act.png", base_anchor, frame_h, columns, first, last,
                 colours=colours)


def cmd_tools(path, frame_h=36, columns=4, first=0, last=-1, colours=16):
    """Extracts the same three actions performed with a tool in his hands.

    A second sheet rather than three more rows of `player_act.png`, because the
    generator's canvas is what limits how tall the character can be drawn: twelve
    frames of him at 250 pixels fit on one, twenty-four do not. `player.gd` picks
    the sheet along with the row, so two files cost it one column in a table.

    Same `frame_h` as `cmd_actions` for the same reason: the tallest pose here is
    the axe overhead, which is the same stretch as both fists overhead. If the
    generated character comes back a different size, this is the number to correct.
    """
    _build_sheet(path, "player_tool.png", base_anchor, frame_h, columns, first, last,
                 colours=colours, retouch=thin_the_cord)


def cmd_long(path, frame_h=36, columns=4, first=0, last=-1, colours=16):
    """Extracts the two slow actions: sitting down to sleep, and waiting to fish.

    A third sheet for the same reason there is a second one - twelve frames of him
    is what the generator's canvas holds - but also because these two are not
    swings. Every row in the other two sheets is four frames of a blow landing;
    these are four frames of time passing, and they are played at a third of the
    speed and looped. Two rows, so the order is only eight frames and the
    character comes back consistent.
    """
    _build_sheet(path, "player_long.png", base_anchor, frame_h, columns, first,
                 last, colours=colours, retouch=thin_the_cord)


def cmd_props(path, frame_h=80, columns=6, first=0, last=-1, colours=24):
    """Extracts the harvestable props, rooted on the ground like the crops.

    Anchored like a crop, and the shared scale factor is the point here rather
    than a side effect - it is what keeps a tree towering over a pebble instead
    of both being blown up to fill their cell. Frames come from `find_shapes`
    because a canopy overhangs whatever is drawn next to it.
    """
    _build_sheet(path, "props.png", base_anchor, frame_h, columns, first, last,
                 shapes=True, colours=colours)


PALE = 120        # how bright a tone has to be to be the fishing line
PALE_SPREAD = 45  # and how neutral, so warm skin highlights are not it


def thin_the_cord(sheet):
    """Reduces the fishing line to the thread it is meant to be.

    At this size the generator cannot draw a hanging cord. Asked for one it paints
    a broad pale blade along the rod, which at 40 pixels reads as a machete rather
    than as a line - and it does it in some frames of a row and not others, so the
    tool appears to change shape halfway through the cast, which shows more than a
    badly drawn arm does.

    It is fixable by colour because the cord is the *only* near-white thing in a
    sheet of skin, hide and stone: nothing else in these twelve poses is both this
    bright and this neutral. So keep one pixel per row of it - the rightmost, which
    is the edge hanging away from the pole - and the blade becomes a thread. The
    frames the generator drew correctly already have one pixel per row, so they
    come through untouched.
    """
    for y, row in enumerate(sheet):
        pale = [x for x, px in enumerate(row)
                if px[3] >= ALPHA_CUT and min(px[:3]) >= PALE
                and max(px[:3]) - min(px[:3]) <= PALE_SPREAD]
        for x in pale[:-1]:
            sheet[y][x] = (0, 0, 0, 0)


def _build_sheet(paths, out_name, anchor_of, frame_h, columns, first, last,
                 shapes=False, colours=16, per_source=False, retouch=None):
    # Several sources are read as one batch, in the order given, because the
    # palette and the cell have to be decided across all of the frames at once. A
    # sheet whose rows came from separate runs would have a different-sized
    # character in each row and, worse, a different-coloured one.
    if isinstance(paths, str):
        paths = [paths]
    frames = []
    # The tallest frame of the source each frame came from, kept alongside it so
    # the scale can be worked out per source when that is what is wanted.
    yardsticks = []
    for path in paths:
        width, height, rows = load_keyed(path)
        if shapes:
            found = find_shapes(rows, width, height)
            print("%d shapes found" % len(found))
        else:
            found = [crop_box(rows, box) for box in find_frames(rows, width, height)]
        frames.extend(found)
        yardsticks.extend([max(len(f) for f in found)] * len(found) if found else [])
    if not frames:
        raise SystemExit("no frames found")
    keep = slice(first, None) if last < 0 else slice(first, last + 1)
    frames, yardsticks = frames[keep], yardsticks[keep]

    # One factor for the whole batch, so relative sizes are preserved: the
    # character keeps a stable build, and a crop actually looks like it grew.
    #
    # `per_source` measures each source separately instead, and is for the case
    # where the sources are the *same* subject drawn again - the walk cycle from
    # the front, from the side, from behind. The generator does not draw him the
    # same size twice, and preserving that difference faithfully would mean he
    # grew fifteen percent every time he turned a corner. Within a source the
    # relative sizes still hold, which is what keeps his stride bobbing.
    if not per_source:
        yardsticks = [max(yardsticks)] * len(yardsticks)
    scaled = []
    for frame, tallest in zip(frames, yardsticks):
        factor = frame_h / tallest
        out_w = max(1, round(len(frame[0]) * factor))
        out_h = max(1, round(len(frame) * factor))
        scaled.append(resample(frame, (0, 0, len(frame[0]), len(frame)), out_w, out_h))

    # Flatten onto a shared palette, then draw the outline back on. In that
    # order: outlining first would put the ink into the histogram and spend a
    # palette slot describing it.
    scaled, palette = quantise(scaled, colours)
    scaled = [outline(frame, ink_of(palette)) for frame in scaled]

    anchors = [anchor_of(f) for f in scaled]
    # Cell must fit the widest frame on both sides of its anchor. Keep the
    # dimensions even so the sprite offset stays on whole pixels.
    left = max(anchors)
    right = max(len(f[0]) - a for f, a in zip(scaled, anchors))
    cell_w = int(left + right) + 2 + int(left + right) % 2
    cell_h = max(len(f) for f in scaled) + 1
    cell_h += cell_h % 2

    sheet_rows = (len(scaled) + columns - 1) // columns
    sheet = blank(cell_w * columns, cell_h * sheet_rows)
    for i, frame in enumerate(scaled):
        col, row = i % columns, i // columns
        ox = col * cell_w + round(cell_w / 2.0 - anchors[i])   # anchor on centre
        oy = row * cell_h + (cell_h - len(frame))              # standing on the floor
        blit(sheet, frame, ox, oy)

    if retouch:
        retouch(sheet)
    write_png(os.path.join(ASSETS, out_name), sheet)
    print("frame cell = %dx%d, %d columns, %d rows -> offset = (0, %d), %d colours"
          % (cell_w, cell_h, columns, sheet_rows, -cell_h // 2,
             len({px for row in sheet for px in row if px[3] >= ALPHA_CUT})))


TILE_NAMES = ["grass", "grass_flowers", "tilled", "soil_wet", "dirt_cracked", "pond"]

GROUND_NAMES = ["water", "forest", "rock", "sand"]

## The second batch of flat top-down ground, for the zones beyond the plain. A
## list of its own rather than five more entries in `GROUND_NAMES`, because a
## generator draws four or five panels well and ten badly: each batch is one
## order, and the batch is what shares a palette.
TERRAIN_NAMES = ["leaves", "snow", "bog", "sea", "marsh"]


def make_seamless(tile, band_fraction=0.25):
    """Cross-fades a texture's edges with a half-shifted copy of itself.

    Generated textures are never actually tileable however firmly you ask, so
    their patterns break at the seam. Shifting a copy by half the tile puts its
    *middle* where the seam is; fading to it across a margin means opposite
    edges end up as adjacent columns of the original, which join cleanly. Only
    the margin is touched, so the middle of the tile stays sharp.
    """
    height, width = len(tile), len(tile[0])
    band_x = max(1, int(width * band_fraction))
    band_y = max(1, int(height * band_fraction))

    def weight(index, size, band):
        return min(1.0, min(index, size - 1 - index) / float(band))

    out = blank(width, height)
    for y in range(height):
        for x in range(width):
            near = tile[y][x]
            far = tile[(y + height // 2) % height][(x + width // 2) % width]
            blend = weight(x, width, band_x) * weight(y, height, band_y)
            out[y][x] = tuple(
                [int(round(near[c] * blend + far[c] * (1.0 - blend))) for c in range(3)]
                + [255])
    return out


## The shelter's pieces, in the order the generated sheet lays them out, with the
## size each is wanted at and how it gets used.
##
## `seam` is which way the piece has to tile: a floor repeats over a field of
## cells and needs both, a wall only ever repeats along its run, so forcing it
## seamless top-to-bottom would blur away the shading that says which way is up.
##
## The generated sheet's third panel also carries a **ridge pole**, and it is
## deliberately not taken. Transposed down to a 32-pixel strip, the straw lashings
## along it land every eight pixels and the beam reads as a ladder; on screen the
## ridge is two pixels of dark line between two slopes, and a drawn line does that
## better than a texture can at this size. The art is not wasted - it is what
## tells you the roof has a ridge at all, which is why the thatch is cropped from
## one side of it rather than through it.
HOUSE_PIECES = [
    {"name": "tile_hut_floor", "size": (32, 32), "seam": "both", "take": "square"},
    {"name": "hut_wall", "size": (32, 12), "seam": "across", "take": "band"},
    {"name": "hut_thatch", "size": (32, 32), "seam": "both", "take": "offside"},
]


def _house_box(frame, take):
    """Which part of a panel a piece comes out of, as (cx, cy, w, h) in source
    pixels.

    Not the centred square `cmd_ground` takes, because two of the four pieces are
    the wrong thing at the centre. The thatch panel has the ridge pole running
    straight down its middle, so a centred crop would bake a beam into a texture
    meant to repeat; the pole itself is wanted, but as its own piece. And a wall
    is a strip rather than a square - cropping it square would waste most of the
    logs and then squash them.
    """
    x0, y0, x1, y1 = frame
    w, h = x1 - x0, y1 - y0
    cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0

    if take == "square":
        side = min(w, h)
        return (cx, cy, side, side)
    if take == "band":
        # Full width, and tall enough for a course or two of logs to show.
        return (cx, cy, w, w * 12.0 / 32.0)
    if take == "offside":
        # Out towards one edge, clear of the ridge down the middle - and small
        # enough to stay clear of the panel's own dark outline too, or the
        # quantiser keeps a few of those pixels and the thatch comes out flecked
        # with black specks that then tile across the whole roof.
        side = min(w, h) * 0.38
        return (cx - w * 0.24, cy, side, side)
    raise SystemExit("unknown crop %r" % take)


def _resample_box(rows, box, out_w, out_h):
    """Area-averages a source rectangle down to out_w x out_h.

    Like the tile path's resampling, but taking a rectangle described by its
    centre and size rather than a frame's corners, because two of the three crops
    are deliberately off-centre in their panel.
    """
    cx, cy, w, h = box
    step_x, step_y = w / out_w, h / out_h
    left, top = cx - w / 2.0, cy - h / 2.0

    tile = blank(out_w, out_h)
    for j in range(out_h):
        for i in range(out_w):
            sx, sy = left + i * step_x, top + j * step_y
            tile[j][i] = sample_solid(rows, sx, sy, sx + step_x, sy + step_y) \
                or (0, 0, 0, 0)
    return tile


def seam_across(tile, band_fraction=0.25):
    """Cross-fades only the left and right edges, leaving top and bottom alone.

    `make_seamless` shifts by half in both directions at once, which is right for
    a texture that repeats over a field and wrong for a strip: a wall's top edge
    is its top edge, and blending the ridge of the logs into their underside
    would throw away the one bit of shading that says which way is up.
    """
    height, width = len(tile), len(tile[0])
    band = max(1, int(width * band_fraction))
    out = blank(width, height)
    for y in range(height):
        for x in range(width):
            near = tile[y][x]
            far = tile[y][(x + width // 2) % width]
            blend = min(1.0, min(x, width - 1 - x) / float(band))
            out[y][x] = tuple(
                [int(round(near[c] * blend + far[c] * (1.0 - blend))) for c in range(3)]
                + [255])
    return out


def cmd_house(path, colours=16):
    """Extracts the shelter's floor, wall, thatch and ridge from one sheet.

    The generated sheet holds three panels - flagstones, stacked logs, thatch with
    its ridge pole - and yields four pieces, because the thatch panel is asked for
    twice: once for the straw and once for the beam down its middle.
    """
    width, height, rows = load_backdrop_keyed(path)
    frames = find_frames(rows, width, height)
    if len(frames) < 3:
        raise SystemExit("expected 3 panels (floor, wall, roof), found %d" % len(frames))

    # Left to right, whatever order the row scan happened to find them in.
    frames = sorted(frames[:3], key=lambda box: box[0])
    panels = {"square": frames[0], "band": frames[1], "offside": frames[2]}

    for piece in HOUSE_PIECES:
        take = piece["take"]
        out_w, out_h = piece["size"]
        box = _house_box(panels[take], take)
        tile = _resample_box(rows, box, out_w, out_h)
        tile = make_seamless(tile) if piece["seam"] == "both" else seam_across(tile)
        tile = quantise([tile], colours)[0][0]
        write_png(os.path.join(ASSETS, "%s.png" % piece["name"]), tile)


def cmd_ground(path, size=32, colours=12):
    """Extracts seamless square ground textures from flat top-down art."""
    _ground_batch(path, GROUND_NAMES, size, colours)


def cmd_terrain(path, size=32, colours=12):
    """The same, for the second batch: leaf litter, snow, bog, sea and marsh."""
    _ground_batch(path, TERRAIN_NAMES, size, colours)


def _ground_batch(path, names, size=32, colours=12):
    width, height, rows = load_keyed(path)
    frames = find_frames(rows, width, height)
    if not frames:
        raise SystemExit("no textures found")

    for index, (x0, y0, x1, y1) in enumerate(frames):
        # Crop the largest centred square rather than squashing the panel,
        # which would stretch ripples and treetops out of shape.
        side = min(x1 - x0, y1 - y0)
        cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0
        step = side / size

        tile = blank(size, size)
        for j in range(size):
            for i in range(size):
                sx = cx - side / 2.0 + i * step
                sy = cy - side / 2.0 + j * step
                tile[j][i] = sample_solid(rows, sx, sy, sx + step, sy + step) \
                    or (0, 0, 0, 0)

        name = names[index] if index < len(names) else "ground_%d" % index
        tile = make_seamless(tile)
        tile = flatten_shading(tile)
        if name in DAMP:
            damp_detail(tile, DAMP[name])
        tile = quantise([tile], colours)[0][0]
        write_png(os.path.join(ASSETS, "tile_%s.png" % name), tile)


def top_face(rows, box):
    """Isolates the flat top face of a drawn isometric tile.

    Generators keep giving these tiles a 3D side wall and an inconsistent
    aspect. The wall hangs straight down from the left and right vertices, so
    the silhouette stays full width below the horizontal diagonal and "widest
    scanline" is ambiguous. The vertices themselves are not: the diagonal is
    the *highest* row that reaches the extreme left and right columns. The top
    vertex is the highest opaque pixel, the face is symmetric about the
    diagonal, and everything below is wall. Working from the vertices also
    ignores any watermark sitting in a corner.
    """
    x0, y0, x1, y1 = box

    def first_row_at(column):
        for y in range(y0, y1):
            if rows[y][column][3] >= ALPHA_CUT:
                return y
        return y1

    left = next(x for x in range(x0, x1)
                if any(rows[y][x][3] >= ALPHA_CUT for y in range(y0, y1)))
    right = next(x for x in range(x1 - 1, x0 - 1, -1)
                 if any(rows[y][x][3] >= ALPHA_CUT for y in range(y0, y1)))
    diagonal = min(first_row_at(left), first_row_at(right))

    top = next(y for y in range(y0, y1)
               if any(rows[y][x][3] >= ALPHA_CUT for x in range(left, right + 1)))
    return (left, top, right + 1, top + 2 * (diagonal - top))


def sample_solid(rows, sx0, sy0, sx1, sy1):
    """Average of the opaque source pixels in a rectangle, ignoring alpha.

    Used for tiles, where the destination shape is decided by the diamond mask
    rather than by the source's own alpha, so edge pixels must not fade out.
    """
    r = g = b = count = 0
    for y in range(int(sy0), max(int(sy0) + 1, int(sy1))):
        if y < 0 or y >= len(rows):
            continue
        line = rows[y]
        for x in range(int(sx0), max(int(sx0) + 1, int(sx1))):
            if 0 <= x < len(line) and line[x][3] >= ALPHA_CUT:
                r += line[x][0]
                g += line[x][1]
                b += line[x][2]
                count += 1
    if count:
        return (r // count, g // count, b // count, 255)
    return None


## Tiles meant to read as uniform ground, so their shading gets flattened.
FLATTEN = {"grass", "grass_flowers", "soil_wet", "leaves", "snow", "marsh"}

## Tiles whose base tone must match another's, or the field looks patchy.
MATCH_BASE = {"grass_flowers": "grass"}

## How far to pull a tile towards its own median, for ground that should read
## as plain. A single tile's texture repeated across a field turns into a
## visible grid, and no amount of flattening helps because every copy is
## identical - the detail itself has to be quietened. The smaller the tile, the
## more this matters: at 16 pixels a treetop is three pixels wide, so `forest`
## laid out in bulk reads as a hard checkerboard until it is damped.
DAMP = {"grass": 0.6, "soil_wet": 0.25, "forest": 0.55, "water": 0.35,
        "leaves": 0.22, "snow": 0.85, "bog": 0.38, "sea": 0.4, "marsh": 0.28}


def damp_detail(tile, amount):
    """Blends a tile towards its median, keeping a hint of its texture."""
    median = median_colour(tile)
    for y, row in enumerate(tile):
        for x, px in enumerate(row):
            if px[3] == 0:
                continue
            tile[y][x] = tuple(
                [int(round(px[c] + (median[c] - px[c]) * amount)) for c in range(3)]
                + [px[3]])
    return tile


def median_colour(tile):
    """Per-channel median, which tracks a tile's base tone rather than its
    scattered details - a handful of bright tufts cannot drag it around."""
    result = []
    for channel in range(3):
        values = sorted(px[channel] for row in tile for px in row if px[3] > 0)
        result.append(values[len(values) // 2] if values else 0)
    return result


def shift_to_match(tile, target):
    """Offsets a tile's colours so its base tone lands on `target`."""
    delta = [t - c for t, c in zip(target, median_colour(tile))]
    for y, row in enumerate(tile):
        for x, px in enumerate(row):
            if px[3] == 0:
                continue
            tile[y][x] = tuple(
                [max(0, min(255, px[c] + delta[c])) for c in range(3)] + [px[3]])
    return tile


def flatten_shading(tile, radius=6):
    """Removes a tile's large-scale shading so it repeats without banding.

    Generated tiles are lit as single objects - brighter at one corner, darker
    at the other. Tiled across a field that gradient repeats and the seams read
    as a grid. Subtracting a blurred copy and adding the average back leaves
    only the fine detail, so the low frequencies become constant. The blur
    wraps around the edges, which is what makes the result seamless when the
    tile is laid next to itself rather than merely flat on its own.
    """
    height, width = len(tile), len(tile[0])
    span = 2 * radius + 1
    flat = [row[:] for row in tile]

    for channel in range(3):
        mean = sum(tile[y][x][channel]
                   for y in range(height) for x in range(width)) / (height * width)

        rowwise = [[sum(tile[y][(x + d) % width][channel]
                        for d in range(-radius, radius + 1)) / span
                    for x in range(width)] for y in range(height)]
        for y in range(height):
            for x in range(width):
                blurred = sum(rowwise[(y + d) % height][x]
                              for d in range(-radius, radius + 1)) / span
                value = int(round(tile[y][x][channel] - blurred + mean))
                px = list(flat[y][x])
                px[channel] = max(0, min(255, value))
                flat[y][x] = tuple(px)

    return flat


# --------------------------------------------------------------------------
# Transition tiles
# --------------------------------------------------------------------------

def _hash01(i, seed):
    return (absi_py((i * 73856093) ^ (seed * 19349663)) % 1024) / 1024.0


def absi_py(v):
    return v if v >= 0 else -v


def _wander(along, seed, wobble, feature=5):
    """A line that strays up to `wobble`, with bumps about `feature` wide.

    Interpolating between hash samples every few pixels rather than hashing each
    one: per-pixel noise gives a comb, and what is wanted is a coastline. The
    bumps want to be broad, too - at three pixels the boundary reads as teeth.
    """
    a = _hash01(along // feature, seed)
    b = _hash01(along // feature + 1, seed)
    t = (along % feature) / float(feature)
    return (a + (b - a) * t) * wobble


def _edge_pixel(side, along, depth, size):
    """Where the `depth`-th pixel in from `side` is, walking along that side."""
    if side == "n":
        return along, depth
    if side == "s":
        return along, size - 1 - depth
    if side == "w":
        return depth, along
    return size - 1 - depth, along


def reach_in(tile, neighbour, sides, reach=7, wobble=8, seed=1):
    """Lets `neighbour` encroach into `tile` from each of `sides`.

    Two details carry this. The neighbour's pixels are copied from the *same*
    coordinates, so the part that reaches in lines up with the full tile of that
    material next door and the two read as one surface rather than as a patch.
    And the boundary wanders instead of running straight - a ruler-straight seam
    between two flat textures is exactly what looks abrupt.

    The two numbers pull against each other. `reach` wants to stay small, because
    the bank is one tile wide with a neighbour on each side and at a reach of 9
    on a 32-pixel tile there is hardly any bank left in the middle. But `wobble`
    wants to be large: interpolating between a handful of samples flattens the
    line, and measured on this art a wobble of 4 moved the boundary by only two
    pixels across a whole tile - which is to say, not visibly at all.
    """
    size = len(tile)
    out = [row[:] for row in tile]
    for index, side in enumerate(sides):
        for along in range(size):
            depth = int(round(reach - wobble * 0.5
                              + _wander(along, seed + index * 31, wobble)))
            for d in range(max(0, depth)):
                x, y = _edge_pixel(side, along, d, size)
                out[y][x] = neighbour[y][x]
    return out


def pebbled(sand, rock, share=38, block=2, damp=0.78):
    """Sand with gravel from the rock tile dithered into it, and toned down.

    Pure sand next to grass and water reads as a tropical beach; pure rock reads
    as paving. A bank is both, so mix them - in small blocks rather than per
    pixel, or the result is noise instead of gravel.

    Then the whole thing is dimmed, because a river bank is wet: at full
    brightness the sand is the loudest thing on screen and drags the eye away
    from the field, which is where the game happens.

    Dimming has to *multiply*, not offset. `shift_to_match` moves a tile by a
    constant per channel, which is right for nudging one flat tone onto another
    and wrong here: subtracting eighty from a sand median also subtracts eighty
    from the grey pebbles, and they come out near-black and blue.
    """
    out = [row[:] for row in sand]
    for y in range(len(sand)):
        for x in range(len(sand[0])):
            # The same big primes the flowers use. Small ones (40503, 12289)
            # mix badly at this scale and the gravel comes out in columns.
            if absi_py(((x // block) * 73856093) ^ ((y // block) * 19349663)) % 100 < share:
                out[y][x] = rock[y][x]
    for y, row in enumerate(out):
        for x, px in enumerate(row):
            out[y][x] = tuple([int(round(c * damp)) for c in px[:3]]) + (px[3],)
    return out


## How many different wanderings of the same edge go into a sheet. One is not
## enough: a single tile repeated along a border shows its wobble every 32
## pixels, and a boundary that repeats reads as a decorative frieze rather than
## as a coastline. Three is enough to break the eye's hold on the pattern.
VARIANTS = 3

## The bank's eight tiles, in sheet order: the four straight edges, then the four
## corners. `water` and `grass` say which sides each material reaches in from.
## The field is always inward and the river outward, so a cell on the top edge of
## the bank has river above it and field below - and a corner cell has river on
## two sides and bank, not field, on the other two.
SHORE_EDGES = [
    {"water": "n", "grass": "s"},
    {"water": "e", "grass": "w"},
    {"water": "s", "grass": "n"},
    {"water": "w", "grass": "e"},
    {"water": "nw", "grass": ""},
    {"water": "ne", "grass": ""},
    {"water": "se", "grass": ""},
    {"water": "sw", "grass": ""},
]

## The forest's first ring, in the same eight-frame order as the bank: river
## reaching in from whichever side faces the field, and nothing at the corners -
## there the river is not adjacent at all, so plain canopy is already right.
##
## Four wasted frames buy a uniform table, which is worth more: without them
## `main.gd` needs a special case for exactly one ring.
FOREST_EDGES = ["s", "w", "n", "e", "", "", "", ""]


def cmd_edges(size=32, colours=14):
    """Builds the transition tiles from the ground tiles already imported.

    No source image: these are made out of `grass`, `water`, `forest`, `sand` and
    `rock`, which are all in `assets/` by now. A generator cannot draw a tile
    that lines up with another tile it has never seen, and this way the seams
    are exact by construction.
    """
    def tile(name):
        return decode_png(os.path.join(ASSETS, "tile_%s.png" % name))[2]

    grass, water, forest = tile("grass"), tile("water"), tile("forest")
    bank = pebbled(tile("sand"), tile("rock"))

    frames = []
    for index, edge in enumerate(SHORE_EDGES):
        for variant in range(VARIANTS):
            seed = 11 + index * VARIANTS + variant
            built = reach_in(bank, water, list(edge["water"]), seed=seed)
            if edge["grass"]:
                built = reach_in(built, grass, list(edge["grass"]), seed=seed + 500)
            frames.append(built)
    _write_strip("tile_shore.png", frames, colours)

    # The same eight edges again, this time against the open sea. A second strip
    # rather than tinting the first, because the river's water and the sea's are
    # two different tiles: the sand has to reach into whichever one is actually
    # next to it, or the beach shows a river-blue fringe against a navy sea.
    #
    # No grass reaches in here. The beach is several cells deep, so the inward
    # side of a coast tile is sand meeting sand.
    frames = []
    for index, edge in enumerate(SHORE_EDGES):
        for variant in range(VARIANTS):
            frames.append(reach_in(bank, tile("sea"), list(edge["water"]),
                                   seed=71 + index * VARIANTS + variant))
    _write_strip("tile_coast.png", frames, colours)

    # The forest can take a deeper fringe than the bank: its treetops are ten
    # pixels across, so a shallow one just nibbles a single row of them.
    frames = []
    for index, side in enumerate(FOREST_EDGES):
        for variant in range(VARIANTS):
            frames.append(reach_in(forest, water, list(side), reach=11, wobble=14,
                                   seed=41 + index * VARIANTS + variant))
    _write_strip("tile_forest_edge.png", frames, colours)


def _write_strip(name, frames, colours):
    frames = quantise(frames, colours)[0]
    size = len(frames[0])
    strip = blank(size * len(frames), size)
    for i, frame in enumerate(frames):
        blit(strip, frame, i * size, 0)
    write_png(os.path.join(ASSETS, name), strip)


def strip_border(tile, passes=1):
    """Eats the dark rim drawn around a tile's edge.

    Every generated tile is outlined. Once they tessellate, neighbouring
    outlines sit side by side and the field reads as a heavy dark grid, so the
    outer rings take the colour of the ring just inside them.
    """
    height, width = len(tile), len(tile[0])
    for ring in reversed(range(passes)):
        for x in range(width):
            tile[ring][x] = tile[ring + 1][x]
            tile[height - 1 - ring][x] = tile[height - 2 - ring][x]
        for y in range(height):
            tile[y][ring] = tile[y][ring + 1]
            tile[y][width - 1 - ring] = tile[y][width - 2 - ring]
    return tile


def cmd_tiles(path, size=32, colours=12):
    """Turns drawn isometric tiles into square, axis-aligned ones.

    The top face of an isometric tile is a square in world space that merely
    happens to be *drawn* rotated, so it can be unrotated rather than redrawn.
    Walking the destination square along the diamond's two edge vectors samples
    the source in its own coordinate space: the apex becomes the top-left
    corner, the right vertex the top-right, the left vertex the bottom-left.
    Detail drawn along an isometric axis - the furrows on the tilled tile -
    comes out parallel to a square edge, which is what makes this work.
    """
    width, height, rows = load_keyed(path)
    frames = find_frames(rows, width, height)
    if not frames:
        raise SystemExit("no tiles found")

    built = {}
    for index, box in enumerate(frames):
        left, top, right, bottom = top_face(rows, box)
        middle = (top + bottom) / 2.0
        apex = ((left + right) / 2.0, top)
        # One step along each edge of the diamond, per destination pixel.
        step_u = ((right - apex[0]) / size, (middle - top) / size)
        step_v = ((left - apex[0]) / size, (middle - top) / size)
        half_w = (abs(step_u[0]) + abs(step_v[0])) / 2.0
        half_h = (abs(step_u[1]) + abs(step_v[1])) / 2.0

        tile = blank(size, size)
        for j in range(size):
            for i in range(size):
                u, v = i + 0.5, j + 0.5
                sx = apex[0] + u * step_u[0] + v * step_v[0]
                sy = apex[1] + u * step_u[1] + v * step_v[1]
                px = sample_solid(rows, sx - half_w, sy - half_h,
                                  sx + half_w, sy + half_h)
                if px is None:  # a corner landing just outside the diamond
                    px = sample_solid(rows, sx - half_w * 3, sy - half_h * 3,
                                      sx + half_w * 3, sy + half_h * 3)
                tile[j][i] = px or (0, 0, 0, 0)

        name = TILE_NAMES[index] if index < len(TILE_NAMES) else "tile_%d" % index
        if name in FLATTEN:
            tile = flatten_shading(tile)
        if name in DAMP:
            damp_detail(tile, DAMP[name])
        strip_border(tile, passes=2)
        built[name] = tile

    for name, reference in MATCH_BASE.items():
        if name in built and reference in built:
            shift_to_match(built[name], median_colour(built[reference]))

    for name, tile in built.items():
        # Quantised, but never outlined: a border drawn round every tile is
        # exactly the dark grid `strip_border` exists to get rid of.
        write_png(os.path.join(ASSETS, "tile_%s.png" % name),
                  quantise([tile], colours)[0][0])






def cmd_screen(path, out_w=480, out_h=270):
    """Fits opaque full-screen art to the viewport, cropping to its aspect."""
    _fit_opaque(path, "menu_bg.png", out_w, out_h)


def cmd_map(path, out_w=420, out_h=420):
    """The same, for the painted world map, which is square and not a screen.

    420 is `Chart.STEP` times `Chart.ZOOM` times the world, which is to say the
    size the map is drawn at: imported at exactly that, it is never scaled at
    runtime. That matters more here than anywhere else in the project - this is
    the one piece of art in the game that is *not* pixel art, and a painting
    resampled a second time at draw time goes soft in a way a tile does not.
    """
    _fit_opaque(path, "map.png", out_w, out_h)


def _fit_opaque(path, out_name, out_w, out_h):
    width, height, rows = decode_png(path)
    target = out_w / float(out_h)
    if width / float(height) > target:      # source is wider: trim the sides
        crop_w, crop_h = int(round(height * target)), height
    else:                                   # source is taller: trim top/bottom
        crop_w, crop_h = width, int(round(width / target))
    x0, y0 = (width - crop_w) // 2, (height - crop_h) // 2

    step_x, step_y = crop_w / float(out_w), crop_h / float(out_h)
    out = blank(out_w, out_h)
    for j in range(out_h):
        for i in range(out_w):
            sx, sy = x0 + i * step_x, y0 + j * step_y
            out[j][i] = sample_solid(rows, sx, sy, sx + step_x, sy + step_y) or (0, 0, 0, 255)
    os.makedirs(os.path.join(ASSETS, "ui"), exist_ok=True)
    write_png(os.path.join(ASSETS, "ui", out_name), out)


def clear_enclosed_white(rows, threshold=235):
    """Clears near-white pixels the border flood-fill could not reach.

    An emblem drawn as a ring has its backdrop showing through the middle, and
    that hole is enclosed, so flooding from the edges never gets to it. Only
    near-white is removed, which leaves the grey stonework untouched.
    """
    cleared = 0
    for line in rows:
        for x, px in enumerate(line):
            if px[3] and _neutral(px) and (px[0] + px[1] + px[2]) // 3 >= threshold:
                line[x] = (0, 0, 0, 0)
                cleared += 1
    return cleared


def cmd_emblem(path, target_h=72):
    """Keys out the backdrop and scales the single largest shape down."""
    width, height, rows = load_keyed(path)
    clear_enclosed_white(rows)
    frames = find_frames(rows, width, height)
    if not frames:
        raise SystemExit("no shape found")
    box = max(frames, key=lambda b: (b[2] - b[0]) * (b[3] - b[1]))
    x0, y0, x1, y1 = box
    factor = target_h / float(y1 - y0)
    out = resample(rows, box, max(1, round((x1 - x0) * factor)), target_h)
    os.makedirs(os.path.join(ASSETS, "ui"), exist_ok=True)
    write_png(os.path.join(ASSETS, "ui", "emblem.png"), out)


ICON_NAMES = ["wood", "stone", "herb"]


def cmd_icons(path, size=24, colours=12):
    """Extracts the square HUD icons, one per shape, centred in its cell.

    The props share one scale factor because their relative sizes carry meaning.
    These do the opposite: each icon is scaled on its own to fill the cell, so a
    pebble reads as loudly as a log when it is sitting next to a number.
    """
    width, height, rows = load_keyed(path)
    clear_enclosed_white(rows)
    frames = find_shapes(rows, width, height)
    if len(frames) < len(ICON_NAMES):
        raise SystemExit("found %d icons, need %d" % (len(frames), len(ICON_NAMES)))
    if len(frames) > len(ICON_NAMES):
        # The generator stamps its own logo into the bottom-right corner however
        # firmly the prompt forbids it. It is opaque, so keying leaves it alone
        # and it arrives here as one more shape - the last one, since shapes come
        # back left to right.
        print("ignoring %d extra shape(s), probably the generator's logo"
              % (len(frames) - len(ICON_NAMES)))
        frames = frames[:len(ICON_NAMES)]
    _write_icons(frames, ICON_NAMES, size, colours)


# Three of the four: the rod is drawn by `make_icons.py` instead, because a
# hanging line does not survive the scaling down - see the note there.
TOOL_NAMES = ["fire", "axe", "pick"]

## The six on-screen buttons, in the order the sheet draws them. Bigger than the
## quick-bar icons and smaller than the counters': a button icon sits beside a
## word rather than inside a slot, so it is sized to the line of text next to it.
BUTTON_NAMES = ["workshop", "map", "build", "sleep", "act", "sow"]


def cmd_button_icons(path, size=24, colours=14, first=0, last=5):
    """Extracts the six icons that go on the on-screen buttons.

    Same shape as `tool_icons`, and worth its own command for the same reason
    `terrain` is not `ground`: a different batch, a different size, a different
    set of names. The batch is what shares a palette, and these six are drawn
    together so they look like one set.
    """
    width, height, rows = load_keyed(path)
    frames = [crop_box(rows, box) for box in find_frames(rows, width, height)]
    frames = frames[first:last + 1]
    if len(frames) != len(BUTTON_NAMES):
        raise SystemExit("found %d icons, need %d"
                         % (len(frames), len(BUTTON_NAMES)))
    _write_icons(frames, BUTTON_NAMES, size, colours)


def cmd_tool_icons(path, size=20, colours=12, first=0, last=2):
    """Extracts the quick-bar tool icons from the top row of a sheet.

    Same idea as `cmd_icons`, and different in two ways that both come from where
    the art came back from. Frames rather than shapes, because they arrived as the
    first row of a sheet whose other rows are poses, and only the gap-based finder
    returns those in reading order. And smaller, because these sit inside a
    slot rather than beside a number: `ToolSlot`'s box is 22x20 whether it is in
    the quick bar or in the workshop, so one size covers both and nothing is ever
    scaled at runtime.
    """
    width, height, rows = load_keyed(path)
    frames = [crop_box(rows, box) for box in find_frames(rows, width, height)]
    frames = frames[first:last + 1]
    if len(frames) != len(TOOL_NAMES):
        raise SystemExit("found %d icons, need %d" % (len(frames), len(TOOL_NAMES)))
    _write_icons(frames, TOOL_NAMES, size, colours)


def _write_icons(frames, names, size, colours):
    """Scales each icon on its own to fill a square cell, and writes them out.

    On its own, unlike the props, which share one factor because their relative
    sizes carry meaning. Here the opposite is wanted: a pebble has to read as
    loudly as a log when it is sitting next to a number, and a fishing rod as
    loudly as an axe when it is sitting in the slot next to it.
    """
    os.makedirs(os.path.join(ASSETS, "ui"), exist_ok=True)
    shrunk = []
    for frame in frames:
        src_w, src_h = len(frame[0]), len(frame)
        # Leave room for the outline the icons get after quantising.
        factor = min((size - 2) / float(src_w), (size - 2) / float(src_h))
        shrunk.append(resample(frame, (0, 0, src_w, src_h),
                               max(1, round(src_w * factor)),
                               max(1, round(src_h * factor))))
    shrunk, palette = quantise(shrunk, colours)
    for name, frame in zip(names, shrunk):
        frame = outline(frame, ink_of(palette))
        out_w, out_h = len(frame[0]), len(frame)
        cell = blank(size, size)
        blit(cell, frame, (size - out_w) // 2, (size - out_h) // 2)
        write_png(os.path.join(ASSETS, "ui", "icon_%s.png" % name), cell)


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    # `edges` is the one command with no source image: it is built out of the
    # ground tiles that are already in assets/.
    if sys.argv[1] == "edges":
        cmd_edges(*[int(a) for a in sys.argv[2:]])
        return
    # The sheet commands take any number of source images, so the arguments are
    # sorted by what they look like rather than by position: files are sources, in
    # the order given, and everything else is a numeric option.
    command = sys.argv[1]
    paths = [a for a in sys.argv[2:] if a.lower().endswith(".png")]
    extra = [int(a) for a in sys.argv[2:] if not a.lower().endswith(".png")]
    if not paths:
        raise SystemExit(__doc__)
    path = paths[0]
    if command == "inspect":
        cmd_inspect(path)
    elif command == "character":
        cmd_character(paths, *extra)
    elif command == "tiles":
        cmd_tiles(path, *extra)
    elif command == "crops":
        cmd_crops(paths, *extra)
    elif command == "props":
        cmd_props(paths, *extra)
    elif command == "actions":
        cmd_actions(paths, *extra)
    elif command == "tools":
        cmd_tools(paths, *extra)
    elif command == "long":
        cmd_long(paths, *extra)
    elif command == "icons":
        cmd_icons(path, *extra)
    elif command == "tool_icons":
        cmd_tool_icons(path, *extra)
    elif command == "button_icons":
        cmd_button_icons(path, *extra)
    elif command == "ground":
        cmd_ground(path, *extra)
    elif command == "terrain":
        cmd_terrain(path, *extra)
    elif command == "house":
        cmd_house(path, *extra)
    elif command == "screen":
        cmd_screen(path, *extra)
    elif command == "map":
        cmd_map(path, *extra)
    elif command == "emblem":
        cmd_emblem(path, *extra)
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
```

## Y ahora qué

Queda el silencio. Hay música de ambiente desde la lección 20, pero el hacha no
suena al morder el tronco y el sedal entra en el agua sin hacer ruido.
