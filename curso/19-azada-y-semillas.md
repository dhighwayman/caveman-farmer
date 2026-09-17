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

**`scripts/crop.gd`**

```gdscript
class_name Crop
extends Node2D

## What grows in a furrow: four crops, one scene and one table.
##
## They are the founder crops - wheat, barley, lentils and peas, the first four
## anybody sowed on purpose - and they differ in three numbers, so this is
## `Harvestable.KINDS` again with different columns. A kind's number is its *row*
## in crop.png, which is three frames wide, so a plant's frame is its kind times
## three plus how grown it is and there is nothing to keep in sync.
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

## How many frames of growth each crop is drawn in, and therefore how wide
## crop.png is.
const STAGES := 3

## Everything the four differ in: how long a stage takes and how many grains the
## ripe plant gives back for the one that went in.
##
## Fast and thin against slow and fat, which is the only decision a seed has to
## offer: barley is round in a day and a half, lentils take twice that and pay
## nearly double. `name` is what the workshop calls it.
const KINDS := {
	TRIGO: {"name": "Trigo", "grows": 6.0, "gives": 3},
	CEBADA: {"name": "Cebada", "grows": 4.5, "gives": 3},
	LENTEJA: {"name": "Lentejas", "grows": 9.0, "gives": 5},
	GUISANTE: {"name": "Guisantes", "grows": 7.5, "gives": 4},
}

## Which of the four this is. Set it before adding the node to the tree.
@export var kind := TRIGO

@onready var _sprite: Sprite2D = $Sprite2D

var _stage := 0
var _elapsed := 0.0


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < KINDS[kind]["grows"]:
		return
	_elapsed = 0.0
	_stage += 1
	_show()
	if ripe():
		set_process(false)
		ripened.emit()


## Whether there is anything to pull up. The field asks this before it charges
## for the effort, the same way a stripped bush is free to poke at.
func ripe() -> bool:
	return _stage >= STAGES - 1


## What pulling it up hands over, in grains of itself.
func harvest() -> int:
	return KINDS[kind]["gives"]


func _show() -> void:
	_sprite.frame = kind * STAGES + _stage
```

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

**`scripts/crop.gd`**

```gdscript
class_name Crop
extends Node2D

## What grows in a furrow: four crops, one scene and one table.
##
## They are the founder crops - wheat, barley, lentils and peas, the first four
## anybody sowed on purpose - and they differ in three numbers, so this is
## `Harvestable.KINDS` again with different columns. A kind's number is its *row*
## in crop.png, which is three frames wide, so a plant's frame is its kind times
## three plus how grown it is and there is nothing to keep in sync.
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

## How many frames of growth each crop is drawn in, and therefore how wide
## crop.png is.
const STAGES := 3

## Everything the four differ in: how long a stage takes and how many grains the
## ripe plant gives back for the one that went in.
##
## Fast and thin against slow and fat, which is the only decision a seed has to
## offer: barley is round in a day and a half, lentils take twice that and pay
## nearly double. `name` is what the workshop calls it.
const KINDS := {
	TRIGO: {"name": "Trigo", "grows": 6.0, "gives": 3},
	CEBADA: {"name": "Cebada", "grows": 4.5, "gives": 3},
	LENTEJA: {"name": "Lentejas", "grows": 9.0, "gives": 5},
	GUISANTE: {"name": "Guisantes", "grows": 7.5, "gives": 4},
}

## Which of the four this is. Set it before adding the node to the tree.
@export var kind := TRIGO

@onready var _sprite: Sprite2D = $Sprite2D

var _stage := 0
var _elapsed := 0.0


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < KINDS[kind]["grows"]:
		return
	_elapsed = 0.0
	_stage += 1
	_show()
	if ripe():
		set_process(false)
		ripened.emit()


## Whether there is anything to pull up. The field asks this before it charges
## for the effort, the same way a stripped bush is free to poke at.
func ripe() -> bool:
	return _stage >= STAGES - 1


## What pulling it up hands over, in grains of itself.
func harvest() -> int:
	return KINDS[kind]["gives"]


func _show() -> void:
	_sprite.frame = kind * STAGES + _stage
```

