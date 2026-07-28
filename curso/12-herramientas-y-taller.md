# 12. Herramientas: barra rápida, taller y un menú con salida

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
el que acabó la lección 7.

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

| | Cuesta | Aguanta | Abarata | Se usa así |
| --- | --- | --- | --- | --- |
| Hoguera | 1 madera + 1 hierba | 20 usos | — | — |
| Hacha | 1 madera + 2 piedra | 30 usos | talar árboles | hachazo |
| Pico | 1 madera + 2 piedra | 30 usos | romper menas | picotazo |
| Caña | 1 madera + 1 hierba | 25 usos | — | lanzar el sedal |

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
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two whose job
## is not in the game yet — and `acts` how the caveman moves while using it.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 1, &"herb": 1},
		"uses": 20, "helps": Harvestable.GONE, "acts": Player.NONE,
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
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}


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

## El gesto es de la herramienta, no del árbol

Antes de los iconos, la columna que de verdad cambia el juego. Hasta ahora el
hacha era un **descuento invisible**: un árbol costaba 2 en vez de 4 y el
cavernícola lo talaba a puñetazos igual que antes. Un descuento no es una
herramienta.

Así que hay tres animaciones más — hachazo, picotazo y lanzar el sedal — y quien
decide cuál toca no es el árbol ni el jugador, es **la herramienta**:

```gdscript
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png")},
```

Léela entera y sale la frase completa: el hacha cuesta 1 madera y 2 piedra, dura
30 trabajos, **sirve para los árboles** y **se usa así**. El hacha sigue sin
saber talar. Sabe que un `TREE` le cuesta la mitad y que el gesto es ese.

La hoguera lleva `Player.NONE`, igual que lleva `Harvestable.GONE` en `helps`: la
misma pareja de «no encaja con nada» que hace que una herramienta sin oficio no
necesite ningún caso especial en ningún sitio.

### Dos hojas, no seis filas

El arte nuevo va en un fichero aparte, `player_tool.png`, y no como tres filas
más de `player_act.png`. La razón no es de diseño sino del generador: devuelve
lienzos de unos 1024x1024, y ahí caben doce fotogramas con el personaje dibujado
a 260 píxeles de alto. Con veinticuatro se queda en 130, que es la mitad de
detalle justo antes de reducirlo a 34 píxeles.

```
python3 tools/import_art.py tools art_src/acciones_herramienta.png 38
```

Ese `38` es el único número que hay que afinar, y el importador te da los dos
datos para hacerlo:

```
frame cell = 40x42, 4 columns, 3 rows -> offset = (0, -21), 17 colours
```

#### El sedal que llegó siendo un machete

Antes de mirar la celda, un arreglo que hace el propio importador. La fila de la
caña volvió con **el mismo problema que el icono, al revés**: en dos de los cuatro
fotogramas el generador pintó el sedal como una losa pálida ancha pegada al
mástil, que a 40 píxeles no se lee como un hilo sino como un machete. Y lo hizo en
unos fotogramas sí y en otros no, así que la herramienta cambiaba de forma a mitad
del gesto — el fallo que más se nota de todos, más que un brazo mal dibujado.

Se arregla por color, y se puede porque el sedal es **lo único casi blanco** en una
hoja de piel, cuero y piedra:

```python
def thin_the_cord(sheet):
	for y, row in enumerate(sheet):
		pale = [x for x, px in enumerate(row)
				if px[3] >= ALPHA_CUT and min(px[:3]) >= PALE
				and max(px[:3]) - min(px[:3]) <= PALE_SPREAD]
		for x in pale[:-1]:
			sheet[y][x] = (0, 0, 0, 0)
```

Un píxel por fila, el de más a la derecha, que es el borde que cuelga hacia fuera
del mástil. Los dos fotogramas que el generador dibujó bien ya tienen un píxel por
fila, así que pasan intactos: la regla no distingue entre arreglar y no tocar.

