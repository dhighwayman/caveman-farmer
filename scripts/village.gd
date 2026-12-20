class_name Village
extends Node

## Where everybody is: the villagers streamed in round you, the teachers on
## their way to you, and whoever is at home in the room you are in.
##
## `main.gd` owns it and is the only one that calls it, and it never spends or
## builds anything: what a person *does* to the game - taking your materials,
## founding a building - is still decided there, in `_talk`. This keeps the
## other half, which is people being somewhere. It used to be three hundred
## lines of `main.gd`, every one of them about where to put a `Villager`.
##
## It knows nothing about the world it does not ask for: whether a person may
## stand somewhere (`room_for`, which leaves out his cell), whether a cell is
## open at all (`open`), where his door is (`door`) and where a foot landing
## leaves a print (`footprint`) are all handed in.

const VillagerScene := preload("res://scenes/villager.tscn")

## How close you have to be to somebody to talk to them with the action key, in
## pixels from feet to feet: arm's reach and a bit, a little more than a prop's,
## because a person is not something you stand on.
const TALK := 64.0
## How far you have to walk off before somebody you said hello to would say it
## again, in pixels.
const FORGET := 192.0
## How far from you a teacher first appears on the way to you, in cells: just
## past the edge of the screen, so you see them walk in rather than appear.
const COME_FROM := 16
## How long after one teacher has taught you the next sets off, in real
## milliseconds.
const NEXT_TEACHER := 30000
## How briskly they come. Faster than anybody's stroll, because they are coming
## to see you and you are standing there waiting.
const HURRY_PACE := 36.0
const HURRY_FPS := 11.0
## How far a visitor waits to the side of your door, in cells.
const BESIDE_DOOR := Vector2i(3, 0)
## How near your door you have to be, in cells, for a teacher on their way to
## turn up there: they come to your door, not to wherever you are.
const FETCH_NEAR := 24.0
## How far round the routine's place someone looks for something of their trade
## to work at, in cells.
const WORK_LOOKS := 5

## Teacher (`Folk` number) -> how far their lesson has got (`Folk.COMING` to
## `HOUSED`). Only those whose lesson has begun; saved. Which tools he knows from
## people is read off this (`taught`), so it is not kept twice.
var lessons := {}
## When a teacher who is on their way may turn up, in real milliseconds: not on
## the heels of the one before. Not saved: a loaded game sends for them at once.
var due := {}
## Folk number -> Villager, only the ones near you now.
##
## Keyed on the person and not on the cell, unlike everything else streamed,
## because a villager is the one thing in the live square that moves.
var folk := {}
## Whoever is at home in the room he is in, for as long as he is.
var host: Villager = null

var entities: Node2D
var player: Player
var clock: Clock
var tracks: Tracks
var room_for: Callable
var open: Callable
## What stands on a cell now (`main.gd`'s `_prop_kind`), for finding a tree that
## has not been felled to work at.
var kind_at: Callable
var footprint: Callable
## The cell in front of his own door.
var door := Vector2i.ZERO


## How far somebody's lesson has got, or -1 if it has not begun.
func state(who: int) -> int:
	return lessons.get(who, -1)


## The people whose homes are in the live square, and nobody else.
##
## The one streamer that does not sweep the square looking for what belongs in
## it: the table says where every person in the world lives, so "who is near?"
## is one comparison per person rather than two and a half thousand cell
## lookups. They are let go the way the props are, and they come back where
## their routine has them rather than where they had wandered to - a pop nobody
## sees, because the live square reaches well past the edge of the screen.
func stream(live: Rect2i) -> void:
	for who: int in folk.keys():
		if not live.has_point(Grid.world_to_cell(folk[who].position)):
			tracks.forget(folk[who])
			folk[who].queue_free()
			folk.erase(who)
	# Where they are is where their routine has them for this part of the day,
	# not where they live: somebody who spends the afternoon at the hearth is
	# met at the hearth, already there, however long ago the afternoon began.
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if not about(who):
			continue
		var plan: Dictionary = _spot_of(who, phase)
		if folk.has(who) or not live.has_point(plan["at"]):
			continue
		var person := _spawn(who, Grid.cell_to_world(plan["at"]), room_for)
		folk[who] = person
		person.follow(plan, works(who))


