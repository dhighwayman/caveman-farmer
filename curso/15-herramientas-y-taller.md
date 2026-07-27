# 15. Herramientas: barra rápida, taller y un menú con salida

Hasta ahora el cavernícola talaba con las manos y el menú solo sabía empezar. En
esta lección el juego se cierra por arriba y por abajo:

- El menú principal gana **Instrucciones** y **Salir**.
- `Esc` dentro del campo ya no cierra el juego: **te devuelve al menú**.
- Una **barra de acceso rápido** abajo, con las cuatro herramientas y las teclas
  `1`-`4`.
- Un **taller** que es a la vez inventario ampliado, ficha del personaje y mesa
  de crafteo.
- Cuatro cosas que fabricar, cada una con su **barra de durabilidad**, y un hacha
  que hace que talar cueste la mitad.

Es la lección más larga del curso, pero son cinco piezas pequeñas y ninguna toca
a las demás.

## Un menú que sabe salir

Empezamos por lo más fácil. Abre `scenes/menu.tscn` y añade dos botones más
dentro de `Center/Box/Card/Inner`, justo debajo de `Play`:

| Nodo | Tipo | Text | Custom Minimum Size x |
| --- | --- | --- | --- |
| `Help` | `Button` | `Instrucciones` | `96` |
| `Quit` | `Button` | `Salir` | `96` |

Ya está: el `VBoxContainer` los coloca en fila y las flechas navegan entre los
tres sin que programes nada. Ese es el «el menú está preparado para crecer» con
el que acabó la lección 9.

## La pantalla de instrucciones

Podría ser una escena aparte a la que se salta con `change_scene_to_file`, pero
entonces habría que volver, y volver significa acordarse de dónde estabas. Es más
barato hacer lo mismo que el diálogo de salir: **una capa que se enciende
encima**.

**Escena → Nueva escena** → **+ Otro nodo** → `CanvasLayer`. Renómbralo
**`Instructions`**, ponle **Layer** `10` y guárdalo como
`scenes/instructions.tscn`.

```
Instructions  (CanvasLayer, Layer 10)
├── Dim     (ColorRect, Full Rect, negro con alfa 0,6)
└── Center  (CenterContainer, Full Rect)
    └── Panel  (PanelContainer)
        └── Box  (VBoxContainer, Separation 10)
            ├── Title  (Label «Cómo se juega», Font Size 14, centrado)
            ├── Table  (GridContainer, Columns 2, H Sep 14, V Sep 4)
            └── Back   (Button «Volver», Size Flags Horizontal → Shrink Center)
```

El `GridContainer` va **vacío**. Las filas las pone el script:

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

**La tabla de teclas es datos.** Igual que `Harvestable.KINDS` y `Clock.PHASES`:
añadir una tecla mañana es una línea en `KEYS` y nada más. Si en cambio hubieras
escrito los doce `Label` a mano en la escena, cada tecla nueva serían dos nodos y
un hueco donde olvidarte de uno.

**`_was_focused`** es el detalle que hace que el teclado siga funcionando. Al
abrir esta capa el foco pasa al botón `Volver`; si al cerrarla no se lo
devolvieras a `Instrucciones`, el menú se quedaría con el foco en un botón que ya
no se ve y las flechas dejarían de responder.

**`set_input_as_handled()`** consume el `Esc`. Sin él, el mismo `Esc` que cierra
las instrucciones seguiría su camino hasta el `QuitDialog` y te abriría el
diálogo de salir a continuación.

> **El orden en el árbol importa aquí.** Godot reparte `_unhandled_input`
> **de abajo arriba**: el último hijo lo recibe primero. Por eso `Instructions`
> se instancia *después* de `QuitDialog` en el menú — así ve el `Esc` antes que
> él y puede quedárselo.

Vuelve a `scenes/menu.tscn` e instancia `scenes/instructions.tscn` como último
hijo de `Menu`, debajo del `QuitDialog`. El script del menú queda así:

**`scripts/menu.gd`**

```gdscript
extends Control

## Title screen: play, read what the keys do, or leave.
##
## The two overlays are the same pattern as the quit dialog and reuse it: a
## self-contained scene that knows how to show and hide itself, so the menu only
## has to say which button opens which.

const GAME := "res://scenes/main.tscn"

@onready var _play: Button = $Center/Box/Card/Inner/Play
@onready var _help: Button = $Center/Box/Card/Inner/Help
@onready var _quit: Button = $Center/Box/Card/Inner/Quit
@onready var _instructions: CanvasLayer = $Instructions
@onready var _quit_dialog: CanvasLayer = $QuitDialog


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_help.pressed.connect(_instructions.open)
	# The same dialog Escape opens, so leaving by mouse and leaving by keyboard
	# ask the same question.
	_quit.pressed.connect(_quit_dialog.open)
	# Focus it so the keyboard works without touching the mouse first.
	_play.grab_focus()


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME)
```

