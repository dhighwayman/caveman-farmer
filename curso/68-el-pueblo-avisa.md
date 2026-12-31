# 68. El pueblo avisa

Hasta ahora el hambre del pueblo llegaba de golpe: amanecía, faltaba algo en
los almacenes y todo el mundo dejaba de trabajar con una nube encima. Para un
juego tranquilo es demasiado castigo y llega sin aviso. En esta lección pasan
tres cosas:

- **La víspera se sabe.** El panel del pueblo pone en rojo lo que no va a
  alcanzar mañana, contando lo que los vecinos aún tienen que traer hoy, y
  añade una línea, «Mañana faltará». Al atardecer él lo dice en voz alta, una
  vez al día.
- **El enfado va por grados.** El primer amanecer sin comer, el pueblo queda
  *descontento*; el segundo seguido, *enfadado*. El primero en que coman todo,
  vuelve a estar *contento*.
- **Con hambre se trabaja, pero menos.** Descontentos traen tres cargas al día
  en lugar de cinco, y enfadados dos, todo más despacio. Así un pueblo con
  hambre puede volver a llenar sus almacenes. Sólo enfadados dejan de darte
  encargos y de ayudarte a construir, y sólo entonces llevan la nube.

## Tres humores

`Village.upset` ya no es sí o no: ahora dice cuánto (`CONTENT`, `UNHAPPY`,
`ANGRY`). Dos tablas, `LOADS` y `SLOW`, dan por humor las cargas del día y
cuánto más tarda cada cosa. `done` mira `LOADS` y `_works_at` deja de negar el
trabajo. `coming` cuenta lo que falta por llegar hoy de un material: es lo que
hace falta para saber si mañana alcanzará.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
## What they say to each other, content and hungry: a line each, picked at random.
const CHATTER := [
	["¿Qué tal el día?", &"hello"],
	["Lo mío ya está en el almacén.", &"store", &"full"],
	["Esta noche, al fuego.", &"fire", &"plus", &"sleep"],
	["Con casa se vive mejor.", &"house", &"full"],
	["Mañana, más.", &"sleep", &"arrow", &"energy"],
]


## How the village feels (`main.gd`'s `_feed_village`): content, unhappy after
## a dawn that went short, angry after two in a row; the first dawn paid in full
## makes it content again. Unhappy or angry they still work, only slower and
## less (`LOADS`, `SLOW`), so a hungry village can still fill its own stores.
var upset := CONTENT


var _away := {}

