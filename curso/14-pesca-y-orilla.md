# 14. Peces en el río y bajar a la orilla

La caña se puede fabricar desde la lección 12 y no sirve para nada. El río está
ahí desde la 5 y no ha servido más que para cerrar el campo. Esta lección junta
las dos cosas, y de paso resuelve algo que llevaba doce lecciones sin resolverse:
**hasta dónde puedes acercarte al agua.**

Son tres piezas:

- **Peces en el río**, marcados por ondas que se abren en el agua.
- **Una orilla que se pisa**: el anillo de arena deja de ser decorado.
- **Pescar solo donde hay peces**, que es lo que convierte las ondas en una regla
  en vez de en un adorno.

Y encaja donde encaja por una razón que ya estaba escrita en la lección anterior:
cansado no puedes talar, pero sí puedes pescar. El cansancio pasa a ser un cambio
de plan en vez de una pausa.

## Peces en el río

### Dónde están

Con el mismo truco del hash que reparte las flores y los recursos, sobre los dos
anillos de agua más cercanos:

```gdscript
const SHOAL_RINGS := [2, 3]
const SHOAL_CHANCE := 4
```

**Los dos más cercanos y no los cuatro**: un banco en el anillo de fuera sería
una promesa que la ribera no puede cumplir. Y fijos por casilla en vez de
sorteados, para que un tramo de orilla que aprendes que es bueno **siga siendo
bueno**.

Un 4% parece poco y es a propósito. Dentro de un momento las ondas van a ser el
permiso para pescar, y entonces tienen que estar **en algún sitio** y no en
todos: a este ritmo salen unos veinte bancos, tres o cuatro por lado, y media
ribera es agua muerta. Buscar el sitio es parte de pescar.

#### El hash mentía en el norte

Al repartirlos sale a la luz un fallo que llevaba escondido desde las flores de la
lección 2. El truco es siempre el mismo:

```gdscript
	var noise := absi((cell.x * 45589) ^ (cell.y * 196613)) % 100
```

Solo que las flores se reparten **dentro** del campo, donde las coordenadas son
positivas, y los bancos están **fuera**, donde la mitad son negativas. Un negativo
por un multiplicador impar, pasado por un `^` y luego por un valor absoluto, no se
reparte igual que un positivo: pidiendo un 9%, la orilla sur salía con 23 bancos y
la norte con 6.

Mientras las ondas fueran decoración daba igual. En cuanto son el permiso, una
orilla con cuatro veces menos peces que la de enfrente es un campo injusto por un
detalle de aritmética. Se arregla desplazando las coordenadas a positivo antes de
mezclarlas:

```gdscript
			var noise := absi(((cell.x + BORDER) * 45589)
				^ ((cell.y + BORDER) * 196613)) % 100
```

Es una línea, y es la clase de fallo que solo aparece cuando algo empieza a
depender de lo que antes era un adorno.

### Que se vean

**`scripts/shoals.gd`**

```gdscript
extends Node2D

## Where the fish are, drawn as rings spreading on the water.
##
## Drawn rather than sprited because a shoal is not a shape, it is a movement —
## and because this is the one thing on screen that has to say "something is alive
## under there" without ever showing a fish. It is also what stops fishing from
## being a key you press anywhere along the bank: the river tells you where.

## Seconds a ring takes to spread out and fade, how many are spreading at once,
## and how far they get.
const PERIOD := 2.4
const RINGS := 3
const REACH := 11.0

const TONE := Color(0.80, 0.91, 0.96)

var _spots: Array[Vector2] = []
var _time := 0.0


func show_spots(spots: Array) -> void:
	_spots.assign(spots)
	set_process(not _spots.is_empty())
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in _spots.size():
		for ring in RINGS:
			# Stagger by ring so each shoal always has one ring on its way out,
			# and by shoal so the whole river does not pulse in time.
			var age := fmod(_time / PERIOD + float(ring) / RINGS + i * 0.37, 1.0)
			draw_arc(_spots[i], REACH * age, 0.0, TAU, 16,
				Color(TONE, (1.0 - age) * 0.5), 1.0)
```

Ondas que se abren y se desvanecen, no peces. Es lo único de la pantalla que tiene
que decir «aquí abajo hay algo vivo» sin mostrar nunca un pez, y una imagen quieta
no puede decir eso.

**Los dos desfases del `fmod` son el truco entero.** Uno por anillo, para que cada
banco tenga siempre una onda de camino y no parpadee; y otro por banco, para que
el río no lata todo a la vez como un metrónomo.

Y es lo que convierte pescar en un **sitio** en vez de en un permiso: sin las
ondas, la caña sería una tecla que funciona en cualquier punto de la orilla y da
igual dónde te pongas.

### La orilla se pisa

