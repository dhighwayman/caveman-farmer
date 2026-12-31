class_name Bag
extends RefCounted

## What you have: what is on your back, what is in the stores, the tools you have
## made, the seeds you carry, what you harvested and what you have to eat.
##
## Only the arithmetic. `main.gd` owns one and is the only thing that calls it -
## it is still the one place that spends materials, it just does the sums here -
## and it says on screen what changed, because the HUD is its to talk to. Every
## dictionary holds only what exists: an exhausted entry is erased, so `has()` is
## the question.

## The bag is places (`row`): everything he carries - materials, seed, crops,
## dishes, works, finds - is a stack of at most `STACK` of one thing in a place,
## and he starts with `ROW` of them, a small bag: 8, then 16 and 24 with
## Bruk's sacks. Out of places, reaching for more is a man
## bent double wiping his brow (`Player.STRAIN`). The stores are where the rest
## goes: what is in them counts as yours wherever you are (`stock`), and in the
## village the inventory puts everything away at once, so a full bag is a walk
## home, not a ceiling. One rule for everything, where there used to be ten of
## each material, parts of the bag shared, a row for the rest and a limit per
## seed: the one question is whether there is a place left.
const ROW := 8
const STACK := 20

## The sacks Bruk sews (`Folk.KINDS`' `sacks`), one after the other: how many
## places the new one has, and its price in flax and herbs - his own field's -
## so buying one is a bag of his stuff swapped for a bigger bag. A row on his
## bench past everything else (`SACK_ROW` + its number).
const SACKS := [
	{"name": "Saco de lino", "places": 16, "costs": {&"flax": 5, &"herb": 5},
		"does": "El doble de huecos en la mochila: dieciséis.",
		"icon": preload("res://assets/ui/icon_sack_15.png")},
	{"name": "Saco grande", "places": 24, "costs": {&"flax": 8, &"herb": 7},
		"does": "Veinticuatro huecos en la mochila.",
		"icon": preload("res://assets/ui/icon_sack_20.png")},
]
const SACK_ROW := 300

## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana",
	&"resin": "resina", &"flax": "lino", &"yew": "tejo"}


## What a building's store keeps when it keeps seed rather than a material
## (`House.KINDS`' `stores`): every crop's grain at once, in `seed_store`.
const SEEDS := &"seeds"
## And when it keeps what the field gives besides its seed - the cantina's pots:
## every crop at once, in `harvest_store`.
const HARVEST := &"harvest"

## Material -> how many on your back. Always all of them, even at nought,
## because the HUD shows all of them.
var carried := {&"wood": 0, &"oak": 0, &"yew": 0, &"stone": 0, &"obsidian": 0,
	&"resin": 0, &"herb": 0, &"flax": 0, &"fish": 0, &"meat": 0}
## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks, the fish on the racks and the meat in the smokehouse.
var stored := {}
## Toolkit kind -> uses left, and what is in your hands: a tool, nothing
## (`Toolkit.NONE`, `0` in the quick bar), or a handful of grain (`GRAIN`).
var tools := {}
var held := Toolkit.NONE
## Seed in the hand, of whichever crop `sowing` says: the one thing held that is
## not a tool. Below `Toolkit.NONE` so it can never be a tool's number.
const GRAIN := -2
## Crop kind -> grains of it in the bag, stacked in places like anything else,
## and which crop the hoe is set to put in the ground. The grain *is*
## the seed: sowing spends one and harvesting hands several back. What does not
## fit goes in the granary's jars, `seed_store`, which sowing takes from too.
var seeds := {}
var seed_store := {}
var sowing := Crop.NONE
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. In the bag as far as it has room
## (`row_room`); put away, it goes in the cantina's pots, `harvest_store`,
## which cooking takes from too.
var harvest := {}
var harvest_store := {}
## Dish kind -> how many cooked and not yet eaten.
var dishes := {}
## Errand kind -> how many found and carried, and how many handed over: what the
## villagers keep of what you brought them, for what they will make of it.
var finds := {}
var finds_given := {}
## Work kind -> how many made and not yet set down (`Work.KINDS`), and which one
## is in your hands when `held` is `WORK`.
var works := {}
var placing := Work.FENCE
## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3
## What a place holds (`row`), in the order the bag shows them. Out of
## places, nothing more is taken: a harvest leaves the rest in the field, and
## the cook or Ruma will not make you something you have no room for.
const ROW_CROP := 0
const ROW_DISH := 1
const ROW_WORK := 2
const ROW_MATERIAL := 3
const ROW_SEED := 4
const ROW_FIND := 5
const ROW_ORDER := [ROW_MATERIAL, ROW_SEED, ROW_CROP, ROW_DISH, ROW_WORK, ROW_FIND]
## A dish in your hands, to eat: `eating` says which.
const DISH := -4
var eating := -1
## Fish or meat in your hands, to eat raw or roast at a fire (`Dish.RAW`):
## `raw` says which.
const RAW := -5
var raw := &"fish"
## Fossils: the market's money (`Market`). In a pouch of their own, not in the
## bag's places - they are what you pay with, not what you carry home.
var fossils := 0
## What the quick bar's last slot (`ToolSlot.SEED_KEY`) puts in your hands:
## `GRAIN`, `DISH` or `WORK`, whichever the inventory last gave you. One slot
## for everything you carry to use up, as one is for the seed of every crop.
var item := GRAIN
## Tool kind -> true for the masters' tools you have (`Toolkit.MASTERS`): the
## same slot as the plain one, and it never wears out.
var masters := {}
## How many of Bruk's `SACKS` you have bought, and so how many places the bag
## has: every limit of the bag asks this, never `ROW`.
var sacks := 0
var places: int:
	get:
		return ROW if sacks == 0 else SACKS[sacks - 1]["places"]


## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out


func can_pay(costs: Dictionary) -> bool:
	return enough(stock(), costs)


func shortfall(costs: Dictionary) -> Dictionary:
	return missing(stock(), costs)


## Pays out of the bag first and the stores after: what is on your back is what
## you would hand over, and the store makes up the rest. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		var from_bag := mini(costs[resource], carried[resource])
		carried[resource] -= from_bag
		var rest: int = costs[resource] - from_bag
		if rest > 0:
			stored[resource] -= rest
			if stored[resource] <= 0:
				stored.erase(resource)


## Whether there is no room on your back for any more of this. Nothing (`&""`)
## always fits.
func full(resource: StringName) -> bool:
	return resource != &"" and room(resource) <= 0


## How many more of a material fit on your back.
func room(resource: StringName) -> int:
	return row_room(ROW_MATERIAL, resource)


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] += clampi(amount, 0, room(resource))


## Takes up to `most` of a material, out of the bag first and then the store,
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


## Whether there is anything in the bag a store of `keeps` would take.
func has_for(keeps: StringName) -> bool:
	if keeps == SEEDS:
		return not seeds.is_empty()
	if keeps == HARVEST:
		return not harvest.is_empty()
	return carried.get(keeps, 0) > 0


## How much a store of `keeps` holds: a material's heap, or every grain or
## crop put away, all kinds together.
func kept(keeps: StringName) -> int:
	if keeps == SEEDS:
		return seed_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if keeps == HARVEST:
		return harvest_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	return stored.get(keeps, 0)


## Empties what the bag holds of `keeps` into its store - a material, or every
## grain for the granary - and says how much went.
func put_away(keeps: StringName) -> int:
	if keeps == SEEDS:
		var grains := 0
		for kind: int in seeds:
			seed_store[kind] = seed_store.get(kind, 0) + seeds[kind]
			grains += seeds[kind]
		seeds.clear()
		return grains
	if keeps == HARVEST:
		var gathered := 0
		for kind: int in harvest:
			harvest_store[kind] = harvest_store.get(kind, 0) + harvest[kind]
			gathered += harvest[kind]
		harvest.clear()
		return gathered
	var amount: int = carried[keeps]
	carried[keeps] = 0
	if amount > 0:
		stored[keeps] = stored.get(keeps, 0) + amount
	return amount


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func helping(prop_kind: int) -> int:
	if tools.get(held, 0) <= 0:
		return Toolkit.NONE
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


## Puts finds in the bag, as many as fit, and says how many went in.
func give_find(find: int, amount: int) -> int:
	var room := mini(amount, row_room(ROW_FIND, find))
	if room > 0:
		finds[find] = finds.get(find, 0) + room
	return maxi(room, 0)