const CONTENT := 0
const UNHAPPY := 1
const ANGRY := 2
## By mood: loads a day, and how much longer each blow, each breather at the
## door and each trip out of sight takes.
const LOADS := [Folk.GATHERS, 3, 2]
const SLOW := [1.0, 1.5, 2.0]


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
```
<!-- /código -->

El aldeano recibe su `slow` del pueblo y alarga con él cada golpe y cada
descanso en la puerta. Cuando está a disgusto, en las charlas refunfuña:

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
## And the village's three about the day's work (`Village`): a load is home
## (`bring`, into the stores), whether their day's work is done - `Folk.GATHERS`
## loads, fewer while the village is hungry (`done`) - and what to do with the
## rest of it then (`pastime`, a plan like `Routine.at`'s).
var bring := Callable()


var pastime := Callable()
## How much longer each blow and each breather at the door takes: more than one
## while the village is hungry (`Village.SLOW`).
var slow := 1.0


## A PixelLab storm cloud in its place while the village is angry
## (`Village._process`), so you see it from afar as you see a `!`.
const CROSS := preload("res://assets/ui/icon_angry.png")


## The mark over the head: above the top of their cell, and out of the way
## while they speak, since the balloon hangs in the same place.
## The cloud of an angry villager hangs there too, unless a `!` has it.
func _show_beckon() -> void:
	_beckon.visible = beckons and not _speech.busy()
	_cross.visible = cross and not beckons and not _speech.busy() and visible
	var top := _sprite.offset.y * 2.0
	var bob := roundf(sin(Time.get_ticks_msec() / 1000.0 * BECKON_SPEED) * BECKON_BOB)
	if _beckon.visible:
		_beckon.position = Vector2(-BECKON.get_width() / 2, top - BECKON.get_height() + bob).round()
	if _cross.visible:
		_cross.position = Vector2(-CROSS.get_width() / 2, top - CROSS.get_height() + bob).round()


## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. `working` is whether they have a trade to ply yet - until then a trip
## to work is a walk there and back, a round of two.
func follow(plan: Dictionary, working: bool) -> void:
	_spare = INF
	# The day's work done - less of it while the village is hungry: the working
	# part of the day is their own.
	if plan["does"] == "trabajar" and working and not trade.is_empty() and _done():
		plan = pastime.call()
		_spare = randf_range(SPARE.x, SPARE.y)
	_partner = plan.get("with")
	_chat_left = CHAT_LINES
	if _partner:
		chatted = _partner
		_spare = CHAT_FOR
	_carry(false)
	_show_tool(false)
	_job = IDLE
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_tries = 0
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar" and not (working and not trade.is_empty()):
		_does = "ronda"
		_stops.assign([home, plan["at"]])
	match _does:
		"ronda":
			_head_to(_stops[0])
		"trabajar":
			_to_work()
		_:
			go(plan["at"], plan["reach"])
			_does = plan["does"]


## A trip to work, one leg at a time.
func _work() -> void:
	match _job:
		GOING:
			if not _at_work():
				_to_work()
				return
			_tries = 0
			_face(Player.heading_of(Vector2(_facing_cell - _cell)))
			_job = WORKING
			_beats = BEATS
			_show_tool(true)
			_rest = BEAT
		WORKING:
			if _beats > 0 and not _at_work():
				# Gone from under them: off to the next, as if they had not set out.
				_job = IDLE
				_rest = BEAT
				return
			if _beats > 0:
				_beats -= 1
				_blow(_beats == 0)
				_rest = BEAT * slow
				return
			_show_tool(false)
			_carry(true)
			_job = HOMING
			_head_to(home)
		HOMING:
			_face(Player.NORTH)
			if visible and is_inside_tree():
				Handover.throw(get_parent(), Handover.ICONS[trade["carries"]], position,
					drop_at - Handover.HANDS)
			# One load, into the village's stores.
			if bring.is_valid():
				bring.call()
			_carry(false)
			_job = RESTING
			_rest = DOOR_PAUSE * slow
		_:
			if _done():
				_take_pastime()
				return
			_to_work()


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
	if _speech.busy() or _partner.voice().busy():
		return
	if _chat_left <= 0:
		# Said their piece: off, and the other one finds the chat over.
		_partner = null
		_take_pastime()
		return
	_chat_left -= 1
	_speech.aside = true
	_speech.say([Village.chatter(who, slow > 1.0)])
	_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)
```
<!-- /código -->

## Mañana

`_tomorrow` es la cuenta: lo que se come al día, menos lo que hay en los
almacenes y lo que los vecinos aún traerán hoy. Lo que quede es lo que faltará.
`_warn_short` lo dice al atardecer (`WARN_AT`), cuando ya ha llegado casi todo,
y `_warned_day` evita que lo repita ese día. `_feed_village` sube el humor un
grado por cada amanecer corto y lo baja a contento con el primero pagado; cada
cambio tiene su frase. Lo que se niega por estar a disgusto (encargos, el oso,
el mamut, construir) sólo se niega ya con el pueblo enfadado:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The village's upkeep (`Folk.KINDS`' `upkeep`): the last day whose dawn was
## paid (or tried), how the village feels about it (`Village.CONTENT`,
## `UNHAPPY`, `ANGRY`), and what the last dawn lacked (store -> how many), for
## the villagers to say. Saved.
var _fed_day := 1


var _upset := Village.CONTENT


