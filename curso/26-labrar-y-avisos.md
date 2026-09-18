# 26. Labrar y sembrar, semillas en la barra, y avisos que no interrumpen

Esta lección no añade nada al juego. Quita.

Son cuatro cambios y los cuatro salen de jugar un rato y anotar lo que molesta,
que es la única forma de encontrarlos:

- Sembrar era **una acción** que hacía dos trabajos.
- Elegir la semilla estaba **en el taller**, tres teclas dentro de una pantalla
  que pausa el juego.
- El recuadro de la casilla estaba **siempre**.
- Y las pistas, al empezar, llegaban **todas a la vez**.

## Labrar no es sembrar

Hasta ahora `Espacio` abría la tierra y metía la semilla de una vez, con la azada
en la mano. Funciona, y es mentira sobre el trabajo que estás haciendo.

Un campo se abre **una vez** y se siembra **todas las temporadas**. Metiéndolo
todo en una acción, cada semilla que ponías en tierra que ya habías cavado te
cobraba la cavada otra vez. Así que se parte en dos, y el precio se parte con
ellas:

```gdscript
const TILL_ENERGY := 3
const PLANT_ENERGY := 1
```

Tres contra uno, porque el trabajo de un campo es la azada; la semilla es un
gesto de la mano. Y el surco **sobrevive a la cosecha**:

```gdscript
var _tilled := {}
```

Un diccionario más de los que solo guardan lo que existe. Cosechar borra la
planta y deja la casilla ahí dentro, así que la siguiente semilla entra directa.
Eso es lo que hace que un campo sea un campo y no un sitio donde cavas cada
mañana.

### Labrar no necesitó tecla

Esto es lo bonito del cambio, y no es casualidad: es la regla de la lección 12
cobrándose otra factura. Sin nada que trabajar debajo, **lo que llevas en las
manos decide qué hace la `E`**.

```gdscript
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _held == Toolkit.HOE:
			_till(cell)
		return
```

La caña echa el sedal, la hoguera se queda en el suelo, la azada abre el surco.
Una acción nueva, una línea, ninguna tecla, ningún gesto nuevo y ninguna fila
nueva en la tabla de instrucciones más allá de la suya.

## Las semillas, en la barra

«No sé muy bien cómo se eligen las semillas» es una frase que mata un diseño, y
tenía razón: se elegían en el taller, que es una pantalla que pausa el juego. Eso
es un **ajuste**, y de qué grano sale la próxima semilla no es un ajuste, es una
decisión que tomas de pie en el campo.

Así que van a la barra rápida, que es donde están las decisiones que se toman de
pie. Cinco herramientas del `1` al `5`, cuatro cultivos del `6` al `9`.

```gdscript
const TOOL := 0
const SEED := 1
const SEED_KEY := 6
```

Y aquí viene lo que merece la pena entender: **es el mismo widget**. `ToolSlot`
gana una variable `holds` y lee una tabla o la otra. No dos huecos parecidos: uno.
Porque el sentido de meter la semilla en la barra rápida es que elegir qué sembrar
se parezca *exactamente* a elegir qué blandir, y dos widgets se separarían — y lo
primero que se separaría es justo lo que importa.

Lo mismo con la fila:

```gdscript
@export var holds := ToolSlot.TOOL
...
	for kind in (Crop.KINDS if holds == ToolSlot.SEED else Toolkit.KINDS):
```

`ToolRow` se usa ya tres veces sin cambiarle una línea: las cinco herramientas de
la barra, las cuatro semillas al lado, y la mitad del taller.

### Cuatro montoncitos de grano

Un hueco de semilla no puede llevar el dibujo de la planta. Eso ya lo sabíamos de
la lección 19: los cuatro cultivos metidos en una caja de 22 píxeles son cuatro
manchas verdes. Por eso el HUD pone el **nombre** en una esquina.

Pero el nombre no vale para cuatro huecos a la vez. Lo que sí se distingue a ese
tamaño es el **color**, así que el grano se dibuja, y su color es una columna más
de `Crop.KINDS`:

```gdscript
	TRIGO: {"name": "Trigo", "grows": 6.0, "gives": 3,
		"tint": Color(0.90, 0.74, 0.34)},
```

Una columna y no una paleta en `tool_slot.gd`, por la misma razón que `chart` está
en `World.ZONES`: un cultivo que añadas es una fila, y un cultivo sin color es un
hueco que no distingues del de al lado.

Tres granos y no uno, colocados a mano y no en línea, que es exactamente lo que
aprendieron las piedras de la hoguera en la lección 17: uno solo parece un fallo y
tres descolocados parecen un puñado.

Y debajo, un **número** en vez de la barra de desgaste:

```gdscript
	if holds == SEED:
		...
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return
```

No es una decisión de estilo. La vida de una herramienta es una fracción de un
total conocido, y eso lo dice una barra de un vistazo. Un puñado de grano **no
tiene máximo**, así que una barra tendría que inventarse uno.

Fíjate también en `FOOT_HEIGHT`: la banda de debajo de la caja mide para un dígito
y no para la barra que casi siempre lleva, porque nueve huecos que no se pusieran
de acuerdo en su altura harían escalones a lo largo de la pantalla.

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
var _pulse: Tween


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
	_sprite.frame = kind * STAGES + _stage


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

**`scripts/tool_slot.gd`**

