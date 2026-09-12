# 15. Un mundo cincuenta veces mayor

Hasta aquí el juego cabía en un cuadrado de 40 por 40 casillas rodeado de un
borde de ocho anillos. Esta lección lo cambia por un mundo de 280 por 280 —
cincuenta veces la superficie — repartido en **zonas** que son sitios distintos a
los que ir:

- La **llanada**, que es el campo de antes, donde se siembra.
- Un **río** que corre de oeste a este y desemboca en el **mar**, con su
  **playa** de arena.
- Al otro lado del río, un **bosque** lleno de árboles y una **cantera** llena de
  piedra.
- Y cinco más: las **cumbres** nevadas al norte, el **páramo** agrietado al sur,
  la **marisma** del delta, la **ciénaga** de turba y los **vados** por donde se
  cruza el río.
- Un **puente** que puedes tender tú, donde te convenga, si tienes madera.

Lo importante no es el número. Es que el mundo deja de construirse y pasa a
poderse preguntar, y eso cambia tres ficheros de sitio.

## Por qué no basta con cambiar un número

La tentación es abrir `main.gd`, poner `GRID_SIZE = Vector2i(280, 280)` y
ejecutar. Vamos a hacer la cuenta antes.

La lección 2 creó **un `Sprite2D` por casilla** y las guardó en un diccionario.
Con el borde eso eran 56 por 56, o 3136 nodos, y no se nota. Con 280 por 280 más
el borde son 296 por 296: **87 616 nodos de suelo**. La lección 8 añadió **un
nodo por recurso**, a razón de un séptimo de las casillas: **once mil más**. Y
todos se crean en `_ready()`, antes del primer fotograma.

Godot no se cae, pero tarda decenas de segundos en arrancar y se come cientos de
megas para dibujar, en cada fotograma, seiscientas casillas de las ochenta y ocho
mil. El problema no es que sean muchos nodos: es que **el 99% de ellos no hace
nada nunca**.

Así que el mundo cambia de forma. En vez de una estructura que se construye, es
una **función que responde**:

- ¿Qué zona es la casilla (203, 57)? El bosque.
- ¿Qué hay encima? Un árbol.
- ¿Hay peces debajo? No.

Si eso se puede contestar sin haberlo guardado antes, entonces no hay que
guardarlo: el suelo se dibuja mirando lo que ve la cámara, los recursos existen
como nodos solo a tu alrededor, y lo único que se recuerda es **lo que tú has
cambiado**, que son las pocas casillas que has tocado.

Es exactamente el razonamiento por el que el recuadro de la casilla activa, la
barra de energía y la choza están dibujados en vez de importados, aplicado a lo
único del juego de lo que hay demasiado.

## El mundo como tabla y como función

Crea `scripts/world.gd`. Es el fichero más largo del juego y tiene dos mitades
muy distintas.

### La mitad que es una tabla

`ZONES` es un diccionario con una fila por zona, igual que `Harvestable.KINDS`,
`Toolkit.KINDS`, `Clock.PHASES` y `House.STAGES`. Las columnas son:

| Columna | Qué dice |
| --- | --- |
| `name` | Cómo se llama, para los pensamientos y para depurar |
| `ground` | De qué tile está hecha |
| `walk` | Si puedes poner los pies ahí |
| `sow` | Si la semilla agarra |
| `fish` | Qué porcentaje de sus casillas tiene un banco de peces |
| `finds` | Qué hay repartido por ella, en porcentajes |
| `thought` | Qué piensa el cavernícola la primera vez que la pisa |

Dos columnas merecen un párrafo.

`walk` es la que hace que algo sea **decorado** en vez de recurso. La casilla
activa es la que pisas, así que un árbol en el que no te puedes meter es un árbol
que no puedes talar. Eso borra de un golpe el `_build_treeline()` de la lección
11: la linde del bosque ya no necesita árboles especiales que no entran en
`_props`, porque los árboles de la fronda son árboles normales sobre suelo que no
se pisa.

`finds` tiene **la misma forma exacta** que el `SCATTER` del campo de la lección
8. Una zona *es* una dispersión. Por eso «el bosque es donde abundan los árboles»
no ha necesitado maquinaria nueva: es una fila con un 24 donde la llanada tiene
un 4.

