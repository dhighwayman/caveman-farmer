# 34 - Ruma, el inventor: un taller para Ruma, y en su banco vallas, carteles y
# bancos que llevas en el inventario y pones donde quieras.

CUTS = {
    "scripts/work.gd": [gone()],
    "scripts/house.gd": [
        drop("const INVENTOR_STAGES", "const INVENTOR"),
        cut('''	INVENTOR: {"name": "taller", "stages": INVENTOR_STAGES,
		"sheet": preload("res://assets/inventor.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": []},
'''),
    ],
    "scripts/world.gd": [
        cut('''## and the cantina at its east end, the one building of a fourth column. Ruma's
## workshop is the north row's fourth, at its west end: the east one is where
## the north road leaves.''', '''## and the cantina at its east end, the one building of a fourth column.'''),
        cut('''
	&"taller": Vector2i(73, 171),'''),
    ],
    "scripts/interior.gd": [
        cut('''	House.INVENTOR: {"picture": preload("res://assets/interior/inventor.png"),
		"blocks": [Rect2(88, 52, 64, 22), Rect2(20, 60, 52, 38), Rect2(198, 56, 42, 22),
			Rect2(218, 84, 20, 12), Rect2(22, 124, 24, 46), Rect2(218, 118, 22, 40)],
		"store": Rect2(), "master": Vector2(120, 96), "hearth": Vector2.INF},
'''),
        cut('''## cook cooks, always burning. Ruma's workshop: the workbench with a wheel on
## it, the pile of poles, the logs and a stool, the coils of rope and the
## baskets of pegs; it keeps nothing, and he stands at his bench.
''', '''## cook cooks, always burning.
'''),
    ],
    "scripts/folk.gd": [
        cut('''	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego e invento cosas. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi taller. Entra cuando quieras: allí te hago hogueras, y te enseño a hacer vallas, carteles y bancos.",
		"bench": "En este banco invento cosas. Háblame {gather} y elige qué hacer: lo que hagas lo llevas en el inventario, y desde allí lo pones donde quieras.",
		"builds": House.INVENTOR, "site": World.VILLAGE[&"taller"], "invents": true,
''', '''	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": Vector2i(93, 177), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
'''),
        cut('''
## `invents` is the inventor's, besides his tool: at his bench he also makes
## the things you set down yourself (`Work.KINDS`).
'''),
        cut('''## wants a granary; and the fire-keeper, who teaches the fire you can carry,
## invents things and wants a workshop to make them in.''', '''## wants a granary; and the fire-keeper, who teaches the fire you can carry and
## builds nothing - she makes it wherever you find her.'''),
    ],
    "scripts/bench.gd": [
        cut('''## The inventor's has his tool and, under it, the things you set down yourself
## (`invents`, `Work.KINDS`), each keyed past every tool (`Work.ROW`).
'''),
        cut('''	var kinds: Array = Dish.KINDS.keys() if _cooks else [row["teaches"]]
	if row.has("invents"):
		kinds += Work.KINDS.keys().map(func(work: int) -> int: return Work.ROW + work)
	for kind: int in kinds:
''', '''	for kind: int in Dish.KINDS if _cooks else [row["teaches"]]:
'''),
        cut('''		if kind >= Work.ROW:
			var price: Dictionary = Work.KINDS[kind - Work.ROW]["costs"]
			var lacking := Bag.missing(stock, price)
			_rows[kind][1].text = Bag.bill(price) if lacking.is_empty() \\
				else "%s (%s)" % [Bag.bill(price), Bag.lacking(lacking).to_lower()]
			_rows[kind][2].disabled = not lacking.is_empty()
			continue
'''),
        cut('''	elif kind >= Work.ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Work.icon(kind - Work.ROW)
'''),
        cut('''	if _cooks:
		title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
	elif kind >= Work.ROW:
		title.text = Work.KINDS[kind - Work.ROW]["name"]
	else:
		title.text = Toolkit.KINDS[kind]["name"]''', '''	title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]] \\
		if _cooks else Toolkit.KINDS[kind]["name"]'''),
    ],
    "scripts/bag.gd": [
        drop("var works", "var placing", "const WORK", "func make_work", "func set_down"),
        cut('''	# Games saved before Ruma's workshop have made nothing of his.
	works = data.get("works", {})
	placing = data.get("placing", Work.FENCE)
'''),
        cut(''', "works": works, "placing": placing}''', '''}'''),
    ],
    "scripts/craft_menu.gd": [
        drop("signal work_picked", "var _work_slots", "func _build_works"),
        cut('''	_build_works()
'''),
        cut(''', works := {}, placing := -1) -> void:''', ''') -> void:'''),
        cut('''	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
'''),
    ],
    "scripts/clock.gd": [drop("func pass_phase")],
    "scripts/thought.gd": [
        cut('''	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
'''),
    ],
    "scripts/main.gd": [
        drop("var _placed", "func _make_work", "func _take_up", "func _open_ground",
             "func _set_down", "func _place_work", "func _take_down", "func _join_fences",
             "func _use_work", "func _read_sign", "func _heading_word", "func _rest"),
        cut('''	if _fires.has(cell) or _placed.has(cell):
		return false''', '''	if _fires.has(cell):
		return false'''),
        cut('''		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)''',
            '''		return _crops.has(cell) or _fires.has(cell) or _covered(cell)'''),
        cut('''			or _fires.has(cell) or _placed.has(cell) or _covered(cell))''',
            '''			or _fires.has(cell) or _covered(cell))'''),
        cut('''	_craft.work_picked.connect(_take_up)
'''),
        cut(''',
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1)''', ''')'''),
        cut('''	if kind >= Work.ROW:
		_make_work(kind - Work.ROW)
		return
'''),
        cut('''	# Something you set down, just ahead: the axe takes it down again, and
	# otherwise it does what it is for - a sign is read, a bench sat on.
	var ahead := cell + _player.facing_step()
	var work: Work = _placed.get(ahead)
	if work:
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0:
			return ["Desmontar", _take_down.bind(ahead)]
		if Work.KINDS[work.kind]["verb"] != "":
			return [Work.KINDS[work.kind]["verb"], _use_work.bind(work)]
'''),
        cut('''	# A work in your hands goes down on the cell you face.
	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
'''),
        cut('''	# A room that keeps nothing - Ruma's - has no heap to show.
	if not row.has("heap"):
		return
'''),
        cut('''	# Taught you before he had a building to ask for - a game from before Ruma
	# had his workshop: the building now.
	if row.has("teaches") and row.has("builds") and state == Folk.TAUGHT and not site:
		_found_site(who)
		_refresh_craft()
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
		return
'''),
        cut('''
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = _placed[cell].kind
			return out, {}),'''),
        cut('''	# Games saved before Ruma's workshop have nothing of his set down.
	var placed: Dictionary = data.get("placed", {})
	for cell: Vector2i in placed:
		_place_work(placed[cell], cell)
'''),
    ],
}
