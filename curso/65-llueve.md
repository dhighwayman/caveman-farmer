# 65. Llueve

El juego empieza a tener tiempo, el de llover. Por ahora, sencillo: cada día es
**despejado** o de **lluvia**, y se decide al azar al amanecer, con **una
probabilidad de lluvia del 10 %**. Un día de lluvia el mundo se ve más gris,
las gotas caen sesgadas y dejan un anillo al llegar al suelo, el reloj dice
«Día 4, lluvia», y dentro de casa no llueve. Dura todo el día, hasta el
amanecer siguiente, que vuelve a tirar. Se guarda con la partida.

Llover todavía no cambia nada más; eso vendrá cuando haya más tiempos.

## Una tabla de tiempos

`Weather` es una tabla más, como las de las herramientas o los cultivos: un
tiempo es una fila con su nombre, su probabilidad (`chance`, un peso sobre el
total de todas las filas: noventa y diez es un día de lluvia de cada diez), lo
que oscurece el mundo (`tint`) y cuántas gotas caen a la vez (`drops`). Añadir
la niebla o la nieve será una fila, y su dibujo.

`roll` elige una fila al azar con esos pesos. El cambio no es de golpe: la
fuerza del tiempo (`_strength`) va de 0 a 1 en `TURN` segundos, y con ella
aparecen las gotas y el gris. Una partida cargada, en cambio, empieza ya
lloviendo (`restore`).

Las gotas no son una imagen: se dibujan, como el resto de lo pequeño. El nodo
es hijo de la cámara, así que cubre siempre lo que se ve, y está en el mundo, no
en el HUD: la noche lo oscurece como a todo, y los botones y globos quedan por
encima. Cada gota sabe a qué altura de la pantalla cae, y allí se convierte en
un anillo aplastado que se abre y se desvanece; sin eso parecerían rayas en el
cristal y no lluvia en el suelo.

<!-- código: scripts/weather.gd -->
**`scripts/weather.gd`**

```gdscript
class_name Weather
extends Node2D

## What the sky does today: rolled at every dawn, at random, and kept all day.
##
## A table like every other (`KINDS`): a kind of weather is a row - its name,
## how likely a day of it is, how much it greys the world, how many drops fall -
## so a new kind is one more row. For now there are two.
##
## The drops are drawn, not imported, over whatever part of the world the camera
## sees: it is a child of the camera, in the world, so the day's tint (`Clock`)
## darkens it at night like everything else, and a fire's light leaves it
## alone. Drops fall slanted, each to a height of its own, and land as a little
## ring, which is what makes it read as rain on the ground and not scratches on
## the screen. Indoors there is none (`indoors`).

const CLEAR := 0
const RAIN := 1

## `chance` is a weight: out of all the rows' together, so ninety and ten is a
## rainy day in ten. `tint` multiplies the day's (`Clock`), `drops` is how many
## are falling at once at full strength.
const KINDS := {
	CLEAR: {"name": "Despejado", "chance": 90, "tint": Color.WHITE, "drops": 0},
	RAIN: {"name": "Lluvia", "chance": 10, "tint": Color(0.64, 0.68, 0.80), "drops": 320},
}

## How long a change of weather takes to come in or clear, in seconds.
const TURN := 6.0
## How the drops fall, in pixels a second, and how long each streak is.
const FALL := Vector2(-60.0, 420.0)
const STREAK := 0.04
const DROP := Color(0.78, 0.85, 1.00, 0.7)
## The ring a drop leaves: how wide it gets and how long it lasts.
const SPLASH := Vector2(5.0, 2.0)
const SPLASH_FOR := 0.18

## What the day's tint is multiplied by now: `Clock` reads it.
static var tint := Color.WHITE

var kind := CLEAR
## Whether he is indoors, where it does not rain.
var indoors := false
## How far the weather has come in, 0 to 1: the drops thin out and the grey
## lifts together.
var _strength := 0.0
## Each drop: where it is on the screen, from the middle, the height it lands
## at, and how long its ring has been spreading (negative while falling).
var _drops: Array[Dictionary] = []
## The grey and the drops of the last weather that had any, for it to clear
## from: a clear day has neither.
var _sky := Color.WHITE
var _most := 0


func _ready() -> void:
	z_index = 90
	light_mask = 0


## A new day's weather, at random by `chance`.
func roll() -> void:
	var total := 0
	for row: int in KINDS:
		total += KINDS[row]["chance"]
	var pick := randi() % total
	for row: int in KINDS:
		pick -= KINDS[row]["chance"]
		if pick < 0:
			_become(row)
			return


## Today's weather as it was saved: at full strength at once, not coming in.
func restore(saved: int) -> void:
	_become(saved if KINDS.has(saved) else CLEAR)
	_strength = 1.0 if KINDS[kind]["drops"] > 0 else 0.0


func _become(row: int) -> void:
	kind = row
	if KINDS[row]["drops"] > 0:
		_sky = KINDS[row]["tint"]
		_most = KINDS[row]["drops"]


func _process(delta: float) -> void:
	var wants: int = KINDS[kind]["drops"]
	_strength = move_toward(_strength, 1.0 if wants > 0 else 0.0, delta / TURN)
	tint = Color.WHITE.lerp(_sky, _strength)
	var most := int(_most * _strength) if not indoors else 0
	while _drops.size() < most:
		_drops.append(_new_drop(true))
	if _drops.size() > most:
		_drops.resize(most)
	var half := _half()
	for drop: Dictionary in _drops:
		if drop["ring"] >= 0.0:
			drop["ring"] += delta
			if drop["ring"] > SPLASH_FOR:
				drop.merge(_new_drop(false), true)
			continue
		drop["at"] += FALL * delta
		if drop["at"].y >= drop["lands"]:
			drop["ring"] = 0.0
		elif drop["at"].x < -half.x:
			drop["at"].x += half.x * 2.0
	visible = not _drops.is_empty()
	queue_redraw()


func _draw() -> void:
	for drop: Dictionary in _drops:
		var at: Vector2 = drop["at"]
		if drop["ring"] < 0.0:
			draw_line(at - FALL * STREAK, at, DROP, 1.0)
			continue
		# A ring seen from above at a slant: a circle squashed to `SPLASH`.
		var grown: float = drop["ring"] / SPLASH_FOR
		var tone := DROP
		tone.a *= 1.0 - grown
		draw_set_transform(at, 0.0, Vector2(1.0, SPLASH.y / SPLASH.x))
		draw_arc(Vector2.ZERO, SPLASH.x * grown * 0.5 + 0.5, 0.0, TAU, 8, tone, 1.0)
		draw_set_transform(Vector2.ZERO)


## Half of what the camera sees, in the world's pixels.
func _half() -> Vector2:
	var camera := get_parent() as Camera2D
	var zoom := camera.zoom if camera else Vector2.ONE
	return get_viewport_rect().size / zoom * 0.5


## A drop somewhere above the screen - or anywhere on it, for the first ones, so
## rain does not start as a curtain coming down - and the height it lands at.
func _new_drop(anywhere: bool) -> Dictionary:
	var half := _half()
	var lands := randf_range(-half.y, half.y)
	var top := randf_range(-half.y, lands) if anywhere else -half.y - randf_range(0.0, half.y * 0.3)
	return {"at": Vector2(randf_range(-half.x, half.x * 1.3), top), "lands": lands, "ring": -1.0}
```
<!-- /código -->

