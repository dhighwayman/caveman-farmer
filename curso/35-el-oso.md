# 35. El oso

Dako, el cazador, ha visto huellas de oso. Cuando él y Ruma tienen ya sus
casas, Dako te lo cuenta: hay un **rastro** en algún sitio lejano del bosque o
de las cumbres, y al final está la **guarida**. Pídele a Ruma una **trampa**,
sigue las huellas, ponla junto a la guarida y vete. Cuando vuelvas a hablar con
Dako después de que caiga, el oso es de los dos: carne para tu bolsa y para su
ahumadero.

Es una misión que pasa una sola vez, así que no es una fila de una tabla: es un
diccionario en `main.gd`, `_bear`, con la etapa en la que va.

## El rastro y la guarida

`Bear` (`scripts/bear.gd`) tiene las cuatro etapas (`HUNTING`, `TRAPPED`,
`CAUGHT`, `DONE`), los números de la caza y `plan`, que elige dónde: una
casilla del bosque o de las cumbres lejos del pueblo, como el hallazgo de un
encargo (`Errand.spot`), y un camino de huellas que se aleja de ella dando
tumbos. Se guarda empezando por el extremo lejano, que es adonde apunta el
mapa.

El propio nodo es el rastro. Las huellas se **dibujan**, como las pisadas de
todos (`Tracks`), pero no se borran: son el camino a casa del oso. Va colgado
del suelo, así que queda debajo de todo y se esconde al entrar en una casa.

<!-- código: scripts/bear.gd -->
**`scripts/bear.gd`**

```gdscript
class_name Bear
extends Node2D

## Dako's bear: a trail of prints somewhere out in the world, and at its end
## the den, where the bear is.
##
## Not a row in a table, because there is one of it and it happens once: Dako,
## settled in his smokehouse once Ruma has his workshop, tells you he has seen
## bear tracks and that Ruma can make a trap. Where is random, like an errand's
## find (`Errand.spot`): a `den` in the woods or the heights, far from the
## village, and a `trail` walking away from it, `TRAIL` cells long, whose far
## end is what the map points you at. Follow the prints to the den, set the trap
## there (`Work.TRAP`, which goes down nowhere else) and come back later.
##
## This node is the trail: paw prints pressed into the ground, drawn - like
## everyone's footprints (`Tracks`) - rather than pictures, and unlike theirs
## they do not fade, because they are the bear's way home. A child of the
## ground, so they lie under everything. The bear itself is a `Critter`
## (`Critter.BEAR`) standing at the den, which lumbers off when you come near
## and is back later.

## How it goes, saved in `main.gd`'s `_bear["stage"]`: asked to look for it,
## the trap set, the bear in it, and handed over to Dako.
const HUNTING := 0
const TRAPPED := 1
const CAUGHT := 2
const DONE := 3

## Where a den can be, how far from the village, and how long its trail is.
const ZONES := [World.BOSQUE, World.CUMBRES]
const FAR := 45
const TRAIL := 18
## How long a set trap takes to catch it - half a day, and not while you watch:
## you must be `AWAY` cells from the den.
const SETTLE := Clock.DAY * 0.5
const AWAY := 14
## How long it keeps away from its den after running off, in game seconds.
const SHY := Clock.DAY * 0.25
## How close to the den the trap has to go down, in cells.
const AT_DEN := 2
## What it gives Dako's smokehouse, and you.
const MEAT := 12
## A mission's id for the hunt: past every errand's.
const MISSION := 200

## A print: a pad and four toes, dark, pressed in along the way it walked.
const INK := Color(0.16, 0.10, 0.05, 0.55)
const PAD := 3.0
const TOE := 1.2
const STANCE := 6.0

var trail: Array = []


## Somewhere for the bear: its den and the trail away from it, far end first.
## Empty if nowhere fits.
static func plan(rng: RandomNumberGenerator) -> Dictionary:
	for attempt in 40:
		var den := _den(rng)
		if den == Errand.NOWHERE:
			return {}
		var cells := [den]
		var way := Vector2.from_angle(rng.randf() * TAU)
		while cells.size() < TRAIL:
			way = way.rotated(rng.randf_range(-0.6, 0.6))
			var next: Vector2i = cells[-1] + Vector2i(roundi(way.x), roundi(way.y))
			if next == cells[-1] or not World.walkable(next) \
					or World.prop_at(next) != Harvestable.GONE or next in cells:
				break
			cells.append(next)
		if cells.size() == TRAIL:
			cells.reverse()
			return {"stage": HUNTING, "den": den, "trail": cells}
	return {}


static func _den(rng: RandomNumberGenerator) -> Vector2i:
	for i in Errand.TRIES:
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() < FAR or not World.zone_at(cell) in ZONES:
			continue
		if World.walkable(cell) and World.prop_at(cell) == Harvestable.GONE \
				and not World.on_road(cell):
			return cell
	return Errand.NOWHERE


func _draw() -> void:
	for i in trail.size() - 1:
		var from := Grid.cell_to_world(trail[i])
		var to := Grid.cell_to_world(trail[i + 1])
		var way := (to - from).normalized()
		# Two prints a cell, left and right of the way it went.
		for step in 2:
			var side := 1.0 if step == 0 else -1.0
			var at := from.lerp(to, 0.25 + 0.5 * step) + way.orthogonal() * STANCE * side
			_paw(at.round(), way)


func _paw(at: Vector2, way: Vector2) -> void:
	draw_circle(at, PAD, INK)
	for toe in 4:
		var spread := (toe - 1.5) * 0.45
		draw_circle(at + (way.rotated(spread) * (PAD + 2.0)).round(), TOE, INK)
```
<!-- /código -->