Fíjate en que `Salir` no abre nada nuevo: reutiliza el mismo `QuitDialog` que ya
abría `Esc`. Salir con el ratón y salir con el teclado hacen la misma pregunta
porque **son la misma pregunta**.

## Salir del campo es volver al menú

Ahora el otro lado. Dentro del juego, `Esc` pregunta «¿Quieres salir?» y cierra
la ventana. Lo que queremos es que te devuelva al menú, y que en el menú siga
cerrando el juego.

La tentación es duplicar el diálogo: `quit_dialog.tscn` y `back_dialog.tscn`. No
hace falta. Los dos son el mismo diálogo con **una palabra distinta y un destino
distinto**, así que eso es lo que se saca a una propiedad:

**`scripts/quit_dialog.gd`**

```gdscript
extends CanvasLayer

## Asks for confirmation before leaving, and pauses the game while it is open.
##
## The same dialog serves both screens: from the menu, leaving means closing the
## game; from the field it means going back to the menu. That is one property and
## two words of text, not two scenes.

## Where "yes" goes. Empty closes the game; a scene path leaves for that scene.
@export_file("*.tscn") var leaves_to := ""

const ASK_QUIT := "¿Quieres salir?"
const ASK_LEAVE := "¿Volver al menú?"

@onready var _question: Label = $Center/Panel/Box/Question
@onready var _yes: Button = $Center/Panel/Box/Buttons/Yes
@onready var _no: Button = $Center/Panel/Box/Buttons/No

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_question.text = ASK_QUIT if leaves_to.is_empty() else ASK_LEAVE
	_yes.pressed.connect(_on_yes_pressed)
	_no.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		close()
	else:
		open()
	# Consume the event so nothing else reacts to the same Escape.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Remember what had the keyboard. Without this, cancelling out of the dialog
	# on a menu leaves the focus on a button nobody can see any more, and the
	# arrows stop working.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	# Focus "No" so a reflexive Enter cannot quit the game by accident.
	_no.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


func _on_yes_pressed() -> void:
	if leaves_to.is_empty():
		get_tree().quit()
		return
	# Unpause *before* leaving. `paused` belongs to the tree, not to the scene,
	# so it would still be set when the menu arrived - and a paused menu is a
	# menu whose buttons do nothing.
	get_tree().paused = false
	get_tree().change_scene_to_file(leaves_to)
```

**`@export_file("*.tscn")`** hace que la propiedad aparezca en el *Inspector* con
un selector de escenas. Vacía, el diálogo cierra el juego; con una escena dentro,
se va a ella. Es la misma idea que `@export var kind` en el recurso: un nodo, dos
comportamientos, elegidos desde la escena que lo instancia.

Y con eso, en `scenes/main.tscn` selecciona el nodo `QuitDialog` y en el
*Inspector* pon **Leaves To** → `res://scenes/menu.tscn`. En el menú lo dejas
vacío.

> **`get_tree().paused = false` antes de irse no es adorno.** La pausa vive en el
> **árbol**, no en la escena: si te vas al menú sin quitarla, el menú aparece
> pausado, sus botones no responden y parece que el juego se ha colgado. Es un
> fallo de los que cuestan una tarde encontrar, porque la pantalla se dibuja
> perfectamente.

## Las teclas nuevas

**Proyecto → Ajustes del proyecto → Input Map**. Cinco acciones más:

| Acción | Teclas |
| --- | --- |
| `craft` | `I` y `C` |
| `slot_1` | `1` |
| `slot_2` | `2` |
| `slot_3` | `3` |
| `slot_4` | `4` |

Una acción por casilla en vez de una sola acción «elegir herramienta»: así el
código pregunta por `slot_3` y no tiene que traducir teclas a números.

> **No uses `Tab` para abrir el taller**, aunque sea la tecla que esperarías. En
> Godot `Tab` es `ui_focus_next`, la tecla con la que se salta de botón a botón.
> Dentro del taller la interfaz se la quedaría *antes* de que tu script la viera,
> y la pantalla no se cerraría nunca. `I` de inventario y `C` de craftear no se
> pisan con nada.

## Cuatro herramientas y una tabla

Ya has hecho esto dos veces: los seis recursos son una tabla, los ocho momentos
del día son una tabla. Las cuatro herramientas también, y por el mismo motivo —
no son cuatro comportamientos, es **uno** con cuatro juegos de números.

