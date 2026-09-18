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

<<<@world_v1.gd as scripts/world.gd>>>

<<<scripts/ground.gd>>>

<<<scripts/bridge.gd>>>

<<<@harvestable_v1.gd as scripts/harvestable.gd>>>

<<<@main_v1.gd as scripts/main.gd>>>

<<<@main_v1.tscn as scenes/main.tscn>>>

## Y ahora qué

El mundo es grande y tiene sitios. El problema nuevo es que nadie te ha dicho
nada: hay diez zonas, cuatro herramientas y siete teclas, y el juego sigue
esperando que las descubras leyendo el menú. La lección siguiente hace que el
cavernícola vaya pensando en voz alta.
