# 27. Árboles que estorban, y la regla más vieja del juego

Cuatro cambios, y uno de ellos tira una regla que llevaba en pie desde la lección 4.

- Un árbol y una mena **dan más** al romperlos.
- Y **estorban**: no se pueden atravesar.
- El río deja de llegarte a los tobillos.
- Y las fronteras entre terrenos dejan de ser una línea recta.

## Un árbol paga dos veces

```gdscript
	TREE: {"hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"wood", "amount": 3, "becomes": WOOD, "after": 0.0,
		"solid": true},
```

Antes el árbol no daba nada: daba un **tronco**, y el tronco daba 2 de madera.
Ahora el último golpe entrega 3, y encima deja el tronco, que sigue valiendo 2.
Cinco por árbol. La mena igual: 3 al romperla más 2 de la piedra que deja.

Fíjate **dónde** se ha puesto ese número, porque era la decisión de verdad. Lo
fácil era subirle el rendimiento al tronco de 2 a 5, y eso habría subido también
los troncos que están **tirados por el suelo** —son la misma fila de la tabla—,
con lo que el mejor sitio para conseguir madera sería pasear en vez de talar.
Poniendo el grueso en el **árbol**, un tronco caído sigue mereciendo la pena
recogerlo sin convertirse en la fuente principal de nada.

## Y estorban

```gdscript
		"solid": true},
```

Una columna más, y `true` solo en los dos que llevan varios golpes. Eso no es
casualidad: son los dos que están **dibujados de pie**. Se ve que un árbol ocupa
sitio, así que que te pare es lo que esperas; que te pare una piedra tumbada en el
suelo, no.

```gdscript
static func blocks(kind: int) -> bool:
	return KINDS.get(kind, {}).get("solid", false)
```

Función libre y con `get` por defecto, porque `main.gd` va a preguntar esto de
casillas de las que **no tiene nodo** —`_worked` recuerda un *tipo*, no un
`Harvestable`— y `GONE` tiene que poder contestar «no» sin tener fila propia.

### La regla que se rompe

De la lección 4, y ha aguantado veintitrés lecciones:

> La casilla activa es **la que pisas**.

Por eso los props no tenían colisión, y está escrito en el propio `CLAUDE.md`:
*cualquier cosa que aparte al jugador es una cosa que no puede alcanzar*. Si no
puedes pisar un árbol, la `E` no llega nunca a un árbol.

Así que lo que trabajas pasa a ser la casilla que **miras**:

```gdscript
func facing_step() -> Vector2i:
	if _row == SIDE:
		return Vector2i.LEFT if _facing_left else Vector2i.RIGHT
	return Vector2i.DOWN if _row == FRONT else Vector2i.UP
```

Y no hay estado nuevo: la fila en la que está dibujado y si está espejado ya
decían hacia dónde mira. Dos cosas que el juego ya sabía.

```gdscript
func _target(cell: Vector2i) -> Vector2i:
	var here: Harvestable = _props.get(cell)
	if here and here.workable():
		return cell
	var ahead := cell + _player.facing_step()
	var prop: Harvestable = _props.get(ahead)
	if prop and Harvestable.blocks(prop.kind) and prop.workable():
		return ahead
	return cell
```

**Lo de debajo primero.** La regla vieja no se sustituye, se extiende: si hay algo
que trabajar en la casilla que pisas, esa gana, porque estás encima y no hay nada
que interpretar. Solo cuando no hay nada debajo se mira un paso adelante, y solo a
lo que estorba.

Y hay una razón por la que es así y no al revés: las acciones de herramienta
—labrar, pescar, dejar la hoguera— siguen usando la casilla de **los pies**. Se
labra el campo donde estás de pie y se tala el árbol que tienes delante, que es
como funciona de verdad.

### Tres consecuencias que no se ven venir

**Uno: girarse es moverse.** Los pensamientos se disparaban al cambiar de casilla.
Pero contra un árbol sólido tu casilla **no vuelve a cambiar nunca**: llegas,
choca, y ahí te quedas. La pista de talar no saltaría jamás.

```gdscript
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
```

**Dos: al talar hay que quitar el muro.** Los muros se rehacen al cruzar de trozo,
que son diez casillas. Talar un árbol y quedarte empujando su fantasma es lo que
pasa si no te acuerdas:

```gdscript
	prop.became.connect(func(next: int) -> void:
		_worked[cell] = next
		if Harvestable.blocks(prop.kind) != Harvestable.blocks(next):
			_stream_walls(_live()))
```

**Tres: lo que sustituyó al prop despejó el sitio.** `_walkable` pregunta al mundo
qué *debería* haber en una casilla, y si dices que ahí hay un árbol sin mirar qué
ha pasado después, acabas con un árbol invisible dentro de tu cabaña:

```gdscript
	if _crops.has(cell) or _fires.has(cell):
		return true
	if _house and _house.covers(cell):
		return true
```

Son las mismas exclusiones que hace `_stream_props`, y **tienen que coincidir**.

### ¿Y sigue siendo atravesable el mundo?

Esta es la pregunta que hay que contestar con una medida, no con una opinión, y se
contesta con un relleno por inundación desde el claro en el que despiertas.

| Zona | Pisable | Tapada |
| --- | --- | --- |
| el bosque | 10107 | 2442 (24.2%) |
| la cantera | 8154 | 1661 (20.4%) |
| las cumbres | 5835 | 509 (8.7%) |
| la llanada | 26845 | 1810 (6.7%) |

```
casillas libres en el mundo: 58998
alcanzables desde el claro:  58922  (99.9%)
```