var _short_of := {}
## The last day the village warned that tomorrow's dawn would go short: once a
## day is enough (`_warn_short`).
var _warned_day := 0
## When: sunset (`Clock.PHASES`), the ring round the hearth.
const WARN_AT := 3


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
		_send_on_errand(who, person)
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
		_speak(person, &"tells")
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
	if not _village.works(who) or _errands.has(who) or _upset == Village.ANGRY:
		return false
	if not _errand_done.has(who):
		return true
	# Once done, asked again only while it is still good for something - a
	# master's tool not made yet that wants more of it than you have - and a
	# day after the last: otherwise they would send you for what nobody needs.
	return _errand_wanted(Folk.KINDS[who]["errand"]) \
		and _clock.now() - _errand_done[who] >= Clock.DAY


## Who has something for you, out of doors: a newcomer come to offer you their
## trade (fetched to your door, `COMING`, or met and still asking, `ASKING`: a
## teacher's tool, the cook's cantina), an errand, Dako's bear, Tarsa's mammoth.
## The same tests `_talk` makes, in its order, so the mark over a head
## (`Villager.beckons`) and on the map never promises what talking to them
## would not give.
func _beckoning() -> Array:
	var out := []
	for who: int in Folk.KINDS:
		var row: Dictionary = Folk.KINDS[who]
		var state := _village.state(who)
		var comes := state == Folk.ASKING or state == Folk.COMING and _village.folk.has(who)
		if ((row.has("teaches") or row.has("cooks")) and comes) \
				or _upset != Village.ANGRY and (who == Folk.HUNTER and _bear_due() \
					or who == Folk.MASON and _statue_due()) \
				or _errand_waits(who):
			out.append(who)
	return out


## The action key at a building that still has something to put up: it hands
## over what the next stage wants, and once nothing is missing, puts it up.
func _build(site: House) -> void:
	# Nobody helps raise a building in an angry village.
	if _upset == Village.ANGRY:
		_hud.deny_materials()
		if not _says.busy():
			_says.say([["El pueblo está enfadado: hasta que coma, nadie me ayuda a construir.",
				&"house", &"tired"]])
		return
	# Whatever it still wants that you have goes onto it first - the bag, then
	# the stores - so a stage can want more than a bag holds, and a full store
	# is a stage built in one go.
	var handed := {}
	var wanted := site.needs()
	for resource: StringName in wanted:
		var amount := _bag.take_out(resource, wanted[resource])
		if amount > 0:
			site.give(resource, amount)
			_show_stock(resource)
			handed[resource] = amount
	var missing := site.needs()
	if not missing.is_empty():
		if not handed.is_empty():
			# Seen going over, the way paying a teacher is: hands out, and each
			# piece flies to the building that asked for it.
			var middle := site.position + House.PLAN.get_center()
			_player.face(middle - _player.position)
			_player.act(Player.GIVE)
			Handover.pay(_entities, handed, _player.position, middle)
			_sound.play(&"recoger")
			site.ask(true)
		else:
			_hud.deny_materials(missing)
		return
	# Everything is there: the work itself, if there is the strength for it.
	var stage: Dictionary = site.stages()[site.next_stage()]
	if not _has_energy(stage["energy"]):
		return
	_spend(stage["energy"])
	_sound.play(&"construir")
	site.ask(false)
	_refresh_craft()
	_raise(site)


## A dawn in the village: the day's upkeep comes out of the stores, never your
## bag - what the villagers brought home yesterday is already in them
## (`_on_brought`). Anything short and the village is unhappy, a second dawn
## short in a row and it is angry; the first dawn paid in full mends it.
func _feed_village() -> void:
	_short_of = {}
	var upkeep := _upkeep()
	for takes: StringName in upkeep:
		var got := _bag.take_stored(takes, upkeep[takes])
		if got < upkeep[takes]:
			_short_of[takes] = upkeep[takes] - got
	var was := _upset
	_upset = Village.CONTENT if _short_of.is_empty() else mini(_upset + 1, Village.ANGRY)
	_village.upset = _upset
	_refresh_craft()
	if _upset == was:
		return
	match _upset:
		Village.UNHAPPY:
			_says.say([["El pueblo pasa hambre: falta %s en los almacenes. Hoy trabajarán más despacio." \
				% _lacking_words(), &"house", &"tired"]])
		Village.ANGRY:
			_says.say([["Otro día sin comer: el pueblo se ha enfadado. Falta %s en los almacenes." \
				% _lacking_words(), &"house", &"tired"]])
		_:
			_says.say([["Hoy el pueblo ha comido. Vuelven a trabajar con ganas.", &"house", &"full"]])


