# 29. Menús y partida guardada

El juego está completo, pero arranca directamente en el campo y no hay forma de
guardarlo ni de salir con dignidad. En esta última lección se le pone todo lo que
lo envuelve: una portada con los créditos, un menú con su música, un diálogo para
salir con `Esc` que también sirve para guardar, una pantalla de instrucciones y unos
botones en pantalla para quien juegue con el ratón, con un foco que los señala la
primera vez que hacen falta. Y las partidas guardadas, cinco huecos con el nombre
que les pongas y la fecha en que se guardaron, que vuelven a dejar el mundo tal
como lo dejaste y que se pueden tirar a la papelera.

## La partida guardada

Hay `SLOTS` partidas, cinco, cada una en su fichero (`user://partida_0.save` a
`partida_4.save`). `SaveGame` sólo sabe de los ficheros: qué se guarda lo decide
`main.gd`, porque es el único script que tiene estado. De cada partida sabe dos
cosas más, las que enseña la lista de huecos sin tener que cargar un juego: el
nombre que le diste (`title`) y cuándo se guardó por última vez (`saved`, la hora
de Unix). `when` la escribe como se escribe aquí, día, mes, año y hora, con la
hora de este ordenador: el fichero la guarda en UTC y `get_time_zone_from_system`
dice cuántos minutos hay que sumarle.

Se guarda con `store_var` y no en JSON porque lo que se guarda son sobre todo
diccionarios con claves `Vector2i` (`_worked`, los cultivos, las hogueras), y JSON
convertiría cada clave en un texto que habría que volver a interpretar. Se rechazan
los objetos en las dos direcciones (el `false` de `store_var` y `get_var`), así que
una partida sólo puede tener datos simples. `erase` borra el fichero de un hueco.

`VERSION` se sube cada vez que cambia la forma de lo guardado, y un fichero de otra
versión se rechaza en vez de leerse a medias en un juego en el que ya no encaja. No
hay código de compatibilidad.

`resume` es estático porque tiene que cruzar un cambio de escena:
`change_scene_to_file` recibe una ruta, no parámetros. El menú pone en él el hueco
que has elegido justo antes de ir al campo, y `main.gd` lo lee una vez al
arrancar; `NEW` (-1) es una partida nueva.

Crea `scripts/save_game.gd`:

<!-- código: scripts/save_game.gd -->
**`scripts/save_game.gd`**

```gdscript
class_name SaveGame
extends RefCounted

## The saved games: where they live, and the two ends of putting a game there
## and getting it back.
##
## `SLOTS` of them, each a file of its own, written when you pick one from the
## pause dialog and read when you pick one from "Continuar" on the title screen
## (`Slots`, the same screen both ways). What goes in one is `main.gd`'s to say,
## because `main.gd` is the one script that owns state; this only knows the
## files - and two things about each that the list of slots shows without
## loading a game: the name you gave it and when it was last saved.
##
## `store_var` rather than JSON, because what is being saved is mostly
## dictionaries keyed on `Vector2i` - `_worked`, the crops, the fires - and JSON
## would turn every key into a string to be parsed back. Objects are refused on
## both ends, so a save can only ever hold plain data.

const SLOTS := 5
const PATH := "user://partida_%d.save"

## Bumped when the shape of a save changes, so an old file is turned away rather
## than half read into a game it no longer fits.
const VERSION := 4

## Set by the title screen just before it changes to the field - the slot to
## carry on from, or `NEW` for a new game - and read once by `main.gd` as it
## starts. A static rather than an argument because a scene change takes a
## path, not parameters, and this is the one thing that has to cross it.
const NEW := -1
static var resume := NEW


## Whether any slot holds a game this version can read: "Continuar" is only
## offered when there is something to continue.
static func exists() -> bool:
	for slot in SLOTS:
		if not read(slot).is_empty():
			return true
	return false


## Writes a game into a slot under a name, stamped with the time.
static func write(slot: int, data: Dictionary, title: String) -> bool:
	var file := FileAccess.open(PATH % slot, FileAccess.WRITE)
	if file == null:
		return false
	data["version"] = VERSION
	data["title"] = title
	data["saved"] = int(Time.get_unix_time_from_system())
	file.store_var(data, false)
	return true


## The game in a slot, or an empty dictionary when there is none or it is not
## one this version can read.
static func read(slot: int) -> Dictionary:
	if not FileAccess.file_exists(PATH % slot):
		return {}
	var file := FileAccess.open(PATH % slot, FileAccess.READ)
	if file == null:
		return {}
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version", 0) != VERSION:
		return {}
	return data


## Throws a saved game away, file and all.
static func erase(slot: int) -> void:
	if FileAccess.file_exists(PATH % slot):
		DirAccess.remove_absolute(PATH % slot)


## When a game was saved, as people write it here: day, month, year and the
## time, on this computer's clock (the file holds UTC).
static func when(data: Dictionary) -> String:
	var local: int = data["saved"] + Time.get_time_zone_from_system()["bias"] * 60
	var t := Time.get_datetime_dict_from_unix_time(local)
	return "%02d/%02d/%d %02d:%02d" % [t["day"], t["month"], t["year"], t["hour"], t["minute"]]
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
	if _light:
		_light.visible = lit()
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
`save_requested`, `main.gd` abre encima la lista de huecos para que elijas dónde, y
contesta con `say`, una línea debajo de los botones que dice si se ha guardado y en
qué hueco.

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

## Los huecos

Guardar y seguir son la misma lista: los cinco huecos, cada uno con su número, el
nombre de la partida, el día al que había llegado y la fecha en que se guardó, o
«(vacío)». Lo único que cambia es qué significa pulsar uno, así que es una sola
capa, `Slots`, con dos maneras de abrirse:

- **`open_to_load`**, desde «Continuar» en el menú. Un hueco vacío no se puede
  seguir, así que sale apagado, y el foco empieza en el primero que tiene algo.
- **`open_to_save`**, desde «Guardar partida». Encima de la lista hay una línea
  (`LineEdit`) con el nombre de esta partida para cambiarlo, y el foco empieza en
  el hueco de donde vino (`_own`): guardar otra vez donde siempre es un Intro.
  Pulsar otro hueco que ya tiene una partida no la pisa a la primera: el botón
  pregunta «¿Encima de ...? Otra vez» (`_armed`), porque ese hueco puede ser una
  partida de muchas tardes y un Intro despistado no debería costarla. Sin nombre,
  la partida se llama «Partida» y el número de su hueco.

Lo que se elige sale por la señal `chosen(slot, title)`. La capa no pausa nada:
en el menú no hay nada en marcha, y en el campo se abre encima del diálogo de
salir, que ya ha pausado el árbol (por eso también lleva `process_mode = 3`). Se
cierra sola con `Esc`, y como va después del diálogo en la escena, oye la tecla
antes que él y la consume: `Esc` vuelve al diálogo, no lo cierra también. Los
botones de los huecos se crean en `_ready`, uno por hueco, para que `SLOTS` sea el
único sitio donde está el cinco.

Al lado de cada hueco hay una papelera (`BIN`, `icon_bin.png`: una cesta de mimbre
con un hueso dentro, dibujada por `make_icons.py`), apagada si el hueco está vacío.
Tirar una partida pide las mismas dos pulsaciones que guardar encima, y por la
misma razón: la primera pregunta en la línea del propio hueco (`_doomed`), la
segunda llama a `SaveGame.erase`. Al cerrarse, la capa emite `closed`, porque el
menú tiene que saber si le has dejado sin nada que continuar.

Cargar cierra la lista, porque lo siguiente es otra escena. Guardar no: la lista
se queda abierta, emite `chosen` (que es cuando `main.gd` escribe el fichero),
vuelve a rotular los huecos para que el elegido lleve ya su fecha nueva, y
cambia la pregunta de arriba por «Partida guardada: » y el nombre, comprobando
antes que el hueco lo tiene de verdad. El foco pasa a **Volver**. Es una
pulsación más, pero no te deja dudando de si se ha guardado.

Crea `scripts/slots.gd`:

<!-- código: scripts/slots.gd -->
**`scripts/slots.gd`**

```gdscript
class_name Slots
extends CanvasLayer