### La mitad que es una función

`zone_at(cell)` decide a qué zona pertenece cualquier casilla, y se lee de arriba
abajo como la descripción del sitio:

```gdscript
static func zone_at(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		return FRONDA
	...
```

El mar va primero porque es lo único que sigue más allá del borde del mundo. Lo
de fuera va después. Y el río va antes que la tierra, porque parte la tierra en
dos antes de que a la tierra se le pregunte qué es.

Todo el mapa sale de unos quince números: dónde está la costa, dónde corre el
río, cuánto se ensancha al desembocar, dónde empieza la nieve, dónde el páramo y
dónde el bosque da paso a la cantera.

#### El serpenteo

Un río recto no es un río. Pero tampoco se puede guardar la lista de puntos por
los que pasa, porque entonces volvemos a guardar el mundo.

`_wave(along, seed, period)` devuelve un número entre -1 y 1 que serpentea: toma
un valor troceado cada `period` casillas y suaviza entre ellos con `t*t*(3-2t)`,
la misma curva de siempre. Dos operaciones de hash por llamada, ningún dato, y el
río de la casilla 4000 es el mismo río cada vez que se pregunta.

La costa usa lo mismo sobre `y`, la nieve sobre `x` y el ancho de la playa
también, porque una playa de exactamente cuatro casillas de fondo se ve como una
regla.

#### El desplazamiento antes del hash

Toda dispersión del juego es un hash de las coordenadas, y en la lección 14 ya
apareció la trampa: un número negativo multiplicado por un multiplicador impar y
pasado por `xor` no se reparte igual que uno positivo, y la orilla norte salió
con la cuarta parte de bancos que la sur.

Ahora el mundo **tiene** casillas negativas de verdad, así que todo pasa por la
misma puerta:

```gdscript
static func roll(cell: Vector2i, salt: int) -> int:
	return absi(((cell.x + SHIFT) * salt) ^ ((cell.y + SHIFT) * 196613)) % 100
```

Una función y un `SHIFT`, en vez de tres sitios acordándose de sumar.

El fichero entero está al final de la lección.

## El suelo se dibuja

Crea `scripts/ground.gd` y ponlo como script del nodo `Ground` que ya existe en
`main.tscn` (el que hasta ahora era un `Node2D` vacío donde se metían los
sprites). En el inspector: `Ground` seleccionado, pestaña de script, `Cargar` →
`scripts/ground.gd`.

Lo que hace es corto:

1. En `_process`, calcula qué rectángulo de casillas ve la cámara.
2. Si ha cambiado, `queue_redraw()`.
3. En `_draw`, recorre esas seiscientas casillas y dibuja cada una.

La cuenta del paso 1 es una línea, y es la única de todo el fichero que hay que
pensar:

```gdscript
var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() \
	* get_viewport_rect()
```

La transformación del lienzo es lo que la cámara le hace al mundo, así que
deshacerla convierte la pantalla en un rectángulo de mundo. Y este nodo está en
el origen, así que ahí se acaba la cuenta.

Que solo se redibuje cuando cambia el rectángulo es importante: quieto no cuesta
nada, y andando cuesta un redibujado cada 32 píxeles.

### Las dos casillas que no son geografía

`World.ground_of` es una función de la casilla, así que no puede saber que ahí
sembraste. Las casillas que **has cambiado** — la tierra labrada y el suelo de la
choza — van en un diccionario dentro de `ground.gd`, y no hay nunca más de un
puñado.

## Las orillas y las fronteras

Con un borde en anillos, saber qué tile de transición tocaba era aritmética:
`EDGE_FRAME[_ring_sides(cell, depth)]`. Con un río que serpentea no hay anillos.

La respuesta es preguntarle a los cuatro vecinos si son agua y montar una máscara
de cuatro bits. Y como una máscara tiene dieciséis valores y la franja solo
dibuja ocho (cuatro lados y cuatro esquinas), la tabla los lista todos:

```gdscript
const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]
```

Una lengua de tierra con agua por tres lados coge la esquina que da la espalda al
lado abierto. No es perfecto, pero es una línea de tabla y no un caso especial.

### Solo el río y el mar tienen orilla

