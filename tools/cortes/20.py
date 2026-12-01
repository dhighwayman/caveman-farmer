# 20 - Herramientas y el primer maestro: la tabla de las herramientas, la barra
# rápida, lo que lleva en las manos al andar, cuánto ahorra la buena y cómo se
# gasta, el inventario, y Urko, que viene a buscarte y te enseña el hacha.
CUTS = {
    "data/rutinas/urko.txt": [gone()],
    "scripts/folk.gd": [
        cut('''
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"teaches": Toolkit.AXE, "comes": &"cama"},'''),
        drop("const ELDER", "const COMING", "const ASKING", "const TAUGHT", "func asking"),
        cut('''##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` says when a teacher sets off to find you: `&"cama"`, the morning
## after your first night in your own bed.
''', ""),
    ],
    "scripts/village.gd": [
        drop("const COME_CLOSE", "const COME_FROM", "const HURRY_PACE", "const HURRY_FPS",
             "const BESIDE_DOOR", "var lessons", "var due", "var open", "var door",
             "func state", "func send_home", "func _spot_of", "func tend", "func _fetch",
             "func send_for", "func taught", "func _free_near"),
        cut('''	for who: int in Folk.KINDS:
		# A teacher is nowhere until they have come to you.
		if Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING:
			continue
		var spot: Array = _spot_of(who, phase)''', '''	for who: int in Folk.KINDS:
		var spot: Array = Routine.at(who, phase)'''),
        cut('''	for who: int in folk:
		if state(who) == Folk.COMING:
			continue
		var spot: Array = _spot_of(who, phase)''', '''	for who: int in folk:
		var spot: Array = Routine.at(who, phase)'''),
    ],
    "scripts/toolkit.gd": [gone()],
    "scripts/tool_slot.gd": [gone()],
    "scripts/tool_row.gd": [gone()],
    "scripts/craft_menu.gd": [gone()],
    "scenes/craft_menu.tscn": [gone()],
    "scenes/main.tscn": [node("CraftMenu"), ext("7_craft")],
    "scenes/hud.tscn": [node("Bar", "Hotbar/Rows"), ext("7_row")],
    "scripts/hud.gd": [
        cut('''## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)
'''),
        drop("var _hotbar", "func show_tools", "func _ready"),
    ],
    "scripts/bag.gd": [
        drop("var tools", "var held", "func helping", "func make", "func wear"),
    ],
    "scripts/player.gd": [
        drop("var holding"),
        cut('''## Which row of the walk sheet: the block for what is in his hands, then the
## heading.
func _walk_row() -> int:
	return (holding + 1) * HEADINGS + _heading''', '''## Which row of the walk sheet: the heading. The sheet stacks a walk for every
## tool after this first one, bare-handed (`WALKS`).
func _walk_row() -> int:
	return _heading'''),
    ],
    "scripts/main.gd": [
        drop("var _craft", "func _hold", "func _wear", "func _show_tools",
             "func _refresh_craft", "func _learn"),
        lines("	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)",
              "	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)",
              "	_village.tend(_building)"),
        cut('''## The action key on a person: they turn to you and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([row["says"]])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(kind))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)''', '''## The action key on a person: they turn to you and say their piece, in
## pictures.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	person.say([Folk.KINDS[person.who]["says"]])'''),
        cut('''	_resting = false
	if indoors:
		# The first night under his own roof. The old man has seen the house go
		# up, and comes round in the morning, when he steps out.
		for who: int in Folk.KINDS:
			if Folk.KINDS[who].get("comes", &"") == &"cama" \\
					and not _village.lessons.has(who):
				_village.send_for(who)''', '''	_resting = false'''),
        lines("	_hud.tool_picked.connect(_hold)", "	_craft.tool_picked.connect(_hold)",
              "	_show_tools()"),
        cut('''	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
'''),
        cut('''		get_viewport().set_input_as_handled()
		return
	# A slot and a key per tool: a kind's number is its key.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return''', '''		get_viewport().set_input_as_handled()
		return'''),
        cut('''##
## One thing is kept from the old rule. With a hoe, a fire or a rod in your hands,
## the key means something about the ground you are on, so only what you could
## not stand in (`Harvestable.reachable`) is reached for from beside it: a bush at
## your elbow must not win over the furrow you meant to dig.
'''),
        lines("	var loose := _bag.held not in [Toolkit.HOE, Toolkit.FIRE, Toolkit.ROD]"),
        cut('''		if not loose and not Harvestable.reachable(prop.kind):
			continue
'''),
        cut('''	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _bag.helping(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
''', '''	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
'''),
        cut('''	site.ask(false)
	_refresh_craft()
	_raise(site)''', '''	site.ask(false)
	_raise(site)'''),
        cut('''	_site = null
	_refresh_craft()''', '''	_site = null'''),
    ],
}
