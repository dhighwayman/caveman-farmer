# 31. El suelo, de dos caras

Hasta ahora cada zona era **una casilla** de 32x32 repetida, más un salpicado de
casillas de la zona vecina cerca de las fronteras y unas flores en la llanada.
Se nota: la llanada parece papel pintado, porque lo es.

En esta lección cada zona pasa a tener **dos caras** —hierba rala y hierba
espesa, hojarasca y musgo, piedra y nieve— y el suelo se reparte entre ellas en
manchas: claros, calvas y caminos pelados. Ningún trozo de la llanada se parece a
otro, y no se guarda nada.

## El arte: un tileset de PixelLab por zona

La herramienta de tilesets de PixelLab pide dos descripciones, la cara de abajo
(*lower*) y la de arriba (*upper*), y dibuja **todas las formas** en que una
puede quedar contra la otra. Cada zona lleva la cara pobre abajo y la rica
arriba:

| Zona | Abajo | Arriba |
| --- | --- | --- |
| llanada | hierba rala con calvas de tierra | pradera espesa |
| bosque | tierra oscura con hojarasca | musgo con helechos |
| cantera | grava suelta | lajas de roca agrietada |
| cumbres | suelo pedregoso | nieve honda |
| páramo | tierra seca agrietada | brezo seco |
| marisma | barro con charcos | hierba de marisma |
| ciénaga | turba negra | musgo esponjoso |
| playa y vado | arena mojada | arena seca |

Descárgalo en **formato Godot**: un PNG de 768x256 que guardas en
`art_src/pixellab/tilesets/`. Y pásalo a `assets/` con:

```bash
python3 tools/pixellab.py tileset art_src/pixellab/tilesets/tileset_plain.png tileset_plain.png
```

Lo único que hace es comprobar el tamaño y copiarlo. Pero esa comprobación vale
lo suyo: la tabla del código da por hecho que hay doce piezas de 64 por fila y
cuatro filas. Un tileset con otra disposición pondría cada borde en el sitio
equivocado, y sin quejarse.

Haz lo mismo con los otros siete: `tileset_forest`, `tileset_quarry`,
`tileset_snow`, `tileset_badland`, `tileset_marsh`, `tileset_bog` y
`tileset_beach`.

## Cuarenta y siete piezas, y la tabla que las nombra

Ábrelo y verás tres bloques: islas, pasillos, agujeros, esquinas por dentro y
por fuera. Es la plantilla **blob** de Godot. Cada pieza es lo que dibuja una
parcela de cara rica según cuáles de sus **ocho vecinas** son también ricas.

Ocho vecinas son 256 combinaciones, pero muchas se dibujan igual. Una vecina en
diagonal solo cambia algo si también lo son las dos de los lados que la tocan:
si tienes tierra al norte, la esquina noreste ya está tapada por el borde de
arriba. Al quitar las esquinas que no cuentan, quedan 47, y `BLOB` dice dónde
está cada una:

```gdscript
const BLOB := {
	0: 36, 1: 24, 4: 37, 5: 25, 7: 44, 16: 0, 17: 12, 20: 1, 21: 13, 23: 28,
	...
}
```

La clave es la máscara (un bit por vecina, empezando por el norte y en el
sentido del reloj) y el valor es el sitio de la pieza en el PNG. Esa tabla **se
leyó del dibujo**: un script miró cada pieza en su centro, en el medio de sus
cuatro lados y en sus cuatro esquinas, y apuntó cuáles eran de cara rica.

Al leerla salieron dos sorpresas:

- PixelLab dibuja **tres piezas enteras de cara rica**. Sirven de variantes:
  `SOLID` elige una por parcela, para que un prado espeso no sea una misma
  pieza repetida.
- Y le faltan dos, la 119 y la 221: las de **dos muescas en esquinas
  opuestas**, que solo hacen falta donde se cruzan cuatro manchas. Para esas
  se usa el truco de la sección siguiente.

## Una casilla es un cuarto de pieza

Las piezas de PixelLab miden 64 píxeles y una casilla del juego, 32. En vez de
escalar nada, que haría titilar el suelo, se agrupan las casillas de dos en dos
en **parcelas**. La parcela decide qué pieza le toca, y cada una de sus cuatro
casillas dibuja **su cuarto**.

Eso arregla además lo de las dos piezas que faltan. Un cuarto solo enseña su
esquina y los dos lados que la tocan. Así que, para el cuarto noroeste de una
pieza 119, vale cualquier pieza que coincida en el norte, el oeste y el
noroeste. Se ponen las otras cinco vecinas como ricas y esa pieza sí existe.

