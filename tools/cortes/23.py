# 23 - Tarsa y los almacenes: una maestra que llega detrás de otro, la
# cantería, y un sitio donde dejar lo que no cabe en la bolsa.
CUTS = {
    "data/rutinas/tarsa.txt": [gone()],
    "scripts/folk.gd": [
        cut('''
	MASON: {"name": "Tarsa", "home": Vector2i(79, 181), "focus": &"piedra",
		"roam": 3, "says": [&"stone", &"arrow", &"pick"], "teaches": Toolkit.PICK,
		"builds": House.STONEYARD, "site": Vector2i(79, 178), "after": ELDER},'''),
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
## The two workshops have no front wall, so their `door` is not a gap in one:
## it is the middle of the open front, under the roof, where walking in is going
## in. `OUTSIDE` is where he comes out of all three.''', '''## `chimney` where smoke comes out, or nowhere.
##
## The workshop has no front wall, so its `door` is not a gap in one: it is the
## middle of the open front, under the roof, where walking in is going in.
## `OUTSIDE` is where he comes out of both.'''),
        cut('''## walking in under the roof is going into its room (`Interior`), where Urko works
## and the wood is kept.''', '''## walking in under the roof is going into its room (`Interior`), where Urko
## works.'''),
    ],
    "scripts/interior.gd": [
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
        cut('''## Every building has one now, and they are rows of `ROOMS`, keyed by
## `House.KINDS`: your hut, Urko's carpentry and Tarsa's stoneyard. Each is one
## PixelLab `create_room`, used as it came: walls, floor and furniture painted
## together. Which is why the furniture needs `blocks` - a room picture has no
## idea what can be walked through. The two workshops have two things the hut
## does not: a `store`, the heap their material is kept in - the log stack, the
## stacked blocks - which is where you put down what you carry, and a `master`
## spot, where whoever works there is standing when you come in.''', '''## Every building has one now, and they are rows of `ROOMS`, keyed by
## `House.KINDS`: your hut and Urko's carpentry. Each is one PixelLab
## `create_room`, used as it came: walls, floor and furniture painted together.
## Which is why the furniture needs `blocks` - a room picture has no idea what
## can be walked through. The carpentry has a `master` spot, where Urko is
## standing when you come in.'''),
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
        drop("var stored", "func put_away"),
        cut('''## What you have: what is on your back, what is in the stores and the tools you
## have made.''', '''## What you have: what is on your back and the tools you have made.'''),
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
        cut('''
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about.
		var keeps: StringName = _inside_of.row()["stores"]
		_room.store_lit = keeps != &"" and not facing and _bag.carried[keeps] > 0 \\
			and _room.at_store(_player.position)'''),
        cut('''	if _room.at_hearth(_player.position) and not _room.lit:
		_light_hearth()
		return
	var keeps: StringName = _inside_of.row()["stores"]
	if keeps == &"" or not _room.at_store(_player.position):
		return
	if _bag.carried[keeps] <= 0:
		_hud.deny_bag(keeps)
		return
	if not _player.act(Player.PLANT):
		return
	await _player.action_hit
	_bag.put_away(keeps)
	_sound.play(&"recoger")
	_show_stock(keeps)''', '''	if _room.at_hearth(_player.position) and not _room.lit:
		_light_hearth()'''),
    ],
}
