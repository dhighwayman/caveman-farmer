# 69. Una mochila de huecos

La mochila había ido acumulando reglas, una por lección: diez de cada material,
partes compartidas (el roble y el tejo con la madera, la obsidiana y la resina
con la piedra, el lino con la hierba), una hilera de diez huecos para la
cosecha, los platos y las obras, otro límite para cada semilla y otro para cada
hallazgo. Cada regla tenía su sentido, pero juntas había que pensar demasiado
para saber si cabía algo más.

Ahora hay **una sola regla**: la mochila tiene huecos (8 al empezar, una mochila pequeña) y en cada
hueco va una pila de hasta 20 de una sola cosa, sea material, semilla, cosecha,
plato, obra o hallazgo. Si queda un hueco, o sitio en la última pila de lo que
recoges, cabe. Los sacos de Bruk ya no dan más de cada cosa: dan más huecos (16
y luego 24).

Y como una mochila de huecos se llena antes de cosas sueltas, el inventario
tiene un botón nuevo, **Guardar todo**: en el pueblo, o dentro de uno de sus
edificios, lleva cada cosa al almacén del edificio terminado que la guarda, todo
de una vez.

## La mochila

En `Bag`, la hilera de la lección 62 se convierte en la mochila entera. `row()`
ya repartía la cosecha, los platos y las obras en pilas; ahora reparte también
los materiales, las semillas y los hallazgos, en el orden de `ROW_ORDER`.
`row_room` dice cuánto más cabe de algo: lo que le queda a su última pila más
una pila entera por cada hueco libre. Todo lo que antes miraba `carry` (`room`,
`give_seed`, `give_find`) pregunta ahora a `row_room`. Desaparecen `SHARES`,
`load_of` y `sharing`, y `carry` deja su sitio a `places`, que viene de los
sacos:

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`**

```gdscript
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

## Everything you have ever had some of, for good: a material, or a crop's grain
## (by its number). What you have never found is not shown, in the corner or the
## inventory - a counter at nought for something you cannot have yet is one
## more thing to read and a spoiler besides.
var known := {}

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


## Notes as known whatever you now have any of, in the bag or the stores.
func discover() -> void:
	for resource: StringName in carried:
		if carried[resource] + stored.get(resource, 0) > 0:
			known[resource] = true
	for kind: int in Crop.KINDS:
		if seeds_of(kind) > 0:
			known[kind] = true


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
		"known": known}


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
	# Games saved before then know what they have, at least.
	known = data.get("known", {})
	discover()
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
```
<!-- /código -->

## La esquina

La esquina del HUD ya no dice «7/10» de cada material ni la carga de cada
parte: sólo cuántos llevas de cada cosa. Cuántos huecos quedan lo dice el
inventario, que es donde se miran. Cuando algo no cabe, parpadean las cifras
de la esquina:

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=21 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="15_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="16_obsidian"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_resin.png" id="17_resin"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_flax.png" id="18_flax"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_yew.png" id="19_yew"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Script" path="res://scripts/village_panel.gd" id="20_village"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)

[sub_resource type="StyleBoxEmpty" id="StyleBoxEmpty_do"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Panel" type="PanelContainer" parent="."]
offset_left = 4.0
offset_top = 4.0
offset_right = 4.0
offset_bottom = 4.0

[node name="Box" type="VBoxContainer" parent="Panel"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Bag" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
custom_minimum_size = Vector2(14, 15)
layout_mode = 2
size_flags_vertical = 0
texture = SubResource("AtlasTexture_bag")
expand_mode = 1
stretch_mode = 5

[node name="Timber" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("2_wood")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("15_oak")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("19_yew")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Line1" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Rock" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("3_stone")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("16_obsidian")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("17_resin")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Line2" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Greens" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("4_herb")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("18_flax")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Line3" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Food" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("8_fish")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("12_meat")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Line4" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Grain" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Trigo" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Cebada" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Lentejas" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Guisantes" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(16, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Short" type="Label" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_colors/font_color = Color(1, 0.62, 0.5, 1)

[node name="Clock" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -4.0
offset_top = 4.0
offset_right = -4.0
offset_bottom = 4.0
grow_horizontal = 0

[node name="Box" type="HBoxContainer" parent="Clock"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Dial" type="Control" parent="Clock/Box"]
custom_minimum_size = Vector2(32, 32)
layout_mode = 2
script = ExtResource("6_dial")

[node name="Text" type="VBoxContainer" parent="Clock/Box"]
layout_mode = 2
theme_override_constants/separation = 2
alignment = 1

[node name="Day" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Día 1"

[node name="Moment" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Amanecer"

[node name="Upkeep" type="PanelContainer" parent="."]
script = ExtResource("20_village")

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_top = -4.0
offset_bottom = -4.0
grow_horizontal = 2
grow_vertical = 0

[node name="Rows" type="VBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
script = ExtResource("7_row")
holds = 1

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")
holds = 2

[node name="Vigor" type="PanelContainer" parent="."]

[node name="Energy" type="Control" parent="Vigor"]
custom_minimum_size = Vector2(96, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Do" type="PanelContainer" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -4.0
offset_top = -4.0
offset_right = -4.0
offset_bottom = -4.0
grow_horizontal = 0
grow_vertical = 0
theme_override_styles/panel = SubResource("StyleBoxEmpty_do")

[node name="Keys" type="BoxContainer" parent="Do"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"do"

[node name="Mini" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Map" type="Control" parent="Mini"]
layout_mode = 2
mouse_filter = 2
script = ExtResource("14_mini")

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```
<!-- /código -->

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you have, what you carry, what you have
## left in you, where the day is, and what is in your hands.
##
## One count of each material in the corner, behind the picture of the bag
## (`Bubble.GLYPHS`' `bag`): what is on his back. A column for the woods, the
## stones, the herbs, the food and the grain of each crop - seed is carried like
## anything else, so it is counted like anything else. How many of the bag's
## places are taken is the inventory's to say, not the corner's. Lines between the columns, numbers flush right and the
## pictures at half their size keep it a table rather than a heap. What is
## put by in the buildings is told where it is - the heap in the room, the
## inventory - and a price is paid out of both all the same; a second row of
## numbers in the corner was one more thing to read while walking for
## something you only need to know at a bench.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, or `Toolkit.NONE` for
## the hands; and the last slot, whatever `main.gd` has put in it.
signal tool_picked(kind: int)
signal item_picked