`RINGS` empieza por `SHORE`, la franja de arena donde la hierba se acaba. Desde la
lección 5 esa franja es decorado, porque los cuatro muros del borde arrancan justo
en el límite del campo. Muévelos **un anillo hacia fuera**:

```gdscript
## How many of those rings you can stand on. The bank, and only the bank.
const WALKABLE := 1
```

Y en `_build_banks`, una palabra de diferencia:

```gdscript
	var field := _field_rect().grow(WALKABLE * Grid.TILE_SIZE.x)
```

`Rect2.grow` ensancha el rectángulo por los cuatro lados a la vez, que es
exactamente la forma del borde. Las esquinas salen bien solas.

**Lo que no hay que tocar es `Grid.in_bounds`.** Es la pregunta de «¿esto es
campo?», y la arena no lo es: no se planta, no se construye, y el recuadro de la
casilla activa desaparece en cuanto sales. Que se pueda **pisar** y que sea
**campo** son dos preguntas distintas, y separarlas es lo que convierte la orilla
en un sitio al que vas a hacer una cosa concreta.

Los límites de la cámara no se tocan: siguen a ocho anillos del campo, así que
asomarse a la arena no enseña el vacío.

### Pescar

Aquí hay una decisión de las que ahorran mucho trabajo. Pescar **no lleva tecla
propia**: es la `E` de siempre.

```gdscript
	var prop: Harvestable = _props.get(cell)
	if not prop or not prop.workable():
		if _held == Toolkit.ROD and _on_the_shore(cell):
			_cast(cell)
		return
```

Primero lo que pisas, y si ahí no hay nada que trabajar y llevas la caña en la
mano y estás en la orilla, entonces es un lanzamiento. **La prioridad hace que no
haya ambigüedad**: con un tronco a los pies recoges el tronco, y si no, pescas.

Y estar en la orilla no es una lista de cuatro coordenadas, es una pregunta al
anillo:

```gdscript
func _on_the_shore(cell: Vector2i) -> bool:
	return _depth_outside_field(cell) == WALKABLE
```

Una línea, y las cuatro esquinas salen gratis. Es el mismo truco que `RINGS`: la
profundidad ya describe la forma del borde, así que preguntar por profundidad es
preguntar por la forma.

**Y no se pesca sin caña.** Fíjate en que no hay ninguna comprobación para eso:
`_held` no es «la herramienta que quieres», es «la que tienes en la mano», y
`_hold` no deja coger lo que no está en `_tools`. Un diccionario que solo contiene
lo que existe hace **imposible** el estado malo en vez de comprobarlo, que es la
misma razón por la que una herramienta gastada se borra en vez de quedarse a cero.

### Sin burbujas no hay lanzamiento

Aquí está el cambio que hace que las ondas manden. El lanzamiento se rechaza
**antes de gastar nada** si no hay un banco a dos casillas:

```gdscript
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
```

**Gratis, como el arbusto pelado** de la lección 8: si el juego puede saber que la
acción no tiene sentido, la rechaza sin cobrarla. Cobrar energía por lanzar a un
agua donde el propio juego te está diciendo que no hay nada sería castigarte por
leer bien la pantalla.

El alcance de 2 no es un número redondo elegido a ojo: desde la arena, que es
profundidad 1, dos casillas llegan **exactamente** hasta la profundidad 3, que es
la última fila con peces. Las dos filas del río que tienen bancos están dentro y
nada más lejos lo está.

Con eso, ya no hay dos probabilidades sino una, porque ya no existe un sitio donde
pescar sea simplemente *peor*:

```gdscript
	if randi() % 100 < CATCH_CHANCE:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()
```

Y **el fallo tiene que decir algo**, porque una caña rota, un agua vacía y una
caña que no pica se ven exactamente igual: no pasa nada. De ahí que el mismo
destello frío del contador de pescado sirva para las dos negativas — aquí no hay
nada, y esta vez no ha picado. En los dos casos la respuesta honesta es la
misma.

Fíjate también en que **pescar no cansa lo bastante para prohibírselo a un
cansado**. Al revés: es lo que se puede hacer cuando ya no puedes talar. Eso es lo
que convierte el cansancio en un cambio de plan y no en una pausa.

### El icono del pez

Los otros tres contadores salieron de `import_art.py icons`. Este no, por lo mismo
que la caña de la lección 12: un icono pequeño se dibuja antes de lo que se genera
y se arregla. Así que el pez se une a la caña en el fichero que ya existe.

**`tools/make_icons.py`**

```python
#!/usr/bin/env python3
"""Draws the icons that no generated image gave us, into assets/ui/.

The other three counters came out of `import_art.py icons`, and three of the four
tools out of `import_art.py tool_icons`. The fish and the fishing rod are here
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
    "c": (176, 148, 118, 255),   # the line
    "f": (132, 116, 100, 255),   # the float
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

ICONS = [("icon_fish", FISH, PALETTE), ("icon_rod", ROD, TOOL_PALETTE)]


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
```


