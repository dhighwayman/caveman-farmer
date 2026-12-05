# 31 - La cantina: Brak, el cocinero, que llega tras la primera cosecha y quiere
# una cantina; la cosecha en la bolsa, platos que devuelven la energía.

CUTS = {
    "scripts/dish.gd": [gone()],
    "data/rutinas/brak.txt": [gone()],
    "scripts/thought.gd": [
        cut('''	&"comer": {"says": "Cuando me falten fuerzas, me lo como desde el inventario {craft}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
'''),
    ],
    "scripts/bench.gd": [
        drop("var _cooks"),
        cut('''	button.text = "Cocinar" if _cooks else "Crear"
''', '''	button.text = "Crear"
'''),
        cut('''	title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]] \\
		if _cooks else Toolkit.KINDS[kind]["name"]
''', '''	title.text = Toolkit.KINDS[kind]["name"]
'''),
        cut('''	if _cooks:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Dish.ICONS[kind]
'''),
        cut('''		if _cooks:
			var price: Dictionary = Dish.KINDS[kind]["costs"]
			var short := Bag.missing(harvest, price)
			_rows[kind][1].text = Dish.bill(price) if short.is_empty() \\
				else "%s (faltan %s)" % [Dish.bill(price), Dish.listed(short)]
			_rows[kind][2].disabled = not short.is_empty()
			continue
'''),
        cut('''func show_state(stock: Dictionary, tools: Dictionary, harvest := {}) -> void:
''', '''func show_state(stock: Dictionary, tools: Dictionary) -> void:
'''),
        cut('''	show_state(stock, tools, harvest)
''', '''	show_state(stock, tools)
'''),
        cut('''	_cooks = row.has("cooks")
	for kind: int in Dish.KINDS if _cooks else [row["teaches"]]:
''', '''	for kind: int in [row["teaches"]]:
'''),
        cut('''## Opens on `who`'s bench, with what you have (`stock`), the tools you carry
## and the crops you have (`harvest`), which are what the cook's prices are in.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {}) -> void:
''', '''## Opens on `who`'s bench, with what you have (`stock`) and the tools you carry.
func open(who: int, stock: Dictionary, tools: Dictionary) -> void:
'''),
        cut('''## Toolkit (or Dish) kind -> [row, price label, button], for whoever is at the
## bench now, and whether it is the cook's.
''', '''## Toolkit kind -> [row, price label, button], for whoever is at the bench now.
'''),
        cut('''##
## The cook's bench is the same screen with dishes on it instead of a tool
## (`Folk.KINDS`' `cooks`, `Dish.KINDS`): priced in crops, and nothing to renew.
'''),
    ],
    "scripts/folk.gd": [
        drop("const COOK"),
        cut('''	return load("res://assets/villager_%02d_carry.png" % KINDS[who].get("looks", who))
''', '''	return load("res://assets/villager_%02d_carry.png" % who)
'''),
        cut('''	return load("res://assets/villager_%02d.png" % KINDS[who].get("looks", who))
''', '''	return load("res://assets/villager_%02d.png" % who)
'''),
        cut('''	COOK: {"name": "Brak", "looks": FARMER, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2, "says": [&"plot", &"arrow", &"full"],
		"cooks": true, "comes": &"cosecha",
		"meets": "Soy Brak, el gemelo de Bruk. ¡Has sacado tu primera cosecha! Si me ayudas a levantar una cantina, te cocino lo que siembres.",
		"tells": "Tráeme lo que coseches: con trigo, cebada, lentejas y guisantes te hago platos que te devuelven las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantina. Entra siempre que quieras: allí te cocino, y puedes guardar tu cosecha.",
		"bench": "Aquí, junto al fuego, te cocino lo que traigas. Háblame {gather} y elige un plato: comértelo te devuelve las fuerzas al momento.",
		"heap": "Y en esas vasijas puedes guardar tu cosecha. Acércate con ella y déjala {gather}: la guardada también me sirve para cocinar.",
		"builds": House.CANTINA, "site": World.VILLAGE[&"cantina"]},
'''),
        cut('''## little while after your house is finished, `&"cosecha"` after your first
## harvest, or `after` another teacher has taught you their tool, a little
## while after.
##
## `cooks` is the cook's instead of `teaches`: what he does at his bench is
## turn crops into dishes (`Dish.KINDS`). `looks` is whose sheet somebody is
## drawn from when it is not their own number's - a twin.
''', '''## little while after your house is finished, or `after` another teacher has
## taught you their tool, a little while after.
'''),
        cut('''## There are seven rows, six of them teachers and the seventh a cook, and that is on purpose:
''', '''## There are six rows, every one of them a teacher, and that is on purpose:
'''),
    ],
    "scripts/village.gd": [
        drop("func about"),
        cut('''		if lessons[who] >= Folk.TAUGHT and Folk.KINDS[who].has("teaches"):
''', '''		if lessons[who] >= Folk.TAUGHT:
'''),
        cut('''		elif about(who):
''', '''		elif not (Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING):
'''),
        cut('''		if not about(who):
''', '''		# A teacher is nowhere until they have come to you.
		if Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING:
'''),
    ],
    "scripts/bag.gd": [
        drop("const HARVEST", "var harvest", "var harvest_store", "var dishes", "func give_harvest", "func all_harvest", "func take_harvest", "func cook", "func eat"),
        cut('''	# Games saved before the cantina have no harvest in them: nothing yet.
	harvest = data.get("harvest", {})
	harvest_store = data.get("harvest_store", {})
	dishes = data.get("dishes", {})
'''),
        cut('''		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes}
''', '''		"seeds": seeds, "seed_store": seed_store, "sowing": sowing}
'''),
        cut('''	if keeps == HARVEST:
		var gathered := 0
		for kind: int in harvest:
			harvest_store[kind] = harvest_store.get(kind, 0) + harvest[kind]
			gathered += harvest[kind]
		harvest.clear()
		return gathered
'''),
        cut('''	if keeps == HARVEST:
		return not harvest.is_empty()
'''),
        cut('''## made, the seeds you carry, what you harvested and what you have to eat.
''', '''## made and the seeds you carry.
'''),
    ],
    "scripts/world.gd": [
        cut('''	if Vector2(cell - START).length() <= CLEARING - roll(cell, 92821) % 3:
		return true
	# And round every plot of the village, wherever the circle ends: the
	# cantina's is past it, and a tree has no business in a building's eaves.
	for plot: Vector2i in VILLAGE.values():
		var off := (cell - plot).abs()
		if maxi(off.x, off.y) <= PLOT_CLEAR + 1:
			return true
	return false
''', '''	return Vector2(cell - START).length() <= CLEARING - roll(cell, 92821) % 3
'''),
        cut('''	&"granero": Vector2i(97, 186), &"cantina": Vector2i(105, 186),
''', '''	&"granero": Vector2i(97, 186),
'''),
        cut('''## row onto the way to the pond - the fishing hut, the smokehouse, the granary,
## and the cantina at its east end, the one building of a fourth column.
''', '''## row onto the way to the pond - the fishing hut, the smokehouse, the granary.
'''),
    ],
    "scripts/craft_menu.gd": [
        drop("signal dish_eaten", "var _harvest_slots", "var _dish_slots", "func _build_harvest", "func _shelf"),
        cut('''	for kind in _harvest_slots:
		_harvest_slots[kind].show_tool(harvest.get(kind, 0), false)
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), false)
'''),
        cut('''		missions := [], harvest := {}, dishes := {}) -> void:
''', '''		missions := []) -> void:
'''),
        cut('''	_build_harvest()
'''),
    ],
    "scripts/tool_slot.gd": [
        drop("const PICTURE", "var picture"),
        cut('''	if holds == SEED or holds == PICTURE:
''', '''	if holds == SEED:
'''),
        cut('''		PICTURE:
			var inner := box.grow(-1.0)
			draw_texture(picture, (inner.position + (inner.size - picture.get_size()) * 0.5).round(),
				Color(1.0, 1.0, 1.0, faint))
'''),
    ],
    "scripts/handover.gd": [
        cut('''			last = throw(parent, icons[resource], from, to, delay)
''', '''			last = throw(parent, ICONS[resource], from, to, delay)
'''),
        cut('''	for resource: Variant in costs:
''', '''	for resource: StringName in costs:
'''),
        cut('''		delay := REACH, icons: Variant = ICONS) -> Handover:
''', '''		delay := REACH) -> Handover:
'''),
        cut('''## `icons` is what each kind of the price is drawn as: the materials, unless it
## is a price in crops (`Dish.CROP_ICONS`).
'''),
    ],
    "scripts/house.gd": [
        drop("const CANTINA_STAGES", "const CANTINA"),
        cut('''	CANTINA: {"name": "cantina", "stages": CANTINA_STAGES, "sheet": SHEET,
		"pictures": PICTURES, "blows": BLOWS, "base": BASE, "walled": WALLED,
		"solid_after": WALLS, "walls": WALLED_IN, "door": DOOR, "inside": INSIDE,
		"chimney": CHIMNEY, "stores": [Bag.HARVEST]},
'''),
    ],
    "scripts/interior.gd": [
        cut('''	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(176, 104), "hearth": Vector2(128, 145)},
'''),
        cut('''## the spears and the baskets. The cantina is the hut's picture again, for
## now: the clay pots at the back are its store, and the hearth is where the
## cook cooks, always burning.
''', '''## the spears and the baskets.
'''),
    ],
    "scripts/main.gd": [
        drop("func _commission", "func _cook", "func _eat"),
        cut('''	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest())
''', '''	_bench.open(who, _bag.stock(), _bag.tools)
'''),
        cut('''		_bag.all_seeds(), _bag.sowing, missions, _bag.all_harvest(), _bag.dishes)
''', '''		_bag.all_seeds(), _bag.sowing, missions)
'''),
        cut('''		_exchange(maker, Toolkit.KINDS[kind]["costs"], Toolkit.KINDS[kind]["icon"])
''', '''		_exchange(maker, Toolkit.KINDS[kind]["costs"], kind)
'''),
        cut('''	if _maker >= 0 and Folk.KINDS[_maker].has("cooks"):
		_cook(kind)
		return
'''),
        cut('''		elif material == Bag.HARVEST:
			_refresh_craft()
'''),
        cut('''		if Handover.ICONS.has(material):
''', '''		if material != Bag.SEEDS:
'''),
        cut('''		if Folk.KINDS[who].get("comes", &"") == when and not _village.lessons.has(who):
''', '''		if Folk.KINDS[who].get("comes", &"") == &"casa" and not _village.lessons.has(who):
'''),
        cut('''func _send_for_neighbours(when := &"casa") -> void:
''', '''func _send_for_neighbours() -> void:
'''),
        cut('''	_bag.give_harvest(still.kind, still.harvest())
	_send_for_neighbours(&"cosecha")
	_refresh_craft()
'''),
        cut('''	# The crop itself and its seed, as much of each: the seed to sow again, the
	# crop for the cook - who sets off to find you after the first one.
'''),
        cut('''		if keeps == Bag.SEEDS:
			return &"bag"
		return Dish.CROP_ICONS[Crop.TRIGO] if keeps == Bag.HARVEST else Handover.ICONS[keeps])
''', '''		return &"bag" if keeps == Bag.SEEDS else Handover.ICONS[keeps])
'''),
        cut('''	var makes: Variant = Toolkit.KINDS[row["teaches"]]["sign"] if row.has("teaches") \\
		else Dish.ICONS[Dish.GUISO]
	host.say([[KeyPad.keyed(row["bench"]), makes]])
''', '''	host.say([[KeyPad.keyed(row["bench"]), Toolkit.KINDS[row["teaches"]]["sign"]]])
'''),
        cut('''		await back.landed
''', '''		await made.landed
'''),
        cut('''		var back := Handover.throw(_entities, made, person.position, _player.position)
''', '''		var made := Handover.throw(_entities, Toolkit.KINDS[kind]["icon"],
			person.position, _player.position)
'''),
        cut('''	var paid := Handover.pay(_entities, costs, _player.position, person.position,
		Handover.REACH, icons)
''', '''	var paid := Handover.pay(_entities, costs, _player.position, person.position)
'''),
        cut('''## only the seeing of it, and nothing else starts until it is over. `made` is
## the picture of what comes back, and `icons` what the price is drawn as.
func _exchange(person: Villager, costs: Dictionary, made: Texture2D,
		icons: Variant = Handover.ICONS) -> void:
''', '''## only the seeing of it, and nothing else starts until it is over.
func _exchange(person: Villager, costs: Dictionary, kind: int) -> void:
'''),
        cut('''	await _exchange(person, costs, Toolkit.KINDS[kind]["icon"])
''', '''	await _exchange(person, costs, kind)
'''),
        cut('''		return
	# Somebody who comes to you for a building and has nothing to teach first:
	# who they are, and straight on to the building.
	if not row.has("teaches") and row.has("builds") and state < Folk.BUILDING:
		_commission(who, person)
'''),
        cut('''	if (row.has("teaches") or row.has("cooks")) and state >= Folk.TAUGHT \\
''', '''	if row.has("teaches") and state >= Folk.TAUGHT \\
'''),
        cut('''	_craft.dish_eaten.connect(_eat)
'''),
        cut('''	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
'''),
    ],
}