## El oso y la trampa

El oso es un `Critter` más, `Critter.BEAR`, con su hoja de PixelLab
(`critter_bear.png`: ocho filas quieto y ocho andando, como el conejo). No vive
en ninguna zona (`zones` vacío, `share` 0), así que el `Streamer` nunca lo
pone: lo pone `main.gd` en la guarida mientras dura la caza. Es más grande que
un conejo, así que lleva su propia sombra (`shadow`). Huye de ti como todos, y
no se caza con la lanza: `_prey` solo mira los animales del `Streamer`.

<!-- código: scripts/critter.gd -->
**`scripts/critter.gd`** (cambios)

```gdscript
const SQUIRREL := 1
## The bear lives nowhere the world says: it is put at the end of its trail
## (`Bear`) while Dako's hunt is on, and is never hunted with a spear.
const BEAR := 2
```

**`scripts/critter.gd`** (cambios)

```gdscript
## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second while its feet are off the ground; `climbs` whether it heads for its
## tree. `sheet` is a PixelLab character at 32 pixels, `pixellab.py <export>
## rotations,<move> ...`: eight rows of it standing, one per heading in
## `Player`'s order, then eight rows of the move. `air` is the part of each pass
## of the move it is airborne for, which is the only part it travels in: the
## rabbit's is a `v3` hop drawn whole - it gathers itself, leaps and sits back up
## - so it goes nowhere while crouching or settling; the squirrel's is a gallop,
## off the ground throughout. `meat` is what one gives a hunter, and `shadow`
## the size of its shadow, for one bigger than a rabbit.
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 230.0, "climbs": false, "air": Vector2(0.25, 0.75),
		"lift": 9.0, "meat": 2, "sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true, "air": Vector2(0.0, 1.0),
		"lift": 4.0, "meat": 1, "sheet": preload("res://assets/critter_squirrel.png")},
	BEAR: {"name": "oso", "zones": [], "share": 0, "speed": 70.0, "climbs": false,
		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(22.0, 7.0),
		"sheet": preload("res://assets/critter_bear.png")},
}