## The saved games, one button each: where you choose which to carry on from on
## the title screen, and where to put this one from the pause dialog.
##
## One screen both ways, because it is one list - the same `SaveGame.SLOTS`
## with the same name and date on each - and only what pressing a button means
## changes. Saving adds a line for the game's name above the list, and asks
## again before putting this game over a different one: a slot holds a game you
## may have spent evenings on, and one stray Enter should not cost it.
##
## Like the other overlays it shows and hides itself and says what was picked
## by signal; what a slot holds is `SaveGame`'s, what a game is `main.gd`'s.
## It does not pause anything: on the title screen nothing runs, and in the
## field it opens over the quit dialog, which already has.

signal chosen(slot: int, title: String)
## Gone without choosing - and maybe with games thrown away, which the title
## screen has to know to stop offering "Continuar" when there is none left.
signal closed

const ASK_SAVE := "¿Dónde la guardas?"
const ASK_LOAD := "¿Qué partida sigues?"
const SAVED := "Partida guardada: %s"
const EMPTY := "(vacío)"
const AGAIN := "¿Encima de %s? Otra vez"
const THROW := "¿Tirar %s? Pulsa otra vez"

## The bin beside each slot: a wicker basket with a bone in it (`make_icons.py`).
const BIN := preload("res://assets/ui/icon_bin.png")

@onready var _question: Label = $Center/Panel/Box/Question
@onready var _name: LineEdit = $Center/Panel/Box/Name
@onready var _list: VBoxContainer = $Center/Panel/Box/List
@onready var _back: Button = $Center/Panel/Box/Back

var _saving := false
## The slot this game was loaded from or last saved to, which saving over needs
## no second press for, and the one a first press on another full slot armed.
var _own := SaveGame.NEW
var _armed := SaveGame.NEW
## The slot a first press on its bin armed, which a second press throws away:
## the same two presses saving over a game takes, for the same reason.
var _doomed := SaveGame.NEW
## Each slot's button and its bin, in slot order.
var _buttons: Array[Button] = []
var _bins: Array[Button] = []
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	for slot in SaveGame.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(220, 0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_slot_pressed.bind(slot))
		row.add_child(button)
		var bin := Button.new()
		bin.icon = BIN
		bin.tooltip_text = "Borrar"
		bin.pressed.connect(_on_bin_pressed.bind(slot))
		row.add_child(bin)
		_list.add_child(row)
		_buttons.append(button)
		_bins.append(bin)
	_back.pressed.connect(close)
	# Enter in the name goes on to the list rather than saving somewhere.
	_name.text_submitted.connect(func(_text: String) -> void: _buttons[_first()].grab_focus())


## Overlays are later siblings, so they hear Escape first: this one closes and
## keeps it from the dialog underneath, which stays open.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_to_save(title: String, own: int) -> void:
	_saving = true
	_own = own
	_name.text = title
	_open()


func open_to_load() -> void:
	_saving = false
	_own = SaveGame.NEW
	_open()


func close() -> void:
	visible = false
	if _was_focused and _was_focused.is_visible_in_tree():
		_was_focused.grab_focus()
	closed.emit()


func _open() -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	_name.visible = _saving
	_armed = SaveGame.NEW
	_doomed = SaveGame.NEW
	_label_slots()
	visible = true
	_buttons[_first()].grab_focus()


## Each slot's number, name, the day the game had got to and when it was saved,
## or that it is empty. An empty slot cannot be continued, so it is greyed out
## there; saving into one is the whole point of it.
func _label_slots() -> void:
	_question.text = ASK_SAVE if _saving else ASK_LOAD
	for slot in SaveGame.SLOTS:
		var button := _buttons[slot]
		var data := SaveGame.read(slot)
		# Nothing to throw away in an empty slot.
		_bins[slot].disabled = data.is_empty()
		if data.is_empty():
			button.text = "%d  %s" % [slot + 1, EMPTY]
		else:
			button.text = "%d  %s  -  Día %d  -  %s" % [slot + 1, data["title"],
				data["clock"][0], SaveGame.when(data)]
		button.disabled = data.is_empty() and not _saving


## Where the keyboard starts: this game's own slot when saving, else the first
## one there is something to press on.
func _first() -> int:
	if _saving and _own != SaveGame.NEW:
		return _own
	for slot in SaveGame.SLOTS:
		if not _buttons[slot].disabled:
			return slot
	return 0


