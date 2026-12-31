# 78. Un vecino que te lleva

Dos problemas al hablar con los vecinos. El primero: al cruzar el pueblo te
saludaban cinco a la vez. `_hail` sólo dejaba saludar a uno por fotograma, y al
fotograma siguiente saludaba otro. El segundo: los encargos (lección 50)
llegaban como una orden y una flecha en el mapa. En esta lección los vecinos
hablan de uno en uno. Además, quien te pide algo te ofrece llevarte, y si
aceptas va contigo en ese momento. Los encargos dejan de salir en el mapa.

## De uno en uno

`Village` mira si alguien cerca de ti (a menos de `OVERHEARS`) tiene el globo
abierto, sea para ti o para otro vecino: eso es `_someone_speaking`. Mientras
alguien habla, `tend` retrasa `_quiet_until` otros `TURN_GAP` milisegundos, así
que entre globo y globo queda un momento para leer.
- `_hail` no saluda mientras habla alguien ni durante esa pausa.
- Los cuentos de la hoguera esperan igual.
- `may_speak` hace lo mismo para las charlas entre vecinos: cada `Villager`
  recibe esa función, como recibe `works_at`, y `_chat` espera a que le toque.
- Lejos de ti, todos hablan cuando quieren, porque no los oyes.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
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


const OVERHEARS := 480.0
## How long, in milliseconds, nobody near him says anything after somebody
## near him has finished, so one balloon is read before the next comes up.
const TURN_GAP := 700
```

**`scripts/village.gd`** (cambios)

```gdscript
## Whoever was leading him to their errand's find is there (`lead`).
signal led(who: int)
signal brought(who: int)


var _tale_wait := 0.0
## Who is out with him on their errand (`lead`), or -1: left out of their
## routine while they are, and where they are taking him, until they get there.
var escort := -1
var _leading := false
var _way: Array[Vector2i] = []
## When somebody near him may next open their mouth (`may_speak`), in ticks.
var _quiet_until := 0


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


func send_for(who: int, after := 0) -> void:
	...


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


