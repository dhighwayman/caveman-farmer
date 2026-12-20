# 47 - Roble y obsidiana: dos materiales nuevos, cada uno en el mismo hueco de
# la bolsa que el suyo (el roble con la madera, la obsidiana con la piedra).

# 47 - Almacenes de varias cosas: el que guarda dos cosas enseña dos montones,
# cada uno tan lleno como esté (el roble junto a la leña, la obsidiana junto a
# los bloques, la hierba junto a los sacos de semilla).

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
        cut('''## How much a building's store holds of each thing it keeps, for its heaps.
func _heap_of(building: House) -> Dictionary:
	var out := {}
	for keeps: StringName in building.row()["stores"]:
		out[keeps] = _bag.kept(keeps)
	return out''',
            '''## How much a building's store holds, everything it keeps together.
func _heap_of(building: House) -> int:
	return (building.row()["stores"] as Array).reduce(
		func(sum: int, keeps: StringName) -> int: return sum + _bag.kept(keeps), 0)'''),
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
        node("Oak", "Panel/Box/Bag"),
        node("Obsidian", "Panel/Box/Bag"),
        node("Oak", "Panel/Box/Store"),
        node("Obsidian", "Panel/Box/Store"),
        ext("15_oak"),
        ext("16_obsidian"),
    ],
    "scenes/craft_menu.tscn": [
        node("Oak", "Center/Panel/Box/Columns/Bag/Counters"),
        node("Obsidian", "Center/Panel/Box/Columns/Bag/Counters"),
        ext("13_oak"),
        ext("14_obsidian"),
    ],
    "scripts/interior.gd": [
        cut('''##
## A store that keeps more than one thing shows each: `heap` is the first of its
## building's `stores`, and `piles` the rest, material -> its picture (`art`, at
## the same three levels) and where it goes (`at`), a patch of bare floor beside
## the heap with the pile inpainted on it - so its bare level is the room
## itself. The pile's patch is furniture too, in `blocks`.
const ROOMS := {''', '''const ROOMS := {'''),
        cut('''			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(70, 130, 46, 28)],''',
            '''			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],'''),
        cut('''		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)}}},''',
            '''		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76)},'''),
        cut('''			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28)],''',
            '''			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],'''),
        cut('''		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)}}},''',
            '''		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36)},'''),
        cut('''			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30)],''',
            '''			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74)],'''),
        cut('''		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)}}},''',
            '''		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36)},'''),
        cut('''## How full each heap looks, material -> an index into its picture's levels,
## and the ones they are turning from, faded out as `_settle` goes from 0 to 1.
var _level := {}
var _was := {}''',
            '''## How full the heap looks: an index into `heap`'s levels, and the one it is
## turning from, faded out as `_settle` goes from 0 to 1.
var _level := -1
var _was := -1'''),
        cut('''## Shows each heap as full as `amounts` (material -> how many) says: bare at
## nothing, piled up from a bag's worth (`Bag.CARRY`), a little in between.
## `settle` drops what changed in, for something just put away; without it, as
## when you walk in, it is simply there.
func fill(amounts: Dictionary, settle := true) -> void:
	var was := {}
	for keeps: StringName in heaps():
		var amount: int = amounts.get(keeps, 0)
		var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.CARRY else 1)
		if level != _level.get(keeps, -1):
			was[keeps] = _level.get(keeps, -1) if settle else -1
			_level[keeps] = level
	if was.is_empty():
		return
	_was = was
	_settle = 0.0 if settle and was.values().any(func(level: int) -> bool: return level >= 0) \\
		else 1.0''',
            '''## Shows the heap as full as `amount` is: bare at nothing, piled up from a
## bag's worth (`Bag.CARRY`), a little in between. `settle` drops the new heap
## in, for something just put away; without it, as when you walk in, it is
## simply there.
func fill(amount: int, settle := true) -> void:
	if not ROOMS[kind].has("heap"):
		return
	var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.CARRY else 1)
	if level == _level:
		return
	_was = _level if settle else -1
	_level = level
	_settle = 0.0 if settle and _was >= 0 else 1.0'''),
        drop("func heaps"),
        cut('''	var store: Rect2 = ROOMS[kind]["store"]
	var heaps := heaps()
	for keeps: StringName in heaps:
		if not _level.has(keeps):
			continue
		var heap: Texture2D = heaps[keeps]["art"]
		var at: Vector2 = heaps[keeps]["at"]
		var size := Vector2(heap.get_width() / float(HEAP_LEVELS), heap.get_height())
		var level: int = _level[keeps]
		var turning: bool = _settle < 1.0 and _was.get(keeps, -1) >= 0
		if turning:
			draw_texture_rect_region(heap, Rect2(at, size),
				Rect2(Vector2(size.x * _was[keeps], 0), size))
		var falls := DROP * (1.0 - _settle) if turning else 0.0
		draw_texture_rect_region(heap, Rect2(at + Vector2(0, -falls), size),
			Rect2(Vector2(size.x * level, 0), size), Color(1, 1, 1, _settle if turning else 1.0))
		if not store_lit:
			continue
		# Lit: the store's own corner of the main heap, and a pile whole.
		var lit := store if keeps == heaps.keys()[0] else Rect2(at, size)
		draw_texture_rect_region(heap, lit,
			Rect2(lit.position - at + Vector2(size.x * level, 0), lit.size), Harvestable.LIT)
	if heaps.is_empty() and store_lit:
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)''',
            '''	var store: Rect2 = ROOMS[kind]["store"]
	if _level >= 0:
		var heap: Texture2D = ROOMS[kind]["heap"]
		var at: Vector2 = ROOMS[kind]["heap_at"]
		var size := Vector2(heap.get_width() / float(HEAP_LEVELS), heap.get_height())
		if _was >= 0 and _settle < 1.0:
			draw_texture_rect_region(heap, Rect2(at, size), Rect2(Vector2(size.x * _was, 0), size))
		draw_texture_rect_region(heap, Rect2(at + Vector2(0, -DROP * (1.0 - _settle)), size),
			Rect2(Vector2(size.x * _level, 0), size), Color(1, 1, 1, _settle))
		if store_lit:
			draw_texture_rect_region(heap, store,
				Rect2(store.position - at + Vector2(size.x * _level, 0), store.size), Harvestable.LIT)
	elif store_lit:
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)'''),
    ],
}