## The gap between the quick bar and the energy beside it.
const BESIDE := 10.0
## And between the village's panel and the clock, which are two things to read
## rather than one line.
const APART := 24.0

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN := Color(2.0, 1.8, 0.6)
const MISS := Color(0.45, 0.60, 0.85)
const SHORT := Color(2.0, 0.6, 0.5)
## How long the line saying what is missing stays up, and how long it takes to go.
const SHORT_FOR := 2.6
const SHORT_FADE := 0.5

## The spotlight on a key's button, the first time it is worth knowing
## (`Thought.HINTS`' `key`): everything else goes this dark but him and what he
## is saying, the button's frame pulses `GLOW` every `PULSE` seconds, and it all
## goes the moment the key is pressed, the action button says something else, or
## after `SPOT_FOR` seconds of being ignored.
const SPOT_DARK := 0.72
const SPOT_IN := 0.35
const SPOT_FOR := 10.0
const SPOT_MARGIN := 6.0
const PULSE := 0.8
const GLOW := Color(1.00, 0.86, 0.45)
const SPOT_SHADER := """
shader_type canvas_item;
uniform vec2 size;
uniform vec4 key;
uniform vec4 speaker;
uniform vec4 place;
uniform float dark;
// How far outside a rounded rectangle a point is, in pixels.
float outside(vec2 p, vec4 box, float round) {
	vec2 half_size = box.zw * 0.5 - round;
	vec2 d = abs(p - box.xy - box.zw * 0.5) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - round;
}
void fragment() {
	vec2 p = UV * size;
	float lit = max(1.0 - smoothstep(0.0, 6.0, outside(p, key, 4.0)),
		1.0 - smoothstep(0.0, 24.0, outside(p, speaker, 16.0)));
	lit = max(lit, 1.0 - smoothstep(0.0, 24.0, outside(p, place, 16.0)));
	COLOR = vec4(0.0, 0.0, 0.0, dark * (1.0 - lit));
}
"""

@onready var _bag := {
	&"wood": $Panel/Box/Bag/Timber/Wood/Count,
	&"oak": $Panel/Box/Bag/Timber/Oak/Count,
	&"yew": $Panel/Box/Bag/Timber/Yew/Count,
	&"stone": $Panel/Box/Bag/Rock/Stone/Count,
	&"obsidian": $Panel/Box/Bag/Rock/Obsidian/Count,
	&"resin": $Panel/Box/Bag/Rock/Resin/Count,
	&"herb": $Panel/Box/Bag/Greens/Herb/Count,
	&"flax": $Panel/Box/Bag/Greens/Flax/Count,
	&"fish": $Panel/Box/Bag/Food/Fish/Count,
	&"meat": $Panel/Box/Bag/Food/Meat/Count,
}
## Crop -> its grain's count, as a material's.
@onready var _grain := {
	Crop.TRIGO: $Panel/Box/Bag/Grain/Trigo/Count,
	Crop.CEBADA: $Panel/Box/Bag/Grain/Cebada/Count,
	Crop.LENTEJA: $Panel/Box/Bag/Grain/Lentejas/Count,
	Crop.GUISANTE: $Panel/Box/Bag/Grain/Guisantes/Count,
}
@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Vigor/Energy
@onready var _panel: Control = $Panel
@onready var _vigor: Control = $Vigor
@onready var _bar: Control = $Hotbar
@onready var _upkeep: VillagePanel = $Upkeep
@onready var _clock: Control = $Clock
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
## The day's number and its weather (`show_weather`), written together.
var _day_number := 1
var _sky := ""
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Rows/Bar/Slots
@onready var _hands: ToolRow = $Hotbar/Rows/Bar/Hands
@onready var _seedbar: ToolRow = $Hotbar/Rows/Bar/Seeds
@onready var _fade: ColorRect = $Fade
@onready var _do: KeyPad = $Do/Keys
@onready var _minimap: Minimap = $Mini/Map

## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null
var _short_tween: Tween
var _action := "-"
## The spotlight: the dark, the frame round the key, which key (`&""` when
## there is none) and, for the action key, which word, whose balloon it leaves
## lit, and how dark it is now.
var _spot: ColorRect
var _ring: Control
var _spot_key := &""
var _spot_word := ""
var _spot_on: Speech = null
var _spot_level := 0.0
var _spot_tween: Tween
var _spot_since := 0.0
var _spot_place := Callable()

## The spotlight has gone, however it went: for a lesson in several steps to
## take the next.
signal spot_ended

## The picture on the action button for each word the key can say
## (`main.gd`'s `_intent`): the pictograms people talk in, so the button and the
## balloons are one language and a glance says which job the key is on. A word
## missing here keeps the button's own hand.
const SIGNS := {
	"Talar": &"axe", "Picar": &"pick", "Recoger": &"bag", "Recolectar": &"herb",
	"Arrancar": &"wood", "Hablar": &"hello", "Cazar": &"spear", "Entregar": &"arrow",
	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist", "Comer": &"energy",
}


func _ready() -> void:
	_build_spot()
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: item_picked.emit())
	# The energy is its own panel, left of the quick bar rather than in it: what
	# you have left in you is not one of the things in your hands.
	_bar.item_rect_changed.connect(_beside_bar)
	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The village's upkeep, left of the clock, the same way.
	_clock.item_rect_changed.connect(_beside_clock)
	_upkeep.resized.connect(_beside_clock)
	_beside_clock.call_deferred()
	# The grain's pictures are drawn, as the seed slot's are (`Crop.draw_seeds`),
	# at half the size, like every picture in the corner.
	for kind: int in _grain:
		var icon: Control = _grain[kind].get_parent().get_node(^"Icon")
		icon.draw.connect(func() -> void:
			icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			Crop.draw_seeds(icon, kind, Rect2(Vector2.ZERO, icon.size * 2.0)))