## A new part of the day: everybody in sight sets off for where their routine
## says they spend it. The ones out of sight are not moved at all - they are
## simply met at the new place when they next come into view.
func send(phase: int) -> void:
	for who: int in folk:
		if state(who) == Folk.COMING:
			continue
		folk[who].follow(_spot_of(who, phase), works(who))


## Whether somebody is anywhere yet. Whoever comes to you - every teacher, and
## the cook - is nowhere until they have, and has come once they have spoken.
func about(who: int) -> bool:
	var row: Dictionary = Folk.KINDS[who]
	return not (row.has("comes") or row.has("after")) or state(who) >= Folk.ASKING


## Sends somebody home to their routine, wherever they are.
func send_home(who: int) -> void:
	var person: Villager = folk.get(who)
	if person:
		person.follow(Routine.at(who, clock.moment()[1]), works(who))


## Whether somebody plies their trade yet: once their building is up, or, for
## one who builds nothing, once they have taught you.
func works(who: int) -> bool:
	if Folk.KINDS[who].has("builds"):
		return state(who) >= Folk.HOUSED
	return not Folk.KINDS[who].has("teaches") or state(who) >= Folk.TAUGHT


## Where somebody is for a part of the day: their routine's plan, except for a
## teacher waiting on you, who waits by your door whatever the time.
func _spot_of(who: int, phase: int) -> Dictionary:
	if state(who) <= Folk.ASKING and lessons.has(who):
		return Routine.plan(_free_near(door + BESIDE_DOOR), 0, "quieto")
	return Routine.at(who, phase)


## Where to stand to work, near `place`: beside one of the nearest few things
## of their trade, picked at random so it is not always the same tree - `[stand,
## face]` - or empty if there is nothing of it there.
func _work_spot(place: Vector2i, who: int) -> Array:
	var found := []
	for y in range(-WORK_LOOKS, WORK_LOOKS + 1):
		for x in range(-WORK_LOOKS, WORK_LOOKS + 1):
			var cell := place + Vector2i(x, y)
			if not _works_at(cell, who):
				continue
			for side: Vector2i in World.SIDES:
				if open.call(cell + side) and not World.watery(cell + side):
					found.append([cell + side, cell])
					break
	if found.is_empty():
		return []
	found.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0].distance_squared_to(place) < b[0].distance_squared_to(place))
	return found[randi() % mini(found.size(), 4)]


## Whether `cell` is something of `who`'s trade to work at: water for a fisher,
## one of their `props` for the rest - still, since a rock you picked clean is
## gone from under the blows of someone who set out for it.
func _works_at(cell: Vector2i, who: int) -> bool:
	var trade: Dictionary = Folk.KINDS[who]["works"]
	return World.watery(cell) if trade.get("water", false) \
		else kind_at.call(cell) in trade.get("props", [])


## Every frame you are outdoors. Somebody you said hello to forgets it once you
## have walked off. A teacher sent for turns up once their time is due - never
## while you are busy building, and only near your door, because that is where
## they come to: they walk in and wait beside it for you to speak to them. They
## used to follow you about until you did, which was a person with nothing
## better to do than tread on your heels.
func tend(busy: bool) -> void:
	for person: Villager in folk.values():
		if person.met and person.position.distance_to(player.position) > FORGET:
			person.met = false
	var here := Grid.world_to_cell(player.position)
	if busy or Vector2(here - door).length() > FETCH_NEAR:
		return
	for who: int in lessons:
		if lessons[who] == Folk.COMING and not folk.has(who) \
				and Time.get_ticks_msec() >= due.get(who, 0):
			_fetch(who)


## A teacher walks in from just off the screen, from the side their home is on,
## to wait beside your door.
func _fetch(who: int) -> void:
	come_to(who, door + BESIDE_DOOR)