| | Cuesta | Aguanta | Abarata |
| --- | --- | --- | --- |
| Hoguera | 1 madera + 1 hierba | 20 usos | — |
| Hacha | 1 madera + 2 piedra | 30 usos | talar árboles |
| Pico | 1 madera + 2 piedra | 30 usos | romper menas |
| Caña | 1 madera + 1 hierba | 25 usos | — |

Sí, el hacha y el pico cuestan lo mismo, y la hoguera y la caña también. Está
hecho a propósito: al principio de una partida da igual cuál de las dos hagas
primero porque las dos las pagas con lo que hay tirado por el suelo, y la
diferencia entre ellas está en para qué sirven, no en lo que valen.

**`scripts/toolkit.gd`**

```gdscript
class_name Toolkit
extends RefCounted

## The four things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all four and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`4` work without a
## lookup table of its own.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the four differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, and `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two whose job
## is not in the game yet.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 1, &"herb": 1},
		"uses": 20, "helps": Harvestable.GONE},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}

## The tones the four are drawn in.
const HANDLE := Color(0.55, 0.38, 0.22)
const HEAD := Color(0.70, 0.70, 0.66)
const FLAME := Color(0.94, 0.52, 0.18)
const EMBER := Color(1.00, 0.84, 0.36)
const CORD := Color(0.86, 0.87, 0.80)


## A recipe as one line of text: "1 madera + 2 piedra".
static func cost_text(kind: int) -> String:
	var parts := PackedStringArray()
	var costs: Dictionary = KINDS[kind]["costs"]
	for resource in costs:
		parts.append("%d %s" % [costs[resource], RESOURCES[resource]])
	return " + ".join(parts)


## Whether a bag holds enough to make one. Lives here rather than in either of
## the two places that ask, so the workshop's greyed-out button and the refusal
## behind it can never disagree.
static func affordable(carried: Dictionary, kind: int) -> bool:
	var costs: Dictionary = KINDS[kind]["costs"]
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## Draws a tool inside `box`, faded by `alpha`.
##
## Drawn rather than a sprite sheet for the same reason the clock dial is: four
## shapes made of lines and triangles cannot fall out of step with `KINDS` the
## way four hand-made images could. Every coordinate is a fraction of the box, so
## the same code draws the icon at whatever size the quick bar and the workshop
## ask for, and `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	match kind:
		FIRE:
			_line(canvas, box, Vector2(0.15, 0.86), Vector2(0.85, 0.70),
				HANDLE, 2.0, alpha)
			_line(canvas, box, Vector2(0.15, 0.70), Vector2(0.85, 0.86),
				HANDLE, 2.0, alpha)
			_poly(canvas, box, [Vector2(0.50, 0.10), Vector2(0.74, 0.44),
				Vector2(0.50, 0.66), Vector2(0.26, 0.44)], FLAME, alpha)
			_poly(canvas, box, [Vector2(0.50, 0.28), Vector2(0.63, 0.46),
				Vector2(0.50, 0.58), Vector2(0.37, 0.46)], EMBER, alpha)
		AXE:
			_line(canvas, box, Vector2(0.24, 0.90), Vector2(0.64, 0.26),
				HANDLE, 2.0, alpha)
			_poly(canvas, box, [Vector2(0.54, 0.34), Vector2(0.68, 0.08),
				Vector2(0.94, 0.22), Vector2(0.82, 0.46)], HEAD, alpha)
		PICK:
			_line(canvas, box, Vector2(0.30, 0.92), Vector2(0.58, 0.24),
				HANDLE, 2.0, alpha)
			# The head as two strokes meeting in the middle rather than a
			# polygon: a pick is a bar bent over the handle, and bending a line
			# is one point.
			_line(canvas, box, Vector2(0.12, 0.36), Vector2(0.56, 0.16),
				HEAD, 3.0, alpha)
			_line(canvas, box, Vector2(0.56, 0.16), Vector2(0.94, 0.34),
				HEAD, 3.0, alpha)
		ROD:
			_line(canvas, box, Vector2(0.14, 0.90), Vector2(0.82, 0.16),
				HANDLE, 2.0, alpha)
			_line(canvas, box, Vector2(0.82, 0.16), Vector2(0.70, 0.60),
				CORD, 1.0, alpha)
			canvas.draw_circle(
				(box.position + Vector2(0.70, 0.68) * box.size).round(),
				2.0, Color(CORD, CORD.a * alpha))