Las pozas de la marisma también son agua, y también se pescan. Pero las franjas
de transición son arena con guijarros **y hierba entrando por el lado de
tierra**, que es lo correcto junto a un río en la llanada. Puesta alrededor de
una poza de una casilla en medio del barro, dibuja una playita con césped.

Así que `_water_around` solo cuenta `RIO` y `MAR`. Una orilla es de algo que
tiene dos lados.

### Y la costa tiene su propia franja

El agua del río y la del mar son dos tiles distintos, y la franja de la orilla
lleva el agua **copiada desde las mismas coordenadas** del tile vecino: eso es lo
que hace que encaje al píxel. Con el mar al lado, la arena tenía un fleco azul de
río contra un mar azul marino.

De ahí sale una franja nueva. `import_art.py edges` ahora escribe dos: la de
siempre y `tile_coast.png`, que es la misma cosa contra `tile_sea.png` y sin
hierba, porque la playa tiene varias casillas de fondo y hacia dentro lo que
tiene es más arena.

### Las fronteras de tierra son una dispersión

Entre el bosque y la cantera hay ciento cincuenta casillas de frontera. Dibujar
una franja de transición por cada par de zonas serían unas cuarenta franjas de
veinticuatro fotogramas, y ninguna se vería el tiempo suficiente para merecerlo.

Así que la frontera no es una línea, es una dispersión: una casilla de cada tres
cerca del límite coge el tile de la zona de al lado (`_blurred`). Sale un
degradado sucio de dos casillas, que es lo que hace un bosque al aclararse.

## Los recursos y los muros, solo a tu alrededor

Ahora `main.gd`. Lo que desaparece es `_build_ground`, `_build_props`,
`_build_treeline`, `_build_shoals`, `_build_banks`, `_dress_ground`,
`_ring_sides`, `_depth_outside_field` y `_field_rect`. Lo que aparece es una
función.

### El trozo de mundo que existe

```gdscript
const CHUNK := 10
const CHUNKS := 2
```

Cincuenta por cincuenta casillas alrededor de la tuya, contra una vista de treinta
por diecisiete: nada se crea ni se destruye nunca dentro de la pantalla.

Y va **por trozo, no por casilla**. Cruzas una casilla cuatro veces por segundo y
casi siempre no hay nada que hacer; así se rehace una vez cada diez casillas y
entre medias el coste es cero.

`_stream()` mantiene tres cosas en ese cuadrado: los recursos que podrías
alcanzar, los muros que hacen que el agua sea agua, y los círculos que dicen
dónde están los peces. Ninguna se guarda, porque `World` siempre puede volver a
decir qué toca ahí.

### Lo que sí se recuerda

Un diccionario:

```gdscript
var _worked := {}
```

Casilla → qué hay ahí **ahora**, o `Harvestable.GONE` si nada. Es el único
registro de tu trabajo sobre el mapa, y tiene una entrada por casilla que has
tocado, no una por casilla del mundo.

Para que se escriba solo hace falta una señal nueva en `Harvestable`: hasta ahora
un árbol se convertía en tronco sin contárselo a nadie, y al recargar el trozo
volvía a estar de pie.

```gdscript
signal became(kind: int)
```

Y en `_add_prop`, las dos cosas que el mundo no puede saber se escriben juntas:

```gdscript
	prop.became.connect(func(next: int) -> void: _worked[cell] = next)
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
```

El claro donde despiertas sale de lo mismo. `_clear_start()` escribe `GONE` en
las casillas de alrededor **antes** de que se pregunte nada, así que el claro es
la primera cosa que cambiaste del mundo y no un caso especial en el bucle que lo
construye.

### Los muros por tramos

Antes eran cuatro rectángulos alrededor de un campo cuadrado. El agua ya no es un
anillo: es un río que serpentea, un mar con su costa y pozas en un barrizal. Así
que los muros se calculan del suelo en vez de dibujarse alrededor.

Pero no un cuerpo por casilla. Cada fila del cuadrado se recorre juntando
**tramos** de casillas no pisables, y cada tramo es un rectángulo: el río acaba
siendo un puñado de rectángulos largos en vez de mil cuadraditos.

En el editor hace falta un nodo para colgarlos. En `main.tscn`, con `Main`
seleccionado, añade un hijo `StaticBody2D` y llámalo `Walls`. Ponlo **después**
de `Highlight` y **antes** de `Entities`.