## A new one, or one as good as new: making one you already carry renews it,
## because two axes of different wear in the same hands is not a choice worth
## having. Straight into empty hands.
func make(kind: int) -> void:
	tools[kind] = Toolkit.KINDS[kind]["uses"]
	if held == Toolkit.NONE:
		held = kind


## A master's tool, paid for: it takes the plain one's slot for good, and its
## finds are what the villagers kept of your errands, used up, and then what
## you carry of them.
func make_master(kind: int) -> void:
	var finds_cost: Dictionary = Toolkit.MASTERS[kind]["finds"]
	for find: int in finds_cost:
		var owed: int = finds_cost[find]
		for pile: Dictionary in [finds_given, finds]:
			var spent := mini(owed, pile.get(find, 0))
			owed -= spent
			pile[find] = pile.get(find, 0) - spent
			if pile[find] <= 0:
				pile.erase(find)
	masters[kind] = true
	make(kind)


## Uses a tool up by one job, and drops it when there is nothing left of it.
## A master's never wears.
func wear(kind: int) -> void:
	if masters.has(kind):
		return
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE


## Every grain you have of a crop, in the bag and the granary together: what
## sowing can spend.
func seeds_of(kind: int) -> int:
	return seeds.get(kind, 0) + seed_store.get(kind, 0)


## Crop -> every grain of it you have, only the crops you have any of.
func all_seeds() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			out[kind] = seeds_of(kind)
	return out


## Takes one grain, out of the bag first and the granary after, and forgets the
## crop entirely when that was the last one.
func take_seed(kind: int) -> void:
	var from := seeds if seeds.has(kind) else seed_store
	from[kind] -= 1
	if from[kind] <= 0:
		from.erase(kind)
	if seeds_of(kind) <= 0:
		sowing = first_seed()
	# The last grain of everything sown: the hand is empty.
	if sowing == Crop.NONE and held == GRAIN:
		held = Toolkit.NONE


## Into the bag, as much as fits; the rest is lost, and nothing is refused for
## it - a bush or a harvest is worth having for its herbs or its crop anyway.
## The first seed you ever see is the one the hoe is set to, so that finding
## one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room := row_room(ROW_SEED, kind)
	if room > 0:
		seeds[kind] = seeds.get(kind, 0) + mini(amount, room)
	if sowing == Crop.NONE:
		sowing = kind


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func first_seed() -> int:
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			return kind
	return Crop.NONE


## Into the bag, as much of a harvest as it has room for; the rest is left in
## the field.
func give_harvest(kind: int, amount: int) -> void:
	var fits := mini(amount, row_room(ROW_CROP, kind))
	if fits > 0:
		harvest[kind] = harvest.get(kind, 0) + fits


## What the bag holds, what by what: everything carried but the tools, which
## are in your hands or on your belt (the quick bar), not in a place.
func _row_of(what: int) -> Dictionary:
	match what:
		ROW_MATERIAL:
			return carried
		ROW_SEED:
			return seeds
		ROW_DISH:
			return dishes
		ROW_WORK:
			return works
		ROW_FIND:
			return finds
	return harvest


## The bag as it stands, a place each: `[what, kind, how many]`, at most
## `STACK` in a place - `ROW_ORDER`, each kind in table order (the materials
## in `carried`'s) and its full stacks first.
func row() -> Array:
	var out := []
	for what: int in ROW_ORDER:
		var have := _row_of(what)
		var kinds := have.keys()
		if what != ROW_MATERIAL:
			kinds.sort()
		for kind: Variant in kinds:
			var left: int = have[kind]
			while left > 0:
				out.append([what, kind, mini(left, STACK)])
				left -= STACK
	return out


## How many more of something fit in the bag: what its last stack still takes,
## and a stack's worth for every empty place.
func row_room(what: int, kind: Variant) -> int:
	var have: int = _row_of(what).get(kind, 0)
	return (STACK - have % STACK) % STACK + maxi(0, places - row().size()) * STACK


## Every crop you have, the bag and the cantina's pots together: what the cook
## checks a dish against.
func all_harvest() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		var have: int = harvest.get(kind, 0) + harvest_store.get(kind, 0)
		if have > 0:
			out[kind] = have
	return out