static func _line(canvas: CanvasItem, box: Rect2, from: Vector2, to: Vector2,
		colour: Color, width: float, alpha: float) -> void:
	# Rounded to whole pixels for the same reason the clock's stones are: a line
	# that lands on half a pixel comes out grey and a pixel wider.
	canvas.draw_line((box.position + from * box.size).round(),
		(box.position + to * box.size).round(),
		Color(colour, colour.a * alpha), width)


static func _poly(canvas: CanvasItem, box: Rect2, points: Array,
		colour: Color, alpha: float) -> void:
	var scaled := PackedVector2Array()
	for point in points:
		scaled.append((box.position + point * box.size).round())
	canvas.draw_colored_polygon(scaled, Color(colour, colour.a * alpha))
```

**`class_name Toolkit extends RefCounted`** es el mismo patrón que `Grid`: una
clase que nunca se instancia, solo un sitio donde viven unas constantes y unas
funciones `static`. Escribes `Toolkit.KINDS` desde cualquier script sin tener que
poner el nodo en ninguna parte.

**`helps` apunta a un `Harvestable`.** El hacha no sabe talar: sabe que abarata
los `Harvestable.TREE`. Quien golpea sigue siendo `main.gd`, que mira si lo que
llevas en la mano es lo que pide la casilla. Así añadir una herramienta que
abarate los arbustos es una fila más, no una rama más de código.

**Las dos que no abaratan nada** llevan `Harvestable.GONE`, que vale `-1` y por
tanto **no es** ninguna variante de recurso. No hace falta un caso especial: la
comparación simplemente nunca acierta. Cocinar y pescar no están en el juego
todavía, y cuando estén, la hoguera y la caña ya tienen su hueco hecho.

**`DISCOUNT` a la mitad** es una decisión de diseño, no un número al azar. La
energía es la única moneda real del juego: si el hacha no cambiara nada, no
tendrías motivo para fabricarla; si fuera obligatoria para talar, no podrías
empezar a jugar sin ella. A la mitad, las manos siguen sirviendo y el hacha se
nota.

## Dibujar las herramientas en vez de pintarlas

Las cuatro herramientas necesitan un icono. Podríamos generar un `tools.png` como
se generó todo lo demás, pero mira lo que son: un mango y una cuña, un mango y
una barra doblada, una caña con un hilo, y dos troncos con una llama. **Cuatro
formas hechas de líneas y triángulos.**

Cuando algo es eso, dibujarlo con código sale mejor, exactamente por lo mismo que
el reloj de la lección 12 son ocho `draw_rect` y no una imagen: un dibujo hecho
en `_draw` **no puede desincronizarse de la tabla**. Añades una fila a
`Toolkit.KINDS`, añades un `case` a `draw_icon` y ya está; con cuatro PNG habría
un quinto hueco vacío esperándote.

Fíjate en cómo están escritas las coordenadas de `draw_icon`: **todas son
fracciones de la caja**, de 0 a 1. Eso es lo que permite que el mismo código
dibuje el icono de 22 píxeles de la barra rápida y el de la fila del taller sin
un solo número duplicado. Y el `alpha` del final es lo que permite dibujar el
**fantasma** de una herramienta que todavía no tienes.

## Una casilla de la barra

Cada hueco de la barra rápida tiene que decir cuatro cosas: qué tecla lo llama,
qué herramienta va ahí, si la llevas en la mano, y cuánto le queda.

**`scripts/tool_slot.gd`**

```gdscript
class_name ToolSlot
extends Control

## One tool, drawn: the key that reaches for it, its picture, and how much of it
## is left.
##
## The slot always knows which tool it is for, whether or not you have made one,
## and draws a ghost of it when you have not — so the quick bar tells you what
## `3` will hold before you have a pick to put there.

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

## The slot read from the top down: the key number, the box the tool sits in, and
## the wear bar under it.
const WIDTH := 28.0
const KEY_HEIGHT := 10.0
const BOX_HEIGHT := 26.0
const BAR_HEIGHT := 3.0
const PADDING := 3.0

## Which tool this slot is for. Also its number in the quick bar, so set it
## before adding the node to the tree.
var kind := Toolkit.NONE

## Whether this is a place in the quick bar — which is what puts a key number
## over it and a wear bar under it — or just the picture beside a recipe.
var in_bar := true

var _uses := 0
var _held := false


func _ready() -> void:
	var height := BOX_HEIGHT
	if in_bar:
		height += KEY_HEIGHT + BAR_HEIGHT + 1.0
	custom_minimum_size = Vector2(WIDTH, height)


## `uses` is how many jobs the tool has left, zero for one you have not made.
func show_tool(uses: int, held: bool) -> void:
	_uses = uses
	_held = held
	queue_redraw()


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
			str(kind + 1), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	Toolkit.draw_icon(self, kind, box.grow(-PADDING),
		1.0 if _uses > 0 or not in_bar else GHOST)

	if not in_bar or _uses <= 0:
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

