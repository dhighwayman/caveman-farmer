# 30. Menús y partida guardada

El juego está completo, pero arranca directamente en el campo y no hay forma de
guardarlo ni de salir con dignidad. En esta última lección se le pone todo lo que
lo envuelve: una portada con los créditos, un menú con su música, un diálogo para
salir con `Esc` que también sirve para guardar, una pantalla de instrucciones y unos
botones en pantalla para quien juegue con el ratón. Y la partida guardada, que
vuelve a dejar el mundo tal como lo dejaste.

## La partida guardada

Hay una sola partida, en `user://partida.save`. `SaveGame` sólo sabe del fichero:
qué se guarda lo decide `main.gd`, porque es el único script que tiene estado.

Se guarda con `store_var` y no en JSON porque lo que se guarda son sobre todo
diccionarios con claves `Vector2i` (`_worked`, los cultivos, las hogueras), y JSON
convertiría cada clave en un texto que habría que volver a interpretar. Se rechazan
los objetos en las dos direcciones (el `false` de `store_var` y `get_var`), así que
una partida sólo puede tener datos simples.

`VERSION` se sube cada vez que cambia la forma de lo guardado, y un fichero de otra
versión se rechaza en vez de leerse a medias en un juego en el que ya no encaja. No
hay código de compatibilidad.

`resume` es estático porque tiene que cruzar un cambio de escena:
`change_scene_to_file` recibe una ruta, no parámetros. El menú lo pone a `true`
justo antes de ir al campo y `main.gd` lo lee una vez al arrancar.

Crea `scripts/save_game.gd`:

<!-- código: scripts/save_game.gd -->
**`scripts/save_game.gd`**

```gdscript
class_name SaveGame
extends RefCounted

## The one saved game: where it lives, and the two ends of putting a game there
## and getting it back.
##
## One slot, written when you ask for it from the pause dialog and read when you
## pick "Continuar" on the title screen. What goes in it is `main.gd`'s to say,
## because `main.gd` is the one script that owns state; this only knows the file.
##
## `store_var` rather than JSON, because what is being saved is mostly
## dictionaries keyed on `Vector2i` - `_worked`, the crops, the fires - and JSON
## would turn every key into a string to be parsed back. Objects are refused on
## both ends, so a save can only ever hold plain data.

const PATH := "user://partida.save"

## Bumped when the shape of a save changes, so an old file is turned away rather
## than half read into a game it no longer fits.
const VERSION := 3

## Set by the title screen just before it changes to the field, and read once by
## `main.gd` as it starts. A static rather than an argument because a scene change
## takes a path, not parameters, and this is the one thing that has to cross it.
static var resume := false


static func exists() -> bool:
	return not read().is_empty()


static func write(data: Dictionary) -> bool:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		return false
	data["version"] = VERSION
	file.store_var(data, false)
	return true


## The saved game, or an empty dictionary when there is none or it is not one this
## version can read.
static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return {}
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version", 0) != VERSION:
		return {}
	return data
```
<!-- /código -->

La bolsa sabe guardarse y restaurarse sola, con las claves de siempre: lo que
llevas, lo almacenado, las herramientas, la que tienes en la mano y las semillas.

Una hoguera guarda cuántas noches le quedan. `nights()` lo dice y `resume()` lo
vuelve a poner al cargar: una apagada vuelve a salir apagada desde el primer
fotograma.

<!-- código: scripts/campfire.gd -->
**`scripts/campfire.gd`** (cambios)

```gdscript
func _process(delta: float) -> void:
	...


## How many nights are left in it. Zero is a cold hearth.
func nights() -> int:
	return _nights


func lit() -> bool:
	...


## Sets how many nights are left, for a saved game. Zero is a cold hearth, drawn
## as one from the first frame.
func resume(nights: int) -> void:
	_nights = nights
	set_process(lit())
	queue_redraw()
```
<!-- /código -->

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
func first_seed() -> int:
	...


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing}