## El río, el vado y el puente

El río es el único muro de verdad del mapa: separa la llanada donde empiezas del
bosque y la cantera. Si fuera infranqueable, la mitad del juego estaría cerrada
hasta no se sabe cuándo; si se cruzara por cualquier parte, no separaría nada.

Dos respuestas, y las dos están en la tabla o al lado.

**Los vados.** `FORDS` son dos tramos de `x` donde el río baja por piedras y se
pasa a pie. Uno está a la vista de donde despiertas, porque un río que separa el
campo del bosque tiene que poderse cruzar antes de que tengas nada; el otro está
al este, para cuando vuelvas de la cantera. Es una fila de la geografía: un río es
un muro con dos puertas.

**El puente.** Crea `scripts/bridge.gd`. Pulsando `B` en la orilla, con madera en
la mochila, se tienden tablones hasta el otro lado. Se paga **por casilla**, lo
que convierte «por dónde cruzo» en una decisión: los estrechos de arriba son
baratos y la desembocadura no. Y hay un `MAX_SPAN`, así que más allá de catorce
casillas de agua te vas andando a un vado — que es lo que mantiene los vados
dignos de recordar.

Dibujado, como la choza y por lo mismo: un puente es un vano, y un vano es tan
largo como haga falta. No hay ningún sprite que mida catorce casillas y también
cuatro.

`B` ya construía la casa, y ahora hace dos cosas. No es ambiguo: en la orilla
nunca iba a caber una casa, y desde cualquier otro sitio no se puede tender un
puente. La orilla va primero.

## Sembrar donde la tabla lo dice

`Grid.in_bounds` era la frontera del campo y decidía tres cosas a la vez: dónde
se siembra, dónde se construye y dónde se ve el recuadro. Ahora son tres
preguntas distintas y cada una tiene su función:

| Antes | Ahora | Quién decide |
| --- | --- | --- |
| `Grid.in_bounds` para sembrar | `World.sowable` | La columna `sow` |
| `Grid.in_bounds` para construir | `World.walkable` | La columna `walk` |
| `_depth_outside_field == WALKABLE` para pescar | `_water_near` | La columna `fish` |

Solo la llanada y la marisma tienen `sow` en `true`. El mundo es cincuenta veces
más grande y la huerta sigue siendo la huerta: eso es el privilegio de la llanada
y la razón de que siga mereciendo la pena volver.

## El arte nuevo

Cinco tiles de suelo que no existían — hojarasca de bosque, nieve, turba, mar
abierto y limo de marisma — y la franja de la costa. Los PNG están en `assets/`
como todo lo demás; si quieres generarlos tú, el prompt está en el apéndice y se
importan así:

```
python3 tools/import_art.py terrain art_src/terrain.png
python3 tools/import_art.py edges
```

`edges` no lleva imagen: calcula las franjas de transición a partir de los tiles
que ya están importados, y ahora saca también `tile_coast.png` porque hay dos
aguas distintas contra las que la arena tiene que encajar.

## Compruébalo

Pulsa F5. Deberías arrancar en la llanada, y el arranque tiene que ser
**instantáneo**: si tarda, es que algo sigue construyendo el mundo entero.

1. Anda hacia el **este** un buen rato. La hierba se vuelve arena y aparece el
   mar, con su orilla de guijarros.
2. Anda hacia el **norte** desde donde empezaste. A unas sesenta casillas está el
   río; no puedes entrar en el agua.
3. Sigue la orilla hasta encontrar un tramo de arena que **cruza** el río: ese es
   el vado. Pásalo y estás en el bosque, que está lleno de árboles.
4. Al noreste, tras el bosque, la cantera: piedra y menas por todas partes.
5. Talar en el bosque y volver a la llanada a sembrar: los árboles que tiraste
   siguen tirados.
6. Con madera de sobra, ponte en la orilla del río mirando al agua y pulsa `B`.
   Aparece un puente y puedes cruzarlo.

Si el suelo se queda negro por los bordes de la pantalla al andar, el margen de
`ground.gd` es demasiado pequeño o el `queue_redraw` no se está llamando.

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

