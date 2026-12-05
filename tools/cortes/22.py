# 22 - Tarsa y los almacenes: una maestra que llega detrás de otro, la
# cantería, y un sitio donde dejar lo que no cabe en la bolsa.
CUTS = {
    "data/rutinas/tarsa.txt": [gone()],
    "data/lugares.txt": [lines("pedregal ")],
    "scenes/hud.tscn": [
        node("Store", "Panel/Box"),
        cut('''
[sub_resource type="AtlasTexture" id="AtlasTexture_store"]
atlas = ExtResource("13_glyphs")
region = Rect2(560, 0, 28, 30)
'''),
    ],
    "scripts/hud.gd": [
        drop("var _stored", "var _stores", "func show_stores"),
        lines("			_flash(_stored[resource], SHORT)"),
        cut('''## How much of something is in the bag, out of `most`, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
func show_amount(resource: StringName, carried: int, most: int, stored: int) -> void:
	var bag := "%d/%d" % [carried, most]
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag
	if _stored[resource].text != str(stored):
		_flash(_stored[resource], GAIN)
	_stored[resource].text = str(stored)''', '''## How much of something is in the bag, out of `most`. It flashes only when it
## changed.
func show_amount(resource: StringName, carried: int, most: int) -> void:
	var bag := "%d/%d" % [carried, most]
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag'''),
    ],
    "scripts/folk.gd": [
        cut('''
		"heap": "Y esa pila es para tu madera. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",'''),
        cut('''
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"meets": "Soy Tarsa. Urko me ha hablado de ti. Con un pico sacarás piedra de las rocas sin dejarte las manos.",
		"tells": "Trabajo la piedra. Si necesitas otro pico, búscame en la cantería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantería. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra.",
		"bench": "Aquí te hago un pico cuando lo necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ese montón es para tu piedra. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},'''),
        drop("const MASON"),
        cut('''## `comes` and `after` say when a teacher sets off to find you: `&"casa"` a
## little while after your house is finished, or `after` another teacher has
## taught you their tool, a little while after.''', '''## `comes` says when a teacher sets off to find you: `&"casa"`, a little
## while after your house is finished.'''),
    ],
    "scripts/village.gd": [drop("const NEXT_TEACHER", "func next_after")],
    "scripts/house.gd": [
        drop("const STONEYARD_STAGES", "const STONEYARD", "const STONEYARD_WALLS",
             "const STONEYARD_DOOR"),
        cut('''
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone"]},'''),
        cut('''"chimney": CHIMNEY,
		"stores": []},''', '''"chimney": CHIMNEY},'''),
        cut(''', "chimney": null, "stores": [&"wood"]},''', ''', "chimney": null},'''),
        cut('''## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): its materials, or none.
##
## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`). `OUTSIDE` is where he comes out of
## every one.''', '''## `chimney` where smoke comes out, or nowhere.
##
## The workshop has no front wall, so its `door` is not a gap in one: it is its
## whole open front, under the roof, and walking in anywhere is going in.
## `OUTSIDE` is where he comes out of both.'''),
        cut('''## walking in under the roof is going into its room (`Interior`), where Urko works
## and the wood is kept.''', '''## walking in under the roof is going into its room (`Interior`), where Urko
## works.'''),
    ],
    "scripts/interior.gd": [
        drop("func store_spot"),
        cut('''
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF},'''),
        regex(r'"store": Rect2\([^)]*\), ', "", 2),
        drop("const STORE_REACH", "func at_store", "var store_lit"),
        cut('''	if store_lit:
		var store: Rect2 = ROOMS[kind]["store"]
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
'''),
        cut('''const HEARTH_REACH := 48.0''', '''## How close to the hearth his feet have to be for the action key to reach it,
## and for it to ask.
const HEARTH_REACH := 48.0'''),
        cut('''## them; `store` the heap you put things in, or an empty rect; `master` where''',
            '''## them; `master` where'''),
        cut('''## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store.''', '''## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack.'''),
        cut('''## bottom one, which all three rooms are.''', '''## bottom one, which every room is.'''),
    ],
    "scripts/bag.gd": [
        drop("var stored", "func has_for", "func put_away"),
        cut('''## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling.''', '''## man bent double wiping his brow (`Player.STRAIN`).'''),
        cut('''## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out''', '''## Everything you have of each material: what every price is checked against
## and paid out of.
func stock() -> Dictionary:
	return carried.duplicate()'''),
        cut('''## Pays out of the bag first and the stores after: what is on your back is what
## you would hand over, and the store makes up the rest. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		var from_bag := mini(costs[resource], carried[resource])
		carried[resource] -= from_bag
		var rest: int = costs[resource] - from_bag
		if rest > 0:
			stored[resource] -= rest
			if stored[resource] <= 0:
				stored.erase(resource)''', '''## Pays out of the bag. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		carried[resource] -= costs[resource]'''),
        cut('''## Takes up to `most` of a material, out of the bag first and then the store,
## and says how many came. What a building is handed: the store is yours
## wherever you are (`stock`), so a log stack in the carpentry builds the house
## as well as anything on your back does.
func take_out(resource: StringName, most: int) -> int:
	var from_bag := mini(most, carried[resource])
	carried[resource] -= from_bag
	var from_store := mini(most - from_bag, stored.get(resource, 0))
	if from_store > 0:
		stored[resource] -= from_store
		if stored[resource] <= 0:
			stored.erase(resource)
	return from_bag + from_store''', '''## Takes up to `most` of a material out of the bag, and says how many came.
## What a building is handed.
func take_out(resource: StringName, most: int) -> int:
	var amount := mini(most, carried[resource])
	carried[resource] -= amount
	return amount'''),
    ],
    "scripts/main.gd": [
        cut('''## first themselves - what talking to them at their bench is for - and then
## the store. Every step checks he is still in the room, because he can walk
## out halfway through.''', '''## what talking to them at their bench is for. It checks he is still in the
## room first, because he can walk out before they start.'''),
        cut('''
	# Talking opens the bench, which pauses everything: the store waits for it
	# to close, and for what they were saying to end.
	while get_tree().paused or (is_instance_valid(host) and host.voice().busy()):
		await get_tree().process_frame
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var signs := (building.row()["stores"] as Array).map(func(keeps: StringName) -> Variant:
		return Handover.ICONS[keeps])
	host.say([[KeyPad.keyed(row["heap"])] + signs + [&"arrow", &"store"]])'''),
        lines("	_village.next_after(who)"),
        cut("## Pays out of the bag and the stores (`Bag.take`), and shows what changed.",
            "## Pays out of the bag (`Bag.take`), and shows what changed."),
        drop("func _storable"),
        cut('''		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = not _storable().is_empty()
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)''',
            '''		var host := _village.host
		if host:
			host.highlight(_village.ahead(true) == host)'''),
        drop("func _store", "func _show_stores"),
        regex(r"^\t_show_stores\(\)\n", ""),
        cut('''## The corner's two counts of a material, the bag's and the stores', from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.carried[resource], Bag.CARRY,
		_bag.stored.get(resource, 0))''', '''## The corner's count of a material, from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.carried[resource], Bag.CARRY)'''),
        cut('''## The action key in a room: the store, if you are at it with something for it -
## what you carry of what it keeps goes onto the heap - or else whoever works
## here, if you are facing them, or the hearth: cold, the key lights it;
## burning, in your own room, you lie down beside it - the same rule as outside,
## a fire to sleep by.
func _intent_indoors() -> Array:
	var keeps := _storable()
	if not keeps.is_empty():
		return ["Guardar", _store.bind(keeps)]
	var person''', '''## The action key in a room: whoever works here, if you are facing them, or the
## hearth: cold, the key lights it; burning, in your own room, you lie down
## beside it - the same rule as outside, a fire to sleep by.
func _intent_indoors() -> Array:
	var person'''),
    ],
}