## And back.
func restore(data: Dictionary) -> void:
	carried = data["carried"]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	seed_store = data["seed_store"]
	sowing = data["sowing"]
```
<!-- /código -->

## La portada

Al arrancar, una pantalla negra muestra la tarjeta del autor y luego el título,
cada una con un fundido de entrada y de salida, y pasa al menú. Todo es un único
`Tween` encadenado, en el que cada paso espera al anterior. Cualquier tecla o clic
se la salta. `_leaving` evita que el tween y una tecla pidan los dos el cambio de
escena.

Crea `scripts/splash.gd`:

<!-- código: scripts/splash.gd -->
**`scripts/splash.gd`**

```gdscript
extends Control

## Opening credits: the author card, then the game title, then the menu.

const MENU := "res://scenes/menu.tscn"

## Seconds each card takes to fade in or out.
const FADE := 0.6
## Seconds each card stays fully visible.
const HOLD := 1.4

@onready var _credit: Label = $Credit
@onready var _title: Label = $Title

var _leaving := false


func _ready() -> void:
	_credit.modulate.a = 0.0
	_title.modulate.a = 0.0

	# One tween chained end to end: every step waits for the previous one.
	var tween := create_tween()
	for card in [_credit, _title]:
		tween.tween_property(card, "modulate:a", 1.0, FADE)
		tween.tween_interval(HOLD)
		tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(_go_to_menu)


func _unhandled_input(event: InputEvent) -> void:
	# Any key or click skips the credits.
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_go_to_menu()


func _go_to_menu() -> void:
	# Guarded because the tween and a keypress can both ask to leave.
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file(MENU)
```
<!-- /código -->

Crea la escena `scenes/splash.tscn` con un `Control` **`Splash`** a pantalla
completa (preset *Full Rect*) y `splash.gd`. Dentro, un `ColorRect`
**`Background`** casi negro y dos `Label`, **`Credit`** y **`Title`**, los dos a
pantalla completa y centrados en horizontal y vertical, con tamaño de fuente 9 y 27:

<!-- código: scenes/splash.tscn -->
**`scenes/splash.tscn`**

```ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/splash.gd" id="1_splash"]