func _on_slot_pressed(slot: int) -> void:
	var there := SaveGame.read(slot)
	if _saving and slot != _own and slot != _armed and not there.is_empty():
		_label_slots()
		_armed = slot
		_doomed = SaveGame.NEW
		_buttons[slot].text = "%d  %s" % [slot + 1, AGAIN % there["title"]]
		return
	var title := _name.text.strip_edges()
	if title.is_empty():
		title = "Partida %d" % (slot + 1)
	_own = slot
	if not _saving:
		close()
		chosen.emit(slot, title)
		return
	# Saving stays open and says so, with the slot's new date on its line: one
	# more press to leave, but no wondering whether it took.
	_armed = SaveGame.NEW
	_doomed = SaveGame.NEW
	chosen.emit(slot, title)
	_label_slots()
	if SaveGame.read(slot).get("title", "") == title:
		_question.text = SAVED % title
	_back.grab_focus()


## The bin: the first press asks, on the slot's own line; the second throws the
## game away. The slot you are playing from can go too - saving puts it back.
func _on_bin_pressed(slot: int) -> void:
	var there := SaveGame.read(slot)
	if there.is_empty():
		return
	if _doomed != slot:
		_label_slots()
		_doomed = slot
		_armed = SaveGame.NEW
		_buttons[slot].text = "%d  %s" % [slot + 1, THROW % there["title"]]
		return
	SaveGame.erase(slot)
	_doomed = SaveGame.NEW
	if _own == slot:
		_own = SaveGame.NEW
	_label_slots()
	_buttons[_first()].grab_focus()
```
<!-- /código -->

La escena `scenes/slots.tscn` es un `CanvasLayer` **`Slots`** (capa 11, una más
que el diálogo de salir, **Process → Mode** `Always`) con el mismo fondo oscuro y
panel centrado que el diálogo: una `Label` **`Question`**, el `LineEdit`
**`Name`** (24 letras como mucho, con dos `StyleBoxFlat` como los de los botones,
porque el tema del juego no le da estilo a los campos de texto), un
`VBoxContainer` **`List`** vacío y el botón **`Back`**, «Volver».

<!-- código: scenes/slots.tscn -->
**`scenes/slots.tscn`**

```ini
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/slots.gd" id="1_slots"]

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_name"]
content_margin_left = 6.0
content_margin_top = 4.0
content_margin_right = 6.0
content_margin_bottom = 4.0
bg_color = Color(0.18, 0.15, 0.11, 1)
border_width_left = 1
border_width_top = 1
border_width_right = 1
border_width_bottom = 1
border_color = Color(0.42, 0.35, 0.25, 1)

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_typing"]
content_margin_left = 6.0
content_margin_top = 4.0
content_margin_right = 6.0
content_margin_bottom = 4.0
draw_center = false
border_width_left = 2
border_width_top = 2
border_width_right = 2
border_width_bottom = 2
border_color = Color(1, 0.87, 0.55, 1)

[node name="Slots" type="CanvasLayer"]
layer = 11
process_mode = 3
script = ExtResource("1_slots")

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
theme_override_constants/separation = 8