func speaking() -> bool:
	...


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
	person.listener = player
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person
```
<!-- /código -->

## Ofrecer, aceptar o dejarlo para mañana

Ahora `_talk` llama a `_offer_errand` y ya no a `_send_on_errand`. El vecino
dice lo que quiere y añade "¿Te vienes ahora? Te llevo yo.".
- **Aceptar.** `_offered` guarda quién espera tu respuesta. Mientras sigas
  cerca, `_intent` pone "Ir con …" en la tecla de acción, antes que hablar con
  nadie. Pulsarla llama a `_accept_errand`.
- **Rechazar.** Basta con alejarte (`_watch_offer`, más allá de
  `Village.FORGET`). Te dice que mañana te lo vuelve a pedir, y `_turned_down`
  apunta el día: `_errand_waits` no vuelve a ofrecerlo hasta el día siguiente,
  y la admiración tampoco sale. `_turned_down` se guarda con la partida.
- **Dejarlo a medias.** Si te alejas de un encargo empezado, o cargas una
  partida, el vecino te ofrece llevarte otra vez cuando le hablas.

`_send_on_errand` ya sólo elige el sitio. Al aceptar, `Village.lead` pone al
vecino en marcha.

En `_missions` el encargo sigue en la lista del inventario ("Urko te lleva a
por madera de tejo"), pero sin `at`. Como `Chart` y `Minimap` sólo dibujan la
flecha de una misión que tiene `at`, no hay nada que cambiar en ellos. Los
encargos van los últimos en `ids`, así que sólo se siguen si los eliges.

## El camino entero, una vez

El sitio del encargo puede estar a cien casillas, al otro lado del río. Ir
tramo a tramo hacia él, sin ver más allá, dejaba al guía atascado en el primer
recodo. Por eso `Route.far` busca el camino entero una sola vez, con A* en
ocho direcciones y un montón binario (`_push`, `_pop`). La búsqueda no sale del
rectángulo que va del vecino al sitio, ampliado en `MARGIN` casillas por cada
lado. Así queda acotada por el encargo y no por el mundo, como manda la regla de
no recorrer nunca el mapa entero, y aun así encuentra un vado o un puente que
quede a un lado.

`_lead_on` recorre ese camino a tramos de `LEG` casillas.
- Cada tramo se anda con `Route.find`, que rodea lo que se haya cruzado por
  medio, incluido tú.
- Si te quedas más atrás de `LAG`, el guía se para, se vuelve hacia ti
  (`waiting`) y sigue cuando estás a menos de `CAUGHT_UP`.
- Anda más deprisa que en su paseo (`LEAD_PACE`). `Villager.lead` guarda su
  paso normal y `unlead` se lo devuelve.
- Mientras guía, su plan es `guiar`, que no tiene siguiente paso, y `send` no
  lo mueve al cambiar la parte del día.

Al llegar emite `led`, y `_on_led` hace que diga qué es y cuántos quiere. Se
queda allí: lo que coges se lo das en el sitio, y `_deliver` lo suelta
(`release`), así que vuelve a su rutina. Si te alejas tanto que el `Streamer`
lo suelta, la búsqueda también termina.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
var pastime := Callable()
## Whether they may say their next line of a chat now (`Village.may_speak`):
## near him, one voice at a time.
var may_speak := Callable()


func _stand(delta: float) -> void:
	...


## Leading him to an errand's find (`Village.lead`): a leg of the way at a
## time, `way` the cells of it, at `brisk` pace, and nothing of their routine
## meanwhile - `guiar` is a plan with no next step. `waiting` is the village's:
## whether they have stopped for him to catch up.
func lead(way: Array[Vector2i], brisk: float, fps: float) -> void:
	if _own_pace < 0.0:
		_own_pace = pace
		_own_fps = walk_fps
	pace = brisk
	walk_fps = fps
	_indoors(false)
	_carry(false)
	_show_tool(false)
	_partner = null
	_job = IDLE
	_does = "guiar"
	anchor = way[-1] if not way.is_empty() else _cell
	reach = 0
	_path = way.duplicate()


## Their own pace again, the errand over.
func unlead() -> void:
	waiting = false
	if _own_pace >= 0.0:
		pace = _own_pace
		walk_fps = _own_fps
		_own_pace = -1.0


## The cell they stand in, or are stepping into.
func cell() -> Vector2i:
	return _cell


## Whether they have walked the way they were given and stand at its end.
func idle() -> bool:
	return settled()


var waiting := false
var _own_pace := -1.0
var _own_fps := 0.0


## A chat: once the two of them are both standing where they meant to meet,
## turns at saying something, never both at once, and then each their own way.
func _chat() -> void:
	_rest = 0.5
	if not is_instance_valid(_partner) or _partner._partner != self or _spare <= 0.0:
		_partner = null
		_take_pastime()
		return
	if not (settled() and _partner.settled()):
		return
	_face(Player.heading_of(_partner.position - position))
	if _speech.busy() or _partner.voice().busy() \
			or may_speak.is_valid() and not may_speak.call(self):
		return
	if _chat_left <= 0 or _scripted and _script.is_empty():
		# Said their piece: off, and the other one finds the chat over.
		_partner = null
		_take_pastime()
		return
	if _scripted:
		# A written chat: their own line when it is their turn, over when the
		# lines are.
		if _script[0][0] == who:
			remark(_script.pop_front()[1])
			_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)
		return
	_chat_left -= 1
	remark(Village.chatter(who, slow > 1.0))
	_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)
```
<!-- /código -->

<!-- código: scripts/route.gd -->
**`scripts/route.gd`** (cambios)