## Pays a dish's price in crops, out of the bag first and the pots after.
## Check `enough(all_harvest(), costs)` first.
func take_harvest(costs: Dictionary) -> void:
	for kind: int in costs:
		var rest: int = costs[kind]
		for from: Dictionary in [harvest, harvest_store]:
			var taken := mini(rest, from.get(kind, 0))
			rest -= taken
			if taken > 0:
				from[kind] -= taken
				if from[kind] <= 0:
					from.erase(kind)


## One more of a dish, cooked; the first is the one the last slot holds.
func cook(kind: int) -> void:
	dishes[kind] = dishes.get(kind, 0) + 1
	if eating < 0:
		eating = kind


## One fewer, eaten; the hand moves on to another dish, or is empty when
## that was the last of any.
func eat(kind: int) -> void:
	dishes[kind] -= 1
	if dishes[kind] <= 0:
		dishes.erase(kind)
	if dishes.has(eating):
		return
	eating = dishes.keys().min() if not dishes.is_empty() else -1
	if eating < 0 and held == DISH:
		held = Toolkit.NONE


## How many of what the last slot holds you have, and whether it is any:
## grain of the crop sown, the dish, the work.
func items() -> int:
	match item:
		DISH:
			return dishes.get(eating, 0)
		WORK:
			return works.get(placing, 0)
		RAW:
			return carried.get(raw, 0)
	return seeds_of(sowing) if sowing != Crop.NONE else 0


## One more work made, into the bag.
func make_work(kind: int) -> void:
	works[kind] = works.get(kind, 0) + 1


## One work set down out of the bag; out of your hands too when it was the last.
func set_down(kind: int) -> void:
	works[kind] -= 1
	if works[kind] <= 0:
		works.erase(kind)
		if held == WORK and placing == kind:
			held = Toolkit.NONE


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks, "eating": eating, "item": item,
		"raw": raw, "fossils": fossils}


## And back.
func restore(data: Dictionary) -> void:
	# Games saved before oak and obsidian were materials have none of them: the
	# saved bag goes over the noughts, not in place of them.
	for resource: StringName in data["carried"]:
		carried[resource] = data["carried"][resource]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	seed_store = data["seed_store"]
	sowing = data["sowing"]
	# Games saved before the cantina have no harvest in them: nothing yet.
	harvest = data.get("harvest", {})
	harvest_store = data.get("harvest_store", {})
	dishes = data.get("dishes", {})
	finds = data.get("finds", {})
	finds_given = data.get("finds_given", {})
	# Games saved before Ruma's workshop have made nothing of his.
	works = data.get("works", {})
	placing = data.get("placing", Work.FENCE)
	# Games saved before the masters' tools have none of them.
	masters = data.get("masters", {})
	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And before the last slot held more than seed.
	eating = data.get("eating", -1)
	item = data.get("item", GRAIN)
	raw = data.get("raw", &"fish")
	fossils = data.get("fossils", 0)
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)


# --------------------------------------------------------------------------
# Prices, for anything that has one
# --------------------------------------------------------------------------

## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], NAMES[resource]])
	return " + ".join(parts)


## Whether some amounts are enough for a bill. Lives here rather than in each of
## the places that ask, so a greyed-out button and the refusal behind it can
## never disagree.
static func enough(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## What some amounts are short of a bill: resource -> how many more, only the
## ones that are short. Empty is "you can pay", which is `enough` said the other
## way round, and the two are written next to each other so they cannot come
## apart.
static func missing(carried: Dictionary, costs: Dictionary) -> Dictionary:
	var missing := {}
	for resource in costs:
		var short: int = costs[resource] - carried.get(resource, 0)
		if short > 0:
			missing[resource] = short
	return missing


## A shortfall as one line of Spanish: "Falta 1 madera", "Faltan 2 madera y 1
## piedra". Plural on the verb when more than one thing is missing in all, which
## is how anybody would say it.
static func lacking(missing: Dictionary) -> String:
	var total := 0
	for resource in missing:
		total += missing[resource]
	return ("Faltan " if total > 1 else "Falta ") + listed(missing)


## Amounts as they would be said: "1 madera", "1 madera y 2 piedra", "2 madera,
## 1 piedra y 1 hierba".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], NAMES[resource]])
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]
