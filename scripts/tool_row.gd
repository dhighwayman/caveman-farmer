class_name ToolRow
extends HBoxContainer

## A row of slots, built in table order so a slot's position *is* its key.
##
## Used four times: the empty hands, the tools and the seed of the quick bar, and
## the tools in the inventory. Placements of one row rather than separate
## widgets, so what you reach for while working and what you look at in the
## inventory can never show different things.
##
## `holds` picks what the row is of, and that is the whole difference: the
## tools, a slot each in table order, or a single slot - the hands, or the seed,
## which is whichever crop the inventory is set to.

signal tool_picked(kind: int)

## What this row is for: `ToolSlot.TOOL`, `HANDS` or `SEED`. Exported so the
## other two are a setting in the scene rather than a second script.
@export var holds := ToolSlot.TOOL

var _slots := {}  # kind -> ToolSlot


func _ready() -> void:
	for kind in _kinds():
		var slot := ToolSlot.new()
		slot.kind = kind
		slot.holds = holds
		slot.picked.connect(tool_picked.emit)
		add_child(slot)
		_slots[kind] = slot


func _kinds() -> Array:
	if holds == ToolSlot.HANDS:
		return [Toolkit.NONE]
	if holds == ToolSlot.SEED:
		return [Crop.NONE]
	return Toolkit.KINDS.keys()


## `tools` is kind -> uses left, holding only what you actually have; `held` is
## what is in your hands. The hands' row is the same call with `{NONE: 1}`.
func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held, masters.has(kind))


## The seed row's one slot: which crop, how many grains of it, and whether it is
## in your hands - or, with a `picture`, a dish or a work and how many.
func show_seed(kind: int, grains: int, held: bool, picture: Texture2D = null) -> void:
	var slot: ToolSlot = _slots.values()[0]
	slot.kind = kind
	slot.picture = picture
	slot.show_tool(grains, held)
