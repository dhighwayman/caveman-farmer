# 22 - Tarsa y los almacenes: una maestra que llega detrás de otro, la
# cantería, y un sitio donde dejar lo que no cabe en la bolsa.
CUTS = {
    "data/rutinas/tarsa.txt": [gone()],
    "scripts/folk.gd": [
        cut('''
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER},'''),
        drop("const MASON"),
        cut('''## `comes` and `after` say when a teacher sets off to find you: `&"cama"` the
## morning after your first night in your own bed, or `after` another teacher
## has taught you their tool, a little while after.''', '''## `comes` says when a teacher sets off to find you: `&"cama"`, the morning
## after your first night in your own bed.'''),
    ],
    "scripts/village.gd": [drop("const NEXT_TEACHER", "func next_after")],
    "scripts/house.gd": [
        drop("const STONEYARD_STAGES", "const STONEYARD"),
        cut('''
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": &"stone"},'''),
        cut('''"chimney": CHIMNEY,
		"stores": &""},''', '''"chimney": CHIMNEY},'''),
        cut(''', "chimney": null, "stores": &"wood"},''', ''', "chimney": null},'''),
        cut('''## `chimney` where smoke comes out, or nowhere; `stores` the material its
## room keeps (`Interior.ROOMS`' `store`), or nothing.
##
## Every building but the house is a shed with no front wall, so their `door`
## is not a gap in one: it is the middle of the open front, under the roof,
## where walking in is going in. `OUTSIDE` is where he comes out of every one.''', '''## `chimney` where smoke comes out, or nowhere.
##
## The workshop has no front wall, so its `door` is not a gap in one: it is the
## middle of the open front, under the roof, where walking in is going in.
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
        lines("	_village.next_after(who)"),
        cut("## Pays out of the bag and the stores (`Bag.take`), and shows what changed.",
            "## Pays out of the bag (`Bag.take`), and shows what changed."),
        drop("func _storable"),
        cut('''		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = _storable() != &""
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)''',
            '''		var host := _village.host
		if host:
			host.highlight(_village.ahead(true) == host)'''),
        cut('''## The action key in a room: the store, if you are at it with something for it -
## what you carry of what it keeps goes onto the heap - or else whoever works
## here, if you are facing them, or the hearth.
func _act_indoors() -> void:
	var keeps := _storable()
	if keeps != &"":
		# Handed over like anything else: hands out to the heap, and what goes
		# on it flies there.
		var heap := _room.store_spot()
		_player.face(heap - _player.position)
		if not _player.act(Player.GIVE):
			return
		Handover.pay(_entities, {keeps: _bag.carried[keeps]}, _player.position,
			heap - Handover.HANDS)
		await _player.action_hit
		_bag.put_away(keeps)
		_sound.play(&"recoger")
		_show_stock(keeps)
		return
	var person''', '''## The action key in a room: whoever works here, if you are facing them, or
## the hearth.
func _act_indoors() -> void:
	var person'''),
    ],
}