## What tomorrow's dawn will lack, store -> how many, as things stand: the
## upkeep against what is in the stores and what the villagers still have to
## bring home today (`Village.coming`).
func _tomorrow() -> Dictionary:
	var out := {}
	var upkeep := _upkeep()
	var stores := _in_stores()
	for takes: StringName in upkeep:
		var short: int = upkeep[takes] - stores.get(takes, 0) - _village.coming(takes)
		if short > 0:
			out[takes] = short
	return out


## At sunset, with the day's loads mostly home, he says once what tomorrow's
## dawn will lack - in time to fill it before the village goes hungry.
func _warn_short(phase: int) -> void:
	if phase != WARN_AT or _warned_day == _day:
		return
	var short := _tomorrow()
	if short.is_empty():
		return
	_warned_day = _day
	_says.say([["Mañana faltará %s en los almacenes. Tengo que llevarlo antes del amanecer." \
		% _lacking_words(short), &"store", &"tired"]])


## A villager brought a load home, in sight or out of it: onto their store's
## heap, and the village's panel says so.
func _on_brought(who: int) -> void:
	var keeps: StringName = Folk.KINDS[who]["works"]["carries"]
	_bag.store(keeps, 1)
	_hud.show_village(_upkeep(), _in_stores(), _upset, _tomorrow())
	_hud.village_brought(keeps)
	_refresh_craft()


## What the last dawn lacked (or `short`), in words: "2 de madera y 1 de pescado".
func _lacking_words(short := _short_of) -> String:
	var parts := []
	for takes: StringName in short:
		var name: String = "cosecha" if takes == Bag.HARVEST else Bag.NAMES[takes]
		parts.append("%d de %s" % [short[takes], name])
	if parts.size() < 2:
		return "".join(parts)
	return "%s y %s" % [", ".join(parts.slice(0, -1)), parts[-1]]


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

## El panel

El panel junto al reloj escribe el humor con su color (verde, ámbar, rojo),
pinta en rojo lo que faltará mañana y no lo que falta ahora, y muestra la línea
del aviso mientras falte algo:

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## What the village eats a day, what the stores hold, how it feels and what
## tomorrow's dawn will lack: see `VillagePanel`.
func show_village(upkeep: Dictionary, stores: Dictionary, mood: int,
		short: Dictionary) -> void:
	_upkeep.show_village(upkeep, stores, mood, short)
```
<!-- /código -->

<!-- código: scripts/village_panel.gd -->
**`scripts/village_panel.gd`**

```gdscript
class_name VillagePanel
extends PanelContainer

## Beside the clock: what the village eats a day out of the stores
## (`main.gd`'s `_upkeep`), against what the stores hold of it, and whether it
## is content. A click unfolds every store - the one place out of doors that
## says what is put by, because the upkeep is paid out of the stores alone and
## you need to know what is in them without walking into each building. A need
## that tomorrow's dawn will not meet, counting what is still to come home
## today (`main.gd`'s `_tomorrow`), is drawn in the warning colour, and a line
## under them says so: the day before, not the morning after.
##
## Hidden until somebody's upkeep has started: before then the village eats
## nothing, and a panel of noughts would be one more thing to read.

## The order the needs are shown in: the houses' first, then the mouths'.
const ORDER := [&"wood", &"stone", &"fish", &"meat", Bag.HARVEST]
## The mood's words and colours, by `Village` mood.
const MOODS := ["Pueblo contento", "Pueblo descontento", "Pueblo enfadado"]
const TONES := [Color(0.62, 0.86, 0.45), Color(1.00, 0.82, 0.42), Color(1.00, 0.62, 0.50)]
const SHORT := Color(1.00, 0.62, 0.50)
## The pictures at half their size, as in the corner.
const ICON := Vector2(14, 12)
## A load brought home (`brought`): its count lights up this colour, and a
## "+1" with its picture rises up to the panel's foot and fades, `RISE`
## pixels over `RISING` seconds.
const LIT := Color(1.00, 0.86, 0.40)
const RISE := 14.0
const RISING := 1.2

