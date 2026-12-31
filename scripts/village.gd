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
## Leading him to an errand's find (`lead`): how far along the way a leg
## reaches, in cells; how far he may fall behind before they stop and wait for
## him, and come back within before they go on, in pixels; and how briskly
## they go - nearer his walk than
## anybody's stroll, or the walk out would be a wait.
const LEG := 10
const LAG := 200.0
const CAUGHT_UP := 96.0
const LEAD_PACE := 88.0
const LEAD_FPS := 15.0
## How far a visitor waits to the side of your door, in cells.
const BESIDE_DOOR := Vector2i(3, 0)
## How near your door you have to be, in cells, for a teacher on their way to
## turn up there: they come to your door, not to wherever you are.
const FETCH_NEAR := 24.0
## How far round the routine's place someone looks for something of their trade
## to work at, in cells.
const WORK_LOOKS := 5
## How long a load takes somebody working out of sight, in seconds: about what
## a trip there, its blows and the walk home take in sight, so the stores fill
## at much the same pace whether you watch or not.
const TRIP := 55.0
## Where somebody with the day's work done goes to idle by the water: the pond's
## shore (`data/lugares.txt`), give or take a few cells.
const POND := &"laguna"
## How many cells apart two villagers stand to chat, and how far apart they may
## be to think of it.
const CHAT_APART := 2
const CHAT_FROM := 14.0
## What they say to each other, content and hungry: a line each, picked at random.
const CHATTER := [
	["¿Qué tal el día?", &"hello"],
	["Lo mío ya está en el almacén.", &"store", &"full"],
	["Esta noche, al fuego.", &"fire", &"plus", &"sleep"],
	["Con casa se vive mejor.", &"house", &"full"],
	["Mañana, más.", &"sleep", &"arrow", &"energy"],
]
const GRUMBLES := [
	["Con hambre no se trabaja.", &"tired"],
	["En los almacenes no queda nada.", &"store", &"tired"],
	["¡Que traiga lo que falta!", &"store", &"arrow", &"house"],
]

## How near him somebody about says hello of their own accord, in pixels, and
## how near two chatting have to be for him to count as having heard them.
const HAIL := 80.0
const OVERHEARS := 480.0
## How long, in milliseconds, nobody near him says anything after somebody
## near him has finished, so one balloon is read before the next comes up.
const TURN_GAP := 700
## How near the hearth he has to be at dusk for whoever sits round it to tell a
## tale, in cells.
const TALE_NEAR := 9.0
## How long between one line of a tale and the next, in seconds.
const TALE_PAUSE := 1.2

## Whoever was leading him to their errand's find is there (`lead`).
signal led(who: int)
## Someone brought a load home: `main.gd` puts it in the stores.
signal brought(who: int)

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
## How long one out in the street takes to follow you in, and which time in
## this is, so a host still on the way is not let in after you left.
const FOLLOWS_IN := 1.0
var _visit := 0
## How far from him one walking in through him must be before they are solid
## again: their disc and his, apart.
const CLEAR_OF := 22.0
## How the village feels (`main.gd`'s `_feed_village`): content, unhappy after
## a dawn that went short, angry after two in a row; the first dawn paid in full
## makes it content again. Unhappy or angry they still work, only slower and
## less (`LOADS`, `SLOW`), so a hungry village can still fill its own stores.
var upset := CONTENT
## Loads each villager has brought home today, `Folk.GATHERS` at most: emptied
## at dawn by `main.gd`, saved.
var gathered := {}
## Seconds of working day somebody out of sight has put towards the next load.
var _away := {}
## The written chats and tales he has heard (node -> true), so the next one is
## new; saved. `main.gd` keeps the chapters of people's stories here too.
var heard := {}
## Folk number -> the day and phase they last said hello in passing, so it is
## once a phase however often he walks by.
var _hailed := {}
## The tale being told round the fire, `[who, page]` a line still to say, the
## day it was told on, and how long until the next line.
var _tale: Array = []
var _tale_day := 0
var _tale_wait := 0.0
## Who is out with him on their errand (`lead`), or -1: left out of their
## routine while they are, and where they are taking him, until they get there.
var escort := -1
var _leading := false
var _way: Array[Vector2i] = []
## When somebody near him may next open their mouth (`may_speak`), in ticks.
var _quiet_until := 0

