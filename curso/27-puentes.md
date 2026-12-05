# 27. Puentes

El río es el único muro de verdad del mapa: separa la llanada en la que empiezas
del bosque y la cantera, y hasta ahora sólo los dos vados (`World.FORDS`) dejaban
cruzarlo. En esta lección aprendes a tender un puente propio. Plantado en la orilla
con el agua delante, la tecla de acción (E) pone tablones casilla a casilla hasta la
otra orilla. Se paga por casilla, así que el río estrecho cerca del nacimiento
sale barato y la desembocadura no, y elegir *dónde* cruzar pasa a ser una decisión.

## El puente

Un puente es un tramo, y un tramo mide lo que haga falta: no hay un dibujo que mida
catorce casillas y también cuatro. Así que se construye como se construye un puente
de verdad, una pieza de tablero por casilla, una detrás de otra. Las piezas son de
PixelLab (`assets/bridge.png`), dibujadas para que las barandillas continúen de una
a la siguiente, y hay dos, con el poste en sitios distintos, para que un tramo largo
no repita siempre el mismo dibujo. Cuál va en cada casilla lo decide `World.roll`,
el azar fijo por casilla.

Las piezas están dibujadas de este a oeste. Un puente de norte a sur las gira un
cuarto de vuelta con `draw_set_transform`: girar pixel art noventa grados es exacto
y no hace falta otro dibujo.

`span` es la pregunta de si se puede: desde la orilla, avanza en una dirección
mientras haya agua y devuelve las casillas a cubrir si al final hay tierra. Si no
hay agua, si llega a algo que no es ni agua ni tierra o si pasa de `MAX_SPAN`
casillas, devuelve una lista vacía. Ese tope es lo que mantiene los vados útiles:
donde el río es demasiado ancho, hay que ir hasta un vado. Es estática porque hay
que poder preguntarla antes de que exista el puente. `price` devuelve lo que cuesta
con la misma forma que una etapa de edificio (`name`, `costs`, `energy`), que
`main.gd` ya sabe cobrar.

Crea `scripts/bridge.gd`:

<!-- código: scripts/bridge.gd -->
**`scripts/bridge.gd`**

```gdscript
class_name Bridge
extends Node2D

## Planks laid across the water, from the bank you are standing on to whatever is
## on the other side.
##
## The river is the map's one real wall: it separates the plain you start in from
## the forest and the quarry, and the two fords are the doors in it. A bridge is
## how you make a door of your own - so it is priced by the cell, which means the
## narrows near the spring are cheap and the mouth is not, and *where* to cross
## becomes a decision rather than a keypress.
##
## A bridge is a span, and a span is however long it needs to be: there is no
## sprite that is fourteen cells wide and also four. So it is built the way a
## bridge is - one piece of deck per cell, laid end to end. The pieces are
## PixelLab's, drawn to join seamlessly with their handrails running on from one
## to the next, and there are two of them, with the post at a different place, so
## a long span is not one plank pattern repeated.

## What one cell of deck takes out of your bag and out of you.
const WOOD_PER_CELL := 3
const ENERGY_PER_CELL := 2

## The widest water it can reach over. Beyond this the river is too wide to
## bridge and you walk to a ford, which is what keeps the fords worth knowing.
const MAX_SPAN := 14

## The two pieces, side by side, drawn running east to west. A span that runs
## north to south lays them turned a quarter: a quarter turn of pixel art is
## exact, so it needs no second drawing.
const DECK := preload("res://assets/bridge.png")
const PIECES := 2

## The cells it covers, in order from the bank you built it from. Set it before
## adding the node to the tree.
var cells: Array = []
## Which way it runs. One of the four, never a diagonal.
var step := Vector2i.RIGHT


## The water a bridge from `bank` in direction `step` would have to cover, or an
## empty array if there is nothing there to bridge or the far side is too far.
##
## Static, because this has to be answerable before there is a bridge to ask - the
## same reason `House.footprint` is.
static func span(bank: Vector2i, step: Vector2i) -> Array:
	var cells := []
	var at := bank + step
	while cells.size() <= MAX_SPAN:
		if World.walkable(at):
			# Land on the far side. A bridge to nowhere is not a bridge.
			return cells
		if not World.watery(at):
			return []
		cells.append(at)
		at += step
	return []


## What that span costs, in the shape `main.gd` already knows how to charge for.
static func price(cells: Array) -> Dictionary:
	return {
		"name": "Puente",
		"costs": {&"wood": cells.size() * WOOD_PER_CELL},
		"energy": cells.size() * ENERGY_PER_CELL,
	}


func _draw() -> void:
	var size := Grid.TILE_SIZE
	var turn := 0.0 if step.y == 0 else PI * 0.5
	for i in cells.size():
		var cell: Vector2i = cells[i]
		var piece := World.roll(cell, 3571) % PIECES
		draw_set_transform(Grid.cell_to_world(cell), turn)
		draw_texture_rect_region(DECK, Rect2(-size * 0.5, size),
			Rect2(Vector2(piece * size.x, 0.0), size))
	draw_set_transform(Vector2.ZERO)
```
<!-- /código -->