```gdscript
class_name ToolSlot
extends Control

## One thing you can reach for, drawn: the key that reaches for it, its picture,
## and a strip underneath saying how much of it you have.
##
## The slot always knows what it is for, whether or not you own any, and draws a
## ghost of it when you do not — so the quick bar tells you what `3` will hold
## before you have a pick to put there.
##
## It holds either a **tool** or a **seed**, which is one widget with a branch in
## it rather than two widgets, and that is deliberate: the whole point of putting
## seed in the quick bar is that choosing what to sow should look exactly like
## choosing what to swing. Two widgets would drift apart, and the first thing to
## drift would be the thing that matters.
##
## The seed half exists because the crop you were about to sow used to be chosen
## in the workshop, three keys deep, and shown as a line of text in the corner.
## That is a setting, not a choice you make while working.

## Emitted when the slot is clicked with something in it.
signal picked(kind: int)

const FRAME := Color(0.42, 0.35, 0.25)
const FRAME_HELD := Color(1.00, 0.87, 0.55)
const BACK := Color(0.09, 0.08, 0.06, 0.88)
const BACK_HELD := Color(0.24, 0.20, 0.14, 0.92)
const KEY := Color(0.95, 0.92, 0.84, 0.45)
const WEAR_BACK := Color(0.16, 0.13, 0.10)
const WEAR_FULL := Color(0.44, 0.76, 0.36)
const WEAR_LOW := Color(0.82, 0.28, 0.24)

## How faint the picture of a tool you have not made yet is.
const GHOST := 0.22

## Below this fraction of its life a tool's bar turns red, so it warns you before
## it breaks rather than after.
const WARN := 0.35

## The slot read from the top down: the key number, the box the thing sits in, and
## the band underneath that says how much of it you have.
##
## `FOOT_HEIGHT` is tall enough for a digit rather than for the wear bar it mostly
## holds, so that a slot of seed and a slot of tool come out exactly the same
## height. Nine slots in a row that did not agree on that would step up and down
## along the bottom of the screen.
const WIDTH := 28.0
const KEY_HEIGHT := 10.0
const BOX_HEIGHT := 26.0
const FOOT_HEIGHT := 10.0
const BAR_HEIGHT := 3.0
const PADDING := 3.0

## Which of the two tables this slot reads: `Toolkit.KINDS` or `Crop.KINDS`.
const TOOL := 0
const SEED := 1

## Where the seed keys start. Five tools take `1` to `5`, so the four crops take
## `6` to `9` - which is why a kind's number can still be its key with two tables
## sharing one row of keys, and why there is no tenth of anything.
const SEED_KEY := 6

## What this slot is for, and which of the two tables that means. Set both before
## adding the node to the tree.
var kind := Toolkit.NONE
var holds := TOOL

## Whether this is a place in the quick bar — which is what puts a key number
## over it and a wear bar under it — or just the picture beside a recipe.
var in_bar := true

## How many jobs the tool has left, or how many grains of the crop are in the bag.
## One number either way, which is what lets one slot draw both.
var _uses := 0
var _held := false


func _ready() -> void:
	var height := BOX_HEIGHT
	if in_bar:
		height += KEY_HEIGHT + FOOT_HEIGHT + 1.0
	custom_minimum_size = Vector2(WIDTH, height)


## `uses` is how many jobs the tool has left, zero for one you have not made.
func show_tool(uses: int, held: bool) -> void:
	_uses = uses
	_held = held
	queue_redraw()


## The key this slot answers to. Its number in whichever table it reads, shifted
## past the tools if it is a seed.
func key() -> int:
	return kind + (SEED_KEY if holds == SEED else 1)


func _gui_input(event: InputEvent) -> void:
	if _uses > 0 and event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		picked.emit(kind)
		accept_event()


func _draw() -> void:
	var top := 0.0
	if in_bar:
		top = KEY_HEIGHT
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, font.get_ascent(font_size)),
			str(key()), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	var faint := 1.0 if _uses > 0 or not in_bar else GHOST
	if holds == SEED:
		Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
	else:
		Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint)

	if not in_bar or _uses <= 0:
		return

	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED:
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return

	# The wear bar, the same shape as the energy bar and for the same reason:
	# a number would make you read, where a bar you take in while walking.
	var most: int = Toolkit.KINDS[kind]["uses"]
	var left := float(_uses) / most
	var bar := Rect2(1.0, box.end.y + 1.0, WIDTH - 2.0, BAR_HEIGHT)
	draw_rect(bar, WEAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)
```

**`scripts/tool_row.gd`**

```gdscript
class_name ToolRow
extends HBoxContainer

## A row of slots, built in table order so a slot's position *is* its key.
##
## Used three times without a line changed: the five tools of the quick bar, the
## four seeds beside them, and the tool half of the workshop's bag. Three
## placements of one row rather than three widgets, so what you reach for while
## working and what you look at while crafting can never show different things.
##
## `holds` picks the table, and that is the whole difference between the row of
## tools and the row of seed. Two tables, one row, one set of keys.

signal tool_picked(kind: int)

## Which table this row is for: `ToolSlot.TOOL` or `ToolSlot.SEED`. Exported so
## the seed row is a checkbox in the scene rather than a second script.
@export var holds := ToolSlot.TOOL

var _slots := {}  # kind -> ToolSlot


func _ready() -> void:
	for kind in (Crop.KINDS if holds == ToolSlot.SEED else Toolkit.KINDS):
		var slot := ToolSlot.new()
		slot.kind = kind
		slot.holds = holds
		slot.picked.connect(tool_picked.emit)
		add_child(slot)
		_slots[kind] = slot


## `tools` is kind -> uses left, or crop -> grains in the bag, holding only what
## you actually have; `held` is the one in your hands.
##
## One function for both, because both questions are "how many, and which one is
## in use" - and the slot does not care which table the number came out of.
func show_tools(tools: Dictionary, held: int) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held)
```

En `scenes/hud.tscn`, el `Hotbar` pasa a llevar un `HBoxContainer` llamado `Bar`
con las dos filas dentro, separadas 10 píxeles para que se lean como dos grupos:

- `Bar/Slots` — `tool_row.gd`, tal cual estaba.
- `Bar/Seeds` — `tool_row.gd` otra vez, con `Holds` a `1`.

Y en el Input Map, cuatro entradas nuevas.

| Acción | Tecla |
| --- | --- |
| `slot_6` | `6` |
| `slot_7` | `7` |
| `slot_8` | `8` |
| `slot_9` | `9` |

## Fuera el recuadro

El recuadro de la casilla activa lleva en el juego desde la lección 4. En la 25 se
quedó solo para un caso, el de la tierra que vas a sembrar. Ahora se va del todo, y
`scripts/highlight.gd` se **borra**.

El argumento es el mismo de la 25, llevado hasta el final. Estaba en pantalla todo
el rato que andabas, y algo que está siempre no es información: es mobiliario. Y lo
que decía, ya lo sabías, porque estaba dibujado alrededor de tus propios pies. Lo
que sí es información es el objeto que se enciende — y **el silencio cuando no hay
nada que hacer es la señal más fuerte de las dos**.

Borra el nodo `Highlight` de `main.tscn` y el fichero.

## Y las pistas, escalonadas

Esta es la que más vueltas tiene, porque «agobia al principio» no se arregla con
un número.

### Primero: los sitios no son reglas

Había trece zonas, y cada una **paraba el mundo** para decir cómo se llamaba.

Eso es confundir tres cosas distintas que el juego tiene que decir:

| Qué es | Cómo llega | Si te lo pierdes |
| --- | --- | --- |
| Una **regla** — qué tecla tala | Tarjeta: el árbol se para y espera su tecla | No sabes jugar |
| Algo que **nota** | Burbuja, con su respiro de cámara lenta | Nada |
| **Dónde estás** | Cartel que se va solo | Nada: el sitio sigue ahí |

Así que aparece `notice.gd`, el tercero, y es el más barato de todos: sin respiro,
sin cámara lenta, sin tecla, sin cola. Entra por arriba, se queda lo que se tarda
en leerlo, y se va.