```gdscript
static func find(from: Vector2i, to: Vector2i, can_stand: Callable) -> Array[Vector2i]:
	...


## The whole way from `from` to `to`, however far, for somebody leading him
## there (`Village.lead`): an A* search, eight ways like `find`, kept inside
## the box round the two grown by `MARGIN` - bounded, like every loop over
## cells, by the errand and not by the world - so a ford or a bridge off to
## the side is found. To the reachable cell nearest `to` if it cannot be
## reached; empty if he is there.
const MARGIN := 40
static func far(from: Vector2i, to: Vector2i, can_stand: Callable) -> Array[Vector2i]:
	var box := Rect2i(from, Vector2i.ZERO).expand(to).grow(MARGIN)
	box.size += Vector2i.ONE
	var came := {from: from}
	var cost := {from: 0.0}
	# A binary heap of [estimate, cell].
	var open: Array = [[_apart(from, to), from]]
	var best := from
	var nearest := _apart(from, to)
	while not open.is_empty():
		var at: Vector2i = _pop(open)[1]
		if at == to:
			best = at
			break
		var apart := _apart(at, to)
		if apart < nearest:
			nearest = apart
			best = at
		for step: Vector2i in World.RING:
			var next: Vector2i = at + step
			if not box.has_point(next):
				continue
			var spent: float = cost[at] + (1.4 if step.x != 0 and step.y != 0 else 1.0)
			if cost.has(next) and cost[next] <= spent:
				continue
			if not came.has(next) and not can_stand.call(next) and next != to:
				cost[next] = -INF
				continue
			if step.x != 0 and step.y != 0 and not (can_stand.call(at + Vector2i(step.x, 0))
					and can_stand.call(at + Vector2i(0, step.y))):
				continue
			came[next] = at
			cost[next] = spent
			_push(open, [spent + _apart(next, to), next])
	var found: Array[Vector2i] = []
	while best != from:
		found.push_front(best)
		best = came[best]
	return found


static func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var up := (i - 1) / 2
		if heap[up][0] <= heap[i][0]:
			break
		var swap: Array = heap[up]
		heap[up] = heap[i]
		heap[i] = swap
		i = up


static func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var i := 0
	while true:
		var low := i
		for child in [2 * i + 1, 2 * i + 2]:
			if child < heap.size() and heap[child][0] < heap[low][0]:
				low = child
		if low == i:
			break
		var swap: Array = heap[low]
		heap[low] = heap[i]
		heap[i] = swap
		i = low
	return top
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _errand_done := {}
## Who has just offered to take you on their errand and waits for a yes - the
## action key, `_accept_errand` - or -1. Walking off is a no, and they ask
## again the next day: `_turned_down`, villager -> the day, saved.
var _offered := -1
var _turned_down := {}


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
	_village.dialogue = _dialogue
	_village.raining = func() -> bool: return _weather.kind == Weather.RAIN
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
	_village.led.connect(_on_led)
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


func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	# The village's panel says what the stores hold now, whatever emptied or
	# filled them - a heap, a price, a building - not what they held at dawn.
	# It rebuilds only when something changed.
	_hud.show_village(_upkeep(), _in_stores(), _upset, _tomorrow())
	if _crossing:
		return
	Cursor.point(_pointer())
	_show_ghost()
	# A work clicked down out of reach: set down once he is beside it, or
	# forgotten if he went elsewhere.
	if _set_at != NOWHERE and not _player.following() and _free():
		var at := _set_at
		_set_at = NOWHERE
		if _beside(at) and _can_set(at):
			_set_down(at)
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = not _storable().is_empty()
		# And it is as full as it is: spending what is in it, anywhere, empties it.
		_room.fill(_heap_of(_inside_of))
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		_name_action()
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
	_watch_offer()
	_tend_bear()
	var beckoning := _beckoning()
	for who: int in _village.folk:
		_village.folk[who].beckons = who in beckoning
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_name_action()
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
			beside = fire
	if _plinth:
		_plinth.ask(not _building
			and _plinth.position.distance_to(_player.position) < Statue.ASKS)
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## The action key on a person: they turn to you, wave, and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	# Mid-conversation, the key is for reading on, not for starting another.
	if is_instance_valid(_conversing):
		return
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		_handing = true
		await get_tree().create_timer(Villager.GREETING).timeout
		_handing = false
		if not is_instance_valid(person):
			return
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	# Back from an errand with what they wanted: that first. Then, out of doors,
	# a settled villager with nothing asked of you lately sends you on one.
	if _errands.has(who) and _errand_ready(who):
		_deliver(who, person)
		return
	# Out with you, not there yet; or an errand left half done - walked off
	# from, or a game loaded - which they offer to take you on again.
	if _errands.has(who) and person != _village.host:
		var find: Dictionary = Errand.KINDS[_errands[who]["find"]]
		if _village.escort == who:
			person.say([["Sígueme, ya queda poco." if not _village.arrived()
				else "Ahí lo tienes: %s." % find["name"], Errand.icon(_errands[who]["find"]),
				&"arrow"]])
		else:
			_offered = who
			person.say([["¿Vamos a por %s? Te llevo yo." % find["name"],
				Errand.icon(_errands[who]["find"]), &"arrow", &"hello"]])
		return
	# Angry, out of doors, nobody has anything for you but the complaint: no
	# errand, no bear, no mammoth, until the village has eaten. Only unhappy,
	# they still ask.
	if _upset == Village.ANGRY and person != _village.host and _village.works(who):
		person.say([["Con hambre no se trabaja. Falta %s en los almacenes." % _lacking_words(),
			&"store", &"tired"]])
		return
	# Dako and his bear: the one in the trap first, then the hunt itself.
	if who == Folk.HUNTER and person != _village.host:
		if _bear.get("stage", -1) == Bear.CAUGHT:
			_bear_home(person)
			return
		if _bear_due() and _ask_bear(person):
			return
	# Tarsa and her mammoth, once she has her stoneyard.
	if who == Folk.MASON and person != _village.host and _statue_due() \
			and _propose_statue(person):
		return
	if _errand_due(who, person):
		_offer_errand(who, person)
		return
	# Taught you before he had a building to ask for - a game from before Ruma
	# had his workshop: the building now.
	if row.has("teaches") and row.has("builds") and state == Folk.TAUGHT and not site:
		_found_site(who)
		_refresh_craft()
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
		return
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([["Mi %s aún está a medias. Acércate al sitio: el cartel de la obra te dice lo que le falta." % site.row()["name"],
			&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if (row.has("teaches") or row.has("cooks")) and state >= Folk.TAUGHT \
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
	# Somebody who comes to you for a building and has nothing to teach first:
	# who they are, and straight on to the building.
	if not row.has("teaches") and row.has("builds") and state < Folk.BUILDING:
		_commission(who, person)
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		_chat_with(person)
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		var meets := await _words(who, &"meets")
		if is_instance_valid(person):
			person.say(Folk.asking(who, meets))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)


## The same, wherever they are: whether talking to them out of doors would send
## you on an errand now.
func _errand_waits(who: int) -> bool:
	if not Folk.KINDS[who].has("errand"):
		return false
	if not _village.works(who) or _errands.has(who) or _upset == Village.ANGRY \
			or _turned_down.get(who, -1) == _clock.moment()[0]:
		return false
	if not _errand_done.has(who):
		return true
	# Once done, asked again only while it is still good for something - a
	# master's tool not made yet that wants more of it than you have - and a
	# day after the last: otherwise they would send you for what nobody needs.
	return _errand_wanted(Folk.KINDS[who]["errand"]) \
		and _clock.now() - _errand_done[who] >= Clock.DAY


func _beckoning() -> Array:
	...


## Offers you their errand: what they want, and to take you to it now. Yes
## is the action key while you are still beside them (`_intent`); walking
## off is a no (`_watch_offer`), until tomorrow.
func _offer_errand(who: int, person: Villager) -> void:
	var kind: int = Folk.KINDS[who]["errand"]
	_offered = who
	person.say([[Errand.KINDS[kind]["asks"] + " ¿Te vienes ahora? Te llevo yo.",
		Errand.icon(kind), &"arrow", &"hello"]])


## Whoever offered and is still waiting for a yes: still near, or it is a no -
## and they say they will ask again tomorrow. Turning down a half-done errand
## (one they offered to take you on again) is only not going now.
func _watch_offer() -> void:
	if _offered < 0:
		return
	var asking: Villager = _village.folk.get(_offered)
	if asking and asking.position.distance_to(_player.position) <= Village.FORGET:
		return
	if not _errands.has(_offered):
		_turned_down[_offered] = _clock.moment()[0]
		if asking:
			asking.remark(["Otro día, entonces. Mañana te lo vuelvo a pedir.", &"sleep", &"arrow"])
	_offered = -1


## Yes: the errand is on - its find picked out there and then, if it was not
## yet - and they set off to take you to it, which is all the pointing it
## gets: there is no mark on the maps for an errand. Somewhere new each time.
func _accept_errand(who: int) -> void:
	_offered = -1
	var person: Villager = _village.folk.get(who)
	if not person:
		return
	_player.face(person.position - _player.position)
	if not _errands.has(who) and not _send_on_errand(who):
		_speak(person, &"tells")
		return
	_refresh_craft()
	person.say([["¡Vamos! Sígueme.", Errand.icon(_errands[who]["find"]), &"arrow"]])
	_village.lead(who, _errands[who]["cell"])


## Their find, out in its zones: standing there from now on, or, for one that
## grows, one of them growing picked to go to. False if there is nowhere.
func _send_on_errand(who: int) -> bool:
	var kind: int = Folk.KINDS[who]["errand"]
	var cell := Errand.spot(kind, _rng)
	if cell == Errand.NOWHERE:
		return false
	_errands[who] = {"find": kind, "cell": cell, "found": false}
	if Errand.KINDS[kind].has("wants"):
		# Grown, not put down: what you gather of it counts, from the bag.
		_errands[who]["wants"] = Errand.KINDS[kind]["wants"]
	else:
		_place_find(who)
	return true


## There: they say what it is, and how many they want of one that grows, and
## wait beside it to be given it.
func _on_led(who: int) -> void:
	var person: Villager = _village.folk.get(who)
	if not person or not _errands.has(who):
		return
	var kind: int = _errands[who]["find"]
	var line := "Ahí lo tienes: %s." % Errand.KINDS[kind]["name"]
	if _errands[who].has("wants"):
		line += " Tráeme %d; te espero aquí." % _errands[who]["wants"]
	else:
		line += " Cógelo y dámelo; te espero aquí."
	person.say([[line, Errand.icon(kind)]])


## Hands the find over: it flies to them, and they say what it is good for.
## The bag is settled before anything is seen, as in `_exchange`.
func _deliver(who: int, person: Villager) -> void:
	var kind: int = _errands[who]["find"]
	var many: int = _errands[who].get("wants", 1)
	var material: StringName = Errand.KINDS[kind].get("material", &"")
	if material != &"":
		_pay({material: many})
	else:
		_bag.finds[kind] -= many
		if _bag.finds[kind] <= 0:
			_bag.finds.erase(kind)
	_bag.finds_given[kind] = _bag.finds_given.get(kind, 0) + many
	_errands.erase(who)
	_errand_done[who] = _clock.now()
	_refresh_craft()
	if _village.escort == who:
		# Back to their day; the thanks first, which they stand still for.
		_village.release()
	_handing = true
	_player.still = true
	_player.face(person.position - _player.position)
	_player.act(Player.GIVE)
	var thrown := Handover.throw(_entities, Errand.icon(kind), _player.position,
		person.position, Handover.REACH)
	await thrown.landed
	_player.still = false
	_handing = false
	if is_instance_valid(person):
		person.say([[Errand.KINDS[kind]["thanks"], Errand.icon(kind)]])


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _indoors:
		return _intent_indoors()
	# Offered to take you on their errand: the key is yes.
	if _offered >= 0 and _village.folk.has(_offered) \
			and _village.folk[_offered].position.distance_to(_player.position) <= Village.FORGET:
		return ["Ir con %s" % Folk.KINDS[_offered]["name"], _accept_errand.bind(_offered)]
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var errand := _find_at_hand()
	if errand >= 0:
		return [Errand.KINDS[_errands[errand]["find"]]["verb"], _pick_find.bind(errand)]
	var bone := _bone_at_hand()
	if bone != Errand.NOWHERE:
		return ["Recoger hueso", _pick_bone.bind(bone)]
	if _plinth and _statue["carried"] > 0 \
			and _plinth.position.distance_to(_player.position) < Statue.REACH:
		return ["Poner huesos", _give_bones]
	var body := _carcass_at_hand()
	if body:
		return ["Recoger carne", _pick_meat.bind(body)]
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			return [Toolkit.KINDS[Toolkit.SPEAR]["verb"], _hunt.bind(prey)]
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	# A ripe plant: it is standing on a cell nothing else can be on, so there is
	# nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		return ["Cosechar", _harvest.bind(cell, crop)]
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		return ["Encender", _relight.bind(cold)]
	# Something you set down, just ahead: the axe takes it down again, and
	# otherwise it does what it is for - a sign is read, a bench sat on.
	var ahead := cell + _player.facing_step()
	var work: Work = _placed.get(ahead)
	if work:
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0 \
				and work.kind != Work.TRAP:
			return ["Desmontar", _take_down.bind(ahead)]
		if Work.KINDS[work.kind]["verb"] != "":
			return [Work.KINDS[work.kind]["verb"], _use_work.bind(work)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		# A tree or a rock without the tool for it is not felled or quarried but
		# beaten at with your fists, and the key says so.
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# A dish in your hands is eaten, wherever you are - but not when full, which
	# would be throwing it away.
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _energy < MAX_ENERGY:
		return ["Comer", _eat.bind(_bag.eating)]
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _can_set(ahead):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
	var held := _bag.held if _bag.tools.get(_bag.held, 0) > 0 else Toolkit.NONE
	# The hoguera goes in the ground.
	if held == Toolkit.FIRE:
		return [Toolkit.KINDS[held]["verb"], _light_fire.bind(cell)]
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
	# An open furrow takes the seed in your hands, and the hoe breaks new ground.
	if _bag.held == Bag.GRAIN and _tilled.has(cell) and not _crops.has(cell):
		return ["Sembrar", _sow.bind(cell)]
	if held == Toolkit.HOE and not _tilled.has(cell) and _sowable(cell):
		return [Toolkit.KINDS[held]["verb"], _till.bind(cell)]
	# ...and smooths over a furrow with nothing in it.
	if held == Toolkit.HOE and _tilled.has(cell) and not _crops.has(cell):
		return ["Allanar", _untill.bind(cell)]
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


## What he is in the middle of, for the inventory: every building staked out
## and not finished, yours first - what it is, the stage it is on, and what that
## stage still wants against what you have of it, bag and stores. `id` is the
## building's kind, and `tracked` whether it is the one on the maps.
func _missions() -> Array:
	var out := []
	var stock := _bag.stock()
	var open := _all.filter(func(building: House) -> bool: return not building.finished())
	# Errands last: with nowhere on the maps to point at, they are followed only
	# when chosen.
	var ids: Array = open.map(func(building: House) -> int: return building.kind) \
		+ ([Bear.MISSION] if _hunting() else []) \
		+ ([Statue.MISSION] if _gathering_bones() else []) \
		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who)
	var follow := -1
	if _tracking in ids:
		follow = _tracking
	elif not ids.is_empty():
		follow = ids[open.size() - 1] if not open.is_empty() else ids[0]
	for building: House in open:
		var who := _owner_of(building)
		var title := "Mi casa" if who < 0 else "%s de %s" % [
			building.row()["name"].capitalize(), Folk.KINDS[who]["name"]]
		var stages := building.stages()
		var step := "Fase %d de %d: %s" % [building.next_stage() + 1, stages.size(),
			stages[building.next_stage()]["name"].to_lower()]
		var needs := []
		var wanted := building.needs()
		for resource: StringName in wanted:
			needs.append({"icon": Handover.ICONS[resource], "name": Bag.NAMES[resource],
				"have": stock.get(resource, 0), "want": wanted[resource]})
		if needs.is_empty():
			step += " - lista para construir"
		out.append({"id": building.kind, "title": title, "step": step, "needs": needs,
			"tracked": building.kind == follow,
			"at": building.position + House.PLAN.get_center()})
	# The errands: where the find is, until you have it, and then whoever wants it.
	for who: int in _errands:
		var errand: Dictionary = _errands[who]
		var kind: int = errand["find"]
		var row: Dictionary = Errand.KINDS[kind]
		var name: String = Folk.KINDS[who]["name"]
		var found := _errand_ready(who)
		var wants: int = errand.get("wants", 1)
		var step := "Dáselo a %s" % name if found \
			else "%s te lleva a por %s" % [name, row["name"]] if _village.escort == who \
			else "Pídele a %s que te lleve a por %s" % [name, row["name"]]
		# No `at`: an errand is not marked on the maps - whoever sent you takes
		# you there.
		out.append({"id": Errand.MISSION + who, "title": "Encargo de %s" % name,
			"step": step,
			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": mini(_have_of(kind), wants) if errand.has("wants") \
					else (1 if found else 0), "want": wants}],
			"tracked": Errand.MISSION + who == follow})
	if _hunting():
		out.append(_bear_mission(follow == Bear.MISSION))
	if _gathering_bones():
		out.append(_statue_mission(follow == Statue.MISSION))
	return out


## Writes the game into the slot picked, under the name given, and says
## whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save(slot: int, title: String) -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := _bag.save()
	data.merge({
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _inside_of.position + House.OUTSIDE if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
		"errands": _errands, "errand_done": _errand_done, "turned_down": _turned_down,
		"bear": _bear,
		"statue": _statue,
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
		"gathered": _village.gathered,
		"heard": _village.heard, "told_on": _told_on,
		"weather": _weather.kind,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
			return out, {}),
	})
	if not SaveGame.write(slot, data, title):
		_quit.say("No se ha podido guardar.")
		return
	_slot = slot
	_title = title
	_quit.say("Guardada en el hueco %d." % (slot + 1))


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_title = data["title"]
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	# Before the clock, which announces the day: a game saved before the
	# upkeep has paid every dawn so far.
	_fed_day = data.get("fed_day", data["clock"][0])
	_upset = int(data.get("upset", Village.CONTENT))
	_short_of = data.get("short_of", {})
	_village.upset = _upset
	_village.gathered = data.get("gathered", {})
	_village.heard = data.get("heard", {})
	_told_on = data.get("told_on", {})
	_weather.restore(data.get("weather", Weather.CLEAR))
	_worked = data["worked"]
	_regrows = data["regrows"]
	# The clock before the crops, because a crop's age is the clock's time since
	# it was sown.
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		_place_crop(cell, saved[0], saved[1])
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	# Games saved before Ruma's workshop have nothing of his set down.
	var placed: Dictionary = data.get("placed", {})
	# A work is `[kind, across, flip]`; games saved before fences were turned by
	# hand kept only the kind, and before they had four sides, not the flip.
	for cell: Vector2i in placed:
		var work: Variant = placed[cell]
		if work is Array:
			_place_work(work[0], cell, work[1], work.size() > 2 and work[2])
		else:
			_place_work(work, cell)
	# Games saved before Dako's bear have never heard of it.
	_bear = data.get("bear", {})
	_show_bear()
	_statue = data.get("statue", {})
	_show_statue()
	_restore_building(_house, data["house"])
	_thought.remember(data["said"])
	_village.lessons = data["lessons"]
	# A game saved with the house up from before the old man came for the house
	# rather than the first night in it.
	if _house.finished():
		_send_for_neighbours()
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_hud.map_seen(_seen_map)
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)
	# Games saved before the errands have none.
	_errands = data.get("errands", {})
	_errand_done = data.get("errand_done", {})
	_turned_down = data.get("turned_down", {})
	for who: int in _errands:
		if not _errands[who]["found"] and not _errands[who].has("wants"):
			_place_find(who)

	for resource in _bag.carried:
		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

Y una pregunta nueva en las instrucciones:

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
	["¿Cómo hago un encargo?",
		"Cuando un vecino tiene un encargo, te pide algo nuevo para su oficio, como tejo, obsidiana o lino, y te ofrece llevarte. Pulsa la E (Ir con...) y te acompaña hasta allí en ese momento; si te quedas atrás, te espera. Allí te espera también mientras lo coges, y se lo das sin volver al pueblo. Si te vas sin aceptar, te lo vuelve a pedir al día siguiente. Los encargos no salen en el mapa: el camino te lo enseña él."],
	["¿Para qué hablo con los vecinos?",
		"Para conocerlos. Cada día que hablas con alguien que ya vive en el pueblo te cuenta un poco más de su historia, y tú le contestas; cuando no le queda nada que contar, te dice lo que le pasa por la cabeza, según el tiempo o la hora. Al pasar a su lado te saludan, de uno en uno, cuando acaban su trabajo charlan entre ellos, y al atardecer, junto a la hoguera, cuentan historias si te sientas cerca."],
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
