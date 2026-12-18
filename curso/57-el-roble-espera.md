# 57. El roble espera

El roble comparte hueco en la bolsa con la madera (lección 49), y hasta ahora
crecía desde el primer día, uno de cada tres árboles. Un jugador nuevo podía
talar robles sin saberlo, llenar el hueco con diez de ellos y quedarse sin
sitio para la madera que piden su casa y la de Urko, sin nada que gaste el
roble todavía: atascado. Ahora no hay robles hasta que Urko tiene su
carpintería.

## Un roble es una frondosa hasta entonces

El mundo sigue siendo una función: el árbol de cada celda es el mismo. Lo que
cambia es qué aspecto lleva. `Streamer._look` tira el dado de siempre y, si sale
un aspecto que da roble (`LOOKS`' `gives`) y todavía no crecen robles
(`oaks`, un `Callable` que pregunta a `main.gd`), le pone el primer aspecto de
su clase: la frondosa, o su tocón. Se tala, se ve y da madera como una frondosa.

Cuando la carpintería se termina, `_housed` llama a `Streamer.relook`, que
vuelve a preguntar el aspecto de cada cosa del cuadrado vivo y se lo cambia en
el sitio (`Harvestable.relook`): los robles aparecen donde estaban las
frondosas que los sustituían.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
var wire: Callable
## Whether oak grows yet: not until Urko's carpentry is up. Oak shares the bag
## with wood (`Bag.SHARES`), and a bag full of oak that nothing wants yet left a
## new player with no room for the wood the first buildings ask for. Until
## then an oak is drawn, felled and gathered as the broadleaf it would be.
var oaks: Callable


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop: Harvestable = PropScene.instantiate()
	prop.kind = kind
	prop.look = _look(cell, kind)
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	wire.call(prop, cell)
	entities.add_child(prop)
	props[cell] = prop


## Which of its kind's looks a prop wears: the cell's roll, unless that is an
## oak (`LOOKS`' `gives`) before oaks grow, which is then its kind's first look.
func _look(cell: Vector2i, kind: int) -> int:
	var look := World.roll(cell, 6151)
	var looks: Array = Harvestable.KINDS[kind]["looks"]
	var at := look % looks.size()
	if Harvestable.LOOKS[looks[at]].get("gives", &"") == &"oak" and not oaks.call():
		look -= at
	return look


## Gives every prop in the live square the look it should have now: when oaks
## start growing, the broadleaves standing in for them become them in place.
func relook() -> void:
	for cell: Vector2i in props:
		var prop: Harvestable = props[cell]
		var look := _look(cell, prop.kind)
		if look != prop.look:
			prop.relook(look)
```
<!-- /código -->

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`** (cambios)

```gdscript
func gives() -> StringName:
	...


## Wears another of its kind's looks from now on (`Streamer.relook`).
func relook(value: int) -> void:
	look = value
	_take_shape()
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
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


## Their house is up: they move in, and say what they are about now that they
## have somewhere to be it.
func _housed(who: int) -> void:
	_village.lessons[who] = Folk.HOUSED
	if who == Folk.ELDER:
		_streamer.relook()
	# They come over to say thank you, wherever they were: following him if he
	# walks off meanwhile, for as long as `COME_FOR` lasts.
	# Stood as near as they could get to where he was is near enough; only if
	# he has gone somewhere else since do they set off again.
	var toward := _player_cell() + THANK_FROM
	var person := _village.come_to(who, toward)
	var waited := 0.0
	while waited < COME_FOR:
		await get_tree().create_timer(COME_CHECK).timeout
		waited += COME_CHECK
		if not is_instance_valid(person) or _indoors:
			return
		if not person.settled():
			continue
		if _player_cell() + THANK_FROM == toward:
			break
		toward = _player_cell() + THANK_FROM
		person.go(toward, 0)
	if not is_instance_valid(person) or _indoors:
		return
	person.look_at_cell(_player_cell())
	await _speak(person, &"thanks")
	if not is_instance_valid(person):
		return
	await person.finished_speaking
	_village.send_home(who)
```
<!-- /código -->

## Pruébalo

En una partida nueva, tala árboles por la llanura: solo da madera. Termina la
carpintería de Urko y mira alrededor: algunos árboles se han vuelto robles.