**La casilla siempre sabe qué herramienta es la suya**, tengas una o no, y dibuja
un fantasma cuando no la tienes. Es un detalle pequeño con mucho efecto: la barra
te enseña que el `3` es el pico *antes* de que puedas hacerte un pico, así que la
descubres jugando y no leyendo las instrucciones.

**`in_bar`** es la única diferencia entre las dos veces que se usa esta casilla.
En la barra rápida lleva número de tecla arriba y barra de desgaste abajo; al
lado de una receta, en el taller, es solo el dibujo. Un `bool` en vez de dos
scripts casi iguales.

**`get_theme_default_font()`** saca la fuente de píxeles del tema del proyecto,
así que el número de la tecla se dibuja con la misma letra que todo lo demás sin
que la casilla tenga que saber de dónde sale. Y `draw_string` quiere la
**línea base** del texto, no su esquina, que es para lo que sirve
`font.get_ascent()`.

**La barra de desgaste es la barra de energía otra vez**: fondo oscuro, relleno
verde, rojo por debajo de un tercio. No es pereza — es que las dos contestan a la
misma pregunta («¿cuánto queda de esto?») y contestarla igual en los dos sitios
es lo que hace que no tengas que aprenderla dos veces.

**`_gui_input`** hace que la casilla también se pueda pinchar con el ratón. Fíjate
en que solo emite si hay algo dentro: pinchar un hueco vacío no debería hacer
nada, ni siquiera un ruido.

## La misma barra, en dos sitios

Las cuatro casillas en fila son una pieza aparte, y una pieza aparte muy pequeña:

**`scripts/tool_row.gd`**

```gdscript
class_name ToolRow
extends HBoxContainer

## The four tool slots in a row, built in `Toolkit.KINDS` order so a slot's
## position *is* its key.
##
## Used twice without a line changed: as the quick bar over the field, and as the
## tool half of the workshop's bag. Two placements of one row rather than two
## widgets, so what you reach for while working and what you look at while
## crafting can never show different things.

signal tool_picked(kind: int)

var _slots := {}  # Toolkit kind -> ToolSlot


func _ready() -> void:
	for kind in Toolkit.KINDS:
		var slot := ToolSlot.new()
		slot.kind = kind
		slot.picked.connect(tool_picked.emit)
		add_child(slot)
		_slots[kind] = slot


## `tools` is kind -> uses left, holding only what you have actually made, and
## `held` is the one in your hands.
func show_tools(tools: Dictionary, held: int) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held)
```

Este script se usa **dos veces sin cambiar una línea**: como barra rápida sobre el
campo, y como mitad de herramientas de la mochila del taller. Dos colocaciones de
una pieza, no dos piezas parecidas — que es lo que garantiza que lo que ves
mientras trabajas y lo que ves mientras crafteas no puedan contar cosas
distintas.

Y como las casillas se crean recorriendo `Toolkit.KINDS`, **la posición de una
casilla es su tecla**. No hay ninguna lista de «casilla 3 → pico» que mantener.

## La barra rápida en el HUD

Abre `scenes/hud.tscn` y añade dos nodos al `HUD`:

| Nodo | Tipo | Propiedades |
| --- | --- | --- |
| `Hotbar` | `PanelContainer` | Anchors Preset → **Center Bottom**, Offset Top y Bottom `-4`, Grow Horizontal `Both`, Grow Vertical `Begin` |
| `Hotbar/Slots` | `HBoxContainer` | Separation `4`, script `scripts/tool_row.gd` |

Los anclajes son el mismo truco que el reloj de la esquina, girado: el reloj tiene
los dos anclajes horizontales en `1` y crece hacia la izquierda; la barra los
tiene los dos en `0,5` y crece **hacia los dos lados**, así que queda centrada sin
que nadie calcule su anchura. Y con los verticales en `1` y `Grow Vertical` en
`Begin`, crece hacia arriba desde el borde de abajo.

El HUD solo tiene que pasar el recado:

**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you carry, what you have left in you,
## where the day is, and what is in your hands.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)

@onready var _counts := {
	&"wood": $Panel/Box/Counters/Wood/Count,
	&"stone": $Panel/Box/Counters/Stone/Count,
	&"herb": $Panel/Box/Counters/Herb/Count,
}
@onready var _energy: Control = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Slots


func _ready() -> void:
	_hotbar.tool_picked.connect(tool_picked.emit)