## Its shadow, which stays on the ground when it leaves it, and shrinks.
func _draw() -> void:
	var high: float = -_sprite.position.y / KINDS[kind]["lift"] if _sprite else 0.0
	var size: Vector2 = KINDS[kind].get("shadow", SHADOW) * (1.0 - 0.3 * high)
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x, Color(SHADOW_TINT, SHADOW_TINT.a * (1.0 - 0.4 * high)))
	draw_set_transform(Vector2.ZERO)
	if _dust < 0.0:
		return
	# Six specks kicked out sideways and fading, whole pixels.
	for i in 6:
		var way := Vector2.from_angle(PI + i * PI / 5.0) * Vector2(1.0, 0.5)
		var at := (way * (4.0 + 10.0 * _dust)).round()
		draw_rect(Rect2(at, Vector2(2.0, 2.0)), Color(DUST_TINT, 1.0 - _dust))
```
<!-- /código -->

La trampa es una obra más de Ruma, `Work.TRAP`, la quinta fila de `works.png`.
No se interpone en el camino (`solid` falso). Con el oso dentro, dibuja al oso
de pie en el cerco de estacas, tirando de la cuerda de vez en cuando.

<!-- código: scripts/work.gd -->
**`scripts/work.gd`** (cambios)

```gdscript
const BENCH := 2
## Dako's trap, for his bear: made only while the hunt is on, and set down only
## at the bear's den (`Bear.AT_DEN`).
const TRAP := 3
```

**`scripts/work.gd`** (cambios)

```gdscript
const KINDS := {
	FENCE: {"name": "Valla", "costs": {&"wood": 2}, "solid": true, "verb": "", "row": 0},
	SIGN: {"name": "Cartel", "costs": {&"wood": 2, &"stone": 1}, "solid": true,
		"verb": "Leer", "row": 2},
	BENCH: {"name": "Banco", "costs": {&"wood": 4, &"stone": 1}, "solid": true,
		"verb": "Descansar", "row": 3},
	TRAP: {"name": "Trampa", "costs": {&"wood": 4, &"stone": 2, &"herb": 4}, "solid": false,
		"verb": "", "row": 4},
}


var across := true:
	...

## For a trap: whether the bear is in it, drawn standing in the ring of stakes
## and tugging at the noose.
var caught := false:
	set(value):
		caught = value
		if _bear:
			_bear.visible = caught
			set_process(caught)
```

**`scripts/work.gd`** (cambios)

```gdscript
var _sprite: Sprite2D
var _bear: Sprite2D
var _time := 0.0


func _ready() -> void:
	set_process(false)
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET
	_sprite.region_enabled = true
	_sprite.region_rect = _region()
	_sprite.offset = OFFSET
	add_child(_sprite)
	if kind == TRAP:
		_bear = Sprite2D.new()
		_bear.texture = Critter.KINDS[Critter.BEAR]["sheet"]
		_bear.hframes = Critter.FRAMES
		_bear.vframes = Player.HEADINGS * 2
		_bear.frame_coords = Vector2i(0, Player.SOUTH)
		_bear.offset.y = -_bear.texture.get_height() / (Player.HEADINGS * 2.0) * 0.5
		add_child(_bear)
		caught = caught
	if KINDS[kind]["solid"]:
		var body := StaticBody2D.new()
		body.add_child(Grid.box(FOOT))
		add_child(body)


func _process(delta: float) -> void:
	# A tug at the rope every so often, turned a different way each time.
	_time += delta
	var beat := fmod(_time, 1.6)
	_bear.position.x = roundf(sin(beat * 40.0) * 2.0) if beat < 0.3 else 0.0
	if beat < delta:
		_bear.frame_coords = Vector2i(0, [Player.SOUTH, Player.SOUTH_WEST,
			Player.SOUTH_EAST][randi() % 3])