**Celda 40x42, no 34x40.** Las dos hojas no coinciden, así que —por tercera vez
en el curso, y por la misma razón de la lección 10— va en **su propio
`Sprite2D`**. Añade a `player.tscn` un hermano de `Act` llamado **`ActTool`**:

| Propiedad | Valor |
| --- | --- |
| Visible | *desmarcado* |
| Texture | `assets/player_tool.png` |
| Hframes | `4` |
| Vframes | `3` |
| Offset | `(0, -21)` |

Ese offset sale de la altura de celda de su hoja, y es el motivo de no compartir
sprite: uno solo tendría que cambiar textura *y* offset en el mismo instante, y
un píxel de desajuste ahí es un cavernícola que pega un salto al empezar a talar.
Con un nodo por hoja, los tres offsets dicen lo mismo — `-18` con celda de 36,
`-20` con 40, `-21` con 42 — y en los tres casos los pies caen en `y = 0`.

### Seis acciones y una tabla más

En `player.gd`, las tres acciones pasan a seis y dejan de ser «la fila número
tal»:

```gdscript
const ACTIONS := {
	SWING: {"tool": false, "row": 0},
	PICK: {"tool": false, "row": 1},
	PLANT: {"tool": false, "row": 2},
	CHOP: {"tool": true, "row": 0},
	MINE: {"tool": true, "row": 1},
	CAST: {"tool": true, "row": 2},
}
```

Hasta ahora el número de la acción **era** su fila, y por eso no hacía falta
tabla. Con dos hojas eso se acaba: `CHOP` es 3 y vive en la fila 0 de la otra
hoja. En cuanto un número deja de valer para dos cosas, se escribe la
correspondencia — que es el mismo criterio por el que existe `Harvestable.KINDS`.

`IMPACT` sigue valiendo 2 para las seis filas. No es suerte: las seis se
encargaron describiendo el fotograma 3 como el que llega. En la fila de la caña,
«llegar» es el momento en que sale el sedal.

## Los iconos, importados y no dibujados

Las cuatro herramientas necesitan un icono en la barra. Un icono de 20x20 es
justo el tipo de cosa que en este proyecto se dibuja con código —el reloj de la
lección 9 son ocho `draw_rect`, y un dibujo hecho en `_draw` no puede
desincronizarse de la tabla que lo genera—, y aquí **no se hace así**. Merece la
pena entender por qué, porque el motivo es el mismo que justificaba lo otro.

Estas cuatro dejaron de ser iconos. El cavernícola las sostiene, dibujadas, en
`player_tool.png`. Un hacha de líneas con filo en la barra rápida, al lado de un
sprite que blande un mazo de piedra romo, **es exactamente la desincronización
que aquel argumento quería evitar** — solo que entre el icono y el sprite en vez
de entre el icono y la tabla. Así que la imagen sale del mismo arte generado que
el sprite:

```
python3 tools/import_art.py tool_icons art_src/iconos_herramienta.png
```

**Tres, no cuatro.** La caña no sale de ahí, y la razón merece un párrafo porque
es una regla general: **un sedal colgando no sobrevive a la reducción.** El dibujo
generado era estupendo a 200 píxeles y llegó a 20 como un palo con tres motas
sueltas al lado, que es en lo que se convierte un hilo de un píxel al cuantizar.
Así que la caña se dibuja a mano en `make_icons.py`, al tamaño al que se usa, y
ahí el sedal es una línea de píxeles puesta a propósito y el flotador otro par.
Es un fichero nuevo, hermano de `make_font.py`, y se lee de un vistazo porque el
dibujo son cadenas de texto — un carácter por píxel:

**`tools/make_icons.py`**

