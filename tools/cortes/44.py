# 44 - Tejos, resina, lino y obsidiana: cuatro de los hallazgos de los encargos
# crecen también en el mundo, se trabajan como cualquier cosa y se acumulan.

CUTS = {
    "scripts/harvestable.gd": [
        cut('''signal gathered(resource: StringName, amount: int)
## The same for one of the errands' finds (`Errand.KINDS`), which is a kind
## number rather than a material: the row's `find` column.
signal found(find: int, amount: int)
## Emitted when it turns into something else - a tree into a log, a stripped bush
''',
            '''signal gathered(resource: StringName, amount: int)
## Emitted when it turns into something else - a tree into a log, a stripped bush
'''),
        cut('''const STUMP := 6
## The four finds that grow in the world as well as turning up on an errand:
## a yew felled for its wood, a pine bled of its resin (and the pine it is
## until the resin is back), flax pulled up (and the stubble it leaves, which
## grows back), and an outcrop of obsidian worn away. Each hands over its find
## (`find`) instead of a material, a little at a time.
const YEW := 7
const RESIN := 8
const BLED := 9
const FLAX := 10
const PICKED_FLAX := 11
const OBSIDIAN := 12

''',
            '''const STUMP := 6

'''),
        cut('''## without making it the best source of timber in the world.
##
## A row with `find` hands over one of the errands' finds instead of `gives`
## (`found`), and `like` is the kind a tool takes it for - the axe fells a yew
## as it fells any tree.
##
''',
            '''## without making it the best source of timber in the world.
##
'''),
        cut('''		"solid": false, "girth": 0.0, "looks": [3, 9, 10], "chips": Puff.NONE},
	YEW: {"verb": "Talar tejo", "like": TREE, "hits": 3, "energy": 5, "action": Player.SWING,
		"gives": &"", "find": Errand.YEW, "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [11], "chips": Puff.WOOD},
	RESIN: {"verb": "Sacar resina", "hits": 3, "energy": 2, "action": Player.PICK,
		"gives": &"", "find": Errand.RESIN, "amount": 1, "becomes": BLED, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [12], "chips": Puff.NONE},
	BLED: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": RESIN, "after": Clock.DAY,
		"solid": true, "girth": 7.0, "looks": [1], "chips": Puff.NONE},
	FLAX: {"verb": "Arrancar lino", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"", "find": Errand.FLAX, "amount": 2, "becomes": PICKED_FLAX, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [13], "chips": Puff.NONE},
	PICKED_FLAX: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": FLAX, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	OBSIDIAN: {"verb": "Picar obsidiana", "like": ORE, "hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"", "find": Errand.OBSIDIAN, "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": true, "girth": 9.0, "looks": [14], "chips": Puff.STONE},
}
''',
            '''		"solid": false, "girth": 0.0, "looks": [3, 9, 10], "chips": Puff.NONE},
}
'''),
        cut('''	{"idle": 1, "hit": 0, "fall": 0},  # oak stump
	{"idle": 9, "hit": 9, "fall": 9},  # yew
	{"idle": 9, "hit": 9, "fall": 0},  # pine weeping resin
	{"idle": 9, "hit": 0, "fall": 0},  # flax in flower
	{"idle": 1, "hit": 9, "fall": 0, "worn": 3},  # obsidian, cracked, split, rubble
]
''',
            '''	{"idle": 1, "hit": 0, "fall": 0},  # oak stump
]
'''),
        cut('''	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0 and recipe.has("find"):
		found.emit(recipe["find"], recipe["amount"] * times)
	elif recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"] * times)
''',
            '''	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"] * times)
'''),
    ],
    "scripts/world.gd": [
        cut('''		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2, Harvestable.YEW: 1, Harvestable.RESIN: 1},
		"step": &"paso_hierba", "music": &"bosque",
''',
            '''		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2},
		"step": &"paso_hierba", "music": &"bosque",
'''),
        cut('''		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6, Harvestable.OBSIDIAN: 1},
		"step": &"paso_piedra", "music": &"piedra",
''',
            '''		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6},
		"step": &"paso_piedra", "music": &"piedra",
'''),
        cut('''		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3, Harvestable.RESIN: 2},
		"step": &"paso_piedra", "music": &"piedra",
''',
            '''		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3},
		"step": &"paso_piedra", "music": &"piedra",
'''),
        cut('''		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1, Harvestable.OBSIDIAN: 2},
		"step": &"paso_piedra", "music": &"piedra",
''',
            '''		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra", "music": &"piedra",
'''),
        cut('''		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2, Harvestable.FLAX: 2},
		"step": &"paso_hierba", "music": &"llanura",
''',
            '''		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2},
		"step": &"paso_hierba", "music": &"llanura",
'''),
        cut('''		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6, Harvestable.FLAX: 3},
		"step": &"paso_hierba", "music": &"bosque",
''',
            '''		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6},
		"step": &"paso_hierba", "music": &"bosque",
'''),
    ],
    "scripts/errand.gd": [
        cut('''	YEW: {"name": "madera de tejo", "zones": [World.BOSQUE], "far": 30,
		"acts": Player.SWING, "verb": "Arrancar tejo", "grows": Harvestable.YEW, "wants": 3,
		"asks": "En el bosque quedan tejos viejos, de madera roja y dura: con ella el clan hacía sus mejores arcos. Tala uno y tráeme tres trozos.",
		"thanks": "¡Tejo! Hacía años que no tenía uno en las manos. Dura como la piedra: con ella haré cosas que ni te imaginas."},
	OBSIDIAN: {"name": "obsidiana", "zones": [World.PARAMO, World.CANTERA], "far": 30,
		"acts": Player.PICK, "verb": "Coger obsidiana", "grows": Harvestable.OBSIDIAN, "wants": 3,
		"asks": "Lejos hay rocas negras que brillan como el agua de noche: obsidiana. Corta más que cualquier piedra. Pícala y tráeme tres trozos.",
		"thanks": "¡Obsidiana! Mira cómo brilla. Mi maestra decía que es fuego del fondo de la tierra, enfriado."},
	FLAX: {"name": "lino", "zones": [World.MARISMA, World.CIENAGA], "far": 30,
		"acts": Player.PICK, "verb": "Arrancar lino", "grows": Harvestable.FLAX, "wants": 4,
		"asks": "En la marisma crece el lino, de flor azul. El clan vestía con sus fibras y trenzaba cuerdas con sus tallos. Tráeme cuatro manojos.",
		"thanks": "¡Lino! Con estas fibras tejeremos como antes. El próximo invierno nadie tiritará."},
''',
            '''	YEW: {"name": "madera de tejo", "zones": [World.BOSQUE], "far": 30,
		"acts": Player.SWING, "verb": "Arrancar tejo",
		"asks": "En el bosque hay tejos viejos, de madera dura y roja. Tráeme un trozo y veré qué puedo hacer con ella.",
		"thanks": "¡Tejo! Hacía años que no tenía uno en las manos. Dura como la piedra: con ella haré cosas que ni te imaginas."},
	OBSIDIAN: {"name": "obsidiana", "zones": [World.PARAMO, World.CANTERA], "far": 30,
		"acts": Player.PICK, "verb": "Coger obsidiana",
		"asks": "Lejos hay una piedra negra que brilla como el agua: obsidiana. Corta más que cualquier otra. Tráeme un trozo.",
		"thanks": "¡Obsidiana! Mira cómo brilla. Mi maestra decía que es fuego del fondo de la tierra, enfriado."},
	FLAX: {"name": "lino", "zones": [World.MARISMA, World.CIENAGA], "far": 30,
		"acts": Player.PICK, "verb": "Arrancar lino",
		"asks": "En la marisma crece el lino, de flor azul. Con sus tallos se hacen cuerdas. Tráeme un manojo.",
		"thanks": "¡Lino! Con estas fibras tejeremos como antes. El próximo invierno nadie tiritará."},
'''),
        cut('''	RESIN: {"name": "resina", "zones": [World.CUMBRES, World.BOSQUE], "far": 30,
		"acts": Player.PICK, "verb": "Coger resina", "grows": Harvestable.RESIN, "wants": 3,
		"asks": "Algunos pinos lloran resina dorada. Arde despacio y lo pega todo: es el secreto de una buena antorcha. Tráeme tres pellas.",
		"thanks": "¡Resina! Con esto el fuego dura más, y las cosas se quedan donde las pongo."},
''',
            '''	RESIN: {"name": "resina", "zones": [World.CUMBRES, World.BOSQUE], "far": 30,
		"acts": Player.PICK, "verb": "Coger resina",
		"asks": "Algunos pinos lloran resina dorada. Arde despacio y pega. Tráeme un poco.",
		"thanks": "¡Resina! Con esto el fuego dura más, y las cosas se quedan donde las pongo."},
'''),
        cut('''const TRIES := 4000
const GROWN_TRIES := 4
const REACH := 40.0
''',
            '''const TRIES := 4000
const REACH := 40.0
'''),
        cut('''## open ground with nothing growing on it and no path, far enough from where
## you woke to be a walk, with open ground round it to stand on - or, for a
## find that `grows`, one of them growing there. Random, so every errand is
## somewhere new; `NOWHERE` if nothing fits.
static func spot(kind: int, rng: RandomNumberGenerator) -> Vector2i:
	var row: Dictionary = KINDS[kind]
	# One growing is rarer than open ground, so it is given more tries.
	for i in TRIES * (GROWN_TRIES if row.has("grows") else 1):
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
''',
            '''## open ground with nothing growing on it and no path, far enough from where
## you woke to be a walk, with open ground round it to stand on. Random, so
## every errand is somewhere new; `NOWHERE` if nothing fits.
static func spot(kind: int, rng: RandomNumberGenerator) -> Vector2i:
	var row: Dictionary = KINDS[kind]
	for i in TRIES:
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
'''),
        cut('''			continue
		if not World.zone_at(cell) in row["zones"] \\
				or not (row.has("grows") or World.walkable(cell)):
			continue
		if row.has("grows"):
			# One of them growing, with ground beside it to work it from.
			if World.prop_at(cell) == row["grows"] and World.SIDES.any(
					func(side: Vector2i) -> bool: return World.walkable(cell + side)):
				return cell
			continue
''',
            '''			continue
		if not World.zone_at(cell) in row["zones"] or not World.walkable(cell):
			continue
'''),
    ],
    "scripts/bag.gd": [
        cut('''		return Toolkit.NONE
	# A yew is felled like any tree and obsidian broken like any rock: the
	# row's `like` is what the tool knows it as.
	var like: int = Harvestable.KINDS.get(prop_kind, {}).get("like", prop_kind)
	return held if Toolkit.KINDS[held]["helps"] == like else Toolkit.NONE


## Every find there is to pay with: what the villagers kept of your errands
## and what you carry.
func all_finds() -> Dictionary:
	var out := finds_given.duplicate()
	for find: int in finds:
		out[find] = out.get(find, 0) + finds[find]
	return out


## Puts finds in the bag, as many as fit (`CARRY` of each, like materials), and
## says how many went in.
func give_find(find: int, amount: int) -> int:
	var room := mini(amount, CARRY - finds.get(find, 0))
	if room > 0:
		finds[find] = finds.get(find, 0) + room
	return maxi(room, 0)

''',
            '''		return Toolkit.NONE
	return held if Toolkit.KINDS[held]["helps"] == prop_kind else Toolkit.NONE

'''),
        cut('''## A master's tool, paid for: it takes the plain one's slot for good, and its
## finds are what the villagers kept of your errands, used up, and then what
## you carry of them.
func make_master(kind: int) -> void:
''',
            '''## A master's tool, paid for: it takes the plain one's slot for good, and its
## finds are what the villagers kept of your errands, used up.
func make_master(kind: int) -> void:
'''),
        cut('''	for find: int in finds_cost:
		var owed: int = finds_cost[find]
		for pile: Dictionary in [finds_given, finds]:
			var spent := mini(owed, pile.get(find, 0))
			owed -= spent
			pile[find] = pile.get(find, 0) - spent
			if pile[find] <= 0:
				pile.erase(find)
	masters[kind] = true
''',
            '''	for find: int in finds_cost:
		finds_given[find] -= finds_cost[find]
		if finds_given[find] <= 0:
			finds_given.erase(find)
	masters[kind] = true
'''),
    ],
    "scripts/craft_menu.gd": [
        cut('''@onready var _columns: Control = $Center/Panel/Box/Columns
@onready var _who: VBoxContainer = $Center/Panel/Box/Columns/Who

''',
            '''@onready var _columns: Control = $Center/Panel/Box/Columns

'''),
        cut('''var _work_slots := {}  # Work kind -> ToolSlot
var _find_slots := {}  # Errand kind -> ToolSlot
var _was_focused: Control = null
''',
            '''var _work_slots := {}  # Work kind -> ToolSlot
var _was_focused: Control = null
'''),
        cut('''	_build_works()
	_build_finds()
	_build_missions()
''',
            '''	_build_works()
	_build_missions()
'''),
        cut('''		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}) -> void:
	_show_missions(missions)
''',
            '''		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1) -> void:
	_show_missions(missions)
'''),
        cut('''		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
	for kind in _find_slots:
		_find_slots[kind].show_tool(finds.get(kind, 0), false)

''',
            '''		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)

'''),
        cut('''
## What you carry of the errands' finds - the yew, resin, flax and obsidian
## you gather, and a shell or antlers on your way to whoever asked. Under
## him, three to a row: the bag's column is already the height of the screen.
func _build_finds() -> void:
	_find_slots = _shelf("Hallazgos", Errand.KINDS, Errand.icons(),
		func(kind: int) -> String: return Errand.KINDS[kind]["name"], _who, FIND_ROW)


## How many finds to a row under the portrait.
const FIND_ROW := 3


func _shelf(title: String, table: Dictionary, pictures: Array, tip: Callable,
		into: Container = null, across := 0) -> Dictionary:
	if into == null:
		into = _bag
	var label := Label.new()
	label.text = title
	into.add_child(label)
	var shelf: Container
	if across > 0:
		var grid := GridContainer.new()
		grid.columns = across
		grid.add_theme_constant_override("v_separation", 4)
		grid.add_theme_constant_override("h_separation", 4)
		shelf = grid
	else:
		shelf = HBoxContainer.new()
		shelf.add_theme_constant_override("separation", 4)
	var slots := {}
''',
            '''
func _shelf(title: String, table: Dictionary, pictures: Array, tip: Callable) -> Dictionary:
	var label := Label.new()
	label.text = title
	_bag.add_child(label)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	var slots := {}
'''),
        cut('''		slots[kind] = slot
	into.add_child(shelf)
	return slots
''',
            '''		slots[kind] = slot
	_bag.add_child(shelf)
	return slots
'''),
    ],
    "scripts/main.gd": [
        cut('''	# a settled villager with nothing asked of you lately sends you on one.
	if _errands.has(who) and _errand_ready(who):
		_deliver(who, person)
''',
            '''	# a settled villager with nothing asked of you lately sends you on one.
	if _errands.has(who) and _errands[who]["found"]:
		_deliver(who, person)
'''),
        cut('''	_errands[who] = {"find": kind, "cell": cell, "found": false}
	var where := " Te marco en el mapa {map} dónde está."
	if Errand.KINDS[kind].has("wants"):
		# Grown, not put down: what you gather of it counts, from the bag.
		_errands[who]["wants"] = Errand.KINDS[kind]["wants"]
		where = " Te marco en el mapa {map} dónde hay."
	else:
		_place_find(who)
	_tracking = Errand.MISSION + who
	_refresh_craft()
	person.say([[KeyPad.keyed(Errand.KINDS[kind]["asks"] + where),
		Errand.icon(kind), &"arrow", preload("res://assets/ui/icon_map.png")]])


## Whether you have what somebody sent you for: the find picked up, or, for
## one that grows, as many as they want of it in the bag.
func _errand_ready(who: int) -> bool:
	var errand: Dictionary = _errands[who]
	if errand.has("wants"):
		return _bag.finds.get(errand["find"], 0) >= errand["wants"]
	return errand["found"]

''',
            '''	_errands[who] = {"find": kind, "cell": cell, "found": false}
	_place_find(who)
	_tracking = Errand.MISSION + who
	_refresh_craft()
	person.say([[KeyPad.keyed(Errand.KINDS[kind]["asks"] + " Te marco en el mapa {map} dónde está."),
		Errand.icon(kind), &"arrow", preload("res://assets/ui/icon_map.png")]])

'''),
        cut('''	var kind: int = _errands[who]["find"]
	var many: int = _errands[who].get("wants", 1)
	_bag.finds[kind] -= many
	if _bag.finds[kind] <= 0:
		_bag.finds.erase(kind)
	_bag.finds_given[kind] = _bag.finds_given.get(kind, 0) + many
	_errands.erase(who)
''',
            '''	var kind: int = _errands[who]["find"]
	_bag.finds[kind] -= 1
	if _bag.finds[kind] <= 0:
		_bag.finds.erase(kind)
	_bag.finds_given[kind] = _bag.finds_given.get(kind, 0) + 1
	_errands.erase(who)
'''),
        cut('''	prop.gathered.connect(_on_gathered)
	prop.found.connect(_on_found.bind(prop))
	# Both of these write down what the world can no longer tell you: what this
''',
            '''	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
'''),
        cut('''	# energy, which a refusal must not cost.
	if _full_of_find(recipe["find"]) if recipe.has("find") else _full(recipe["gives"]):
		return
''',
            '''	# energy, which a refusal must not cost.
	if _full(recipe["gives"]):
		return
'''),
        cut('''
## The same refusal for one of the errands' finds, kept by kind in
## `Bag.finds` rather than as a material.
func _full_of_find(find: int) -> bool:
	if _bag.finds.get(find, 0) < Bag.CARRY:
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe más %s en la bolsa." % Errand.KINDS[find]["name"],
			&"bag", Bag.CARRY, Errand.icon(find)]])
	return true


## Drops of sweat off his brow, a few, either side.
''',
            '''
## Drops of sweat off his brow, a few, either side.
'''),
        cut('''			or _bag.masters.has(kind) or not _bag.can_pay(master["costs"]) \\
			or not Bag.enough(_bag.all_finds(), master["finds"]):
		return
''',
            '''			or _bag.masters.has(kind) or not _bag.can_pay(master["costs"]) \\
			or not Bag.enough(_bag.finds_given, master["finds"]):
		return
'''),
        cut('''		_bag.all_seeds(), _bag.sowing, missions, _bag.all_harvest(), _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds)
	_hud.show_mission(_tracked_mission(missions))
''',
            '''		_bag.all_seeds(), _bag.sowing, missions, _bag.all_harvest(), _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1)
	_hud.show_mission(_tracked_mission(missions))
'''),
        cut('''		var name: String = Folk.KINDS[who]["name"]
		var found := _errand_ready(who)
		var wants: int = errand.get("wants", 1)
		var person: Villager = _village.folk.get(who)
''',
            '''		var name: String = Folk.KINDS[who]["name"]
		var found: bool = errand["found"]
		var person: Villager = _village.folk.get(who)
'''),
        cut('''			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": mini(_bag.finds.get(kind, 0), wants) if errand.has("wants") \\
					else (1 if found else 0), "want": wants}],
			"tracked": Errand.MISSION + who == follow, "at": at})
''',
            '''			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": 1 if found else 0, "want": 1}],
			"tracked": Errand.MISSION + who == follow, "at": at})
'''),
        cut('''	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works(),
		_bag.all_finds(), _bag.masters)

''',
            '''	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works(),
		_bag.finds_given, _bag.masters)

'''),
        cut('''## armful - three logs off a tree with two places left in the bag.
## A find worked off something growing - a yew, a resin pine, flax, obsidian:
## into the bag, as much as fits, its picture flying up to his hands, and the
## errand that wants it told.
func _on_found(find: int, amount: int, prop: Harvestable) -> void:
	if _bag.give_find(find, amount) <= 0:
		return
	if is_instance_valid(prop):
		Handover.throw(_entities, Errand.icon(find), prop.position, _player.position)
	_refresh_craft()


func _on_gathered(resource: StringName, amount: int) -> void:
''',
            '''## armful - three logs off a tree with two places left in the bag.
func _on_gathered(resource: StringName, amount: int) -> void:
'''),
        cut('''	for who: int in _errands:
		if not _errands[who]["found"] and not _errands[who].has("wants"):
			_place_find(who)
''',
            '''	for who: int in _errands:
		if not _errands[who]["found"]:
			_place_find(who)
'''),
    ],
}