```
<!-- /código -->

El banco de Ruma ya no ofrece siempre todas las obras: `open` recibe cuáles.
La trampa solo aparece mientras hay un oso para ella y no llevas ya una.

<!-- código: scripts/bench.gd -->
**`scripts/bench.gd`** (cambios)

```gdscript
## Opens on `who`'s bench, with what you have (`stock`), the tools you carry
## and the crops you have (`harvest`), which are what the cook's prices are in;
## an inventor offers the `works` asked for, not always all of them.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := Work.KINDS.keys()) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_name.text = row["name"]
	# Their own drawing, standing and facing you: frame 0 of the south row, on
	# a sheet of eight frames by eight headings.
	var sheet := Folk.sheet_of(who)
	var cell := sheet.get_size() / float(Player.HEADINGS)
	var face := AtlasTexture.new()
	face.atlas = sheet
	face.region = Rect2(Vector2(0.0, Player.SOUTH * cell.y), cell)
	_portrait.texture = face
	for kind: int in _rows:
		_rows[kind][0].queue_free()
	_rows.clear()
	_cooks = row.has("cooks")
	var kinds: Array = Dish.KINDS.keys() if _cooks else [row["teaches"]]
	if row.has("invents"):
		kinds += works.map(func(work: int) -> int: return Work.ROW + work)
	for kind: int in kinds:
		_rows[kind] = _build_row(kind)
	show_state(stock, tools, harvest)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	for kind: int in _rows:
		if not _rows[kind][2].disabled:
			_rows[kind][2].grab_focus()
			return
	_close.grab_focus()
