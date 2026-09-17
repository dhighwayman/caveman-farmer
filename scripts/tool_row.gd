class_name ToolRow
extends HBoxContainer

## A row of slots, built in table order so a slot's position *is* its key.
##
## Used three times without a line changed: the five tools of the quick bar, the
## four seeds beside them, and the tool half of the workshop's bag. Three
## placements of one row rather than three widgets, so what you reach for while
## working and what you look at while crafting can never show different things.
##
## `holds` picks the table, and that is the whole difference between the row of
## tools and the row of seed. Two tables, one row, one set of keys.

signal tool_picked(kind: int)

## Which table this row is for: `ToolSlot.TOOL` or `ToolSlot.SEED`. Exported so
## the seed row is a checkbox in the scene rather than a second script.
@export var holds := ToolSlot.TOOL

var _slots := {}  # kind -> ToolSlot


func _ready() -> void:
	for kind in (Crop.KINDS if holds == ToolSlot.SEED else Toolkit.KINDS):
		var slot := ToolSlot.new()
		slot.kind = kind
		slot.holds = holds
		slot.picked.connect(tool_picked.emit)
		add_child(slot)
		_slots[kind] = slot


## `tools` is kind -> uses left, or crop -> grains in the bag, holding only what
## you actually have; `held` is the one in your hands.
##
## One function for both, because both questions are "how many, and which one is
## in use" - and the slot does not care which table the number came out of.
func show_tools(tools: Dictionary, held: int) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held)