## Pisar sobre el agua

Para el mundo, una casilla con tablones sigue siendo agua. El puente no cambia
`World`, porque `World` no guarda nada. Lo que cambia es lo que `main.gd` añade
encima: `_decks` son las casillas con tablones y `_bridges` los puentes, para que
la partida guardada pueda volver a dibujarlos. Los bloques de cambios, como
siempre, sustituyen entera cada función que traen.

Esas casillas entran en todas las preguntas que hasta ahora hacía sólo el agua:

- `_walkable` las da por pisables antes de preguntar al mundo.
- El `Streamer` recibe `decked` y no levanta muro en ellas ni pone burbujas: no se
  pesca a través de los tablones.
- Por lo mismo, `_mark_reach` y `_shoal_by` saltan los bancos que han quedado
  debajo de un puente.
- `_footprint` no deja huellas en la madera.

<!-- código: scripts/main.gd _bridges _decks _ready _walkable _footprint _mark_reach _shoal_by -->
**`scripts/main.gd`** (cambios)

```gdscript
var _fished := {}
## Every bridge laid, for a saved game to carry. `_decks` says where the planks
## are; this says how they were laid, which is what drawing them again needs.
var _bridges: Array[Bridge] = []
```

**`scripts/main.gd`** (cambios)

```gdscript
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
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
	# What he says out loud the first time.
	_thought.use_voice(_says)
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
		return _crops.has(cell) or _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _covered(cell))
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
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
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
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_wake()


## With the rod in your hands, rings every shoal a cast from here would reach -
## the same `SHOAL_REACH` square `_cast` searches, so a ring is a promise the key
## keeps. Asked again only when the cell or what you hold changes: it is two dozen
## questions to the world, and the answer does not move while you stand still.
func _mark_reach(cell: Vector2i) -> void:
	var rod: bool = _bag.held == Toolkit.ROD and _bag.tools.get(Toolkit.ROD, 0) > 0
	var key := [cell, rod]
	if key == _reach_key:
		return
	_reach_key = key
	var spots := []
	if rod:
		for step: Vector2i in _around(SHOAL_REACH):
			if not _decks.has(cell + step) and World.has_shoal(cell + step, _fished):
				spots.append(Grid.cell_to_world(cell + step))
	_shoals.show_reach(spots)


## A footprint where someone has just put a foot down, unless it is on planks.
func _footprint(walker: Node2D) -> void:
	var cell := Grid.world_to_cell(walker.position)
	if not _decks.has(cell):
		_tracks.press(walker, World.print_of(cell))


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	if _decks.has(cell):
		return true
	if not World.walkable(cell):
		return false
	# Whatever replaced the prop cleared the way: a crop grows in open ground and
	# a floor is a floor. These are the same
	# exclusions the `Streamer`'s `taken` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell):
		return true
	# A fire is in the way, for the people who walk cell by cell as much as for
	# him; a routine that says "the hearth" means beside it.
	if _fires.has(cell):
		return false
	if _covered(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_streamer.props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	return not Harvestable.blocks(_prop_kind(cell))


func _shoal_by(cell: Vector2i) -> Vector2i:
	# The nearest, so the line goes to the bubbles right in front of you rather
	# than to whichever the scan happened to reach first.
	var best := NO_SHOAL
	var near := 1 << 30
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step, _fished) \
				and step.length_squared() < near:
			best = cell + step
			near = step.length_squared()
	return best
```
<!-- /código -->

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
var untouched: Callable
## Whether a bridge's planks are over a cell.
var decked: Callable


## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop,
## animal and shoal.
func stream(live: Rect2i) -> void:
	for cell: Vector2i in props.keys():
		if not live.has_point(cell):
			props[cell].queue_free()
			props.erase(cell)
	for home: Vector2i in critters.keys():
		if not live.has_point(home):
			critters[home].queue_free()
			critters.erase(home)
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
	trunks.clear()

	var spots := []
	var homes := []
	var now := clock.now()
	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			var cell := Vector2i(x, y)
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var inside := x < live.end.x
			var solid: bool = inside and not decked.call(cell) and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)
			if not inside:
				continue
			if not props.has(cell) and not taken.call(cell):
				var kind: int = kind_at.call(cell)
				if kind != Harvestable.GONE:
					_add_prop(cell, kind)
			if not critters.has(cell):
				var animal := World.critter_at(cell)
				if animal != Critter.NONE \
						and now - fled.get(cell, -Critter.HIDES) >= Critter.HIDES \
						and untouched.call(cell):
					homes.append([cell, animal])
			if not decked.call(cell) and World.has_shoal(cell, moved.call()):
				spots.append(Grid.cell_to_world(cell))

	# Animals after props, because a squirrel's tree may be further down the
	# square than its home.
	for home: Array in homes:
		_add_critter(home[0], home[1])
	for cell: Vector2i in props:
		_add_trunk(cell)
	# Fires too, lit or cold: a ring of stones is something you walk round.
	for fire: Campfire in fires.call():
		if live.has_point(fire.cell):
			add_fire_wall(fire)
	shoals.show_spots(spots)
	entities.move_child(player, -1)


## The bubbles again, for the square: a shoal fished out has moved.
func reshoal(live: Rect2i) -> void:
	var spots := []
	var fished: Dictionary = moved.call()
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if World.watery(cell) and not decked.call(cell) and World.has_shoal(cell, fished):
				spots.append(Grid.cell_to_world(cell))
	shoals.show_spots(spots)