Pedirle a un modelo un icono de 24x24, quitarle el fondo pintado y arreglar lo que
vuelva es más trabajo que **colocar doscientos píxeles**. Es exactamente la
cuenta que hace `make_font.py` con sus glifos.

Y se escribe como una rejilla de caracteres y no como geometría porque **la
geometría se probó primero y salió mal**: una elipse y una cuña a este tamaño dan
un borrón, porque no hay píxeles suficientes para que una curva sea una curva.
Veinte filas que puedes leer valen más que una fórmula que no puedes imaginarte.

De ahí también el modo `preview`: una fila con un carácter de más o de menos es un
fallo invisible en el fichero y evidente en la pantalla.

## El contador y la tecla

Faltan dos sitios donde el pescado tiene que aparecer, y los dos son de una línea
porque se resolvieron hace lecciones. El contador entra en el HUD y en la mochila
del taller como una entrada más del diccionario:

```gdscript
	&"fish": $Panel/Box/Counters/Fish/Count,
```

Y la tabla de teclas de las instrucciones se entera sola, porque es una tabla:

```gdscript
	["E / F", "Con la caña en la orilla, pescar donde burbujea"],
```

Cuidado con la tentación de escribir «donde el agua *burbujea*…» con puntos
suspensivos: la fuente tiene 103 glifos y ese carácter no está. Un glifo que falta
se dibuja como una caja vacía.

## Compruébalo

Pulsa **F5** y entra al campo.

1. Anda hacia el río. **No te paras en la hierba**: pisas la arena, y ahí sí te
   frenas. El recuadro de la casilla activa desaparece en cuanto sales del campo.
2. Recorre la orilla mirando el agua. Hay tramos con ondas y tramos sin nada, y
   los cuatro lados tienen de los dos.
3. Craftea una caña (`I`, y `1`-`4` para cogerla) y pulsa `E` en un tramo **sin**
   ondas. El contador de pescado destella en azul y la energía **no baja**.
4. Vete a un tramo con ondas y pulsa `E` ahí. El cavernícola echa la caña, sale el
   sedal, y unas veces pica y otras no. Cada intento cuesta 2 de energía y un uso.
5. Sube a la hierba, a una casilla del agua, y prueba otra vez. No pasa nada: se
   pesca con los pies en la arena.
6. Ponte en una esquina del campo, en la arena. Funciona igual — la esquina no es
   un caso aparte.
7. Cánsate talando hasta que la barra se ponga roja, y vete a pescar. **Eso sí
   funciona**, y es lo que hace del cansancio un cambio de plan.


## Ficheros al terminar

**`scripts/shoals.gd`**

```gdscript
extends Node2D

## Where the fish are, drawn as rings spreading on the water.
##
## Drawn rather than sprited because a shoal is not a shape, it is a movement —
## and because this is the one thing on screen that has to say "something is alive
## under there" without ever showing a fish. It is also what stops fishing from
## being a key you press anywhere along the bank: the river tells you where.

## Seconds a ring takes to spread out and fade, how many are spreading at once,
## and how far they get.
const PERIOD := 2.4
const RINGS := 3
const REACH := 11.0

const TONE := Color(0.80, 0.91, 0.96)

var _spots: Array[Vector2] = []
var _time := 0.0


func show_spots(spots: Array) -> void:
	_spots.assign(spots)
	set_process(not _spots.is_empty())
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in _spots.size():
		for ring in RINGS:
			# Stagger by ring so each shoal always has one ring on its way out,
			# and by shoal so the whole river does not pulse in time.
			var age := fmod(_time / PERIOD + float(ring) / RINGS + i * 0.37, 1.0)
			draw_arc(_spots[i], REACH * age, 0.0, TAU, 16,
				Color(TONE, (1.0 - age) * 0.5), 1.0)
```

**`tools/make_icons.py`**

```python
#!/usr/bin/env python3
"""Draws the icons that no generated image gave us, into assets/ui/.

The other three counters came out of `import_art.py icons`, and three of the four
tools out of `import_art.py tool_icons`. The fish and the fishing rod are here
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
    "c": (176, 148, 118, 255),   # the line
    "f": (132, 116, 100, 255),   # the float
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

ICONS = [("icon_fish", FISH, PALETTE), ("icon_rod", ROD, TOOL_PALETTE)]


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
```


**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you carry, what you have left in you,
## where the day is, and what is in your hands.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN := Color(2.0, 1.8, 0.6)
const MISS := Color(0.45, 0.60, 0.85)
const SHORT := Color(2.0, 0.6, 0.5)