## Qué parcelas son ricas: tres ondas

Lo que decide si una parcela lleva la cara rica es **ruido suave**: una tirada
cada pocas parcelas y una transición suave entre una y otra, en las dos
direcciones. Es la misma idea que `_wave`, que da las curvas al río, pero en dos
dimensiones.

Hay tres ondas, y cada una está por algo distinto:

```gdscript
const LUMPS := [Vector3(14.0, 0.5, 3571.0), Vector3(5.0, 0.32, 1543.0),
	Vector3(2.0, 0.18, 7919.0)]
```

- **La ancha** (14 parcelas, que son 28 casillas) hace que un extremo de la
  llanada sea frondoso y el otro esté gastado. Por ella, dos sitios de la misma
  zona no se parecen.
- **La media** tiene el tamaño de un claro.
- **La fina** desordena los bordes, para que un claro no salga redondo.

Cada zona tiene su columna `lush` en `World.ZONES`, que es el corte: una
parcela es rica si su suma queda por debajo. Por eso el páramo (42) es casi
todo calvas y las cumbres (62) casi todo nieve.

Ojo, que **no es un porcentaje**. Al sumar tres ondas, los valores se amontonan
en el medio: con 50 queda mitad y mitad, pero cinco puntos más o menos mueven
mucho. Con 42 sale menos de un tercio de cara rica, con 58 siete décimas y con
62 cuatro quintos.

## Lo que se recuerda: nada, salvo una libreta

Cada casilla pregunta por nueve parcelas, la suya y las ocho de alrededor, y
cada parcela son doce tiradas. Hecho así, cada vez que se redibuja el suelo se
pasaba de 22 ms a 41, y eso ocurre **cada vez que cruzas una casilla**.

`_bare` es un diccionario donde se apunta lo que ya se calculó. No es *estado*:
es la respuesta de una función pura, que se podría tirar en cualquier momento y
volver a calcular igual. Además tiene un tope, porque el mundo tiene unas 150
parcelas por lado. Con ella, el redibujado tarda 24 ms.

## `ground_of` devuelve un trozo de imagen

Antes `ground_of` devolvía `[textura, fotograma, fotogramas]` y `ground.gd`
calculaba de qué tira sacar cada fotograma. Ahora devuelve `[textura, región]`:
los 32 píxeles exactos de esa imagen que van en la casilla. Da igual si es un
cuarto de pieza, un fotograma de una orilla o una casilla suelta de agua.
`ground.gd` ya no necesita saber de qué tipo es, y se queda con una sola
llamada:

```gdscript
var ground: Array = World.ground_of(cell)
draw_texture_rect_region(ground[0], Rect2(at, Grid.TILE_SIZE), ground[1])
```

El agua y la fronda siguen siendo una sola casilla. Como no se pisan, nadie las
mira tanto como para notar que se repiten. Distinguirlas no necesita una
columna: una imagen de 32x32 es una casilla.

Las flores de la llanada desaparecen. Eran una casilla de las de antes, y entre
las nuevas se veía como un sello pegado. Volverán como **adornos** encima del
suelo.

## Compruébalo

1. Pulsa F5. La llanada tiene zonas de hierba espesa, claros de tierra y
   caminos pelados, con un borde que sigue la forma de la mancha.
2. Anda un buen rato hacia el sur. La llanada se va gastando hasta llegar al
   páramo, que es casi todo tierra agrietada.
3. Sube al norte, al bosque: hojarasca oscura con manchas de musgo. Y más
   arriba, nieve con la piedra asomando.
4. Da media vuelta y vuelve. Las manchas están **en el mismo sitio**, porque
   salen de la casilla y no del azar.
5. Anda deprisa por la llanada. No hay tirones al cruzar casillas.

## Ficheros al terminar

**`scripts/world.gd`**