const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const LEAVES := preload("res://assets/tile_leaves.png")
const ROCK := preload("res://assets/tile_rock.png")
const SNOW := preload("res://assets/tile_snow.png")
const DIRT := preload("res://assets/tile_dirt_cracked.png")
const MARSH := preload("res://assets/tile_marsh.png")
const BOG := preload("res://assets/tile_bog.png")
const SAND := preload("res://assets/tile_sand.png")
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
## `ground` is the tile it is made of. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
##
## `thought` is what he says to himself the first time he stands in it. Empty for
## water and for the deep forest, because you never do.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": GRASS, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 4, Harvestable.ORE: 3,
			Harvestable.BUSH: 4, Harvestable.WOOD: 2, Harvestable.STONE: 2},
		"thought": "La llanada. Tierra blanda y abierta: aquí se puede sembrar.",
	},
	BOSQUE: {
		"name": "el bosque", "ground": LEAVES, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 24, Harvestable.WOOD: 7,
			Harvestable.BUSH: 5},
		"thought": "El bosque. Aquí hay más madera que en toda la llanada.",
	},
	CANTERA: {
		"name": "la cantera", "ground": ROCK, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 20, Harvestable.STONE: 12},
		"thought": "La cantera. Piedra a la vista por todas partes.",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOW, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 9, Harvestable.STONE: 6},
		"thought": "Las cumbres. Hace frío, y la roca asoma entre la nieve.",
	},
	PARAMO: {
		"name": "el páramo", "ground": DIRT, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3,
			Harvestable.BUSH: 1},
		"thought": "El páramo. Aquí no crece nada, pero la tierra está partida.",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSH, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 14, Harvestable.WOOD: 3},
		"thought": "La marisma. Barro blando, matas por todas partes y pozas.",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOG, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 12},
		"thought": "La ciénaga. Turba negra y agua quieta. Aquí no me quedo.",
	},
	PLAYA: {
		"name": "la playa", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 2},
		"thought": "Arena. El mar abierto empieza aquí.",
	},
	VADO: {
		"name": "el vado", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"thought": "Piedras que asoman. Por aquí se cruza el río sin mojarse.",
	},
	RIO: {
		"name": "el río", "ground": WATER, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "chart": Color(0.29, 0.49, 0.63), "thought": "",
	},
	MAR: {
		"name": "el mar", "ground": SEA, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "chart": Color(0.12, 0.27, 0.45), "thought": "",
	},
	POZA: {
		"name": "la poza", "ground": WATER, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "chart": Color(0.31, 0.46, 0.56), "thought": "",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "chart": Color(0.12, 0.22, 0.14), "thought": "",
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
## river imply. A rectangle, because it is a place on a map.
const CIENAGA_RECT := Rect2i(8, 30, 52, 36)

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
const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Roughly what fraction of the plain grows flowers, as a percentage.
const FLOWER_CHANCE := 12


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
		if CIENAGA_RECT.has_point(cell):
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


## The tile a cell is drawn with, as `[texture, frame, frames]`.
##
## Three things happen here. A cell with water against it is drawn with the bank
## tile that faces the right way, which is what gives the river its shore and the
## sea its beach for free. A cell near another zone borrows its neighbour's tile
## now and then, so the boundary between the woods and the quarry is a scatter
## rather than a line - there are a hundred and fifty cells of it and a drawn
## frontier would need a strip per pair. And the plain grows its flowers.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] or zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var strip := _bank_strip(cell, zone)
			return [strip, EDGE_FRAME[mask] * EDGE_VARIANTS
				+ roll(cell, 15485863) % EDGE_VARIANTS, EDGE_FRAMES]
		if ZONES[zone]["walk"]:
			zone = _blurred(cell, zone)
	if zone == LLANADA and roll(cell, 73856093) < FLOWER_CHANCE:
		return [GRASS_FLOWERS, 0, 1]
	return [ZONES[zone]["ground"], 0, 1]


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


## The zone a cell is drawn as, which near a frontier is sometimes the one next
## door. One cell in three within two of the boundary, which is enough to read as
## the woods thinning out rather than stopping.
static func _blurred(cell: Vector2i, zone: int) -> int:
	if roll(cell, 19349663) >= 34:
		return zone
	var step: Vector2i = AROUND[roll(cell, 4256233) % AROUND.size()]
	var other := zone_at(cell + step * 2)
	return other if ZONES[other]["walk"] else zone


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
			# `[texture, frame, frames]`: a plain tile is one frame of one, and a
			# bank is one of the twenty-four in a transition strip.
			var ground: Array = World.ground_of(cell)
			var strip: Texture2D = ground[0]
			var frames: int = ground[2]
			if frames == 1:
				draw_texture(strip, at)
				continue
			var whole := strip.get_size()
			var wide := whole.x / frames
			draw_texture_rect_region(strip, Rect2(at, Vector2(wide, whole.y)),
				Rect2(int(ground[1]) * wide, 0.0, wide, whole.y))
```

**`scripts/bridge.gd`**

```gdscript
class_name Bridge
extends Node2D

## Planks laid across the water, from the bank you are standing on to whatever is
## on the other side.
##
## The river is the map's one real wall: it separates the plain you start in from
## the forest and the quarry, and the two fords are the doors in it. A bridge is
## how you make a door of your own - so it is priced by the cell, which means the
## narrows near the spring are cheap and the mouth is not, and *where* to cross
## becomes a decision rather than a keypress.
##
## Drawn, like the hut and the fire, and for the same reason: a bridge is a span,
## and a span is however long it needs to be. There is no sprite that is fourteen
## cells wide and also four.

## What one cell of deck takes out of your bag and out of you.
const WOOD_PER_CELL := 3
const ENERGY_PER_CELL := 2

## The widest water it can reach over. Beyond this the river is too wide to
## bridge and you walk to a ford, which is what keeps the fords worth knowing.
const MAX_SPAN := 14

const DECK := Color(0.55, 0.40, 0.24)
const DECK_DARK := Color(0.40, 0.28, 0.16)
const PLANK := Color(0.33, 0.23, 0.13)
const RAIL := Color(0.46, 0.33, 0.20)
const RAIL_TOP := Color(0.66, 0.50, 0.31)

## How wide the deck is, and how thick its handrails, in pixels.
const WIDE := 26.0
const RAIL_THICK := 3.0
## How far apart the planks are laid.
const PLANK_STEP := 5.0

## The cells it covers, in order from the bank you built it from. Set it before
## adding the node to the tree.
var cells: Array = []
## Which way it runs. One of the four, never a diagonal.
var step := Vector2i.RIGHT


## The water a bridge from `bank` in direction `step` would have to cover, or an
## empty array if there is nothing there to bridge or the far side is too far.
##
## Static, because this has to be answerable before there is a bridge to ask - the
## same reason `House.footprint` is.
static func span(bank: Vector2i, step: Vector2i) -> Array:
	var cells := []
	var at := bank + step
	while cells.size() <= MAX_SPAN:
		if World.walkable(at):
			# Land on the far side. A bridge to nowhere is not a bridge.
			return cells
		if not World.watery(at):
			return []
		cells.append(at)
		at += step
	return []


## What that span costs, in the shape `main.gd` already knows how to charge for.
static func price(cells: Array) -> Dictionary:
	return {
		"name": "Puente",
		"costs": {&"wood": cells.size() * WOOD_PER_CELL},
		"energy": cells.size() * ENERGY_PER_CELL,
	}


func _draw() -> void:
	var along := Vector2(step)
	var across := Vector2(-along.y, along.x)
	for i in cells.size():
		var cell: Vector2i = cells[i]
		_deck(Grid.cell_to_world(cell), along, across)
	# The rails run the whole length in one piece, over the joins, which is what
	# makes a row of cells read as one structure.
	_rails(along, across)


## One cell of deck: the boards, then the planks laid across them. The planks run
## *across* the direction of travel, because that is how you walk on a bridge and
## because it is what makes the span read as something laid down rather than as a
## brown stripe.
func _deck(centre: Vector2, along: Vector2, across: Vector2) -> void:
	var half_long := along * (Grid.TILE_SIZE.x * 0.5)
	var half_wide := across * (WIDE * 0.5)
	draw_colored_polygon(PackedVector2Array([
		centre - half_long - half_wide, centre - half_long + half_wide,
		centre + half_long + half_wide, centre + half_long - half_wide]), DECK)

	var at := -Grid.TILE_SIZE.x * 0.5
	while at < Grid.TILE_SIZE.x * 0.5:
		var from := centre + along * at
		draw_line(from - half_wide, from + half_wide, PLANK, 1.0)
		at += PLANK_STEP
	# One dark edge along the far side of the deck, so it has a thickness.
	draw_line(centre - half_long + half_wide, centre + half_long + half_wide,
		DECK_DARK, 1.0)


func _rails(along: Vector2, across: Vector2) -> void:
	var head: Vector2i = cells[0]
	var tail: Vector2i = cells[-1]
	var first := Grid.cell_to_world(head) - along * (Grid.TILE_SIZE.x * 0.5)
	var last := Grid.cell_to_world(tail) + along * (Grid.TILE_SIZE.x * 0.5)
	for side in [-1.0, 1.0]:
		var offset: Vector2 = across * (WIDE * 0.5 * side)
		draw_line(first + offset, last + offset, RAIL, RAIL_THICK)
		draw_line(first + offset, last + offset, RAIL_TOP, 1.0)
```

**`scripts/harvestable.gd`**

```gdscript
class_name Harvestable
extends Node2D

## Anything in the field you can work on: trees and ore that take several hits,
## loose wood and stones you just pick up, and bushes you strip of herbs.
##
## The five of them behave the same way - take a hit, maybe hand something over,
## maybe turn into something else - so one script and one table covers them all.
## A kind's number is also its frame in props.png.

## Emitted when a hit hands something over.
signal gathered(resource: StringName, amount: int)
## Emitted when it turns into something else - a tree into a log, a stripped bush
## back into a bush. The world is a function of the cell, so it can say what
## *should* be standing here but not what you have already done to it: this is how
## `main.gd` gets to write that down, and it is why walking away from a felled
## tree and coming back does not find it standing again.
signal became(kind: int)
## Emitted when there is nothing left and the node is about to go away.
signal emptied

const TREE := 0
const WOOD := 1
const ORE := 2
const STONE := 3
const BUSH := 4
const PICKED_BUSH := 5

## What a kind turns into when it has nothing left to turn into.
const GONE := -1

## Everything the five differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what the last hit hands over, `becomes` what
## it leaves behind, and `after` how long that takes to happen on its own.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And the six
## situations need only two animations: you swing at what is standing and stoop
## for what is lying about.
const KINDS := {
	TREE: {"hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"", "amount": 0, "becomes": WOOD, "after": 0.0},
	WOOD: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 2, "becomes": GONE, "after": 0.0},
	ORE: {"hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"", "amount": 0, "becomes": STONE, "after": 0.0},
	STONE: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"stone", "amount": 2, "becomes": GONE, "after": 0.0},
	BUSH: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0},
	PICKED_BUSH: {"hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": 25.0},
}

