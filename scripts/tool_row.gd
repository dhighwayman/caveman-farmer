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
