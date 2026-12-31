# 64. La gente en el minimapa

El mapa de la esquina enseñaba dónde estás tú, los edificios, los fuegos y la
misión, pero no a la gente. Ahora cada aldeano despierto es **un punto ocre**,
más pequeño que el tuyo, que se mueve con él; y si tiene algo para ti, lleva
encima la misma **admiración** que en el mundo y en el mapa grande. Bajo la
niebla no sale nadie, como en el mapa grande: el minimapa no puede delatar
dónde vive alguien que aún no has visto.

## Dónde está cada uno

`Village.whereabouts` ya decía dónde está cada uno para el mapa grande, pero en
casillas: suficiente para un mapa que se abre y se mira quieto, no para uno que
se dibuja cada fotograma y en el que un aldeano saltaría de casilla en casilla.
`about_now` da la posición en el mundo, al píxel, de quien está cerca, y el
sitio de su rutina para los demás; y deja fuera a quien duerme, porque está en
su casa y no en la calle.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
func whereabouts() -> Dictionary:
	...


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
```
<!-- /código -->

## El minimapa

Como todo lo que dibuja, el minimapa pide a la gente mientras dibuja, con un
`Callable`; y otro para saber quién tiene algo para ti, que es el mismo
`_beckoning` que pone la admiración sobre las cabezas. La niebla la guarda en
bloques además de en dibujo, para preguntar si un sitio se ha visto. La gente
se dibuja antes que tú, para que nunca te pierdas entre ellos:

<!-- código: scripts/minimap.gd -->
**`scripts/minimap.gd`**

```gdscript
class_name Minimap
extends Control

## The corner of the screen with the map round him in it: where you are among
## the buildings you are putting up, and which way the mission is.
##
## It is the map screen's picture (`Chart.MAP`), at a whole multiple of its
## own size so no pixel is resampled, centred on him and kept inside the world.
## What is on it it asks for as it draws, through Callables `main.gd` hands the
## HUD - where he is, the buildings as they stand, the mission being followed -
## the same way the villagers ask whether they can stand somewhere, so there is
## nothing here to keep in step. The fog is the one thing handed over, when it
## changes: building it is the dear part.
##
## The villagers are on it too, as dots of their own colour, with the mark of
## one who has something for you over them, as on the map screen; nobody under
## the mist, which would give away where people live.

## Map pixels a cell: `Chart.MAP` is 1.5, so this is it doubled.
const SCALE := 3.0
## The window, in screen pixels.
const SIDE := Vector2(150.0, 100.0)

## You: a dot, light, ringed dark, so it reads on grass and on sand alike.
const YOU := 2.5
const YOU_TONE := Color(0.98, 0.95, 0.86)
## Them: smaller, ochre, ringed the same, so they are people and not you.
const FOLK := 1.5
const FOLK_TONE := Color(0.90, 0.58, 0.24)

var you := Callable()
var buildings := Callable()
var fires := Callable()
var mission := Callable()
## Who -> where in the world (`Village.about_now`), and who of them beckons.
var people := Callable()
var beckoning := Callable()
var _fog: ImageTexture = null
var _blocks := PackedByteArray()
var _time := 0.0


func _ready() -> void:
	custom_minimum_size = SIDE
	clip_contents = true


## The blocks seen so far, as the map screen's mist, smoothed up to the
## picture's size.
func seen(blocks: PackedByteArray) -> void:
	_fog = Chart._mist(blocks, Chart.MAP.get_size()) if not blocks.is_empty() else null
	_blocks = blocks


func _process(delta: float) -> void:
	_time += delta
	if visible and you.is_valid():
		queue_redraw()


func _draw() -> void:
	if not you.is_valid():
		return
	var native := float(Chart.ZOOM) / Chart.STEP
	var times := SCALE / native
	var here: Vector2 = Chart.to_map(you.call(), SCALE)
	var most := Vector2(World.SIZE) * SCALE - SIDE
	var corner := ((here - SIDE * 0.5).clamp(Vector2.ZERO, most) / times).round() * times
	var window := Rect2(Vector2.ZERO, SIDE)
	var region := Rect2(corner / times, SIDE / times)
	draw_texture_rect_region(Chart.MAP, window, region)
	if _fog:
		draw_texture_rect_region(_fog, window, region)
	var origin := -corner
	for shot: Dictionary in buildings.call():
		Chart.draw_building(self, shot, origin, SCALE, window)
	for cell: Vector2i in fires.call():
		Chart.draw_building(self, Chart.fire_shot(cell), origin, SCALE, window, Chart.FIRE_LEAST)
	var goal: Dictionary = mission.call()
	if goal.has("at"):
		Chart.draw_goal(self, origin + Chart.to_map(goal["at"], SCALE), window, _time)
	_draw_people(origin, window)
	var dot := (origin + here).round()
	draw_circle(dot, YOU + 1.0, Chart.OUTLINE)
	draw_circle(dot, YOU, YOU_TONE)


## Everybody about, under him so he is never lost among them.
func _draw_people(origin: Vector2, window: Rect2) -> void:
	if not people.is_valid():
		return
	var marked: Array = beckoning.call() if beckoning.is_valid() else []
	var everyone: Dictionary = people.call()
	for who: int in everyone:
		var at: Vector2 = everyone[who]
		if not _seen(Grid.world_to_cell(at)):
			continue
		var dot := (origin + Chart.to_map(at, SCALE)).round()
		if not window.has_point(dot):
			continue
		draw_circle(dot, FOLK + 1.0, Chart.OUTLINE)
		draw_circle(dot, FOLK, FOLK_TONE)
		if who in marked:
			var mark := Villager.BECKON.get_size()
			draw_texture(Villager.BECKON, (dot - Vector2(mark.x * 0.5, mark.y + FOLK + 2.0)).round())


## Whether a cell's block has been seen, as the map screen asks it.
func _seen(cell: Vector2i) -> bool:
	if _blocks.is_empty():
		return true
	var block := cell / Chart.FOG
	var index := block.y * Chart.blocks().x + block.x
	return index >= 0 and index < _blocks.size() and _blocks[index] != 0
```
<!-- /código -->

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
func watch_map(you: Callable, buildings: Callable, fires: Callable,
	...


## And the villagers on it: see `Minimap`.
func watch_people(people: Callable, beckoning: Callable) -> void:
	_minimap.people = people
	_minimap.beckoning = beckoning
```
<!-- /código -->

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
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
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
```
<!-- /código -->

## Pruébalo

Quédate en el pueblo de día: los puntos ocres van y vienen por el minimapa al
ritmo de los aldeanos. Al anochecer se meten en casa y desaparecen. Aléjate
hasta que alguien con un encargo quede en el borde: su admiración se ve en el
minimapa antes que él en la pantalla.