Dos líneas, y pesan distinto. El **nombre** es lo que venías a ver y se lee de un
golpe. La **frase** de debajo es para qué sirve el sitio, y solo sale **la primera
vez**, porque después ya lo sabes.

```gdscript
func _arrive(zone: int) -> void:
	_jukebox.play(World.ZONES[zone]["music"])
	var line := ""
	if not _seen.has(zone):
		_seen[zone] = true
		line = World.ZONES[zone]["note"]
```

La columna `thought` de `World.ZONES` se llama ahora `note`, y ya **no empieza por
el nombre de la zona** — el cartel lo dibuja encima como título, así que una frase
que volviera a nombrar el sitio lo diría dos veces.

Con eso, `think` se queda más simple de lo que estaba: ya no le pasa nadie texto
de fuera, así que todas las filas salen de `HINTS` y la función se lee de un
tirón.

### Segundo: solo lo que puedes hacer *ahora*

Todos los disparadores hacen ya la misma pregunta, y conviene decirla en voz
alta: **¿puede hacer esto ahora mismo?** No «está cerca». No «existe».

Dos cambios, y los dos son además más correctos:

```gdscript
	var prop: Harvestable = _props.get(cell)
	if prop and prop.workable() and _notice_prop(prop.kind):
		return
```

La pista del recurso mira **la casilla que pisa**, no las nueve de alrededor. Que
es lo que debió mirar siempre: la casilla activa es la de los pies, así que un
árbol a dos pasos es un árbol al que la `E` no llega. Mirando las nueve, te
explicaba cosas por las que estabas *pasando*.

Y la del campo espera a que tengas grano:

```gdscript
func _notice_field(cell: Vector2i) -> bool:
	if _seeds.is_empty() or not _sowable(cell):
		return false
	if _tilled.has(cell):
		return _thought.think(&"sembrar")
	if not _tools.has(Toolkit.HOE):
		return _thought.think(&"azada")
	return _thought.think(&"labrar")
```

«Aquí se puede labrar» saltaba en cuanto pisabas la llanada, que son los primeros
diez segundos de la partida, antes de que exista una semilla en el mundo, sobre un
trabajo que no puedes empezar y que habría que volver a explicarte más tarde.
Ahora los arbustos te dan el grano primero, y **el grano es lo que hace que la
tierra merezca mención**.

Lo mismo con el refugio, que espera a que el taller sea una idea que ya ha tenido:
poder pagar un suelo llega pronto, y «aquí podrías levantar un refugio» dicho
antes de su primera herramienta es un menú que no tiene razón para abrir.

### Y tercero: racionadas

Todo lo anterior seguía sin bastar, y la razón es que al principio **todo es
nuevo**. Das cuatro pasos y cuatro cosas distintas son verdad por primera vez a la
vez. Cada tarjeta es razonable y la secuencia es un muro.

```gdscript
const APART := 20.0
```

Una lección que llegue a menos de veinte segundos de la anterior no se encola: se
**rechaza**.

Y ahí está el truco, que es lo único de esta sección que no es obvio. Rechazar no
es retrasar. No se marca como dicha, así que **se vuelve a ofrecer** la próxima vez
que el momento llegue — y el momento vuelve, porque `_notice` corre cada vez que
cambias de casilla. Una cola entregaría el mismo muro unos segundos después. No hay
ninguna prisa: estás de pie en la llanada y el árbol no se va a ninguna parte.

```gdscript
	if not String(hint["press"]).is_empty() and not ready():
		return false
```

Solo las lecciones. Los pensamientos de la burbuja no se racionan nunca, porque
perderse uno no cuesta nada. Y el reloj es de segundos reales, de `Time`, porque
una tarjeta pausa el árbol: si contara tiempo de juego, quitarte dos tarjetas
seguidas no costaría tiempo ninguno.

## Y el ruido

`pensar` estaba a -13 dB, al lado del hacha. O sea que tener una idea sonaba casi
como talar un árbol, y a diferencia del hacha llega sin que lo pidas, que es lo que
lo hacía sobresaltar más que sonar fuerte.

```gdscript
	&"pensar": {"clip": preload("res://assets/audio/sfx/pensar.wav"), "db": -21.0},
```

A -21 se mete **por debajo de los pasos**. Es el único sonido de la tabla que no es
una cosa pasando en el mundo: los demás son una mano dando en algo, y ese es el
juego hablando. Un sonido que hace la interfaz tiene que ser más callado que el
mundo que interrumpe.

## Compruébalo

Pulsa F5. Lo importante de esta lección es lo que **no** pasa.

1. Al despertar: un cartel que dice `La llanada` y su frase, y se va solo. Sin
   pausa, sin cámara lenta y sin tarjeta.
2. Anda un rato por la llanada sin pisar nada: **ninguna pista**. Antes te caían
   tres en el primer minuto.
3. Ponte encima de un árbol: ahí sí, la tarjeta de talar. Pásate por al lado sin
   pisarlo: nada.
4. Talar a mano y luego pisar otro árbol dentro de veinte segundos: la tarjeta del
   hacha **no** sale todavía. Sigue andando y vuelve a pisar uno: ahora sí.
5. Pela arbustos hasta que salga grano. Los huecos 6 a 9 se llenan, cada cultivo de
   su color, con su número debajo.
6. Pulsa `8` sin lentejas: suena la negativa. Con lentejas: se enciende el hueco.
7. Ponte en hierba pelada con la azada en la mano y pulsa `E`: surco. Pulsa
   `Espacio`: semilla.
8. Cosecha esa planta y pulsa `Espacio` otra vez **sin volver a labrar**: entra
   directa. El surco sigue ahí.
9. Y el recuadro blanco bajo tus pies no está en ninguna parte.

## Ficheros al terminar

**`scripts/notice.gd`**