func show_amount(resource: StringName, amount: int) -> void:
	var label: Label = _counts[resource]
	label.text = str(amount)
	# Flash it back down from bright: a number ticking up in a corner is easy
	# to miss while you are looking at your feet.
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(Color(2.0, 1.8, 0.6))


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	_energy.deny()


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day


func show_tools(tools: Dictionary, held: int) -> void:
	_hotbar.show_tools(tools, held)
```

Esa señal `tool_picked` reenviada es para que `main.gd` se entere de que has
pinchado una casilla **sin tener que saber cómo se llaman los nodos del HUD**.
Cada capa habla solo con la de al lado, igual que el recurso avisa a `main.gd` de
lo que ha dado sin saber que existe un contador.

## El taller

Es la pantalla grande de la lección, y a la vez la más tonta: tres columnas de
`Label` y una lista de botones.

Lo que sí merece un párrafo es **por qué es una sola pantalla**. Un inventario, una
ficha de personaje y una mesa de crafteo parecen tres cosas, pero las tres
responden a la misma pregunta — *qué tengo* — y las tres se leen en el mismo
momento: cuando paras. Separarlas serían tres pantallas que abrir por turnos para
comparar entre ellas.

**Escena → Nueva escena** → `CanvasLayer` → renómbralo **`CraftMenu`** → **Layer**
`9`, **Process Mode** `Always` → guarda como `scenes/craft_menu.tscn`.

```
CraftMenu  (CanvasLayer, Layer 9, Process Mode Always)
├── Dim     (ColorRect, Full Rect, negro con alfa 0,6)
└── Center  (CenterContainer, Full Rect)
    └── Panel  (PanelContainer)
        └── Box  (VBoxContainer, Separation 8)
            ├── Title    (Label «Taller», Font Size 14, centrado)
            ├── Columns  (HBoxContainer, Separation 16, Alignment Center)
            │   ├── Who    (VBoxContainer)  ← la ficha
            │   │   ├── Heading   (Label «Cavernícola»)
            │   │   ├── Portrait  (TextureRect)
            │   │   ├── Day       (Label «Día 1»)
            │   │   └── Energy    (Control, script energy_bar.gd, min. 72x7)
            │   ├── Bag    (VBoxContainer)  ← la mochila
            │   │   ├── Heading       (Label «Mochila»)
            │   │   ├── Counters      (VBoxContainer)
            │   │   │   ├── Wood   (HBoxContainer: Icon, Count, Name)
            │   │   │   ├── Stone  (HBoxContainer: Icon, Count, Name)
            │   │   │   └── Herb   (HBoxContainer: Icon, Count, Name)
            │   │   ├── ToolsHeading  (Label «Herramientas»)
            │   │   └── Tools         (HBoxContainer, script tool_row.gd)
            │   └── Bench  (VBoxContainer)  ← la mesa
            │       ├── Heading  (Label «Crafteo»)
            │       └── Recipes  (VBoxContainer)   ← vacío
            └── Footer   (HBoxContainer)
                ├── Hint   (Label, Size Flags Horizontal → Expand Fill)
                └── Close  (Button «Cerrar»)
