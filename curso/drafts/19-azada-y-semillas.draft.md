# 19. La azada, las semillas y cuatro cultivos

El juego se llama Caveman **Farmer** y sembrar era la cosa más barata que tenía:
te ponías en la hierba, pulsabas `Espacio` y salía una planta. Sin herramienta,
sin semilla y siempre la misma.

Esta lección le pone las tres piezas que le faltaban:

- Para abrir un surco hace falta una **azada**, y llevarla en la mano.
- Para sembrar hace falta **semilla**, y las semillas salen de los arbustos —
  una de cada dos— y de tus propias cosechas.
- Hay **cuatro cultivos**, y lo que recoges depende de lo que metiste.

## Los cuatro cultivos

Trigo, cebada, lentejas y guisantes: los *founder crops*, literalmente los
primeros cuatro que alguien sembró a propósito, todos anteriores a la rueda. No
es erudición porque sí — son los que se distinguen a treinta píxeles por silueta
y color: dorado y erguido, pálido y caído, bajo y pardo, frondoso y verde.

Crea la tabla en `scripts/crop.gd`:

```gdscript
const KINDS := {
	TRIGO: {"name": "Trigo", "grows": 6.0, "gives": 3},
	CEBADA: {"name": "Cebada", "grows": 4.5, "gives": 3},
	LENTEJA: {"name": "Lentejas", "grows": 9.0, "gives": 5},
	GUISANTE: {"name": "Guisantes", "grows": 7.5, "gives": 4},
}
```

Dos columnas, y con dos columnas ya hay una decisión: **rápido y flaco contra
lento y gordo**. La cebada está lista en la mitad de tiempo que las lentejas y
paga un 40% menos. Eso es todo lo que una semilla tiene que ofrecerte para que
elegir una signifique algo.

El número de un cultivo es su **fila** en `crop.png`, que tiene tres fotogramas
de ancho, así que el fotograma es la fila por tres más lo crecido que esté. Lo de
siempre: nada que mantener en sincronía.

### El grano es la semilla

Esta es la decisión que ahorra media lección. No hay «semilla de trigo» aparte de
«trigo»: **siembras un grano y una planta madura te devuelve varios**.

Es como funcionaba un campo antes de que nadie vendiera nada, y en el juego evita
un segundo juego de contadores: cuatro cultivos serían cuatro semillas más cuatro
frutos, ocho números que la mochila tendría que enseñar. Así son cuatro, y además
convierten el campo en lo que un campo es: **metes uno y sacas tres**, que es la
única razón para despejar terreno.

<<<@crop_v1.gd as scripts/crop.gd>>>

En `scenes/crop.tscn` no hay nada que tocar: `Vframes` ya valía 4 desde la
lección 4, precisamente porque la hoja venía con las cuatro filas.

## La azada

Una fila más en `Toolkit.KINDS`, que ya es la quinta:

```gdscript
	HOE: {"name": "Azada", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_hoe.png")},
```

Y ya está. El número de una herramienta **es** su sitio en la barra rápida, así
que la quinta se coloca sola; `acts` es `Player.PLANT` porque abrir un surco es el
mismo gesto que hundir una semilla; y `helps` es `GONE` porque no abarata ningún
recurso, solo permite una cosa que antes era gratis.

Una tecla nueva en el mapa de entrada, y es lo único que hay que tocar fuera de la
tabla:

| Acción | Teclas |
| --- | --- |
| `slot_5` | `5` |

### El icono va dibujado a mano

`icon_hoe.png` sale de `tools/make_icons.py`, no de un generador, y por dos
razones. La de siempre: a veinte píxeles, pedir un icono, recortar lo que llega y
arreglarlo es más trabajo que colocar doscientos píxeles.

Y una nueva: **regenerar `tool_icons` para añadir un cuarto habría redibujado el
hacha, el pico y la hoguera también**, porque el lote es lo que comparte paleta.
Tres iconos que te gustan no se arriesgan por un cuarto. Dibujado contra
`TOOL_PALETTE` queda con ellos igualmente.

Lo único que hay que acertar al dibujarlo es que la cuchilla sea **más ancha que
profunda**. Es lo que lo distingue del pico: un pico es una punta y una azada es
un filo, y a veinte píxeles esa diferencia son unos cuatro.

## Sembrar, ahora con condiciones

`_on_plant_requested` gana dos negativas, y cada una se queja en el sitio que
faltaba:

```gdscript
	if _held != Toolkit.HOE:
		_hud.deny_tool()
		_thought.think(&"azada")
		return
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
```

La azada tiene que estar **en la mano**, no en la mochila. Es la misma regla que
la caña para pescar y la hoguera para encenderla: lo que llevas puesto decide lo
que hace la tecla. Y como se gasta a cada surco, un campo cuesta más que las
semillas que lleva.