**`scripts/toolkit.gd`**

```gdscript
class_name Toolkit
extends RefCounted

## The five things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all five and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`5` work without a
## lookup table of its own - a fifth tool is a row here and one more line in the
## input map, and nothing else anywhere.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3
const HOE := 4

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the four differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two that help
## with no harvestable at all — and `acts` how the caveman moves while using it.
##
## The hoguera is the odd one and says something about the shape: it survives one
## "job", because its job is being put down. Carrying it and pressing the gather
## key plants it in the ground and it is gone from your hands, which is the same
## trick the rod pulled - what is in your hands decides what that key means - and
## it is why lighting a fire needed no key of its own either.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png")},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png")},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png")},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png")},
	HOE: {"name": "Azada", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_hoe.png")},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}


## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], RESOURCES[resource]])
	return " + ".join(parts)


## Whether a bag holds enough. Lives here rather than in each of the places that
## ask, so a greyed-out button and the refusal behind it can never disagree.
static func can_pay(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


static func cost_text(kind: int) -> String:
	return bill(KINDS[kind]["costs"])


static func affordable(carried: Dictionary, kind: int) -> bool:
	return can_pay(carried, KINDS[kind]["costs"])


## Draws a tool inside `box`, faded by `alpha`.
##
## These four used to be drawn here out of lines and triangles, on the grounds that
## a shape built from the table cannot fall out of step with it. What changed is
## that the tools stopped being icons: the caveman now holds them, drawn, in
## `player_tool.png`, and a line-drawn axe with a blade next to a sprite swinging a
## blunt stone mallet is exactly the falling out of step that reasoning was meant
## to prevent. So the picture comes from the same generated art as the sprite, and
## the table holds it in a column like everything else.
##
## Centred rather than stretched, because the icons are imported at the size the
## slot shows them: 22x20 after padding, the same in the quick bar and in the
## workshop. `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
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
@onready var _seed: Label = $Panel/Box/Seed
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


## What the hoe is set to sow, and how much of it is left.
##
## A line of text rather than an icon and a number like the four materials, and
## that is not laziness: the four crops are told apart on the ground by silhouette
## and colour, but shrunk into a 24 pixel box they are four green smudges. The
## word is the smaller thing to read.
func show_seeds(seeds: Dictionary, sowing: int) -> void:
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]


## No hoe in your hands. The quick bar is what was wrong, so the quick bar is what
## flashes - the same rule the material counters follow, which is that a refusal
## has to point at the thing that was missing.
func deny_tool() -> void:
	var tween := create_tween()
	tween.tween_property(_hotbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


func deny_seed() -> void:
	_flash(_seed, SHORT)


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
## Which crop the hoe should be set to sow next.
signal seed_picked(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
}
@onready var _shelter: Label = $Center/Panel/Box/Columns/Bench/Shelter
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _recipes: VBoxContainer = $Center/Panel/Box/Columns/Bench/Recipes
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close

var _buttons := {}  # Toolkit kind -> Button
var _seed_rows := {}  # Crop kind -> [Label, Button]
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	for kind in Toolkit.KINDS:
		_recipes.add_child(_build_recipe(kind))
	_build_seeds()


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
		energy: int, most: int, day: int, house: House,
		seeds := {}, sowing := Crop.NONE) -> void:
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
	for kind in _seed_rows:
		var count: int = seeds.get(kind, 0)
		_seed_rows[kind][0].text = "%s  %d" % [Crop.KINDS[kind]["name"], count]
		_seed_rows[kind][0].modulate = Color.WHITE if count > 0 else COST_TONE
		# Greyed with none of it, and pressed-looking with the hoe already set to
		# it: the button says both what you can choose and what you chose.
		_seed_rows[kind][1].disabled = count <= 0 or kind == sowing
		_seed_rows[kind][1].text = "Puesta" if kind == sowing else "Sembrar"


