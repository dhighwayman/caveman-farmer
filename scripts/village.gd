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
## How close somebody coming to see you gets before they stop and wait for you
## to speak, in pixels.
const COME_CLOSE := 72.0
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
		# A teacher is nowhere until they have come to you.
		if Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING:
			continue
		var spot: Array = _spot_of(who, phase)
		if folk.has(who) or not live.has_point(spot[0]):
			continue
		var person := _spawn(who, Grid.cell_to_world(spot[0]), room_for)
		person.anchor = spot[0]
		person.reach = spot[1]
		folk[who] = person


## A new part of the day: everybody in sight sets off for where their routine
## says they spend it. The ones out of sight are not moved at all - they are
## simply met at the new place when they next come into view.
func send(phase: int) -> void:
	for who: int in folk:
		if state(who) == Folk.COMING:
			continue
		var spot: Array = _spot_of(who, phase)
		folk[who].go(spot[0], spot[1])


## Sends somebody home to their routine, wherever they are.
func send_home(who: int) -> void:
	var person: Villager = folk.get(who)
	if person:
		var spot: Array = Routine.at(who, clock.moment()[1])
		person.go(spot[0], spot[1])


## Where somebody is for a part of the day: their routine's place, except for a
## teacher waiting on you, who waits by your door whatever the time.
func _spot_of(who: int, phase: int) -> Array:
	if state(who) == Folk.ASKING:
		return [_free_near(door + BESIDE_DOOR), 0]
	return Routine.at(who, phase)


## Every frame you are outdoors: whoever is coming to see you keeps coming,
## wherever you have got to, until they are beside you. Then they wait for you to
## speak to them: they came to say something, and they say it when you ask. A
## teacher sent for is fetched once their time is due, and never while you are
## busy building.
func tend(busy: bool) -> void:
	var here := Grid.world_to_cell(player.position)
	for who: int in lessons:
		if lessons[who] != Folk.COMING:
			continue
		if not folk.has(who):
			if not busy and Time.get_ticks_msec() >= due.get(who, 0):
				_fetch(who, here)
			continue
		var person: Villager = folk[who]
		if person.settled() and person.position.distance_to(player.position) > COME_CLOSE:
			var side := 1 if person.position.x >= player.position.x else -1
			person.go(_free_near(here + Vector2i(side, 0)), 0)


## A teacher walks in from just off the screen, from the side their home is on,
## to wait beside your door.
func _fetch(who: int, here: Vector2i) -> void:
	var wait := _free_near(door + BESIDE_DOOR)
	var home: Vector2i = Folk.KINDS[who]["home"]
	var side := 1 if home.x >= wait.x else -1
	var from := _free_near(here + Vector2i(side * COME_FROM, 0))
	var person := _spawn(who, Grid.cell_to_world(from), room_for)
	person.pace = HURRY_PACE
	person.walk_fps = HURRY_FPS
	folk[who] = person
	person.go(wait, 0)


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


## Where everybody about is, for the map: whoever is streamed in where they
## stand, everybody else where their routine has them now. A teacher who has
## not come yet is nowhere, as in `stream`.
func whereabouts() -> Dictionary:
	var out := {}
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if folk.has(who):
			out[who] = Grid.world_to_cell(folk[who].position)
		elif not (Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING):
			out[who] = _spot_of(who, phase)[0]
	return out


## The tools somebody has shown him how to make, as a set.
func taught() -> Dictionary:
	var out := {}
	for who: int in lessons:
		if lessons[who] >= Folk.TAUGHT:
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
	person.position = at
	person.can_stand = can_stand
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