```gdscript
class_name Notice
extends Control

## Where you are. A banner across the top that fades itself out.
##
## This is the third and quietest of three ways the game says something, and the
## three are separate because what they say is not the same kind of thing:
##
## - A **lesson** (`lesson.gd`) is a rule. It stops the world and waits for its
##   key, because a player who walks past "E fells a tree" cannot play.
## - A **thought** (`bubble.gd`) is something he notices. It gets the beat and
##   drifts off after a few seconds, so it is hard to miss and costs nothing to
##   miss anyway.
## - A **notice** is a place. It costs *nothing* to miss, because the place is
##   still there and you are standing in it.
##
## Arriving somewhere used to be a thought, which meant crossing into the forest
## slowed the world down and put a balloon over your head. That is a lot of
## ceremony for a caption, and in a world of thirteen zones it fires often enough
## to become the thing you are waiting to get past. So: no beat, no slow motion,
## no key, no queue. It fades in over the corner of the sky, sits there long
## enough to read, and goes.
##
## Two lines, and they carry different weight. The **name** is what you came for
## and reads in a glance. The **line** under it is what the place is good for -
## worth a sentence, and only ever shown the first time, because after that you
## know.
##
## Drawn rather than laid out, like everything else small in this game, and for
## the usual reason: it changes size with the words.

const FROM_TOP := 8.0

## How long it holds at full strength before it starts to go, and how long each
## fade takes. `LINGER` is generous on purpose - it is the one message with no
## key to press, so reading it has to be possible without stopping.
const LINGER := 3.4
const RISE := 0.22
const FALL := 0.7

## How far up it slides in from. Small: this drifts down into place rather than
## popping, which is the visual difference between an announcement and an alert.
const SLIDE := 6.0

const BACK := Color(0.07, 0.06, 0.05, 0.72)
const RULE := Color(0.86, 0.74, 0.46, 0.55)
const NAME := Color(1.00, 0.93, 0.74)
const LINE := Color(0.84, 0.82, 0.76)

const PAD := Vector2(10.0, 5.0)
const GAP := 2.0

## How wide the second line is allowed to run before it wraps.
const WRAP := 240.0

var _name := ""
var _line := ""
## Slides with the fade, driven by the same tween.
var _slide := 0.0
var _tween: Tween


## Says where you are. `line` is what the place is for, and is empty on every
## visit after the first.
func show_place(place: String, line := "") -> void:
	_name = place
	_line = line
	_slide = 1.0
	queue_redraw()
	# A new place cancels the old banner outright rather than queueing behind it.
	# Queueing is for things you have to be told; this is a caption, and a caption
	# for where you were two seconds ago is worse than no caption.
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, RISE)
	_tween.parallel().tween_property(self, "_slide", 0.0, RISE) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(LINGER)
	_tween.tween_property(self, "modulate:a", 0.0, FALL)


func _ready() -> void:
	modulate.a = 0.0


func _draw() -> void:
	if _name.is_empty():
		return
	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var heading := font.get_string_size(_name, HORIZONTAL_ALIGNMENT_CENTER, -1,
		font_size)
	var words := Vector2.ZERO
	if not _line.is_empty():
		words = font.get_multiline_string_size(_line, HORIZONTAL_ALIGNMENT_CENTER,
			WRAP, font_size)

	var inner := Vector2(maxf(heading.x, words.x), heading.y + words.y)
	if not _line.is_empty():
		inner.y += GAP
	# Whole pixels, or the pixel font lands between them and goes soft.
	var box := Rect2(
		Vector2(roundf((size.x - inner.x) * 0.5 - PAD.x),
			roundf(FROM_TOP - _slide * SLIDE)),
		inner + PAD * 2.0)
	draw_rect(box, BACK)
	# A rule along the bottom instead of a border all the way round. A closed box
	# is a panel you have to dismiss; an underline is a caption.
	draw_rect(Rect2(box.position.x, box.end.y - 1.0, box.size.x, 1.0), RULE)

	var text := box.position + PAD
	draw_string(font, text + Vector2(0.0, font.get_ascent(font_size)), _name,
		HORIZONTAL_ALIGNMENT_CENTER, inner.x, font_size, NAME)
	if _line.is_empty():
		return
	draw_multiline_string(font,
		text + Vector2(0.0, heading.y + GAP + font.get_ascent(font_size)),
		_line, HORIZONTAL_ALIGNMENT_CENTER, inner.x, font_size, -1, LINE)
```

**`scripts/bubble.gd`**

