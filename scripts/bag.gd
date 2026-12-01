class_name Bag
extends RefCounted

## What you have: what is on your back, what is in the stores, the tools you have
## made and the seeds you carry.
##
## Only the arithmetic. `main.gd` owns one and is the only thing that calls it -
## it is still the one place that spends materials, it just does the sums here -
## and it says on screen what changed, because the HUD is its to talk to. Every
## dictionary holds only what exists: an exhausted entry is erased, so `has()` is
## the question.

## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling.
const CARRY := 10

## Material -> how many on your back. Always all four, even at nought, because
## the HUD shows all four.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
## Material -> how many put away in a store: the carpentry's log stack and the
## stoneyard's blocks.
var stored := {}
## Toolkit kind -> uses left, and which one is in your hands.
var tools := {}
var held := Toolkit.NONE
## Crop kind -> grains of it, and which of them the hoe is set to put in the
## ground. The grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var seeds := {}
var sowing := Crop.NONE


## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out


func can_pay(costs: Dictionary) -> bool:
	return Toolkit.can_pay(stock(), costs)


func shortfall(costs: Dictionary) -> Dictionary:
	return Toolkit.shortfall(stock(), costs)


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
	return resource != &"" and carried.get(resource, 0) >= CARRY


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] = mini(carried[resource] + amount, CARRY)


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


## Empties the bag's `resource` into its store, and says how much went.
func put_away(resource: StringName) -> int:
	var amount: int = carried[resource]
	carried[resource] = 0
	if amount > 0:
		stored[resource] = stored.get(resource, 0) + amount
	return amount


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func helping(prop_kind: int) -> int:
	if tools.get(held, 0) <= 0:
		return Toolkit.NONE
	return held if Toolkit.KINDS[held]["helps"] == prop_kind else Toolkit.NONE


## A new one, or one as good as new: making one you already carry renews it,
## because two axes of different wear in the same hands is not a choice worth
## having. Straight into empty hands.
func make(kind: int) -> void:
	tools[kind] = Toolkit.KINDS[kind]["uses"]
	if held == Toolkit.NONE:
		held = kind


## Uses a tool up by one job, and drops it when there is nothing left of it.
func wear(kind: int) -> void:
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE


## Takes one grain out of the bag, and forgets the crop entirely when that was
## the last one.
func take_seed(kind: int) -> void:
	seeds[kind] -= 1
	if seeds[kind] <= 0:
		seeds.erase(kind)
		sowing = first_seed()


## The first seed you ever see is the one the hoe is set to, so that finding
## one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	seeds[kind] = seeds.get(kind, 0) + amount
	if sowing == Crop.NONE:
		sowing = kind


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func first_seed() -> int:
	for kind in Crop.KINDS:
		if seeds.has(kind):
			return kind
	return Crop.NONE


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "sowing": sowing}


## And back.
func restore(data: Dictionary) -> void:
	carried = data["carried"]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	sowing = data["sowing"]
