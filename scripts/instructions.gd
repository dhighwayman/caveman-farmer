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
	["1 - 6", "Coger o dejar una herramienta de la barra"],
	["7 - 0", "Elegir de qué grano sale la próxima semilla"],
	["E / F", "Con la azada, abrir un surco en la tierra"],
	["Espacio / Intro", "Sembrar en el surco, del grano que tengas elegido"],
	["E / F", "Con la caña, pescar donde el agua burbujea"],
	["E / F", "Con la hoguera, dejarla encendida en el suelo"],
	["E / F", "Con la lanza, tirarla al animal que tengas más cerca"],
	["B", "Levantar la casa en su sitio, o tender un puente desde la orilla"],
	["R", "Dormir hasta el amanecer, al lado de una hoguera"],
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