```gdscript
class_name World
extends RefCounted

## The map: thirteen zones over 280 by 280 cells, and not one cell of it a node.
##
## The old field was 40x40 and was built in `_ready()`: a `Sprite2D` per tile and
## a node per prop. Fifty times the area is 78400 tiles and some eleven thousand
## props, which is not a bigger loop - it is a different design. So the world
## stopped being *built* and became something you can *ask*:
##
## - `ZONES` is the table. What a zone is called, what it is made of, whether you
##   can stand on it, sow it or fish it, and what grows there. Adding a zone is a
##   row, exactly like a prop, a tool or a moment of the day.
## - The geography is a **function**. `zone_at` works the answer out from a
##   handful of numbers - where the coast is, where the river runs, where the snow
##   starts - so nothing is generated up front, nothing is stored and nothing has
##   to be saved. Walking east for ten minutes costs no more memory than standing
##   still.
##
## Everything else follows from that. The ground is drawn from what the camera can
## see (`ground.gd`), the props and the walls exist only around you (`main.gd`),
## and both of them are free to forget, because asking again gives the same answer
## for ever. The one thing that is remembered is what *you* changed, which is a
## dictionary of the handful of cells you have actually touched.

## The grounds you walk on, one tileset each, from PixelLab (`pixellab.py
## tileset`). Each holds two faces of the same place - sparse grass and thick, leaf
## litter and moss, wet sand and dry - and every way one can sit against the other,
## which is what lets a zone be patchy rather than one tile repeated: see `BLOB`.
const PLAIN := preload("res://assets/tileset_plain.png")
const FOREST := preload("res://assets/tileset_forest.png")
const QUARRY := preload("res://assets/tileset_quarry.png")
const SNOWS := preload("res://assets/tileset_snow.png")
const BADLAND := preload("res://assets/tileset_badland.png")
const MARSHES := preload("res://assets/tileset_marsh.png")
const BOGS := preload("res://assets/tileset_bog.png")
const BEACH_SAND := preload("res://assets/tileset_beach.png")

## The water and the deep forest are still one tile each: nobody walks on them, so
## nobody looks at them long enough to see them repeat.
const WATER := preload("res://assets/tile_water.png")
const SEA := preload("res://assets/tile_sea.png")
const CANOPY := preload("res://assets/tile_forest.png")

## The three transition strips, each eight edges by three wanderings. Which one a
## bank uses depends on what is lapping at it: the river and the ponds share one,
## the open sea has its own because its water is a different tile, and the deep
## forest gets the canopy fringe. Built by `import_art.py edges` out of the tiles
## either side of them, which is what makes them line up to the pixel.
const SHORE := preload("res://assets/tile_shore.png")
const COAST := preload("res://assets/tile_coast.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")

## How many frames those strips hold: four straight edges and four corners, each
## drawn three ways so a long bank does not repeat every 32 pixels.
const EDGE_FRAMES := 24
const EDGE_VARIANTS := 3

const LLANADA := 0
const BOSQUE := 1
const CANTERA := 2
const CUMBRES := 3
const PARAMO := 4
const MARISMA := 5
const CIENAGA := 6
const PLAYA := 7
const VADO := 8
const RIO := 9
const MAR := 10
const POZA := 11
const FRONDA := 12

## Everything the zones differ in.
##
## `ground` is what it is made of: a tileset of two faces, or one plain tile for
## the places you never stand in. `lush` is how much of a tileset's ground wears
## its rich face - thick grass rather than bare earth, snow rather than stone, moss
## rather than leaf litter - and it is a column because it is most of what makes
## the snowfield a snowfield and the badland bare. It is not quite a percentage:
## 50 is half and half, but three waves added together bunch up in the middle, so
## the ends come fast - 42 is under a third rich, 58 is seven tenths, 62 four
## fifths. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
##
## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
##
## `music` is which of the five beds plays there. Five for thirteen zones, because
## thirteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline and the badland are all
## the same kind of empty.
##
## `chart` is the one pixel it gets on the map, and it is a column rather than a
## palette somewhere in `chart.gd` for the reason every other column is here: a
## zone you add is a row, and a zone that exists but has no colour on the map is a
## hole in it.
##
## `note` is the line the notice shows the first time you stand in it, and it does
## *not* begin with the zone's name: the notice draws `name` above it as a
## heading, so a line that named the place again would say it twice. Empty for
## water and for the deep forest, because you never stand in those.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 4, Harvestable.ORE: 3,
			Harvestable.BUSH: 4, Harvestable.WOOD: 2, Harvestable.STONE: 2},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.47, 0.63, 0.31),
		"note": "Tierra blanda y abierta: aquí se puede sembrar.",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 24, Harvestable.WOOD: 7,
			Harvestable.BUSH: 5},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.21, 0.38, 0.21),
		"note": "Aquí hay más madera que en toda la llanada.",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 20, Harvestable.STONE: 12},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"note": "Piedra a la vista por todas partes.",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 9, Harvestable.STONE: 6},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.89, 0.91, 0.95),
		"note": "Hace frío, y la roca asoma entre la nieve.",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.60, 0.46, 0.31),
		"note": "Aquí no crece nada, pero la tierra está partida.",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 14, Harvestable.WOOD: 3},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.44, 0.50, 0.38),
		"note": "Barro blando, matas por todas partes y pozas.",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 12},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.24, 0.26, 0.20),
		"note": "Turba negra y agua quieta. Aquí no me quedo.",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 2},
		"step": &"paso_arena", "music": &"agua", "chart": Color(0.83, 0.75, 0.53),
		"note": "El mar abierto empieza aquí.",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura", "chart": Color(0.71, 0.66, 0.51),
		"note": "Piedras que asoman: por aquí se cruza el río sin mojarse.",
	},
	RIO: {
		"name": "el río", "ground": WATER, "lush": 0, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.29, 0.49, 0.63), "note": "",
	},
	MAR: {
		"name": "el mar", "ground": SEA, "lush": 0, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.12, 0.27, 0.45), "note": "",
	},
	POZA: {
		"name": "la poza", "ground": WATER, "lush": 0, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.31, 0.46, 0.56), "note": "",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba", "music": &"bosque", "chart": Color(0.12, 0.22, 0.14), "note": "",
	},
}