Fíjate en dónde parpadea cada negativa. Sin azada parpadea **la barra rápida**,
porque lo que faltaba estaba ahí; sin semilla parpadea **el contador de
semillas**. Es la regla que ya seguían los materiales: una negativa tiene que
señalar lo que faltaba, y una que señala otra cosa es peor que el silencio.

## De dónde salen las semillas

Dos sitios, y los dos son sitios que el código ya visitaba.

**Los arbustos**, la mitad de las veces, en `_on_gathered` — la única función del
juego por la que entra material en la mochila:

```gdscript
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
		_thought.think(&"semilla_hallada")
```

Cuál de los cuatro es una tirada, no una regla: los cultivos te van llegando en el
orden en que el campo quiera dártelos. Antes de tener un huerto tienes arbustos, y
la mitad llevan algo que merece la pena meter en la tierra.

**Y la cosecha**, siempre. Pulsar `E` sobre una planta madura la arranca:

```gdscript
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return
```

Va lo primero de `_on_gather_requested`, antes que los recursos, y no hay
ambigüedad posible: en una casilla con una planta no cabe nada más.

`_harvest` hace lo mismo que ya hacía trabajar un árbol —cobra, espera al golpe,
y **vuelve a buscar la planta** en vez de fiarse de la que tenía antes del
`await`— y deja la tierra arada. Un campo que despejaste una vez sigue siendo un
campo.

### Dos diccionarios más

```gdscript
var _seeds := {}
var _sowing := Crop.NONE
```

`_seeds` guarda solo lo que tienes, como `_tools` y `_props`: cuando gastas el
último grano de algo, la entrada se **borra**, y la pregunta vuelve a ser `has()`
en vez de «¿o es cero?».

Y cuando se borra el que estabas sembrando, `_take_seed` pasa al primero que te
quede. Lo contrario —dejarte con la azada apuntando a un saco vacío— es una
negativa que no habrías provocado tú.

## Elegir qué sembrar

En el taller, debajo de las herramientas, una fila por cultivo con lo que llevas y
un botón que apunta la azada. Se construye en código a partir de `Crop.KINDS`, como
las recetas, así que un quinto cultivo sería una fila en una tabla y nada más.

El botón dice **«Puesta»** y sale deshabilitado en el que ya está elegido: así lo
mismo te dice qué puedes elegir y qué elegiste.

Y en el HUD, arriba a la izquierda, una línea: `Trigo 6`, o `Sin semillas`.

Texto y no icono con número como los cuatro materiales, y no es por vaguería: los
cuatro cultivos se distinguen **sobre el terreno** por silueta y color, pero
metidos en una caja de veinticuatro píxeles son cuatro manchas verdes. La palabra
es lo más pequeño que se lee.

## Cuatro pensamientos más

| Cuándo | Qué piensa |
| --- | --- |
| Intentas sembrar sin azada | Que la tierra está dura y hace falta una |
| Tienes azada y no semilla | Que salen de los arbustos |
| Un arbusto te da la primera | Que eso sí se puede sembrar |
| Cosechas por primera vez | Que de un grano han salido varios |

El último es el que cierra el círculo del juego, y por eso está: es el momento en
que el campo deja de ser una tecla y pasa a ser una inversión.

## Compruébalo

Pulsa F5.

1. Ponte en la hierba y pulsa `Espacio`: no pasa nada, la barra rápida parpadea y
   el cavernícola piensa en una azada.
2. Junta 2 madera y 2 piedra, hazla en el taller (`I`) y fíjate en que entra en la
   ranura **5**.
3. Vuelve a pulsar `Espacio`: sigue sin pasar nada, pero ahora parpadea el
   contador de semillas y te dice dónde buscarlas.
4. Recoge arbustos. Más o menos uno de cada dos te da un grano, y arriba a la
   izquierda aparece de cuál.
5. Con la azada en la mano y semilla en la mochila, `Espacio`: sale el brote, se
   gasta un grano y la azada baja un uso.
6. Abre el taller: las cuatro filas de semillas, con «Puesta» en la que estás
   sembrando. Cambia a cebada y siembra otra al lado.
7. Espera. La cebada madura en la mitad de tiempo que las lentejas.
8. `E` sobre una planta madura: la arranca y te devuelve **tres granos por uno**.
9. Siémbralos. Eso ya es una granja.

## Ficheros al terminar

<<<@crop_v1.gd as scripts/crop.gd>>>

<<<scripts/toolkit.gd>>>

<<<@hud_v1.gd as scripts/hud.gd>>>

<<<scripts/craft_menu.gd>>>

<<<scripts/thought.gd>>>

<<<scripts/instructions.gd>>>

<<<@main_v5.gd as scripts/main.gd>>>

<<<tools/make_icons.py>>>

<<<@hud_v1.tscn as scenes/hud.tscn>>>

<<<scenes/craft_menu.tscn>>>

## Y ahora qué

El juego ya hace lo que promete el nombre: despejas, siembras, cosechas y vuelves
a sembrar, en un mundo con sitios a los que ir a buscar lo que te falta. Lo que
no tiene es un solo sonido.
