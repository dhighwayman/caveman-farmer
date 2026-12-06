# 35 - El oso: Dako ha visto huellas de oso; un rastro que seguir hasta la
# guarida, una trampa de Ruma que poner allí, y carne para todos.

CUTS = {
    "scripts/bear.gd": [gone()],
    "scripts/critter.gd": [
        cut('''## The bear lives nowhere the world says: it is put at the end of its trail
## (`Bear`) while Dako's hunt is on, and is never hunted with a spear.
const BEAR := 2
'''),
        cut('''## off the ground throughout. `meat` is what one gives a hunter, and `shadow`
## the size of its shadow, for one bigger than a rabbit.''',
            '''## off the ground throughout. `meat` is what one gives a hunter.'''),
        cut('''	BEAR: {"name": "oso", "zones": [], "share": 0, "speed": 70.0, "climbs": false,
		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(22.0, 7.0),
		"sheet": preload("res://assets/critter_bear.png")},
'''),
        cut('''	var size: Vector2 = KINDS[kind].get("shadow", SHADOW) * (1.0 - 0.3 * high)''',
            '''	var size := SHADOW * (1.0 - 0.3 * high)'''),
    ],
    "scripts/work.gd": [
        cut('''## Dako's trap, for his bear: made only while the hunt is on, and set down only
## at the bear's den (`Bear.AT_DEN`).
const TRAP := 3
'''),
        cut('''	TRAP: {"name": "Trampa", "costs": {&"wood": 4, &"stone": 2, &"herb": 4}, "solid": false,
		"verb": "", "row": 4},
'''),
        drop("var caught", "var _bear", "var _time", "func _process"),
        cut('''	set_process(false)
	_sprite = Sprite2D.new()''', '''	_sprite = Sprite2D.new()'''),
        cut('''	if kind == TRAP:
		_bear = Sprite2D.new()
		_bear.texture = Critter.KINDS[Critter.BEAR]["sheet"]
		_bear.hframes = Critter.FRAMES
		_bear.vframes = Player.HEADINGS * 2
		_bear.frame_coords = Vector2i(0, Player.SOUTH)
		_bear.offset.y = -_bear.texture.get_height() / (Player.HEADINGS * 2.0) * 0.5
		add_child(_bear)
		caught = caught
'''),
    ],
    "scripts/bench.gd": [
        cut('''## and the crops you have (`harvest`), which are what the cook's prices are in;
## an inventor offers the `works` asked for, not always all of them.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := Work.KINDS.keys()) -> void:''',
            '''## and the crops you have (`harvest`), which are what the cook's prices are in.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {}) -> void:'''),
        cut('''		kinds += works.map(func(work: int) -> int: return Work.ROW + work)''',
            '''		kinds += Work.KINDS.keys().map(func(work: int) -> int: return Work.ROW + work)'''),
    ],
    "scripts/main.gd": [
        drop("var _bear", "var _trail", "var _beast", "var _bear_shy",
             "func _bear_due", "func _hunting", "func _ask_bear", "func _show_bear",
             "func _at_den", "func _tend_bear", "func _trap_set", "func _spring_trap",
             "func _bear_home", "func _bear_mission", "func _offered_works"),
        cut('''
# --------------------------------------------------------------------------
# Dako's bear
# --------------------------------------------------------------------------
'''),
        lines("_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())",
              "	_tend_bear()"),
        cut('''	# Dako and his bear: the one in the trap first, then the hunt itself.
	if who == Folk.HUNTER and person != _village.host:
		if _bear.get("stage", -1) == Bear.CAUGHT:
			_bear_home(person)
			return
		if _bear_due() and _ask_bear(person):
			return
'''),
        cut('''		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0 \\
				and work.kind != Work.TRAP:''',
            '''		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0:'''),
        cut('''	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead) \\
			and (_bag.placing != Work.TRAP or _at_den(ahead)):''',
            '''	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead):'''),
        cut('''
	if kind == Work.TRAP:
		_trap_set(cell)'''),
        cut('''		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who) \\
		+ ([Bear.MISSION] if _hunting() else [])''',
            '''		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who)'''),
        cut('''	if _hunting():
		out.append(_bear_mission(follow == Bear.MISSION))
'''),
        cut(''', _bag.all_harvest(), _offered_works())''', ''', _bag.all_harvest())'''),
        lines('		"bear": _bear,'),
        cut('''	# Games saved before Dako's bear have never heard of it.
	_bear = data.get("bear", {})
	_show_bear()
'''),
    ],
}