## El gris

El reloj ya tiñe el mundo según la hora. El tiempo solo multiplica ese color
por el suyo (`Weather.tint`), así que un día de lluvia es un mediodía más gris y
una noche más oscura, sin tocar nada más. Y como los globos deshacen el tinte
del reloj para verse claros, también deshacen el de la lluvia.

<!-- código: scripts/clock.gd -->
**`scripts/clock.gd`** (cambios)

```gdscript
func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= SECONDS_PER_PHASE:
		_elapsed -= SECONDS_PER_PHASE
		_advance()

	# Slide towards the next moment's colour instead of cutting to it. Two
	# minutes is long enough that a jump would read as a bug, and the slide is
	# what makes dusk feel like dusk falling. A rainy day greys it all
	# (`Weather.tint`).
	var next := (_phase + 1) % PHASES.size()
	color = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],
		_elapsed / SECONDS_PER_PHASE) * Weather.tint
	tint = color
```
<!-- /código -->

## El reloj lo dice

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _day: Label = $Clock/Box/Text/Day
## The day's number and its weather (`show_weather`), written together.
var _day_number := 1
var _sky := ""


func show_day(day: int) -> void:
	_day_number = day
	_write_day()


## The day's weather beside its number: nothing for a clear day.
func show_weather(kind: int) -> void:
	_sky = "" if kind == Weather.CLEAR else Weather.KINDS[kind]["name"].to_lower()
	_write_day()


func _write_day() -> void:
	_day.text = "Día %d" % _day_number + (", %s" % _sky if _sky != "" else "")
```
<!-- /código -->

## En `main.gd`

La tirada va en el mismo bucle de amaneceres que cobra al pueblo: una por cada
día nuevo, también si una carga se saltó alguno.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _village := Village.new()
## Today's weather, rolled at each dawn, falling round the camera.
var _weather := Weather.new()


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


## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in(building: House) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_weather.indoors = true
	_hud.show_minimap(false)
	_inside_of = building
	_room = _rooms[building.kind]
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	_room.fill(_heap_of(building), false)
	_player.position = _room.arrival()
	_player.face(Vector2.UP)
	_frame_camera(_room.view())
	if building == _house:
		_thought.think(&"dentro")
	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
		_show_round(building, who)
	_crossing = false


## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
	_weather.indoors = false
	_hud.show_minimap(true)
	_hud.unspot()
	_village.dismiss()
	_ground.visible = true
	_ground.process_mode = Node.PROCESS_MODE_INHERIT
	_player.position = _inside_of.position + House.OUTSIDE
	_room = null
	_inside_of = null
	_player.face(Vector2.DOWN)
	_limit_camera()
	_player.get_node("Camera2D").reset_smoothing()
	_crossing = false


## A new day only turns the counter: energy comes back from sleeping, and where
## you sleep decides how much, because time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)
	# Every dawn not yet paid - one, unless a load skipped some.
	while _fed_day < day:
		_fed_day += 1
		_feed_village()
		_village.new_day()
		_weather.roll()
	_hud.show_weather(_weather.kind)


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
		"statue": _statue,
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
		"gathered": _village.gathered,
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
	_upset = data.get("upset", false)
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

## Pruébalo

Duerme junto al fuego noche tras noche: más o menos uno de cada diez amaneceres
el reloj dirá «lluvia» y empezará a caer agua. Entra en tu casa: dentro no
llueve. Guarda, sal y vuelve a cargar: sigue lloviendo.
