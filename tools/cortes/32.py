# 32 - Los encargos: cada aldeano asentado te manda a buscar algo de su oficio
# por el mundo, marcado en el mapa, y se lo llevas.

CUTS = {
    "scripts/errand.gd": [gone()],
    "scripts/folk.gd": [
        regex(r'"errand": Errand\.\w+, ', "", 7),
        cut('''##
## `errand` is what they send you out for once they are settled (`Errand.KINDS`):
## something new for their trade, somewhere out in the world.
'''),
    ],
    "scripts/bag.gd": [
        drop("var finds", "var finds_given"),
        cut('''	finds = data.get("finds", {})
	finds_given = data.get("finds_given", {})
'''),
        cut('''		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given}
''', '''		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes}
'''),
    ],
    "scripts/main.gd": [
        drop("var _errands", "var _errand_done", "var _finds", "var _rng",
             "func _errand_due", "func _send_on_errand", "func _place_find",
             "func _find_at_hand", "func _pick_find", "func _deliver"),
        cut('''	# Games saved before the errands have none.
	_errands = data.get("errands", {})
	_errand_done = data.get("errand_done", {})
	for who: int in _errands:
		if not _errands[who]["found"]:
			_place_find(who)
'''),
        cut('''		"errands": _errands, "errand_done": _errand_done,
'''),
        cut('''	# The errands: where the find is, until you have it, and then whoever wants it.
	var people := _village.whereabouts() if not _errands.is_empty() else {}
	for who: int in _errands:
		var errand: Dictionary = _errands[who]
		var kind: int = errand["find"]
		var row: Dictionary = Errand.KINDS[kind]
		var name: String = Folk.KINDS[who]["name"]
		var found: bool = errand["found"]
		var person: Villager = _village.folk.get(who)
		var at := Grid.cell_to_world(errand["cell"])
		if found:
			at = person.position if person \\
				else Grid.cell_to_world(people.get(who, Folk.KINDS[who]["home"]))
		out.append({"id": Errand.MISSION + who, "title": "Encargo de %s" % name,
			"step": "Llévaselo a %s" % name if found else "Busca %s en %s" % [row["name"],
				World.ZONES[World.zone_at(errand["cell"])]["name"]],
			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": 1 if found else 0, "want": 1}],
			"tracked": Errand.MISSION + who == follow, "at": at})
'''),
        cut('''	if _tracking in ids:
		follow = _tracking
	elif not ids.is_empty():
		follow = ids[open.size() - 1] if not open.is_empty() else ids[0]
''', '''	for building: House in open:
		if building.kind == _tracking:
			follow = _tracking
	if follow < 0 and not open.is_empty():
		follow = open[-1].kind
'''),
        cut('''	var ids: Array = open.map(func(building: House) -> int: return building.kind) \\
		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who)
'''),
        cut('''	var errand := _find_at_hand()
	if errand >= 0:
		return [Errand.KINDS[_errands[errand]["find"]]["verb"], _pick_find.bind(errand)]
'''),
        cut('''	# Back from an errand with what they wanted: that first. Then, out of doors,
	# a settled villager with nothing asked of you lately sends you on one.
	if _errands.has(who) and _errands[who]["found"]:
		_deliver(who, person)
		return
	if _errand_due(who, person):
		_send_on_errand(who, person)
		return
'''),
    ],
}