## Somebody hurries over to stand near `cell`: from where they are if that is
## near enough to walk, or else in from just off the screen, from the side
## their home is on - the walk from across the village is not worth watching.
func come_to(who: int, cell: Vector2i) -> Villager:
	var wait := _free_near(cell)
	var person: Villager = folk.get(who)
	if person and Vector2(Grid.world_to_cell(person.position) - wait).length() > COME_FROM:
		person.queue_free()
		folk.erase(who)
		person = null
	if not person:
		var home: Vector2i = Folk.KINDS[who]["home"]
		var side := 1 if home.x >= wait.x else -1
		var from := _free_near(wait + Vector2i(side * COME_FROM, 0))
		person = _spawn(who, Grid.cell_to_world(from), room_for)
		folk[who] = person
	person.pace = HURRY_PACE
	person.walk_fps = HURRY_FPS
	person.go(wait, 0)
	return person


## Starts somebody's lesson: they are on their way. `after` is how long they
## take to set off, in real milliseconds.
func send_for(who: int, after := 0) -> void:
	lessons[who] = Folk.COMING
	due[who] = Time.get_ticks_msec() + after


## Whoever was waiting for this teacher's lesson to be given sets off now.
func next_after(who: int) -> void:
	for next: int in Folk.KINDS:
		if Folk.KINDS[next].get("after", -1) == who and not lessons.has(next):
			send_for(next, NEXT_TEACHER)


## Whether anybody is saying something to him right now - out of doors or
## the host of the room he is in - which is when he stands and listens.
func speaking() -> bool:
	for person: Villager in folk.values():
		if person.voice().busy():
			return true
	return host != null and host.voice().busy()


## Where everybody about is, for the map: whoever is streamed in where they
## stand, everybody else where their routine has them now. A teacher who has
## not come yet is nowhere, as in `stream`.
func whereabouts() -> Dictionary:
	var out := {}
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if folk.has(who):
			out[who] = Grid.world_to_cell(folk[who].position)
		elif about(who):
			out[who] = _spot_of(who, phase)["at"]
	return out


## The tools somebody has shown him how to make, as a set.
func taught() -> Dictionary:
	var out := {}
	for who: int in lessons:
		if lessons[who] >= Folk.TAUGHT and Folk.KINDS[who].has("teaches"):
			out[Folk.KINDS[who]["teaches"]] = true
	return out


## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that can only be the host.
func ahead(indoors: bool) -> Villager:
	var facing := player.facing()
	var best: Villager = null
	var nearest := INF
	var people: Array = ([host] if host else []) if indoors else folk.values()
	for person: Villager in people:
		if person.asleep():
			continue
		var off := person.position - player.position
		if off.length() > TALK:
			continue
		if off.length() > Grid.TILE_SIZE.x and off.normalized().dot(facing) < Player.AHEAD:
			continue
		if off.length() < nearest:
			nearest = off.length()
			best = person
	return best


## Somebody at home: stood at `at`, in a room, with nowhere to wander - one
## cell, and nobody else's to share.
func welcome(who: int, at: Vector2) -> void:
	host = _spawn(who, at, func(_cell: Vector2i) -> bool: return true, false)
	host.home = Grid.world_to_cell(at)
	host.anchor = host.home
	host.reach = 0


func dismiss() -> void:
	if host:
		host.queue_free()
		host = null


## A person, standing at `at` among the entities, in front of whom he still is.
## `can_stand` is handed in rather than answered by them: whether a cell can be
## stood in depends on the planks you laid and the trees you felled.
func _spawn(who: int, at: Vector2, can_stand: Callable, walks := true) -> Villager:
	var person: Villager = VillagerScene.instantiate()
	person.who = who
	person.home = Folk.KINDS[who]["home"]
	var row: Dictionary = Folk.KINDS[who]
	if walks and row.has("works"):
		person.trade = row["works"]
		person.find_work = _work_spot.bind(who)
		person.works_at = _works_at.bind(who)
		# What they bring home goes into their building, or onto the hearth for
		# one who has none.
		person.drop_at = Grid.cell_to_world(row["site"]) + House.PLAN.get_center() \
			if row.has("site") else Grid.cell_to_world(World.HEARTH)
	person.position = at
	person.can_stand = can_stand
	person.listener = player
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person


## The nearest cell to `cell` a person could stand in, looking outwards.
func _free_near(cell: Vector2i) -> Vector2i:
	for ring in 6:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				var at := cell + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == ring and open.call(at):
					return at
	return cell
