# 26 - Dako y la caza: el último maestro, la lanza, la carne y el ahumadero.
CUTS = {
    "data/rutinas/dako.txt": [gone()],
    "scripts/folk.gd": [
        cut('''
	HUNTER: {"name": "Dako", "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER},'''),
        drop("const HUNTER"),
    ],
    "scripts/toolkit.gd": [
        lines("const SPEAR := 5"),
        cut('''
	SPEAR: {"name": "Lanza", "costs": {&"wood": 2, &"stone": 1},
		"uses": 15, "helps": Harvestable.GONE, "acts": Player.THROW,
		"icon": preload("res://assets/ui/icon_spear.png"),
		"sign": &"spear"},'''),
        cut("## Everything the six differ in.", "## Everything the five differ in."),
    ],
    "scripts/player.gd": [
        cut('''## Throwing the spear: drawn back over the shoulder and hurled.
const THROW := 11
'''),
        cut('''
	THROW: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},'''),
        cut("## How many walks that sheet stacks: bare hands and the six tools.\nconst WALKS := 7",
            "## How many walks that sheet stacks: bare hands and the five tools.\nconst WALKS := 6"),
    ],
    "scripts/tool_slot.gd": [
        cut('''## Where the seed keys start. Six tools take `1` to `6`, so the four crops take
## `7` to `0` - the tenth key, written `0` the way the keyboard has it - which is
## why a kind's number can still be its key with two tables sharing one row of
## keys, and why there is no eleventh of anything.
const SEED_KEY := 7''', '''## Where the seed keys start. Five tools take `1` to `5`, so the four crops take
## `6` to `9` - which is why a kind's number can still be its key with two
## tables sharing one row of keys.
const SEED_KEY := 6'''),
        cut("str(key() % 10)", "str(key())"),
    ],
    "scenes/craft_menu.tscn": [
        cut('text = "1-6 coge una herramienta, 7-0 una semilla. Para sembrar hace falta la azada."',
            'text = "1-5 coge una herramienta, 6-9 una semilla. Para sembrar hace falta la azada."'),
        node("Meat", "Center/Panel/Box/Columns/Bag/Counters"), ext("12_meat"),
    ],
    "scenes/hud.tscn": [
        node("Meat", "Panel/Box/Counters"), node("Meat", "Hotbar/Rows/Bag"), ext("12_meat"),
    ],
    "scripts/hud.gd": [
        lines('	&"meat": $Panel/Box/Counters/Meat/Count,',
              '	&"meat": $Hotbar/Rows/Bag/Meat/Count,'),
        cut('''## The line came back empty, or the spear went wide. Nothing changed, so the
## flash on what you were after *is* the news.
func deny_catch(resource := &"fish") -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_counts[resource], MISS)''', '''## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_counts[&"fish"], MISS)'''),
    ],
    "scripts/craft_menu.gd": [lines('	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,')],
    "scripts/handover.gd": [lines('	&"meat": preload("res://assets/ui/icon_meat.png"),')],
    "scripts/bubble.gd": [
        cut('''&"tired",
	&"spear", &"meat"]''', '''&"tired"]'''),
    ],
    "scripts/bag.gd": [
        cut('''const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne"}''', '''const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado"}'''),
        cut('''## Material -> how many on your back. Always all five, even at nought, because
## the HUD shows all five.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0, &"meat": 0}
## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks, the fish on the racks and the meat in the smokehouse.''',
            '''## Material -> how many on your back. Always all four, even at nought, because
## the HUD shows all four.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks and the fish on the racks.'''),
    ],
    "scripts/house.gd": [
        drop("const SMOKEHOUSE_STAGES", "const SMOKEHOUSE"),
        cut('''
	SMOKEHOUSE: {"name": "ahumadero", "stages": SMOKEHOUSE_STAGES,
		"sheet": preload("res://assets/smokehouse.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": &"meat"},'''),
        cut('''## The three stores the later teachers want, a picture a stage (`blows` 1): the
## first teachers' buildings have two pictures a stage, and these three - asked
## for when every picture was ten of PixelLab's generations - have the footing,
## the frame and the finished thing. Bruk's granary on its stilts, where the
## seed is kept; Ameka's fishing hut with its drying racks; the hunter's
## smokehouse, hung with meat. All three are built of what the land gives -
## wood, stone and thatch - and never of what you hunt or catch: that is what
## they are for, not what they are made of.''',
            '''## The stores the later teachers want, a picture a stage (`blows` 1): the
## first teachers' buildings have two pictures a stage, and these - asked for
## when every picture was ten of PixelLab's generations - have the footing, the
## frame and the finished thing. Bruk's granary on its stilts, where the seed is
## kept, and Ameka's fishing hut with its drying racks.'''),
    ],
    "scripts/interior.gd": [
        cut('''
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(96, 144), "hearth": Vector2.INF},'''),
        cut('''## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets.''', '''## fire pit, a pot, the nets, a stump and a bucket.'''),
    ],
    "scripts/critter.gd": [
        regex(r'"meat": \d, ', "", 2),
        cut("## off the ground throughout. `meat` is what one gives a hunter.",
            "## off the ground throughout."),
        drop("func running", "func hunted"),
    ],
    "scripts/main.gd": [
        drop("const THROW_REACH", "const THROW_ENERGY", "const HIT_SITTING",
             "const HIT_RUNNING", "func _prey", "func _hunt"),
        cut('''
# --------------------------------------------------------------------------
# Hunting
# --------------------------------------------------------------------------
'''),
        cut('''	# With a spear in your hands, an animal in range is what the key is for.
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			_hunt(prey)
			return
'''),
    ],
}
