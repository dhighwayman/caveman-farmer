# 54 - Un HUD más ligero: la esquina cuenta solo la bolsa (fuera la fila de los
# almacenes, la misión seguida y la línea de la semilla), la barra de energía
# baja a la barra rápida, los botones de abajo a la derecha pierden el marco de
# alrededor y parte del margen y ya no crecen con un pictograma, y el reloj marca
# los momentos con rayas. Y la bolsa enseña todos sus contadores, también a
# cero, para que la esquina no cambie de tamaño.

CUTS = {
    "scripts/hud.gd": [
        cut("const SHORT_FOR := 2.6\nconst SHORT_FADE := 0.5\n\n## The spotlight on a key's button, the first time it is worth knowing\n",
            'const SHORT_FOR := 2.6\nconst SHORT_FADE := 0.5\n## How long a counter hidden for being empty stays up when a refusal is about\n## it: long enough to read "0" once the flash has gone.\nconst BARE_FOR := 1.5\n\n## The spotlight on a key\'s button, the first time it is worth knowing\n'),
        cut('\t&"meat": $Panel/Box/Bag/Meat/Count,\n}\n@onready var _short: Label = $Panel/Box/Short\n@onready var _energy: EnergyBar = $Hotbar/Rows/Bar/Energy\n',
            '\t&"meat": $Panel/Box/Bag/Meat/Count,\n}\n## Material -> how many times its empty counter was put up for a refusal\n## (`_flash_bag`): only the latest may take it down again.\nvar _bared := {}\n@onready var _short: Label = $Panel/Box/Short\n@onready var _energy: EnergyBar = $Hotbar/Rows/Bar/Energy\n'),
        cut('func _ready() -> void:\n\t_build_spot()\n\t_hotbar.tool_picked.connect(tool_picked.emit)\n\t_hands.tool_picked.connect(tool_picked.emit)\n',
            'func _ready() -> void:\n\t_build_spot()\n\t# Empty-handed until `main.gd` says otherwise: a new game never shows the\n\t# scene\'s placeholder counts.\n\tfor resource: StringName in _bag:\n\t\t_bag[resource].text = ""\n\t\t_bag[resource].get_parent().hide()\n\t_hotbar.tool_picked.connect(tool_picked.emit)\n\t_hands.tool_picked.connect(tool_picked.emit)\n'),
        cut('\n## How much of something is in the bag, as `main.gd` words it. It flashes only\n## when it changed.\nfunc show_amount(resource: StringName, bag: String) -> void:\n\tif _bag[resource].text != bag:\n\t\t_flash(_bag[resource], GAIN)\n\t_bag[resource].text = bag\n\n\n',
            '\n## How much of something is in the bag, as `main.gd` words it. It flashes only\n## when it changed. A counter with nothing to say ("") is hidden, so the corner\n## is only as wide as what you carry.\nfunc show_amount(resource: StringName, bag: String) -> void:\n\tif _bag[resource].text != bag:\n\t\t_flash(_bag[resource], GAIN)\n\t_bag[resource].text = bag\n\t_bag[resource].get_parent().visible = bag != ""\n\n\n'),
        cut('\tif _sound:\n\t\t_sound.play(&"negar")\n\t_flash(_bag[resource], SHORT)\n\n\n',
            '\tif _sound:\n\t\t_sound.play(&"negar")\n\t_flash_bag(resource, SHORT)\n\n\n'),
        cut('\t\t_sound.play(&"negar")\n\tfor resource in _bag:\n\t\tif missing.is_empty() or missing.has(resource):\n\t\t\t_flash(_bag[resource], SHORT)\n\tif missing.is_empty():\n',
            '\t\t_sound.play(&"negar")\n\tfor resource in _bag:\n\t\tif missing.has(resource):\n\t\t\t_flash_bag(resource, SHORT)\n\t\telif missing.is_empty():\n\t\t\t_flash(_bag[resource], SHORT)\n\tif missing.is_empty():\n'),
        cut('\tif _sound:\n\t\t_sound.play(&"negar")\n\t_flash(_bag[resource], MISS)\n\n\n',
            '\tif _sound:\n\t\t_sound.play(&"negar")\n\t_flash_bag(resource, MISS)\n\n\n'),
        cut('\n\n## Flashes a label back down from `tone`. A number ticking over in a corner is\n## easy to miss while you are looking at your feet.\n',
            '\n\n## A refusal about a material: its bag counter flashes, and if it is hidden for\n## being empty it comes up as "0" for `BARE_FOR` first - a refusal about\n## something you have none of still has to point at something. "0" is never\n## what `show_amount` says (empty is ""), so it marks the counter as up for this.\nfunc _flash_bag(resource: StringName, tone: Color) -> void:\n\tvar count: Label = _bag[resource]\n\tif count.text == "" or count.text == "0":\n\t\tcount.text = "0"\n\t\tcount.get_parent().show()\n\t\t_bared[resource] = _bared.get(resource, 0) + 1\n\t\tvar mine: int = _bared[resource]\n\t\tget_tree().create_timer(BARE_FOR).timeout.connect(func() -> void:\n\t\t\tif count.text == "0" and _bared[resource] == mine:\n\t\t\t\tcount.text = ""\n\t\t\t\tcount.get_parent().hide())\n\t_flash(count, tone)\n\n\n## Flashes a label back down from `tone`. A number ticking over in a corner is\n## easy to miss while you are looking at your feet.\n'),
        cut('''##
## One count of each material in the corner, behind the picture of the bag
## (`Bubble.GLYPHS`' `bag`): what is on his back out of how much he can carry,
## which decides whether he can pick up one more. What is put by in the
## buildings is told where it is - the heap in the room, the inventory - and a
## price is paid out of both all the same; a second row of numbers in the
## corner was one more thing to read while walking for something you only
## need to know at a bench.

''', '''##
## Two counts of each material, because there are two answers, and they are two
## rows in the corner, each behind the picture of where it is: the bag
## (`Bubble.GLYPHS`' `bag`), what is on his back out of how much he can carry,
## which decides whether he can pick up one more; and the stores (`store`), what
## is put by in the buildings, a material at a time as its store is built. A
## price is paid out of both. They used to be the sum of the two in the corner
## and the bag over the quick bar, which said "you have twelve" and "you have
## three" about the same logs, and left you to work out where the other nine were.

'''),
        cut('''}
## Material -> how many times its empty counter was put up for a refusal
''', '''}
@onready var _stored := {
	&"wood": $Panel/Box/Store/Wood/Count,
	&"oak": $Panel/Box/Store/Oak/Count,
	&"yew": $Panel/Box/Store/Yew/Count,
	&"stone": $Panel/Box/Store/Stone/Count,
	&"obsidian": $Panel/Box/Store/Obsidian/Count,
	&"resin": $Panel/Box/Store/Resin/Count,
	&"herb": $Panel/Box/Store/Herb/Count,
	&"flax": $Panel/Box/Store/Flax/Count,
	&"fish": $Panel/Box/Store/Fish/Count,
	&"meat": $Panel/Box/Store/Meat/Count,
}
@onready var _stores: Control = $Panel/Box/Store
## Materials with a store built for them (`show_stores`).
var _open := {}
## Material -> how many times its empty counter was put up for a refusal
'''),
        cut('''var _bared := {}
@onready var _short: Label = $Panel/Box/Short
''', '''var _bared := {}
@onready var _seed: Label = $Panel/Box/Seed
@onready var _short: Label = $Panel/Box/Short
'''),
        cut('''@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Hotbar/Rows/Bar/Energy
@onready var _dial: Control = $Clock/Box/Dial
''', '''@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
'''),
        cut('''@onready var _minimap: Minimap = $Mini/Map

''', '''@onready var _minimap: Minimap = $Mini/Map
@onready var _box: VBoxContainer = $Panel/Box

'''),
        cut('''signal spot_ended

''', '''signal spot_ended
## The mission followed, under the energy bar: its title, and what it still
## wants in a row, icon and count. Built in code, because how many there are is
## the mission's to say.
var _mission: VBoxContainer
var _shown_mission := {}

'''),
        cut('''		_bag[resource].get_parent().hide()
	_hotbar.tool_picked.connect(tool_picked.emit)
''', '''		_bag[resource].get_parent().hide()
	_mission = VBoxContainer.new()
	_mission.add_theme_constant_override("separation", 2)
	_mission.hide()
	_box.add_child(_mission)
	_hotbar.tool_picked.connect(tool_picked.emit)
'''),
        cut('''
## How much of something is in the bag, as `main.gd` words it. It flashes only
## when it changed. A counter with nothing to say ("") is hidden, so the corner
## is only as wide as what you carry.
func show_amount(resource: StringName, bag: String) -> void:
	if _bag[resource].text != bag:
''', '''
## How much of something is in the bag, as `main.gd` words it, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
## A counter with nothing to say is hidden - "" in the bag, 0 in a store - so
## the corner is only as wide as what you have.
func show_amount(resource: StringName, bag: String, stored: int) -> void:
	if _bag[resource].text != bag:
'''),
        cut('''	_bag[resource].get_parent().visible = bag != ""

''', '''	_bag[resource].get_parent().visible = bag != ""
	if _stored[resource].text != str(stored):
		_flash(_stored[resource], GAIN)
	_stored[resource].text = str(stored)
	_show_kept()


## Which materials have a store built for them: only those show in the stores'
## row, the ones with something in it, and the row only once one has.
func show_stores(open: Dictionary) -> void:
	_open = open
	_show_kept()


func _show_kept() -> void:
	var any := false
	for resource: StringName in _stored:
		var shown: bool = _open.has(resource) and _stored[resource].text != "0"
		_stored[resource].get_parent().visible = shown
		any = any or shown
	_stores.visible = any

'''),
        cut('''			_flash_bag(resource, SHORT)
		elif missing.is_empty():
''', '''			_flash_bag(resource, SHORT)
			_flash(_stored[resource], SHORT)
		elif missing.is_empty():
'''),
        cut('''			_flash(_bag[resource], SHORT)
	if missing.is_empty():
''', '''			_flash(_bag[resource], SHORT)
			_flash(_stored[resource], SHORT)
	if missing.is_empty():
'''),
        cut('''
## Which seed you would sow and how much of it you have: the seed slot in the
## quick bar, lit when it is in your hands. Its name is the inventory's to say,
## where it is chosen; a line in the corner saying it again was one more thing
## to read while walking.
func show_seeds(seeds: Dictionary, sowing: int, in_hand: bool) -> void:
''', '''
## Which seed you would sow and how much of it you have, said twice on purpose:
## the seed slot in the quick bar, lit when it is in your hands, and its name in
## the corner.
##
## Two places for one fact, which is usually the thing this codebase avoids - and
## here it is right, because they answer different questions. The slot answers
## "which key", and a crop shrunk into a 22 pixel box is a coloured heap you can
## see but cannot *name*. The line answers "which one is that".
func show_seeds(seeds: Dictionary, sowing: int, in_hand: bool) -> void:
'''),
        cut('''	_seedbar.show_seed(sowing, seeds.get(sowing, 0), in_hand)

''', '''	_seedbar.show_seed(sowing, seeds.get(sowing, 0), in_hand)
	# No seed, no line: the empty slot already says so.
	_seed.visible = sowing != Crop.NONE
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]

'''),
        cut('''
## Nothing in the bag to put in the furrow: the slot flashes, because the slot
## is where you would go to fix it.
func deny_seed() -> void:
''', '''
## Nothing in the bag to put in the furrow. The slot flashes as well as the line,
## because the slot is where you would go to fix it.
func deny_seed() -> void:
'''),
        cut('''		_sound.play(&"negar")
	var tween := create_tween()
''', '''		_sound.play(&"negar")
	_flash(_seed, SHORT)
	var tween := create_tween()
'''),
        cut('''	_hands.show_tools({Toolkit.NONE: 1}, held)


''', '''	_hands.show_tools({Toolkit.NONE: 1}, held)


## The mission being followed (`main.gd`'s `_missions` row), or nothing. A
## count that is enough goes green, like on the missions page.
func show_mission(mission: Dictionary) -> void:
	if mission == _shown_mission:
		return
	_shown_mission = mission
	for child in _mission.get_children():
		child.queue_free()
	_mission.visible = not mission.is_empty()
	if mission.is_empty():
		return
	var title := Label.new()
	title.text = mission["title"]
	title.add_theme_color_override("font_color", Color(1.00, 0.86, 0.55))
	_mission.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if mission["needs"].is_empty():
		var ready := Label.new()
		ready.text = "Lista para construir"
		ready.add_theme_color_override("font_color", Color(0.62, 0.86, 0.45))
		row.add_child(ready)
	for need: Dictionary in mission["needs"]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 3)
		var icon := TextureRect.new()
		icon.texture = need["icon"]
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pair.add_child(icon)
		var count := Label.new()
		count.text = "%d/%d" % [mini(need["have"], need["want"]), need["want"]]
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if need["have"] >= need["want"]:
			count.add_theme_color_override("font_color", Color(0.62, 0.86, 0.45))
		pair.add_child(count)
		row.add_child(pair)
	_mission.add_child(row)


'''),
    ],
    "scenes/hud.tscn": [
        cut('''
[sub_resource type="StyleBoxEmpty" id="StyleBoxEmpty_do"]

''', '''
[sub_resource type="AtlasTexture" id="AtlasTexture_store"]
atlas = ExtResource("13_glyphs")
region = Rect2(560, 0, 28, 30)

'''),
        cut('''
[node name="Short" type="Label" parent="Panel/Box"]
''', '''
[node name="Store" type="HBoxContainer" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Store"]
layout_mode = 2
texture = SubResource("AtlasTexture_store")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Oak"]
layout_mode = 2
texture = ExtResource("15_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Oak"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Yew"]
layout_mode = 2
texture = ExtResource("19_yew")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Yew"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Obsidian"]
layout_mode = 2
texture = ExtResource("16_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Obsidian"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Resin"]
layout_mode = 2
texture = ExtResource("17_resin")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Resin"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Flax"]
layout_mode = 2
texture = ExtResource("18_flax")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Flax"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Fish"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Meat"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Seed" type="Label" parent="Panel/Box"]
layout_mode = 2
text = "Sin semillas"

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(120, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Short" type="Label" parent="Panel/Box"]
'''),
        cut('''
[node name="Energy" type="Control" parent="Hotbar/Rows/Bar"]
custom_minimum_size = Vector2(120, 30)
layout_mode = 2
size_flags_vertical = 4
script = ExtResource("5_energy")

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
''', '''
[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
'''),
        cut('''grow_vertical = 0
theme_override_styles/panel = SubResource("StyleBoxEmpty_do")

''', '''grow_vertical = 0

'''),
    ],
    "scripts/main.gd": [
        cut('\t\tif slot == _slot:\n\t\t\t_title = title)\n\tfor resource in _bag.carried:\n\t\t_show_stock(resource)\n\tif SaveGame.resume != SaveGame.NEW:\n\t\t_slot = SaveGame.resume\n',
            '\t\tif slot == _slot:\n\t\t\t_title = title)\n\tif SaveGame.resume != SaveGame.NEW:\n\t\t_slot = SaveGame.resume\n'),
        cut('## Materials that share their part of the bag (`Bag.SHARES`) show each their own,\n## and after the last of them, how full the part is: "6", then "2 = 8/10".\n## Alone it is just "6/10". Every counter is always up, nought included, so\n## the corner never changes size under you.\nfunc _show_stock(resource: StringName) -> void:\n\tvar sharing := _bag.sharing(resource)\n\tfor other: StringName in sharing:\n\t\tvar bag := "%d/%d" % [_bag.carried[other], Bag.CARRY]\n\t\tif sharing.size() > 1:\n\t\t\tbag = str(_bag.carried[other]) if other != sharing[-1] \\\n\t\t\t\telse "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]\n\t\t_hud.show_amount(other, bag)\n\t_player.carrying = _bag.carried\n',
            '## Materials that share their part of the bag (`Bag.SHARES`) show each their own,\n## and after the last of them, how full the part is: "6", then "2 = 8/10".\n##\n## Nothing is said of what he is not carrying - an empty string, and the HUD\n## hides that counter - so the corner is as small as the bag is light; the part\'s\n## load goes after the last member he does carry, alone it is just "6/10".\nfunc _show_stock(resource: StringName) -> void:\n\tvar sharing := _bag.sharing(resource)\n\tvar held := sharing.filter(func(other: StringName) -> bool:\n\t\treturn _bag.carried[other] > 0)\n\tfor other: StringName in sharing:\n\t\tvar bag := ""\n\t\tif _bag.carried[other] > 0:\n\t\t\tbag = str(_bag.carried[other])\n\t\t\tif other == held[-1]:\n\t\t\t\tbag = "%d/%d" % [_bag.carried[other], Bag.CARRY] if held.size() == 1 \\\n\t\t\t\t\telse "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]\n\t\t_hud.show_amount(other, bag)\n\t_player.carrying = _bag.carried\n'),
        cut('\t\t_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],\n\t\t\t&"bag", Bag.CARRY, resource]])\n\t# The count that says the part is full: the last of those sharing it.\n\t_hud.deny_bag(_bag.sharing(resource)[-1])\n\treturn true\n\n',
            '\t\t_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],\n\t\t\t&"bag", Bag.CARRY, resource]])\n\t# The count that says the part is full: the last of those sharing it that\n\t# he carries, the one showing the part\'s load - not one at nought, which\n\t# the HUD does not show.\n\tvar held := _bag.sharing(resource).filter(func(other: StringName) -> bool:\n\t\treturn _bag.carried[other] > 0)\n\t_hud.deny_bag(held[-1] if not held.is_empty() else resource)\n\treturn true\n\n'),
        cut('''	_refresh_craft()
	var who := _owner_of(site)
''', '''	_refresh_craft()
	_show_stores()
	var who := _owner_of(site)
'''),
        cut('''
## The corner's count of a material in the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
''', '''
## The corner's two counts of a material, the bag's and the stores', from the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
'''),
        cut('''					else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
		_hud.show_amount(other, bag)
	_player.carrying = _bag.carried
''', '''					else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
		_hud.show_amount(other, bag, _bag.stored.get(other, 0))
	_player.carrying = _bag.carried
'''),
        cut('''	_player.carrying = _bag.carried

''', '''	_player.carrying = _bag.carried
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))


## Which materials there is somewhere to store, for the HUD's stores' row: those
## a finished building `stores`.
func _show_stores() -> void:
	var open := {}
	for building: House in _all:
		for keeps: StringName in building.row()["stores"]:
			if building.finished() and _bag.carried.has(keeps):
				open[keeps] = true
	_hud.show_stores(open)

'''),
        cut('''		_bag.stored, _bag.harvest_store, _bag.seed_store)

''', '''		_bag.stored, _bag.harvest_store, _bag.seed_store)
	_hud.show_mission(_tracked_mission(missions))

'''),
        cut('''		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
''', '''		_show_stock(resource)
	_show_stores()
	_hud.show_energy(_energy, MAX_ENERGY)
'''),
    ],
    "scripts/key_pad.gd": [
        cut('''
## How wide a button of each kind is: enough for the longest word the action
## key says ("Hablar con Tarsa"), and never wider - a button that grew with its
## word pushed the whole column about every time something came within reach.
## How tall is the same rule: always the height a pictogram needs (`say`'s
## `sign`, `Bubble.GLYPH`, taller than the buttons' own 24-pixel icons), so the
## action button does not grow when it has something to do.
const WIDE := {&"do": 148.0}
## The plank round each button's picture and words (`PAD`), tighter than the
## theme's: the column sits on its own, with no panel round it, and the three
## planks are the frame - a quarter of the corner was frame and margin.
const PAD := Vector2(6.0, 3.0)

''', '''
## How big a button of each kind is. Both are 30 tall, because both carry a 24
## pixel icon: the picture is what you aim at with a mouse and the word is what
## tells you which one it is. Wide enough for the longest word the action key
## says ("Hablar con Tarsa"), and never wider: a button that grew with its word
## pushed the whole column about every time something came within reach.
const WIDE := {&"do": 152.0}
const TALL := {&"do": 30.0}

'''),
        cut('''	vertical = pad == DOWN
	add_theme_constant_override("separation", 2)
	for key in PADS[pad]:
''', '''	vertical = pad == DOWN
	add_theme_constant_override("separation", 4)
	for key in PADS[pad]:
'''),
        cut('''		add_child(_buttons[key["action"]])
		# Its frame is the theme's, known only once it is in the tree.
		var button: Button = _buttons[key["action"]]
		for look: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			var plank: StyleBox = button.get_theme_stylebox(look).duplicate()
			plank.content_margin_left = PAD.x
			plank.content_margin_right = PAD.x
			plank.content_margin_top = PAD.y
			plank.content_margin_bottom = PAD.y
			button.add_theme_stylebox_override(look, plank)
		button.custom_minimum_size = Vector2(WIDE[pad], PAD.y * 2.0 + Bubble.GLYPH.y)

''', '''		add_child(_buttons[key["action"]])

'''),
        cut('''	button.expand_icon = false
	button.clip_text = true
''', '''	button.expand_icon = false
	button.custom_minimum_size = Vector2(WIDE[pad], TALL[pad])
	button.clip_text = true
'''),
    ],
    "scripts/clock_dial.gd": [
        cut('''
## The eight moments drawn as a ring of strokes, like the hours on a dial, with
## the sun or the moon inside; the moment it is now is longer and lit.
##
''', '''
## The eight moments drawn as a ring of stones, with the sun or the moon inside.
##
'''),
        cut('''## Drawn rather than a sprite, for the same reason the energy bar is: it is
## eight lines and two circles, and a script that draws them cannot go out of
## step with `Clock.PHASES` the way a hand-made image would.
''', '''## Drawn rather than a sprite, for the same reason the energy bar is: it is
## eight squares and two circles, and a script that draws them cannot go out of
## step with `Clock.PHASES` the way a hand-made image would.
'''),
        cut('''
## Each stroke runs out from `RADIUS` (its middle) along its own spoke: `TICK`
## long, `TICK_NOW` for now, both `TICK_WIDE` thick.
const RADIUS := 13.0
''', '''
const RADIUS := 13.0
'''),
        cut('''const RADIUS := 13.0
const TICK := 4.0
const TICK_NOW := 7.0
const TICK_WIDE := 2.0
const DISC := 5.0
''', '''const RADIUS := 13.0
const PIP := 3.0
const PIP_NOW := 5.0
const DISC := 5.0
'''),
        cut('''		var angle := TAU * i / Clock.PHASES.size() - PI * 0.5
		var half := (TICK_NOW if i == _phase else TICK) * 0.5
		var spoke := Vector2(cos(angle), sin(angle))
		# Whole pixels at both ends, or a stroke lands on half a pixel and
		# comes out grey and blurred.
		draw_line((middle + spoke * (RADIUS - half)).round(),
			(middle + spoke * (RADIUS + half)).round(),
			STONE_NOW if i == _phase else STONE, TICK_WIDE)

''', '''		var angle := TAU * i / Clock.PHASES.size() - PI * 0.5
		var side := PIP_NOW if i == _phase else PIP
		var at := middle + Vector2(cos(angle), sin(angle)) * RADIUS
		# Round to whole pixels, or a 3-pixel stone lands on half a pixel and
		# comes out grey and four wide.
		draw_rect(Rect2((at - Vector2(side, side) * 0.5).round(), Vector2(side, side)),
			STONE_NOW if i == _phase else STONE)

'''),
    ],
}