[node name="Question" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
horizontal_alignment = 1

[node name="Name" type="LineEdit" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_colors/font_color = Color(0.93, 0.89, 0.8, 1)
theme_override_colors/font_placeholder_color = Color(0.55, 0.5, 0.42, 1)
theme_override_colors/caret_color = Color(1, 0.87, 0.55, 1)
theme_override_styles/normal = SubResource("StyleBoxFlat_name")
theme_override_styles/focus = SubResource("StyleBoxFlat_typing")
placeholder_text = "Nombre de la partida"
max_length = 24

[node name="List" type="VBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Back" type="Button" parent="Center/Panel/Box"]
theme_type_variation = &"CloseButton"
layout_mode = 2
text = "Volver"
```
<!-- /código -->

En `scenes/main.tscn`, instancia `quit_dialog.tscn` como hijo de `Main` justo
después de `HUD` y antes de `CraftMenu`, y en el inspector pon **Leaves To** en
`res://scenes/menu.tscn`; y justo después, `slots.tscn`. El orden importa: Godot
reparte `_unhandled_input` de abajo arriba, así que los huecos, el inventario, el
banco y el mapa, que van después, ven el `Esc` antes que el diálogo y pueden
consumirlo para cerrarse sin que se abra también el diálogo de salir.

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
[ext_resource type="PackedScene" path="res://scenes/slots.tscn" id="16_slots"]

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

[node name="Slots" parent="." instance=ExtResource("16_slots")]

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Las instrucciones

La pantalla de instrucciones es la lista de teclas, para consultarla desde el menú.
No es donde se aprenden (eso lo hacen los pensamientos, en el momento en que una
tecla sirve para algo); es la referencia a la que se vuelve. `E` es casi todo el
juego, y sin embargo tiene una sola línea: tala, recoge, habla, construye, siembra,
pesca o duerme según dónde estés y qué lleves, y el botón de acción ya dice en
cada momento qué hará. Repetir aquí todos los casos sería una segunda copia de ese
botón, que solo podría quedarse atrás. No hay tecla de construir, ni de sembrar, ni
de dormir: la misma tecla hace lo que tiene sentido donde estás.
La tabla `KEYS` son datos: añadir una tecla es una línea y nada más. Las
etiquetas se crean en `_ready`, dos por fila, dentro de un `GridContainer` de dos
columnas.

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
## you come back to. `E` is one line: what it does depends on where you are and
## what you hold, and the action button always says it, so listing every case
## here was a second copy of that button that could only fall out of step.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["E", "Actuar: lo que diga el botón de acción, abajo a la derecha"],
	["0 - 7", "Coger de la barra: manos vacías, una herramienta o el grano"],
	["M", "Mirar el mapa del mundo y dónde estás"],
	["I", "Abrir el inventario: personaje, mochila y semillas"],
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
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_back.png" id="2_back"]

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
theme_type_variation = &"CloseButton"
custom_minimum_size = Vector2(72, 0)
layout_mode = 2
size_flags_horizontal = 4
text = "Volver"
icon = ExtResource("2_back")
```
<!-- /código -->

## El menú

El menú ofrece jugar, seguir, leer las instrucciones o salir. «Continuar» sólo
aparece si hay alguna partida guardada, y entonces es el botón con el foco, porque
volver es lo más común; «Jugar» pasa a llamarse «Nueva partida» para decir lo que
hace a su lado. Empezar una partida nueva no borra ninguna: sólo se borra una
guardando encima o con la papelera. «Continuar» abre los huecos, y al elegir uno el
menú lo apunta en `SaveGame.resume` y va al campo. Si al cerrarlos (`closed`) ya no
queda ninguna partida, esconde «Continuar», devuelve a «Jugar» su nombre y le da
el foco.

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

## Title screen: play, carry on, read what the keys do, or leave.
##
## "Continuar" is only there when there is a saved game to continue, and then it
## is the button with the keyboard on it - coming back is the common case - while
## "Jugar" becomes "Nueva partida" to say what it does next to it. Starting a new
## game does not throw the old ones away; only saving over one does. It opens the
## list of saved games (`Slots`), and the game starts on the one picked.
##
## The overlays are the same pattern as the quit dialog and reuse it: a
## self-contained scene that knows how to show and hide itself, so the menu only
## has to say which button opens which.

const GAME := "res://scenes/main.tscn"

@onready var _continue: Button = $Center/Box/Card/Inner/Continue
@onready var _play: Button = $Center/Box/Card/Inner/Play
@onready var _help: Button = $Center/Box/Card/Inner/Help
@onready var _quit: Button = $Center/Box/Card/Inner/Quit
@onready var _instructions: CanvasLayer = $Instructions
@onready var _quit_dialog: CanvasLayer = $QuitDialog
@onready var _slots: Slots = $Slots
@onready var _jukebox: Jukebox = $Jukebox


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_continue.pressed.connect(_slots.open_to_load)
	_slots.chosen.connect(_on_slot_chosen)
	var play_text := _play.text
	# Every game thrown away from the list: nothing left to continue.
	_slots.closed.connect(func() -> void:
		if not SaveGame.exists() and _continue.visible:
			_continue.visible = false
			_play.text = play_text
			_play.grab_focus())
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


func _on_slot_chosen(slot: int, _title: String) -> void:
	SaveGame.resume = slot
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
- Un `CenterContainer` **`Center`** con un `VBoxContainer` **`Box`**: un
  `TextureRect` **`Emblem`** con `assets/ui/emblem.png` y un `PanelContainer` **`Card`** con un
  `VBoxContainer` **`Inner`** que tiene el título y los cuatro botones,
  **`Play`**, **`Continue`**, **`Help`** y **`Quit`**, cada uno con su **Icon**
  (`assets/ui/icon_menu_play.png`, `_continue`, `_help` y `_quit`: dos
  pedernales echando chispa, el bastón y el hatillo, la tablilla y la cueva).
- Las instancias de `quit_dialog.tscn` (sin **Leaves To**: desde el menú, «sí»
  cierra el juego) e `instructions.tscn`, un `Node` **`Jukebox`** con
  `jukebox.gd` y, el último, `slots.tscn`.

<!-- código: scenes/menu.tscn -->
**`scenes/menu.tscn`**

```ini
[gd_scene load_steps=12 format=3]

[ext_resource type="Script" path="res://scripts/menu.gd" id="1_menu"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="2_quit"]
[ext_resource type="Texture2D" path="res://assets/ui/menu_bg.png" id="3_bg"]
[ext_resource type="Texture2D" path="res://assets/ui/emblem.png" id="4_emblem"]
[ext_resource type="PackedScene" path="res://scenes/instructions.tscn" id="5_help"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="6_jukebox"]
[ext_resource type="PackedScene" path="res://scenes/slots.tscn" id="7_slots"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_play.png" id="8_play"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_continue.png" id="9_continue"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_help.png" id="10_help"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_quit.png" id="11_quit"]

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
icon = ExtResource("8_play")

[node name="Continue" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Continuar"
icon = ExtResource("9_continue")

[node name="Help" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Instrucciones"
icon = ExtResource("10_help")

[node name="Quit" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Salir"
icon = ExtResource("11_quit")

[node name="QuitDialog" parent="." instance=ExtResource("2_quit")]

[node name="Instructions" parent="." instance=ExtResource("5_help")]

[node name="Slots" parent="." instance=ExtResource("7_slots")]

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("6_jukebox")
```
<!-- /código -->

## Botones en pantalla

Quien juega con el ratón necesita botones: «Inventario» (I), «Mapa» (M) y, el
último, el que se pulsa todo el rato, «Actuar» (E), en columna abajo a la derecha,
bajo la mano derecha. Abajo a la izquierda ya está el mapa de la esquina. No hay
botón de sembrar, ni de construir, ni de dormir, porque no hay tecla: las tres
cosas son «Actuar».

Todo `KeyPad` es una sola idea: **un botón pulsa la tecla**. No llama a `main.gd`
ni emite una señal que haya que conectar. Crea un `InputEventAction` y lo mete en la
tubería de entrada de Godot con `Input.parse_input_event`, así que
`_unhandled_input` lo ve exactamente igual que el teclado. Todas las reglas sobre
qué hace una tecla (que `E` lanza la caña si la llevas, que en la orilla tiende un
puente, que junto al fuego te acuesta, que el inventario se cierra solo porque
está en pausa) siguen funcionando sin saber que existen botones, y no hay un segundo camino que mantener a la par.
`Input.action_press()` parece lo mismo pero no lo es: cambia el estado que se
consulta con `Input.get_axis`, pero no despacha ningún evento, y nada de lo que
escucha en `_unhandled_input` se enteraría.

`_tap` pulsa y, un fotograma después, suelta. Las dos mitades hacen falta: sin
soltar, la acción se quedaría pulsada para siempre.

`KeyPad` existe desde la lección 18, con su tabla `PADS` y `keyed`, que escribe la
tecla en lo que dice. Ahora se le añade lo que hace botones de esa tabla: cada
fila tiene la palabra, la tecla y un icono de 24 píxeles (`icon_act.png`, `icon_workshop.png`, `icon_map.png`). Nunca
cogen el foco (`FOCUS_NONE`): un botón con foco se tragaría la misma tecla que representa, y
después de pulsar «Actuar» una vez con el ratón cada `E` sería «activar el botón»
en vez de «golpear».

`rect_of` dice dónde está en pantalla el botón de una tecla, para el foco de más
abajo.

Completa `scripts/key_pad.gd`:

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
		{"label": "Inventario", "key": "I", "action": &"craft",
			"icon": preload("res://assets/ui/icon_workshop.png")},
		{"label": "Mapa", "key": "M", "action": &"map",
			"icon": preload("res://assets/ui/icon_map.png")},
		{"label": "Actuar", "key": "E", "action": &"gather",
			"icon": preload("res://assets/ui/icon_act.png")},
	],
}

## How big a button of each kind is. Both are 30 tall, because both carry a 24
## pixel icon: the picture is what you aim at with a mouse and the word is what
## tells you which one it is. Wide enough for the longest word the action key
## says ("Hablar con Tarsa"), and never wider: a button that grew with its word
## pushed the whole column about every time something came within reach.
const WIDE := {&"do": 152.0}
const TALL := {&"do": 30.0}

## Which of the two runs down the screen instead of across it.
##
## Once the buttons carried pictures they got wide enough that a row of them
## across the bottom left reached into the quick bar, which is centred there.
## Stacking them is not a workaround for that - it is the better shape anyway: the
## one you press all day stays under your right hand, and the ones you open things
## with are a column you scan rather than a row you read.
const DOWN := &"do"

## Which group this row holds. Set it in the scene.
@export var pad := &"do"

## Action -> its button and its row, for `say` to find.
var _buttons := {}
var _keys := {}


func _ready() -> void:
	vertical = pad == DOWN
	add_theme_constant_override("separation", 4)
	for key in PADS[pad]:
		_buttons[key["action"]] = _build(key)
		_keys[key["action"]] = key
		add_child(_buttons[key["action"]])


## Puts a word on a key's button, and a picture: what pressing it would do right
## now, or the row's own `label` and icon, faded, when it would do nothing.
## `main.gd` says which - the button only shows it, so it cannot promise what the
## key will not do.
func say(action: StringName, word: String, sign: Texture2D = null) -> void:
	var button: Button = _buttons.get(action)
	if not button:
		return
	var key: Dictionary = _keys[action]
	button.text = "%s  %s" % [word if word != "" else key["label"], key["key"]]
	button.icon = sign if sign else key["icon"]
	button.modulate.a = 1.0 if word != "" else 0.55


## Where a key's button is, in the HUD's coordinates, for a spotlight to leave
## it lit; empty if this row has no such key.
func rect_of(action: StringName) -> Rect2:
	var button: Button = _buttons.get(action)
	return button.get_global_rect() if button else Rect2()


## A line with its keys written in: `{gather}` becomes "(E)", `{map}` "(M)",
## read off `PADS` so a line that tells you which key to press can never name a
## different one from the button that presses it.
static func keyed(text: String) -> String:
	for group: StringName in PADS:
		for key: Dictionary in PADS[group]:
			text = text.replace("{%s}" % key["action"], "(%s)" % key["key"])
	return text


func _build(key: Dictionary) -> Button:
	var button := Button.new()
	button.text = "%s  %s" % [key["label"], key["key"]]
	button.icon = key["icon"]
	# Never scaled: the icons were imported at 24 and the button is built around
	# them, which is the same deal the quick-bar slots get.
	button.expand_icon = false
	button.custom_minimum_size = Vector2(WIDE[pad], TALL[pad])
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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

En `scenes/hud.tscn` añade un `PanelContainer` **`Do`** como hijo de `HUD`, antes
de `Mini`, anclado abajo a la derecha (preset *Bottom Right*) con un margen de 4
píxeles, y dentro un `BoxContainer` **`Keys`** con `key_pad.gd` y **Pad** `do`.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=15 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)

[sub_resource type="AtlasTexture" id="AtlasTexture_store"]
atlas = ExtResource("13_glyphs")
region = Rect2(560, 0, 28, 30)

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

[node name="Bag" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
layout_mode = 2
texture = SubResource("AtlasTexture_bag")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Meat"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Store" type="HBoxContainer" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Store"]
layout_mode = 2
texture = SubResource("AtlasTexture_store")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Fish"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Meat"]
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

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
script = ExtResource("7_row")
holds = 1

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")
holds = 2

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

[node name="Mini" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Map" type="Control" parent="Mini"]
layout_mode = 2
mouse_filter = 2
script = ExtResource("14_mini")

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

## El botón dice lo que hará

«Actuar» es una palabra que no dice nada: la tecla tala, recoge, habla, siembra,
duerme o tiende un puente según dónde estés. Así que el botón dice cuál. `say`, en
`KeyPad`, le cambia la palabra a un botón y la deja en «Talar E», «Hablar E»,
«Dormir E»; sin palabra vuelve a la suya y se apaga un poco, porque ahora mismo
la tecla no haría nada.

Y el dibujo también cambia: `say` recibe una imagen, y sin ella vuelve al icono
de la fila. En `scripts/hud.gd`, `show_action` se lo pasa al botón de `gather`,
sólo cuando la palabra cambia (`_action`), porque se le pregunta en cada
fotograma. La imagen sale de `SIGNS`, que da a cada palabra uno de los
pictogramas de la lección 12 (el hacha para talar, la mano para hablar, la luna
para dormir, la caña para pescar...), recortado de `glyphs.png` con un
`AtlasTexture`: el botón y los bocadillos hablan el mismo idioma.

<!-- código: scripts/hud.gd _do _action SIGNS show_action -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _fade: ColorRect = $Fade
@onready var _do: KeyPad = $Do/Keys


var _short_tween: Tween
var _action := "-"
```

**`scripts/hud.gd`** (cambios)

```gdscript
## The picture on the action button for each word the key can say
## (`main.gd`'s `_intent`): the pictograms people talk in, so the button and the
## balloons are one language and a glance says which job the key is on. A word
## missing here keeps the button's own hand.
const SIGNS := {
	"Talar": &"axe", "Picar": &"pick", "Recoger": &"bag", "Recolectar": &"herb",
	"Arrancar": &"wood", "Hablar": &"hello", "Cazar": &"spear", "Entregar": &"arrow",
	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist",
}


func _ready() -> void:
	...


func show_day(day: int) -> void:
	...


## What the action key would do now, on its button, or nothing: the word and
## its picture.
func show_action(word: String) -> void:
	if _spot_key == &"gather" and _spot_word != "" and word != _spot_word:
		_unspot()
	if word == _action:
		return
	_action = word
	var sign: Texture2D = null
	if SIGNS.has(word):
		var glyph := AtlasTexture.new()
		glyph.atlas = Bubble.SIGNS
		glyph.region = Rect2(Vector2(Bubble.GLYPHS.find(SIGNS[word]) * Bubble.GLYPH.x, 0.0),
			Bubble.GLYPH)
		sign = glyph
	_do.say(&"gather", word, sign)
```
<!-- /código -->

Y en `main.gd`, `_name_action` es lo que se le pregunta: la misma `_intent` que
usa la tecla desde la lección 9, de la que sólo se lee la palabra. Ésa era la
razón de separar la pregunta de lo que se hace: el botón no adivina lo que hará
la tecla, lee la misma respuesta. Mientras está ocupado (construyendo, dando o
recibiendo algo, durmiendo o andando solo), el botón no ofrece nada. `_process`
lo llama en cada fotograma, dentro y fuera de casa.

<!-- código: scripts/main.gd _process _name_action -->
**`scripts/main.gd`** (cambios)

```gdscript
func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = not _storable().is_empty()
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		_name_action()
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_name_action()
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
			beside = fire
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _frame_camera(room: Rect2) -> void:
	...


## Says on the action button what the key would do: the word `_intent` gives,
## or none while the game is doing something for you and the key is not yours.
func _name_action() -> void:
	var busy := _building or _handing or _resting or _player.walking_to()
	var intent := [] if busy else _intent()
	_hud.show_action(intent[0] if not intent.is_empty() else "")
```
<!-- /código -->

## El foco

Un botón que cambia de palabra no sirve de nada si nadie lo mira. Así que la
primera vez que una tecla merece saberse, se señala: todo se oscurece menos el
cavernícola, lo que está diciendo y el botón de esa tecla, cuyo marco late. Es
`spotlight` en `scripts/hud.gd`. La oscuridad es un `ColorRect` a pantalla
completa con un shader (`SPOT_SHADER`) que deja sin oscurecer hasta tres
rectángulos: el botón (`_key_rect`, con `KeyPad.rect_of`), el bocadillo de quien
habla y, si se le da, un sitio del mundo (`place`, un `Callable` que devuelve un
rectángulo en pantalla, porque lo señalado puede moverse con la cámara). Los
construye `_build_spot`, por encima de todo menos del fundido; `_draw_ring`
dibuja el marco que respira (`PULSE`, `GLOW`).

El foco se va solo: cuando pulsas la tecla (`_input`, sin consumirla, para que la
tecla siga haciendo lo suyo), cuando el botón de actuar pasa a decir otra cosa
que la palabra señalada, o tras `SPOT_FOR` segundos sin hacerle caso. Sea como sea,
`_unspot` lo funde y emite `spot_ended`, para que una explicación en varios pasos
pueda dar el siguiente; `unspot` lo quita desde fuera.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## The spotlight on a key's button, the first time it is worth knowing
## (`Thought.HINTS`' `key`): everything else goes this dark but him and what he
## is saying, the button's frame pulses `GLOW` every `PULSE` seconds, and it all
## goes the moment the key is pressed, the action button says something else, or
## after `SPOT_FOR` seconds of being ignored.
const SPOT_DARK := 0.72
const SPOT_IN := 0.35
const SPOT_FOR := 10.0
const SPOT_MARGIN := 6.0
const PULSE := 0.8
const GLOW := Color(1.00, 0.86, 0.45)
const SPOT_SHADER := """
shader_type canvas_item;
uniform vec2 size;
uniform vec4 key;
uniform vec4 speaker;
uniform vec4 place;
uniform float dark;
// How far outside a rounded rectangle a point is, in pixels.
float outside(vec2 p, vec4 box, float round) {
	vec2 half_size = box.zw * 0.5 - round;
	vec2 d = abs(p - box.xy - box.zw * 0.5) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - round;
}
void fragment() {
	vec2 p = UV * size;
	float lit = max(1.0 - smoothstep(0.0, 6.0, outside(p, key, 4.0)),
		1.0 - smoothstep(0.0, 24.0, outside(p, speaker, 16.0)));
	lit = max(lit, 1.0 - smoothstep(0.0, 24.0, outside(p, place, 16.0)));
	COLOR = vec4(0.0, 0.0, 0.0, dark * (1.0 - lit));
}
"""

@onready var _bag := {
	...


var _action := "-"
## The spotlight: the dark, the frame round the key, which key (`&""` when
## there is none) and, for the action key, which word, whose balloon it leaves
## lit, and how dark it is now.
var _spot: ColorRect
var _ring: Control
var _spot_key := &""
var _spot_word := ""
var _spot_on: Speech = null
var _spot_level := 0.0
var _spot_tween: Tween
var _spot_since := 0.0
var _spot_place := Callable()

## The spotlight has gone, however it went: for a lesson in several steps to
## take the next.
signal spot_ended
var _mission: VBoxContainer


func _ready() -> void:
	_build_spot()
	_mission = VBoxContainer.new()
	_mission.add_theme_constant_override("separation", 2)
	_mission.hide()
	_box.add_child(_mission)
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: tool_picked.emit(Bag.GRAIN))


func show_mission(mission: Dictionary) -> void:
	...


## Lights up `key`'s button - the action key's only while it says `word` - and
## `voice`'s balloon with whoever is under it, and darkens the rest; see
## `SPOT_DARK`.
##
## `word` empty is the action key whatever it says, for a lesson about what to
## walk up to; `place`, if given, answers a rect on screen to light as well -
## something in the world being pointed out, not the one talking about it.
func spotlight(key: StringName, word: String, voice: Speech, place := Callable()) -> void:
	if key == &"gather" and word != "" and _action != word:
		return
	_spot_key = key
	_spot_word = word
	_spot_on = voice
	_spot_place = place
	_spot_since = 0.0
	_spot.show()
	_ring.show()
	_fade_spot(1.0)


## Ends the spotlight from outside: whatever it lit has gone.
func unspot() -> void:
	if _spot_key != &"":
		_unspot()


func _unspot() -> void:
	_spot_key = &""
	# Deferred: whoever is waiting may light the next thing at once, and the
	# fade out started below must not swallow it.
	spot_ended.emit.call_deferred()
	_fade_spot(0.0).tween_callback(func() -> void:
		if _spot_key == &"":
			_spot.hide()
			_ring.hide())


## Where the lit key's button is.
func _key_rect() -> Rect2:
	return _do.rect_of(_spot_key)


func _fade_spot(level: float) -> Tween:
	if _spot_tween:
		_spot_tween.kill()
	_spot_tween = create_tween()
	_spot_tween.tween_property(self, "_spot_level", level, SPOT_IN)
	return _spot_tween


## The dark and the frame, made here rather than in the scene because they are
## one shader and one `_draw` that nothing else touches. Over everything but
## the blink, which has to cover them too.
func _build_spot() -> void:
	_spot = ColorRect.new()
	_spot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SPOT_SHADER
	_spot.material = ShaderMaterial.new()
	_spot.material.shader = shader
	_spot.hide()
	add_child(_spot)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_ring.hide()
	add_child(_ring)
	move_child(_fade, -1)


func _process(delta: float) -> void:
	if not _spot.visible:
		return
	if _spot_key != &"":
		_spot_since += delta
		if _spot_since > SPOT_FOR:
			_unspot()
	var key := _key_rect().grow(SPOT_MARGIN)
	var speaker := Rect2()
	if is_instance_valid(_spot_on):
		speaker = _spot_on.on_screen().grow(SPOT_MARGIN)
	var size := _spot.get_rect().size
	_spot.material.set_shader_parameter("size", size)
	_spot.material.set_shader_parameter("key",
		Vector4(key.position.x, key.position.y, key.size.x, key.size.y))
	_spot.material.set_shader_parameter("speaker",
		Vector4(speaker.position.x, speaker.position.y, speaker.size.x, speaker.size.y))
	var place := Rect2()
	if _spot_place.is_valid():
		place = (_spot_place.call() as Rect2).grow(SPOT_MARGIN)
	_spot.material.set_shader_parameter("place",
		Vector4(place.position.x, place.position.y, place.size.x, place.size.y))
	_spot.material.set_shader_parameter("dark", SPOT_DARK * _spot_level)
	_ring.queue_redraw()


## A frame round the action button, breathing, on top of the dark.
func _draw_ring() -> void:
	var box := _key_rect().grow(3.0)
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / PULSE)
	var colour := GLOW
	colour.a = _spot_level * (0.45 + 0.55 * breath)
	_ring.draw_rect(box, colour, false, 2.0)
	_ring.draw_rect(box.grow(2.0 + roundf(breath * 2.0)),
		Color(GLOW, colour.a * 0.4), false, 1.0)


## Pressing the key ends it, at once, whatever the key was going to do: what it
## was about has been understood, and a key that opens a screen over this one
## pauses the fade. Not handled, so the key still does it.
func _input(event: InputEvent) -> void:
	if _spot_key != &"" and event.is_action_pressed(_spot_key):
		_unspot()
		_spot_tween.kill()
		_spot_level = 0.0
		_spot.hide()
		_ring.hide()
```
<!-- /código -->

Para dejar el bocadillo sin oscurecer, `Speech` tiene que saber dónde lo dibujó:
`_draw` guarda la caja en `_box`, y `on_screen` la devuelve en coordenadas de
pantalla junto con quien habla.

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`** (cambios)

```gdscript
var _run := 0
## Where the balloon was last drawn, in its own coordinates; see `on_screen`.
var _box := Rect2()


func busy() -> bool:
	...


## The balloon and whoever is under it, in the screen's coordinates: what a
## spotlight has to leave lit (`Hud.spotlight`) for what is said to be read.
func on_screen() -> Rect2:
	var speaker := Rect2(-20.0, -above, 40.0, above + 8.0)
	if not _signs.is_empty():
		speaker = speaker.merge(_box)
	return get_global_transform_with_canvas() * speaker


func _draw() -> void:
	if _signs.is_empty():
		return
	var glyph := Bubble.GLYPH
	var pictures := _signs.filter(func(item: Variant) -> bool: return not item is String)
	var row := Vector2(-Bubble.GLYPH_GAP, glyph.y if not pictures.is_empty() else 0.0)
	for item: Variant in pictures:
		row.x += _width(item) + Bubble.GLYPH_GAP
	row.x = maxf(row.x, 0.0)
	var words := _words(_signs)
	var text := Vector2.ZERO
	for line in words:
		text.x = maxf(text.x, ceilf(_text_width(line)))
	text.y = words.size() * LINE
	var inner := Vector2(maxf(row.x, text.x), text.y + row.y
		+ (UNDER if text.y > 0.0 and row.y > 0.0 else 0.0))
	var box := Rect2(Vector2(-roundf(inner.x * 0.5) - PAD.x,
		-above - TAIL - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	_box = box.grow(1.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	var top := box.position.y + PAD.y
	for line in words:
		var x := roundf(-_text_width(line) * 0.5)
		draw_string(FONT, Vector2(x, top + FONT.get_ascent(FONT_SIZE)), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)
		top += LINE
	if text.y > 0.0:
		top += UNDER
	var at := Vector2(-roundf(row.x * 0.5), top)
	for item: Variant in pictures:
		if item is int:
			_paint(_count(item), at)
		elif item is Texture2D:
			draw_texture(item, at + ((glyph - (item as Texture2D).get_size()) * 0.5).round())
		else:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(Bubble.GLYPHS.find(item) * glyph.x, 0.0), glyph))
		at.x += _width(item) + Bubble.GLYPH_GAP
```
<!-- /código -->

Qué teclas se señalan lo dice la tabla de pensamientos: en `scripts/thought.gd`,
una fila puede llevar `key` (la acción a señalar) y `word` (la palabra que debe
decir el botón de actuar para que el foco siga). `use_voice` recibe, además de la
voz, a quién pedirle el foco (`_spot`), y `_say` lo pide al decir la fila.
En `_ready`, `main.gd` se lo da como una función que llama a `_hud.spotlight`
con el bocadillo de `_says` (lo verás en su bloque, más abajo).

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"casa": {"says": "Necesito materiales para hacerme una casa.",
		"draws": [&"wood", &"plus", &"stone", &"arrow", &"house"]},
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"], "key": &"gather", "word": "Golpear"},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"], "key": &"gather", "word": "Golpear"},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"], "key": &"gather", "word": "Entregar"},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},
	&"casa_hecha": {"says": "Esto ya sí que es una casa. Ahora podré descansar dentro.",
		"draws": [&"house"]},
	&"dentro": {"says": "Aquí dentro estoy a cubierto. Si enciendo el hogar {gather}, podré descansar.",
		"draws": [&"fire", &"plus", &"house", &"arrow", &"sleep"]},
	&"hogar": {"says": "Con un poco de madera enciendo el fuego {gather}.",
		"draws": [&"wood", &"arrow", &"fire"], "key": &"gather", "word": "Encender"},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
}


var _voice: Speech = null
var _spot := Callable()


func use_voice(voice: Speech, spot: Callable) -> void:
	_voice = voice
	_spot = spot


## Says a line out loud, over his head, and lights its key if it has one. No
## beat, and no chime: he is talking, not stopping to think, and a chime at
## every line said was more nag than notice.
func _say(row: Dictionary) -> void:
	_voice.say([[KeyPad.keyed(row["says"])] + row["draws"]])
	if row.has("key") and _spot.is_valid():
		_spot.call(row["key"], row.get("word", ""))
```
<!-- /código -->

Y la visita del maestro a su taller, de la lección 20, señala también: el
almacén es un sitio del mundo, y `Interior.store_rect` dice dónde está su montón.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
func store_spot() -> Vector2:
	...


## The store's heap, in the world, for a spotlight to light.
func store_rect() -> Rect2:
	var store: Rect2 = ROOMS[kind]["store"]
	return Rect2(position + store.position, store.size)
```
<!-- /código -->

## Guardar y cargar en main.gd

`main.gd` recuerda cómo se llama la partida (`_title`) y en qué hueco vive
(`_slot`), para ofrecer los dos al guardar otra vez. En `_ready` conecta el botón de
guardar del diálogo a la lista de huecos, y la lista a `_save`, y decide cómo
empieza: si viene de «Continuar», carga la partida de ese hueco; si no, despierta
junto a la hoguera con la escena de apertura, como hasta ahora. Recuerda que el bloque trae `_ready`
entero, para sustituirlo.

<!-- código: scripts/main.gd _quit _slots _title _slot _ready -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _sound: Sound = $Sound
@onready var _quit: CanvasLayer = $QuitDialog
@onready var _slots: Slots = $Slots
## The name this game is saved under and the slot it was loaded from or last
## saved to, so saving again offers both back: empty and `SaveGame.NEW` for a
## game that has never been saved.
var _title := ""
var _slot := SaveGame.NEW


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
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
	_says = Speech.new()
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says))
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
	_village.kind_at = _prop_kind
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
	_streamer.moved = func() -> Dictionary: return _fished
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
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_slots.chosen.connect(_save)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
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
herramientas, semillas y el inventario.