## What building the shelter would cost you next. The workshop is where you come
## to ask what you can afford, and a house you have to guess the price of is a
## house nobody builds.
static func _shelter_text(house: House) -> String:
	var stage := House.FLOOR if not house else house.next_stage()
	if stage == House.DONE:
		return "Terminado. Duerme dentro."
	return "%s: %s" % [House.STAGES[stage]["name"],
		Toolkit.bill(House.STAGES[stage]["costs"])]


## The seed shelf: one row per crop, with what you have of it and a button that
## points the hoe at it.
##
## Built here rather than laid out in the scene for the same reason the recipes
## are - `Crop.KINDS` decides how many rows there are, so a fifth crop is a row in
## a table and nothing else. And it lives in the bag column rather than on the
## bench because a seed is something you carry, not something you make.
func _build_seeds() -> void:
	var title := Label.new()
	title.text = "Semillas"
	_bag.add_child(title)
	for kind in Crop.KINDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var name_label := Label.new()
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_label)
		var button := Button.new()
		button.custom_minimum_size.x = 58.0
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(seed_picked.emit.bind(kind))
		row.add_child(button)
		_bag.add_child(row)
		_seed_rows[kind] = [name_label, button]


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

**`scripts/thought.gd`**

```gdscript
extends CanvasLayer

## What the caveman works out for himself, once each.
##
## The game had a table of keys on the menu, which is where a manual goes and not
## where anybody reads one. This is the same knowledge delivered where it is
## useful: the first time he stands under a tree he thinks about how to fell it,
## the first time he has felled one by hand he thinks about an axe, and the first
## time he cannot keep his eyes open he thinks about fire. Nothing is explained
## before it can be done.
##
## Three rules hold it together:
##
## - **A hint is a row.** `HINTS` is the whole script of the tutorial. Adding one
##   is a line here plus the one place in `main.gd` that knows the moment has
##   arrived, which is always a place that already knew.
## - **Once, ever.** `think` remembers what it has said, and returns whether it
##   actually said it - so the caller can try several in order of importance and
##   stop at the first that was news.
## - **He thinks, he does not instruct.** Every line is first person. "Pulsa E
##   para talar" is a tooltip; "si me pongo debajo y pulso E puedo tirarlo" is a
##   man working something out, and it teaches the same key.
##
## And one that was learned by getting it wrong. **Two of these are not the same
## kind of thing**, and for a long while they were delivered as if they were.
##
## Saying what a place is called is ambience: you can miss it, and missing it
## costs nothing. Telling you which key fells a tree is the game explaining
## itself, and a player who walks past that is a player who does not know how to
## play. Both used to drift in at the top of the screen and fade out after three
## seconds whether you had read them or not.
##
## So the table has a `press` column. A row with one is a **lesson**: the world
## stops, a card comes up in the middle of the screen with the key drawn on it,
## and it stays until you press that key - which is the point, because there is no
## button to click past, so the only way out of being told what `E` does is to do
## it. A row without one is a **thought**, and drifts by as before. The zones'
## lines always drift: they come in through `text` and have no key at all.
##
## The zones are not in this table: their line lives in `World.ZONES` next to
## everything else about them, and arrives here through `think` as text.

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"sembrar": {"press": &"plant", "key": "Espacio",
		"text": "Tierra blanda y sin nada encima. Con Espacio puedo hundir aquí una semilla."},
	&"azada": {"press": &"craft", "key": "I",
		"text": "La tierra está dura. Con las manos no hago un surco: necesito una azada, y llevarla puesta. 2 madera y 2 piedra en el taller."},
	&"semillas": {"press": &"gather", "key": "E",
		"text": "Tengo la azada pero nada que meter en el surco. Las semillas salen de los arbustos, más o menos una de cada dos."},
	&"semilla_hallada": {"press": &"craft", "key": "I",
		"text": "Entre las hojas había grano. Esto sí se puede sembrar: en el taller elijo cuál de los que llevo."},
	&"cosecha": {"press": &"", "key": "",
		"text": "De un grano han salido varios. Si sigo así, esto no se acaba nunca."},
	&"talar": {"press": &"gather", "key": "E",
		"text": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes."},
	&"recoger": {"press": &"gather", "key": "E",
		"text": "Eso está en el suelo. Con E lo recojo, y apenas cansa."},
	&"taller": {"press": &"craft", "key": "I",
		"text": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo."},
	&"hacha": {"press": &"craft", "key": "I",
		"text": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I."},
	&"con_hacha": {"press": &"gather", "key": "E",
		"text": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad."},
	&"mena": {"press": &"gather", "key": "E",
		"text": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo."},
	&"pico": {"press": &"craft", "key": "I",
		"text": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller."},
	&"con_pico": {"press": &"gather", "key": "E",
		"text": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella."},
	&"cansado": {"press": &"craft", "key": "I",
		"text": "No me tengo en pie. Tengo que dormir, y para dormir hace falta una hoguera: 3 madera y 1 hierba en el taller."},
	&"hoguera_mano": {"press": &"gather", "key": "E",
		"text": "La hoguera en la mano. Con E la dejo encendida donde esté."},
	&"hoguera_puesta": {"press": &"rest", "key": "R",
		"text": "Ya arde. Pulsando R a su lado duermo hasta el amanecer. Le quedan tres noches."},
	&"sin_hoguera": {"press": &"craft", "key": "I",
		"text": "Aquí no pego ojo. Me hace falta una hoguera encendida al lado."},
	&"al_raso": {"press": &"build", "key": "B",
		"text": "Dormir al raso es dormir a medias. Con un techo sobre el fuego amanecería entero."},
	&"mar": {"press": &"", "key": "",
		"text": "El mar abierto. Aquí abajo los peces tienen que ser mucho más grandes que en el río."},
	&"rio": {"press": &"craft", "key": "I",
		"text": "El río. Debajo se mueve algo, pero con las manos no saco nada. Una caña: 1 madera y 1 hierba."},
	&"con_cana": {"press": &"gather", "key": "E",
		"text": "Con la caña. Desde la arena, donde el agua burbujea, pulso E y echo el sedal."},
	&"mapa": {"press": &"map", "key": "M",
		"text": "Esto es mucho más grande de lo que pensaba. Con la M puedo hacerme una idea de por dónde ando."},
	&"vado": {"press": &"", "key": "",
		"text": "Piedras que asoman. Por aquí se cruza el río sin nadar."},
	&"puente": {"press": &"build", "key": "B",
		"text": "Si junto madera puedo tender un puente desde la orilla con la B, y cruzar por donde me convenga."},
	&"refugio": {"press": &"build", "key": "B",
		"text": "Con piedra y madera de sobra, aquí mismo podría levantar un refugio con la B."},
}

## How long a thought stays up: a little to read the words, and a little more per
## letter. A short line and a long one get the same time to be noticed and
## different time to be read.
const LINGER := 2.6
const PER_LETTER := 0.045
const FADE := 0.3

## The beat. For a third of a second the world runs at a sixth of its speed while
## the bubble arrives, and then it does not.
##
## Fading a panel in at the top of the screen is easy to walk straight past, and
## a hint you walked past is a hint that did not happen. Something *stopping* is
## not: the eye goes to it before you have decided to look. Short enough that it
## reads as a beat rather than as the game hanging, and not a full stop, because
## freezing solid looks like a crash and stopping short of it looks deliberate.
##
## `Engine.time_scale` rather than `get_tree().paused`, and that is the whole
## reason this is safe: the tree's pause has an owner - the workshop takes it and
## the workshop gives it back - and a second thing pausing and unpausing
## underneath it would hand the workshop a running game. Nothing else in the
## codebase touches the time scale, so there is nobody to disagree with.
const BEAT := 0.32
const BEAT_SCALE := 0.15

## How long the bubble takes to float up into place.
const POP := 0.26

@onready var _bubble: Bubble = $Bubble

## Handed over by `main.gd`, like the HUD's. A thought arriving is the one moment
## in the game that stops the world, and stopping the world silently is a lot to
## ask of two seconds of slow motion.
var _sound: Sound = null

@onready var _lesson: Lesson = $Lesson

var _said := {}
var _queue: Array[Dictionary] = []
var _busy := false
## Whether *this* is what paused the tree. The workshop and the map pause it too,
## and handing one of them back a running game would be worse than any hint.
var _paused_it := false


func _ready() -> void:
	_bubble.modulate.a = 0.0
	_lesson.visible = false
	# A lesson stops the tree, and a stopped node hears no keyboard - the same
	# rule every overlay in this game learned the hard way.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	# A thought still inside its beat when the scene changes would leave the whole
	# engine running at a sixth speed, on the menu and for ever.
	Engine.time_scale = 1.0


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
##
## `text` is for thoughts whose words belong somewhere else - the zones keep
## theirs in `World.ZONES` - and an empty one means look the id up in `HINTS`.
func use_sound(sound: Sound) -> void:
	_sound = sound


func think(id: StringName, text := "") -> bool:
	if _said.has(id):
		return false
	var hint: Dictionary = HINTS.get(id, {})
	var words: String = text if not text.is_empty() else hint.get("text", "")
	if words.is_empty():
		return false
	_said[id] = true
	# A line passed in is a zone's, and a zone is a place rather than a rule, so
	# it never stops the game however it was declared.
	_queue.append({
		"text": words,
		"press": &"" if not text.is_empty() else hint.get("press", &""),
		"key": "" if not text.is_empty() else hint.get("key", ""),
	})
	if not _busy:
		_speak()
	return true


## Whether something has been thought already. Asked by the few triggers that
## want to wait until an earlier hint has landed before offering the next one.
func known(id: StringName) -> bool:
	return _said.has(id)


## What is on the card right now, or empty. Also the flag that says a lesson is
## up: `_unhandled_input` has nothing else to test.
var _waiting_for := &""


## The key that gets you out of a lesson, and nothing else. `ui_cancel` is not
## accepted on purpose - being able to dismiss it without learning the key is
## exactly the hole this was built to close.
##
## `_input` and not `_unhandled_input`, which is the one place in this game that
## does not follow the overlay rules, and deliberately. A card holds the whole
## game still until its key is pressed, so a key that never arrives is not a
## missed hint, it is a frozen game - and `_unhandled_input` only ever sees what
## nothing else wanted. `Espacio` is `ui_accept`: any focused `Button` anywhere in
## the tree eats it to activate itself, and a lesson whose key is `Espacio` would
## then be undismissable. Listening first, and consuming only while a card is
## actually up, cannot be shadowed by anything.
func _input(event: InputEvent) -> void:
	if _waiting_for.is_empty() or not event.is_action_pressed(_waiting_for):
		return
	get_viewport().set_input_as_handled()
	_waiting_for = &""
	_lesson.visible = false
	if _paused_it:
		_paused_it = false
		get_tree().paused = false
	_speak()


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var next: Dictionary = _queue.pop_front()
	if not String(next["press"]).is_empty():
		_teach(next)
		return
	var words: String = next["text"]
	_bubble.show_text(words)
	_bubble.pop = 0.0

	if _sound:
		_sound.play(&"pensar")
	_hold_the_world()
	var up := create_tween()
	# Real seconds, not game seconds: the bubble has to arrive *during* the beat
	# rather than be slowed down by it, which would leave it still sliding into
	# place once the world was moving again.
	up.set_ignore_time_scale(true)
	up.tween_property(_bubble, "modulate:a", 1.0, FADE)
	up.parallel().tween_property(_bubble, "pop", 1.0, POP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	await _real(LINGER + words.length() * PER_LETTER).timeout
	var down := create_tween()
	down.set_ignore_time_scale(true)
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()


## Puts a lesson up and stops everything until the key is pressed.
##
## Note what it does *not* do: no beat, no slow motion, no fade. Those exist to
## make something you might miss harder to miss, and this one cannot be missed -
## the game is not going anywhere until you press the key.
func _teach(hint: Dictionary) -> void:
	if _sound:
		_sound.play(&"pensar")
	_lesson.show_lesson(hint["text"], hint["key"])
	_lesson.visible = true
	_waiting_for = hint["press"]
	# Nothing else may hold the keyboard while the card is up. Belt and braces
	# next to listening in `_input`, and right on its own terms: the card is
	# modal, so a button left focused behind it is a button that should not be.
	get_viewport().gui_release_focus()
	if not get_tree().paused:
		_paused_it = true
		get_tree().paused = true


func _hold_the_world() -> void:
	Engine.time_scale = BEAT_SCALE
	# Two thoughts are always a whole `LINGER` apart, so this can never be undone
	# early by the next one.
	await _real(BEAT).timeout
	Engine.time_scale = 1.0


## A timer in real seconds that keeps counting through a pause. Reading takes as
## long as it takes whatever the world is doing, and the beat has to end even if
## the workshop was opened during it.
func _real(seconds: float) -> SceneTreeTimer:
	return get_tree().create_timer(seconds, true, false, true)
```