var _mood: Label
var _needs: HBoxContainer
var _warning: Label
var _stores: GridContainer
## What was last shown, so a refresh that changes nothing rebuilds nothing.
var _shown := []


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Clic: lo que hay en los almacenes"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_mood = Label.new()
	box.add_child(_mood)
	_needs = HBoxContainer.new()
	_needs.add_theme_constant_override("separation", 8)
	_needs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_needs)
	_warning = Label.new()
	_warning.text = "Mañana faltará"
	_warning.add_theme_color_override("font_color", SHORT)
	box.add_child(_warning)
	_stores = GridContainer.new()
	_stores.columns = 3
	_stores.add_theme_constant_override("h_separation", 8)
	_stores.visible = false
	_stores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_stores)


## `upkeep` is store -> eaten a day, `stores` store -> what is in it (every
## material, and `Bag.HARVEST` for the field's pots and grain together),
## `mood` a `Village` mood, `short` what tomorrow's dawn will lack.
func show_village(upkeep: Dictionary, stores: Dictionary, mood: int,
		short: Dictionary) -> void:
	var shown := [upkeep, stores, mood, short]
	if shown == _shown:
		return
	_shown = shown.duplicate(true)
	visible = not upkeep.is_empty()
	_mood.text = MOODS[mood]
	_mood.add_theme_color_override("font_color", TONES[mood])
	_warning.visible = not short.is_empty()
	_clear(_needs)
	for takes: StringName in ORDER:
		if not upkeep.has(takes):
			continue
		var have: int = stores.get(takes, 0)
		_needs.add_child(_count(takes, "-%d (%d)" % [upkeep[takes], have],
			SHORT if short.has(takes) else Color.WHITE))
	_clear(_stores)
	for keeps: StringName in stores:
		if stores[keeps] > 0:
			_stores.add_child(_count(keeps, str(stores[keeps]), Color.WHITE))
	if _stores.get_child_count() == 0:
		var none := Label.new()
		none.text = "Almacenes vacíos"
		_stores.add_child(none)


## A villager brought a load of `keeps` home: the panel says so, for each one.
## Called after the stores have been shown with it in.
func brought(keeps: StringName) -> void:
	if not visible:
		return
	for box: Container in [_needs, _stores]:
		for row: Node in box.get_children():
			if row.get_meta(&"keeps", &"") == keeps:
				row.modulate = LIT
				create_tween().tween_property(row, "modulate", Color.WHITE, RISING)
	var plus := _count(keeps, "+1", LIT)
	plus.top_level = true
	add_child(plus)
	plus.reset_size()
	plus.global_position = global_position + Vector2((size.x - plus.size.x) / 2.0, size.y + RISE)
	var tween := create_tween().set_parallel()
	tween.tween_property(plus, "global_position:y", plus.global_position.y - RISE, RISING)
	tween.tween_property(plus, "modulate:a", 0.0, RISING).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(plus.queue_free)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_stores.visible = not _stores.visible
		accept_event()


## A store's picture and a number after it.
func _count(keeps: StringName, text: String, tone: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_meta(&"keeps", keeps)
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = Dish.CROP_ICONS[0] if keeps == Bag.HARVEST else Handover.ICONS[keeps]
	icon.custom_minimum_size = ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", tone)
	row.add_child(label)
	return row


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
```
<!-- /código -->

Las preguntas frecuentes lo cuentan también:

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
		"Cada material cabe hasta 10, y la cosecha, los platos y las obras van en una hilera de 10 huecos. Guarda lo que sobre en los almacenes; Bruk te cose sacos más grandes."],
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

Con Urko en su carpintería, vacía el almacén de madera. Al atardecer él dice
que mañana faltará, y el panel lo pone en rojo. Si no llevas la madera, al
amanecer el pueblo queda descontento y Urko trae menos troncos, más despacio.
Otro día igual y se enfada, con la nube. Lleva madera al almacén: el siguiente
amanecer vuelve a estar contento.