```gdscript
class_name Bubble
extends Control

## The thought bubble: a panel with a line of thinking in it and three dots
## trailing down towards whoever is thinking it.
##
## Drawn, like the rest of the small interface, and here the reason is the text:
## the bubble has to be exactly as wide as the words it holds and exactly as tall
## as the lines they wrap onto, and a panel that measures its own contents cannot
## be made of a stretched nine-patch without one of the two lying. So the font is
## asked how big the sentence is and the box is drawn round the answer.
##
## The control itself covers the whole screen and does its own centring inside
## `_draw`, which is why there is no layout here at all - a bubble that changes
## size every time it speaks would otherwise spend its life fighting a container.
##
## It arrives rather than appearing. `pop` runs from 0 to 1 while it does, and
## everything about the arrival is read off that one number: the box floats up
## the last few pixels from the caveman's side of the screen, the three dots come
## in one after the other from the bottom, and the frame flares pale and settles.
## Nothing here scales - the pop is whole pixels and colour only, because a pixel
## font tweened through fractional scales goes to mush, and the whole game is set
## to integer scaling to stop exactly that.

## How wide the words are allowed to run before they wrap, and how far below the
## top of the screen the box sits. Three hundred is about fifty characters of this
## font, which is a thought rather than a paragraph.
##
## Far enough down to clear the place notice, which owns the top edge. Both are
## drifting messages at the top of the screen and both can be up at the same
## instant - you can walk into the forest and notice a fallen log on the same
## step - so they are stacked rather than left to collide.
const WRAP := 300.0
const FROM_TOP := 62.0

## The box around the words, and the dots under it.
const PAD := Vector2(9.0, 7.0)
const NOTCH := 3.0
const DOTS := 3
const DOT_STEP := 7.0

const BACK := Color(0.09, 0.08, 0.06, 0.90)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)

## What the frame flares to on the way in, and how far below its place the box
## starts. Five pixels is enough to read as movement and few enough that the
## words never leave the box behind.
const FLARE := Color(1.00, 0.93, 0.70)
const RISE := 5.0

var _text := ""

## How far into its arrival the bubble is: 0 the instant it is given something to
## say, 1 once it has settled. `thought.gd` tweens it.
var pop := 1.0:
	set(value):
		pop = value
		queue_redraw()


func show_text(text: String) -> void:
	_text = text
	queue_redraw()


func _draw() -> void:
	if _text.is_empty():
		return

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var words := font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT,
		WRAP, font_size)
	# Whole pixels, always: the offset is rounded before it reaches the box, so a
	# bubble on its way in never lands the text on a half pixel.
	var box := Rect2(
		Vector2(roundf((size.x - words.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(words + PAD * 2.0).ceil())

	_panel(box)
	# `draw_multiline_string` puts the *baseline* of the first line at `y`, not
	# its top, so the ascent has to be added or the first line sits above the box.
	draw_multiline_string(font, box.position + PAD + Vector2(0.0,
		font.get_ascent(font_size)), _text, HORIZONTAL_ALIGNMENT_LEFT, WRAP,
		font_size, -1, INK)
	_dots(box)


## The panel: a rectangle with its four corner pixels taken off. Rounding a
## corner at this scale is not a curve, it is a missing pixel, and drawing three
## rectangles instead of one is the cheapest way to say so.
func _panel(box: Rect2) -> void:
	var frame := FRAME.lerp(FLARE, 1.0 - pop)
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), BACK)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), BACK)
	# The frame, as four lines rather than an outlined rect, so it follows the
	# notches instead of squaring them off again.
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), frame, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		frame, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), frame, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		frame, 1.0)


## The three dots, getting smaller as they go down, so the bubble reads as
## thinking rather than as speech. They hang from the middle of the box, pointing
## at the caveman, who is always in the middle of the screen.
##
## On the way in they arrive from him upwards, the furthest one first, which is
## the order that reads as a thought travelling rather than as a panel switching
## on. `DOTS + 1` steps rather than `DOTS`, so the last dot lands before the pop
## is over instead of exactly on it.
func _dots(box: Rect2) -> void:
	for i in DOTS:
		if pop * (DOTS + 1) < DOTS - i:
			continue
		var radius := 3.0 - i * 0.7
		var at := Vector2(box.get_center().x - 14.0,
			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, FRAME.lerp(FLARE, 1.0 - pop))
		draw_circle(at, radius, BACK)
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
## And one that was learned by getting it wrong. **Not all of these are the same
## kind of thing**, and for a long while they were all delivered as if they were.
##
## Telling you which key fells a tree is the game explaining itself, and a player
## who walks past that is a player who does not know how to play. Remarking that
## one grain came back as several is a man talking to himself. Saying that you
## have walked into the forest is a caption. All three used to drift in at the top
## of the screen and fade out after three seconds whether you had read them or not
## — which is too much ceremony for the caption and not nearly enough for the rule.
##
## So there are three deliveries now, and the table's `press` column picks between
## the two that live here:
##
## - A row **with** a key is a **lesson**. The world stops, a card comes up in the
##   middle of the screen with the key drawn on it, and it stays until you press
##   that key. There is no button to click past, so the only way out of being told
##   what `E` does is to do it.
## - A row **without** one is a **thought**, and drifts by in the bubble with its
##   beat of slow motion.
## - And where you are is neither, so it is not in this file at all. It goes
##   through `Notice`, which is a banner that fades itself out, and its words live
##   in `World.ZONES` next to everything else about a zone.
##
## That last move is also what fixed the opening. Thirteen zones, each stopping the
## world to announce itself, meant the first few minutes were mostly a slideshow.

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"labrar": {"press": &"gather", "key": "E",
		"text": "Tierra blanda, y llevo grano encima. Con la azada en la mano y la E le abro un surco."},
	&"sembrar": {"press": &"plant", "key": "Espacio",
		"text": "El surco está abierto. Con Espacio meto dentro una semilla de las que llevo."},
	&"azada": {"press": &"craft", "key": "I",
		"text": "Tengo grano, pero la tierra no se abre con las manos: necesito una azada, y llevarla puesta. 2 madera y 2 piedra en el taller."},
	&"semillas": {"press": &"gather", "key": "E",
		"text": "Tengo la azada pero nada que meter en el surco. Las semillas salen de los arbustos, más o menos una de cada dos."},
	&"semilla_hallada": {"press": &"", "key": "",
		"text": "Entre las hojas había grano. Esto sí se puede sembrar: lo llevo en los huecos del 6 al 9."},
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
	&"puente": {"press": &"build", "key": "B",
		"text": "Si junto madera puedo tender un puente desde la orilla con la B, y cruzar por donde me convenga."},
	&"refugio": {"press": &"build", "key": "B",
		"text": "Con piedra y madera de sobra, aquí mismo podría levantar un refugio con la B."},
}

## The shortest gap between one lesson finishing and the next being allowed to
## start, in real seconds.
##
## Every lesson is already once-ever and already waits until you could act on it,
## and that was still not enough at the beginning, because at the beginning
## *everything* is new: you take four steps, and four different things you could
## do are all true for the first time at once. Each card is reasonable and the
## sequence is a wall.
##
## So a lesson that arrives too soon after the last one is not queued and not
## marked as said - it is simply **declined**, and offered again the next time the
## moment for it comes round. Declining rather than queueing is the whole trick: a
## queue would deliver the same wall a few seconds later, and there is no hurry.
## You are standing in the plain and the tree is not going anywhere.
##
## Real seconds, from `Time`, because a lesson pauses the tree and the gap has to
## keep running while the card is up - otherwise dismissing two cards in a row
## would cost no time at all.
const APART := 20.0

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
## When the last lesson was dismissed, in real seconds. Starts far enough back
## that the first one is never held up.
var _taught := -APART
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


func use_sound(sound: Sound) -> void:
	_sound = sound


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
##
## A row is queued whole rather than unpicked here, so `_speak` can decide between
## a card and a bubble by looking at the same `press` the table wrote.
func think(id: StringName) -> bool:
	if _said.has(id) or not HINTS.has(id):
		return false
	var hint: Dictionary = HINTS[id]
	# Too soon after the last card. Not said, not queued: it will be offered again
	# the next time this is true, and the caller hears "no" so it can try the next
	# thing on its list - which may well be a plain thought, and those are never
	# held back because they cost nothing to miss.
	if not String(hint["press"]).is_empty() and not ready():
		return false
	_said[id] = true
	_queue.append(hint)
	if not _busy:
		_speak()
	return true


## Whether something has been thought already. Asked by the few triggers that
## want to wait until an earlier hint has landed before offering the next one.
func known(id: StringName) -> bool:
	return _said.has(id)


## Whether enough has gone by since the last lesson for another one to be
## welcome.
func ready() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _taught >= APART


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
	_taught = Time.get_ticks_msec() / 1000.0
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

**`scripts/sound.gd`**

```gdscript
class_name Sound
extends Node

## The sound effects: a table of clips and a handful of players to put them on.
##
## Small because the work was done at import. `import_audio.py` trimmed the
## padding off, cut the footsteps down to one footstep and normalised every clip
## to the same peak, so what is left here is the one thing that is a *game*
## decision rather than a file property: **how loud each sound is next to the
## others**. That is the `db` column, and it is the whole reason the clips were
## normalised rather than left as they arrived - with every file at the same peak,
## this column is the only thing deciding the balance, and there is one place to
## change it.
##
## `VOICES` players in a ring, rather than one. Sounds overlap constantly - a
## footstep under an axe under the fire catching - and a single player would cut
## whatever was already going every time. Eight is more than ever happens at once
## and costs nothing when they are idle.