## Puts the energy's panel just left of the quick bar, as tall as it, so the
## two read as one line along the bottom. The bar is centred and the energy is
## not part of it, so it follows the bar rather than pushing it off the middle.
func _beside_bar() -> void:
	var width := _vigor.get_combined_minimum_size().x
	_vigor.size = Vector2(width, _bar.size.y)
	_vigor.position = Vector2(_bar.position.x - width - BESIDE, _bar.position.y)


## Puts the village's panel just left of the clock, level with its top.
func _beside_clock() -> void:
	var size := _upkeep.get_combined_minimum_size()
	_upkeep.size = size
	_upkeep.position = Vector2(_clock.position.x - size.x - APART, _clock.position.y)


## What the village eats a day, what the stores hold, how it feels and what
## tomorrow's dawn will lack: see `VillagePanel`.
func show_village(upkeep: Dictionary, stores: Dictionary, mood: int,
		short: Dictionary) -> void:
	_upkeep.show_village(upkeep, stores, mood, short)


## A villager brought a load of `keeps` home: see `VillagePanel.brought`.
func village_brought(keeps: StringName) -> void:
	_upkeep.brought(keeps)


func use_sound(sound: Sound) -> void:
	_sound = sound


## How much of something is in the bag, as `main.gd` words it. It flashes only
## when it changed.
func show_amount(resource: StringName, bag: String) -> void:
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag


## Shows only what you have ever found (`Bag.known`): a material's row, a
## crop's grain, a column once anything in it is and the rules between the
## columns that are up. The corner itself, the bag's sign in it, is always up:
## it is where what you pick up will go.
func show_known(known: Dictionary) -> void:
	for resource: StringName in _bag:
		_bag[resource].get_parent().visible = known.has(resource)
	for kind: int in _grain:
		_grain[kind].get_parent().visible = known.has(kind)
	var row := _panel.get_node(^"Box/Bag")
	var children := row.get_children()
	for column in children:
		if column is VBoxContainer:
			column.visible = column.get_children().any(func(child: Control) -> bool:
				return child is HBoxContainer and child.visible)
	var seen := false
	for i in children.size():
		var child: Control = children[i]
		if child is VSeparator:
			child.visible = seen and children[i + 1].visible
		elif child is VBoxContainer and child.visible:
			seen = true


## The bag is full: its counts flash, the same refusal noise as every other,
## because the bag is what was wrong.
func deny_bag() -> void:
	if _sound:
		_sound.play(&"negar")
	for count: Label in _bag.values() + _grain.values():
		if count.get_parent().visible:
			_flash(count, SHORT)


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
##
## `missing` is `Bag.shortfall`: only those counters flash, and a line under
## them says how many more of each, because "not enough" sends you off to fetch
## you do not know how much. Empty is a refusal that was not about the bag at all
## (the wrong place for a fire, say), and then every counter flashes as before.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _bag:
		if missing.is_empty() or missing.has(resource):
			_flash(_bag[resource], SHORT)
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.visible = true
	# The line is in the corner, which is not up before anything is found.
	_panel.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)


## The line came back empty, or the spear went wide. Nothing changed, so the
## flash on what you were after *is* the news.
func deny_catch(resource := &"fish") -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_bag[resource], MISS)


## What the quick bar's last slot holds (`Bag.item`) and how many of it: the
## seed of `crop`, or a dish's or a work's `picture`; lit when it is in your
## hands. Its name is the inventory's to say, where it is chosen; a line in the
## corner saying it again was one more thing to read while walking.
func show_item(crop: int, picture: Texture2D, count: int, in_hand: bool) -> void:
	_seedbar.show_seed(crop, count, in_hand, picture)


## How much grain of each crop is in the bag.
func show_grain(seeds: Dictionary) -> void:
	for kind: int in _grain:
		var count := str(seeds.get(kind, 0))
		if _grain[kind].text != count:
			_flash(_grain[kind], GAIN)
		_grain[kind].text = count