## Which of the five this one is. Set it before adding the node to the tree.
@export var kind := TREE

@onready var _sprite: Sprite2D = $Sprite2D

var _hits_left := 0
var _shake: Tween


func _ready() -> void:
	_take_shape()


## Whether there is anything left to do here. Asked before charging for the
## effort, so a stripped bush is free to walk over and poke at.
func workable() -> bool:
	return _hits_left > 0


## Works this prop once. False if there is nothing left to do here.
func hit() -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_nudge()
	if _hits_left > 0:
		return true

	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"])
	_become(recipe["becomes"])
	return true


func _take_shape() -> void:
	_sprite.frame = kind
	_hits_left = KINDS[kind]["hits"]


func _become(next: int) -> void:
	if next == GONE:
		emptied.emit()
		queue_free()
		return

	kind = next
	_take_shape()
	became.emit(kind)

	# A stripped bush is the one kind that turns back into another one on its
	# own, without anybody hitting it.
	var wait: float = KINDS[kind]["after"]
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
		_become(KINDS[kind]["becomes"])


func _nudge() -> void:
	# A shove sideways and back, so a hit that does not finish the job still
	# reads as a hit. Killing the previous one keeps fast taps from fighting
	# over the same property and leaving the sprite off-centre.
	if _shake:
		_shake.kill()
	_sprite.position.x = 0.0
	_shake = create_tween()
	_shake.tween_property(_sprite, "position:x", 2.0, 0.05)
	_shake.tween_property(_sprite, "position:x", 0.0, 0.10)
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## Cells around the very first spot cleared of props, so the game does not begin
## with a tree drawn on top of you. It is written into `_worked` before anything
## is streamed in, which makes the clearing the first thing you ever changed about
## the world rather than a special case in the loop that builds it.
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
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _shoals: Node2D = $Shoals

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Which chunk the streaming last ran for, and which cell you were in when it
## last looked. Both start nowhere, so the first frame counts as arriving.
var _chunk := NOWHERE
var _cell := NOWHERE


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_clear_start()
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
	_highlight.visible = _walkable(cell)
	_highlight.position = Grid.cell_to_world(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

	if cell == _cell:
		return
	_cell = cell
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()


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


## Clears the props off the spot you wake up on, by writing them out of the world
## before the world is first asked.
func _clear_start() -> void:
	for y in range(-CLEARING, CLEARING + 1):
		for x in range(-CLEARING, CLEARING + 1):
			var cell := World.START + Vector2i(x, y)
			if Vector2(Vector2i(x, y)).length() <= CLEARING:
				_worked[cell] = Harvestable.GONE


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Three things live in that square: the props you could reach, the walls that
## make water water, and the ripples that say where the fish are. None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var span := (CHUNKS * 2 + 1) * CHUNK
	var live := Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK,
		Vector2i(span, span))
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell):
				continue
			if _house and _house.covers(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
	_stand_in_front()


## The walls, as one static body rebuilt from whatever water is nearby.
##
## There used to be four of them, ringing a square field. Water is not a ring any
## more - it is a river that wanders, a sea with a coast, and ponds in a marsh -
## so the walls are worked out from the ground instead of drawn round it. Not one
## body per cell, though: each row of unwalkable cells is merged into runs first,
## which turns the river into a handful of long rectangles rather than a thousand
## little ones.
func _stream_walls(live: Rect2i) -> void:
	for old in _walls.get_children():
		_walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var solid := x < live.end.x and not _walkable(Vector2i(x, y))
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	_walls.add_child(collider)


func _stream_shoals(live: Rect2i) -> void:
	var spots := []
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if not _decks.has(cell) and World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void: _worked[cell] = next)
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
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


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	return _decks.has(cell) or World.walkable(cell)


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