Quedan los dos sitios donde `main.gd` usa el foco. `_show_round` ilumina la
tecla de actuar mientras el maestro habla de su banco y espera a `spot_ended`
antes de seguir; luego la ilumina otra vez junto con el montón del almacén
(`store_rect`, pasado a pantalla con la transformación del lienzo). Y `_go_out`
llama a `unspot`: lo que señalaba se ha quedado dentro.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
	_hud.show_minimap(true)
	_hud.unspot()
	_village.dismiss()
	_ground.visible = true
	_ground.process_mode = Node.PROCESS_MODE_INHERIT
	_player.position = _inside_of.position + House.OUTSIDE
	_room = null
	_inside_of = null
	_player.face(Vector2.DOWN)
	_limit_camera()
	_player.get_node("Camera2D").reset_smoothing()
	_crossing = false


## The first time in a teacher's finished building, they show you round it:
## first themselves - what talking to them at their bench is for - and then
## the store, each lit with its key while the rest goes dark. Every step checks
## he is still in the room, because he can walk out halfway through.
func _show_round(building: House, who: int) -> void:
	if not _thought.first(StringName("dentro_%d" % building.kind)):
		return
	var row: Dictionary = Folk.KINDS[who]
	await get_tree().create_timer(ROUND_LEAD).timeout
	var host := _village.host
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	host.look_at_cell(_player_cell())
	host.say([[KeyPad.keyed(row["bench"]), Toolkit.KINDS[row["teaches"]]["sign"]]])
	_hud.spotlight(&"gather", "", host.voice())
	await _hud.spot_ended
	# Talking opens the bench, which pauses everything: the store waits for it
	# to close, and for what they were saying to end.
	while get_tree().paused or (is_instance_valid(host) and host.voice().busy()):
		await get_tree().process_frame
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var signs := (building.row()["stores"] as Array).map(func(keeps: StringName) -> Variant:
		return &"bag" if keeps == Bag.SEEDS else Handover.ICONS[keeps])
	host.say([[KeyPad.keyed(row["heap"])] + signs + [&"arrow", &"store"]])
	var room := _room
	_hud.spotlight(&"gather", "", host.voice(), func() -> Rect2:
		return get_viewport().get_canvas_transform() * room.store_rect())
	await _hud.spot_ended


