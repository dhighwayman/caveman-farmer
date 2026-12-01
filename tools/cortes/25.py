# 25 - El campo: Bruk y la azada, semillas en la barra, surcos y cultivos que
# maduran por días.
CUTS = {
    "scripts/crop.gd": [gone()],
    "scenes/crop.tscn": [gone()],
    "scripts/plot.gd": [gone()],
    "data/rutinas/bruk.txt": [gone()],
    "scenes/main.tscn": [node("Plot"), ext("14_plot")],
    "scripts/folk.gd": [
        cut('''
	FARMER: {"name": "Bruk", "home": Vector2i(168, 91), "focus": &"campo", "roam": 5,
		"says": [&"hoe", &"plot"], "teaches": Toolkit.HOE, "after": FISHER},'''),
        cut('''## The fisherwoman, who teaches the rod once Tarsa has taught the pick, and the
## farmer, who teaches the hoe after her. Neither builds anything: they make
## what they teach wherever you find them.''', '''## The fisherwoman, who teaches the rod once Tarsa has taught the pick. She
## builds nothing: she makes what she teaches wherever you find her.'''),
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
        drop("var seeds", "var sowing", "func take_seed", "func give_seed",
             "func first_seed"),
        cut('''## What you have: what is on your back, what is in the stores, the tools you have
## made and the seeds you carry.''', '''## What you have: what is on your back, what is in the stores and the tools you
## have made.'''),
    ],
    "scripts/tool_slot.gd": [
        cut('''##
## It holds either a **tool** or a **seed**, which is one widget with a branch in
## it rather than two widgets, and that is deliberate: the whole point of putting
## seed in the quick bar is that choosing what to sow should look exactly like
## choosing what to swing. Two widgets would drift apart, and the first thing to
## drift would be the thing that matters.
##
## The seed half exists because the crop you were about to sow used to be chosen
## in the workshop, three keys deep, and shown as a line of text in the corner.
## That is a setting, not a choice you make while working.
'''),
        cut('''## the band underneath that says how much of it you have.
##
## `FOOT_HEIGHT` is tall enough for a digit rather than for the wear bar it mostly
## holds, so that a slot of seed and a slot of tool come out exactly the same
## height. Nine slots in a row that did not agree on that would step up and down
## along the bottom of the screen.''', '''## the band underneath that says how much of it you have.'''),
        drop("const TOOL", "const SEED", "const SEED_KEY", "var holds"),
        cut('''## What this slot is for, and which of the two tables that means. Set both before
## adding the node to the tree.
var kind := Toolkit.NONE''', '''## What this slot is for. Set it before adding the node to the tree.
var kind := Toolkit.NONE'''),
        cut('''## How many jobs the tool has left, or how many grains of the crop are in the bag.
## One number either way, which is what lets one slot draw both.
var _uses := 0''', '''## How many jobs the tool has left.
var _uses := 0'''),
        cut('''## The key this slot answers to. Its number in whichever table it reads, shifted
## past the tools if it is a seed.
func key() -> int:
	return kind + (SEED_KEY if holds == SEED else 1)''', '''## The key this slot answers to: its number in the table, counted from one.
func key() -> int:
	return kind + 1'''),
        cut('''	if holds == SEED:
		Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
	else:
		Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint)''',
            '''	Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint)'''),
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
        cut('''## Used three times without a line changed: the five tools of the quick bar, the
## four seeds beside them, and the tool half of the workshop's bag. Three
## placements of one row rather than three widgets, so what you reach for while
## working and what you look at while crafting can never show different things.
##
## `holds` picks the table, and that is the whole difference between the row of
## tools and the row of seed. Two tables, one row, one set of keys.''', '''## Used twice without a line changed: the five tools of the quick bar, and the
## tool half of the workshop's bag. Two placements of one row rather than two
## widgets, so what you reach for while working and what you look at while
## crafting can never show different things.'''),
        drop("var holds"),
        cut('''	for kind in (Crop.KINDS if holds == ToolSlot.SEED else Toolkit.KINDS):
		var slot := ToolSlot.new()
		slot.kind = kind
		slot.holds = holds''', '''	for kind in Toolkit.KINDS:
		var slot := ToolSlot.new()
		slot.kind = kind'''),
        cut('''## `tools` is kind -> uses left, or crop -> grains in the bag, holding only what
## you actually have; `held` is the one in your hands.
##
## One function for both, because both questions are "how many, and which one is
## in use" - and the slot does not care which table the number came out of.''',
            '''## `tools` is kind -> uses left, holding only what you actually have; `held` is
## the one in your hands.'''),
    ],
    "scripts/hud.gd": [
        lines("signal seed_picked(kind: int)"),
        drop("var _seed", "var _seedbar", "func show_seeds", "func deny_tool",
             "func deny_seed"),
        lines("_seedbar.tool_picked.connect(seed_picked.emit)"),
    ],
    "scenes/hud.tscn": [node("Seed", "Panel/Box"), node("Seeds", "Hotbar/Rows/Bar")],
    "scripts/craft_menu.gd": [
        lines("## Which crop the hoe should be set to sow next.", "signal seed_picked",
              "var _seed_rows", "	_build_seeds()"),
        drop("func _build_seeds"),
        cut('''		energy: int, most: int, day: int, house: House,
		seeds := {}, sowing := Crop.NONE, taught := {}, learnt := false) -> void:''',
            '''		energy: int, most: int, day: int, house: House,
		taught := {}, learnt := false) -> void:'''),
        cut('''	for kind in _seed_rows:
		var count: int = seeds.get(kind, 0)
		_seed_rows[kind][0].text = "%s  %d" % [Crop.KINDS[kind]["name"], count]
		_seed_rows[kind][0].modulate = Color.WHITE if count > 0 else COST_TONE
		# Greyed with none of it, and pressed-looking with the hoe already set to
		# it: the button says both what you can choose and what you chose.
		_seed_rows[kind][1].disabled = count <= 0 or kind == sowing
		_seed_rows[kind][1].text = "Puesta" if kind == sowing else "Sembrar"
'''),
    ],
    "scripts/streamer.gd": [
        cut('''## Whether a cell has something of yours on it that no prop can share: a crop, a
## fire, a building.''', '''## Whether a cell has something of yours on it that no prop can share: a fire,
## a building.'''),
    ],
    "scripts/main.gd": [
        drop("const CropScene", "const TILL_ENERGY", "const PLANT_ENERGY",
             "const HARVEST_ENERGY", "const SEED_CHANCE", "var _plot", "var _crops",
             "var _tilled", "func _mark_plot", "func _sowable", "func _till",
             "func _on_plant_requested", "func _place_crop", "func _harvest",
             "func _give_seed", "func _sow_with", "func _show_seeds"),
        cut('''const FIRE_ENERGY := 3''', '''## What banking a fire up and getting it lit takes out of you.
const FIRE_ENERGY := 3'''),
        lines("	_player.plant_requested.connect(_on_plant_requested)",
              "	_hud.seed_picked.connect(_sow_with)",
              "	_craft.seed_picked.connect(_sow_with)",
              "	_show_seeds()",
              "	_mark_plot(cell)"),
        cut('''		return _crops.has(cell) or _fires.has(cell) or _covered(cell)''',
            '''		return _fires.has(cell) or _covered(cell)'''),
        cut('''		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _covered(cell))''',
            '''		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))'''),
        cut('''	# Nine slots and nine keys, out of two tables. A kind's number is still its
	# key; the crops are simply shifted past the tools, which is what `SEED_KEY`
	# says and what the slots draw.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
	for crop in Crop.KINDS:
		if event.is_action_pressed("slot_%d" % (crop + ToolSlot.SEED_KEY)):
			_sow_with(crop)
			get_viewport().set_input_as_handled()
			return''', '''	# A slot and a key per tool: a kind's number is its key.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return'''),
        cut('''	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop''', '''	var aim: Node2D = null
	var prop'''),
        cut('''	elif crop and crop.ripe():
		aim = crop
'''),
        cut('''	# Whatever replaced the prop cleared the way: a crop grows in open ground and
	# a floor is a floor. These are the same
	# exclusions `_stream_props` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell):
		return true
''', '''	# Whatever replaced the prop cleared the way: a floor is a floor. These are
	# the same exclusions the `Streamer`'s `taken` makes, and they have to agree
	# or there would be an invisible tree standing inside your hut.
'''),
        cut('''	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return
'''),
        cut('''		if _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _bag.held == Toolkit.HOE:
			_till(cell)
		return''', '''		if _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return'''),
        cut('''		_house, _bag.seeds, _bag.sowing, _bench(), not _village.taught().is_empty())''',
            '''		_house, _bench(), not _village.taught().is_empty())'''),
        cut('''	_show_stock(resource)
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)''', '''	_show_stock(resource)'''),
    ],
}
