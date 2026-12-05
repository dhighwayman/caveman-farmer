# 26 - Dako y la caza: el último maestro, la lanza, la carne y el ahumadero.
CUTS = {
    "data/rutinas/dako.txt": [gone()],
    "data/lugares.txt": [lines("cazadero ")],
    "scripts/folk.gd": [
        cut('''
	HUNTER: {"name": "Dako", "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"meets": "Soy Dako, cazador. Con una lanza puedes cazar conejos y ardillas, y tener carne.",
		"tells": "Acércate despacio: un animal quieto es más fácil de cazar {gather} que uno que huye.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi ahumadero. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne.",
		"bench": "Aquí te hago una lanza cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ahí cuelga la carne. Acércate con la tuya y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true}},'''),
        drop("const HUNTER"),
    ],
    "scripts/toolkit.gd": [
        lines("const SPEAR := 5"),
        cut('''
	SPEAR: {"name": "Lanza", "verb": "Cazar", "costs": {&"wood": 2, &"stone": 1},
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
        cut('''## The seed's, after the tools: six tools take `1` to `6`, so it is `7`.
const SEED_KEY := 7''', '''## The seed's, after the tools: five tools take `1` to `5`, so it is `6`.
const SEED_KEY := 6'''),
    ],
    "scenes/craft_menu.tscn": [
        node("Meat", "Center/Panel/Box/Columns/Bag/Counters"), ext("12_meat"),
    ],
    "scenes/hud.tscn": [
        node("Meat", "Panel/Box/Bag"), node("Meat", "Panel/Box/Store"), ext("12_meat"),
    ],
    "scripts/hud.gd": [
        lines('	&"meat": $Panel/Box/Bag/Meat/Count,',
              '	&"meat": $Panel/Box/Store/Meat/Count,'),
        cut('''## The line came back empty, or the spear went wide. Nothing changed, so the
## flash on what you were after *is* the news.
func deny_catch(resource := &"fish") -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_bag[resource], MISS)''', '''## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_bag[&"fish"], MISS)'''),
    ],
    "scripts/craft_menu.gd": [lines('	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,')],
    "scripts/handover.gd": [lines('	&"meat": preload("res://assets/ui/icon_meat.png"),')],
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
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"meat"]},'''),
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
        drop("func running", "func hunted", "const STRUCK", "const KNOCK", "const TOSS",
             "const TUMBLE", "const LIE", "const SINK", "const DUST", "const DUST_TINT",
             "var _dust", "func _tumble", "func _thud"),
        cut('''
	draw_set_transform(Vector2.ZERO)
	if _dust < 0.0:
		return
	# Six specks kicked out sideways and fading, whole pixels.
	for i in 6:
		var way := Vector2.from_angle(PI + i * PI / 5.0) * Vector2(1.0, 0.5)
		var at := (way * (4.0 + 10.0 * _dust)).round()
		draw_rect(Rect2(at, Vector2(2.0, 2.0)), Color(DUST_TINT, 1.0 - _dust))'''),
    ],
    "scripts/villager.gd": [
        cut('''## One blow at the work: they lean into it and something flies off it. The
## last of a hunter's is the spear going.''', '''## One blow at the work: they lean into it and something flies off it.'''),
        cut('''
	if last and trade.get("spear", false):
		Handover.throw(get_parent(), Toolkit.KINDS[Toolkit.SPEAR]["icon"], position,
			position + Vector2.from_angle(_row * TAU / Player.HEADINGS) * 64.0)'''),
    ],
    "scripts/main.gd": [
        drop("const THROW_REACH", "const THROW_ENERGY", "const HIT_SITTING",
             "const HIT_RUNNING", "func _prey", "func _hunt"),
        cut('''
# --------------------------------------------------------------------------
# Hunting
# --------------------------------------------------------------------------
'''),
        cut('''	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			return [Toolkit.KINDS[Toolkit.SPEAR]["verb"], _hunt.bind(prey)]
'''),
    ],
}