func _on_gathered(resource: StringName, amount: int) -> void:
	...


# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------

## Writes the game into the slot picked, under the name given, and says
## whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save(slot: int, title: String) -> void:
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
	if not SaveGame.write(slot, data, title):
		_quit.say("No se ha podido guardar.")
		return
	_slot = slot
	_title = title
	_quit.say("Guardada en el hueco %d." % (slot + 1))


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
	_title = data["title"]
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
	# A game saved with the house up from before the old man came for the house
	# rather than the first night in it.
	if _house.finished():
		_send_for_neighbours()
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_hud.map_seen(_seen_map)
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)

	for resource in _bag.carried:
		_show_stock(resource)
	_show_stores()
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

En el campo, abajo están los botones. El de la derecha cambia según lo que
tengas delante, la palabra y el dibujo: «Talar E» con un hacha junto a un árbol, «Recolectar E» junto a un arbusto,
«Hablar E» delante de alguien, «Dormir E» junto al fuego, y apagado donde la tecla
no haría nada. Púlsalo con el ratón junto a un arbusto y recoge igual que con
**E**; después, **E** sigue funcionando. En una partida nueva, la primera vez que
piensa en golpear un árbol, la pantalla se oscurece menos él, su bocadillo y el
botón de actuar, que late; pulsa **E** y el foco se va. Pulsa
**Esc**: el juego se para y pregunta si quieres volver al menú. Pulsa **Guardar
partida**: aparecen los cinco huecos, vacíos. Escribe un nombre, pulsa el
primero: la lista se queda abierta, arriba pone «Partida guardada: » y su nombre, y
el hueco ya lleva la fecha. Pulsa **Volver** (el foco ya está en él) y debajo de los
botones del diálogo pondrá «Guardada en el hueco 1.». Guarda otra vez
en el tercero y luego intenta guardar en el primero: te preguntará si quieres
guardar encima. Pulsa la papelera del tercero dos veces: queda vacío. Vuelve al
menú: ahora aparece **Continuar**, con el foco. Púlsalo,
verás tus partidas con su nombre, su día y la fecha en que las guardaste, elige una
y estarás donde la dejaste, con lo que llevabas, tus surcos, tus cultivos, tus
hogueras y tus puentes.

Desde el menú, **Salir** o **Esc** preguntan «¿Quieres salir?», y «Sí» cierra el
juego.

## Lo que queda

El juego ya se puede jugar de principio a fin, guardar y retomar. Queda una
lección: la cosecha, que hasta ahora sólo daba semillas, va a servir para comer.
