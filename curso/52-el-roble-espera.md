# 52. El roble espera, y el tejo y la resina al almacén

No hay robles hasta que Urko tiene su carpintería, y los nuevos materiales se guardan en los almacenes.

## El roble espera

El roble comparte hueco en la bolsa con la madera (lección 47), y hasta ahora
crecía desde el primer día, uno de cada tres árboles. Un jugador nuevo podía
talar robles sin saberlo, llenar el hueco con diez de ellos y quedarse sin
sitio para la madera que piden su casa y la de Urko, sin nada que gaste el
roble todavía: atascado. Ahora no hay robles hasta que Urko tiene su
carpintería.

### Un roble es una frondosa hasta entonces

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

### Pruébalo

En una partida nueva, tala árboles por la llanura: solo da madera. Termina la
carpintería de Urko y mira alrededor: algunos árboles se han vuelto robles.

## El tejo y la resina, al almacén

El tejo es madera desde la lección 49 y la resina es parte de la piedra desde
la 53: comparten hueco en la bolsa con ellas. Pero ningún almacén los
guardaba. Con la bolsa llena de tejo no había dónde dejarlo, y la carpintería,
que guarda la madera y el roble, lo dejaba en la bolsa.

### Un montón más en cada almacén

Un almacén guarda lo que dice su fila de `House.KINDS` en `stores`, y desde la
lección 47 cada cosa más allá de la primera tiene su montón en
`Interior.ROOMS`' `piles`. Así que basta con dos filas: el tejo en la
carpintería y la resina en la cantería, cada uno con su dibujo y su sitio.

Los montones son como los del roble y la obsidiana: un trozo de suelo vacío
recortado con margen y repintado por PixelLab con un poco y con mucho (los
comandos están en el apéndice de arte). Ocupan suelo, así que su rectángulo va
también en `blocks`. La resina va a la izquierda, junto al abrevadero: delante
de la puerta habría cerrado el paso.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): its materials - the carpentry every wood, the
## granary its farmer's herbs with the seed - or nothing.
##
## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`); the granary, a hut on stilts with a
## real doorway, has the house's walls and door. `OUTSIDE` is where he comes out
## of every one.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY,
		"stores": []},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"wood", &"oak", &"yew"]},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone", &"obsidian", &"resin"]},
	GRANARY: {"name": "granero", "stages": GRANARY_STAGES,
		"sheet": preload("res://assets/granary.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb"]},
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
		"sheet": preload("res://assets/fishery.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"fish"]},
	SMOKEHOUSE: {"name": "ahumadero", "stages": SMOKEHOUSE_STAGES,
		"sheet": preload("res://assets/smokehouse.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"meat"]},
	CANTINA: {"name": "cantina", "stages": CANTINA_STAGES,
		"sheet": preload("res://assets/cantina.png"), "pictures": 4, "blows": 1,
		"base": 174.0, "walled": 2, "solid_after": WALLS, "walls": WALLED_IN,
		"door": DOOR, "inside": INSIDE, "chimney": CANTINA_CHIMNEY,
		"stores": [Bag.HARVEST]},
	INVENTOR: {"name": "taller", "stages": INVENTOR_STAGES,
		"sheet": preload("res://assets/inventor.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": []},
}
```
<!-- /código -->

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), baskets, a big pot and a
## quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets. The cantina is the hut's picture again, for
## now: the clay pots at the back are its store, and the hearth is where the
## cook cooks, always burning. Ruma's workshop: the workbench with a wheel on
## it, the pile of poles, the logs and a stool, the coils of rope and the
## baskets of pegs; it keeps nothing, and he stands at his bench.
##
## A store's heap is drawn as full as it is: `heap` is that corner of the
## picture at each of `HEAP_LEVELS` - bare, a little, piled up - side by side
## (`pixellab.py stores`), laid over the picture at `heap_at`. The bare and
## the little are PixelLab inpaintings of the corner, because the room was
## painted with its store full (the cantina's with its pots bare).
##
## A store that keeps more than one thing shows each: `heap` is the first of its
## building's `stores`, and `piles` the rest, material -> its picture (`art`, at
## the same three levels) and where it goes (`at`), a patch of bare floor beside
## the heap with the pile inpainted on it - so its bare level is the room
## itself. The pile's patch is furniture too, in `blocks`.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(70, 130, 46, 28),
			Rect2(148, 144, 40, 28)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)},
			&"yew": {"art": preload("res://assets/interior/carpentry_yew.png"),
			"at": Vector2(140, 128)}}},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28), Rect2(54, 188, 32, 28)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)},
			&"resin": {"art": preload("res://assets/interior/stoneyard_resin.png"),
			"at": Vector2(48, 176)}}},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)}}},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/fishery_store.png"), "heap_at": Vector2(8, 92)},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(96, 144), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/smokehouse_store.png"), "heap_at": Vector2(56, 32)},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(176, 104), "hearth": Vector2(128, 145),
		"heap": preload("res://assets/interior/cantina_store.png"), "heap_at": Vector2(128, 28)},
	House.INVENTOR: {"picture": preload("res://assets/interior/inventor.png"),
		"blocks": [Rect2(88, 52, 64, 22), Rect2(20, 60, 52, 38), Rect2(198, 56, 42, 22),
			Rect2(218, 84, 20, 12), Rect2(22, 124, 24, 46), Rect2(218, 118, 22, 40)],
		"store": Rect2(), "master": Vector2(120, 96), "hearth": Vector2.INF},
}
```
<!-- /código -->

Nada más cambia: `_storable` pregunta a `Bag.has_for` por cada cosa de
`stores`, `_store` lo guarda todo de una vez, y `_heap_of` llena cada montón
con lo que hay.

### Pruébalo

Tala un tejo, entra en la carpintería de Urko y pulsa la tecla de acción junto
al montón de leña: el tejo se queda en su propio montón, junto al banco. Haz
lo mismo con resina en la cantería de Tarsa.
