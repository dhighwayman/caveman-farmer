# 45 - Lo que hay en los almacenes: la mochila es lo que llevas encima, y lo que
# guardaste se dice aparte, en la misma fila.

CUTS = {
    "scripts/craft_menu.gd": [
        drop("var _harvest_title"),
        cut('''	# The boxes count the granary's grain too, because sowing takes it; so what
	# was put away there is said after the title, or putting it away would
	# change nothing on this screen.
	var sacks: int = granary.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if sacks > 0:
		_seed_title.text += " +%d en el granero" % sacks
'''),
        cut('''	var pots: int = potted.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	_harvest_title.text = "Cosecha +%d en la cantina" % pots if pots > 0 else "Cosecha"
'''),
        cut('''	# The title `_shelf` has just put in, before the shelf.
	_harvest_title = _bag.get_child(_bag.get_child_count() - 2)
'''),
        cut('''var _find_slots := {}  # Errand kind -> ToolSlot
## Material -> a label after its count: how much of it is kept in a store.
## The bag column is what is on your back; what you have put away is yours too
## and every price can take it, but it is not in the bag, so it is said apart,
## dimmer, and only when there is some.
var _kept := {}
const KEPT := Color(0.72, 0.66, 0.55)
var _was_focused: Control = null
''',
            '''var _find_slots := {}  # Errand kind -> ToolSlot
var _was_focused: Control = null
'''),
        cut('''	_tools.tool_picked.connect(tool_picked.emit)
	for resource: StringName in _counts:
		var kept := Label.new()
		kept.add_theme_color_override("font_color", KEPT)
		kept.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_counts[resource].get_parent().add_child(kept)
		_kept[resource] = kept
	_build_seeds()
''',
            '''	_tools.tool_picked.connect(tool_picked.emit)
	_build_seeds()
'''),
        cut('''		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}) -> void:
	_show_missions(missions)
''',
            '''		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}) -> void:
	_show_missions(missions)
'''),
        cut('''		_counts[resource].text = str(carried[resource])
		var kept: int = stored.get(resource, 0)
		_kept[resource].text = "+%d en almacén" % kept if kept > 0 else ""
	_tools.show_tools(tools, held)
''',
            '''		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
'''),
    ],
    "scripts/main.gd": [
        cut('''	var missions := _missions()
	_craft.show_state(_bag.carried, _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.harvest, _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store)
	_hud.show_mission(_tracked_mission(missions))
''',
            '''	var missions := _missions()
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.all_harvest(), _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds)
	_hud.show_mission(_tracked_mission(missions))
'''),
    ],
}
