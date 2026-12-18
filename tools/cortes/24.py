# 24 - El campo: Bruk y la azada, semillas en la barra, surcos y cultivos que
# maduran por días.
CUTS = {
    "scripts/crop.gd": [gone()],
    "scenes/crop.tscn": [gone()],
    "scripts/plot.gd": [gone()],
    "data/rutinas/bruk.txt": [gone()],
    "data/lugares.txt": [lines("matorral ")],
    "scenes/main.tscn": [node("Plot"), ext("14_plot")],
    "scripts/folk.gd": [
        cut('''
	FARMER: {"name": "Bruk", "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"meets": "Soy Bruk. Con una azada abres surcos en la tierra y puedes sembrar.",
		"tells": "Ara {gather} con la azada, siembra {gather} y espera unos días: la cosecha te da más semillas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi granero. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba.",
		"bench": "Aquí te hago una azada cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas tinajas puedes guardar tus semillas y tu hierba. Acércate y déjalas {gather}: lo guardado lo puedes sembrar o gastar en cualquier sitio.",
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"}},'''),
        cut('''## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond, and the farmer, who teaches the hoe after her and
## wants a granary.''', '''## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond.'''),
        lines("const FARMER := 1"),
    ],
    "scripts/world.gd": [
        regex(r', "sow": (?:true|false)', "", 16),
        cut(''' `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.''', ''),
        drop("func sowable"),
    ],
    "scripts/ground.gd": [
        drop("const TILLED", "var _changed", "func change", "func till"),
        cut('''			var tile: Texture2D = _changed.get(cell)
			if tile:
				draw_texture(tile, at)
				continue
'''),
        cut('''			if _changed.has(cell):
				continue
			var edges''', '''			var edges'''),
        cut("if _blooms.has(cell) or _changed.has(cell) or _covered.has(cell):",
            "if _blooms.has(cell) or _covered.has(cell):"),
    ],
    "scripts/bag.gd": [
        cut('''## Toolkit kind -> uses left, and what is in your hands: a tool, nothing
## (`Toolkit.NONE`, `0` in the quick bar), or a handful of grain (`GRAIN`).''',
            '''## Toolkit kind -> uses left, and what is in your hands: a tool, or nothing
## (`Toolkit.NONE`, `0` in the quick bar).'''),
        drop("const SEEDS", "const GRAIN", "var seeds", "var seed_store", "var sowing", "func seeds_of",
             "func all_seeds", "func take_seed", "func give_seed", "func seeds_full",
             "func first_seed"),
        cut('''func has_for(keeps: StringName) -> bool:
	if keeps == SEEDS:
		return not seeds.is_empty()
	return''', '''func has_for(keeps: StringName) -> bool:
	return'''),
        cut('''## Empties what the bag holds of `keeps` into its store - a material, or every
## grain for the granary - and says how much went.
func put_away(keeps: StringName) -> int:
	if keeps == SEEDS:
		var grains := 0
		for kind: int in seeds:
			seed_store[kind] = seed_store.get(kind, 0) + seeds[kind]
			grains += seeds[kind]
		seeds.clear()
		return grains
	var amount''', '''## Empties what the bag holds of `keeps` into its store, and says how much went.
func put_away(keeps: StringName) -> int:
	var amount'''),
    ],
    "scripts/tool_slot.gd": [
        cut('''##
## It holds a **tool**, the **seed** or the empty **hands**, which is one widget
## with a branch in it rather than three widgets, and that is deliberate: the
## whole point of putting seed and bare hands in the quick bar is that taking
## them up should look exactly like taking up an axe. Three widgets would drift
## apart, and the first thing to drift would be the thing that matters.
##
## There is one seed slot, not one per crop: which crop is a setting, chosen in
## the inventory, and having seed in your hands is the choice you make while
## working. Four boxes of grain beside the tools were four keys for one job.''', '''##
## It holds a **tool** or the empty **hands**, which is one widget with a branch
## in it rather than two widgets, and that is deliberate: the whole point of
## putting bare hands in the quick bar is that putting everything down should
## look exactly like taking up an axe.'''),
        cut('''## the band underneath that says how much of it you have.
##
## `FOOT_HEIGHT` is tall enough for a digit rather than for the wear bar it mostly
## holds, so that a slot of seed and a slot of tool come out exactly the same
## height. Nine slots in a row that did not agree on that would step up and down
## along the bottom of the screen.''', '''## the band underneath that says how much of it you have.'''),
        cut('''## What this slot reads: `Toolkit.KINDS`, nothing at all, or `Crop.KINDS`.''',
            '''## What this slot reads: `Toolkit.KINDS`, or nothing at all.'''),
        drop("const SEED", "const SEED_KEY", "var keyed"),
        cut('''		height += FOOT_HEIGHT + 1.0
		if keyed:
			height += KEY_HEIGHT
''', '''		height += KEY_HEIGHT + FOOT_HEIGHT + 1.0
'''),
        cut("	if in_bar and keyed:", "	if in_bar:"),
        cut('''## node to the tree; the seed slot's `kind` changes with the crop chosen.''',
            '''## node to the tree.'''),
        cut('''## How many jobs the tool has left, or how many grains of the crop are in the bag
## (and one for the hands, which never run out). One number either way, which is
## what lets one slot draw them all.''', '''## How many jobs the tool has left (and one for the hands, which never run out).'''),
        cut('''## The key this slot answers to: a tool's number counted from one, or the hands'
## or the seed's own.''', '''## The key this slot answers to: a tool's number counted from one, or the hands'
## own.'''),
        cut('''	if holds == SEED:
		return SEED_KEY
'''),
        cut('''		SEED:
			# No seed yet: an empty box, the key still over it.
			if kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
'''),
        cut('''	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED:
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return

'''),
    ],
    "scripts/tool_row.gd": [
        cut('''## Used four times: the empty hands, the tools and the seed of the quick bar, and
## the tools in the inventory.''', '''## Used three times: the empty hands and the tools of the quick bar, and the
## tools in the inventory.'''),
        cut('''## tools, a slot each in table order, or a single slot - the hands, or the seed,
## which is whichever crop the inventory is set to.''', '''## tools, a slot each in table order, or a single slot for the hands.'''),
        cut('''## What this row is for: `ToolSlot.TOOL`, `HANDS` or `SEED`. Exported so the
## other two are a setting in the scene rather than a second script.''',
            '''## What this row is for: `ToolSlot.TOOL` or `HANDS`. Exported so the hands are
## a setting in the scene rather than a second script.'''),
        cut('''	if holds == ToolSlot.SEED:
		return [Crop.NONE]
'''),
        drop("func show_seed"),
    ],
    "scripts/hud.gd": [
        cut('''## without having to know the HUD's node names: a tool, `Toolkit.NONE` for the
## hands, `Bag.GRAIN` for the seed.''', '''## without having to know the HUD's node names: a tool, or `Toolkit.NONE` for
## the hands.'''),
        drop("var _seed", "var _seedbar", "func show_seeds",
             "func deny_seed"),
        lines("_seedbar.tool_picked.connect("),
    ],
    "scenes/hud.tscn": [node("Seed", "Panel/Box"), node("Seeds", "Hotbar/Rows/Bar")],
    "scripts/craft_menu.gd": [
        lines("## Which crop to sow next: the seed slot", "signal seed_picked",
              "var _seed_slots", "var _seed_title", "	_build_seeds()"),
        drop("func _build_seeds"),
        cut('''		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := []) -> void:''',
            '''		energy: int, most: int, day: int, missions := []) -> void:'''),
        cut('''	# Ghosted with none of it, framed in gold when it is the one you sow: the
	# shelf says both what you can choose and what you chose, and its title says
	# the name the pictures do not.
	for kind in _seed_slots:
		_seed_slots[kind].show_tool(seeds.get(kind, 0), kind == sowing)
	_seed_title.text = "Semillas" if sowing == Crop.NONE \\
		else "Semillas - %s" % Crop.KINDS[sowing]["name"]
'''),
    ],
    "scripts/streamer.gd": [
        cut('''## Whether a cell has something of yours on it that no prop can share: a crop, a
## fire, a building.''', '''## Whether a cell has something of yours on it that no prop can share: a fire,
## a building.'''),
    ],
    "scripts/main.gd": [
        cut('''&"bag" if keeps == Bag.SEEDS else Handover.ICONS[keeps]''', "Handover.ICONS[keeps]"),
        cut('''## What the store here would take off you if you pressed the action key now -
## every one of its materials (seed, in the granary, and herbs) that you have
## some of in the bag, with you beside its heap - or nothing.''', '''## What the store here would take off you if you pressed the action key now -
## every one of its materials that you have some of in the bag, with you beside
## its heap - or nothing.'''),
        cut('''## What you carry of what this room keeps, onto its heap - all of it at once,
## seed and herbs together in the granary. Handed over like anything else:
## hands out to the heap, and what goes on it flies there. Seed has no picture
## of its own, so only the hands.
func _store(keeps: Array) -> void:
	var heap := _room.store_spot()
	_player.face(heap - _player.position)
	if not _player.act(Player.GIVE):
		return
	var flying := {}
	for material: StringName in keeps:
		if material != Bag.SEEDS:
			flying[material] = _bag.carried[material]
	if not flying.is_empty():
		Handover.pay(_entities, flying, _player.position, heap - Handover.HANDS)
	await _player.action_hit
	_sound.play(&"recoger")
	for material: StringName in keeps:
		_bag.put_away(material)
		if material == Bag.SEEDS:
			_show_seeds()
		else:
			_show_stock(material)''', '''## What you carry of what this room keeps, onto its heap - all of it at once.
## Handed over like anything else: hands out to the heap, and what goes on it
## flies there.
func _store(keeps: Array) -> void:
	var heap := _room.store_spot()
	_player.face(heap - _player.position)
	if not _player.act(Player.GIVE):
		return
	var flying := {}
	for material: StringName in keeps:
		flying[material] = _bag.carried[material]
	Handover.pay(_entities, flying, _player.position, heap - Handover.HANDS)
	await _player.action_hit
	_sound.play(&"recoger")
	for material: StringName in keeps:
		_bag.put_away(material)
		_show_stock(material)'''),
        drop("const CropScene", "const TILL_ENERGY", "const PLANT_ENERGY",
             "const HARVEST_ENERGY", "const SEED_CHANCE", "var _plot", "var _crops",
             "var _tilled", "func _mark_plot", "func _sowable", "func _till",
             "func _sow", "func _place_crop", "func _harvest",
             "func _give_seed", "func _sow_with", "func _show_seeds"),
        lines("	_craft.seed_picked.connect(_sow_with)",
              "	_mark_plot(cell)"),
        cut('''		return _crops.has(cell) or _fires.has(cell) or _covered(cell)''',
            '''		return _fires.has(cell) or _covered(cell)'''),
        cut('''		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _covered(cell))''',
            '''		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))'''),
        cut('''	# A key for each thing the hands can hold: `0` for nothing, a tool's number
	# plus one for the tool, and `SEED_KEY` for the seed - whichever crop the
	# inventory is set to, so one key however many crops there are.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE,
		"slot_%d" % ToolSlot.SEED_KEY: Bag.GRAIN}''', '''	# A key for each thing the hands can hold: `0` for nothing, and a tool's
	# number plus one for the tool.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE}'''),
        cut('''## Puts something in your hands: a tool, the seed, or nothing (`Toolkit.NONE`,
## the `0` key) - which is what bare-handed work is done with, so it is a
## choice of its own rather than pressing a tool's key again to put it down.
## Reaching for a tool you have not made does nothing at all; for seed you have
## none of, it says so, like every refusal about seed.
func _hold(kind: int) -> void:
	if kind == Bag.GRAIN and _bag.sowing == Crop.NONE:
		_hud.deny_seed()
		return
	if kind >= 0''', '''## Puts something in your hands: a tool, or nothing (`Toolkit.NONE`, the `0`
## key) - which is what bare-handed work is done with, so it is a choice of its
## own rather than pressing a tool's key again to put it down. Reaching for a
## tool you have not made does nothing at all.
func _hold(kind: int) -> void:
	if kind >= 0'''),
        cut('''	_hud.show_tools(_bag.tools, _bag.held)
	# The seed slot lights with the seed in hand, so it hears too.
	_show_seeds()
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with. A handful of grain is walked
	# with bare hands.
	_player.holding = maxi(_bag.held, Toolkit.NONE)''', '''	_hud.show_tools(_bag.tools, _bag.held)
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with.
	_player.holding = _bag.held'''),
        cut('''	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop''', '''	var aim: Node2D = null
	var prop'''),
        cut('''	elif crop and crop.ripe():
		aim = crop
'''),
        cut('''	# Whatever replaced the prop cleared the way: a crop grows in open ground and
	# a floor is a floor. These are the same
	# exclusions the `Streamer`'s `taken` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell):
		return true
''', '''	# Whatever replaced the prop cleared the way: a floor is a floor. These are
	# the same exclusions the `Streamer`'s `taken` makes, and they have to agree
	# or there would be an invisible tree standing inside your hut.
'''),
        cut('''	# A ripe plant: it is standing on a cell nothing else can be on, so there is
	# nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		return ["Cosechar", _harvest.bind(cell, crop)]
'''),
        cut('''	# An open furrow takes the seed in your hands, and the hoe breaks new ground.
	if _bag.held == Bag.GRAIN and _tilled.has(cell) and not _crops.has(cell):
		return ["Sembrar", _sow.bind(cell)]
	if held == Toolkit.HOE and not _tilled.has(cell) and _sowable(cell):
		return [Toolkit.KINDS[held]["verb"], _till.bind(cell)]
'''),
        cut('''	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions)''', '''	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		missions)'''),
        cut('''	_show_tools()
	_show_seeds()
''', '''	_show_tools()
'''),
        cut('''	_show_stock(resource)
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)''', '''	_show_stock(resource)'''),
    ],
    "scripts/house.gd": [
        cut('''## The stores the later teachers want, a picture a stage (`blows` 1): the
## first teachers' buildings have two pictures a stage, and these - asked for
## when every picture was ten of PixelLab's generations - have the footing, the
## frame and the finished thing. Bruk's granary on its stilts, where the seed is
## kept, and Ameka's fishing hut with its drying racks.
const GRANARY_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 6, &"herb": 6}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]
const FISHERY_STAGES''', '''## The store the fisherwoman wants, a picture a stage (`blows` 1): the first
## teachers' buildings have two pictures a stage, and this one - asked for when
## every picture was ten of PixelLab's generations - has the footing, the frame
## and the finished thing. Ameka's fishing hut with its drying racks.
const FISHERY_STAGES'''),
        lines("const GRANARY := 3"),
        cut('''
	GRANARY: {"name": "granero", "stages": GRANARY_STAGES,
		"sheet": preload("res://assets/granary.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb"]},'''),
        cut('''## (`Interior.ROOMS`' `store`): its materials - the carpentry every wood, the
## granary its farmer's herbs with the seed - or nothing.''', '''## (`Interior.ROOMS`' `store`): its materials, or none.'''),
        cut('''## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`); the granary, a hut on stilts with a
## real doorway, has the house's walls and door. `OUTSIDE` is where he comes out
## of every one.''', '''## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`). `OUTSIDE` is where he comes out of
## every one.'''),
    ],
    "scripts/interior.gd": [
        cut('''
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF},'''),
        cut('''## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), baskets, a big pot and a
## quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket.''', '''## waiting to be split, and the stacked cut blocks, its store. The fishing hut:
## the baskets of fish (the store), the drying racks, the fire pit, a pot, the
## nets, a stump and a bucket.'''),
    ],
}
