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