## The whole world, in cells. Fifty times the old field's 40x40, near enough:
## 78400 against 1600.
const SIZE := Vector2i(280, 280)

## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is deep forest to the north, west and south, and open sea to the east.
const BORDER := 8

## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`; the beach is
## the last `BEACH` cells of land before it. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248
const COAST_SWING := 9
const BEACH := 4
const BEACH_SWING := 3
const RIVER_Y := 118
const RIVER_SWING := 13
const RIVER_HALF := 2
const MOUTH_HALF := 6
const SNOW_Y := 24
const SNOW_SWING := 6
const PARAMO_Y := 238
const PARAMO_SWING := 9
const BOSQUE_X := 140

## Where the river is shallow enough to walk. Each entry is a stretch of `x`, and
## there are two of them: one within sight of where you start, because a river
## that separates the plain from the forest has to be crossable before you own
## anything, and one far east for when you are coming back from the quarry.
##
## The rest of the river is a wall with two doors in it - until you learn to lay a
## bridge, which is `bridge.gd`.
const FORDS := [Vector2i(86, 92), Vector2i(188, 194)]

## The marsh: the delta the river leaves where it meets the sea, and how many of
## its cells are standing water rather than mud.
const MARISMA_X := 196
const MARISMA_DEPTH := 46
const POZA_CHANCE := 12

## The peat bog, which is simply somewhere rather than something the coast and the
## river imply - so unlike everything else here it is a shape rather than a rule.
##
## An ellipse with a wobbling edge and not a rectangle, and that is a lesson the
## map taught rather than the ground. On the ground the boundary dither hides a
## straight edge well enough that nobody notices; seen from above at one pixel per
## two cells, a perfect box is the one thing in the whole world that looks drawn
## by a machine.
const CIENAGA_AT := Vector2i(34, 48)
const CIENAGA_SIZE := Vector2(26.0, 18.0)
const CIENAGA_WOBBLE := 0.22

## Where you wake up on the first morning: in the plain, a few steps south of the
## first ford, so the river and the way across it are both the first things you
## see.
const START := Vector2i(89, 178)

## Added to a cell before it is hashed. Every scatter in the game is a hash of the
## coordinates, and a negative times an odd multiplier does not spread the same
## way a positive one does - the old border came out with a quarter as many shoals
## on its north bank as on its south for exactly this reason. The world now has
## cells outside itself, so every hash shifts first.
const SHIFT := 1024