```
<!-- /código -->

## La caza, en `main.gd`

Todo pasa en el sitio de siempre:

- **Dako te lo cuenta** (`_talk`, `_bear_due`, `_ask_bear`): con él y Ruma en
  sus casas, hablar con él fuera prepara la caza y la marca como misión
  seguida. `_show_bear` pone las huellas.
- **El oso en su guarida** (`_tend_bear`, desde `_process`): aparece si no
  estás tan cerca como para verlo llegar, y si huye de ti tarda un rato en
  volver (`_bear_shy`, que no se guarda).
- **La trampa** solo se puede poner cerca de la guarida (`_at_den`, en
  `_intent`), y el hacha no la desmonta. Al ponerla (`_trap_set`) la guarida
  pasa a ser la casilla de la trampa, y el oso se va.
- **Cae** (`_spring_trap`) en un cambio de momento del día, si ha pasado medio
  día y estás lejos: no cae mientras miras.
- **Avisa a Dako** (`_bear_home`): la carne va a tu bolsa, hasta donde quepa,
  y el resto al almacén del ahumadero. La trampa y el rastro desaparecen.
- **La misión** (`_bear_mission`) dice qué toca y adónde ir: Ruma, el rastro,
  la guarida o Dako.
- `_bear` se guarda con la partida; una partida anterior no lo tiene y empieza
  sin oso.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _placed := {}  # Vector2i -> Work
## Dako's bear hunt (`Bear`): `stage`, `den`, `trail`, and `set`, the clock time
## the trap went down. Empty until he asks; saved. The prints, and the bear at
## its den while it is free, and the clock time it keeps away until after it
## has run off (not saved: a load finds it home).
var _bear := {}
var _trail: Bear = null
var _beast: Critter = null
var _bear_shy := 0.0


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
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
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says))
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
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_eaten.connect(_eat)
	_craft.work_picked.connect(_take_up)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_slots.chosen.connect(_save)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


func _process(_delta: float) -> void:
	if _crossing:
		return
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
	if _errands.has(who) and _errands[who]["found"]:
		_deliver(who, person)
		return
	# Dako and his bear: the one in the trap first, then the hunt itself.
	if who == Folk.HUNTER and person != _village.host:
		if _bear.get("stage", -1) == Bear.CAUGHT:
			_bear_home(person)
			return
		if _bear_due() and _ask_bear(person):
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
		person.say([["Aún falta para mi %s. Acércate al sitio y verás qué." % site.row()["name"],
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
		person.say([Folk.telling(who)])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(who))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)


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
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var errand := _find_at_hand()
	if errand >= 0:
		return [Errand.KINDS[_errands[errand]["find"]]["verb"], _pick_find.bind(errand)]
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
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead) \
			and (_bag.placing != Work.TRAP or _at_den(ahead)):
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
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


## Sets the work in your hands down on `cell`: the same crouch as a seed or a
## fire, and it is out of the bag.
func _set_down(cell: Vector2i) -> void:
	var kind := _bag.placing
	_player.face(Grid.cell_to_world(cell) - _player.position)
	if not _player.act(Player.PLANT):
		return
	await _player.action_hit
	if not _bag.works.has(kind) or not _open_ground(cell):
		return
	_bag.set_down(kind)
	_place_work(kind, cell)
	if kind == Work.TRAP:
		_trap_set(cell)
	_sound.play(&"craftear")
	_show_tools()
	_refresh_craft()


## What he is in the middle of, for the inventory: every building staked out
## and not finished, yours first - what it is, the stage it is on, and what that
## stage still wants against what you have of it, bag and stores. `id` is the
## building's kind, and `tracked` whether it is the one on the HUD.
func _missions() -> Array:
	var out := []
	var stock := _bag.stock()
	var open := _all.filter(func(building: House) -> bool: return not building.finished())
	var ids: Array = open.map(func(building: House) -> int: return building.kind) \
		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who) \
		+ ([Bear.MISSION] if _hunting() else [])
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
	var people := _village.whereabouts() if not _errands.is_empty() else {}
	for who: int in _errands:
		var errand: Dictionary = _errands[who]
		var kind: int = errand["find"]
		var row: Dictionary = Errand.KINDS[kind]
		var name: String = Folk.KINDS[who]["name"]
		var found: bool = errand["found"]
		var person: Villager = _village.folk.get(who)
		var at := Grid.cell_to_world(errand["cell"])
		if found:
			at = person.position if person \
				else Grid.cell_to_world(people.get(who, Folk.KINDS[who]["home"]))
		out.append({"id": Errand.MISSION + who, "title": "Encargo de %s" % name,
			"step": "Llévaselo a %s" % name if found else "Busca %s en %s" % [row["name"],
				World.ZONES[World.zone_at(errand["cell"])]["name"]],
			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": 1 if found else 0, "want": 1}],
			"tracked": Errand.MISSION + who == follow, "at": at})
	if _hunting():
		out.append(_bear_mission(follow == Bear.MISSION))
	return out


## Opens `who`'s bench: what they make, and nothing of yours but what it costs.
## A tool is made with the one who knows how - the axe at Urko's bench, the rod
## with Ameka - so there is no making anything from the inventory.
func _open_bench(who: int) -> void:
	_maker = who
	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works())


func _on_gathered(resource: StringName, amount: int) -> void:
	...


# --------------------------------------------------------------------------
# Dako's bear
# --------------------------------------------------------------------------

## Whether Dako has a bear to tell you about: he and Ruma both settled - the
## trap is Ruma's to make - and he has not told you yet.
func _bear_due() -> bool:
	return _bear.is_empty() and _village.state(Folk.HUNTER) >= Folk.HOUSED \
		and _village.state(Folk.FIREKEEPER) >= Folk.HOUSED


## Whether the hunt is on and not over: what makes it a mission.
func _hunting() -> bool:
	return _bear.get("stage", Bear.DONE) < Bear.DONE


## Dako tells you about the bear and where its tracks are: the den and the
## trail are picked there and then, and the map points at the trail's far end.
func _ask_bear(person: Villager) -> bool:
	var plan := Bear.plan(_rng)
	if plan.is_empty():
		return false
	_bear = plan
	_show_bear()
	_tracking = Bear.MISSION
	_refresh_craft()
	var zone: String = World.ZONES[World.zone_at(_bear["trail"][0])]["name"]
	person.say([[KeyPad.keyed("He visto huellas de oso en %s. Pídele a Ruma una trampa, síguelas hasta su guarida y ponla allí. Te lo marco en el mapa {map}." % zone),
		Work.icon(Work.TRAP), &"arrow", preload("res://assets/ui/icon_map.png")]])
	return true


## The prints, the trap and the bear, as `_bear` has them: on a new hunt and on
## loading. Whatever was shown before goes first.
func _show_bear() -> void:
	if _trail:
		_trail.queue_free()
		_trail = null
	if _beast:
		_beast.queue_free()
		_beast = null
	if not _hunting():
		return
	_trail = Bear.new()
	_trail.trail = _bear["trail"]
	_tracks.add_sibling(_trail)
	var trap: Work = _placed.get(_bear["den"])
	if trap and trap.kind == Work.TRAP:
		trap.caught = _bear["stage"] == Bear.CAUGHT


## Whether a cell is near enough the den for the trap to go down there.
func _at_den(cell: Vector2i) -> bool:
	if _bear.get("stage", -1) != Bear.HUNTING:
		return false
	var off: Vector2i = (cell - _bear["den"]).abs()
	return maxi(off.x, off.y) <= Bear.AT_DEN


## The bear at its den while it is free: there when you are not too close to
## see it arrive, and not for a while after it has run off from you.
func _tend_bear() -> void:
	if _bear.get("stage", -1) != Bear.HUNTING or _beast or _clock.now() < _bear_shy:
		return
	var den: Vector2i = _bear["den"]
	if Vector2(_player_cell() - den).length() < Critter.SCARE / Grid.TILE_SIZE.x * 1.5:
		return
	_beast = Critter.new()
	_beast.kind = Critter.BEAR
	_beast.home = den
	_beast.watch = _player
	_beast.position = Grid.cell_to_world(den)
	_beast.fled.connect(func() -> void:
		_beast = null
		_bear_shy = _clock.now() + Bear.SHY)
	_entities.add_child(_beast)
	_stand_in_front()


## The trap is down at the den: the bear is off, and it is a waiting game. The
## den is where the trap is from now on, which is where the bear is caught.
func _trap_set(cell: Vector2i) -> void:
	_bear["stage"] = Bear.TRAPPED
	_bear["set"] = _clock.now()
	_bear["den"] = cell
	if _beast:
		_beast.queue_free()
		_beast = null
	_refresh_craft()
	_says.say([["Ya está puesta. Volveré más tarde, sin que me vea.", Work.icon(Work.TRAP)]])


## On every moment of the day: a trap set long enough ago, with nobody near
## it, has the bear in it.
func _spring_trap() -> void:
	if _bear.get("stage", -1) != Bear.TRAPPED or _clock.now() - _bear["set"] < Bear.SETTLE:
		return
	if Vector2(_player_cell() - _bear["den"]).length() < Bear.AWAY and not _indoors:
		return
	_bear["stage"] = Bear.CAUGHT
	_show_bear()
	_refresh_craft()


## Dako hears the bear is caught: the meat goes into your bag, as much as fits,
## and the rest onto his smokehouse's racks; the trap and the prints are gone.
func _bear_home(person: Villager) -> void:
	_bear["stage"] = Bear.DONE
	var trap: Work = _placed.get(_bear["den"])
	if trap:
		_placed.erase(_bear["den"])
		trap.queue_free()
	_show_bear()
	var room: int = Bag.CARRY - _bag.carried.get(&"meat", 0)
	_bag.add(&"meat", Bear.MEAT)
	if Bear.MEAT > room:
		_bag.stored[&"meat"] = _bag.stored.get(&"meat", 0) + Bear.MEAT - room
	_show_stock(&"meat")
	_refresh_craft()
	Handover.throw(_entities, Handover.ICONS[&"meat"], person.position, _player.position)
	person.say([["¡Un oso! Ya he ido a por él. Toma tu parte de la carne: lo que no te quepa está en mi ahumadero.",
		Bear.MEAT, &"meat"]])


## The hunt, as a mission: what to do next and where.
func _bear_mission(tracked: bool) -> Dictionary:
	var stage: int = _bear["stage"]
	var people := _village.whereabouts()
	var where := func(who: int) -> Vector2:
		var person: Villager = _village.folk.get(who)
		return person.position if person \
			else Grid.cell_to_world(people.get(who, Folk.KINDS[who]["home"]))
	var trap := _bag.works.has(Work.TRAP)
	var step := "Pídele una trampa a Ruma"
	var at: Vector2 = where.call(Folk.FIREKEEPER)
	if stage == Bear.HUNTING and trap:
		step = "Sigue el rastro hasta su guarida y pon la trampa"
		at = Grid.cell_to_world(_bear["trail"][0])
	elif stage == Bear.TRAPPED:
		step = "Aléjate y vuelve más tarde"
		at = Grid.cell_to_world(_bear["den"])
	elif stage == Bear.CAUGHT:
		step = "Avisa a Dako"
		at = where.call(Folk.HUNTER)
	return {"id": Bear.MISSION, "title": "El oso de Dako", "step": step,
		"needs": [{"icon": Work.icon(Work.TRAP), "name": "trampa",
			"have": 1 if trap or stage > Bear.HUNTING else 0, "want": 1}],
		"tracked": tracked, "at": at}


## What Ruma's bench offers: every work, and the trap only while there is a
## bear to set it for and you have none.
func _offered_works() -> Array:
	return Work.KINDS.keys().filter(func(kind: int) -> bool:
		return kind != Work.TRAP or (_bear.get("stage", -1) == Bear.HUNTING
			and not _bag.works.has(Work.TRAP)))
```