@onready var _counts := {
	&"wood": $Panel/Box/Counters/Wood/Count,
	&"stone": $Panel/Box/Counters/Stone/Count,
	&"herb": $Panel/Box/Counters/Herb/Count,
	&"fish": $Panel/Box/Counters/Fish/Count,
}
@onready var _energy: EnergyBar = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Slots
@onready var _fade: ColorRect = $Fade


func _ready() -> void:
	_hotbar.tool_picked.connect(tool_picked.emit)


func show_amount(resource: StringName, amount: int) -> void:
	_flash(_counts[resource], GAIN)
	_counts[resource].text = str(amount)


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	_energy.deny()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
func deny_materials() -> void:
	for resource in _counts:
		_flash(_counts[resource], SHORT)


## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	_flash(_counts[&"fish"], MISS)


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day


func show_tools(tools: Dictionary, held: int) -> void:
	_hotbar.show_tools(tools, held)


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)


## Flashes a label back down from `tone`. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
func _flash(label: Label, tone: Color) -> void:
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(tone)
```

**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The workshop: who you are, what you carry, and what you can make of it.
##
## One screen rather than three, because a character sheet, an inventory and a
## crafting bench all answer the same question — what have I got. It stops the
## world while it is open, like the quit dialog, and for the same reason: reading
## a list is not something to do while the day turns.
##
## The four recipe rows are built here rather than laid out in the scene, so
## `Toolkit.KINDS` decides how many there are.

signal craft_requested(kind: int)
signal tool_picked(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
}
@onready var _shelter: Label = $Center/Panel/Box/Columns/Bench/Shelter
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _recipes: VBoxContainer = $Center/Panel/Box/Columns/Bench/Recipes
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close

var _buttons := {}  # Toolkit kind -> Button
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	for kind in Toolkit.KINDS:
		_recipes.add_child(_build_recipe(kind))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	# Focus the first thing you could actually make, so the keyboard works
	# without reaching for the mouse. Nothing to make: nothing to focus.
	for kind in _buttons:
		if not _buttons[kind].disabled:
			_buttons[kind].grab_focus()
			return
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, house: House) -> void:
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	_shelter.text = _shelter_text(house)
	for kind in _buttons:
		# Greyed either because the bag is short, or because the one you carry is
		# already as good as new: a worn tool and a fresh one of the same kind is
		# not a choice worth having, so making one you own renews it instead.
		_buttons[kind].disabled = (not Toolkit.affordable(carried, kind)
			or tools.get(kind, 0) >= Toolkit.KINDS[kind]["uses"])


## What building the shelter would cost you next. The workshop is where you come
## to ask what you can afford, and a house you have to guess the price of is a
## house nobody builds.
static func _shelter_text(house: House) -> String:
	var stage := House.FLOOR if not house else house.next_stage()
	if stage == House.DONE:
		return "Terminado. Duerme dentro."
	return "%s: %s" % [House.STAGES[stage]["name"],
		Toolkit.bill(House.STAGES[stage]["costs"])]


func _build_recipe(kind: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var icon := ToolSlot.new()
	icon.kind = kind
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	title.text = Toolkit.KINDS[kind]["name"]
	var cost := Label.new()
	cost.text = Toolkit.cost_text(kind)
	cost.modulate = COST_TONE
	text.add_child(title)
	text.add_child(cost)
	row.add_child(text)

	var button := Button.new()
	button.text = "Crear"
	button.custom_minimum_size.x = 52.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# `bind` is what lets four identical buttons share one handler: each carries
	# the kind it is for, so nothing has to work out which row was pressed.
	button.pressed.connect(craft_requested.emit.bind(kind))
	row.add_child(button)
	_buttons[kind] = button

	return row
```

**`scripts/instructions.gd`**