El bosque pierde una casilla de cada cuatro y sigue siendo un bosque que se cruza.
Y se quedan 76 casillas incomunicadas en todo el mundo —claritos rodeados de
árboles—, que no es un fallo: es un sitio al que hay que talar para entrar.

Fíjate en que el relleno prueba conectividad de **casillas**, y eso no basta: los
vados son de una y dos casillas de ancho, y la colisión es de píxeles. Eso hay que
probarlo **andando**, y sale en la sección siguiente.

## El río, a los tobillos

```gdscript
const BANK := 6.0
```

Una casilla de tierra seca con el río al lado lleva una tira de orilla, y esa tira
tiene agua entrando en los últimos píxeles de la casilla. Así que pegarse al borde
te metía en el río pintado. No era un fallo de la colisión ni del dibujo: era que
**los dos no estaban de acuerdo en dónde empieza el agua**.

```gdscript
	rect = rect.grow(BANK)
```

El muro sale seis píxeles de su casilla. Y ganan los píxeles del dibujo, porque el
agua está donde se ve el agua.

Seis y no doce, y el número sale de una cuenta: 32 menos dos veces 6 son **20
píxeles** de paso, y el cavernícola mide 8 de ancho. Los vados tienen que seguir
cruzándose, así que se prueba:

```
vado (86, 92):   de (86, 106) a (86, 87)  -> cruzado, el rio esta en y=92
vado (188, 194): de (188, 208) a (188, 189) -> cruzado
```

Los pies acaban a **10.1 píxeles** del agua en vez de a 4. Los 4 son su radio; los
6, esto.

## Las fronteras de terreno

La versión vieja prestaba la casilla del vecino con **un tercio de probabilidad
plana** dentro de dos casillas. Y una probabilidad constante no se lee como un
degradado: se lee como una banda de moteado con un borde duro **a cada lado**, o
sea dos bordes donde había uno.

```gdscript
const BLEND := [78, 44, 20]
```

Un degradado de verdad, que baja con la distancia, y tomando prestado del vecino
**más cercano** en vez de de una dirección al azar —que es lo que apunta el
degradado: una casilla de llanada a dos pasos del bosque tira a verde oscuro, no a
nieve, aunque la montaña esté cerca por el otro lado.

### Lo que hubo que mirar

El degradado solo, mirado en pantalla, salió **peor** en un sitio: cuadrados
naranjas de arena sueltos en medio de la hierba. Una casilla de hojarasca perdida
en la llanada dice «el bosque está por ahí»; una de arena de playa dice «esto está
roto», porque el salto de color es enorme.

Y el número que arregla eso ya estaba en la tabla: `chart`, el color que cada zona
tiene en el mapa.

```gdscript
const BLEND_FAR := 0.50

static func _kinship(a: int, b: int) -> float:
	var one: Color = ZONES[a]["chart"]
	var two: Color = ZONES[b]["chart"]
	var apart := Vector3(one.r - two.r, one.g - two.g, one.b - two.b).length()
	return clampf(1.0 - apart / BLEND_FAR, 0.0, 1.0)
```

Dos terrenos que se parecen pueden intercambiar casillas enteras y se lee como uno
dando paso al otro. Dos que no, no pueden. Medido sobre las fronteras que este
mundo tiene de verdad:

| Frontera | Distancia de color | Mezcla |
| --- | --- | --- |
| bosque / ciénaga | 0.12 | 58.6% |
| llanada / marisma | 0.15 | 54.5% |
| llanada / páramo | 0.21 | 44.6% |
| cantera / playa | 0.34 | 24.4% |
| llanada / bosque | 0.37 | 19.6% |
| llanada / playa | 0.44 | 9.6% |
| bosque / cantera | 0.48 | 2.8% |
| cantera / cumbres | 0.67 | **0%** |
| bosque / cumbres | 1.14 | **0%** |

Y también se acortó de cinco casillas a tres, por lo mismo: una casilla aislada a
cuatro pasos de la frontera no se lee como degradado, se lee como un error.

### Hasta dónde llega esto, y hasta dónde no

Aquí toca ser honesto, porque la mejora es **pequeña**. Mirado en pantalla, el
páramo contra la llanada sigue leyéndose como cuadrados grandes. Lo que se ha
ganado es que los cuadrados estén graduados y que las parejas de mucho contraste
ya no suelten manchas sueltas —eso sí se nota y era lo que parecía roto—, pero el
moteado cambia **casillas enteras**, y a 32 píxeles una casilla entera es un
cuadrado.

Una transición de verdad tiene que pasar **por dentro** de la casilla, y eso es
otra cosa: o una tira de arte por pareja de terrenos, que son nueve parejas para
cubrir el 95% de las fronteras de este mundo y unos 280 tiles de dibujo, o una
máscara. Es la lección siguiente.

Que un cambio se quede a medias y lo diga es mejor que un cambio que se venda
entero.

## Compruébalo

Pulsa F5.

1. Anda contra un árbol: **te para**. Y el árbol se enciende, porque es lo que la
   `E` va a trabajar.
2. Pulsa `E` sin estar encima de él: lo talas igual. Tres golpes, 3 de madera, y
   queda el tronco.
3. Recoge el tronco: 2 más. Cinco por árbol.
4. Pisa el sitio donde estaba: ahora sí se puede.
5. Gírate contra el árbol sin moverte de casilla: la pista de talar sale. Antes no
   habría salido nunca.
6. Baja al río: te paras antes de meter los pies en el agua pintada.
7. Cruza por un vado: sigue cabiendo.
8. Y vete a la costa: no hay cuadrados de arena suelta tierra adentro.

## Ficheros al terminar

<<<scripts/harvestable.gd>>>

<<<scripts/player.gd>>>

<<<scripts/world.gd>>>

<<<scripts/main.gd>>>