```python
#!/usr/bin/env python3
"""Draws the icons that no generated image gave us, into assets/ui/.

Three of the four tools came out of `import_art.py tool_icons`. The fishing rod is
here because asking a model for one small icon, keying out what came back and
fixing it is more work than placing 200 pixels — the same trade `make_font.py`
makes for its glyphs.

And for a reason worth knowing before you try to generate one: **a hanging cord
does not survive being scaled down.** The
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
tools are 20x20, which is the box `ToolSlot` gives them.

    python3 tools/make_icons.py            # write the PNGs
    python3 tools/make_icons.py preview    # print them as text instead

"""

import os
import sys

from import_art import ink_of, outline, write_png

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, "assets", "ui")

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

ICONS = [("icon_rod", ROD, TOOL_PALETTE)]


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

Describir la forma como geometría se probó primero y se abandonó: a este tamaño no
hay píxeles suficientes para que una curva sea una curva. Dieciocho filas que
puedes leer son mejores que una fórmula que no puedes imaginarte.

Y entra en la tabla como una columna más, al lado de `costs`, `helps` y `acts`.
Con eso, `draw_icon` pasa de cincuenta líneas de `_line` y `_poly` a esto:

```gdscript
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
```

**Centrado, no escalado.** Los iconos se importan al tamaño al que se ven: la
caja de `ToolSlot` mide 22x20 con el margen quitado, y mide lo mismo en la barra
rápida que en el taller. Un bitmap escalado a un tamaño que no es múltiplo del
suyo deja píxeles de dos anchuras distintas, que en pixel art se ve a un metro.

Y el `alpha` sobrevive al cambio: es lo que dibuja el **fantasma** de una
herramienta que todavía no tienes.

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

**La barra de energía es la misma de la lección 9**, el mismo script en un nodo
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

Y donde antes había una línea, ahora hay dos:

```gdscript
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
```

**El descuento y el gesto se deciden juntos**, y eso no es casualidad: son la
misma pregunta. `_helping_tool` ya contestaba `NONE` con las manos vacías, con la
herramienta equivocada o con una rota, así que las tres cosas siguen dando el
gesto a puño limpio **sin un solo `if` nuevo**. Talar con el pico en la mano se
ve exactamente como talar sin nada, que es lo que es.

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
	_stand_in_front()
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
	_stand_in_front()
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
la misma decisión que tomó `_props` en la lección 8: el diccionario *es* la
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
misma razón por la que el diálogo de la lección 6 lleva `Process Mode` en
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
6. Tala un árbol y mira dos cosas: la barra de energía baja **la mitad** que
   antes, y el gesto es otro — baja el hacha de arriba abajo y la clava a la
   altura de la rodilla, en vez de golpear con los puños.
7. Con el hacha todavía en la mano, rompe una roca. Vuelve el gesto a puño
   limpio, porque el hacha no sirve ahí, y eso es exactamente lo que se ve.
8. Pulsa `2`. La sueltas y el borde dorado se apaga; talar vuelve a costar lo de
   antes y a hacerse a puñetazos. Pulsa `2` otra vez y la recuperas.
9. Pulsa `Esc`. Ahora pregunta **«¿Volver al menú?»**, y al decir sí apareces en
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

**`scripts/player.gd`**

```gdscript
class_name Player
extends CharacterBody2D

signal plant_requested
signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should.
signal action_hit

## Pixels per second.
@export var speed := 120.0
## Walk cycle frames per second.
@export var walk_fps := 12.0
## Action frames per second. Four frames at 10 makes an action last 0.4 s.
@export var act_fps := 10.0

## Which row of the walk sheet each way of facing is drawn on. Three rows and four
## directions, because sideways is drawn once and mirrored — and only sideways: the
## front and back rows are not symmetrical, and flipping the hide slung over one
## shoulder would swap it every other step.
##
## Note that the side row is not a profile. The caveman was drawn from a high three
## quarters from the start, facing the camera, and the action sheets are drawn to
## match, so "sideways" here means turned rather than in silhouette.
const SIDE := 0
const FRONT := 1
const BACK := 2

## The six actions: three bare-handed and three with a tool in his hands.
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5

## Which sheet each action is drawn from and which row of it.
##
## Two files rather than six rows of one, because the generator's canvas is what
## caps how tall the character can be drawn: twelve frames of him fit on one, and
## twenty-four come back at half the detail. They also came back with different
## cell heights, which is why each sheet is its own sprite with its own offset
## instead of one sprite swapping textures.
const ACTIONS := {
	SWING: {"tool": false, "row": 0},
	PICK: {"tool": false, "row": 1},
	PLANT: {"tool": false, "row": 2},
	CHOP: {"tool": true, "row": 0},
	MINE: {"tool": true, "row": 1},
	CAST: {"tool": true, "row": 2},
}