const CONTENT := 0
const UNHAPPY := 1
const ANGRY := 2
## By mood: loads a day, and how much longer each blow, each breather at the
## door and each trip out of sight takes.
const LOADS := [Folk.GATHERS, 3, 2]
const SLOW := [1.0, 1.5, 2.0]

var entities: Node2D
var player: Player
var clock: Clock
var tracks: Tracks
var room_for: Callable
var open: Callable
## What stands on a cell now (`main.gd`'s `_prop_kind`), for finding a tree that
## has not been felled to work at.
var kind_at: Callable
## Point -> the step in the land there (`Climb.ground`), for everyone's walk.
var ground: Callable
var footprint: Callable
## The cell in front of his own door.
var door := Vector2i.ZERO
## The words: the pools of lines said in passing and the written chats and
## tales (`Dialogue.kept`).
var dialogue: Dialogue
## Whether it is raining, for what people say in passing.
var raining: Callable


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
			if who == escort:
				release()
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
		if state(who) == Folk.COMING or who == escort:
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


## Whether somebody's work for the day is over: their loads are home - fewer of
## them in a hungry village.
func done(who: int) -> bool:
	return gathered.get(who, 0) >= LOADS[upset]


## What is still to come home today of `keeps`: every settled villager who
## carries it, the loads they have left.
func coming(keeps: StringName) -> int:
	var out := 0
	for who: int in Folk.KINDS:
		var trade: Dictionary = Folk.KINDS[who].get("works", {})
		if works(who) and trade.get("carries") == keeps:
			out += maxi(0, LOADS[upset] - gathered.get(who, 0))
	return out


## A load is home: one more of today's, and into the stores.
func _bring(who: int) -> void:
	if done(who):
		return
	gathered[who] = gathered.get(who, 0) + 1
	brought.emit(who)


## Somebody out of sight works all the same, at a load every `TRIP` of their
## working day; somebody in sight brings their loads home where you see them -
## unless they found nothing of their trade near and are only strolling, when
## the loads come as if they were out of sight. Angry, everybody settled wears
## the cloud; hungry at all, everybody goes slower.
func _process(delta: float) -> void:
	var phase: int = clock.moment()[1] if clock else 0
	for who: int in Folk.KINDS:
		if folk.has(who):
			folk[who].cross = upset == ANGRY and works(who)
			folk[who].slow = SLOW[upset]
		if not works(who) or not Folk.KINDS[who].has("works") or done(who) \
				or Routine.at(who, phase)["does"] != "trabajar" \
				or folk.has(who) and folk[who].working():
			continue
		_away[who] = _away.get(who, 0.0) + delta
		if _away[who] >= TRIP * SLOW[upset]:
			_away[who] -= TRIP * SLOW[upset]
			_bring(who)


## A new day's work: nothing brought home yet.
func new_day() -> void:
	gathered = {}
	_away = {}


## What somebody does with the rest of their working day: a chat with someone
## else who is free, a while by the pond, or a round of the village - its fire
## and a couple of doorsteps.
func _pastime(who: int) -> Dictionary:
	var person: Villager = folk.get(who)
	if person and randi() % 2 == 0:
		var other := _company(who)
		if other:
			var here := Grid.world_to_cell(person.position)
			var there := Grid.world_to_cell(other.position)
			var mid := _free_near((here + there) / 2)
			var beside := _free_near(mid + Vector2i(CHAT_APART, 0))
			if beside == mid:
				beside = _free_near(mid - Vector2i(CHAT_APART, 0))
			var says := _exchange(who, other.who)
			other.follow({"at": beside, "reach": 0, "does": "charla", "stops": [beside],
				"with": person, "says": says}, true)
			return {"at": mid, "reach": 0, "does": "charla", "stops": [mid], "with": other,
				"says": says}
	if randi() % 2 == 0:
		var shore: Vector2i = Routine.named(POND)
		return Routine.plan(_free_near(shore + Vector2i(randi_range(-2, 2), randi_range(0, 2))), 2)
	var doors: Array = World.VILLAGE.values()
	doors.shuffle()
	var stops: Array[Vector2i] = [_free_near(Routine.named(&"hoguera"))]
	for plot: Vector2i in doors.slice(0, 2):
		stops.append(_free_near(plot + Folk.DOORSTEP))
	return {"at": stops[0], "reach": 0, "does": "ronda", "stops": stops}


