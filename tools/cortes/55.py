# 55 - Sacos más grandes: Bruk cose sacos de lino (`Bag.SACKS`), uno para
# llevar quince de cada cosa y otro para veinte, pagados en lino y hierba; el
# límite de la bolsa pasa a ser `Bag.carry`, el del saco que llevas.

CUTS = {
    "scripts/bag.gd": [
        cut('''## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling. It is the bag he starts
## with: Bruk sews bigger ones (`SACKS`), and `carry` is what the one on his
## back holds.
const CARRY := 10
''', '''## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling.
const CARRY := 10
'''),
        cut('''const CARRY := 10

## The sacks Bruk sews (`Folk.KINDS`' `sacks`), one after the other: how much
## of each thing the new one holds, and its price in flax and herbs - his own
## field's, and each a full part of the bag before it (flax shares the herb's),
## so buying one is a bag of his stuff swapped for a bigger bag. A row on his
## bench past everything else (`SACK_ROW` + its number).
const SACKS := [
	{"name": "Saco de lino", "carry": 15, "costs": {&"flax": 5, &"herb": 5},
		"does": "Caben quince de cada cosa en vez de diez.",
		"icon": preload("res://assets/ui/icon_sack_15.png")},
	{"name": "Saco grande", "carry": 20, "costs": {&"flax": 8, &"herb": 7},
		"does": "Caben veinte de cada cosa.",
		"icon": preload("res://assets/ui/icon_sack_20.png")},
]
const SACK_ROW := 300

''', '''const CARRY := 10

'''),
        cut('''var masters := {}
## How many of Bruk's `SACKS` you have bought, and so how much of each thing
## fits on your back: every limit of the bag asks this, never `CARRY`.
var sacks := 0
var carry: int:
	get:
		return CARRY if sacks == 0 else SACKS[sacks - 1]["carry"]

''', '''var masters := {}

'''),
        cut('''func room(resource: StringName) -> int:
	return carry - load_of(resource)

''', '''func room(resource: StringName) -> int:
	return CARRY - load_of(resource)

'''),
        cut('''
## Puts finds in the bag, as many as fit (`carry` of each, like materials), and
## says how many went in.
''', '''
## Puts finds in the bag, as many as fit (`CARRY` of each, like materials), and
## says how many went in.
'''),
        cut('''func give_find(find: int, amount: int) -> int:
	var room := mini(amount, carry - finds.get(find, 0))
	if room > 0:
''', '''func give_find(find: int, amount: int) -> int:
	var room := mini(amount, CARRY - finds.get(find, 0))
	if room > 0:
'''),
        cut('''func give_seed(kind: int, amount: int) -> void:
	var room: int = carry - seeds.get(kind, 0)
	if room > 0:
''', '''func give_seed(kind: int, amount: int) -> void:
	var room: int = CARRY - seeds.get(kind, 0)
	if room > 0:
'''),
        cut('''func seeds_full(kind: int) -> bool:
	return seeds.get(kind, 0) >= carry

''', '''func seeds_full(kind: int) -> bool:
	return seeds.get(kind, 0) >= CARRY

'''),
        cut('''func give_harvest(kind: int, amount: int) -> void:
	var room: int = carry - harvest.get(kind, 0)
	if room > 0:
''', '''func give_harvest(kind: int, amount: int) -> void:
	var room: int = CARRY - harvest.get(kind, 0)
	if room > 0:
'''),
        cut('''		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks}

''', '''		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters}

'''),
        cut('''	masters = data.get("masters", {})
	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And obsidian, resin, flax and yew carried as finds are materials now, as
''', '''	masters = data.get("masters", {})
	# And obsidian, resin, flax and yew carried as finds are materials now, as
'''),
    ],
    "scripts/bench.gd": [
        cut('''## a teacher's tool, the master's version of it (`Toolkit.MASTERS`), keyed past
## those (`Toolkit.MASTER_ROW`); and at Bruk's, the next of his sacks
## (`Bag.SACKS`), past those (`Bag.SACK_ROW`).
##
''', '''## a teacher's tool, the master's version of it (`Toolkit.MASTERS`), keyed past
## those (`Toolkit.MASTER_ROW`).
##
'''),
        cut('''## also offers the master's version of their tool (`Toolkit.MASTERS`) until you
## have it (`masters`), priced partly in `finds`; one who `sacks` the next of
## `Bag.SACKS`, past the `sacks` you have.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
''', '''## also offers the master's version of their tool (`Toolkit.MASTERS`) until you
## have it (`masters`), priced partly in `finds`.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
'''),
        cut('''func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := Work.KINDS.keys(), finds := {}, masters := {}, sacks := 0) -> void:
	var row: Dictionary = Folk.KINDS[who]
''', '''func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := Work.KINDS.keys(), finds := {}, masters := {}) -> void:
	var row: Dictionary = Folk.KINDS[who]
'''),
        cut('''		kinds.append(Toolkit.MASTER_ROW + row["teaches"])
	if row.get("sacks", false) and sacks < Bag.SACKS.size():
		kinds.append(Bag.SACK_ROW + sacks)
	_finds = finds
''', '''		kinds.append(Toolkit.MASTER_ROW + row["teaches"])
	_finds = finds
'''),
        cut('''			_rows[kind][2].disabled = not short.is_empty()
			continue
		if kind >= Bag.SACK_ROW:
			var cost: Dictionary = Bag.SACKS[kind - Bag.SACK_ROW]["costs"]
			var lack := Bag.missing(stock, cost)
			_rows[kind][1].text = Bag.bill(cost) if lack.is_empty() \\
				else "%s (%s)" % [Bag.bill(cost), Bag.lacking(lack).to_lower()]
			_rows[kind][2].disabled = not lack.is_empty()
			continue
''', '''			_rows[kind][2].disabled = not short.is_empty()
			continue
'''),
        cut('''		icon.picture = Dish.ICONS[kind]
	elif kind >= Bag.SACK_ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Bag.SACKS[kind - Bag.SACK_ROW]["icon"]
	elif kind >= Toolkit.MASTER_ROW:
''', '''		icon.picture = Dish.ICONS[kind]
	elif kind >= Toolkit.MASTER_ROW:
'''),
        cut('''		title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
	elif kind >= Bag.SACK_ROW:
		title.text = Bag.SACKS[kind - Bag.SACK_ROW]["name"]
	elif kind >= Toolkit.MASTER_ROW:
''', '''		title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
	elif kind >= Toolkit.MASTER_ROW:
'''),
        cut('''	text.add_child(price)
	# A master's tool says what is better about it, which its name alone does
	# not, and so does a sack.
	if kind >= Toolkit.MASTER_ROW:
''', '''	text.add_child(price)
	# A master's tool says what is better about it, which its name alone does not.
	if kind >= Toolkit.MASTER_ROW:
'''),
        cut('''		var does := Label.new()
		does.text = Bag.SACKS[kind - Bag.SACK_ROW]["does"] if kind >= Bag.SACK_ROW \\
			else Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["does"]
		does.modulate = COST_TONE
''', '''		var does := Label.new()
		does.text = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["does"]
		does.modulate = COST_TONE
'''),
    ],
    "scripts/folk.gd": [
        cut('''	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE, "sacks": true,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
''', '''	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
'''),
    ],
    "scripts/main.gd": [
        cut('''		var bag := "%d/%d" % [_bag.carried[other], _bag.carry]
		if sharing.size() > 1:
			bag = str(_bag.carried[other]) if other != sharing[-1] \\
				else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), _bag.carry]
''', '''		var bag := "%d/%d" % [_bag.carried[other], Bag.CARRY]
		if sharing.size() > 1:
			bag = str(_bag.carried[other]) if other != sharing[-1] \\
				else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
'''),
        cut('''		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", _bag.carry, resource]])
	# The count that says the part is full: the last of those sharing it.
''', '''		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", Bag.CARRY, resource]])
	# The count that says the part is full: the last of those sharing it.
'''),
        cut('''func _full_of_find(find: int) -> bool:
	if _bag.finds.get(find, 0) < _bag.carry:
		return false
''', '''func _full_of_find(find: int) -> bool:
	if _bag.finds.get(find, 0) < Bag.CARRY:
		return false
'''),
        cut('''		_says.say([["No me cabe más %s en la bolsa." % Errand.KINDS[find]["name"],
			&"bag", _bag.carry, Errand.icon(find)]])
	return true
''', '''		_says.say([["No me cabe más %s en la bolsa." % Errand.KINDS[find]["name"],
			&"bag", Bag.CARRY, Errand.icon(find)]])
	return true
'''),
        cut('''		return
	if kind >= Bag.SACK_ROW:
		_make_sack(kind - Bag.SACK_ROW)
		return
	if kind >= Toolkit.MASTER_ROW:
''', '''		return
	if kind >= Toolkit.MASTER_ROW:
'''),
        cut('''	_says.say([[master["does"], master["icon"]]])


## Buys Bruk's next sack (`Bag.SACKS`): only the next one, only from him, and
## only if you can pay. Every count of the bag says the new size at once.
func _make_sack(sack: int) -> void:
	if _maker < 0 or not Folk.KINDS[_maker].get("sacks", false) or sack != _bag.sacks \\
			or sack >= Bag.SACKS.size() or not _bag.can_pay(Bag.SACKS[sack]["costs"]):
		return
	var row: Dictionary = Bag.SACKS[sack]
	_pay(row["costs"])
	_bag.sacks += 1
	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, row["costs"], row["icon"])
	_says.say([[row["does"], row["icon"]]])

''', '''	_says.say([[master["does"], master["icon"]]])

'''),
        cut('''	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works(),
		_bag.all_finds(), _bag.masters, _bag.sacks)

''', '''	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works(),
		_bag.all_finds(), _bag.masters)

'''),
        cut('''	_show_bear()
	var room: int = _bag.carry - _bag.carried.get(&"meat", 0)
	_bag.add(&"meat", Bear.MEAT)
''', '''	_show_bear()
	var room: int = Bag.CARRY - _bag.carried.get(&"meat", 0)
	_bag.add(&"meat", Bear.MEAT)
'''),
    ],
}
