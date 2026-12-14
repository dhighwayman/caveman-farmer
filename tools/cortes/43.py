# 43 - Renombrar partidas: un botón junto a cada partida guardada para
# cambiarle el nombre.

CUTS = {
    "scripts/slots.gd": [
        cut('''signal closed
## A game got a new name here, for the one being played to keep it.
signal retitled(slot: int, title: String)

''',
            '''signal closed

'''),
        cut('''const THROW := "¿Tirar %s? Pulsa otra vez"
const RENAME := "Nombre"

''',
            '''const THROW := "¿Tirar %s? Pulsa otra vez"

'''),
        cut('''var _bins: Array[Button] = []
var _renames: Array[Button] = []
## The slot whose name is being typed over, in `_editor`, which stands in its
## row in place of its button until Enter or Escape.
var _renaming := SaveGame.NEW
var _editor: LineEdit
var _was_focused: Control = null
''',
            '''var _bins: Array[Button] = []
var _was_focused: Control = null
'''),
        cut('''		row.add_child(button)
		var rename := Button.new()
		rename.text = RENAME
		rename.tooltip_text = "Cambiar el nombre"
		rename.pressed.connect(_on_rename_pressed.bind(slot))
		row.add_child(rename)
		_renames.append(rename)
		var bin := Button.new()
''',
            '''		row.add_child(button)
		var bin := Button.new()
'''),
        cut('''	_back.pressed.connect(close)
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

''',
            '''	_back.pressed.connect(close)
	# Enter in the name goes on to the list rather than saving somewhere.
	_name.text_submitted.connect(func(_text: String) -> void: _buttons[_first()].grab_focus())

'''),
        cut('''	if visible and event.is_action_pressed("ui_cancel"):
		if _renaming != SaveGame.NEW:
			_finish_rename(false)
		else:
			close()
		get_viewport().set_input_as_handled()
''',
            '''	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
'''),
        cut('''func close() -> void:
	_finish_rename(false)
	visible = false
''',
            '''func close() -> void:
	visible = false
'''),
        cut('''		_bins[slot].disabled = data.is_empty()
		_renames[slot].disabled = data.is_empty()
		if data.is_empty():
''',
            '''		_bins[slot].disabled = data.is_empty()
		if data.is_empty():
'''),
        cut('''func _on_slot_pressed(slot: int) -> void:
	_finish_rename(false)
	var there := SaveGame.read(slot)
''',
            '''func _on_slot_pressed(slot: int) -> void:
	var there := SaveGame.read(slot)
'''),
        cut('''func _on_bin_pressed(slot: int) -> void:
	_finish_rename(false)
	var there := SaveGame.read(slot)
''',
            '''func _on_bin_pressed(slot: int) -> void:
	var there := SaveGame.read(slot)
'''),
        cut('''	_buttons[_first()].grab_focus()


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
''',
            '''	_buttons[_first()].grab_focus()
'''),
    ],
    "scripts/save_game.gd": [
        cut('''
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


## Throws a saved game away, file and all.
''',
            '''
## Throws a saved game away, file and all.
'''),
    ],
    "scripts/main.gd": [
        cut('''	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	if SaveGame.resume != SaveGame.NEW:
''',
            '''	_slots.chosen.connect(_save)
	if SaveGame.resume != SaveGame.NEW:
'''),
    ],
}