**`scripts/main.gd`** (cambios)

```gdscript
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
		"errands": _errands, "errand_done": _errand_done,
		"bear": _bear,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = _placed[cell].kind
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
	for cell: Vector2i in placed:
		_place_work(placed[cell], cell)
	# Games saved before Dako's bear have never heard of it.
	_bear = data.get("bear", {})
	_show_bear()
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
		if not _errands[who]["found"]:
			_place_find(who)

	for resource in _bag.carried:
		_show_stock(resource)
	_show_stores()
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y juega hasta tener a Dako y a Ruma en sus casas. Habla con Dako
fuera: te cuenta lo del oso y el mapa (**M**) marca el principio del rastro.
Haz la trampa en el banco de Ruma, ve hasta las huellas y síguelas. Al final
hay un oso, que se va si te acercas. Pon la trampa junto a la guarida con
**E**, aléjate y duerme o deja pasar el día. Cuando vuelvas el oso estará en la
trampa. Ve a contárselo a Dako.

## Fin

Eso es todo. Has construido, desde un proyecto vacío, un mundo de 280×280 casillas
que no se guarda en ningún sitio porque se calcula, un cavernícola que anda, tala,
pica, pesca, siembra, caza, come, explora y duerme junto al fuego, un pueblo de maestros que
llegan de uno en uno, un cocinero, un oso al que seguirle el rastro, y la casa, los talleres y los almacenes que les
levantas.

Si vas a seguir por tu cuenta, el patrón que más te va a servir es el que se ha
repetido en casi todas las lecciones, y esta última lo ha vuelto a usar: las
variantes son filas de una tabla, no ramas del código. Un cultivo, un maestro, un
plato, una zona o una herramienta nueva deberían ser una fila más. Y `main.gd` sigue
siendo el único sitio que gasta, cobra y apunta lo que has cambiado; todo lo demás
avisa hacia arriba con señales.

Para exportar el juego, recuerda añadir `data/*.txt` al filtro de inclusión de la
exportación: las rutinas y los lugares no son recursos y Godot no los incluye solo.