[node name="Splash" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_splash")

[node name="Background" type="ColorRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.05, 0.05, 0.07, 1)

[node name="Credit" type="Label" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
theme_override_font_sizes/font_size = 9
text = "Julen Santamaría presenta"
horizontal_alignment = 1
vertical_alignment = 1

[node name="Title" type="Label" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
theme_override_font_sizes/font_size = 27
text = "Caveman Farmer"
horizontal_alignment = 1
vertical_alignment = 1
```
<!-- /código -->

Ahora ésta es la escena con la que arranca el juego: en **Proyecto → Ajustes del
proyecto → Application → Run**, pon **Main Scene** en `res://scenes/splash.tscn`.

## Salir con Esc, y guardar

El diálogo de salir es una capa autocontenida como el mapa y el taller, con
`open()` y `close()`. El mismo diálogo sirve en las dos pantallas: desde el menú,
«sí» cierra el juego; desde el campo, vuelve al menú. Eso es una propiedad,
`leaves_to`, y dos frases distintas, no dos escenas.

En el campo, además, es donde se guarda: ya es la pantalla que para el juego y te
pregunta algo, así que lleva un botón más, `Save`, visible sólo allí (en el menú no
hay nada que guardar). El diálogo no sabe qué es una partida: emite
`save_requested`, y `main.gd` contesta con `say`, una línea debajo de los botones
que dice si se ha guardado.

Aquí aparecen las reglas que las capas aprendieron por las malas:

- Pausa el árbol, así que lleva **Process → Mode** en `Always` (`process_mode = 3`)
  y se cierra él mismo: un nodo en pausa no recibe teclado.
- Al abrir guarda qué control tenía el foco y al cerrar se lo devuelve. Si no, al
  cancelar el diálogo en el menú, el foco se queda en un botón que ya no se ve y las
  flechas dejan de funcionar.
- Al abrir pone el foco en «No», para que un Intro por reflejo no cierre el juego.
- Antes de cambiar de escena quita la pausa. `paused` es del árbol, no de la
  escena, y seguiría puesta al llegar al menú: un menú en pausa es un menú cuyos
  botones no hacen nada.
- Consume el `Esc` con `set_input_as_handled`, para que nada más reaccione a la
  misma tecla.

Crea `scripts/quit_dialog.gd`:

<!-- código: scripts/quit_dialog.gd -->
**`scripts/quit_dialog.gd`**

```gdscript
extends CanvasLayer

## Asks for confirmation before leaving, and pauses the game while it is open.
##
## The same dialog serves both screens: from the menu, leaving means closing the
## game; from the field it means going back to the menu. That is one property and
## two words of text, not two scenes.
##
## In the field it is also where you save, because it is already the screen that
## stops the game and asks you something: one more button, shown only there - on
## the title screen there is nothing to save. The dialog does not know what a game
## is; it asks, and `main.gd`, which owns every piece of state, answers with `say`.

signal save_requested

## Where "yes" goes. Empty closes the game; a scene path leaves for that scene.
@export_file("*.tscn") var leaves_to := ""

const ASK_QUIT := "¿Quieres salir?"
const ASK_LEAVE := "¿Volver al menú?"

@onready var _question: Label = $Center/Panel/Box/Question
@onready var _yes: Button = $Center/Panel/Box/Buttons/Yes
@onready var _no: Button = $Center/Panel/Box/Buttons/No
@onready var _save: Button = $Center/Panel/Box/Save
@onready var _said: Label = $Center/Panel/Box/Said

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_question.text = ASK_QUIT if leaves_to.is_empty() else ASK_LEAVE
	_yes.pressed.connect(_on_yes_pressed)
	_no.pressed.connect(close)
	_save.visible = not leaves_to.is_empty()
	_save.pressed.connect(save_requested.emit)
	_said.visible = false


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
	_said.visible = false
	get_tree().paused = true
	# Focus "No" so a reflexive Enter cannot quit the game by accident.
	_no.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## A line under the buttons: whether the save took.
func say(text: String) -> void:
	_said.text = text
	_said.visible = true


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
<!-- /código -->

La escena `scenes/quit_dialog.tscn` es un `CanvasLayer` **`QuitDialog`** con
**Layer** `10`, **Process → Mode** `Always` y el script. Dentro, un `ColorRect`
**`Dim`** a pantalla completa y un `CenterContainer` **`Center`** con un
`PanelContainer` **`Panel`** y, en él, un `VBoxContainer` **`Box`** con: el
`Label` **`Question`**, un `HBoxContainer` **`Buttons`** con los botones **`Yes`**
(«Sí») y **`No`**, el botón **`Save`** («Guardar partida») y el `Label` **`Said`**:

<!-- código: scenes/quit_dialog.tscn -->
**`scenes/quit_dialog.tscn`**

```ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/quit_dialog.gd" id="1_quit"]

[node name="QuitDialog" type="CanvasLayer"]
layer = 10
process_mode = 3
script = ExtResource("1_quit")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.55)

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

[node name="Question" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
text = "¿Quieres salir?"
horizontal_alignment = 1

[node name="Buttons" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10
alignment = 1

[node name="Yes" type="Button" parent="Center/Panel/Box/Buttons"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Sí"

[node name="No" type="Button" parent="Center/Panel/Box/Buttons"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "No"

[node name="Save" type="Button" parent="Center/Panel/Box"]
layout_mode = 2
text = "Guardar partida"

[node name="Said" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
horizontal_alignment = 1
```
<!-- /código -->

En `scenes/main.tscn`, instancia `quit_dialog.tscn` como hijo de `Main` justo
después de `HUD` y antes de `CraftMenu`, y en el inspector pon **Leaves To** en
`res://scenes/menu.tscn`. El orden importa: Godot reparte `_unhandled_input` de
abajo arriba, así que el taller, el banco y el mapa, que van después, ven el `Esc`
antes que el diálogo y pueden consumirlo para cerrarse sin que se abra también el
diálogo de salir.

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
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
[ext_resource type="Script" path="res://scripts/plot.gd" id="14_plot"]
[ext_resource type="PackedScene" path="res://scenes/bench.tscn" id="15_bench"]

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

[node name="Plot" type="Node2D" parent="."]
script = ExtResource("14_plot")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Las instrucciones

La pantalla de instrucciones es la lista de teclas, para consultarla desde el menú.
Ya no es donde se aprenden (eso lo hacen los pensamientos, en el momento en que una
tecla sirve para algo); es la referencia a la que se vuelve. Por eso puede repetir
la misma tecla muchas veces: `E` es casi todo el juego. Con las manos vacías tala,
rompe, recoge, cosecha, habla y construye junto a una obra; en un surco siembra; con
la azada labra, con la caña pesca, con la hoguera la deja en el suelo, con la lanza
caza; en la orilla tiende un puente; y junto a una hoguera encendida, o junto al
hogar encendido de tu casa, duerme hasta el amanecer. Ya no hay tecla de
construir, ni de sembrar, ni de dormir (ni acciones `build`, `plant` y `rest` en
el Input Map): la misma tecla hace lo que tiene
sentido donde estás. La tabla `KEYS` son datos: añadir una tecla es una línea
y nada más. Las etiquetas se crean en `_ready`, dos por fila, dentro de un
`GridContainer` de dos columnas.

No pausa nada (se abre desde el menú), pero consume el `Esc` que la cierra, o ese
mismo `Esc` abriría a continuación el diálogo de salir.

Crea `scripts/instructions.gd`:

<!-- código: scripts/instructions.gd -->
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
	["E / F", "Talar, romper, recoger o cosechar lo que pisas, hablar, construir"],
	["1 - 6", "Coger o dejar una herramienta de la barra"],
	["7 - 0", "Elegir de qué grano sale la próxima semilla"],
	["E / F", "Con la azada, abrir un surco en la tierra"],
	["E / F", "En un surco, sembrar del grano que tengas elegido"],
	["E / F", "Con la caña, pescar donde el agua burbujea"],
	["E / F", "Con la hoguera, dejarla encendida en el suelo"],
	["E / F", "Con la lanza, tirarla al animal que tengas más cerca"],
	["E / F", "En la orilla, tender un puente"],
	["E / F", "Junto a una hoguera encendida, dormir hasta el amanecer"],
	["M", "Mirar el mapa del mundo y dónde estás"],
	["I / C", "Abrir el inventario: personaje, mochila y semillas"],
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
<!-- /código -->

La escena `scenes/instructions.tscn`: un `CanvasLayer` **`Instructions`** con
**Layer** `10`; dentro, **`Dim`** y **`Center`** como en el diálogo, y en el panel
un `VBoxContainer` con el título «Cómo se juega», un `GridContainer` **`Table`** de
dos columnas y el botón **`Back`** («Volver»):

<!-- código: scenes/instructions.tscn -->
**`scenes/instructions.tscn`**

```ini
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
<!-- /código -->

## El menú

El menú ofrece seguir, jugar, leer las instrucciones o salir. «Continuar» sólo
aparece si hay una partida guardada, y entonces es el botón con el foco, porque
volver es lo más común; «Jugar» pasa a llamarse «Nueva partida» para decir lo que
hace a su lado. Empezar una partida nueva no borra la anterior: sólo la borra
guardar encima.

«Salir» abre el mismo diálogo que `Esc`, así que salir con el ratón y con el
teclado hacen la misma pregunta. «Instrucciones» abre su capa. Y el menú tiene su
propio `Jukebox` tocando la pieza `menu`. No se apaga al empezar a jugar: cambiar
de escena libera este tocadiscos con todo lo demás, y el del campo arranca con su
propio fundido desde el silencio.

Crea `scripts/menu.gd`:

<!-- código: scripts/menu.gd -->
**`scripts/menu.gd`**

```gdscript
extends Control

## Title screen: carry on, play, read what the keys do, or leave.
##
## "Continuar" is only there when there is a saved game to continue, and then it
## is the button with the keyboard on it - coming back is the common case - while
## "Jugar" becomes "Nueva partida" to say what it does next to it. Starting a new
## game does not throw the old one away; only saving over it does.
##
## The two overlays are the same pattern as the quit dialog and reuse it: a
## self-contained scene that knows how to show and hide itself, so the menu only
## has to say which button opens which.

const GAME := "res://scenes/main.tscn"

@onready var _continue: Button = $Center/Box/Card/Inner/Continue
@onready var _play: Button = $Center/Box/Card/Inner/Play
@onready var _help: Button = $Center/Box/Card/Inner/Help
@onready var _quit: Button = $Center/Box/Card/Inner/Quit
@onready var _instructions: CanvasLayer = $Instructions
@onready var _quit_dialog: CanvasLayer = $QuitDialog
@onready var _jukebox: Jukebox = $Jukebox


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_continue.pressed.connect(_on_continue_pressed)
	_continue.visible = SaveGame.exists()
	if _continue.visible:
		_play.text = "Nueva partida"
	_help.pressed.connect(_instructions.open)
	# The same dialog Escape opens, so leaving by mouse and leaving by keyboard
	# ask the same question.
	_quit.pressed.connect(_quit_dialog.open)
	# Focus it so the keyboard works without touching the mouse first.
	(_continue if _continue.visible else _play).grab_focus()
	_jukebox.play(&"menu")


func _on_continue_pressed() -> void:
	SaveGame.resume = true
	get_tree().change_scene_to_file(GAME)


func _on_play_pressed() -> void:
	# Nothing fades: changing the scene frees this jukebox with everything else in
	# it, and the field's own comes up under its own crossfade from silence. A
	# fade-out here would only delay the cut by two seconds and then cut anyway.
	get_tree().change_scene_to_file(GAME)
```
<!-- /código -->

La escena `scenes/menu.tscn` es un `Control` **`Menu`** a pantalla completa con
`menu.gd`. Dentro:

- Un `TextureRect` **`Background`** a pantalla completa con
  `assets/ui/menu_bg.png`, **Expand Mode** `Ignore Size` y **Stretch Mode**
  `Keep Aspect Covered`.
- Un `CenterContainer` **`Center`** con un `VBoxContainer` **`Box`**: el emblema
  (`assets/ui/emblem.png`) y un `PanelContainer` **`Card`** con un
  `VBoxContainer` **`Inner`** que tiene el título y los cuatro botones,
  **`Continue`**, **`Play`**, **`Help`** y **`Quit`**.
- Las instancias de `quit_dialog.tscn` (sin **Leaves To**: desde el menú, «sí»
  cierra el juego) e `instructions.tscn`, y un `Node` **`Jukebox`** con
  `jukebox.gd`.

<!-- código: scenes/menu.tscn -->
**`scenes/menu.tscn`**

```ini
[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://scripts/menu.gd" id="1_menu"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="2_quit"]
[ext_resource type="Texture2D" path="res://assets/ui/menu_bg.png" id="3_bg"]
[ext_resource type="Texture2D" path="res://assets/ui/emblem.png" id="4_emblem"]
[ext_resource type="PackedScene" path="res://scenes/instructions.tscn" id="5_help"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="6_jukebox"]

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

[node name="Continue" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Continuar"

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

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("6_jukebox")
```
<!-- /código -->

## Botones en pantalla

Quien juega con el ratón necesita botones: uno para lo que se hace todo el rato
(«Actuar», la tecla E), abajo a la derecha, y dos más (inventario y mapa), en
columna abajo a la izquierda. No hay botón de sembrar, ni de construir, ni de
dormir, porque no hay tecla: las tres cosas son «Actuar».

Todo `KeyPad` es una sola idea: **un botón pulsa la tecla**. No llama a `main.gd`
ni emite una señal que haya que conectar. Crea un `InputEventAction` y lo mete en la
tubería de entrada de Godot con `Input.parse_input_event`, así que
`_unhandled_input` lo ve exactamente igual que el teclado. Todas las reglas sobre
qué hace una tecla (que `E` lanza la caña si la llevas, que en la orilla tiende un
puente, que junto al fuego te acuesta, que el taller se cierra solo porque está en pausa) siguen funcionando
sin saber que existen botones, y no hay un segundo camino que mantener a la par.
`Input.action_press()` parece lo mismo pero no lo es: cambia el estado que se
consulta con `Input.get_axis`, pero no despacha ningún evento, y nada de lo que
escucha en `_unhandled_input` se enteraría.

`_tap` pulsa y, un fotograma después, suelta. Las dos mitades hacen falta: sin
soltar, la acción se quedaría pulsada para siempre.

Los botones se construyen desde la tabla `PADS`, con la palabra, la tecla y un
icono de 24 píxeles (`icon_act.png`, `icon_workshop.png`, `icon_map.png`). Nunca
cogen el foco
(`FOCUS_NONE`): un botón con foco se tragaría la misma tecla que representa, y
después de pulsar «Actuar» una vez con el ratón cada `E` sería «activar el botón»
en vez de «golpear».

Crea `scripts/key_pad.gd`:

<!-- código: scripts/key_pad.gd -->
**`scripts/key_pad.gd`**

```gdscript
class_name KeyPad
extends BoxContainer

## The on-screen buttons: the one key you do things with, and the screens you open.
##
## The whole of this file is one idea, and it is the reason there is no second
## copy of anything here. A button does not call `main.gd`, and it does not emit a
## signal that something has to be wired to. **It presses the key.**
##
## ```gdscript
## var press := InputEventAction.new()
## press.action = action
## press.pressed = true
## Input.parse_input_event(press)
## ```
##
## That goes through Godot's own input pipeline, so `_unhandled_input` sees it
## exactly as it sees the keyboard and `event.is_action_pressed("craft")` is true
## for both. Every rule about what a key does - that `E` means a cast with the rod
## out and a bridge on a bank, that the workshop closes itself because
## it is paused - keeps working without knowing that buttons exist, and there is
## no second path to keep in step with the first.
##
## `Input.action_press()` is the nearby function that does *not* work: it sets the
## action's state for polling, which is what `Input.get_axis` reads for walking,
## but dispatches no event, so nothing listening in `_unhandled_input` ever hears
## it.

## The two groups, and what is in them. Rows rather than two hand-laid-out rows of
## buttons, so adding a key to the game is a line here and a line in the input map.
##
## `label` is the word and `key` is what is written on the keyboard - both, because
## the word is what you press with a mouse and the key is how you learn to stop.
const PADS := {
	&"do": [
		{"label": "Actuar", "key": "E", "action": &"gather",
			"icon": preload("res://assets/ui/icon_act.png")},
	],
	&"open": [
		{"label": "Inventario", "key": "I", "action": &"craft",
			"icon": preload("res://assets/ui/icon_workshop.png")},
		{"label": "Mapa", "key": "M", "action": &"map",
			"icon": preload("res://assets/ui/icon_map.png")},
	],
}

## How big a button of each kind is. Both are 30 tall, because both carry a 24
## pixel icon: the picture is what you aim at with a mouse and the word is what
## tells you which one it is.
const WIDE := {&"do": 104.0, &"open": 104.0}
const TALL := {&"do": 30.0, &"open": 30.0}

## Which of the two runs down the screen instead of across it.
##
## Once the buttons carried pictures they got wide enough that a row of them
## across the bottom left reached into the quick bar, which is centred there.
## Stacking them is not a workaround for that - it is the better shape anyway: the
## one you press all day stays under your right hand, and the ones you open things
## with are a column you scan rather than a row you read.
const DOWN := &"open"

## Which group this row holds. Set it in the scene.
@export var pad := &"do"


func _ready() -> void:
	vertical = pad == DOWN
	add_theme_constant_override("separation", 4)
	for key in PADS[pad]:
		add_child(_build(key))


func _build(key: Dictionary) -> Button:
	var button := Button.new()
	button.text = "%s  %s" % [key["label"], key["key"]]
	button.icon = key["icon"]
	# Never scaled: the icons were imported at 24 and the button is built around
	# them, which is the same deal the quick-bar slots get.
	button.expand_icon = false
	button.custom_minimum_size = Vector2(WIDE[pad], TALL[pad])
	# Never takes the keyboard. A button with focus would swallow the very key it
	# stands for: press `E` once with the mouse and every `E` after that would be
	# "activate the focused button" instead of "swing".
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_tap.bind(key["action"]))
	return button


## Presses a key, and lets go of it on the next frame.
##
## Both halves are needed. The press is what everything listening in
## `_unhandled_input` reacts to; the release is what stops the action reading as
## held down for ever, which would leave `Input.is_action_pressed` true and, for a
## direction, walk you off the map.
func _tap(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)

	await get_tree().process_frame

	var let_go := InputEventAction.new()
	let_go.action = action
	let_go.pressed = false
	Input.parse_input_event(let_go)
```
<!-- /código -->

En `scenes/hud.tscn` añade dos `PanelContainer` como hijos de `HUD`:

- **`Do`**, anclado abajo a la derecha (preset *Bottom Right*) con un margen de 4
  píxeles, y dentro un `BoxContainer` **`Keys`** con `key_pad.gd` y **Pad** `do`.
- **`Open`**, anclado abajo a la izquierda (preset *Bottom Left*), igual, con
  **Pad** `open`.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=11 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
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

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Meat"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Seed" type="Label" parent="Panel/Box"]
layout_mode = 2
text = "Sin semillas"

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Short" type="Label" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_colors/font_color = Color(1, 0.62, 0.5, 1)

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

[node name="Rows" type="VBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Bag" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 12
alignment = 1

[node name="Wood" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Meat"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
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

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```
<!-- /código -->

## Guardar y cargar en main.gd

En `_ready`, `main.gd` conecta el botón de guardar del diálogo y decide cómo empieza:
si viene de «Continuar», carga la partida; si no, despierta junto a la hoguera con
la escena de apertura, como hasta ahora. Recuerda que el bloque trae `_ready`
entero, para sustituirlo.

<!-- código: scripts/main.gd _quit _ready -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _sound: Sound = $Sound
@onready var _quit: CanvasLayer = $QuitDialog


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.wire = _wire_prop
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.seed_picked.connect(_sow_with)
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()
	_quit.save_requested.connect(_save)
	if SaveGame.resume:
		SaveGame.resume = false
		_load(SaveGame.read())
	else:
		_wake()
```
<!-- /código -->

`_save` es corto por una razón: todo lo que guarda ya es de este script. Lo que
llevas y has hecho, lo que cambiaste del mapa (`_worked`, lo que está volviendo a
crecer, los surcos), los cultivos con su hora de siembra, las noches que le quedan a
cada hoguera, los puentes, los edificios, dónde estás, la energía, la hora, los
pensamientos que ya tuviste, cómo van las lecciones de los maestros, la niebla del
mapa y si el hogar de la choza está encendido. Lo que *no* guarda es todo lo que el
mundo puede volver a contestar: los árboles que nadie taló, el río, los aldeanos en
casa. Preguntar otra vez da la misma respuesta. Dentro de una casa no es un sitio
del mundo, así que una partida guardada allí se guarda en la puerta.

De un edificio se guarda cuántas etapas tiene y lo que ya se le ha entregado para
la siguiente (`_saved_building`). La etapa que se está levantando en ese momento
cuenta como hecha, porque ya está pagada.

`_load` lo devuelve todo a su sitio. Se llama desde `_ready`, antes del primer
fotograma, para que la primera pasada del `Streamer` construya ya el mundo que
dejaste y no uno nuevo que luego haya que corregir. El reloj va antes que los
cultivos, porque la edad de un cultivo es el tiempo del reloj desde que se sembró.
Los surcos se vuelven a dibujar en el suelo, las hogueras se vuelven a poner (o se
reanuda la del claro, que ya está), los puentes se vuelven a tender con
`_place_bridge`, y los edificios de los maestros se vuelven a fundar y a subir
etapa a etapa. Al final se refresca todo lo que se ve: contadores, energía,
herramientas, semillas y el taller.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _on_gathered(resource: StringName, amount: int) -> void:
	...


# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------

## Writes the game down and says whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save() -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := _bag.save()
	data.merge({
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _inside_of.position + House.OUTSIDE if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
	})
	_quit.say("Partida guardada." if SaveGame.write(data) else "No se ha podido guardar.")


func _restore_building(building: House, saved: Array) -> void:
	for i in saved[0]:
		building.advance()
	building.given = saved[1]


## The teachers' buildings for a save: where, and how far up - counting the
## stage being built, which is paid for.
func _saved_sites() -> Dictionary:
	var out := {}
	for who: int in _sites:
		out[who] = [_sites[who].origin] + _saved_building(_sites[who])
	return out


## How far up a building is, counting the stage going up (everything for it is
## already handed over), and what has been given towards the next.
func _saved_building(building: House) -> Array:
	if _site == building:
		return [building.built() + 1, {}]
	return [building.built(), building.given]


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	_worked = data["worked"]
	_regrows = data["regrows"]
	# The clock before the crops, because a crop's age is the clock's time since
	# it was sown.
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		_place_crop(cell, saved[0], saved[1])
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	_restore_building(_house, data["house"])
	_thought.remember(data["said"])
	_village.lessons = data["lessons"]
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)

	for resource in _bag.carried:
		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Ahora arranca la portada: la tarjeta del autor, el título, y el menú
con su música. Pulsa **Instrucciones**, lee la tabla y vuelve con **Esc**. Pulsa
**Jugar**.

En el campo, abajo están los botones: pulsa **Actuar** con el ratón junto a un
arbusto y recoge igual que con **E**; después, **E** sigue funcionando. Pulsa
**Esc**: el juego se para y pregunta si quieres volver al menú. Pulsa **Guardar
partida** y debajo pondrá «Partida guardada.». Vuelve al menú: ahora aparece
**Continuar**, con el foco. Púlsalo y estarás donde lo dejaste, con lo que
llevabas, tus surcos, tus cultivos, tus hogueras y tus puentes.

Desde el menú, **Salir** o **Esc** preguntan «¿Quieres salir?», y «Sí» cierra el
juego.

## Fin

Eso es todo. Has construido, desde un proyecto vacío, un mundo de 280×280 casillas
que no se guarda en ningún sitio porque se calcula, un cavernícola que anda, tala,
pica, pesca, siembra, caza y duerme junto al fuego, un pueblo de maestros que llegan
de uno en uno, y la casa, los talleres y los almacenes que les levantas.

Si vas a seguir por tu cuenta, el patrón que más te va a servir es el que se ha
repetido en casi todas las lecciones: las variantes son filas de una tabla, no ramas
del código. Un cultivo, un maestro, una zona o una herramienta nueva deberían ser
una fila más. Y `main.gd` sigue siendo el único sitio que gasta, cobra y apunta lo
que has cambiado; todo lo demás avisa hacia arriba con señales.

Para exportar el juego, recuerda añadir `data/*.txt` al filtro de inclusión de la
exportación: las rutinas y los lugares no son recursos y Godot no los incluye solo.