## Somebody near, out on their own time and not already chatting, to chat with.
func _company(who: int) -> Villager:
	var person: Villager = folk[who]
	for other: int in folk:
		var them: Villager = folk[other]
		if other != who and them.at_leisure() and not them.asleep() \
				and them.chatted != person and person.chatted != them \
				and them.position.distance_to(person.position) <= CHAT_FROM * Grid.TILE_SIZE.x:
			return them
	return null


## What two say to each other, `[who, page]` a line: a chat written for the
## two of them that he has not heard yet, in order, else any of theirs or of the
## ones written for anybody. Empty - odd things said, `chatter` - when hungry,
## or when there is nothing written.
func _exchange(who: int, other: int) -> Array:
	if upset != CONTENT or not dialogue:
		return []
	var theirs := dialogue.series(func(n: int) -> String: return Dialogue.pair_chat(who, other, n))
	var node := ""
	for written in theirs:
		if not heard.has(written):
			node = written
			break
	if node == "":
		var any := theirs + dialogue.series(Dialogue.any_chat)
		if any.is_empty():
			return []
		node = any.pick_random()
	var speakers := {Folk.KINDS[who]["name"]: who, Folk.KINDS[other]["name"]: other,
		Dialogue.FIRST: who, Dialogue.SECOND: other}
	var says := []
	for line: Array in dialogue.kept(node):
		if speakers.has(line[0]):
			says.append([speakers[line[0]], line[1]])
	# Heard if he is about to hear it: one chatted out of his earshot is still new.
	if not says.is_empty() and folk[who].position.distance_to(player.position) <= OVERHEARS:
		heard[node] = true
	return says


## A thing to say in a chat: their own trade's work done, or a grumble.
static func chatter(who: int, hungry: bool) -> Array:
	if hungry:
		return GRUMBLES.pick_random()
	var line: Array = CHATTER.pick_random()
	var trade: Dictionary = Folk.KINDS[who].get("works", {})
	if line == CHATTER[1] and trade.has("carries"):
		return [line[0], Folk.GATHERS, Handover.ICONS[trade["carries"]], &"arrow", &"store"]
	return line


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
	if _someone_speaking():
		_quiet_until = Time.get_ticks_msec() + TURN_GAP
	_hail()
	_tell_tale(get_process_delta_time())
	_lead_on()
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


## Somebody takes him to `to`, the find of their errand, there and then: the
## whole way worked out once (`Route.far`, round the river to a ford or a
## bridge), then walked a leg at a time, waiting whenever he falls behind.
## Once there they stay beside it - he hands it over on the spot - until he
## gives it them or walks off and leaves them (`release`).
func lead(who: int, to: Vector2i) -> void:
	var person: Villager = folk.get(who)
	if not person:
		return
	escort = who
	_way = Route.far(person.cell(), to, room_for)
	_leading = true
	# Whatever they were at, dropped where they stand.
	var here: Array[Vector2i] = []
	person.lead(here, LEAD_PACE, LEAD_FPS)


## Whether whoever leads him is there yet: they are, once they are, and they
## stay there.
func arrived() -> bool:
	return escort >= 0 and not _leading


## The errand over, or him gone: back to their day.
func release() -> void:
	var person: Villager = folk.get(escort)
	escort = -1
	_leading = false
	_way = []
	if person:
		person.unlead()
		send_home(person.who)