```gdscript
extends CanvasLayer

## The keys, from the menu. A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el campo"],
	["Espacio / Intro", "Plantar en la casilla que pisas"],
	["E / F", "Talar, romper o recoger lo que hay en ella"],
	["1 - 4", "Coger o dejar una herramienta de la barra"],
	["E / F", "Con la caña en la orilla, pescar donde burbujea"],
	["B", "Construir el refugio, una fase cada vez"],
	["R", "Dormir hasta el amanecer"],
	["I / C", "Abrir el taller: personaje, mochila y crafteo"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
]

const KEY_TONE := Color(1.00, 0.87, 0.55)

@onready var _table: GridContainer = $Center/Panel/Box/Table
@onready var _back: Button = $Center/Panel/Box/Back

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_back.pressed.connect(close)
	for row in KEYS:
		var key := Label.new()
		key.text = row[0]
		key.modulate = KEY_TONE
		_table.add_child(key)
		var what := Label.new()
		what.text = row[1]
		_table.add_child(what)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Remember what had the keyboard, so closing this hands it back rather than
	# leaving the menu with nothing selected.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_back.grab_focus()


func close() -> void:
	visible = false
	if _was_focused:
		_was_focused.grab_focus()
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Builds the single stage and handles planting, gathering, energy, the day, and
## what you have made and carry.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")
const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const TILLED := preload("res://assets/tile_tilled.png")
const WATER := preload("res://assets/tile_water.png")
const FOREST := preload("res://assets/tile_forest.png")
const SHORE := preload("res://assets/tile_shore.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")
const HUT_FLOOR := preload("res://assets/tile_hut_floor.png")

## Roughly what fraction of the field grows flowers, as a percentage.
const FLOWER_CHANCE := 12

## Roughly what fraction of the field each prop covers, as a percentage. They
## come out of one number rather than a roll each, so these add up: about a
## seventh of the field starts with something standing on it, which leaves
## enough clear grass between them to actually farm.
const SCATTER := {
	Harvestable.TREE: 4,
	Harvestable.ORE: 3,
	Harvestable.BUSH: 4,
	Harvestable.WOOD: 2,
	Harvestable.STONE: 2,
}

## Cells around the player's starting spot left clear, so the game does not
## begin with a tree drawn on top of you.
const CLEARING := 3

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What pushing a seed into the soil takes out of you.
const PLANT_ENERGY := 2

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night in the open leaves you with, against a roof's full hundred. It is
## generous on purpose - the point is that sleeping rough is worse than a house,
## not that you can be trapped without one.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
## One number rather than two, because there is nowhere left to cast that is merely
## worse: no ripples, no cast.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is exactly the far row of fish - so both rows of river are within reach
## and nothing beyond them is.
const SHOAL_REACH := 2

## Which of the border's rings hold fish, and roughly what fraction of them does,
## as a percentage. The two nearest rings only: a shoal you cannot reach from the
## bank would be a promise the river does not keep.
##
## The fraction is low on purpose. Now that the ripples are the whole permission,
## they have to be somewhere rather than everywhere: at this rate each side of the
## field gets three or four patches with clear water between them, so walking the
## bank to find one is part of fishing.
const SHOAL_RINGS := [2, 3]
const SHOAL_CHANCE := 4

## The farmable field.
const GRID_SIZE := Vector2i(40, 40)

## The border read as a cross-section, one entry per ring outwards from the
## field: the bank the grass ends on, three of river, then the forest.
##
## A table rather than width arithmetic, because the border is a shape and this
## way you can read the shape off in one line. `BORDER` is how many rings that
## is, and the world has no backdrop behind it, so this only has to be wide
## enough to fill the view once the camera stops at its limits.
const RINGS := [SHORE, WATER, WATER, WATER, FOREST_EDGE, FOREST, FOREST, FOREST]
const BORDER := 8

## How many of those rings you can stand on. The bank, and only the bank: the walls
## start one ring out from the field instead of at its edge, which is what lets you
## walk down to the water rather than fish it from the last row of grass. Nothing
## grows or gets built out there - `Grid.in_bounds` still ends at the field - so the
## shore is somewhere you go to do exactly one thing.
const WALKABLE := 1

## How many frames each ring's texture holds. One is a plain tile; more is a
## sheet of transitions, and then which frame to use depends on which way the
## cell faces and on a per-cell roll.
const RING_FRAMES := [24, 1, 1, 1, 24, 1, 1, 1]

## How many wanderings of the same edge each transition sheet carries. One tile
## repeated along a border shows its wobble every 32 pixels and starts to read as
## a frieze; picking between three by cell breaks that up.
const EDGE_VARIANTS := 3

## Which sides of its ring a border cell sits on.
const TOP := 1
const RIGHT := 2
const BOTTOM := 4
const LEFT := 8

## Frame per combination of sides, in the order the transition sheets are
## written: the four straight edges, then the four corners.
const EDGE_FRAME := {
	TOP: 0, RIGHT: 1, BOTTOM: 2, LEFT: 3,
	TOP | LEFT: 4, TOP | RIGHT: 5, BOTTOM | RIGHT: 6, BOTTOM | LEFT: 7,
}

## The forest rings that get real trees, and roughly what fraction of each does,
## as a percentage. Two rings rather than one because a single row lines up and
## reads as a fence; with a second row behind it the Y sort gives the edge some
## depth. And well under 100, because the gaps are what make it woodland.
const TREELINE := [5, 6]
const TREELINE_DENSITY := 55

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _shoals: Node2D = $Shoals

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fishing := {}  # Vector2i -> true, for the water cells that hold fish
var _resting := false


func _ready() -> void:
	_build_ground()
	_build_banks()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_build_props()
	_build_treeline()
	_stand_in_front()
	_build_shoals()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_show_tools()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = Grid.in_bounds(cell, GRID_SIZE)
	_highlight.position = Grid.cell_to_world(cell)
	if _house:
		_house.show_inside(_house.covers(cell))


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return


func _build_ground() -> void:
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			var tile := Sprite2D.new()
			_dress_ground(tile, cell)
			tile.position = Grid.cell_to_world(cell)
			_ground.add_child(tile)
			_tiles[cell] = tile


## Gives a ground tile its texture, and on the two transition rings also the
## frame that faces the right way.
func _dress_ground(tile: Sprite2D, cell: Vector2i) -> void:
	var outside := _depth_outside_field(cell)
	if outside <= 0:
		# Scatter flowers with a hash rather than a pattern, so they land
		# irregularly instead of in visible diagonal stripes.
		var noise := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
		tile.texture = GRASS_FLOWERS if noise < FLOWER_CHANCE else GRASS
		return

	var ring := mini(outside, RINGS.size()) - 1
	tile.texture = RINGS[ring]
	if RING_FRAMES[ring] > 1:
		tile.hframes = RING_FRAMES[ring]
		# The sheet is grouped by which way the edge faces, and within each group
		# by wandering, so the frame is one times the other.
		var noise := absi((cell.x * 15485863) ^ (cell.y * 32452843)) % EDGE_VARIANTS
		tile.frame = EDGE_FRAME[_ring_sides(cell, outside)] * EDGE_VARIANTS + noise


## Which sides of its own ring a border cell is on. A cell on a straight stretch
## is on one; a cell at a corner is on two, which is what picks the corner tile.
func _ring_sides(cell: Vector2i, depth: int) -> int:
	var sides := 0
	if cell.y == -depth:
		sides |= TOP
	if cell.y == GRID_SIZE.y - 1 + depth:
		sides |= BOTTOM
	if cell.x == -depth:
		sides |= LEFT
	if cell.x == GRID_SIZE.x - 1 + depth:
		sides |= RIGHT
	return sides


## How many rings beyond the field's edge a cell sits. Zero or less means
## inside, and how far inside, which is why callers test for `<= 0` rather
## than `== 0`.
func _depth_outside_field(cell: Vector2i) -> int:
	return maxi(
		maxi(-cell.x, cell.x - (GRID_SIZE.x - 1)),
		maxi(-cell.y, cell.y - (GRID_SIZE.y - 1)))


## Rect2 covering the walkable field, in world coordinates.
func _field_rect() -> Rect2:
	var half := Grid.TILE_SIZE * 0.5
	return Rect2(Grid.cell_to_world(Vector2i.ZERO) - half, Vector2(GRID_SIZE) * Grid.TILE_SIZE)


func _build_banks() -> void:
	# Four static walls around the field, rather than a body per border tile. They
	# ring the walkable area rather than the field, so the bank is inside them.
	var field := _field_rect().grow(WALKABLE * Grid.TILE_SIZE.x)
	var thickness := BORDER * Grid.TILE_SIZE.x
	var banks := StaticBody2D.new()
	add_child(banks)
	for rect in [
		Rect2(field.position.x - thickness, field.position.y, thickness, field.size.y),
		Rect2(field.end.x, field.position.y, thickness, field.size.y),
		Rect2(field.position.x - thickness, field.position.y - thickness,
			field.size.x + thickness * 2.0, thickness),
		Rect2(field.position.x - thickness, field.end.y,
			field.size.x + thickness * 2.0, thickness),
	]:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = rect.get_center()
		banks.add_child(collider)


func _build_props() -> void:
	var start := _player_cell()
	for y in GRID_SIZE.y:
		for x in GRID_SIZE.x:
			var cell := Vector2i(x, y)
			if Vector2(cell - start).length() <= CLEARING:
				continue
			var kind := _prop_kind(cell)
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)


## The forest's front row: real trees, so the trunks the field looks out at are
## actual trunks rather than a tile pretending.
##
## They are the same scene the field's trees are, but they never go into
## `_props`, so nothing can work them - which is the whole point, they are
## scenery on ground the banks make unreachable.
func _build_treeline() -> void:
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			if not TREELINE.has(_depth_outside_field(cell)):
				continue
			var noise := absi((cell.x * 68111) ^ (cell.y * 480187)) % 100
			if noise >= TREELINE_DENSITY:
				continue
			var tree := PropScene.instantiate()
			tree.kind = Harvestable.TREE
			# Shove each one well off its cell centre. Half a tile is enough to
			# break the row up; any less and the grid underneath shows through
			# as evenly spaced trunks.
			tree.position = Grid.cell_to_world(cell) + Vector2(
				noise % 17 - 8, (noise * 7) % 13 - 6)
			_entities.add_child(tree)


## The fish, scattered through the two nearest rings of river with the same hash
## trick as the flowers. Fixed per cell rather than rolled, so a stretch of bank
## you learn is a good spot stays a good spot.
func _build_shoals() -> void:
	var spots := []
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			if not SHOAL_RINGS.has(_depth_outside_field(cell)):
				continue
			# Shifted onto positive coordinates before hashing, unlike the flowers,
			# because unlike the flowers this runs *outside* the field: a negative
			# times an odd multiplier, xored and then made positive, is not the same
			# spread as a positive one, and the north bank came out with a quarter as
			# many shoals as the south. Only visible once the ripples decide where
			# you may fish.
			var noise := absi(((cell.x + BORDER) * 45589)
				^ ((cell.y + BORDER) * 196613)) % 100
			if noise >= SHOAL_CHANCE:
				continue
			_fishing[cell] = true
			spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


## Which prop belongs on a cell, or GONE for bare grass.
func _prop_kind(cell: Vector2i) -> int:
	# Same trick as the flowers, with different multipliers so the props do not
	# land on exactly the cells that already grew a flower.
	var noise := absi((cell.x * 15485863) ^ (cell.y * 32452843)) % 100
	var edge := 0
	for kind in SCATTER:
		edge += SCATTER[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell)
	prop.gathered.connect(_on_gathered)
	# Free the cell up again, so you can plant where the tree used to be.
	prop.emptied.connect(func() -> void: _props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _limit_camera() -> void:
	# Stop the camera at the border's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := BORDER * Grid.TILE_SIZE
	var field := _field_rect()
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell) or _props.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)

	await _player.action_hit

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot. If you are on the bank with the rod out,
		# that same key is a cast rather than a wasted press - which is why
		# fishing needed no key of its own.
		if _held == Toolkit.ROD and _on_the_shore(cell):
			_cast(cell)
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	# The one place energy leaves is the one place that can notice you are spent.
	_player.tired = _tired()


## Whether you are standing on the bank: the one ring of border you can walk out
## onto, with your feet on the sand and the water in front of you. Asking the ring
## rather than listing coordinates means the corners come out right for free.
func _on_the_shore(cell: Vector2i) -> bool:
	return _depth_outside_field(cell) == WALKABLE


## Whether any of the river's shoals is within casting distance.
func _shoal_near(cell: Vector2i) -> bool:
	for spot in _fishing:
		if absi(spot.x - cell.x) <= SHOAL_REACH and absi(spot.y - cell.y) <= SHOAL_REACH:
			return true
	return false


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## rings already said where the fish are, so this is a mistake the game can simply
## decline. It still flashes, or a refusal and a dead key would look identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still come
## back with nothing - and that miss has to say something too, for the same reason.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet. Three presses of the same key from bare grass to a roof.
func _on_build_requested() -> void:
	var cell := _player_cell()

	if not _house:
		if not _room_for_house(cell):
			_hud.deny_materials()
			return
		if not _pay_for(House.STAGES[House.FLOOR]):
			return
		_found_house(cell)
		_refresh_craft()
		return

	var stage: int = _house.next_stage()
	# You have to be standing in it. A house you can finish from across the field
	# is a menu entry, not a place.
	if stage == House.DONE or not _house.covers(cell):
		_hud.deny_materials()
		return
	if not _pay_for(House.STAGES[stage]):
		return
	_house.advance()
	_refresh_craft()


## Whether a house centred here would fit: inside the field, and on ground with
## nothing already standing or growing on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not Grid.in_bounds(cell, GRID_SIZE) or _props.has(cell) or _crops.has(cell):
			return false
	return true


func _found_house(centre: Vector2i) -> void:
	_house = House.new()
	_house.origin = centre
	_house.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(_house)
	_stand_in_front()
	for cell in House.footprint(centre):
		_tiles[cell].texture = HUT_FLOOR


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not Toolkit.can_pay(_carried, costs):
		_hud.deny_materials()
		return false
	if not _has_energy(stage["energy"]):
		return false
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(stage["energy"])
	return true


## Sleeps until dawn. Under a finished roof that is a full night; anywhere else it
## is a night on the ground, which is worth less but is never worth nothing - the
## whole point is that you cannot get stuck without a house.
func _on_rest_requested() -> void:
	# The blink is awaited, so guard against lying down twice while it plays.
	if _resting:
		return
	_resting = true

	var indoors := _house != null and _house.finished() and _house.covers(_player_cell())
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func _helping_tool(prop_kind: int) -> int:
	if _tools.get(_held, 0) <= 0:
		return Toolkit.NONE
	return _held if Toolkit.KINDS[_held]["helps"] == prop_kind else Toolkit.NONE


## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _tools.has(kind):
		return
	_held = Toolkit.NONE if _held == kind else kind
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_tools[kind] -= 1
	if _tools[kind] <= 0:
		_tools.erase(kind)
		if _held == kind:
			_held = Toolkit.NONE
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not Toolkit.affordable(_carried, kind):
		return

	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])

	# Making one you already carry leaves it as good as new instead of handing
	# you a second: two axes of different wear in the same pair of hands is not a
	# decision worth having.
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_held = kind

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
```

