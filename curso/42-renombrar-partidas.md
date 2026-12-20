# 42. Renombrar partidas

El nombre de una partida se escribía al guardarla y ya no se podía cambiar.
En esta lección, cada partida de la lista de `Slots` tiene un botón
**Nombre** entre la partida y la papelera. Al pulsarlo, la línea se convierte
en un cuadro con el nombre seleccionado: escribes, pulsas **Enter** y queda
guardado. **Esc** deja el nombre como estaba.

## Cambiar solo el nombre

`SaveGame.rename` lee la partida, le cambia el `title` y la vuelve a escribir.
No pasa por `write`, porque `write` sella la hora de guardado, y esa hora es la
de cuando se jugó, no la de cuando le pusiste nombre.

<!-- código: scripts/save_game.gd -->
**`scripts/save_game.gd`** (cambios)

```gdscript
static func read(slot: int) -> Dictionary:
	...


## Gives a saved game a new name, and nothing else: it keeps the time it was
## saved at, which is when the game was played, not when it was named.
static func rename(slot: int, title: String) -> bool:
	var data := read(slot)
	if data.is_empty():
		return false
	data["title"] = title
	var file := FileAccess.open(PATH % slot, FileAccess.WRITE)
	if file == null:
		return false
	file.store_var(data, false)
	return true
```
<!-- /código -->

## El cuadro en la fila

`Slots` tiene un único `LineEdit` para renombrar, `_editor`, copia del cuadro
de nombre de la escena (`_name.duplicate()`), así que se ve igual. Al
renombrar, ocupa el sitio del botón de esa partida en su fila, y al acabar se
saca de la fila.

Un detalle: cuando un `LineEdit` tiene el foco, el Esc se lo queda él y nunca
llega a `_unhandled_input`. Por eso el Esc del cuadro se escucha en su propio
`gui_input`. Lo marca con `accept_event` para que tampoco cierre la lista.

El cuadro solo está en el árbol mientras escribes. El resto del tiempo nadie
lo libera por ti, así que `_exit_tree` lo libera a mano: sin eso, Godot avisa
al salir de que se han perdido objetos (*leaked*).

Y la señal se llama `retitled`, no `renamed`: todo `Node` tiene ya una señal
`renamed`, la de cambiar el nombre del nodo, y Godot no deja repetirla.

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
## A game got a new name here, for the one being played to keep it.
signal retitled(slot: int, title: String)

const ASK_SAVE := "¿Dónde la guardas?"
const ASK_LOAD := "¿Qué partida sigues?"
const SAVED := "Partida guardada: %s"
const EMPTY := "(vacío)"
const AGAIN := "¿Encima de %s? Otra vez"
const THROW := "¿Tirar %s? Pulsa otra vez"
const RENAME := "Nombre"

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
var _renames: Array[Button] = []
## The slot whose name is being typed over, in `_editor`, which stands in its
## row in place of its button until Enter or Escape.
var _renaming := SaveGame.NEW
var _editor: LineEdit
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
		var rename := Button.new()
		rename.text = RENAME
		rename.tooltip_text = "Cambiar el nombre"
		rename.pressed.connect(_on_rename_pressed.bind(slot))
		row.add_child(rename)
		_renames.append(rename)
		var bin := Button.new()
		bin.icon = BIN
		bin.tooltip_text = "Borrar"
		bin.pressed.connect(_on_bin_pressed.bind(slot))
		row.add_child(bin)
		_list.add_child(row)
		_buttons.append(button)
		_bins.append(bin)
	_back.pressed.connect(close)
	# The name box's own look, from the scene, so a name is typed in the same
	# box wherever it is typed.
	_editor = _name.duplicate() as LineEdit
	_editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor.visible = false
	_editor.text_submitted.connect(func(_text: String) -> void: _finish_rename(true))
	# Escape in a line edit is the line edit's, and never reaches
	# `_unhandled_input`: it is heard here.
	_editor.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			_editor.accept_event()
			_finish_rename(false))
	# Enter in the name goes on to the list rather than saving somewhere.
	_name.text_submitted.connect(func(_text: String) -> void: _buttons[_first()].grab_focus())


## The rename box is only in the tree while a name is typed: out of it, it is
## this node's to free.
func _exit_tree() -> void:
	if _editor and not _editor.is_inside_tree():
		_editor.free()


## Overlays are later siblings, so they hear Escape first: this one closes and
## keeps it from the dialog underneath, which stays open.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if _renaming != SaveGame.NEW:
			_finish_rename(false)
		else:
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
	_finish_rename(false)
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
		_renames[slot].disabled = data.is_empty()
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
	_finish_rename(false)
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
	_finish_rename(false)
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


## The name button: the slot's line becomes a box with its name in it, all
## selected, so typing replaces it and Enter keeps it.
func _on_rename_pressed(slot: int) -> void:
	var there := SaveGame.read(slot)
	if there.is_empty():
		return
	_finish_rename(false)
	_armed = SaveGame.NEW
	_doomed = SaveGame.NEW
	_label_slots()
	_renaming = slot
	var row := _buttons[slot].get_parent()
	_buttons[slot].visible = false
	row.add_child(_editor)
	row.move_child(_editor, 0)
	_editor.text = there["title"]
	_editor.visible = true
	_editor.grab_focus()
	_editor.select_all()


## Done typing: Enter keeps the new name (an empty one keeps the old), Escape
## or leaving keeps nothing.
func _finish_rename(keep: bool) -> void:
	if _renaming == SaveGame.NEW:
		return
	var slot := _renaming
	_renaming = SaveGame.NEW
	var title := _editor.text.strip_edges()
	_editor.visible = false
	_editor.get_parent().remove_child(_editor)
	_buttons[slot].visible = true
	if keep and not title.is_empty() and SaveGame.rename(slot, title):
		retitled.emit(slot, title)
	_label_slots()
	_buttons[slot].grab_focus()
```
<!-- /código -->

## La partida que estás jugando

Si renombras la partida en la que estás, `main.gd` tiene que saberlo, o al
guardar otra vez volvería a escribir el nombre viejo. Por eso escucha
`retitled`:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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
		_hud.spotlight(key, word, _says), _hud.unspot)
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
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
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
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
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
	_craft.dish_eaten.connect(_eat)
	_craft.work_picked.connect(_take_up)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()
```
<!-- /código -->

## Pruébalo

Pulsa **F5**, sal con **Esc** y pulsa **Guardar**. Junto a cada partida
aparece el botón **Nombre**: púlsalo, escribe otro nombre y pulsa **Enter**.
Sale ya con el nombre nuevo, y se mantiene la fecha en que se guardó.