```

**`Process Mode` en `Always`** es lo mismo que lleva el diálogo de salir: la
pantalla que pausa el juego tiene que seguir funcionando ella misma, o no podrías
cerrarla.

**El retrato reaprovecha `player_walk.png`.** Es una tira de ocho fotogramas, así
que un `TextureRect` a secas te enseñaría los ocho. Un **`AtlasTexture`** es una
ventana recortada sobre otra textura: en *Texture* del `TextureRect` elige
**New AtlasTexture**, dentro pon `assets/player_walk.png` en *Atlas* y
`(0, 0, 24, 36)` en *Region*, y ya solo se ve el primer fotograma. Luego, en el
`TextureRect`, **Expand Mode** `Ignore Size`, **Stretch Mode**
`Keep Aspect Centered` y **Custom Minimum Size** `(48, 72)` para verlo al doble.

**La barra de energía es la misma de la lección 12**, el mismo script en un nodo
nuevo. Cuando escribiste `energy_bar.gd` no sabías que iba a acabar aquí, y no ha
hecho falta tocarlo: se dibuja del tamaño que le den y le da igual quién le diga
el nivel.

Y `Recipes` va **vacío**, como el `GridContainer` de las instrucciones, porque
cuántas filas hay lo decide `Toolkit.KINDS`:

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
}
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
		energy: int, most: int, day: int) -> void:
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	for kind in _buttons:
		# Greyed either because the bag is short, or because the one you carry is
		# already as good as new: a worn tool and a fresh one of the same kind is
		# not a choice worth having, so making one you own renews it instead.
		_buttons[kind].disabled = (not Toolkit.affordable(carried, kind)
			or tools.get(kind, 0) >= Toolkit.KINDS[kind]["uses"])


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

**`craft_requested.emit.bind(kind)`** es la pieza nueva. `bind` deja argumentos
pegados a la llamada: los cuatro botones comparten un solo destino y cada uno
lleva puesto de qué herramienta es, así que nadie tiene que averiguar qué fila se
ha pulsado. Sin `bind` harías cuatro funciones idénticas o guardarías el botón en
un diccionario para buscarlo después.

**`show_state` lo pinta todo de una vez.** Podría haber un método por columna,
pero todo lo que sale en esta pantalla viene del mismo sitio y se mira en el mismo
instante; partirlo en cinco métodos sería inventarse cinco maneras de que las
columnas se queden desfasadas entre ellas.

**Los botones grises tienen dos motivos** y los dos importan: o no llevas
materiales, o la que llevas ya está nueva. Craftear una herramienta que ya tienes
la deja como nueva en vez de darte una segunda, porque «un hacha gastada y otra
sin usar en la misma mano» no es una decisión interesante, es una lista que
ordenar.

## Lo que cuesta un golpe

Y ahora la parte que hace que todo esto sea juego y no pantallas. `main.gd` ya
era quien cobraba la energía de cada acción; ahora también es quien guarda lo que
has fabricado y lo que llevas en la mano.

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

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1


func _ready() -> void:
	_build_ground()
	_build_banks()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_build_props()
	_build_treeline()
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
	# Four static walls around the field, rather than a body per border tile.
	var field := _field_rect()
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
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)

	await _player.action_hit

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
	if not _has_energy(cost) or not _player.act(recipe["action"]):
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
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day)


func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)
	# Eating and sleeping are not in the game yet, so for now the night is what
	# restores you. When they arrive, this is the line that goes.
	_energy = MAX_ENERGY
	_hud.show_energy(_energy, MAX_ENERGY)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
```

Lo nuevo, de arriba abajo:

**`_tools` guarda solo lo que has hecho.** Kind → usos que le quedan, y cuando
llega a cero la entrada **se borra**. Así «¿tengo un hacha?» es
`_tools.has(AXE)` y no hay que acordarse de comparar con cero en cada sitio. Es
la misma decisión que tomó `_props` en la lección 11: el diccionario *es* la
respuesta.

**`_held` es lo que llevas en la mano**, o `Toolkit.NONE`. Pulsar la tecla de la
herramienta que ya llevas la guarda, en vez de no hacer nada: una tecla que hace
y deshace se aprende sola.

**`_helping_tool()` contesta con una sola cosa.** Manos vacías, la herramienta
equivocada o una rota son todas `NONE`, así que quien pregunta tiene **un** caso
que comprobar y no tres. Fíjate en `_tools.get(_held, 0) <= 0`: con `_held` en
`-1` el `get` devuelve el `0` por defecto, y por eso no hace falta preguntar
antes si llevas algo.

**La herramienta se gasta cuando pagas el golpe, no cuando el golpe llega.** Es
decir, junto a la energía y antes del `await`. Lo importante es que las dos cosas
se cobran en el mismo instante y detrás de la misma negativa: si `act()` dice que
no porque ya hay una animación en marcha, no se paga ninguna de las dos. Cobrar
la energía antes del `await` y el desgaste después dejaría un hueco de cuatro
décimas en el que salirse.

**`_on_craft_requested` vuelve a preguntar** si te lo puedes permitir, aunque el
botón estuviera gris. El taller decide qué **dibujar**; esto decide qué **pasa**.
Que las dos preguntas sean la misma función `static` en `Toolkit` es lo que
garantiza que no puedan contestar distinto.

**Abrir el taller está aquí, cerrarlo no.** Y no es un olvido: el taller pausa el
árbol, y un nodo pausado no recibe entrada, así que en cuanto está abierto
`main.gd` deja de oír el teclado. La pantalla tiene que saber salir sola. Es la
misma razón por la que el diálogo de la lección 8 lleva `Process Mode` en
`Always`.

## Compruébalo

Pulsa **F5**.

1. En el menú hay tres botones y las flechas se mueven entre ellos.
   **Instrucciones** abre la tabla de teclas; `Esc` o **Volver** la cierran y el
   foco vuelve a donde estaba. **Salir** pregunta y cierra el juego.
2. Entra al campo. Abajo en el centro hay cuatro huecos con el fantasma de cada
   herramienta y su número.
3. Recoge un par de troncos y un par de piedras (`E` sobre lo que hay tirado).
4. Pulsa `I`. El taller se abre, el mundo se para, y a la izquierda está el
   cavernícola con su día y su energía. En **Crafteo**, `Hacha` deja de estar
   gris cuando tienes 1 madera y 2 piedras. Púlsalo.