## Nothing in the bag to put in the furrow: the slot flashes, because the slot
## is where you would go to fix it.
func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	var tween := create_tween()
	tween.tween_property(_seedbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day_number = day
	_write_day()


## The day's weather beside its number: nothing for a clear day.
func show_weather(kind: int) -> void:
	_sky = "" if kind == Weather.CLEAR else Weather.KINDS[kind]["name"].to_lower()
	_write_day()


func _write_day() -> void:
	_day.text = "Día %d" % _day_number + (", %s" % _sky if _sky != "" else "")


## What the action key would do now, on its button, or nothing: the word and
## its picture.
func show_action(word: String) -> void:
	if _spot_key == &"gather" and _spot_word != "" and word != _spot_word:
		_unspot()
	if word == _action:
		return
	_action = word
	var sign: Texture2D = null
	if SIGNS.has(word):
		var glyph := AtlasTexture.new()
		glyph.atlas = Bubble.SIGNS
		glyph.region = Rect2(Vector2(Bubble.GLYPHS.find(SIGNS[word]) * Bubble.GLYPH.x, 0.0),
			Bubble.GLYPH)
		sign = glyph
	_do.say(&"gather", word, sign)


func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	_hotbar.show_tools(tools, held, masters)
	_hands.show_tools({Toolkit.NONE: 1}, held)


## Lights up `key`'s button - the action key's only while it says `word` - and
## `voice`'s balloon with whoever is under it, and darkens the rest; see
## `SPOT_DARK`.
##
## `word` empty is the action key whatever it says, for a lesson about what to
## walk up to; `place`, if given, answers a rect on screen to light as well -
## something in the world being pointed out, not the one talking about it.
func spotlight(key: StringName, word: String, voice: Speech, place := Callable()) -> void:
	if key == &"gather" and word != "" and _action != word:
		return
	_spot_key = key
	_spot_word = word
	_spot_on = voice
	_spot_place = place
	_spot_since = 0.0
	_spot.show()
	_ring.show()
	_fade_spot(1.0)


## Ends the spotlight from outside: whatever it lit has gone, or Esc put it
## away. Whether there was one to end.
func unspot() -> bool:
	if _spot_key == &"":
		return false
	_unspot()
	return true


func _unspot() -> void:
	_spot_key = &""
	# Deferred: whoever is waiting may light the next thing at once, and the
	# fade out started below must not swallow it.
	spot_ended.emit.call_deferred()
	_fade_spot(0.0).tween_callback(func() -> void:
		if _spot_key == &"":
			_spot.hide()
			_ring.hide())


## Where the lit key's button is.
func _key_rect() -> Rect2:
	return _do.rect_of(_spot_key)


func _fade_spot(level: float) -> Tween:
	if _spot_tween:
		_spot_tween.kill()
	_spot_tween = create_tween()
	_spot_tween.tween_property(self, "_spot_level", level, SPOT_IN)
	return _spot_tween


## The dark and the frame, made here rather than in the scene because they are
## one shader and one `_draw` that nothing else touches. Over everything but
## the blink, which has to cover them too.
func _build_spot() -> void:
	_spot = ColorRect.new()
	_spot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SPOT_SHADER
	_spot.material = ShaderMaterial.new()
	_spot.material.shader = shader
	_spot.hide()
	add_child(_spot)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_ring.hide()
	add_child(_ring)
	move_child(_fade, -1)


func _process(delta: float) -> void:
	if not _spot.visible:
		return
	if _spot_key != &"":
		_spot_since += delta
		if _spot_since > SPOT_FOR:
			_unspot()
	var key := _key_rect().grow(SPOT_MARGIN)
	var speaker := Rect2()
	if is_instance_valid(_spot_on):
		speaker = _spot_on.on_screen().grow(SPOT_MARGIN)
	var size := _spot.get_rect().size
	_spot.material.set_shader_parameter("size", size)
	_spot.material.set_shader_parameter("key",
		Vector4(key.position.x, key.position.y, key.size.x, key.size.y))
	_spot.material.set_shader_parameter("speaker",
		Vector4(speaker.position.x, speaker.position.y, speaker.size.x, speaker.size.y))
	var place := Rect2()
	if _spot_place.is_valid():
		place = (_spot_place.call() as Rect2).grow(SPOT_MARGIN)
	_spot.material.set_shader_parameter("place",
		Vector4(place.position.x, place.position.y, place.size.x, place.size.y))
	_spot.material.set_shader_parameter("dark", SPOT_DARK * _spot_level)
	_ring.queue_redraw()


## A frame round the action button, breathing, on top of the dark.
func _draw_ring() -> void:
	var box := _key_rect().grow(3.0)
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / PULSE)
	var colour := GLOW
	colour.a = _spot_level * (0.45 + 0.55 * breath)
	_ring.draw_rect(box, colour, false, 2.0)
	_ring.draw_rect(box.grow(2.0 + roundf(breath * 2.0)),
		Color(GLOW, colour.a * 0.4), false, 1.0)


## Pressing the key ends it, at once, whatever the key was going to do: what it
## was about has been understood, and a key that opens a screen over this one
## pauses the fade. Not handled, so the key still does it.
func _input(event: InputEvent) -> void:
	if _spot_key != &"" and event.is_action_pressed(_spot_key):
		_unspot()
		_spot_tween.kill()
		_spot_level = 0.0
		_spot.hide()
		_ring.hide()


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)


## Flashes a label back down from `tone`. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
func _flash(label: Label, tone: Color) -> void:
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(tone)


## What the corner map shows, asked for as it draws: see `Minimap`.
func watch_map(you: Callable, buildings: Callable, fires: Callable,
		mission: Callable) -> void:
	_minimap.you = you
	_minimap.buildings = buildings
	_minimap.fires = fires
	_minimap.mission = mission


## And the villagers on it: see `Minimap`.
func watch_people(people: Callable, beckoning: Callable) -> void:
	_minimap.people = people
	_minimap.beckoning = beckoning


## The blocks of the world seen so far, for the corner map's fog.
func map_seen(blocks: PackedByteArray) -> void:
	_minimap.seen(blocks)


## Off indoors, where there is no world round him to show.
func show_minimap(on: bool) -> void:
	$Mini.visible = on
```
<!-- /código -->

## El inventario

Su título dice los huecos ocupados, «Mochila (5 de 8)». La columna de la mochila era una lista de materiales con su almacén al lado,
una fila de semillas, una hilera para lo demás y, bajo el retrato, los
hallazgos. Ahora es una cuadrícula de huecos, ocho por fila, con tantas
casillas como el saco más grande y sólo visibles las del saco que tienes. Cada
casilla es un `ToolSlot` de semilla: si tiene dibujo, lo pinta; si no, pinta el
grano de su cultivo. Al hacer clic en una semilla, un plato o una obra, lo coges
en la mano. Debajo están el botón «Guardar todo» y lo que hay en los almacenes:

<!-- código: scenes/craft_menu.tscn -->
**`scenes/craft_menu.tscn`**

```ini
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]

[sub_resource type="AtlasTexture" id="AtlasTexture_portrait"]
atlas = ExtResource("4_player")
region = Rect2(0, 104, 54, 52)

[node name="CraftMenu" type="CanvasLayer"]
layer = 9
process_mode = 3
script = ExtResource("1_craft")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Center" type="CenterContainer" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Panel" type="PanelContainer" parent="Center"]
layout_mode = 2