## Every sound the game makes, and how loud it is relative to the others.
##
## Two footsteps at -18 and an axe at -5 is a thirteen decibel gap on purpose: a
## step happens twice a second for the whole game and a tree falls now and then,
## and the thing you hear constantly has to sit under the thing you hear rarely or
## it is all you hear.
##
## `pensar` sits *under* the footsteps, at -21, and it is the only sound here that
## is not a thing happening in the world. Everything else is a hand hitting
## something; that one is the game speaking. It began at -13, next to the axe,
## which made having an idea about as loud as felling a tree - and unlike the axe
## it arrives with no warning, which is what made it startling rather than loud.
## A sound the interface makes has to be quieter than the world it interrupts.
const CLIPS := {
	&"talar": {"clip": preload("res://assets/audio/sfx/talar.wav"), "db": -5.0},
	&"picar": {"clip": preload("res://assets/audio/sfx/picar.wav"), "db": -6.0},
	&"golpe": {"clip": preload("res://assets/audio/sfx/golpe.wav"), "db": -8.0},
	&"recoger": {"clip": preload("res://assets/audio/sfx/recoger.wav"), "db": -9.0},
	&"sembrar": {"clip": preload("res://assets/audio/sfx/sembrar.wav"), "db": -9.0},
	&"lanzar": {"clip": preload("res://assets/audio/sfx/lanzar.wav"), "db": -8.0},
	&"pica": {"clip": preload("res://assets/audio/sfx/pica.wav"), "db": -6.0},
	&"hoguera": {"clip": preload("res://assets/audio/sfx/hoguera.wav"), "db": -6.0},
	&"craftear": {"clip": preload("res://assets/audio/sfx/craftear.wav"), "db": -7.0},
	&"construir": {"clip": preload("res://assets/audio/sfx/construir.wav"), "db": -6.0},
	&"negar": {"clip": preload("res://assets/audio/sfx/negar.wav"), "db": -10.0},
	&"pensar": {"clip": preload("res://assets/audio/sfx/pensar.wav"), "db": -21.0},
	&"paso_hierba": {"clip": preload("res://assets/audio/sfx/paso_hierba.wav"),
		"db": -18.0},
	&"paso_arena": {"clip": preload("res://assets/audio/sfx/paso_arena.wav"),
		"db": -18.0},
	&"paso_piedra": {"clip": preload("res://assets/audio/sfx/paso_piedra.wav"),
		"db": -17.0},
}

const VOICES := 8

## How much a clip's pitch is allowed to wander, up or down.
##
## Only the footsteps use it, and it is the difference between a game that has
## footsteps and a game that has a *tick*. The same twenty pixels of waveform
## played twice a second for an hour stops being a sound and becomes a metronome;
## six percent either way is not enough to hear as a change of pitch and is enough
## to stop the brain locking onto it.
const WANDER = 0.06

## Which clips get that treatment: the ones you hear hundreds of times.
const WANDERING = [&"paso_hierba", &"paso_arena", &"paso_piedra"]

var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	# Crafting something in the workshop makes a noise, and the workshop pauses
	# the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		_voices.append(voice)


## Makes a noise. Unknown names are ignored rather than an error, so a sound that
## has not been generated yet is silence instead of a crash - which is what lets
## the table be filled in one clip at a time.
func play(name: StringName) -> void:
	if not CLIPS.has(name):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = CLIPS[name]["clip"]
	voice.volume_db = CLIPS[name]["db"]
	voice.pitch_scale = 1.0
	if name in WANDERING:
		voice.pitch_scale = randf_range(1.0 - WANDER, 1.0 + WANDER)
	voice.play()
