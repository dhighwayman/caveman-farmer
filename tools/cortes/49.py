# 49 - Roble y obsidiana: dos materiales nuevos, cada uno en el mismo hueco de
# la bolsa que el suyo (el roble con la madera, la obsidiana con la piedra).

CUTS = {
    "scripts/bag.gd": [
        cut('''	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana"}
''',
            '''	&"fish": "pescado", &"meat": "carne"}
'''),
        drop("const SHARES", "func room", "func load_of", "func sharing"),
        cut('''## Material -> how many on your back. Always all of them, even at nought,
## because the HUD shows all of them.
var carried := {&"wood": 0, &"oak": 0, &"stone": 0, &"obsidian": 0, &"herb": 0,
	&"fish": 0, &"meat": 0}''',
            '''## Material -> how many on your back. Always all five, even at nought, because
## the HUD shows all five.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0, &"meat": 0}'''),
        cut('''	return resource != &"" and room(resource) <= 0''',
            '''	return resource != &"" and carried.get(resource, 0) >= CARRY'''),
        cut('''	carried[resource] += clampi(amount, 0, room(resource))''',
            '''	carried[resource] = mini(carried[resource] + amount, CARRY)'''),
        cut('''	# Games saved before oak and obsidian were materials have none of them: the
	# saved bag goes over the noughts, not in place of them.
	for resource: StringName in data["carried"]:
		carried[resource] = data["carried"][resource]
''',
            '''	carried = data["carried"]
'''),
        cut('''	# And obsidian carried as a find is the material now, as much as fits.
	if finds.has(Errand.OBSIDIAN):
		add(&"obsidian", finds[Errand.OBSIDIAN])
		finds.erase(Errand.OBSIDIAN)
''', ""),
    ],
    "scripts/main.gd": [
        cut('''## The corner's two counts of a material, the bag's and the stores', from the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
## and after the last of them, how full the part is: "6", then "2 = 8/10".
func _show_stock(resource: StringName) -> void:
	var sharing := _bag.sharing(resource)
	for other: StringName in sharing:
		var bag := "%d/%d" % [_bag.carried[other], Bag.CARRY]
		if sharing.size() > 1:
			bag = str(_bag.carried[other]) if other != sharing[-1] \\
				else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
		_hud.show_amount(other, bag, _bag.stored.get(other, 0))
''',
            '''## The corner's two counts of a material, the bag's and the stores', from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.carried[resource], Bag.CARRY,
		_bag.stored.get(resource, 0))
'''),
        cut('''	# The count that says the part is full: the last of those sharing it.
	_hud.deny_bag(_bag.sharing(resource)[-1])''',
            '''	_hud.deny_bag(resource)'''),
        drop("func _have_of"),
        cut('''		return _have_of(errand["find"]) >= errand["wants"]''',
            '''		return _bag.finds.get(errand["find"], 0) >= errand["wants"]'''),
        cut('''	var material: StringName = Errand.KINDS[kind].get("material", &"")
	if material != &"":
		_pay({material: many})
	else:
		_bag.finds[kind] -= many
		if _bag.finds[kind] <= 0:
			_bag.finds.erase(kind)
''',
            '''	_bag.finds[kind] -= many
	if _bag.finds[kind] <= 0:
		_bag.finds.erase(kind)
'''),
        cut('''"have": mini(_have_of(kind), wants)''',
            '''"have": mini(_bag.finds.get(kind, 0), wants)'''),
        cut('''else _full(prop.gives()):''', '''else _full(recipe["gives"]):'''),
    ],
    "scripts/hud.gd": [
        lines('	&"oak": $Panel/Box/Bag/Oak/Count,', '	&"obsidian": $Panel/Box/Bag/Obsidian/Count,',
              '	&"oak": $Panel/Box/Store/Oak/Count,', '	&"obsidian": $Panel/Box/Store/Obsidian/Count,'),
        cut('''## How much of something is in the bag, as `main.gd` words it, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
func show_amount(resource: StringName, bag: String, stored: int) -> void:
	if _bag[resource].text != bag:''',
            '''## How much of something is in the bag, out of `most`, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
func show_amount(resource: StringName, carried: int, most: int, stored: int) -> void:
	var bag := "%d/%d" % [carried, most]
	if _bag[resource].text != bag:'''),
    ],
    "scripts/craft_menu.gd": [
        lines('	&"oak": $Center/Panel/Box/Columns/Bag/Counters/Oak/Count,',
              '	&"obsidian": $Center/Panel/Box/Columns/Bag/Counters/Obsidian/Count,'),
        cut('''## What you carry of the errands' finds - the yew, resin and flax you
## gather, and a shell or antlers on your way to whoever asked. Not obsidian,
## which is a material and counted with them. Under him, three to a row: the
## bag's column is already the height of the screen.
func _build_finds() -> void:
	var finds := {}
	for kind: int in Errand.KINDS:
		if not Errand.KINDS[kind].has("material"):
			finds[kind] = Errand.KINDS[kind]
	_find_slots = _shelf("Hallazgos", finds, Errand.icons(),''',
            '''## What you carry of the errands' finds - the yew, resin, flax and obsidian
## you gather, and a shell or antlers on your way to whoever asked. Under
## him, three to a row: the bag's column is already the height of the screen.
func _build_finds() -> void:
	_find_slots = _shelf("Hallazgos", Errand.KINDS, Errand.icons(),'''),
    ],
    "scripts/handover.gd": [
        lines('	&"oak": preload("res://assets/ui/icon_oak.png"),',
              '	&"obsidian": preload("res://assets/ui/icon_obsidian.png"),'),
    ],
    "scripts/house.gd": [
        cut('''"stores": [&"wood", &"oak"]},''', '''"stores": [&"wood"]},'''),
        cut('''"stores": [&"stone", &"obsidian"]},''', '''"stores": [&"stone"]},'''),
    ],
    "scripts/harvestable.gd": [
        cut('''## grows back), and an outcrop of obsidian worn away. The first three hand over
## their find (`find`) instead of a material, a little at a time; obsidian is a
## material, like the stone it shares the bag with (`Bag.SHARES`).''',
            '''## grows back), and an outcrop of obsidian worn away. Each hands over its find
## (`find`) instead of a material, a little at a time.'''),
        cut('''		"gives": &"obsidian", "amount": 1, "becomes": GONE, "after": 0.0,''',
            '''		"gives": &"", "find": Errand.OBSIDIAN, "amount": 1, "becomes": GONE, "after": 0.0,'''),
        cut('''## `gives`, on a row, is what it hands over instead of its kind's `gives`: the
## oak is a broadleaf to fell, but it is oak that comes off it, and off its stump.
##
''', ""),
        cut('''	{"idle": 9, "hit": 9, "fall": 9, "gives": &"oak"},  # oak''',
            '''	{"idle": 9, "hit": 9, "fall": 9},  # oak'''),
        cut('''	{"idle": 1, "hit": 0, "fall": 0, "gives": &"oak"},  # oak stump''',
            '''	{"idle": 1, "hit": 0, "fall": 0},  # oak stump'''),
        cut('''		gathered.emit(gives(), recipe["amount"] * times)''',
            '''		gathered.emit(recipe["gives"], recipe["amount"] * times)'''),
        drop("func gives"),
    ],
    "scripts/errand.gd": [
        cut('''## master's tool is paid for out of it and then out of the bag. One of them is
## a `material` besides: obsidian is mined into the bag like stone, so its
## errand counts and hands over the material, not a find.''',
            '''## master's tool is paid for out of it and then out of the bag.'''),
        lines('		"material": &"obsidian",'),
    ],
    "scripts/toolkit.gd": [
        cut('''	AXE: {"name": "Hacha de obsidiana", "costs": {&"wood": 4, &"stone": 4, &"obsidian": 1},
		"finds": {Errand.YEW: 1},''',
            '''	AXE: {"name": "Hacha de obsidiana", "costs": {&"wood": 4, &"stone": 4},
		"finds": {Errand.OBSIDIAN: 1, Errand.YEW: 1},'''),
        cut('''	SPEAR: {"name": "Lanza de obsidiana", "costs": {&"wood": 3, &"stone": 2, &"obsidian": 1},
		"finds": {Errand.ANTLERS: 1},''',
            '''	SPEAR: {"name": "Lanza de obsidiana", "costs": {&"wood": 3, &"stone": 2},
		"finds": {Errand.OBSIDIAN: 1, Errand.ANTLERS: 1},'''),
    ],
    "scripts/bubble.gd": [
        cut('''&"store", &"fist", &"oak", &"obsidian"]''', '''&"store", &"fist"]'''),
    ],
    "scenes/hud.tscn": [
        node("Oak", "Panel/Box/Bag"), node("Obsidian", "Panel/Box/Bag"),
        node("Oak", "Panel/Box/Store"), node("Obsidian", "Panel/Box/Store"),
        ext("15_oak"), ext("16_obsidian"),
    ],
    "scenes/craft_menu.tscn": [
        node("Oak", "Center/Panel/Box/Columns/Bag/Counters"),
        node("Obsidian", "Center/Panel/Box/Columns/Bag/Counters"),
        ext("13_oak"), ext("14_obsidian"),
    ],
}
