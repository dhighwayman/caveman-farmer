extends CanvasLayer

## The inventory: who you are and what you carry. What a building still wants,
## it says itself, in a balloon over it.
##
## One screen rather than two, because a character sheet and an inventory answer
## the same question — what have I got. Making things is not here: tools are made
## by the people who know how, on their own bench (`Bench`). It stops the world
## while it is open, like the quit dialog, and for the same reason: reading a
## list is not something to do while the day turns.

signal tool_picked(kind: int)
## Which crop the hoe should be set to sow next.
signal seed_picked(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,
}
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close

var _seed_rows := {}  # Crop kind -> [Label, Button]
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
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
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE) -> void:
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	for kind in _seed_rows:
		var count: int = seeds.get(kind, 0)
		_seed_rows[kind][0].text = "%s  %d" % [Crop.KINDS[kind]["name"], count]
		_seed_rows[kind][0].modulate = Color.WHITE if count > 0 else COST_TONE
		# Greyed with none of it, and pressed-looking with the hoe already set to
		# it: the button says both what you can choose and what you chose.
		_seed_rows[kind][1].disabled = count <= 0 or kind == sowing
		_seed_rows[kind][1].text = "Puesta" if kind == sowing else "Sembrar"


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
