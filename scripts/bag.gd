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

## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling. It is the bag he starts
## with: Bruk sews bigger ones (`SACKS`), and `carry` is what the one on his
## back holds.
const CARRY := 10

## The sacks Bruk sews (`Folk.KINDS`' `sacks`), one after the other: how much
## of each thing the new one holds, and its price in flax and herbs - his own
## field's, and each a full part of the bag before it (flax shares the herb's),
## so buying one is a bag of his stuff swapped for a bigger bag. A row on his
## bench past everything else (`SACK_ROW` + its number).
const SACKS := [
	{"name": "Saco de lino", "carry": 15, "costs": {&"flax": 5, &"herb": 5},
		"does": "Caben quince de cada cosa en vez de diez.",
		"icon": preload("res://assets/ui/icon_sack_15.png")},
	{"name": "Saco grande", "carry": 20, "costs": {&"flax": 8, &"herb": 7},
		"does": "Caben veinte de cada cosa.",
		"icon": preload("res://assets/ui/icon_sack_20.png")},
]
const SACK_ROW := 300

## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana",
	&"resin": "resina", &"flax": "lino", &"yew": "tejo"}

## Materials that go in the same part of the bag as another, and share its
## `carry`: oak and yew with the wood, obsidian and resin with the stone, flax
## with the herb. Ten logs is an armful whatever tree they came off, and the bag
## is not a set of ten pockets.
const SHARES := {&"oak": &"wood", &"yew": &"wood", &"obsidian": &"stone", &"resin": &"stone",
	&"flax": &"herb"}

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
## Crop kind -> grains of it in the bag, at most `carry` of each like a
## material, and which crop the hoe is set to put in the ground. The grain *is*
## the seed: sowing spends one and harvesting hands several back. What does not
## fit goes in the granary's jars, `seed_store`, which sowing takes from too.
var seeds := {}
var seed_store := {}
var sowing := Crop.NONE
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. At most `carry` of each in the bag, like seed;
## the rest goes in the cantina's pots, `harvest_store`, which cooking takes from too.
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
## Tool kind -> true for the masters' tools you have (`Toolkit.MASTERS`): the
## same slot as the plain one, and it never wears out.
var masters := {}
## How many of Bruk's `SACKS` you have bought, and so how much of each thing
## fits on your back: every limit of the bag asks this, never `CARRY`.
var sacks := 0
var carry: int:
	get:
		return CARRY if sacks == 0 else SACKS[sacks - 1]["carry"]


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


## How many more of a material fit on your back: `carry` less everything
## carried that shares its part of the bag (`SHARES`).
func room(resource: StringName) -> int:
	return carry - load_of(resource)


## How much is carried in the part of the bag a material goes in: it and every
## material that shares it.
func load_of(resource: StringName) -> int:
	var total := 0
	for other: StringName in sharing(resource):
		total += carried[other]
	return total


## Every material in the same part of the bag as this one, itself included, in
## `carried`'s order: the HUD says the part's load after the last of them.
func sharing(resource: StringName) -> Array[StringName]:
	var part: StringName = SHARES.get(resource, resource)
	var out: Array[StringName] = []
	for other: StringName in carried:
		if SHARES.get(other, other) == part:
			out.append(other)
	return out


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


## Puts finds in the bag, as many as fit (`carry` of each, like materials), and
## says how many went in.
func give_find(find: int, amount: int) -> int:
	var room := mini(amount, carry - finds.get(find, 0))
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


## Into the bag, as much as fits. The first seed you ever see is the one the hoe
## is set to, so that finding one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room: int = carry - seeds.get(kind, 0)
	if room > 0:
		seeds[kind] = seeds.get(kind, 0) + mini(amount, room)
	if sowing == Crop.NONE:
		sowing = kind


## Whether there is no room on your back for any more of this crop's grain.
func seeds_full(kind: int) -> bool:
	return seeds.get(kind, 0) >= carry


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func first_seed() -> int:
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			return kind
	return Crop.NONE


## Into the bag, as much of a harvest as fits.
func give_harvest(kind: int, amount: int) -> void:
	var room: int = carry - harvest.get(kind, 0)
	if room > 0:
		harvest[kind] = harvest.get(kind, 0) + mini(amount, room)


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


## One more of a dish, cooked.
func cook(kind: int) -> void:
	dishes[kind] = dishes.get(kind, 0) + 1


## One fewer, eaten.
func eat(kind: int) -> void:
	dishes[kind] -= 1
	if dishes[kind] <= 0:
		dishes.erase(kind)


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
		"masters": masters, "sacks": sacks}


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