## The next leg, whenever the last is walked: up to `LEG` cells further along
## the way, walked round whatever stands in it now (`Route.find`). Behind him
## they wait, turned to him, until he is back within `CAUGHT_UP`.
func _lead_on() -> void:
	if escort < 0 or not _leading:
		return
	var person: Villager = folk.get(escort)
	if not person:
		release()
		return
	if not person.idle():
		return
	var apart := person.position.distance_to(player.position)
	if apart > LAG or apart > CAUGHT_UP and person.waiting:
		person.waiting = true
		person.look_at_cell(Grid.world_to_cell(player.position))
		return
	person.waiting = false
	var here := person.cell()
	var on := _way.find(here)
	if on >= 0:
		_way = _way.slice(on + 1)
	if _way.is_empty():
		_arrive(person)
		return
	var end: Vector2i = _way[mini(LEG, _way.size()) - 1]
	var leg := Route.find(here, end, room_for)
	if leg.is_empty():
		# Nowhere nearer to be got to from here: as near as it gets.
		_arrive(person)
		return
	_way = _way.slice(mini(LEG, _way.size()))
	person.lead(leg, LEAD_PACE, LEAD_FPS)


func _arrive(person: Villager) -> void:
	_leading = false
	_way = []
	person.look_at_cell(Grid.world_to_cell(player.position))
	led.emit(person.who)


## Somebody settled he walks past says hello of their own accord, once a phase:
## a line of their `Saludo` - or of their `Lluvia`, in the rain - said in
## passing, which he need not stop for. After it they have met, so talking to
## them does not wave again.
func _hail() -> void:
	if upset == ANGRY or not dialogue or _someone_speaking() \
			or Time.get_ticks_msec() < _quiet_until:
		return
	var now: Array = clock.moment().slice(0, 2)
	for who: int in folk:
		var person: Villager = folk[who]
		if person.met or not works(who) or person.asleep() or person.chatting() \
				or person.voice().busy() or _hailed.get(who) == now \
				or person.position.distance_to(player.position) > HAIL:
			continue
		var line := dialogue.pick(Dialogue.node_of(who, &"hails"))
		if raining.is_valid() and raining.call() and randi() % 2 == 0:
			var wet := dialogue.pick(Dialogue.node_of(who, &"rain"))
			line = wet if not wet.is_empty() else line
		if line.is_empty():
			continue
		_hailed[who] = now
		person.met = true
		person.remark(line)
		return


## Round the fire at dusk, with him near enough to listen, those sitting there
## tell a tale, once a day: the first he has not heard whose tellers are all
## there, else any of those. A line at a time, each by its teller, and over if
## one of them gets up.
func _tell_tale(delta: float) -> void:
	var day: int = clock.moment()[0]
	if _tale.is_empty():
		if _tale_day == day or not dialogue or upset == ANGRY \
				or Vector2(Grid.world_to_cell(player.position) - World.HEARTH).length() > TALE_NEAR:
			return
		var sitting := {}
		for who: int in folk:
			if folk[who].round_the_fire():
				sitting[Folk.KINDS[who]["name"]] = who
		if sitting.size() < 2:
			return
		var can := dialogue.series(Dialogue.tale).filter(func(node: String) -> bool:
			return not dialogue.kept(node).is_empty() and dialogue.kept(node).all(
				func(line: Array) -> bool: return sitting.has(line[0])))
		if can.is_empty():
			return
		var fresh := can.filter(func(node: String) -> bool: return not heard.has(node))
		var node: String = fresh[0] if not fresh.is_empty() else can.pick_random()
		heard[node] = true
		_tale_day = day
		_tale = dialogue.kept(node).map(func(line: Array) -> Array:
			return [sitting[line[0]], line[1]])
		_tale_wait = 0.0
		return
	_tale_wait -= delta
	var teller: Villager = folk.get(_tale[0][0])
	if not teller or not teller.round_the_fire():
		_tale = []
		return
	if _someone_speaking():
		_tale_wait = TALE_PAUSE
	if _tale_wait > 0.0:
		return
	teller.remark(_tale.pop_front()[1])
	_tale_wait = TALE_PAUSE