```

**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you carry, what you have left in you,
## where the day is, and what is in your hands.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)
signal seed_picked(kind: int)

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
@onready var _hotbar: ToolRow = $Hotbar/Bar/Slots
@onready var _seedbar: ToolRow = $Hotbar/Bar/Seeds
@onready var _notice: Notice = $Notice
@onready var _fade: ColorRect = $Fade

## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null


func _ready() -> void:
	_hotbar.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(seed_picked.emit)


func use_sound(sound: Sound) -> void:
	_sound = sound


func show_amount(resource: StringName, amount: int) -> void:
	_flash(_counts[resource], GAIN)
	_counts[resource].text = str(amount)


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
func deny_materials() -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _counts:
		_flash(_counts[resource], SHORT)


## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_counts[&"fish"], MISS)


## What is in the bag and which of it you are about to sow, said twice on
## purpose: four slots in the quick bar you can point at, and the name of the
## chosen one in the corner.
##
## Two places for one fact, which is usually the thing this codebase avoids - and
## here it is right, because they answer different questions. The slots answer
## "which key", and the four crops shrunk into a 22 pixel box are four coloured
## heaps that you can tell apart but cannot *name*. The line answers "which one is
## that", once, for the only one it matters for.
func show_seeds(seeds: Dictionary, sowing: int) -> void:
	_seedbar.show_tools(seeds, sowing)
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]


## Says where you have just arrived. `line` is what the place is for, and is empty
## on every visit after the first.
func show_place(place: String, line := "") -> void:
	_notice.show_place(place, line)


## No hoe in your hands. The quick bar is what was wrong, so the quick bar is what
## flashes - the same rule the material counters follow, which is that a refusal
## has to point at the thing that was missing.
func deny_tool() -> void:
	if _sound:
		_sound.play(&"negar")
	var tween := create_tween()
	tween.tween_property(_hotbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


## Nothing in the bag to put in the furrow. The slots flash as well as the line,
## because the slots are where you would go to fix it.
func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_seed, SHORT)
	var tween := create_tween()
	tween.tween_property(_seedbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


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
		"name": "la llanada", "ground": GRASS, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 4, Harvestable.ORE: 3,
			Harvestable.BUSH: 4, Harvestable.WOOD: 2, Harvestable.STONE: 2},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.47, 0.63, 0.31),
		"note": "Tierra blanda y abierta: aquí se puede sembrar.",
	},
	BOSQUE: {
		"name": "el bosque", "ground": LEAVES, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 24, Harvestable.WOOD: 7,
			Harvestable.BUSH: 5},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.21, 0.38, 0.21),
		"note": "Aquí hay más madera que en toda la llanada.",
	},
	CANTERA: {
		"name": "la cantera", "ground": ROCK, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 20, Harvestable.STONE: 12},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"note": "Piedra a la vista por todas partes.",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOW, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 9, Harvestable.STONE: 6},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.89, 0.91, 0.95),
		"note": "Hace frío, y la roca asoma entre la nieve.",
	},
	PARAMO: {
		"name": "el páramo", "ground": DIRT, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.60, 0.46, 0.31),
		"note": "Aquí no crece nada, pero la tierra está partida.",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSH, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 14, Harvestable.WOOD: 3},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.44, 0.50, 0.38),
		"note": "Barro blando, matas por todas partes y pozas.",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOG, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 12},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.24, 0.26, 0.20),
		"note": "Turba negra y agua quieta. Aquí no me quedo.",
	},
	PLAYA: {
		"name": "la playa", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 2},
		"step": &"paso_arena", "music": &"agua", "chart": Color(0.83, 0.75, 0.53),
		"note": "El mar abierto empieza aquí.",
	},
	VADO: {
		"name": "el vado", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura", "chart": Color(0.71, 0.66, 0.51),
		"note": "Piedras que asoman: por aquí se cruza el río sin mojarse.",
	},
	RIO: {
		"name": "el río", "ground": WATER, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.29, 0.49, 0.63), "note": "",
	},
	MAR: {
		"name": "el mar", "ground": SEA, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.12, 0.27, 0.45), "note": "",
	},
	POZA: {
		"name": "la poza", "ground": WATER, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.31, 0.46, 0.56), "note": "",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "walk": false, "sow": false,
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
	["E / F", "Talar, romper, recoger o cosechar lo que pisas"],
	["1 - 5", "Coger o dejar una herramienta de la barra"],
	["6 - 9", "Elegir de qué grano sale la próxima semilla"],
	["E / F", "Con la azada, abrir un surco en la tierra"],
	["Espacio / Intro", "Sembrar en el surco, del grano que tengas elegido"],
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

**`scenes/hud.tscn`**

```
[gd_scene load_steps=10 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/notice.gd" id="10_notice"]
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

[node name="Bar" type="HBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Slots" type="HBoxContainer" parent="Hotbar/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")
holds = 1

[node name="Do" type="PanelContainer" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -4.0
offset_top = -4.0
offset_right = -4.0
offset_bottom = -4.0
grow_horizontal = 0
grow_vertical = 0

[node name="Keys" type="BoxContainer" parent="Do"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"do"

[node name="Open" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Keys" type="BoxContainer" parent="Open"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"open"

[node name="Notice" type="Control" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
script = ExtResource("10_notice")

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```

**`scenes/main.tscn`**

```
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="PackedScene" path="res://scenes/map_screen.tscn" id="11_map"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="12_jukebox"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("12_jukebox")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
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

## How far a wall reaches out past its own cell, in pixels.
##
## It exists because of where the bank is *drawn*. A cell of dry land with the
## river beside it wears a bank tile, and that tile has water lapping into the
## outer few pixels of the cell - so standing right up against the boundary put
## him ankle deep in painted river, which looked like a bug and was really the art
## and the collision disagreeing about where the water starts.
##
## Growing the wall is the cheap half of that argument and it is also the right
## half: the water in the picture is where the water is. Kept small enough that a
## one-cell gap is still a gap - 32 less twice this is 20 pixels, and he is 8
## across - because the fords are one and two cells wide and they have to stay
## crossable.
const BANK := 6.0

## Cells around the very first spot cleared of props, so the game does not begin
## with a tree drawn on top of you. It is written into `_worked` before anything
## is streamed in, which makes the clearing the first thing you ever changed about
## the world rather than a special case in the loop that builds it.
const CLEARING := 3

## Which noise each gesture makes. A table rather than an `if` on the tool,
## because the sound belongs to the *gesture*: chopping with an axe and hitting a
## trunk with your fists are the same job and two different noises, and it is
## `Player.ACTIONS` that already tells the two apart.
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	Player.PICK: &"recoger",
	Player.PLANT: &"sembrar",
}

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What breaking the ground takes out of you, what dropping a seed into the open
## furrow does, what pulling a ripe plant up does, and what banking a fire up and
## getting it lit does.
##
## Tilling and sowing used to be one action costing one price, and splitting them
## put nearly all of that price on the tilling - which is where it belongs. The
## work in a field is the digging; the seed is a flick of the wrist. And the
## furrow survives the harvest, so a field costs the three once and the one every
## time after that.
const TILL_ENERGY := 3
const PLANT_ENERGY := 1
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
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox
@onready var _sound: Sound = $Sound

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
## The cells you have broken the ground on. A seed only takes in one of these, and
## a harvest leaves the cell in it - the furrow outlasts what grew in it, which is
## what makes a field a field rather than a thing you dig again every morning.
##
## Only the rule lives here. What tilled soil *looks* like is `ground.gd`'s own
## record, because the ground is drawn from the camera out and this dictionary is
## read by the player's feet.
var _tilled := {}
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fires := {}  # Vector2i -> Campfire
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## What is currently lit up, so it can be put back when you step off it.
var _lit: Node2D = null
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE
## Which way he was looking when the hints last ran.
var _look := Vector2i.ZERO
## Which zone you are in, and which ones you have ever been in. `-1` is no zone at
## all, so waking up counts as arriving in the plain.
var _zone := -1
var _seen := {}


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_clear_start()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.seed_picked.connect(_sow_with)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	if zone != _zone:
		_zone = zone
		_arrive(zone)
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
	# Nine slots and nine keys, out of two tables. A kind's number is still its
	# key; the crops are simply shifted past the tools, which is what `SEED_KEY`
	# says and what the slots draw.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
	for crop in Crop.KINDS:
		if event.is_action_pressed("slot_%d" % (crop + ToolSlot.SEED_KEY)):
			_sow_with(crop)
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


## Lights up whatever the action key would act on, and nothing at all when the
## answer is nothing.
##
## The order is the same order `_on_gather_requested` resolves in, and that is not
## a coincidence: if the two disagreed, the highlight would be lying about what the
## key does.
##
## `_lit` is remembered because something that was brightened has to be put back,
## and the thing that brightened it is the only one who knows.
##
## There used to be a box round the cell under your feet as well, kept for the one
## case where the cell *was* the target: bare ground about to be sown. It is gone.
## The box was on screen the whole time you were walking, which made it furniture
## rather than information - and what it said, you already knew, because it was
## drawn around your own feet. Silence when there is nothing to act on is the
## louder signal.
func _aim(cell: Vector2i) -> void:
	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop: Harvestable = _props.get(_target(cell))
	if crop and crop.ripe():
		aim = crop
	elif prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)


## The cell the action key acts on.
##
## Two answers, and which one you get depends on what is there, because the two
## kinds of work happen from different places. You stand **on** the field you are
## tilling and **in front of** the tree you are felling - so a solid prop one step
## ahead is the target, and everything else is still underfoot.
##
## That is a real change to the oldest rule in this file, and it is what solid
## trees cost. It was "the active cell is the one under your feet", which was only
## ever true because you could stand in everything.
func _target(cell: Vector2i) -> Vector2i:
	# Underfoot first, which keeps the old rule intact wherever it still applies:
	# you are standing on it, so there is nothing to be ambiguous about.
	var here: Harvestable = _props.get(cell)
	if here and here.workable():
		return cell
	var ahead := cell + _player.facing_step()
	var prop: Harvestable = _props.get(ahead)
	if prop and Harvestable.blocks(prop.kind) and prop.workable():
		return ahead
	return cell


func _on_stepped() -> void:
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Three things live in that square: the props you could reach, the walls that
## make water water, and the ripples that say where the fish are. None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var live := _live()
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)


## The square of the world that is real right now.
func _live() -> Rect2i:
	var span := (CHUNKS * 2 + 1) * CHUNK
	return Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK, Vector2i(span, span))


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
	rect = rect.grow(BANK)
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
	prop.became.connect(func(next: int) -> void:
		_worked[cell] = next
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(prop.kind) != Harvestable.blocks(next):
			_stream_walls(_live()))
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
	if _decks.has(cell):
		return true
	if not World.walkable(cell):
		return false
	# Whatever replaced the prop cleared the way: a crop grows in open ground, a
	# fire is banked in open ground, and a floor is a floor. These are the same
	# exclusions `_stream_props` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell) or _fires.has(cell):
		return true
	if _house and _house.covers(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	var kind: int = _worked.get(cell, World.prop_at(cell))
	return not Harvestable.blocks(kind)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Says where you have just got to, and starts the music of the place.
##
## The name goes up every time you cross a boundary and the line under it only
## the first time, which is the difference between a caption and a lecture: after
## one visit you know what the forest is for.
func _arrive(zone: int) -> void:
	# Asked rather than remembered, because the jukebox already ignores being
	# asked for what it is playing.
	_jukebox.play(World.ZONES[zone]["music"])
	var line := ""
	if not _seen.has(zone):
		_seen[zone] = true
		line = World.ZONES[zone]["note"]
	var place: String = World.ZONES[zone]["name"]
	# The table's names are lowercase because `chart.gd` uses them in the middle
	# of a sentence. Here one starts one.
	_hud.show_place(place.substr(0, 1).to_upper() + place.substr(1), line)
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if _seen.size() > 1:
		_thought.think(&"mapa")


## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
##
## Every trigger here asks the same question, and it is worth saying out loud
## because the opening minutes depend on it: **can he act on this right now?**
## Not "is it nearby", not "does it exist". A lesson stops the game, so a lesson
## about something you are walking past is an interruption, and three of them in
## the first minute is how a tutorial becomes the thing you are trying to get
## through. So the prop hint looks at the cell **under his feet** rather than at
## the nine around them - which is also simply more correct, since the cell under
## his feet is the only one `E` can reach - and the field hints wait until there
## is grain in the bag to put in the ground.
func _notice(cell: Vector2i) -> void:
	var prop: Harvestable = _props.get(_target(cell))
	if prop and prop.workable() and _notice_prop(prop.kind):
		return
	if _notice_water(cell):
		return
	if _notice_field(cell):
		return
	# And a roof only once the workshop is an idea he has had. Being able to
	# afford a floor comes early, and "you could build a hut" said before he has
	# made his first tool is a menu he has no reason to open.
	if _thought.known(&"taller") \
			and Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
		return


## What to think about the ground he is standing on, in the order the work
## happens: break it, then sow it.
##
## The gate is the grain, and it is the whole of the pacing fix. "This can be
## tilled" used to fire the moment he set foot in the plain - which is the first
## few seconds of the game, before there is a seed in the world, about a job he
## cannot begin and would have to be told about again later. Now the bushes hand
## over a seed first, and the seed is what makes the ground worth mentioning.
func _notice_field(cell: Vector2i) -> bool:
	if _seeds.is_empty() or not _sowable(cell):
		return false
	if _tilled.has(cell):
		return _thought.think(&"sembrar")
	if not _tools.has(Toolkit.HOE):
		return _thought.think(&"azada")
	return _thought.think(&"labrar")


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

## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it.
func _sowable(cell: Vector2i) -> bool:
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return false
	return not (_house and _house.covers(cell))


## Breaks the ground open, which is the half of farming that is work.
##
## Reached through `E` with the hoe in your hands rather than through a key of its
## own, and that is the same rule the rod and the campfire already follow: with
## nothing to work underfoot, **what you are holding decides what `E` means**. So
## the hoe needed no new key, no new gesture and no new line in the instructions
## beyond its own.
##
## This used to be the first half of sowing, and the two were one action. They are
## separate now because they are separate jobs: you break a field once and sow it
## every season, and an action that did both charged you for the digging every
## time you put a seed in ground you had already dug.
func _till(cell: Vector2i) -> void:
	if _tilled.has(cell) or not _sowable(cell):
		return
	if not _has_energy(TILL_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(TILL_ENERGY)
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)
	_tilled[cell] = true
	# The furrow is open and empty, which is the first moment the seed key means
	# anything at all.
	_thought.think(&"sembrar")


## Drops a seed into an open furrow. Everything it needs has somewhere to say so.
func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not _sowable(cell):
		return
	# Unbroken ground. The quick bar is what flashes either way, because the quick
	# bar is where the answer is: the hoe you have not made, or the hoe you have
	# not picked up.
	if not _tilled.has(cell):
		_hud.deny_tool()
		if not _tools.has(Toolkit.HOE):
			_thought.think(&"azada")
		else:
			_thought.think(&"labrar")
		return
	# And the seed has to be in a slot you have chosen, which is what the four
	# boxes at the end of the quick bar are for. It used to be a setting in the
	# workshop and a line of text in a corner, and a choice you make while working
	# does not belong three keys deep in a menu.
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	var sown := _sowing
	_take_seed(sown)

	await _player.action_hit

	_sound.play(&"sembrar")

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

	var at := _target(cell)
	var prop: Harvestable = _props.get(at)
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
		elif _held == Toolkit.HOE:
			_till(cell)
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
	var still: Harvestable = _props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(at)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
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
	_sound.play(&"recoger")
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


## Chooses which crop the next seed comes from.
##
## Refuses out loud rather than silently, because a key that does nothing is
## indistinguishable from a key that is not bound: pressing `7` with no barley in
## the bag has to say *no barley* and not *no such key*.
func _sow_with(kind: int) -> void:
	if not _seeds.has(kind):
		_hud.deny_seed()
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
	_sound.play(&"lanzar")

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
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

	_sound.play(&"hoguera")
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
	_sound.play(&"construir")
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
	_sound.play(&"craftear")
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

## Y ahora qué

Ahora sí se acabaron las piezas. Y fíjate en lo que ha costado esta lección: un
fichero nuevo de cien líneas, una variable en un widget, cuatro filas en el mapa de
entrada, un número de decibelios y un fichero borrado. Todo lo demás era mover
condiciones de sitio.

Eso pasa porque el juego estaba hecho de tablas y de funciones que preguntan. Un
juego con el tutorial repartido en `if`s por todas partes no habría podido
racionarlo, y uno con la barra rápida maquetada a mano no habría podido meterle
cuatro huecos más.
