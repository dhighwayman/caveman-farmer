# 37 - Herramientas de maestro: una versión mejor de cada herramienta, hecha en
# el banco de su maestro con lo que traen los encargos de los confines del mapa.

CUTS = {
    "scripts/toolkit.gd": [
        drop("const MASTERS", "const MASTER_YIELD", "const MASTER_CATCH", "const MASTER_AIM",
             "const MASTER_FURROW", "const MASTER_ROW", "func icon_of", "func finds_bill"),
        cut('''static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0, master := false) -> void:
	var icon := icon_of(kind, master)''', '''static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]'''),
    ],
    "scripts/bag.gd": [
        drop("var masters", "func make_master"),
        cut('''	if masters.has(kind):
		return
	tools[kind] -= 1''', '''	tools[kind] -= 1'''),
        cut('''
## A master's never wears.'''),
        cut(''', "placing": placing,
		"masters": masters}''', ''', "placing": placing}'''),
        cut('''
	# Games saved before the masters' tools have none of them.
	masters = data.get("masters", {})'''),
    ],
    "scripts/tool_slot.gd": [
        drop("var _master"),
        cut('''## `uses` is how many jobs the tool has left, zero for one you have not made;
## `master`, whether it is the master's.
func show_tool(uses: int, held: bool, master := false) -> void:
	_uses = uses
	_held = held
	_master = master''', '''## `uses` is how many jobs the tool has left, zero for one you have not made.
func show_tool(uses: int, held: bool) -> void:
	_uses = uses
	_held = held'''),
        cut(''', faint, _master)''', ''', faint)'''),
    ],
    "scripts/tool_row.gd": [
        cut('''func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held, masters.has(kind))''',
            '''func show_tools(tools: Dictionary, held: int) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held)'''),
    ],
    "scripts/hud.gd": [
        cut('''func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	_hotbar.show_tools(tools, held, masters)''', '''func show_tools(tools: Dictionary, held: int) -> void:
	_hotbar.show_tools(tools, held)'''),
    ],
    "scripts/bench.gd": [
        drop("var _finds"),
        cut('''## (`invents`, `Work.KINDS`), each keyed past every tool (`Work.ROW`). Under
## a teacher's tool, the master's version of it (`Toolkit.MASTERS`), keyed past
## those (`Toolkit.MASTER_ROW`).''', '''## (`invents`, `Work.KINDS`), each keyed past every tool (`Work.ROW`).'''),
        cut('''## an inventor offers the `works` asked for, not always all of them. A teacher
## also offers the master's version of their tool (`Toolkit.MASTERS`) until you
## have it (`masters`), priced partly in `finds`.''', '''## an inventor offers the `works` asked for, not always all of them.'''),
        cut('''		works := Work.KINDS.keys(), finds := {}, masters := {}) -> void:''',
            '''		works := Work.KINDS.keys()) -> void:'''),
        cut('''	if row.has("teaches") and Toolkit.MASTERS.has(row["teaches"]) \\
			and not masters.has(row["teaches"]):
		kinds.append(Toolkit.MASTER_ROW + row["teaches"])
	_finds = finds
'''),
        regex(r"\t\tif kind >= Toolkit\.MASTER_ROW:\n\t\t\tvar master: Dictionary.*?\t\t\tcontinue\n", "", 1),
        cut('''	elif kind >= Toolkit.MASTER_ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["icon"]
'''),
        cut('''	elif kind >= Toolkit.MASTER_ROW:
		title.text = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["name"]
'''),
        cut('''	# A master's tool says what is better about it, which its name alone does not.
	if kind >= Toolkit.MASTER_ROW:
		var does := Label.new()
		does.text = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["does"]
		does.modulate = COST_TONE
		text.add_child(does)
'''),
    ],
    "scripts/main.gd": [
        drop("func _make_master"),
        cut('''	# The plough opens the furrows either side too, across the way he faces.
	if _bag.masters.has(Toolkit.HOE):
		var ahead := _player.facing_step()
		var across := Vector2i(-ahead.y, ahead.x)
		for side in range(1, (Toolkit.MASTER_FURROW - 1) / 2 + 1):
			for furrow: Vector2i in [cell + across * side, cell - across * side]:
				if not _tilled.has(furrow) and _sowable(furrow):
					_ground.till(furrow)
					_tilled[furrow] = true
'''),
        cut('''		var gives := 1
		if helping != Toolkit.NONE:
			gives = Toolkit.MASTER_YIELD if _bag.masters.has(helping) else Toolkit.YIELD
		still.hit(gives)''', '''		still.hit(Toolkit.YIELD if helping != Toolkit.NONE else 1)'''),
        cut('''Toolkit.MASTER_CATCH if _bag.masters.has(Toolkit.ROD) else 1)''', '''1)'''),
        cut('''	if _bag.masters.has(Toolkit.SPEAR):
		chance += Toolkit.MASTER_AIM
'''),
        cut('''Toolkit.icon_of(Toolkit.SPEAR, _bag.masters.has(Toolkit.SPEAR)),''',
            '''Toolkit.KINDS[Toolkit.SPEAR]["icon"],'''),
        cut('''	if kind >= Toolkit.MASTER_ROW:
		_make_master(kind - Toolkit.MASTER_ROW)
		return
'''),
        cut('''_bag.held, _bag.masters)''', '''_bag.held)'''),
        cut('''_offered_works(),
		_bag.finds_given, _bag.masters)''', '''_offered_works())'''),
    ],
}
