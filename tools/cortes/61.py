# 61 - El pueblo come: cada aldeano, al acabar su casa, explica lo que el pueblo
# gasta al día de los almacenes (madera y piedra por casa, pescado, carne y
# cosecha por cabeza); al amanecer cada uno deja 5 de lo suyo en su almacén y se
# cobra el consumo. Si falta algo, el pueblo se enfada: nadie trabaja, ni da
# encargos, ni ayuda a construir. Junto al reloj, el consumo y los almacenes.

CUTS = {
    "scripts/village_panel.gd": [gone()],
    "scenes/hud.tscn": [
        cut('''[gd_scene load_steps=21 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
''',
            '''[gd_scene load_steps=20 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
'''),
        cut('''[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Script" path="res://scripts/village_panel.gd" id="20_village"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

''',
            '''[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

'''),
        cut('''text = "Amanecer"

[node name="Upkeep" type="PanelContainer" parent="."]
script = ExtResource("20_village")

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
''',
            '''text = "Amanecer"

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
'''),
    ],
    "scripts/hud.gd": [
        cut('''## The gap between the quick bar and the energy beside it.
const BESIDE := 10.0
## And between the village's panel and the clock, which are two things to read
## rather than one line.
const APART := 24.0

## How long the screen takes to go black when you lie down, and to come back.
''',
            '''## The gap between the quick bar and the energy beside it.
const BESIDE := 10.0

## How long the screen takes to go black when you lie down, and to come back.
'''),
        cut('''@onready var _vigor: Control = $Vigor
@onready var _bar: Control = $Hotbar
@onready var _upkeep: VillagePanel = $Upkeep
@onready var _clock: Control = $Clock
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
''',
            '''@onready var _vigor: Control = $Vigor
@onready var _bar: Control = $Hotbar
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
'''),
        cut('''	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The village's upkeep, left of the clock, the same way.
	_clock.item_rect_changed.connect(_beside_clock)
	_upkeep.resized.connect(_beside_clock)
	_beside_clock.call_deferred()
	# The grain's pictures are drawn, as the seed slot's are (`Crop.draw_seeds`),
	# at half the size, like every picture in the corner.
''',
            '''	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The grain's pictures are drawn, as the seed slot's are (`Crop.draw_seeds`),
	# at half the size, like every picture in the corner.
'''),
        cut('''	_vigor.size = Vector2(width, _bar.size.y)
	_vigor.position = Vector2(_bar.position.x - width - BESIDE, _bar.position.y)


## Puts the village's panel just left of the clock, level with its top.
func _beside_clock() -> void:
	var size := _upkeep.get_combined_minimum_size()
	_upkeep.size = size
	_upkeep.position = Vector2(_clock.position.x - size.x - APART, _clock.position.y)


## What the village eats a day, what the stores hold, and whether it is upset:
## see `VillagePanel`.
func show_village(upkeep: Dictionary, stores: Dictionary, upset: bool) -> void:
	_upkeep.show_village(upkeep, stores, upset)


''',
            '''	_vigor.size = Vector2(width, _bar.size.y)
	_vigor.position = Vector2(_bar.position.x - width - BESIDE, _bar.position.y)


'''),
    ],
    "scripts/bag.gd": [
        cut('''			stored.erase(resource)
	return from_bag + from_store


## What the stores alone hold of `keeps`, for the village's upkeep, which
## never comes out of your bag: for `HARVEST`, the cantina's pots and the
## granary's grain together, because either is something from the field.
func in_stores(keeps: StringName) -> int:
	if keeps == HARVEST:
		return kept(HARVEST) + kept(SEEDS)
	return stored.get(keeps, 0)


## Takes up to `most` of `keeps` out of the stores alone, the pots before the
## grain, and says how many came.
func take_stored(keeps: StringName, most: int) -> int:
	if keeps != HARVEST:
		var got := mini(most, stored.get(keeps, 0))
		if got > 0:
			stored[keeps] -= got
			if stored[keeps] <= 0:
				stored.erase(keeps)
		return got
	var taken := 0
	for store: Dictionary in [harvest_store, seed_store]:
		for kind: int in store.keys():
			var got := mini(most - taken, store[kind])
			store[kind] -= got
			taken += got
			if store[kind] <= 0:
				store.erase(kind)
			if taken >= most:
				return taken
	return taken


## What a villager brings home, onto their store's heap: no limit there.
func store(resource: StringName, amount: int) -> void:
	stored[resource] = stored.get(resource, 0) + amount


''',
            '''			stored.erase(resource)
	return from_bag + from_store


'''),
    ],
    "scripts/folk.gd": [
        cut('''## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## What they bring home goes on their building's heap (`GATHERS` a day, at
## dawn, while the village is content): a village going about its life, and
## what keeps it fed.
##
## `upkeep` is what the village eats once they are housed, and they say so
## (`says`) when they thank you: `takes` of a store a day, `per` house standing
## (`PER_HOUSE`) or person living in the village (`PER_HEAD`). It is paid at
## dawn out of the stores alone, never the bag; a dawn with anything short
## leaves the village unhappy, a second one angry (`main.gd`'s `_feed_village`,
## warned of the evening before by `_warn_short`), and angry nobody sends you
## on errands or helps you build until a dawn is paid in full.
const KINDS := {
	FISHER: {"name": "Ameka", "errand": Errand.SHELL, "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true},
		"upkeep": {"takes": &"fish", "per": PER_HEAD,
			"says": "Cada uno en el pueblo se come un pescado al día. Que no falten en el almacén del pesquero, o nos enfadaremos."}},
	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE, "sacks": true,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"},
		"upkeep": {"takes": Bag.HARVEST, "per": PER_HEAD,
			"says": "Y cada uno se come algo del campo al día: guarda la cosecha en la cantina, o el grano en el granero."}},
	ELDER: {"name": "Urko", "errand": Errand.YEW, "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3,
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"},
		"upkeep": {"takes": &"wood", "per": PER_HOUSE,
			"says": "Una casa se cae si no se remienda: una de madera al día por cada casa. Tenla siempre en el almacén de la carpintería."}},
	MASON: {"name": "Tarsa", "errand": Errand.OBSIDIAN, "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3,
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"},
		"upkeep": {"takes": &"stone", "per": PER_HOUSE,
			"says": "Y los muros piden piedra: una al día por cada casa. Que no falte en el almacén de la cantería."}},
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "teaches": Toolkit.FIRE, "after": FARMER,
''',
            '''## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## Nothing they make is yours: it is a village going about its life.
const KINDS := {
	FISHER: {"name": "Ameka", "errand": Errand.SHELL, "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},
	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE, "sacks": true,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"}},
	ELDER: {"name": "Urko", "errand": Errand.YEW, "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3,
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
	MASON: {"name": "Tarsa", "errand": Errand.OBSIDIAN, "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3,
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "teaches": Toolkit.FIRE, "after": FARMER,
'''),
        cut('''		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true},
		"upkeep": {"takes": &"meat", "per": PER_HEAD,
			"says": "Cada uno en el pueblo se come una pieza de carne al día. Que no falte en el ahumadero."}},
	COOK: {"name": "Brak", "errand": Errand.HONEY, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2,
''',
            '''		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true}},
	COOK: {"name": "Brak", "errand": Errand.HONEY, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2,
'''),
        cut('''		"builds": House.CANTINA, "site": World.VILLAGE[&"cantina"]},
}

## How much of their trade a settled villager puts on their heap a day.
const GATHERS := 5
## What an `upkeep` is counted by: the buildings standing finished, yours too,
## or the people living in the village, you not among them.
const PER_HOUSE := 0
const PER_HEAD := 1

## Where somebody who builds lives before their building is up: on the doorstep
''',
            '''		"builds": House.CANTINA, "site": World.VILLAGE[&"cantina"]},
}

## Where somebody who builds lives before their building is up: on the doorstep
'''),
    ],
    "scripts/village.gd": [
        cut('''## Whoever is at home in the room he is in, for as long as he is.
var host: Villager = null
## The village went hungry at the last dawn (`main.gd`'s `_feed_village`):
## nobody works until a dawn is paid in full.
var upset := false

var entities: Node2D
''',
            '''## Whoever is at home in the room he is in, for as long as he is.
var host: Villager = null

var entities: Node2D
'''),
        cut('''## gone from under the blows of someone who set out for it.
func _works_at(cell: Vector2i, who: int) -> bool:
	# Upset, nobody works: they stroll about instead.
	if upset:
		return false
	var trade: Dictionary = Folk.KINDS[who]["works"]
	return World.watery(cell) if trade.get("water", false) \\
''',
            '''## gone from under the blows of someone who set out for it.
func _works_at(cell: Vector2i, who: int) -> bool:
	var trade: Dictionary = Folk.KINDS[who]["works"]
	return World.watery(cell) if trade.get("water", false) \\
'''),
    ],
    "scripts/main.gd": [
        cut('''## Empty until she proposes it; saved. The plinth, and a picture per bone left.
var _statue := {}
## The village's upkeep (`Folk.KINDS`' `upkeep`): the last day whose dawn was
## paid (or tried), whether it went short, and of what (store -> how many it
## lacked), for the villagers to say. Saved.
var _fed_day := 1
var _upset := false
var _short_of := {}
var _plinth: Statue = null
var _bones := {}  # Vector2i -> Sprite2D
''',
            '''## Empty until she proposes it; saved. The plinth, and a picture per bone left.
var _statue := {}
var _plinth: Statue = null
var _bones := {}  # Vector2i -> Sprite2D
'''),
        cut('''	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	# The village's panel says what the stores hold now, whatever emptied or
	# filled them - a heap, a price, a building - not what they held at dawn.
	# It rebuilds only when something changed.
	_hud.show_village(_upkeep(), _in_stores(), _upset)
	if _crossing:
		return
''',
            '''	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	if _crossing:
		return
'''),
        cut('''		_deliver(who, person)
		return
	# Upset, out of doors, nobody has anything for you but the complaint: no
	# errand, no bear, no mammoth, until the village has eaten.
	if _upset and person != _village.host and _village.works(who):
		person.say([["Con hambre no se trabaja. Falta %s en los almacenes." % _lacking_words(),
			&"store", &"tired"]])
		return
	# Dako and his bear: the one in the trap first, then the hunt itself.
	if who == Folk.HUNTER and person != _village.host:
''',
            '''		_deliver(who, person)
		return
	# Dako and his bear: the one in the trap first, then the hunt itself.
	if who == Folk.HUNTER and person != _village.host:
'''),
        cut('''	if not Folk.KINDS[who].has("errand"):
		return false
	if not _village.works(who) or _errands.has(who) or _upset:
		return false
	if not _errand_done.has(who):
''',
            '''	if not Folk.KINDS[who].has("errand"):
		return false
	if not _village.works(who) or _errands.has(who):
		return false
	if not _errand_done.has(who):
'''),
        cut('''		return
	await person.finished_speaking
	# And now that they live here, what the village needs of you for it.
	var upkeep: Dictionary = Folk.KINDS[who].get("upkeep", {})
	if not upkeep.is_empty() and is_instance_valid(person):
		var takes: Variant = Dish.CROP_ICONS[0] if upkeep["takes"] == Bag.HARVEST \\
			else Handover.ICONS[upkeep["takes"]]
		person.say([[upkeep["says"], &"store", takes, &"arrow",
			&"house" if upkeep["per"] == Folk.PER_HOUSE else &"hello"]])
		await person.finished_speaking
	if is_instance_valid(person):
		_village.send_home(who)


''',
            '''		return
	await person.finished_speaking
	_village.send_home(who)


'''),
        cut('''## over what the next stage wants, and once nothing is missing, puts it up.
func _build(site: House) -> void:
	# Nobody helps raise a building in a hungry village.
	if _upset:
		_hud.deny_materials()
		if not _says.busy():
			_says.say([["El pueblo está enfadado: hasta que coma, nadie me ayuda a construir.",
				&"house", &"tired"]])
		return
	# Whatever it still wants that you have goes onto it first - the bag, then
	# the stores - so a stage can want more than a bag holds, and a full store
''',
            '''## over what the next stage wants, and once nothing is missing, puts it up.
func _build(site: House) -> void:
	# Whatever it still wants that you have goes onto it first - the bag, then
	# the stores - so a stage can want more than a bag holds, and a full store
'''),
        cut('''

## Store -> what is in it, every material and the field's (`Bag.HARVEST`):
## what the HUD's village panel unfolds to.
func _in_stores() -> Dictionary:
	var out := {}
	for resource: StringName in _bag.carried:
		out[resource] = _bag.in_stores(resource)
	out[Bag.HARVEST] = _bag.in_stores(Bag.HARVEST)
	return out


## The mission on the maps: the one chosen, while it lasts, or else the newest -
## the building most lately staked out, which is the one just asked for.
''',
            '''

## The mission on the maps: the one chosen, while it lasts, or else the newest -
## the building most lately staked out, which is the one just asked for.
'''),
        cut('''	_day = day
	_hud.show_day(day)
	# Every dawn not yet paid - one, unless a load skipped some.
	while _fed_day < day:
		_fed_day += 1
		_feed_village()


# --------------------------------------------------------------------------
# The village's upkeep
# --------------------------------------------------------------------------

## Every building standing finished, yours too: what `Folk.PER_HOUSE` counts.
func _houses() -> int:
	return _all.filter(func(building: House) -> bool: return building.finished()).size()


## The people living in the village, you not among them: `Folk.PER_HEAD`.
func _heads() -> int:
	return Folk.KINDS.keys().filter(_village.works).size()


## What the village eats a day, store -> how much: every housed villager's
## `upkeep`, counted by houses or by heads.
func _upkeep() -> Dictionary:
	var out := {}
	for who: int in Folk.KINDS:
		var upkeep: Dictionary = Folk.KINDS[who].get("upkeep", {})
		if upkeep.is_empty() or _village.state(who) < Folk.HOUSED:
			continue
		var count := _houses() if upkeep["per"] == Folk.PER_HOUSE else _heads()
		if count > 0:
			out[upkeep["takes"]] = out.get(upkeep["takes"], 0) + count
	return out


## A dawn in the village: first what each settled villager brought home goes
## onto their heap - not if they were upset, since then nobody worked - and
## then the day's upkeep comes out of the stores, never your bag. Anything
## short and the village is upset until a dawn is paid in full.
func _feed_village() -> void:
	if not _upset:
		for who: int in Folk.KINDS:
			var trade: Dictionary = Folk.KINDS[who].get("works", {})
			if trade.has("carries") and _village.works(who):
				_bag.store(trade["carries"], Folk.GATHERS)
	_short_of = {}
	var upkeep := _upkeep()
	for takes: StringName in upkeep:
		var got := _bag.take_stored(takes, upkeep[takes])
		if got < upkeep[takes]:
			_short_of[takes] = upkeep[takes] - got
	var was := _upset
	_upset = not _short_of.is_empty()
	_village.upset = _upset
	_refresh_craft()
	if _upset and not was:
		_says.say([["El pueblo pasa hambre: falta %s en los almacenes." % _lacking_words(),
			&"house", &"tired"]])
	elif was and not _upset:
		_says.say([["Hoy el pueblo ha comido. Vuelven al trabajo.", &"house", &"full"]])


## What the last dawn lacked, in words: "2 de madera y 1 de pescado".
func _lacking_words() -> String:
	var parts := []
	for takes: StringName in _short_of:
		var name: String = "cosecha" if takes == Bag.HARVEST else Bag.NAMES[takes]
		parts.append("%d de %s" % [_short_of[takes], name])
	if parts.size() < 2:
		return "".join(parts)
	return "%s y %s" % [", ".join(parts.slice(0, -1)), parts[-1]]


''',
            '''	_day = day
	_hud.show_day(day)


'''),
        cut('''		"bear": _bear,
		"statue": _statue,
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
''',
            '''		"bear": _bear,
		"statue": _statue,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
'''),
        cut('''	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	# Before the clock, which announces the day: a game saved before the
	# upkeep has paid every dawn so far.
	_fed_day = data.get("fed_day", data["clock"][0])
	_upset = data.get("upset", false)
	_short_of = data.get("short_of", {})
	_village.upset = _upset
	_worked = data["worked"]
	_regrows = data["regrows"]
''',
            '''	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	_worked = data["worked"]
	_regrows = data["regrows"]
'''),
    ],
}