**`scenes/hud.tscn`**

```
[gd_scene load_steps=9 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Panel" type="PanelContainer" parent="."]
offset_left = 4.0
offset_top = 4.0
offset_right = 4.0
offset_bottom = 4.0

[node name="Box" type="VBoxContainer" parent="Panel"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Counters" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Fish"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 7)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Clock" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -4.0
offset_top = 4.0
offset_right = -4.0
offset_bottom = 4.0
grow_horizontal = 0

[node name="Box" type="HBoxContainer" parent="Clock"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Dial" type="Control" parent="Clock/Box"]
custom_minimum_size = Vector2(32, 32)
layout_mode = 2
script = ExtResource("6_dial")

[node name="Text" type="VBoxContainer" parent="Clock/Box"]
layout_mode = 2
theme_override_constants/separation = 2
alignment = 1

[node name="Day" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Día 1"

[node name="Moment" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Amanecer"

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_top = -4.0
offset_bottom = -4.0
grow_horizontal = 2
grow_vertical = 0

[node name="Slots" type="HBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```

**`scenes/craft_menu.tscn`**

```
[gd_scene load_steps=10 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]

[sub_resource type="AtlasTexture" id="AtlasTexture_portrait"]
atlas = ExtResource("4_player")
region = Rect2(0, 0, 24, 36)

[node name="CraftMenu" type="CanvasLayer"]
layer = 9
process_mode = 3
script = ExtResource("1_craft")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Center" type="CenterContainer" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Panel" type="PanelContainer" parent="Center"]
layout_mode = 2

[node name="Box" type="VBoxContainer" parent="Center/Panel"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Title" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_font_sizes/font_size = 14
text = "Taller"
horizontal_alignment = 1

[node name="Columns" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 16
alignment = 1

[node name="Who" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Cavernícola"

[node name="Portrait" type="TextureRect" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(48, 72)
layout_mode = 2
texture = SubResource("AtlasTexture_portrait")
expand_mode = 1
stretch_mode = 5

[node name="Day" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Día 1"

[node name="Energy" type="Control" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(72, 7)
layout_mode = 2
script = ExtResource("3_energy")

[node name="Bag" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Mochila"

[node name="Counters" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Wood" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
layout_mode = 2
texture = ExtResource("5_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
layout_mode = 2
text = "madera"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
layout_mode = 2
texture = ExtResource("6_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
layout_mode = 2
text = "piedra"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
layout_mode = 2
texture = ExtResource("7_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
layout_mode = 2
text = "hierba"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
layout_mode = 2
text = "pescado"
vertical_alignment = 1

[node name="ToolsHeading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Herramientas"

[node name="Tools" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("2_row")

[node name="Bench" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Crafteo"

[node name="Recipes" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="ShelterHeading" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Refugio"

[node name="Shelter" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Sin empezar"

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hint" type="Label" parent="Center/Panel/Box/Footer"]
layout_mode = 2
size_flags_horizontal = 3
text = "1-4 coge una herramienta. Craftear una que ya llevas la deja nueva."
vertical_alignment = 1

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```

**`scenes/main.tscn`**

```
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" uid="uid://br8dkad2hgwt0" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Highlight" type="Node2D" parent="." unique_id=1404450633]
script = ExtResource("2_highlight")

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]
```

## Y ahora qué

Ya hay pescado crudo en la mochila y una casa donde ponerlo, y la hoguera sigue
siendo la única de las cuatro herramientas que no hace nada. Eso ya no es un
hueco: es una frase a medio terminar.

- **Cocinar y comer.** Pescado + hoguera = algo que recupera energía sin perder un
  día durmiendo. Es la pieza que convierte el pescado en comida y la hoguera en un
  mueble, y le falta un gesto propio: sería el primero que no va contra una
  casilla sino contra algo que llevas encima.
- **Que las paredes empujen.** Con un `StaticBody2D` por tramo y la puerta
  abierta, la casa pasa de dibujo a sitio. Lo que hay que resolver antes es qué le
  pasa a la casilla activa cuando ya no puedes pisar donde apuntas.
- **Guardar la partida.** Ahora sí duele cerrar: hay una casa. `_carried`,
  `_tools`, `_energy`, el día, y el `origin` y las fases de la casa. Ocho valores
  y un `JSON`.