## Which frame of a transition strip faces which way, for all sixteen ways water
## can surround a cell. The strips hold four straight edges and four corners, so a
## spit of land with water on three sides borrows the corner that turns its back
## on the open side. Index is the mask below; the frame is the group, and the
## wandering within it is picked per cell.
const TOP := 1
const RIGHT := 2
const BOTTOM := 4
const LEFT := 8
## The four orthogonal steps. `AROUND` is the eight, and the two are not
## interchangeable: a mask of which sides have a bank wants all eight, and a
## distance to a frontier wants only the four that are actually one cell away.
const SIDES := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Which tile of a tileset goes where, by which of its eight neighbours wear the
## same rich face.
##
## The mask is one bit per neighbour, clockwise from the north: N 1, NE 2, E 4,
## SE 8, S 16, SW 32, W 64, NW 128. A corner only counts when both of the sides
## beside it do, because a diagonal neighbour you do not share a side with changes
## nothing you can see - that is what brings 256 masks down to the 47 a "blob"
## tileset draws. The value is the tile's place in PixelLab's Godot layout, twelve
## to a row, and it was read off the art rather than off a template: each tile
## sampled at its centre, its four sides and its four corners.
##
## Two are missing. PixelLab's layout spends three places on solid rich ground and
## none on 119 and 221, the two with notches in opposite corners, and they are
## rare enough - a crossroads of four patches - that they are built out of
## quarters of other tiles instead. See `_tile_for`.
const BLOB := {
	0: 36, 1: 24, 4: 37, 5: 25, 7: 44, 16: 0, 17: 12, 20: 1, 21: 13, 23: 28,
	28: 8, 29: 16, 31: 20, 64: 39, 65: 27, 68: 38, 69: 26, 71: 41, 80: 3,
	81: 15, 84: 2, 85: 14, 87: 7, 92: 5, 93: 43, 95: 32, 112: 11, 113: 19,
	116: 6, 117: 40, 124: 10, 125: 9, 127: 17, 193: 47, 197: 42, 199: 45,
	209: 31, 213: 4, 215: 46, 223: 29, 241: 35, 245: 23, 247: 30, 253: 18,
}
## The three places that are all rich face, picked between per patch so a field
## of thick grass is not one tile; and the one that is all poor face.
const SOLID := [21, 33, 34]
const BARE := 22
const BLOB_TILE := 64
const BLOB_ROW := 12

## The eight neighbours in mask order, and which three of them a quarter of a tile
## depends on: the quarter's own corner and the two sides beside it.
const RING := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
const QUARTER_BITS := {
	Vector2i(0, 0): 1 | 64 | 128, Vector2i(1, 0): 1 | 2 | 4,
	Vector2i(0, 1): 16 | 32 | 64, Vector2i(1, 1): 4 | 8 | 16,
}

## How a tileset's two faces are laid out over the ground, in patches.
##
## A patch is two cells by two, because PixelLab draws its tiles at 64 pixels and a
## cell is 32: each cell is one quarter of its patch's tile, which is also why
## nothing here is ever scaled. Which face a patch wears is three waves of
## smoothed noise laid over each other, and they are three for different reasons.
## The widest is what makes one end of the plain lush and the other worn, so two
## stretches of the same zone do not look alike; the middle one is the size of a
## clearing; the finest roughens the edges so that a clearing is not a circle.
const LUMPS := [Vector3(14.0, 0.5, 3571.0), Vector3(5.0, 0.32, 1543.0),
	Vector3(2.0, 0.18, 7919.0)]


