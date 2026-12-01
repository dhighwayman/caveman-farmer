# 21 - La carpintería: al enseñarte el hacha, Urko marca su obra; cuando está
# hecha, te hace herramientas en su banco. Y lo que cambia de manos se ve.
CUTS = {
    "scripts/handover.gd": [gone()],
    "scripts/bench.gd": [gone()],
    "scenes/bench.tscn": [gone()],
    "scenes/main.tscn": [node("Bench"), ext("15_bench")],
    "scripts/folk.gd": [
        cut('''		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"cama"},''',
            '''		"teaches": Toolkit.AXE, "comes": &"cama"},'''),
        drop("const BUILDING", "const HOUSED"),
        cut(''' `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered,''', ''' `TAUGHT` is done. Ordered,'''),
        cut('''##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
''', ""),
    ],
    "scripts/village.gd": [
        drop("var host", "func welcome", "func dismiss"),
        cut('''## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that can only be the host.
func ahead(indoors: bool) -> Villager:''', '''## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that is nobody yet: nobody lives in his hut but him.
func ahead(indoors: bool) -> Villager:'''),
        cut("	var people: Array = ([host] if host else []) if indoors else folk.values()",
            "	var people: Array = [] if indoors else folk.values()"),
    ],
    "scripts/villager.gd": [drop("const LEAN", "const LEAN_TIME", "func reach_out")],
    "scripts/player.gd": [
        cut('''## log does when he cannot carry another. Giving is both arms held out, palms
## up: what he does handing materials over and taking a tool back, because at
## this size the two are the same picture. Waking is last''', '''## log does when he cannot carry another. Waking is last'''),
        lines("const GIVE := 10"),
        drop("var still"),
        cut('''	).normalized()
	if still:
		input = Vector2.ZERO
''', '''	).normalized()
'''),
        cut("	if walking_to() or still:", "	if walking_to():"),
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
## The workshop has no front wall, so its `door` is not a gap in one: it is the
## middle of the open front, under the roof, where walking in is going in.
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
    "scripts/main.gd": [
        drop("var _bench", "var _sites", "var _maker", "var _handing", "var _showing",
             "const SHOW_GO", "const SHOW_HOLD", "const SHOW_BACK", "func _owner_of",
             "func _exchange", "func _show_site", "func _found_site",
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
        lines("	_bench.craft_requested.connect(_on_craft_requested)"),
        cut('''		var host := _village.host
		if host:
			host.highlight(_village.ahead(true) == host)
'''),
        cut('''		var shown := building == _showing
		building.ask(shown or not _building and building.near(_player.position))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()''',
            '''		building.ask(not _building and building.near(_player.position))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()'''),
        cut("	if _building or _handing:\n		return", "	if _building:\n		return"),
        cut('''	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
'''),
        lines("	_village.dismiss()"),
        cut('''## The action key on a person: they turn to you and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([[&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if row.has("teaches") and state >= Folk.TAUGHT \\
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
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
	person.say([[Toolkit.KINDS[kind]["sign"]]])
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
	person.say([[Toolkit.KINDS[kind]["sign"]]])
	await person.finished_speaking
	if is_instance_valid(person):
		_village.send_home(who)'''),
        cut('''	_refresh_craft()
	var who := _owner_of(site)
	if who >= 0 and site.finished():
		_housed(who)''', '''	_refresh_craft()'''),
    ],
}
