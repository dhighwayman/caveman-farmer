# 62 - Una hilera en la mochila: la cosecha, los platos y las obras van en una
# sola fila de 10 huecos del inventario, cada hueco una pila de hasta 10. Sin
# hueco, la cosecha deja lo que sobra en el campo, y ni el cocinero ni Ruma te
# hacen algo que no te cabe.

CUTS = {
    "scripts/bag.gd": [
        cut('''var sowing := Crop.NONE
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. In the bag as far as the inventory's row has
## room (`row_room`); put away, it goes in the cantina's pots, `harvest_store`,
## which cooking takes from too.
var harvest := {}
var harvest_store := {}
''',
            '''var sowing := Crop.NONE
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. At most `carry` of each in the bag, like seed;
## the rest goes in the cantina's pots, `harvest_store`, which cooking takes from too.
var harvest := {}
var harvest_store := {}
'''),
        cut('''## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3
## The inventory's row (`row`): `ROW` places, each a stack of at most `STACK` of
## one thing - a crop, a dish, a work. Out of places, nothing more is taken:
## a harvest leaves the rest in the field, and the cook or Ruma will not make
## you something you have no room for.
const ROW := 10
const STACK := 10
const ROW_CROP := 0
const ROW_DISH := 1
const ROW_WORK := 2
## A dish in your hands, to eat: `eating` says which.
const DISH := -4
''',
            '''## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3
## A dish in your hands, to eat: `eating` says which.
const DISH := -4
'''),
        cut('''

## Into the bag, as much of a harvest as the row has room for; the rest is
## left in the field.
func give_harvest(kind: int, amount: int) -> void:
	var fits := mini(amount, row_room(ROW_CROP, kind))
	if fits > 0:
		harvest[kind] = harvest.get(kind, 0) + fits


## What the inventory's row holds, what by what: the crops, the dishes, the
## works - everything carried that is not a material, a seed, a tool or a find.
func _row_of(what: int) -> Dictionary:
	match what:
		ROW_DISH:
			return dishes
		ROW_WORK:
			return works
	return harvest


## The row as it stands, a place each: `[what, kind, how many]`, at most
## `STACK` in a place - the crops, then the dishes, then the works, each kind
## in table order and its full stacks first.
func row() -> Array:
	var out := []
	for what: int in [ROW_CROP, ROW_DISH, ROW_WORK]:
		var have := _row_of(what)
		var kinds := have.keys()
		kinds.sort()
		for kind: int in kinds:
			var left: int = have[kind]
			while left > 0:
				out.append([what, kind, mini(left, STACK)])
				left -= STACK
	return out


## How many more of something fit in the row: what its last stack still takes,
## and a stack's worth for every empty place.
func row_room(what: int, kind: int) -> int:
	var have: int = _row_of(what).get(kind, 0)
	return (STACK - have % STACK) % STACK + (ROW - row().size()) * STACK


''',
            '''

## Into the bag, as much of a harvest as fits.
func give_harvest(kind: int, amount: int) -> void:
	var room: int = carry - harvest.get(kind, 0)
	if room > 0:
		harvest[kind] = harvest.get(kind, 0) + mini(amount, room)


'''),
    ],
    "scripts/main.gd": [
        cut('''func _take_down(cell: Vector2i) -> void:
	var work: Work = _placed.get(cell)
	if not work or _row_full(Bag.ROW_WORK, work.kind) \\
			or not _player.act(Toolkit.KINDS[Toolkit.AXE]["acts"]):
		return
	await _player.action_hit
''',
            '''func _take_down(cell: Vector2i) -> void:
	var work: Work = _placed.get(cell)
	if not work or not _player.act(Toolkit.KINDS[Toolkit.AXE]["acts"]):
		return
	await _player.action_hit
'''),
        cut('''func _cook(kind: int) -> void:
	var costs: Dictionary = Dish.KINDS[kind]["costs"]
	if not Bag.enough(_bag.all_harvest(), costs) or _row_full(Bag.ROW_DISH, kind):
		return
	_bag.take_harvest(costs)
''',
            '''func _cook(kind: int) -> void:
	var costs: Dictionary = Dish.KINDS[kind]["costs"]
	if not Bag.enough(_bag.all_harvest(), costs):
		return
	_bag.take_harvest(costs)
'''),
        cut('''

## Whether the inventory's row has no room for one more of this (`Bag.row_room`),
## and if so, says so - after closing the bench, which stops the world and
## with it the balloon.
func _row_full(what: int, kind: int) -> bool:
	if _bag.row_room(what, kind) > 0:
		return false
	if _bench.visible:
		_bench.close()
	_hud.deny_materials()
	if not _says.busy():
		_says.say([["No me cabe nada más en la mochila: tiene %d huecos." % Bag.ROW, &"bag", &"full"]])
	return true


## Ruma makes one of his works: paid like a tool, handed over like one, and
## into the bag (`Bag.works`) to be set down from the inventory.
''',
            '''

## Ruma makes one of his works: paid like a tool, handed over like one, and
## into the bag (`Bag.works`) to be set down from the inventory.
'''),
        cut('''	var costs: Dictionary = Work.KINDS[kind]["costs"]
	if _maker < 0 or not Folk.KINDS[_maker].has("invents") or not _bag.can_pay(costs) \\
			or _offered_works().has(kind) or _row_full(Bag.ROW_WORK, kind):
		return
	_pay(costs)
''',
            '''	var costs: Dictionary = Work.KINDS[kind]["costs"]
	if _maker < 0 or not Folk.KINDS[_maker].has("invents") or not _bag.can_pay(costs) \\
			or _offered_works().has(kind):
		return
	_pay(costs)
'''),
        cut('''	var missions := _missions()
	_craft.show_state(_bag.carried, _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.row(),
		_bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store,
		_bag.eating if _bag.held == Bag.DISH else -1, _bag.known)
''',
            '''	var missions := _missions()
	_craft.show_state(_bag.carried, _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.harvest, _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store,
		_bag.eating if _bag.held == Bag.DISH else -1, _bag.known)
'''),
    ],
    "scripts/craft_menu.gd": [
        cut('''var _seed_slots := {}  # Crop kind -> ToolSlot
var _seed_title: Label
## The row (`Bag.row`): `Bag.ROW` boxes, and what is in each as it was last
## shown, `[what, kind, how many]`, for a click to know what it took up.
var _row_slots: Array[ToolSlot] = []
var _row := []
## Over the row: "Mochila", and what is in the cantina's pots after it, the
## way a material has its store after its count.
var _row_title: Label
var _find_slots := {}  # Errand kind -> ToolSlot
## Material -> a label after its count: how much of it is kept in a store.
''',
            '''var _seed_slots := {}  # Crop kind -> ToolSlot
var _seed_title: Label
var _harvest_slots := {}  # Crop kind -> ToolSlot
## Over the crops: "Cosecha", and what is in the cantina's pots after it, the
## way a material has its store after its count.
var _harvest_title: Label
var _dish_slots := {}  # Dish kind -> ToolSlot
var _work_slots := {}  # Work kind -> ToolSlot
var _find_slots := {}  # Errand kind -> ToolSlot
## Material -> a label after its count: how much of it is kept in a store.
'''),
        cut('''		_kept[resource] = kept
	_build_seeds()
	_build_row()
	_build_finds()
	_build_missions()
''',
            '''		_kept[resource] = kept
	_build_seeds()
	_build_harvest()
	_build_works()
	_build_finds()
	_build_missions()
'''),
        cut('''func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], row := [], placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}, eating := -1,
		known := {}) -> void:
''',
            '''func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}, eating := -1,
		known := {}) -> void:
'''),
        cut('''	if sacks > 0:
		_seed_title.text += " +%d en el granero" % sacks
	# The row: each place its stack, framed in gold when it is the dish or the
	# work in your hands; the empty places empty.
	_row = row
	for i in _row_slots.size():
		var slot := _row_slots[i]
		if i >= row.size():
			slot.picture = null
			slot.tooltip_text = ""
			slot.show_tool(0, false)
			continue
		var what: int = row[i][0]
		var kind: int = row[i][1]
		slot.picture = _row_picture(what, kind)
		slot.tooltip_text = _row_name(what, kind)
		slot.show_tool(row[i][2], what == Bag.ROW_DISH and kind == eating
			or what == Bag.ROW_WORK and kind == placing)
	var pots: int = potted.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	_row_title.text = "Mochila (%d de %d)" % [row.size(), Bag.ROW]
	if pots > 0:
		_row_title.text += " +%d en la cantina" % pots
	for kind in _find_slots:
		_find_slots[kind].show_tool(finds.get(kind, 0), false)
''',
            '''	if sacks > 0:
		_seed_title.text += " +%d en el granero" % sacks
	for kind in _harvest_slots:
		_harvest_slots[kind].show_tool(harvest.get(kind, 0), false)
	var pots: int = potted.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	_harvest_title.text = "Cosecha +%d en la cantina" % pots if pots > 0 else "Cosecha"
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), kind == eating)
	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
	for kind in _find_slots:
		_find_slots[kind].show_tool(finds.get(kind, 0), false)
'''),
        cut('''

## Everything you carry that is not a material, a seed or a tool, in one row
## of `Bag.ROW` places, a stack of up to `Bag.STACK` in each: the crops the
## field gave, the dishes the cook made, the works Ruma made. Clicking a dish
## or a work puts it in your hands and in the quick bar's last slot, and shuts
## the inventory, so the next thing you see is where it goes; a dish is the one
## way to get your strength back without a night's sleep. Clicking a crop does
## nothing, because a crop is for the cook.
func _build_row() -> void:
	_row_title = Label.new()
	_bag.add_child(_row_title)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	for i in Bag.ROW:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.PICTURE
		slot.keyed = false
		slot.picked.connect(func(_kind: int) -> void: _row_picked(i))
		shelf.add_child(slot)
		_row_slots.append(slot)
	_bag.add_child(shelf)


func _row_picked(place: int) -> void:
	if place >= _row.size():
		return
	match _row[place][0]:
		Bag.ROW_DISH:
			dish_picked.emit(_row[place][1])
		Bag.ROW_WORK:
			work_picked.emit(_row[place][1])
		_:
			return
	close()


static func _row_picture(what: int, kind: int) -> Texture2D:
	match what:
		Bag.ROW_DISH:
			return Dish.ICONS[kind]
		Bag.ROW_WORK:
			return Work.icon(kind)
	return Dish.CROP_ICONS[kind]


static func _row_name(what: int, kind: int) -> String:
	match what:
		Bag.ROW_DISH:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
		Bag.ROW_WORK:
			return Work.KINDS[kind]["name"]
	return Crop.KINDS[kind]["name"]


''',
            '''

## What the field gave besides its seed, and what the cook made of it: two more
## shelves of the same boxes, a picture each and how many under it. Clicking a
## dish puts it in your hands and in the quick bar's last slot, to eat - the
## one way to get your strength back without a night's sleep - and clicking a
## crop does nothing, because a crop is for the cook.
func _build_harvest() -> void:
	_harvest_slots = _shelf("Cosecha", Crop.KINDS, Dish.CROP_ICONS,
		func(kind: int) -> String: return Crop.KINDS[kind]["name"])
	# The title `_shelf` has just put in, before the shelf.
	_harvest_title = _bag.get_child(_bag.get_child_count() - 2)
	_dish_slots = _shelf("Platos (clic para llevar)", Dish.KINDS, Dish.ICONS,
		func(kind: int) -> String:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]])
	for kind: int in _dish_slots:
		_dish_slots[kind].picked.connect(func(picked: int) -> void:
			dish_picked.emit(picked)
			close())


## What Ruma taught you to make: a box each, framed in gold when it is the one
## in your hands. Clicking one takes it in hand and shuts the inventory, so the
## next thing you see is where it would go.
func _build_works() -> void:
	_work_slots = _shelf("Obras (clic para llevar)", Work.KINDS, Work.icons(),
		func(kind: int) -> String: return Work.KINDS[kind]["name"])
	for kind: int in _work_slots:
		_work_slots[kind].picked.connect(func(picked: int) -> void:
			work_picked.emit(picked)
			close())


'''),
    ],
    "scripts/tool_slot.gd": [
        cut('''			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			# An empty place in the inventory's row has no picture.
			if picture:
				_draw_picture(box, faint)
		SEED:
			# The quick bar's last slot holds a dish or a work as a picture.
''',
            '''			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			_draw_picture(box, faint)
		SEED:
			# The quick bar's last slot holds a dish or a work as a picture.
'''),
    ],
}