```
<!-- /código -->

## Tender un puente con E

Tender un puente no tiene tecla propia: es otra vez `gather` (E), como construir,
pescar o sembrar. En `_intent` va en el último sitio posible, con la palabra
«Puente»: cuando no hay nada que trabajar bajo los pies, no hay un fuego
encendido al lado (que sería dormir), no llevas la hoguera, no pescas, no hay
surco y no llevas la azada. Es lo que queda cuando la tecla no significa ninguna
otra cosa, y en una orilla de cara al agua casi nunca significa otra cosa. Una
obra a medio levantar a tu lado gana antes (`_build`), como gana a todo lo demás.

`_bridge_from` prueba los cuatro lados y devuelve el primero que tiene agua con
tierra detrás, como `[tramo, paso]`; en una orilla sólo uno lo tiene. Si no hay
ninguno, `_intent` no ofrece puente: la tecla, lejos del agua y con las manos
vacías, sigue sin significar nada. `_lay_bridge` lo vuelve a preguntar al
pulsar. Si no puedes pagarlo, la respuesta es el
rechazo. Si puedes, `_place_bridge` lo pone como hijo de `Ground`, por encima
del suelo y por debajo de las entidades, que es justo donde va un tablero: lo
pisas y nunca te tapa. Después hay que volver a pasar el `Streamer`
(`_stream`), porque los muros del río se levantaron cuando esas casillas aún eran
agua.

`_pay_for` cobra materiales y energía comprobando las dos cosas antes de gastar
ninguna. Si cobrara una y fallara la otra, pagarías dos veces lo mismo.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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


## The shoal at `from` is gone, and comes up somewhere along the water a few
## cells off, where no shoal is near enough to make two to choose between - or
## nowhere, if the water is too small for that.
func _move_shoal(from: Vector2i) -> void:
	var now := _clock.now()
	_fished[from] = [false, now]
	var far := FISH_MOVE.y + World.SHOAL_APART
	var shoals := []
	for step: Vector2i in _around(far):
		if World.has_shoal(from + step, _fished):
			shoals.append(from + step)
	var options := []
	for step: Vector2i in _around(FISH_MOVE.y):
		var cell := from + step
		if maxi(absi(step.x), absi(step.y)) < FISH_MOVE.x or not World.on_shoal_line(cell) \
				or _decks.has(cell):
			continue
		if shoals.all(func(other: Vector2i) -> bool:
				var off: Vector2i = (other - cell).abs()
				return maxi(off.x, off.y) > World.SHOAL_APART):
			options.append(cell)
	if not options.is_empty():
		_fished[options.pick_random()] = [true, now]


func _use(pieces: Array[StringName], done: int, works: int, at: Vector2, spot: Vector2) -> void:
	...


## The planks a bridge from here would lay, and which way, as `[span, step]`:
## water with land beyond it on one of the four sides - on a bank there is only
## ever one. Empty if there is nowhere to lay one.
func _bridge_from(cell: Vector2i) -> Array:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if not span.is_empty():
			return [span, step]
	return []


## Lays planks over the water in front of you, if you can pay for them;
## `_pay_for` says so if you cannot.
func _lay_bridge(cell: Vector2i) -> void:
	var bridge := _bridge_from(cell)
	if bridge.is_empty() or not _pay_for(Bridge.price(bridge[0])):
		return
	_place_bridge(bridge[0], bridge[1])
	# The walls were built when those cells were still water.
	_stream()


## Planks over a span. Shared by laying a bridge and by loading a game that had
## one; the caller rebuilds the walls, once, however many it laid.
func _place_bridge(span: Array, step: Vector2i) -> void:
	var bridge := Bridge.new()
	bridge.cells = span
	bridge.step = step
	# Under the entities and over the ground, which is exactly where a deck
	# belongs: you walk on it, and it never hides you.
	_ground.add_child(bridge)
	_bridges.append(bridge)
	for deck: Vector2i in span:
		_decks[deck] = true


func _store(keeps: Array) -> void:
	...


## Charges a price - a bridge's - in materials and in effort, or refuses without
## taking anything. Both halves are checked before either is spent, so a bridge
## can never half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not _bag.can_pay(costs):
		_hud.deny_materials(_bag.shortfall(costs))
		return false
	if not _has_energy(stage["energy"]):
		return false
	_pay(costs)
	_spend(stage["energy"])
	_sound.play(&"construir")
	return true
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Junta madera: cada casilla de puente cuesta `Bridge.WOOD_PER_CELL`
(3) de madera y 2 de energía. Busca un tramo estrecho del río y ponte en la orilla,
de cara al agua, sin la hoguera, la caña ni la azada en las manos (con la caña,
**E** junto al agua es lanzar). Pulsa **E**: si te llega, aparecen los tablones de una orilla a la
otra y puedes cruzar andando, sin huellas sobre la madera. Si no te llega,
destellan los contadores que faltan y debajo se ve cuánto. En la parte más ancha
del río, más de catorce casillas, **E** no tiende nada: toca
buscar un vado.