func _on_plant_requested() -> void:
	var cell := _player_cell()
	# Seed only takes where the table says it does, which is the plain and the
	# marsh. The world got fifty times bigger; the farm did not.
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)

	await _player.action_hit

	_ground.till(cell)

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
		# Nothing to work underfoot. If you have the rod out and there is water
		# within reach, that same key is a cast rather than a wasted press -
		# which is why fishing needed no key of its own.
		if _held == Toolkit.ROD and _water_near(cell):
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


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Whether any shoal is within casting distance. Asks the world cell by cell
## rather than keeping a list, which is what lets the sea be the size it is.
func _shoal_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step):
			return true
	return false


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Shelter and sleep
# --------------------------------------------------------------------------

## Sleeps until dawn. Under a finished roof that is a full night; anywhere else it
## is a night on the ground, which is worth less but is never worth nothing - the
## whole point is that you cannot get stuck without a house.
func _on_rest_requested() -> void:
	# The blink is awaited, so guard against lying down twice while it plays.
	if _resting:
		return
	_resting = true

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not (_house and _house.covers(cell)) and _lay_bridge(cell):
		return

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


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		var bridge := Bridge.new()
		bridge.cells = span
		bridge.step = step
		# Under the entities and over the ground, which is exactly where a deck
		# belongs: you walk on it, and it never hides you.
		_ground.add_child(bridge)
		for deck: Vector2i in span:
			_decks[deck] = true
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing or growing on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell):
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
	_ground.lay_floor(House.footprint(centre))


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


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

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
		_hold(kind)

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
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Highlight" type="Node2D" parent="." unique_id=1404450633]
script = ExtResource("2_highlight")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]
```

## Y ahora qué

El mundo es grande y tiene sitios. El problema nuevo es que nadie te ha dicho
nada: hay diez zonas, cuatro herramientas y siete teclas, y el juego sigue
esperando que las descubras leyendo el menú. La lección siguiente hace que el
cavernícola vaya pensando en voz alta.