5. Cierra con `I` o **Cerrar**. El hacha está en la casilla `2`, con el borde
   dorado porque la llevas en la mano, y con la barra de durabilidad llena.
6. Tala un árbol y mira la barra de energía: baja **la mitad** que antes. La de
   durabilidad del hacha baja un poco con cada golpe.
7. Pulsa `2`. La sueltas y el borde dorado se apaga; talar vuelve a costar lo de
   antes. Pulsa `2` otra vez y la recuperas.
8. Pulsa `Esc`. Ahora pregunta **«¿Volver al menú?»**, y al decir sí apareces en
   el menú — y el menú **responde**, no se queda pausado.

Si el hacha te dura 30 golpes y desaparece de la barra al gastarse, todo está en
su sitio.

## Ficheros al terminar

**`scenes/instructions.tscn`**

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/instructions.gd" id="1_help"]

[node name="Instructions" type="CanvasLayer"]
layer = 10
script = ExtResource("1_help")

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
theme_override_constants/separation = 10

[node name="Title" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_font_sizes/font_size = 14
text = "Cómo se juega"
horizontal_alignment = 1

[node name="Table" type="GridContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/h_separation = 14
theme_override_constants/v_separation = 4
columns = 2

[node name="Back" type="Button" parent="Center/Panel/Box"]
custom_minimum_size = Vector2(72, 0)
layout_mode = 2
size_flags_horizontal = 4
text = "Volver"
```

**`scenes/craft_menu.tscn`**

```
[gd_scene load_steps=9 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]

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

**`scenes/menu.tscn`**

```
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/menu.gd" id="1_menu"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="2_quit"]
[ext_resource type="Texture2D" path="res://assets/ui/menu_bg.png" id="3_bg"]
[ext_resource type="Texture2D" path="res://assets/ui/emblem.png" id="4_emblem"]
[ext_resource type="PackedScene" path="res://scenes/instructions.tscn" id="5_help"]

[node name="Menu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_menu")

[node name="Background" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
texture = ExtResource("3_bg")
expand_mode = 1
stretch_mode = 6

[node name="Center" type="CenterContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Box" type="VBoxContainer" parent="Center"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Emblem" type="TextureRect" parent="Center/Box"]
layout_mode = 2
texture = ExtResource("4_emblem")
stretch_mode = 3

[node name="Card" type="PanelContainer" parent="Center/Box"]
layout_mode = 2

[node name="Inner" type="VBoxContainer" parent="Center/Box/Card"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Title" type="Label" parent="Center/Box/Card/Inner"]
layout_mode = 2
theme_override_font_sizes/font_size = 18
text = "Caveman Farmer"
horizontal_alignment = 1

[node name="Play" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Jugar"

[node name="Help" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Instrucciones"

[node name="Quit" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Salir"

[node name="QuitDialog" parent="." instance=ExtResource("2_quit")]

[node name="Instructions" parent="." instance=ExtResource("5_help")]
```

**`scenes/hud.tscn`**

```
[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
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
```

**`scenes/main.tscn`**

```
[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="."]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="."]

[node name="Highlight" type="Node2D" parent="."]
script = ExtResource("2_highlight")

[node name="Entities" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Player" parent="Entities" instance=ExtResource("3_player")]

[node name="HUD" parent="." instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." instance=ExtResource("7_craft")]
```

## Y ahora qué

La hoguera y la caña se pueden fabricar, se gastan y ocupan su casilla, pero
todavía no hacen nada: cocinar y pescar no están en el juego. Están puestas a
propósito con su fila en `Toolkit.KINDS` y su `helps` vacío, porque el hueco donde
irán ya existe.

Lo que abren estas dos piezas:

- **Comer y dormir.** `main.gd` lleva desde la lección 12 una línea marcada como
  temporal: el día que amanece te devuelve toda la energía. Con una hoguera y algo
  que cocinar, esa línea por fin se puede quitar.
- **Pescar.** La caña, el río del borde y una casilla de agua a la que se pueda
  apuntar. El borde ya está; lo que falta es poder trabajar una casilla que no
  pisas.
- **Más recetas.** Todo lo que sea «cuesta esto, aguanta tanto, abarata aquello»
  es una fila más en la tabla y ni una línea más de código.
- **Guardar la partida.** Ahora que hay algo que perder — herramientas a medio
  gastar, una mochila llena — empieza a doler cerrar el juego. `_carried`,
  `_tools`, `_energy` y el día son cuatro valores; `FileAccess` y un `JSON` los
  guardan enteros.