[node name="Box" type="VBoxContainer" parent="Center/Panel"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Title" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_font_sizes/font_size = 14
text = "Inventario"
horizontal_alignment = 1

[node name="Columns" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 16
alignment = 1

[node name="Who" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Cavernícola"

[node name="Portrait" type="TextureRect" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(54, 52)
layout_mode = 2
texture = SubResource("AtlasTexture_portrait")
expand_mode = 1
stretch_mode = 5

[node name="Day" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Día 1"

[node name="Energy" type="Control" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(104, 30)
layout_mode = 2
script = ExtResource("3_energy")

[node name="Bag" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="ToolsHeading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Herramientas"

[node name="Tools" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("2_row")

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
alignment = 2

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
theme_type_variation = &"CloseButton"
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```
<!-- /código -->

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The inventory: who you are, what you carry, and what you are in the middle
## of - two tabs, `Mochila` and `Misiones`, switched with the mouse or `Tab`.
## What a building still wants it says itself, in a balloon over it, but only
## while you are near it; the missions tab is the list you take with you, and
## the one you follow (`mission_tracked`) is marked on the maps.
##
## One screen rather than two, because a character sheet and an inventory answer
## the same question — what have I got. Making things is not here: tools are made
## by the people who know how, on their own bench (`Bench`). It stops the world
## while it is open, like the quit dialog, and for the same reason: reading a
## list is not something to do while the day turns.

signal tool_picked(kind: int)
## Which crop to sow next: the seed slot of the quick bar holds it from then on.
signal seed_picked(kind: int)
## Which mission to follow on the maps: its `id`.
signal mission_tracked(id: int)
## A dish clicked on its shelf: taken in hand, to eat with the action key.
signal dish_picked(kind: int)
## A work clicked on its shelf: taken in hand, to set down.
signal work_picked(kind: int)
## "Guardar todo": everything with a store into it (`main.gd`'s `_store_all`).
signal store_all
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close
@onready var _columns: Control = $Center/Panel/Box/Columns

## A mission: a title, the step it is on, and a line per thing it still wants - its icon, how many of it you have and how many it wants, green
## once you have enough. A mission is `main.gd`'s to work out (`_missions`);
## this only lays it out, so a mission wanting something other than materials
## is a line with a different icon and nothing new here.
const DONE := Color(0.62, 0.86, 0.45)
const STEP := Color(0.72, 0.66, 0.55)
const TITLE := Color(1.00, 0.86, 0.55)
var _missions: VBoxContainer
## The two pages and their tabs.
var _pages: Array[Control] = []
var _tabs: Array[Button] = []
var _page := 0

## The bag (`Bag.row`): a box per place, as many as the biggest sack has, the
## ones the bag you have does not shown; and what is in each as it was last
## shown, `[what, kind, how many]`, for a click to know what it took up.
var _row_slots: Array[ToolSlot] = []
var _row := []
## How many places to a line.
const ACROSS := 8
## Over the bag: "Mochila (7 de 16)".
var _row_title: Label
var _store_button: Button
## What is in the stores, under the bag: yours too and every price can take
## it, but it is not on your back, so it is said apart, dimmer.
var _stores: GridContainer
const KEPT := Color(0.72, 0.66, 0.55)
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	_build_row()
	_build_stores()
	_build_missions()
	_build_tabs()


## `Tab` turns the page. In `_input`, before the GUI, because `Tab` is also
## what moves keyboard focus, and here it should not.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_TAB:
		_turn_to((_page + 1) % _pages.size())
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Always on the bag, whichever page it was closed on: the inventory is
	# opened to look at what you have.
	_turn_to(0)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart. `row` is the
## bag (`Bag.row`) and `places` how many it has; `sowing`, `placing` and
## `eating` what is in your hands, or none; `stores` what the stores hold
## (`main.gd`'s `_in_stores`); `homes` whether "Guardar todo" would put anything
## away from where you stand.
func show_state(tools: Dictionary, held: int, energy: int, most: int, day: int,
		sowing: int, missions: Array, row: Array, places: int, placing: int,
		eating: int, stores: Dictionary, homes: bool) -> void:
	_show_missions(missions)
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	# Each place its stack, framed in gold when it is the seed, the dish or the
	# work in your hands; the empty places empty, and the ones a bigger sack
	# would add not there at all.
	_row = row
	for i in _row_slots.size():
		var slot := _row_slots[i]
		slot.visible = i < places
		if i >= row.size():
			slot.picture = null
			slot.kind = Crop.NONE
			slot.tooltip_text = ""
			slot.show_tool(0, false)
			continue
		var what: int = row[i][0]
		var kind: Variant = row[i][1]
		slot.picture = null if what == Bag.ROW_SEED else _row_picture(what, kind)
		slot.kind = kind if what == Bag.ROW_SEED else Crop.NONE
		slot.tooltip_text = _row_name(what, kind)
		slot.show_tool(row[i][2], what == Bag.ROW_SEED and kind == sowing
			or what == Bag.ROW_DISH and kind == eating
			or what == Bag.ROW_WORK and kind == placing)
	_row_title.text = "Mochila (%d de %d)" % [row.size(), places]
	_store_button.disabled = not homes
	_show_stores(stores)


func _build_missions() -> void:
	_missions = VBoxContainer.new()
	_missions.add_theme_constant_override("separation", 4)
	_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The scroll clips at its edge, and a button flush against it loses the
	# right side of its frame.
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", 6)
	inset.add_child(_missions)
	scroll.add_child(inset)
	scroll.visible = false
	_columns.get_parent().add_child(scroll)
	_columns.get_parent().move_child(scroll, _columns.get_index() + 1)
	_pages = [_columns, scroll]


## The tabs, under the title: one button a page, one of them pressed. They
## never take the keyboard, so `Cerrar` keeps it.
func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for name in ["Mochila", "Misiones"]:
		var tab := Button.new()
		tab.text = name
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size.x = 90.0
		tab.pressed.connect(_turn_to.bind(_tabs.size()))
		row.add_child(tab)
		_tabs.append(tab)
	_columns.get_parent().add_child(row)
	_columns.get_parent().move_child(row, _columns.get_index())
	_turn_to(0)


## Shows a page. The missions page takes the bag page's size, measured while
## it was up, so the window does not jump from one to the other.
func _turn_to(page: int) -> void:
	if _pages[0].visible and _columns.size != Vector2.ZERO:
		_pages[1].custom_minimum_size = _columns.size
	_page = page
	for i in _pages.size():
		_pages[i].visible = i == page
		# The theme draws a pressed button barely apart from the others, so the
		# open tab says so in the titles' gold.
		if i == page:
			_tabs[i].add_theme_color_override("font_color", TITLE)
			_tabs[i].add_theme_color_override("font_pressed_color", TITLE)
		else:
			_tabs[i].remove_theme_color_override("font_color")
			_tabs[i].remove_theme_color_override("font_pressed_color")
	_tabs[page].button_pressed = true


## Lays the missions out again from scratch: there are a handful, and they
## change a stage at a time.
func _show_missions(missions: Array) -> void:
	for child in _missions.get_children():
		child.queue_free()
	if missions.is_empty():
		_missions.add_child(_label("Nada pendiente.", STEP))
	for mission: Dictionary in missions:
		if mission != missions[0]:
			var gap := Control.new()
			gap.custom_minimum_size.y = 6.0
			_missions.add_child(gap)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var title := _label(mission["title"], TITLE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		if mission["tracked"]:
			head.add_child(_label("En el HUD", DONE))
		else:
			var follow := Button.new()
			follow.text = "Seguir"
			follow.pressed.connect(mission_tracked.emit.bind(mission["id"]))
			head.add_child(follow)
		_missions.add_child(head)
		_missions.add_child(_label(mission["step"], STEP))
		for need: Dictionary in mission["needs"]:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 4)
			var icon := TextureRect.new()
			icon.texture = need["icon"]
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			line.add_child(icon)
			var enough: bool = need["have"] >= need["want"]
			var count := _label("%d/%d %s" % [mini(need["have"], need["want"]), need["want"],
				need["name"]], DONE if enough else Color.WHITE)
			count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(count)
			_missions.add_child(line)


func _label(text: String, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", colour)
	return label


## Everything you carry but the tools, in the bag's places, a stack of up to
## `Bag.STACK` in each: materials, seed, the crops the field gave, the dishes
## the cook made, the works Ruma made, the errands' finds (`Bag.ROW_ORDER`).
## Clicking a seed, a dish or a work puts it in your hands and in the quick
## bar's last slot, and shuts the inventory, so the next thing you see is where
## it goes; a dish is the one way to get your strength back without a night's
## sleep. Clicking anything else does nothing: a material is for paying, a crop
## for the cook. Each box is a seed slot (`ToolSlot.SEED`), which draws the
## grain of its crop when it has no picture.
func _build_row() -> void:
	_row_title = Label.new()
	_bag.add_child(_row_title)
	var shelf := GridContainer.new()
	shelf.columns = ACROSS
	shelf.add_theme_constant_override("h_separation", 4)
	shelf.add_theme_constant_override("v_separation", 4)
	for i in (Bag.SACKS[-1]["places"] as int):
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.SEED
		slot.kind = Crop.NONE
		slot.keyed = false
		slot.picked.connect(func(_kind: int) -> void: _row_picked(i))
		shelf.add_child(slot)
		_row_slots.append(slot)
	_bag.add_child(shelf)
	_store_button = Button.new()
	_store_button.text = "Guardar todo"
	_store_button.tooltip_text = "En el pueblo: cada cosa a su almacén"
	_store_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_store_button.pressed.connect(store_all.emit)
	_bag.add_child(_store_button)


## What the stores hold, under the bag: a picture and a number each.
func _build_stores() -> void:
	var title := Label.new()
	title.text = "En los almacenes"
	_bag.add_child(title)
	_stores = GridContainer.new()
	_stores.columns = 6
	_stores.add_theme_constant_override("h_separation", 10)
	_bag.add_child(_stores)


func _show_stores(stores: Dictionary) -> void:
	for child in _stores.get_children():
		_stores.remove_child(child)
		child.queue_free()
	for keeps: StringName in stores:
		if stores[keeps] <= 0:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		var icon := TextureRect.new()
		icon.texture = Dish.CROP_ICONS[0] if keeps == Bag.HARVEST else Handover.ICONS[keeps]
		icon.custom_minimum_size = Vector2(14, 12)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(icon)
		line.add_child(_label(str(stores[keeps]), KEPT))
		_stores.add_child(line)
	if _stores.get_child_count() == 0:
		_stores.add_child(_label("Nada guardado", KEPT))


func _row_picked(place: int) -> void:
	if place >= _row.size():
		return
	match _row[place][0]:
		Bag.ROW_SEED:
			seed_picked.emit(_row[place][1])
		Bag.ROW_DISH:
			dish_picked.emit(_row[place][1])
		Bag.ROW_WORK:
			work_picked.emit(_row[place][1])
		_:
			return
	close()


static func _row_picture(what: int, kind: Variant) -> Texture2D:
	match what:
		Bag.ROW_MATERIAL:
			return Handover.ICONS[kind]
		Bag.ROW_FIND:
			return Errand.icon(kind)
		Bag.ROW_DISH:
			return Dish.ICONS[kind]
		Bag.ROW_WORK:
			return Work.icon(kind)
	return Dish.CROP_ICONS[kind]


static func _row_name(what: int, kind: Variant) -> String:
	match what:
		Bag.ROW_MATERIAL:
			return Bag.NAMES[kind].capitalize()
		Bag.ROW_SEED:
			return "Semilla de %s" % Crop.KINDS[kind]["name"].to_lower()
		Bag.ROW_FIND:
			return Errand.KINDS[kind]["name"]
		Bag.ROW_DISH:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
		Bag.ROW_WORK:
			return Work.KINDS[kind]["name"]
	return Crop.KINDS[kind]["name"]
```
<!-- /código -->

## Guardar todo

`_homes` mira dónde estás. Sólo en el claro del pueblo o dentro de una de sus
habitaciones cuenta: «Guardar todo» es volver a casa, no un bolsillo que llega
a los almacenes desde el otro lado del mapa. De cada edificio terminado reúne
lo que su almacén aceptaría de lo que llevas. `_store_all` lo guarda con
`Bag.put_away`, el mismo que usa el montón de cada habitación. Lo que no tiene
almacén (platos, obras, hallazgos) se queda en la mochila.

El resto de `main.gd` sigue a la mochila: la queja de mochila llena es una sola
(`_bag_is_full`), para materiales y hallazgos, y la carne del oso que no cabe
va al ahumadero según los huecos libres:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_hud.watch_people(_village.about_now, _beckoning)
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	_says = Speech.new()
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.kind_at = _prop_kind
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
	_player.get_node("Camera2D").add_child(_weather)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	# Deferred, so that at dawn the day turns over first (`_on_day_changed`:
	# the village eaten, nothing brought home yet) and they set off knowing it.
	_clock.phase_changed.connect(_village.send, CONNECT_DEFERRED)
	_village.brought.connect(_on_brought)
	_clock.phase_changed.connect(_warn_short)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	# The fire in a villager's room burns while they are in for the night.
	_clock.phase_changed.connect(func(phase: int) -> void:
		for room: Interior in _rooms.values():
			if room.burns_at_night():
				room.lit = Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.store_all.connect(_store_all)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_quit.help_requested.connect(_help.open)
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


## The last slot of the quick bar, whatever it holds, and the corner's grain.
func _show_seeds() -> void:
	var picture: Texture2D = null
	if _bag.item == Bag.DISH and _bag.eating >= 0:
		picture = Dish.ICONS[_bag.eating]
	elif _bag.item == Bag.WORK:
		picture = Work.icon(_bag.placing)
	_hud.show_item(_bag.sowing if _bag.item == Bag.GRAIN else Crop.NONE, picture,
		_bag.items(), _bag.held == _bag.item)
	_hud.show_grain(_bag.seeds)


## The corner's count of a material in the bag. Every counter is always up, nought included, so the corner
## never changes size under you.
func _show_stock(resource: StringName) -> void:
	_bag.discover()
	_hud.show_known(_bag.known)
	_hud.show_amount(resource, str(_bag.carried[resource]))
	_player.carrying = _bag.carried


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the bag's counts flash, and he says so over
## his head, because the strain only says that something is too much.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	_bag_is_full(resource)
	return true


## He strains, sweats and says there is no place left for `what` (a material,
## or the icon of a find).
func _bag_is_full(what: Variant) -> void:
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe nada más: tengo los %d huecos de la mochila llenos." % _bag.places,
			&"bag", &"full", what]])
	_hud.deny_bag()


## The same refusal for one of the errands' finds, kept by kind in
## `Bag.finds` rather than as a material.
func _full_of_find(find: int) -> bool:
	if _bag.row_room(Bag.ROW_FIND, find) > 0:
		return false
	_bag_is_full(Errand.icon(find))
	return true


func _store(keeps: Array) -> void:
	...


## The village's finished buildings whose stores would take something you
## carry, building -> what of it: only in the village or in one of its rooms,
## because "Guardar todo" is going home, not a pocket that reaches the stores
## from the far end of the map.
func _homes() -> Dictionary:
	if not (_indoors or World.in_clearing(_player_cell())):
		return {}
	var out := {}
	for building: House in _all:
		if not building.finished():
			continue
		var keeps := (building.row()["stores"] as Array).filter(func(what: StringName) -> bool:
			return _bag.has_for(what))
		if not keeps.is_empty():
			out[building] = keeps
	return out


## "Guardar todo", from the inventory: everything that has a store goes into
## it, every building at once - what `_store` does at one heap. What has no
## store (dishes, works, finds, and whatever a building not yet up would keep)
## stays in the bag.
func _store_all() -> void:
	var homes := _homes()
	if homes.is_empty():
		return
	for building: House in homes:
		for keeps: StringName in homes[building]:
			_bag.put_away(keeps)
	_sound.play(&"recoger")
	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_show_seeds()
	_refresh_craft()


## Whether the bag has no room for one more of this (`Bag.row_room`),
## and if so, says so - after closing the bench, which stops the world and
## with it the balloon.
func _row_full(what: int, kind: int) -> bool:
	if _bag.row_room(what, kind) > 0:
		return false
	if _bench.visible:
		_bench.close()
	_hud.deny_materials()
	if not _says.busy():
		_says.say([["No me cabe nada más en la mochila: tiene %d huecos." % _bag.places, &"bag", &"full"]])
	return true


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.sowing if _bag.held == Bag.GRAIN else Crop.NONE, missions, _bag.row(),
		_bag.places, _bag.placing if _bag.held == Bag.WORK else -1,
		_bag.eating if _bag.held == Bag.DISH else -1, _in_stores(), not _homes().is_empty())
	# What was cooked, made or taken down may be what the last slot shows.
	_show_seeds()
	_bag.discover()
	_hud.show_known(_bag.known)


## Dako hears the bear is caught: the meat goes into your bag, as much as fits,
## and the rest onto his smokehouse's racks; the trap and the prints are gone.
func _bear_home(person: Villager) -> void:
	_bear["stage"] = Bear.DONE
	var trap: Work = _placed.get(_bear["den"])
	if trap:
		_placed.erase(_bear["den"])
		trap.queue_free()
	_show_bear()
	var room := _bag.room(&"meat")
	_bag.add(&"meat", Bear.MEAT)
	if Bear.MEAT > room:
		_bag.stored[&"meat"] = _bag.stored.get(&"meat", 0) + Bear.MEAT - room
	_show_stock(&"meat")
	_refresh_craft()
	Handover.throw(_entities, Handover.ICONS[&"meat"], person.position, _player.position)
	person.say([["¡Lo tenemos! Después de tantos inviernos... Ya nadie tendrá que huir de este claro."],
		["Toma tu parte de la carne: lo que no te quepa está en mi ahumadero.", Bear.MEAT, &"meat"]])
```
<!-- /código -->

El montón de un almacén se ve lleno desde una pila de veinte, lo que se vacía de
un hueco:

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## The heap's levels, and how much on it shows it full: a stack's worth, which
## is a place of the bag emptied. What arrives drops onto the heap from `DROP`
## pixels up over `SETTLE` seconds, so a store you fill is seen to fill.
const HEAP_LEVELS := 3


## Shows each heap as full as `amounts` (material -> how many) says: bare at
## nothing, piled up from a stack's worth (`Bag.STACK`), a little in between.
## `settle` drops what changed in, for something just put away; without it, as
## when you walk in, it is simply there.
func fill(amounts: Dictionary, settle := true) -> void:
	var was := {}
	for keeps: StringName in heaps():
		var amount: int = amounts.get(keeps, 0)
		var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.STACK else 1)
		if level != _level.get(keeps, -1):
			was[keeps] = _level.get(keeps, -1) if settle else -1
			_level[keeps] = level
	if was.is_empty():
		return
	_was = was
	_settle = 0.0 if settle and was.values().any(func(level: int) -> bool: return level >= 0) \
		else 1.0
	if _settle < 1.0:
		create_tween().tween_property(self, "_settle", 1.0, SETTLE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queue_redraw()
```
<!-- /código -->

Dos comentarios que hablaban de las partes de la mochila, y la pregunta
frecuente de la mochila:

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`** (cambios)

```gdscript
## The four finds that grow in the world as well as turning up on an errand:
## a yew felled for its wood, a pine bled of its resin (and the pine it is
## until the resin is back), flax pulled up (and the stubble it leaves, which
## grows back), and an outcrop of obsidian worn away. All four are materials,
## carried in the bag's places like the wood, the stone or the herb.
const YEW := 7
```
<!-- /código -->

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
## Whether oak grows yet: not until Urko's carpentry is up. Oak takes places
## in the bag like the wood, and a bag full of oak that nothing wants yet left a
## new player with no room for the wood the first buildings ask for. Until
## then an oak is drawn, felled and gathered as the broadleaf it would be.
var oaks: Callable
```
<!-- /código -->

<!-- código: scripts/instructions.gd -->
**`scripts/instructions.gd`** (cambios)

```gdscript
## What the game does not say on its own, or says once and you missed: a
## question and its answer, a row each, under the second tab. It is the one
## place that explains how a thing works rather than which key does it, so it
## is written for somebody stuck, in the order they are likely to get stuck.
const FAQ := [
	["¿Cómo giro una valla?",
		"Coge la valla del inventario (I) para llevarla en las manos. Con la R o la rueda del ratón da la vuelta a los cuatro lados de la casilla; la sombra verde dice dónde irá, y la pones con la E o con el clic derecho. Con el hacha la vuelves a recoger."],
	["¿Cómo llegan los demás personajes?",
		"Urko llega cuando terminas tu casa. Cada vez que alguien te enseña su herramienta, al rato viene el siguiente: Tarsa, Ameka, Bruk, Ruma y Dako. Brak, el cocinero, llega después de tu primera cosecha. Siempre vienen a tu puerta: si no aparecen, vuelve a casa."],
	["¿Qué quiere decir la admiración sobre alguien?",
		"Que tiene algo para ti: un oficio que enseñarte, un encargo o una tarea. La admiración también sale en el mapa y en el minimapa."],
	["¿Cómo aprendo a hacer herramientas?",
		"Habla con quien la enseña: te dice qué materiales necesita. Vuelve con ellos y dáselos con la E. Después te pedirá ayuda con su casa, y en su banco te hará las herramientas que sabe."],
	["¿Cómo levanto un edificio?",
		"Acércate a su solar: el tablón dice lo que falta. Con la E le das lo que lleves (también lo que tengas en los almacenes) y, cuando no falte nada, otra E lo levanta."],
	["¿Cómo come el pueblo?",
		"Cada vecino con casa gasta algo de los almacenes, nunca de tu mochila: madera y piedra por cada casa en pie; pescado, carne y algo del campo por cada vecino. Se cobra al amanecer. El marcador junto al reloj dice lo que se come al día y, entre paréntesis, lo que hay guardado; haz clic en él para ver todos los almacenes. Si mañana va a faltar algo, el marcador lo pone en rojo con un aviso, y al atardecer te lo digo."],
	["¿Qué traen los vecinos al pueblo?",
		"Cada uno trae cinco cargas al día de lo suyo (menos, y más despacio, si el pueblo pasa hambre): Urko y Ruma madera, Tarsa piedra, Ameka pescado, Bruk hierba y Dako carne. Cada carga sale en el marcador del pueblo con un +1. Después pasean, van al estanque o charlan."],
	["¿Por qué hay una nube sobre los vecinos?",
		"El pueblo está enfadado: dos amaneceres seguidos faltó algo en los almacenes. El primero sólo se queda descontento y trabaja más despacio; enfadado trabaja aún menos, no da encargos ni te ayuda a construir. Llena lo que falta: el primer amanecer en que coman todo, se les pasa."],
	["¿Cómo guardo cosas en un almacén?",
		"Entra en el edificio terminado y pulsa la E junto al montón cuando se ilumine. Lo guardado se gasta igual que lo de la mochila, en cualquier sitio."],
	["¿Por qué no me cabe más en la mochila?",
		"La mochila tiene 8 huecos, y en cada uno cabe una pila de hasta 20 de una sola cosa: material, semilla, cosecha, plato, obra o hallazgo. En el pueblo, el botón Guardar todo del inventario lleva cada cosa a su almacén; lo guardado se gasta igual que lo de la mochila. Bruk te cose sacos con más: 16 y luego 24."],
	["Me he quedado sin fuerzas.",
		"Duerme con la E junto a una hoguera encendida (la del pueblo nunca se apaga) o en tu casa con el hogar encendido. Comer un plato de Brak o sentarte en un banco también te devuelve fuerzas."],
	["¿Cómo siembro?",
		"Con la azada ara una casilla de la llanura o de la marisma. Coge el grano (el 7, o desde el inventario) y pulsa la E sobre el surco. Los cultivos crecen con los días, también mientras duermes."],
	["¿Cómo cruzo el río?",
		"Por los vados, donde el agua cubre poco, o tendiendo un puente con la E desde la orilla: cada casilla cuesta madera."],
	["¿Dónde está cada vecino?",
		"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],
	["¿Llueve?",
		"Cada día hay una posibilidad entre diez de que llueva, hasta el amanecer siguiente. El reloj lo dice. Por ahora la lluvia no cambia nada más."],
]
```
<!-- /código -->

## Pruébalo

Recoge de todo: el título del inventario cuenta los huecos. Con la mochila llena, intenta
coger algo nuevo: se queja y las cifras de la esquina parpadean. Pero una piedra más sí
cabe mientras su pila no llegue a veinte. Vuelve al pueblo con la carpintería
terminada, abre el inventario y pulsa «Guardar todo»: la madera y el roble se
van al almacén y la mochila se vacía.
