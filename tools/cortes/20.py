# 20 - Herramientas y el primer maestro: la tabla de las herramientas, la barra
# rápida, lo que lleva en las manos al andar, cuánto ahorra la buena y cómo se
# gasta, el inventario, y Urko, que viene a buscarte y te enseña el hacha.
CUTS = {
    "data/rutinas/urko.txt": [gone()],
    "data/lugares.txt": [
        cut('''
# Donde trabaja cada uno una vez tiene su casa (ver «trabajar» en
# data/rutinas/ameka.txt): un sitio con lo suyo a menos de cinco pasos.
arboleda     95,160     # árboles al norte de la carpintería, para Urko
'''),
    ],
    "scripts/folk.gd": [
        cut('''
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"meets": "Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.",
		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a verme.",
		"teaches": Toolkit.AXE, "comes": &"casa"},'''),
        drop("const ELDER", "const COMING", "const ASKING", "const TAUGHT", "func asking"),
        cut('''##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` says when a teacher sets off to find you: `&"casa"`, a little
## while after your house is finished.
''', ""),
        cut(''' `meets` is how they introduce
## themselves the first time, over the tool they have come to teach.'''),
    ],
    "scripts/village.gd": [
        drop("const FETCH_NEAR", "const COME_FROM", "const HURRY_PACE", "const HURRY_FPS",
             "const BESIDE_DOOR", "var lessons", "var due", "var open", "var door",
             "func state", "func send_home", "func _spot_of", "func _fetch",
             "func send_for", "func taught", "func _free_near", "func come_to"),
        cut('''## Every frame you are outdoors. Somebody you said hello to forgets it once you
## have walked off. A teacher sent for turns up once their time is due - never
## while you are busy building, and only near your door, because that is where
## they come to: they walk in and wait beside it for you to speak to them. They
## used to follow you about until you did, which was a person with nothing
## better to do than tread on your heels.
func tend(busy: bool) -> void:
	for person: Villager in folk.values():
		if person.met and person.position.distance_to(player.position) > FORGET:
			person.met = false
	var here := Grid.world_to_cell(player.position)
	if busy or Vector2(here - door).length() > FETCH_NEAR:
		return
	for who: int in lessons:
		if lessons[who] == Folk.COMING and not folk.has(who) \\
				and Time.get_ticks_msec() >= due.get(who, 0):
			_fetch(who)''', '''## Every frame you are outdoors: somebody you said hello to forgets it once you
## have walked off, so coming back to them is meeting them again.
func tend() -> void:
	for person: Villager in folk.values():
		if person.met and person.position.distance_to(player.position) > FORGET:
			person.met = false'''),
        cut('''	for who: int in Folk.KINDS:
		# A teacher is nowhere until they have come to you.
		if Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING:
			continue
		var plan: Dictionary = _spot_of(who, phase)''', '''	for who: int in Folk.KINDS:
		var plan: Dictionary = Routine.at(who, phase)'''),
        cut('''	for who: int in folk:
		if state(who) == Folk.COMING:
			continue
		folk[who].follow(_spot_of(who, phase))''', '''	for who: int in folk:
		folk[who].follow(Routine.at(who, phase))'''),
    ],
    "scripts/toolkit.gd": [gone()],
    "scripts/bubble.gd": [drop("func draw_glyph")],
    "scripts/tool_slot.gd": [gone()],
    "scripts/tool_row.gd": [gone()],
    "scripts/craft_menu.gd": [gone()],
    "scenes/craft_menu.tscn": [gone()],
    "scenes/main.tscn": [node("CraftMenu"), ext("7_craft")],
    "scenes/hud.tscn": [node("Hotbar"), ext("7_row")],
    "scripts/hud.gd": [
        cut('''## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, or `Toolkit.NONE` for
## the hands.
signal tool_picked(kind: int)
'''),
        drop("var _hotbar", "var _hands", "func show_tools", "func _ready"),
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
        cut('''		# A tree or a rock without the tool for it is not felled or quarried but
		# beaten at with your fists, and the key says so.
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \\
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
'''),
        drop("var _craft", "func _hold", "func _wear", "func _show_tools",
             "func _refresh_craft", "func _learn"),
        lines("	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)",
              "	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)",
              "		_send_for_neighbours()"),
        drop("const NEIGHBOUR_COMES", "func _send_for_neighbours"),
        cut("		still.hit(Toolkit.YIELD if helping != Toolkit.NONE else 1)", "		still.hit()"),
        cut('''	if prop and prop.workable() and Harvestable.KINDS[prop.kind]["action"] == Player.SWING \\
			and _bag.helping(prop.kind) == Toolkit.NONE:''',
            '''	if prop and prop.workable() and Harvestable.KINDS[prop.kind]["action"] == Player.SWING:'''),
        cut("	_village.tend(_building)", "	_village.tend()"),
        cut('''## The action key on a person: they turn to you, wave, and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		await get_tree().create_timer(Villager.GREETING).timeout
		if not is_instance_valid(person):
			return
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([Folk.telling(who)])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(who))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)''', '''## The action key on a person: they turn to you, wave, and say their piece, in
## pictures.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		await get_tree().create_timer(Villager.GREETING).timeout
		if not is_instance_valid(person):
			return
	person.say([Folk.telling(person.who)])'''),
        lines("	_hud.tool_picked.connect(_hold)", "	_craft.tool_picked.connect(_hold)",
              "	_show_tools()"),
        drop("func _unhandled_input"),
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