## Whoever was waiting for this teacher's lesson to be given sets off now.
func next_after(who: int) -> void:
	for next: int in Folk.KINDS:
		if Folk.KINDS[next].get("after", -1) == who and not lessons.has(next):
			send_for(next, NEXT_TEACHER)


## Whether anybody is saying something to him right now - out of doors or
## the host of the room he is in - which is when he stands and listens.
func speaking() -> bool:
	for person: Villager in folk.values():
		if person.voice().busy() and not person.voice().aside:
			return true
	return host != null and host.voice().busy()


## Whether anybody near him has a balloon up, to him or to each other.
func _someone_speaking(but: Villager = null) -> bool:
	for person: Villager in folk.values():
		if person != but and person.voice().busy() \
				and person.position.distance_to(player.position) <= OVERHEARS:
			return true
	return false


## Whether somebody may say something now: one voice at a time near him, so
## walking through the village is not five balloons at once - a hello, a chat
## or a tale waits until whoever is talking has finished, and a moment more.
## Out of his hearing anybody may.
func may_speak(person: Villager) -> bool:
	if person.position.distance_to(player.position) > OVERHEARS:
		return true
	return not _someone_speaking(person) and Time.get_ticks_msec() >= _quiet_until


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


## Where everybody awake is, for the corner map, which moves with them: in the
## world, to the pixel, for whoever is streamed in, and their routine's place
## for everybody else - nobody who is in bed, there or out of sight.
func about_now() -> Dictionary:
	var out := {}
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if folk.has(who):
			if not folk[who].asleep():
				out[who] = folk[who].position
		elif about(who):
			var plan := _spot_of(who, phase)
			if plan["does"] != "dormir":
				out[who] = Grid.cell_to_world(plan["at"])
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
## cell, and nobody else's to share, at work facing `facing`. One you left
## out in the street (`door` given) follows you in: `FOLLOWS_IN` seconds later
## they come through the door and walk to their place, instead of being there
## already as you step in, which had them in two places at once.
func welcome(who: int, at: Vector2, facing: int, door := Vector2.INF,
		bed := Vector2.INF) -> void:
	# At night they are in already, asleep where they sleep.
	if bed != Vector2.INF:
		host = _spawn(who, bed, func(_cell: Vector2i) -> bool: return true, false)
		host.lie_down()
		return
	var visit := _visit
	var outside := door != Vector2.INF
	if outside:
		await get_tree().create_timer(FOLLOWS_IN).timeout
		if visit != _visit:
			return
	host = _spawn(who, door if outside else at, func(_cell: Vector2i) -> bool: return true, false)
	host.home = Grid.world_to_cell(at)
	host.anchor = host.home
	host.reach = 0
	# At their bench, working, until you speak to them.
	host.bench = facing
	if not outside:
		return
	# At a guide's pace: you are waiting, and it is their own floor.
	host.pace = LEAD_PACE
	host.walk_fps = LEAD_FPS
	host.go(host.home, 0)
	# They come in through the door he has just come through and is still
	# standing in: solid, their disc lands on his and shoves him across the
	# room. So they walk through him, and are only solid again at their place
	# with him out of the way.
	var walking := host
	walking.solid(false)
	while is_instance_valid(walking) and walking == host and (not walking.settled()
			or walking.global_position.distance_to(player.global_position) < CLEAR_OF):
		await get_tree().process_frame
	if is_instance_valid(walking) and walking == host:
		walking.solid(true)


func dismiss() -> void:
	_visit += 1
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
		person.bring = _bring.bind(who)
		person.done = done.bind(who)
		person.pastime = _pastime.bind(who)
		person.may_speak = may_speak
	person.position = at
	person.can_stand = can_stand
	person.climb.ground = ground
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