**`scripts/instructions.gd`**

```gdscript
extends CanvasLayer

## The keys, from the menu. A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.
##
## It is no longer where you learn them, though - that is `thought.gd`, which
## tells you about a key at the moment it would be useful. This is the reference
## you come back to, which is why it can afford to list the same key three times:
## `E` means something different with empty hands, with a rod and with a fire.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["Espacio / Intro", "Sembrar, con la azada en la mano y semilla en la mochila"],
	["E / F", "Talar, romper, recoger o cosechar lo que pisas"],
	["1 - 5", "Coger o dejar una herramienta de la barra"],
	["E / F", "Con la caña, pescar donde el agua burbujea"],
	["E / F", "Con la hoguera, dejarla encendida en el suelo"],
	["B", "Levantar el refugio, o tender un puente desde la orilla"],
	["R", "Dormir hasta el amanecer, al lado de una hoguera"],
	["M", "Mirar el mapa del mundo y dónde estás"],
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

## What pushing a seed into the soil takes out of you, what pulling a ripe plant
## up does, and what banking a fire up and getting it lit does.
const PLANT_ENERGY := 2
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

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
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
## Crop kind -> grains of it in the bag, and which of them the hoe is set to put
## in the ground. Two dictionaries rather than four more entries in `_carried`,
## because the grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var _seeds := {}
var _sowing := Crop.NONE
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fires := {}  # Vector2i -> Campfire
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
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
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()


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
	_notice(cell)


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
	if event.is_action_pressed("map"):
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			House.footprint(_house.origin) if _house else [],
			_fires.keys(), _decks.keys())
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
			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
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


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
func _notice(cell: Vector2i) -> void:
	var zone := World.zone_at(cell)
	if _thought.think(StringName("zona_%d" % zone),
			World.ZONES[zone]["thought"]):
		return
	if zone == World.VADO and _thought.think(&"vado"):
		return
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if zone != World.zone_at(World.START) and _thought.think(&"mapa"):
		return

	for step: Vector2i in _around(1):
		var prop: Harvestable = _props.get(cell + step)
		if prop and prop.workable() and _notice_prop(prop.kind):
			return

	if _notice_water(cell):
		return
	if World.sowable(cell) and not _props.has(cell) and not _crops.has(cell) \
			and _thought.think(&"sembrar"):
		return
	if Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
		return


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA:
			fresh = true
	if not sea and not fresh:
		return false
	if _tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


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

## Breaks the ground and puts a seed in it. Three things have to be true, and each
## of them is refused somewhere that can say why.
func _on_plant_requested() -> void:
	var cell := _player_cell()
	# Seed only takes where the table says it does, which is the plain and the
	# marsh. The world got fifty times bigger; the farm did not.
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	# Bare hands do not break ground. The hoe has to be *in them*, like the rod
	# for a cast, because a tool you own but have not reached for is a tool you
	# are not using - and it wears, so a field costs more than the seed.
	if _held != Toolkit.HOE:
		_hud.deny_tool()
		_thought.think(&"azada")
		return
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	_wear(Toolkit.HOE)
	var sown := _sowing
	_take_seed(sown)

	await _player.action_hit

	_ground.till(cell)

	var crop := CropScene.instantiate()
	crop.kind = sown
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return

	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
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
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(cell)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the soil tilled - a field
## you cleared once stays a field.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_give_seed(still.kind, still.harvest())
	still.queue_free()
	_thought.think(&"cosecha")


## Takes one grain out of the bag, and forgets the crop entirely when that was the
## last one - `_seeds` holds only what you have, like every other dictionary here.
func _take_seed(kind: int) -> void:
	_seeds[kind] -= 1
	if _seeds[kind] <= 0:
		_seeds.erase(kind)
		_sowing = _first_seed()
	_show_seeds()


func _give_seed(kind: int, amount: int) -> void:
	_seeds[kind] = _seeds.get(kind, 0) + amount
	# The first seed you ever see is the one the hoe is set to, so that finding
	# one and sowing it is two actions rather than three.
	if _sowing == Crop.NONE:
		_sowing = kind
	_show_seeds()


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func _first_seed() -> int:
	for kind in Crop.KINDS:
		if _seeds.has(kind):
			return kind
	return Crop.NONE


## Sets the hoe to a crop, if there is any of it left to sow.
func _sow_with(kind: int) -> void:
	if not _seeds.has(kind):
		return
	_sowing = kind
	_show_seeds()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_seeds, _sowing)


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
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired():
		_thought.think(&"cansado")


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
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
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
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.died.connect(func() -> void: _fires.erase(cell))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_thought.think(&"hoguera_puesta")


## The fire you could lie down beside, or null.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire:
			return fire
	return null


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")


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
## nothing already standing, growing or burning on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell) \
				or _fires.has(cell):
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
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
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
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house,
		_seeds, _sowing)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
		_thought.think(&"semilla_hallada")
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return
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
    "c": (176, 148, 118, 255),   # the line, and the lashing on the hoe
    "f": (132, 116, 100, 255),   # the float
    "s": (150, 146, 140, 255),   # the lit face of a stone blade
    "k": (96, 94, 92, 255),      # its shaded face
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

# The hoe is here rather than in a generated batch for the same reason the rod is,
# and then one more: it arrived late. Regenerating `tool_icons` to add a fourth
# would have redrawn the axe, the pick and the fire along with it, because the
# batch is what shares a palette - three icons you are happy with are not worth
# risking on a fourth. Drawn against `TOOL_PALETTE` it sits with them anyway.
#
# It is read as a diagonal handle with a stone blade lashed across its foot. The
# blade is *wider than it is deep*, which is the one thing that stops it reading
# as a pick: a pick is a spike and a hoe is an edge, and at twenty pixels that
# difference is about four of them.
HOE = [
    "..................",
    "..............ww..",
    ".............wwd..",
    "............wwd...",
    "...........wwd....",
    "..........wwd.....",
    ".........wwd......",
    "........wwd.......",
    ".......wwd........",
    "......cwwd........",
    ".....ccwdc........",
    "....sscwd.........",
    "...ssssk..........",
    "..sssskk..........",
    "..sssskk..........",
    "...ssskk..........",
    "....skk...........",
    "..................",
]

ICONS = [("icon_fish", FISH, PALETTE), ("icon_rod", ROD, TOOL_PALETTE),
         ("icon_hoe", HOE, TOOL_PALETTE)]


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

[node name="Seed" type="Label" parent="Panel/Box"]
layout_mode = 2
text = "Sin semillas"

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
text = "1-5 coge una herramienta. Para sembrar hace falta la azada en la mano."
vertical_alignment = 1

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```

## Y ahora qué

El juego ya hace lo que promete el nombre: despejas, siembras, cosechas y vuelves
a sembrar, en un mundo con sitios a los que ir a buscar lo que te falta. Lo que
no tiene es un solo sonido.