## Which zone a cell belongs to.
##
## The one function the whole map comes out of, and it reads top to bottom like a
## description of the place: the sea first, because it is the one thing that
## carries on past the edge of the world, then everything outside, then the river,
## which cuts the land in two before the land is asked what it is.
static func zone_at(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		return FRONDA

	# The river, taken before the beach so that it runs through it and out.
	var centre := RIVER_Y + roundi(_wave(cell.x, 7, 38) * RIVER_SWING)
	var half := RIVER_HALF + roundi((MOUTH_HALF - RIVER_HALF)
		* float(cell.x) / float(coast))
	if absi(cell.y - centre) <= half:
		for ford in FORDS:
			if cell.x >= ford.x and cell.x < ford.y:
				return VADO
		return RIO

	if cell.x >= coast - BEACH - roundi(_wave(cell.y, 29, 21) * BEACH_SWING):
		return PLAYA

	if cell.y < centre:
		if cell.y < SNOW_Y + roundi(_wave(cell.x, 23, 30) * SNOW_SWING):
			return CUMBRES
		if _in_cienaga(cell):
			return CIENAGA
		return BOSQUE if cell.x < BOSQUE_X + roundi(_wave(cell.y, 31, 26) * 8) \
			else CANTERA

	if cell.x >= MARISMA_X and cell.y < centre + MARISMA_DEPTH:
		# A pond is a cell of the marsh that happens to be under water, which is
		# why it is decided here with the rest of the geography rather than being
		# a column in the table: the marsh has ponds the way the north has snow.
		# Rolled per pair of cells rather than per cell, so a pond is a pool of
		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Whether a cell is inside the bog. Two waves rather than an angle, because an
## `atan2` per cell is a real cost on a map that asks nineteen thousand of them and
## the wobble does not care where it comes from.
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge


## Whether a cell is part of the world proper, as opposed to the scenery around
## it. Nothing outside is ever reachable, so this is only asked by `zone_at`.
static func inside(cell: Vector2i) -> bool:
	return Grid.in_bounds(cell, SIZE)


## Whether your feet can be there.
static func walkable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["walk"]


## Whether seed takes there. The plain and the marsh, and nowhere else.
static func sowable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["sow"]


## Whether there are fish under it, shoal or no shoal.
static func watery(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["fish"] > 0


## Whether this particular cell of water has a shoal in it.
##
## Fixed per cell rather than rolled, so a stretch of bank you learn is a good
## spot stays a good spot - and worked out on the spot rather than listed, which
## is what lets the sea be as big as it is.
static func has_shoal(cell: Vector2i) -> bool:
	var chance: int = ZONES[zone_at(cell)]["fish"]
	return chance > 0 and roll(cell, 45589) < chance


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	var finds: Dictionary = ZONES[zone_at(cell)]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


## How far off its cell centre a prop is shoved, so a stand of trees does not
## line up on the grid and read as an orchard. Half a tile at most: any more and
## a trunk ends up in the cell next door, where nobody would think to stand.
static func prop_offset(cell: Vector2i) -> Vector2:
	var noise := roll(cell, 68111)
	return Vector2(noise % 17 - 8, (noise * 7) % 13 - 6)


## What a cell is drawn with, as `[texture, region]`: the 32 pixels of which
## picture go there.
##
## Three things happen here. A cell with water against it is drawn with the bank
## tile that faces the right way, which is what gives the river its shore and the
## sea its beach for free. A cell near another zone borrows its neighbour's ground
## now and then, so the boundary between the woods and the quarry is a scatter
## rather than a line - there are a hundred and fifty cells of it and a drawn
## frontier would need a tileset per pair. And everywhere else, the cell is its
## quarter of its patch's tile.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] or zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var strip := _bank_strip(cell, zone)
			var frame: int = EDGE_FRAME[mask] * EDGE_VARIANTS \
				+ roll(cell, 15485863) % EDGE_VARIANTS
			return [strip, Rect2(Vector2(frame, 0) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
		if ZONES[zone]["walk"]:
			zone = _blurred(cell, zone)
	var ground: Texture2D = ZONES[zone]["ground"]
	if ground.get_size() == Grid.TILE_SIZE:
		return [ground, Rect2(Vector2.ZERO, Grid.TILE_SIZE)]
	var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
	var quarter := cell - patch * 2
	var slot := _tile_for(patch, quarter, ZONES[zone]["lush"])
	var at := Vector2(slot % BLOB_ROW, slot / BLOB_ROW) * BLOB_TILE \
		+ Vector2(quarter) * Grid.TILE_SIZE
	return [ground, Rect2(at, Grid.TILE_SIZE)]


## Which tile of the tileset a patch wears, for the quarter of it being drawn.
##
## How rich a patch has to be is the zone of the cell asking, not of the patch, so
## two cells of one patch on either side of a frontier may disagree about it. They
## are on either side of a frontier: the ground changes there anyway.
static func _tile_for(patch: Vector2i, quarter: Vector2i, lush: int) -> int:
	var cut := lush / 100.0
	if _bareness(patch) >= cut:
		return BARE
	var mask := 0
	for i in RING.size():
		if _bareness(patch + RING[i]) < cut:
			mask |= 1 << i
	mask = _blob(mask)
	if mask == 255:
		return SOLID[roll(patch, 2750159) % SOLID.size()]
	if not BLOB.has(mask):
		# One of the two missing tiles. This quarter only shows its own corner and
		# the two sides beside it, so any tile that agrees on those three draws it
		# the same: keep them and fill the rest in rich, which always exists.
		mask = _blob(mask | (255 & ~QUARTER_BITS[quarter]))
		if mask == 255:
			return SOLID[0]
	return BLOB[mask]


## Each corner bit, and the two side bits it needs.
const CORNERS := {2: 1 | 4, 8: 4 | 16, 32: 16 | 64, 128: 64 | 1}


## A mask with every corner cleared that does not have both of its sides.
static func _blob(mask: int) -> int:
	for corner: int in CORNERS:
		if mask & CORNERS[corner] != CORNERS[corner]:
			mask &= ~corner
	return mask


## Every patch's bareness worked out so far. Each cell asks after nine patches,
## its own and the eight round it, and each of those is twelve rolls: asking
## afresh took a screen of ground from 22 ms to 41, paid every time you cross a
## cell. With this it is 24. It is a
## memo and not state: a pure function's answers, which could be thrown away at
## any moment and worked out again the same. It is bounded by the world, a
## hundred and fifty patches square.
static var _bare := {}


## How bare a patch's ground is, from 0 to 1: the three lumps added up. A patch
## wears the rich face when this is under the zone's `lush`.
static func _bareness(patch: Vector2i) -> float:
	if _bare.has(patch):
		return _bare[patch]
	var sum := 0.0
	for lump: Vector3 in LUMPS:
		sum += _smooth(patch, lump.x, int(lump.z)) * lump.y
	_bare[patch] = sum
	return sum


## Value noise: a roll at every `size` patches, eased between in both directions.
static func _smooth(patch: Vector2i, size: float, salt: int) -> float:
	var at := Vector2(patch) / size
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	t = t * t * (Vector2(3.0, 3.0) - 2.0 * t)
	var top := lerpf(roll(low, salt), roll(low + Vector2i(1, 0), salt), t.x)
	var bottom := lerpf(roll(low + Vector2i(0, 1), salt),
		roll(low + Vector2i(1, 1), salt), t.x)
	return lerpf(top, bottom, t.y) / 100.0


## Which bank tile a cell wears: the canopy fringe if it is deep forest, the
## beach if the sea is what is lapping at it, the river bank otherwise.
static func _bank_strip(cell: Vector2i, zone: int) -> Texture2D:
	if zone == FRONDA:
		return FOREST_EDGE
	for step: Vector2i in AROUND:
		if zone_at(cell + step) == MAR:
			return COAST
	return SHORE


## Which sides of a cell have a bank on them, as a mask.
##
## The river and the sea only. The marsh's ponds are water you can fish too, but
## they are puddles in mud, and the bank strips are pebbled sand with grass
## reaching in from the inland side - laid round a one-cell pond in the middle of
## a marsh, that draws a little sandy beach with a lawn on it. A bank belongs to
## something with two sides.
static func _water_around(cell: Vector2i) -> int:
	var mask := 0
	for i in AROUND.size():
		var step: Vector2i = AROUND[i]
		var zone := zone_at(cell + step)
		if zone == RIO or zone == MAR:
			mask |= 1 << i
	return mask


## How far a frontier reaches, and how likely a cell is to wear the neighbouring
## zone's ground at each distance from it. `BLEND[0]` is a cell with a different
## zone right beside it.
##
## The falloff is the whole point, and it is what this did not have. The first
## version borrowed the neighbour's tile with a flat one-in-three chance anywhere
## within two cells, and a constant probability does not read as a gradient - it
## reads as a two-cell band of speckle with a hard edge on both sides, which is
## two hard edges where there was one. Dropping 72, 45, 24, 10, 3 gives the eye
## something it recognises: one ground giving way to another.
##
## Three cells and not five, which is the other half of a lesson learned by
## looking at it: an isolated cell four steps from the frontier does not read as a
## gradient, it reads as a mistake.
const BLEND := [78, 44, 20]

## How different two zones have to look before they stop interleaving at all.
##
## This is the bit that had to be measured rather than guessed, and the number it
## scales by was already in the table: `chart`, the colour a zone gets on the map.
## Two grounds that look alike can trade whole cells and read as one giving way to
## the other; two that do not, cannot. A lone cell of beach sand dropped into the
## middle of green grass is not a fringe, it is a bright orange square, and it
## looks exactly like a bug.
##
## Measured across the frontiers this world actually has: bog against leaves is
## 0.12 apart and marsh against grass 0.15, which want to mix freely; grass
## against sand is 0.44 and snow against leaves is **1.14**, which want a clean
## line and will get a proper edge of their own rather than a dither.
const BLEND_FAR := 0.50

## The zone a cell is drawn as, which near a frontier is often the one next door.
##
## Note that it borrows from the **nearest** differing zone rather than from a
## random direction. That is what aims the gradient: a cell on the plain two steps
## from the wood goes green-dark, not snowy, however close the mountains happen to
## be on the other side.
static func _blurred(cell: Vector2i, zone: int) -> int:
	for distance in BLEND.size():
		var near := _neighbouring_zone(cell, zone, distance + 1)
		if near == zone:
			continue
		# Found the frontier's distance. Whether this particular cell takes the
		# neighbour's ground is a roll at that distance, scaled by how alike the
		# two look - and the roll is the same every time, so a patch you learn
		# stays where it is.
		var chance: float = BLEND[distance] * _kinship(zone, near)
		if roll(cell, 19349663) < chance:
			return near
		return zone
	return zone


## How freely two zones may trade cells, from 1.0 for two that look the same down
## to 0.0 for two that do not.
static func _kinship(a: int, b: int) -> float:
	var one: Color = ZONES[a]["chart"]
	var two: Color = ZONES[b]["chart"]
	var apart := Vector3(one.r - two.r, one.g - two.g, one.b - two.b).length()
	return clampf(1.0 - apart / BLEND_FAR, 0.0, 1.0)


## The nearest zone that is not this one, looked for at exactly `reach` cells out
## in the four directions, or this one if there is none.
##
## Four directions and not eight: a diagonal at reach two is 2.8 cells away, so
## mixing them into one ring would make the falloff lumpy. And they are gathered
## rather than taken first-come, because a corner where three zones meet should
## not always resolve the same way.
static func _neighbouring_zone(cell: Vector2i, zone: int, reach: int) -> int:
	var found: Array[int] = []
	for step: Vector2i in SIDES:
		var other := zone_at(cell + step * reach)
		if other != zone and ZONES[other]["walk"] and not found.has(other):
			found.append(other)
	if found.is_empty():
		return zone
	return found[roll(cell, 4256233) % found.size()]


## A cell's own number from 0 to 99, for whichever scatter `salt` stands for.
## Every "roughly this fraction of the world" in the game comes through here.
static func roll(cell: Vector2i, salt: int) -> int:
	return absi(((cell.x + SHIFT) * salt) ^ ((cell.y + SHIFT) * 196613)) % 100


## A smooth wander between -1 and 1 along one axis: a hashed value every `period`
## cells, eased between them. This is what keeps the river and the coast from
## being straight lines without storing a single point of either.
static func _wave(along: int, seed: int, period: int) -> float:
	var step := floori(float(along) / period)
	var at := float(along - step * period) / period
	at = at * at * (3.0 - 2.0 * at)
	return lerpf(_hash(step, seed), _hash(step + 1, seed), at) * 2.0 - 1.0


static func _hash(i: int, seed: int) -> float:
	return float(absi(((i + SHIFT) * 73856093) ^ (seed * 19349663)) % 1024) / 1024.0
```

**`scripts/ground.gd`**

```gdscript
extends Node2D

## The ground, drawn one screenful at a time.
##
## There used to be a `Sprite2D` for every cell, built in `_ready()`. At 40x40
## that is 3136 nodes and nobody notices; at 280x280 it is ninety-six thousand,
## and the game never gets as far as the first frame.
##
## So the ground is not nodes any more, it is a `_draw`. `World.ground_of` can
## answer what any cell looks like without being asked first, so there is nothing
## to build and nothing to keep: this walks the cells the camera can actually see
## - about six hundred of them - and draws those. Which is the same reasoning the
## highlight, the energy bar and the hut were already drawn under, applied to the
## one thing in the game there is far too much of.
##
## It redraws when the visible rectangle changes and not otherwise, so standing
## still costs nothing and walking costs one redraw every 32 pixels.

## The two tiles that are not geography: what you leave behind when you sow, and
## the floor of the hut. Everything else comes from `World`, which is a function
## of the cell and cannot know about them - so the cells you have *changed* are
## kept here, and there are only ever a handful.
const TILLED := preload("res://assets/tile_tilled.png")
const HUT_FLOOR := preload("res://assets/tile_hut_floor.png")

## How many cells beyond the view to draw. One would do; two means a redraw can
## land a frame late without a bare stripe appearing at the edge of the screen.
const MARGIN := 2

var _changed := {}  # Vector2i -> Texture2D
var _shown := Rect2i()


func _process(_delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()


## Lays soil over a cell, for good. Takes the texture rather than a name because
## the two callers already know which one they mean.
func change(cell: Vector2i, tile: Texture2D) -> void:
	_changed[cell] = tile
	queue_redraw()


func till(cell: Vector2i) -> void:
	change(cell, TILLED)


func lay_floor(cells: Array) -> void:
	for cell in cells:
		_changed[cell] = HUT_FLOOR
	queue_redraw()


## Which cells the camera can see, in cells. The canvas transform is what the
## camera does to the world, so undoing it turns the screen back into a rectangle
## of world - and this node sits at the world origin, so that is the whole sum.
func _in_view() -> Rect2i:
	var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() \
		* get_viewport_rect()
	var from := Grid.world_to_cell(seen.position) - Vector2i.ONE * MARGIN
	var to := Grid.world_to_cell(seen.end) + Vector2i.ONE * MARGIN
	return Rect2i(from, to - from)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var at := Grid.cell_to_world(cell) - half
			var tile: Texture2D = _changed.get(cell)
			if tile:
				draw_texture(tile, at)
				continue
			var ground: Array = World.ground_of(cell)
			draw_texture_rect_region(ground[0],
				Rect2(at, Grid.TILE_SIZE), ground[1])
```

**`tools/pixellab.py`**

```python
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
```
