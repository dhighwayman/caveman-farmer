# 21 - La carpintería: al enseñarte el hacha, Urko marca su obra; cuando está
# hecha, te hace herramientas en su banco. Y lo que cambia de manos se ve.
CUTS = {
    "scripts/handover.gd": [gone()],
    "scripts/bench.gd": [gone()],
    "scenes/bench.tscn": [gone()],
    "scenes/main.tscn": [node("Bench"), ext("15_bench")],
    "scripts/folk.gd": [
        cut('''		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera.",
		"bench": "Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},''',
            '''		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a verme.",
		"teaches": Toolkit.AXE, "comes": &"casa"},'''),
        drop("const BUILDING", "const HOUSED"),
        cut('''##
## `works` is their trade, plied once that building is up (or, for one who
## builds nothing, once they have taught you): what their routine's `trabajar`
## goes out to do. `props` is what they work at - `Harvestable` kinds, the
## nearest few to the routine's place - or `water` for somewhere to fish, and
## neither for a hunter, who works the open ground; `chips` is what flies off
## each blow (a `Puff` row), `carries` the material they take home (hugged on
## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## Nothing they make is yours: it is a village going about its life.
'''),
        drop("func laden_of"),
        cut(''' `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered,''', ''' `TAUGHT` is done. Ordered,'''),
        cut('''##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
''', ""),
    ],
    "scripts/village.gd": [
        drop("var host", "func welcome", "func dismiss", "const WORK_LOOKS", "var kind_at",
             "func works", "func _work_spot", "func _works_at"),
        regex(r", works\(who\)\)", ")", 3),
        cut('''
	var row: Dictionary = Folk.KINDS[who]
	if walks and row.has("works"):
		person.trade = row["works"]
		person.find_work = _work_spot.bind(who)
		person.works_at = _works_at.bind(who)
		# What they bring home goes into their building, or onto the hearth for
		# one who has none.
		person.drop_at = Grid.cell_to_world(row["site"]) + House.PLAN.get_center() \\
			if row.has("site") else Grid.cell_to_world(World.HEARTH)'''),
        cut('''## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that can only be the host.
func ahead(indoors: bool) -> Villager:''', '''## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that is nobody yet: nobody lives in his hut but him.
func ahead(indoors: bool) -> Villager:'''),
        cut("	var people: Array = ([host] if host else []) if indoors else folk.values()",
            "	var people: Array = [] if indoors else folk.values()"),
    ],
    "scripts/villager.gd": [
        drop("func voice", "const LEAN", "const LEAN_TIME", "func reach_out", "var trade", "var find_work",
             "var drop_at", "var _job", "var _beats", "var _facing_cell",
             "const IDLE", "const GOING", "const WORKING", "const HOMING", "const RESTING",
             "const BEATS", "const BEAT", "const DOOR_PAUSE", "const AWAY",
             "func _work", "func _to_work", "func _blow", "func _carry",
             "var works_at", "var _work_from", "var _tries", "const TRIES", "const STROLL",
             "func _aims", "func _at_work"),
        lines("	_tries = 0"),
        cut('''		"trabajar":
			_work()
'''),
        cut('''		"trabajar":
			_to_work()
'''),
        cut('''## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. `working` is whether they have a trade to ply yet - until then a trip
## to work is a walk there and back, a round of two.
func follow(plan: Dictionary, working: bool) -> void:
	_carry(false)
	_job = IDLE
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar" and not (working and not trade.is_empty()):''',
            '''## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. Nobody has a trade to ply yet, so a trip to work is a walk there and
## back, a round of two.
func follow(plan: Dictionary) -> void:
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar":'''),
        cut('''	_carry(false)
	_job = IDLE
	_does = "pasear" if stray > 0 else "quieto"''', '''	_does = "pasear" if stray > 0 else "quieto"'''),
    ],
    "scripts/player.gd": [
        cut('''## log does when he cannot carry another. Giving is both arms held out, palms
## up: what he does handing materials over and taking a tool back, because at
## this size the two are the same picture. Waking is last''', '''## log does when he cannot carry another. Waking is last'''),
        lines("const GIVE := 10"),
        cut('''
	GIVE: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},'''),
    ],
    "scripts/house.gd": [
        drop("const WORKSHOP_STAGES", "const SHED_WALLS", "const SHED_DOOR",
             "const WORKSHOP"),
        cut('''
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null},'''),
        cut('''## `chimney` where smoke comes out, or nowhere.
##
## The workshop has no front wall, so its `door` is not a gap in one: it is its
## whole open front, under the roof, and walking in anywhere is going in.
## `OUTSIDE` is where he comes out of both.''', '''## `chimney` where smoke comes out, or nowhere. `OUTSIDE` is where he comes out.'''),
    ],
    "scripts/interior.gd": [
        cut('''
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"master": Vector2(128, 96), "hearth": Vector2.INF},'''),
        cut('"master": Vector2.ZERO, ', ""),
        drop("func master_spot"),
        cut('''## them; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway''', '''## them. The doorway'''),
        cut('''## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack.''',
            '''## straw bed is left out, it is for lying on.'''),
    ],
    "scripts/thought.gd": [drop("func first")],
    "scripts/hud.gd": [
        drop("var _mission", "var _shown_mission", "func show_mission"),
        lines("@onready var _box: VBoxContainer = $Panel/Box"),
        cut('''	_mission = VBoxContainer.new()
	_mission.add_theme_constant_override("separation", 2)
	_mission.hide()
	_box.add_child(_mission)
'''),
    ],
    "scripts/craft_menu.gd": [
        cut('''	# Always on the bag, whichever page it was closed on: the inventory is
	# opened to look at what you have.
	_turn_to(0)
'''),
        cut('''## Which mission to follow on the maps: its `id`.
signal mission_tracked(id: int)
'''),
        lines("@onready var _columns: Control = $Center/Panel/Box/Columns",
              "	_build_missions()", "	_build_tabs()", "	_show_missions(missions)"),
        drop("const DONE", "const STEP", "const TITLE", "var _missions", "var _pages",
             "var _tabs", "var _page", "func _input", "func _build_missions", "func _build_tabs",
             "func _turn_to", "func _show_missions", "func _label"),
        cut("		energy: int, most: int, day: int, missions := []) -> void:",
            "		energy: int, most: int, day: int) -> void:"),
    ],
    "scripts/main.gd": [
        drop("var _bench", "var _sites", "var _maker", "func _owner_of",
             "const THANK_FROM", "const COME_FOR", "const COME_CHECK", "const ROUND_LEAD",
             "func _show_round", "var _tracking", "func _tracked_mission", "func _missions",
             "func _exchange", "func _found_site",
             "func _ask_for_a_house", "func _housed", "func _on_craft_requested",
             "func _open_bench", "func _pieces", "func _use"),
        cut('''			# Seen going over, the way paying a teacher is: hands out, and each
			# piece flies to the building that asked for it.
			var middle := site.position + House.PLAN.get_center()
			_player.face(middle - _player.position)
			_player.act(Player.GIVE)
			Handover.pay(_entities, handed, _player.position, middle)
''', "\t\t\t_player.act(Player.PLANT)\n"),
        cut("	var pieces := _pieces(stage[\"costs\"])\n"),
        cut("		_use(pieces, done, works, at, middle)\n"),
        cut('''	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
'''),
        cut("	_show_tools()\n	_refresh_craft()\n	_wake()", "	_show_tools()\n	_wake()"),
        cut('''
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))'''),
        cut('''	var missions := _missions()
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		missions)
	_hud.show_mission(_tracked_mission(missions))''',
            '''	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day)'''),
        lines("	_bench.craft_requested.connect(_on_craft_requested)",
              "	_village.kind_at = _prop_kind"),
        cut('''		var host := _village.host
		if host:
			host.highlight(_village.ahead(true) == host)
'''),
        cut('''	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
		_show_round(building, who)
'''),
        lines("	_village.dismiss()"),
        cut('''## The action key on a person: they turn to you, wave, and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		_handing = true
		await get_tree().create_timer(Villager.GREETING).timeout
		_handing = false
		if not is_instance_valid(person):
			return
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([["Mi %s aún está a medias. Acércate al sitio: el cartel de la obra te dice lo que le falta." % site.row()["name"],
			&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if row.has("teaches") and state >= Folk.TAUGHT \\
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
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
	_learn(who, person, kind, costs)'''),
        cut('''## The lesson itself: the materials change hands, he makes the tool in front of
## you, and it is yours - and so is knowing how.
##
## Everything that matters happens at once, here, before a word is said, and
## that includes staking out their building: only the telling and the walk to it
## wait for them to finish talking. It used to be founded after the words, and a
## game saved while they were still talking came back taught with nowhere to
## build - and so with no bench, ever.
func _learn(who: int, person: Villager, kind: int, costs: Dictionary) -> void:
	_pay(costs)
	_bag.make(kind)
	_village.lessons[who] = Folk.TAUGHT
	var builds: bool = Folk.KINDS[who].has("builds")
	if builds:
		_found_site(who)
	_refresh_craft()
	await _exchange(person, costs, kind)
	if not is_instance_valid(person):
		return
	# The price was the exchange itself; what is left to say is what it was for.
	person.say([["Toma, es para ti. Desde hoy el oficio también es tuyo. Si un día se te rompe, vuelve a verme.",
		Toolkit.KINDS[kind]["sign"]]])
	await person.finished_speaking
	if not is_instance_valid(person):
		return
	if builds:
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
	else:
		_village.send_home(who)''', '''## The lesson itself: the materials change hands, he makes the tool in front of
## you, and it is yours - and so is knowing how. All of it at once, before a word
## is said, so a game saved while they talk is already taught.
func _learn(who: int, person: Villager, kind: int, costs: Dictionary) -> void:
	_pay(costs)
	_bag.make(kind)
	_village.lessons[who] = Folk.TAUGHT
	_refresh_craft()
	_sound.play(&"craftear")
	_show_tools()
	person.say([["Toma, es para ti. Desde hoy el oficio también es tuyo. Si un día se te rompe, vuelve a verme.",
		Toolkit.KINDS[kind]["sign"]]])
	await person.finished_speaking
	if is_instance_valid(person):
		_village.send_home(who)'''),
        cut('''	_refresh_craft()
	var who := _owner_of(site)
	if who >= 0 and site.finished():
		_housed(who)''', '''	_refresh_craft()'''),
    ],
}