## Frames per action, and which of them is the one that lands. The same for all
## six, because all six rows were drawn to that description - for the rod, the
## frame that lands is the one where the line goes out.
const ACTION_FRAMES := 4
const IMPACT := 2

## Not doing anything in particular. Also what a tool with no job of its own puts
## in `Toolkit.KINDS[…]["acts"]`.
const NONE := -1

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act
@onready var _act_tool: Sprite2D = $ActTool

var _walk_time := 0.0
var _action := NONE
var _action_time := 0.0
var _landed := false
## Which walk row is showing, and the last way he turned. They are kept apart
## because they answer different questions: the row is where he is going now, and
## the flip is the last *sideways* he faced - which is what the actions use, since
## they only exist turned.
var _row := FRONT
var _facing_left := false
## Whichever of the two action sheets the current action is playing on.
var _sheet: Sprite2D = null


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	velocity = input * speed
	move_and_slide()

	# Sideways wins a diagonal. It has to win something, and it is the only one of
	# the three that also decides which way he will swing an axe.
	if not is_zero_approx(input.x):
		_row = SIDE
		_face(input.x < 0.0)
	elif not is_zero_approx(input.y):
		_row = FRONT if input.y > 0.0 else BACK
		_face(_facing_left)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_walk.frame = _row * _walk.hframes
	else:
		_walk_time += delta * walk_fps
		_walk.frame = _row * _walk.hframes + int(_walk_time) % _walk.hframes


## Starts a one-shot action, or returns false if one is already playing.
##
## That refusal does two jobs. Every action that starts runs to the end and
## emits exactly one `action_hit`, so whoever waits on it is never left hanging;
## and chopping cannot be sped up by hammering the key, because the animation is
## what sets the pace.
func act(action: int) -> bool:
	if _action != NONE:
		return false
	_action = action
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	_sheet = _act_tool if ACTIONS[action]["tool"] else _act
	_sheet.visible = true
	_sheet.frame = ACTIONS[action]["row"] * ACTION_FRAMES
	return true


func _animate_action(delta: float) -> void:
	_action_time += delta * act_fps
	var step := int(_action_time)

	if step >= IMPACT and not _landed:
		_landed = true
		action_hit.emit()

	if step >= ACTION_FRAMES:
		_action = NONE
		_sheet.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# Both sheets are four columns by three rows and `frame` counts across then
	# down, so a row starts at its number times four.
	_sheet.frame = ACTIONS[_action]["row"] * ACTION_FRAMES + step


## Remembers which way he last turned, and points every sprite that way. The walk
## sheet only obeys it on the side row — mirroring the front or the back would move
## the hide to the other shoulder — while the action sheets always do, because they
## are only drawn turned.
func _face(left: bool) -> void:
	_facing_left = left
	_walk.flip_h = left and _row == SIDE
	_act.flip_h = left
	_act_tool.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`scenes/player.tscn`**

```
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_act.png" id="3_player_act"]
[ext_resource type="Texture2D" path="res://assets/player_tool.png" id="4_player_tool"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Walk" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 8
vframes = 3
frame = 8
offset = Vector2(0, -18)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_act")
hframes = 4
vframes = 3
offset = Vector2(0, -20)

[node name="ActTool" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("4_player_tool")
hframes = 4
vframes = 3
offset = Vector2(0, -21)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

## Y ahora qué

La hoguera y la caña se pueden fabricar, se gastan y ocupan su casilla, pero
todavía no hacen nada: cocinar y pescar no están en el juego. Están puestas a
propósito con su fila en `Toolkit.KINDS` y su `helps` vacío, porque el hueco donde
irán ya existe.

Lo que abren estas dos piezas:

- **Comer y dormir.** `main.gd` lleva desde la lección 9 una línea marcada como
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
