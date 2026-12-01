# 58. Poner orden

Una lección sin nada nuevo que ver: ordena el código que han dejado las 57
anteriores. `main.gd` había llegado a 2.300 líneas, había cosas escritas dos y
cinco veces, y tres fallos con los maestros podían dejar una partida guardada
sin banco de trabajo para siempre.

## Tres ayudantes para `main.gd`

`main.gd` sigue siendo el único que gasta energía y materiales y el único que
guarda lo que has cambiado del mapa. Lo que cambia es que ya no hace él todas
las cuentas. Crea tres ayudantes, solo él los llama y ninguno decide nada que te
cueste:

- **`Bag`** (`scripts/bag.gd`): la bolsa, los almacenes, las herramientas y las
  semillas, con sus cuentas (`stock`, `take`, `full`, `make`, `wear`...) y su
  forma de guardarse y cargarse.
- **`Village`** (`scripts/village.gd`): dónde está cada persona. Hace aparecer a
  los aldeanos, trae a los maestros, dice quién tienes delante (`ahead`) y quién
  está en casa (`welcome`, `dismiss`). También guarda en qué punto va cada
  maestro (`lessons`).
- **`Streamer`** (`scripts/streamer.gd`): el cuadrado de mundo que existe
  alrededor del jugador, con objetos, animales, muros de agua y bancos de peces.
  Lo recorre una sola vez en lugar de cuatro.

Lo que no pueden saber por su cuenta se lo pregunta `main.gd` mediante
`Callable`s que les da en `_ready`, como ya hacían los aldeanos con
`can_stand`. Al crear un script con `class_name` nuevo, hay que reimportar
(`godot --headless --import`) o Godot dirá que la clase no existe.

## Tres fallos con los maestros

1. **Guardar mientras habla.** La lección quedaba apuntada en el momento, pero la
   parcela de su casa no aparecía hasta que acababa el bocadillo. Si guardabas
   entre medias, al cargar ya no había parcela ni banco. Ahora `_found_site` la
   funda en el mismo instante en que te enseña, y lo único que espera al
   bocadillo es contártelo (`_ask_for_a_house`).
2. **Guardar en la última etapa.** La etapa a medias se guarda como hecha, pero
   al cargar el maestro no se mudaba. `_mend_lessons`, en `_load`, arregla los dos
   casos.
3. **Llegar antes de tiempo.** Salir de casa o elegir semilla llamaba de golpe a
   todos los maestros en camino, sin esperar el medio minuto de Tarsa, y estando
   dentro de una habitación la ponía fuera del mundo. Ahora solo los trae
   `Village.tend`, que ya sabía esperar.

Además:

- Un aldeano cuyo último paso caía en tu casilla se metía encima de ti. Ahora
  espera a que te apartes.
- `Bag.restore` mezcla la bolsa guardada con la de por defecto en vez de
  sustituirla, así que una partida antigua sin pescado no falla al pescar.

## Lo repetido, en un sitio

- `Grid.box` y `Grid.disc` crean las cajas y los discos de colisión que antes se
  construían a mano en cinco sitios.
- `Harvestable.glow` es el brillo pulsante de lo que vas a coger, también para
  las plantas.
- `Player.heading_of` y `Player.facing` hacen la cuenta de la dirección que
  antes hacían cinco scripts.
- `Player.AHEAD` es lo que cuenta como «delante», compartido por lo que alcanzas
  y por con quién hablas.
- El pictograma de cada herramienta es la columna `sign` de `Toolkit.KINDS`, ya
  no una tabla aparte en `Folk`.
- `House.SHED_WALLS` y `World.deep` sustituyen literales copiados.

## Más rápido

- `main.gd` guarda la lista de edificios (`_all`) en vez de construirla dos
  veces por fotograma, y `_covered` y `_blocked` son bucles sin listas
  temporales. Se llaman desde la búsqueda de caminos de cada aldeano.
- `_prop_kind` solo pregunta al mundo si no has tocado la casilla.
- Al talar un árbol se quita su disco (`Streamer.retrunk`), en lugar de rehacer
  todos los muros a 25 casillas a la redonda.
- Las abejas no se redibujan cuando no hay abeja.
- Las cachés del suelo olvidan las casillas lejanas (`Ground.KEEP`).

## Lo que sobraba

Fuera `World.EDGE_FRAMES`, las constantes de máscara de `World`, `House.ROOF`,
`Villager.who_is`, `Villager.STEPS` (es `World.SIDES`) y la imagen
`tile_pond.png`, que no usaba nadie.

## Compruébalo

Juega como antes: no debería notarse nada. Si quieres probar los arreglos,
guarda mientras Urko te enseña el hacha y carga la partida: su parcela está
donde debe.

## Los ficheros

**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal. Two helpers it owns do sums and bookkeeping for it and
## nothing else: `Bag` (what you carry, store, have made and sow) and `Village`
## (where people are and how far each teacher's lesson has got). Neither decides
## anything that costs you.

const CropScene := preload("res://scenes/crop.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## How much faster than his own pace he walks round a house he is building: it
## is a busy man's walk, and at a stroll each stage took a quarter of a minute.
const BUILD_HURRY := 1.7

## Which noise each gesture makes. A table rather than an `if` on the tool,
## because the sound belongs to the *gesture*: chopping with an axe and hitting a
## trunk with your fists are the same job and two different noises, and it is
## `Player.ACTIONS` that already tells the two apart.
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	Player.PICK: &"recoger",
	Player.PLANT: &"sembrar",
	Player.TILL: &"sembrar",
}

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about sixteen of them. It was 100, and
## tiredness came on in half a morning; doubling it here rather than halving every
## price leaves every price where it is next to the others, which is the part that
## was right.
const MAX_ENERGY := 200

## What breaking the ground takes out of you, what dropping a seed into the open
## furrow does, what pulling a ripe plant up does, and what banking a fire up and
## getting it lit does.
##
## Tilling and sowing used to be one action costing one price, and splitting them
## put nearly all of that price on the tilling - which is where it belongs. The
## work in a field is the digging; the seed is a flick of the wrist. And the
## furrow survives the harvest, so a field costs the three once and the one every
## time after that.
const TILL_ENERGY := 3
const PLANT_ENERGY := 1
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3

## What lighting a cold hearth again takes: the wood a fire burns, without the herb
## or the stones a new one is built from. Cheaper than a new fire, which is what
## makes a hearth worth coming back to rather than leaving behind.
const RELIGHT := {&"wood": 2}

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

## How far the action key reaches past the cell under your feet, in pixels from
## them to the middle of the cell; how far round it reaches is `Player.AHEAD`.
## See `_target`.
const REACH := 56.0

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _plot: Plot = $Plot
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox
@onready var _sound: Sound = $Sound
@onready var _quit: CanvasLayer = $QuitDialog

var _crops := {}  # Vector2i -> Node2D
## What is real round him: props, animals, walls and ripples.
var _streamer := Streamer.new()
## Where everybody is, and how far each teacher has got with you.
var _village := Village.new()
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
## Cell -> the clock time (`Clock.now`) at which what is there grows back: a
## stripped bush, for now. Beside `_worked` rather than in it because it is the
## other half of the same fact - what is there, and until when - and the prop
## cannot keep it, since it is forgotten when you walk away. One entry per bush you
## have actually stripped, so walking it is never a walk over the world.
var _regrows := {}
## The props faded right now because he is behind them. Kept so the ones he steps
## out from behind can be brought back, which nothing else would notice.
var _veiled := {}
## Where the shoal rings were last worked out for, and whether the rod was in hand.
var _reach_key := []
## Every bridge laid, for a saved game to carry. `_decks` says where the planks
## are; this says how they were laid, which is what drawing them again needs.
var _bridges: Array[Bridge] = []
## What you carry, have stored, have made and can sow.
var _bag := Bag.new()
## The cells you have broken the ground on. A seed only takes in one of these, and
## a harvest leaves the cell in it - the furrow outlasts what grew in it, which is
## what makes a field a field rather than a thing you dig again every morning.
##
## Only the rule lives here. What tilled soil *looks* like is `ground.gd`'s own
## record, because the ground is drawn from the camera out and this dictionary is
## read by the player's feet.
var _tilled := {}
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
## The teachers' own buildings, once each has shown you where theirs goes:
## teacher (`Folk` number) -> `House`.
var _sites := {}
## Every building there is, yours first: asked about every frame and from inside
## every path search, so kept rather than built each time.
var _all: Array[House] = []
## Which of the two is going up while `_building`.
var _site: House = null
## Every building's room (`House` kind -> `Interior`), the one he is in, the
## building it belongs to, and whether he is in one. While he is, he is not
## anywhere in the world: `_process` stops asking it where he is, and the keys
## that act on the world have nothing to act on.
var _rooms := {}
var _room: Interior = null
var _inside_of: House = null
var _indoors := false
## Going in or out takes a blink, and the doorway must not fire again during it.
var _crossing := false
var _fires := {}  # Vector2i -> Campfire
## The blocks of the map you have seen, one byte each (`Chart.FOG`); saved.
var _seen_map := PackedByteArray()

## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Whether he is walking round the house building it, which nothing else may
## interrupt.
var _building := false
## Where everybody has walked lately; see `Tracks`.
var _tracks: Tracks
## What is currently lit up, so it can be put back when you step off it.
var _lit: Node2D = null
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE
## Which way he was looking when the hints last ran.
var _look := Vector2i.ZERO
## Which zone you are in, and which ones you have ever been in. `-1` is no zone at
## all, so waking up counts as arriving in the plain.
var _zone := -1
var _seen := {}


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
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
	_hud.seed_picked.connect(_sow_with)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()
	_quit.save_requested.connect(_save)
	if SaveGame.resume:
		SaveGame.resume = false
		_load(SaveGame.read())
	else:
		_wake()


## How long the camera takes to pull back from the opening shot's fire to where
## it stays.
const OPENING_OUT := 3.0


## The first morning: the opening shot, then he is asleep beside the hearth and
## gets up. Waking is the same nine frames as lying down to sleep, played
## backwards, so it costs no art and he gets up the way he lies down; its `lead`
## keeps him lying there through the dissolve.
##
## The game is paused while the painting plays - the clock, the HUD, him - and
## starts again the moment it begins to dissolve. The camera starts where the
## painting left off, its fire the same size (`Intro.handover_zoom`) in the same
## spot (`Intro.landing`, reached with the camera's `offset`), holds still for the
## dissolve and then pulls back and re-centres on him.
func _wake() -> void:
	_player.face(Vector2.RIGHT)
	var intro := Intro.new()
	add_child(intro)
	get_tree().paused = true
	await intro.revealing
	get_tree().paused = false
	_player.act(Player.WAKE)
	var camera: Camera2D = _player.get_node("Camera2D")
	var zoom := intro.handover_zoom()
	var fire := Grid.cell_to_world(World.HEARTH) + Campfire.RING - _player.position
	camera.zoom = Vector2.ONE * zoom
	camera.offset = fire - intro.landing() / zoom
	camera.reset_smoothing()
	var tween := create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "zoom", Vector2.ONE, OPENING_OUT).set_delay(Intro.REVEAL)
	tween.tween_property(camera, "offset", Vector2.ZERO, OPENING_OUT).set_delay(Intro.REVEAL)
	# On his feet, what he wants first: a roof, and what it takes.
	await _player.action_hit
	_thought.think(&"casa")


func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		if host:
			host.highlight(_village.ahead(true) == host)
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	var stock := _bag.stock()
	for building: House in _all:
		building.show_inside(building.covers(cell))
		building.beckon(building.next_stage() == 0 and not _building
			and Toolkit.can_pay(stock, building.stages()[0]["costs"]))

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
		_arrive(zone)
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building:
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		if not _indoors:
			_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		if not _indoors or _room.kind == House.HOME:
			_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			_all.reduce(func(cells: Array, b: House) -> Array:
				return cells + House.footprint(b.origin), []),
			_fires.keys(), _decks.keys(), _seen_map)
		get_viewport().set_input_as_handled()
		return
	# Nine slots and nine keys, out of two tables. A kind's number is still its
	# key; the crops are simply shifted past the tools, which is what `SEED_KEY`
	# says and what the slots draw.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
	for crop in Crop.KINDS:
		if event.is_action_pressed("slot_%d" % (crop + ToolSlot.SEED_KEY)):
			_sow_with(crop)
			get_viewport().set_input_as_handled()
			return


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in(building: House) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_inside_of = building
	_room = _rooms[building.kind]
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	_player.position = _room.arrival()
	_player.face(Vector2.UP)
	_frame_camera(_room.view())
	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
	_crossing = false


## The teacher whose building this is, or -1 for your own.
func _owner_of(building: House) -> int:
	for who: int in _sites:
		if _sites[who] == building:
			return who
	return -1


## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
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


## Holds the camera still on a room smaller than the screen: limits a screen
## wide, centred on it, so there is nowhere for the camera to go.
func _frame_camera(room: Rect2) -> void:
	var camera: Camera2D = _player.get_node("Camera2D")
	var half := get_viewport().get_visible_rect().size * 0.5
	var middle := room.get_center()
	camera.limit_left = int(middle.x - half.x)
	camera.limit_right = int(middle.x + half.x)
	camera.limit_top = int(middle.y - half.y)
	camera.limit_bottom = int(middle.y + half.y)
	camera.reset_smoothing()


## Lights up whatever the action key would act on, and nothing at all when the
## answer is nothing.
##
## The order is the same order `_on_gather_requested` resolves in, and that is not
## a coincidence: if the two disagreed, the highlight would be lying about what the
## key does.
##
## `_lit` is remembered because something that was brightened has to be put back,
## and the thing that brightened it is the only one who knows.
##
## There used to be a box round the cell under your feet as well, kept for the one
## case where the cell *was* the target: bare ground about to be sown. It is gone.
## The box was on screen the whole time you were walking, which made it furniture
## rather than information - and what it said, you already knew, because it was
## drawn around your own feet. Silence when there is nothing to act on is the
## louder signal.
func _aim(cell: Vector2i) -> void:
	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop: Harvestable = _streamer.props.get(_target(cell))
	var person := _village.ahead(false)
	if person:
		aim = person
	elif crop and crop.ripe():
		aim = crop
	elif prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)


## With the hoe in your hands, says on the ground whether the cell under you would
## take a furrow - or, already broken, a seed. Asks `_sowable`, the same question
## `_till` and the seed key ask, so the colour cannot promise what the key refuses.
func _mark_plot(cell: Vector2i) -> void:
	if _bag.held != Toolkit.HOE or _bag.tools.get(Toolkit.HOE, 0) <= 0:
		_plot.clear()
		return
	_plot.show_at(cell, _sowable(cell))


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
			if not _decks.has(cell + step) and World.has_shoal(cell + step):
				spots.append(Grid.cell_to_world(cell + step))
	_shoals.show_reach(spots)


## Fades whatever is drawn over him, and brings back what no longer is.
##
## Only what stands in front - a bigger `y` than his, which is exactly what the Y
## sort draws on top - and only where its paint lands on him: his feet, his middle
## or his head. The cells looked at are the ones a tree three cells tall planted
## below him could reach up from, so it is a dozen lookups a frame, never a sweep.
func _see_through(cell: Vector2i) -> void:
	var body := _player.global_position
	var points := [body + Vector2(0, -4), body + Vector2(0, -20), body + Vector2(0, -36)]
	var veiled := {}
	for dy in range(0, 3):
		for dx in range(-1, 2):
			var prop: Harvestable = _streamer.props.get(cell + Vector2i(dx, dy))
			if not prop or prop.global_position.y <= body.y:
				continue
			for point: Vector2 in points:
				if prop.covers(point):
					veiled[prop] = true
					break
	# Untyped: a prop that was streamed out while faded is a freed object here,
	# and a typed loop variable refuses to hold one.
	for prop in _veiled:
		if is_instance_valid(prop) and not veiled.has(prop):
			prop.veil(false)
	for prop: Harvestable in veiled:
		prop.veil(true)
	_veiled = veiled


## The cell the action key acts on.
##
## Underfoot first: you are standing on it, so there is nothing to be ambiguous
## about. Failing that, the nearest workable prop round you that you are more or
## less facing - not only the one square ahead. It used to be exactly that
## square, which meant standing *on* a pebble to pick it up and squarely in front
## of a tree to fell it, and a step that left you half a cell off was a key that
## did nothing. Now it is within `REACH` pixels of your feet and not behind you
## (`Player.AHEAD`), nearest first, with what is in front of you counting as nearer.
##
## One thing is kept from the old rule. With a hoe, a fire or a rod in your hands,
## the key means something about the ground you are on, so only what you could
## not stand in (`Harvestable.reachable`) is reached for from beside it: a bush at
## your elbow must not win over the furrow you meant to dig.
func _target(cell: Vector2i) -> Vector2i:
	var here: Harvestable = _streamer.props.get(cell)
	if here and here.workable():
		return cell
	var facing := _player.facing()
	var loose := _bag.held not in [Toolkit.HOE, Toolkit.FIRE, Toolkit.ROD]
	var best := cell
	var nearest := INF
	for step: Vector2i in World.RING:
		var prop: Harvestable = _streamer.props.get(cell + step)
		if not prop or not prop.workable():
			continue
		if not loose and not Harvestable.reachable(prop.kind):
			continue
		var off := Grid.cell_to_world(cell + step) - _player.position
		var ahead := off.normalized().dot(facing)
		if off.length() > REACH or ahead < Player.AHEAD:
			continue
		var score := off.length() * (1.5 - ahead * 0.5)
		if score < nearest:
			nearest = score
			best = cell + step
	return best


func _on_stepped() -> void:
	if _indoors:
		_sound.play(&"paso_piedra")
		return
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])
	_footprint(_player)


## A footprint where someone has just put a foot down, unless it is on planks.
func _footprint(walker: Node2D) -> void:
	if not _decks.has(Grid.world_to_cell(walker.position)):
		_tracks.press(walker)


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go: the
## props you could reach, the animals among them, the walls that make water
## water, the ripples that say where the fish are (`Streamer`), and the people
## who live nearby (`Village`). None of them is saved, because `World` can always
## say what belongs there, `_worked` says what you did to it, and `Folk` says who
## lives where.
func _stream() -> void:
	var live := _live()
	_streamer.stream(live)
	_village.stream(live)


## The square of the world that is real right now.
func _live() -> Rect2i:
	var span := (CHUNKS * 2 + 1) * CHUNK
	return Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK, Vector2i(span, span))


## Marks what is on screen round `cell` as seen, for the map's mist.
func _look_around(cell: Vector2i) -> void:
	var side := Chart.blocks()
	if _seen_map.size() != side.x * side.y:
		_seen_map.resize(side.x * side.y)
	var low := (cell - Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	var high := (cell + Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_seen_map[y * side.x + x] = 1


# --------------------------------------------------------------------------
# People who teach
# --------------------------------------------------------------------------

## The action key on a person: they turn to you and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	if state == Folk.BUILDING and site and not site.finished():
		# What the next stage of their building takes, and that it makes it.
		person.say([Folk.signs(site.stages()[site.next_stage()]["costs"])
			+ [&"arrow", &"house"]])
		return
	if person == _village.host:
		_refresh_craft()
		_craft.open()
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([row["says"]])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(kind))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([Folk.signs(missing)])
		return
	_learn(who, person, kind, costs)


## The lesson itself: the materials change hands, he makes the tool in front of
## you, and it is yours - and so is knowing how.
##
## Everything that matters happens at once, here, before a word is said, and
## that includes staking out their building: only the telling and the walk to it
## wait for them to finish talking. It used to be founded after the words, and a
## game saved while they were still talking came back taught with nowhere to
## build - and so with no bench, ever.
func _learn(who: int, person: Villager, kind: int, costs: Dictionary) -> void:
	_pay(costs)
	_bag.make(kind)
	_village.lessons[who] = Folk.TAUGHT
	_sound.play(&"craftear")
	_show_tools()
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	person.say([Folk.signs(costs) + [&"arrow", tool], [tool]])
	_village.next_after(who)
	var builds: bool = Folk.KINDS[who].has("builds")
	if builds:
		_found_site(who)
	_refresh_craft()
	await person.finished_speaking
	if not is_instance_valid(person):
		return
	if builds:
		_ask_for_a_house(who, person)
	else:
		_village.send_home(who)


## A teacher's building, staked out where they say - `site` in their row - and
## waiting for you to put it up: `B` beside it, a stage at a time, like yours.
func _found_site(who: int) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_village.lessons[who] = Folk.BUILDING
	if not _sites.has(who):
		_sites[who] = _found(row["builds"], row["site"])


## And then they say so: they draw it for you, and go and wait by it.
func _ask_for_a_house(who: int, person: Villager) -> void:
	person.say([[&"house", &"arrow", &"plot"],
		Folk.signs(_sites[who].stages()[0]["costs"]) + [&"arrow", &"house"]])
	person.go(Folk.KINDS[who]["home"], 1)


## Their house is up: they move in, and say what they are about now that they
## have somewhere to be it.
func _housed(who: int) -> void:
	_village.lessons[who] = Folk.HOUSED
	var person: Villager = _village.folk.get(who)
	if person:
		person.say([Folk.KINDS[who]["says"]])


## Listens to a prop the streamer has brought in.
func _wire_prop(prop: Harvestable, cell: Vector2i) -> void:
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void:
		# What it was, read before it is overwritten: by the time `became` arrives
		# the prop has already changed, so asking the prop would compare the new
		# kind with itself and the walls would never come down.
		var was := _prop_kind(cell)
		_worked[cell] = next
		var wait: float = Harvestable.KINDS[next]["after"]
		if wait > 0.0:
			_regrows[cell] = _clock.now() + wait
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(was) != Harvestable.blocks(next):
			_streamer.retrunk(cell))
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_streamer.forget(cell))


## Grows back whatever has waited long enough. Through the prop when it is
## standing near you, so it is seen to change and `became` writes it down; straight
## into `_worked` when it is not, and the stream finds it grown when you return.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _regrows.keys():
		if _regrows[cell] > now:
			continue
		_regrows.erase(cell)
		var prop: Harvestable = _streamer.props.get(cell)
		if prop:
			prop.grow_back()
		else:
			_worked[cell] = Harvestable.KINDS[_worked[cell]]["becomes"]


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Where a villager may put a foot: anywhere a person can stand, except where you
## are. They are bodies now, and one stepping into your cell would shove you.
func _room_for_folk(cell: Vector2i) -> bool:
	return _walkable(cell) and cell != _player_cell() and not _blocked(cell)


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
	# exclusions `_stream_props` makes, and they have to agree or there would be an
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


## What stands on a cell now: what you made of it, or what the world grew there.
## Asked as a question first rather than `_worked.get(cell, World.prop_at(cell))`,
## which works out the world's answer even when it is not wanted - and this is
## asked from inside every villager's path search.
func _prop_kind(cell: Vector2i) -> int:
	if _worked.has(cell):
		return _worked[cell]
	return World.prop_at(cell)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Says where you have just got to, and starts the music of the place.
##
## The name goes up every time you cross a boundary and the line under it only
## the first time, which is the difference between a caption and a lecture: after
## one visit you know what the forest is for.
func _arrive(zone: int) -> void:
	# Asked rather than remembered, because the jukebox already ignores being
	# asked for what it is playing.
	_jukebox.play(World.ZONES[zone]["music"])
	# Where you wake is not somewhere you have arrived: a banner over the opening
	# was a caption on the one place you have not walked into.
	if _seen.is_empty():
		_seen[zone] = true
		return
	var line := ""
	if not _seen.has(zone):
		_seen[zone] = true
		line = World.ZONES[zone]["note"]
	var place: String = World.ZONES[zone]["name"]
	# The table's names are lowercase because `chart.gd` uses them in the middle
	# of a sentence. Here one starts one.
	_hud.show_place(place.substr(0, 1).to_upper() + place.substr(1), line)
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if _seen.size() > 1:
		_thought.think(&"mapa")


## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
##
## Every trigger here asks the same question, and it is worth saying out loud
## because the opening minutes depend on it: **can he act on this right now?**
## Not "is it nearby", not "does it exist". A lesson stops the game, so a lesson
## about something you are walking past is an interruption, and three of them in
## the first minute is how a tutorial becomes the thing you are trying to get
## through. So the prop hint looks at the cell **under his feet** rather than at
## the nine around them - which is also simply more correct, since the cell under
## his feet is the only one `E` can reach - and the field hints wait until there
## is grain in the bag to put in the ground.
func _notice(cell: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(_target(cell))
	if prop and prop.workable() and _notice_prop(prop.kind):
		return
	if _notice_water(cell):
		return
	if _notice_field(cell):
		return
	# A floor's worth in the bag is the moment to say where it goes. The plot
	# pulses as well (`_process`), so the picture has somewhere to point.
	if _house.next_stage() == House.FLOOR \
			and _bag.can_pay(House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"cimientos"):
		return


## What to think about the ground he is standing on, in the order the work
## happens: break it, then sow it.
##
## The gate is the grain, and it is the whole of the pacing fix. "This can be
## tilled" used to fire the moment he set foot in the plain - which is the first
## few seconds of the game, before there is a seed in the world, about a job he
## cannot begin and would have to be told about again later. Now the bushes hand
## over a seed first, and the seed is what makes the ground worth mentioning.
func _notice_field(cell: Vector2i) -> bool:
	if _bag.seeds.is_empty() or not _sowable(cell):
		return false
	if _tilled.has(cell):
		return _thought.think(&"sembrar")
	if not _bag.tools.has(Toolkit.HOE):
		return _knows(Toolkit.HOE) and _thought.think(&"azada")
	return _thought.think(&"labrar")


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _bag.tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _bag.tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA or zone == World.LAGO:
			fresh = true
	if not sea and not fresh:
		return false
	if _bag.tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _knows(Toolkit.ROD) and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it.
func _sowable(cell: Vector2i) -> bool:
	if not World.sowable(cell) or _crops.has(cell) or _streamer.props.has(cell) \
			or _fires.has(cell):
		return false
	return not _covered(cell)


## Breaks the ground open, which is the half of farming that is work.
##
## Reached through `E` with the hoe in your hands rather than through a key of its
## own, and that is the same rule the rod and the campfire already follow: with
## nothing to work underfoot, **what you are holding decides what `E` means**. So
## the hoe needed no new key, no new gesture and no new line in the instructions
## beyond its own.
##
## This used to be the first half of sowing, and the two were one action. They are
## separate now because they are separate jobs: you break a field once and sow it
## every season, and an action that did both charged you for the digging every
## time you put a seed in ground you had already dug.
func _till(cell: Vector2i) -> void:
	if _tilled.has(cell) or not _sowable(cell):
		return
	if not _has_energy(TILL_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(TILL_ENERGY)
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)
	_tilled[cell] = true
	# The furrow is open and empty, which is the first moment the seed key means
	# anything at all.
	_thought.think(&"sembrar")


## Drops a seed into an open furrow. Everything it needs has somewhere to say so.
func _on_plant_requested() -> void:
	if _indoors:
		return
	var cell := _player_cell()
	if not _sowable(cell):
		return
	# Unbroken ground. The quick bar is what flashes either way, because the quick
	# bar is where the answer is: the hoe you have not made, or the hoe you have
	# not picked up.
	if not _tilled.has(cell):
		_hud.deny_tool()
		if not _bag.tools.has(Toolkit.HOE):
			if _knows(Toolkit.HOE):
				_thought.think(&"azada")
		else:
			_thought.think(&"labrar")
		return
	# And the seed has to be in a slot you have chosen, which is what the four
	# boxes at the end of the quick bar are for. It used to be a setting in the
	# workshop and a line of text in a corner, and a choice you make while working
	# does not belong three keys deep in a menu.
	if _bag.seeds.get(_bag.sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	var sown := _bag.sowing
	_bag.take_seed(sown)
	_show_seeds()

	await _player.action_hit

	_sound.play(&"sembrar")
	_place_crop(cell, sown, _clock.now())


## A crop of `kind`, sown at `sown` on the clock, growing on a cell.
func _place_crop(cell: Vector2i, kind: int, sown: float) -> void:
	var crop := CropScene.instantiate()
	crop.kind = kind
	crop.clock = _clock
	crop.sown = sown
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	if _indoors:
		_act_indoors()
		return
	# Somebody in front of you: the key is for them. Before anything on the
	# ground, because you would not pick a pebble up while somebody is talking
	# to you.
	var person := _village.ahead(false)
	if person:
		_talk(person)
		return
	var cell := _player_cell()
	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		_relight(cold)
		return

	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _bag.held == Toolkit.FIRE:
			_light_fire(cell)
		elif _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _bag.held == Toolkit.HOE:
			_till(cell)
		return

	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != cell:
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full(recipe["gives"]):
		return
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _bag.helping(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _streamer.props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a stump now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _streamer.props.get(at)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE and _knows(Toolkit.AXE):
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE and _knows(Toolkit.PICK):
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_sound.play(&"recoger")
	_give_seed(still.kind, still.harvest())
	still.queue_free()


## Grain into the bag, from a harvest or a bush.
func _give_seed(kind: int, amount: int) -> void:
	_bag.give_seed(kind, amount)
	_show_seeds()


## Chooses which crop the next seed comes from.
##
## Refuses out loud rather than silently, because a key that does nothing is
## indistinguishable from a key that is not bound: pressing `7` with no barley in
## the bag has to say *no barley* and not *no such key*.
func _sow_with(kind: int) -> void:
	if not _bag.seeds.has(kind):
		_hud.deny_seed()
		return
	_bag.sowing = kind
	_show_seeds()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_bag.seeds, _bag.sowing)


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired() and _knows(Toolkit.FIRE):
		_thought.think(&"cansado")


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Which shoal a cast from here would land on, or `NO_SHOAL`: the nearest within
## casting distance. Asks the world cell by cell rather than keeping a list,
## which is what lets the sea be the size it is.
const NO_SHOAL := Vector2i(-1048576, -1048576)


func _shoal_by(cell: Vector2i) -> Vector2i:
	# The nearest, so the line goes to the bubbles right in front of you rather
	# than to whichever the scan happened to reach first.
	var best := NO_SHOAL
	var near := 1 << 30
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step) \
				and step.length_squared() < near:
			best = cell + step
			near = step.length_squared()
	return best


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	var shoal := _shoal_by(cell)
	if shoal == NO_SHOAL:
		_hud.deny_catch()
		return
	# Towards the fish before anything else: a cast thrown over your shoulder at
	# water behind you is a cast nobody would make.
	_player.face(Vector2(shoal - cell))
	_player.fish_at(Grid.cell_to_world(shoal))
	if _full(&"fish"):
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")

	await _player.action_hit

	var splash := Puff.of(Puff.SPLASH)
	splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
	_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _streamer.props.has(cell) or _crops.has(cell) \
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	_sound.play(&"hoguera")
	_place_fire(cell)
	_thought.think(&"hoguera_puesta")


## A fire on the ground at a cell, burning. Shared by lighting one and by loading
## a game that had one.
func _place_fire(cell: Vector2i) -> Campfire:
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.everlasting = cell == World.HEARTH
	fire.went_out.connect(func() -> void: _thought.think(&"hoguera_apagada"))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_ground.cover([cell])
	# Its stones block the way from now, not from the next time the square is
	# streamed. Before the first stream there are no walls to add it to.
	if _chunk != NOWHERE:
		_streamer.add_fire_wall(fire)
	return fire


## The fire you could lie down beside, or null. A cold hearth is not one.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire and fire.lit():
			return fire
	return null


## A fire gone out, under your feet or the cell you face, or null. The same two
## places `_target` looks, in the same order.
func _cold_fire(cell: Vector2i) -> Campfire:
	for at: Vector2i in [cell, cell + _player.facing_step()]:
		var fire: Campfire = _fires.get(at)
		if fire and not fire.lit():
			return fire
	return null


## Lights a cold hearth again. Checked in full, then the crouch, then the charge,
## so a refused crouch - something already playing - costs nothing.
func _relight(fire: Campfire) -> void:
	if not _bag.can_pay(RELIGHT):
		_hud.deny_materials(_bag.shortfall(RELIGHT))
		_thought.think(&"hoguera_apagada")
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	_pay(RELIGHT)
	_spend(FIRE_ENERGY)

	await _player.action_hit

	_sound.play(&"hoguera")
	fire.relight()


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	# Indoors needs no fire: it is the room with the roof over it, and the
	# whole of a night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _indoors or (_house.finished() and _house.inside(_player.position))

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	if fire:
		fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	# Never less than you lay down with. A rough night tops you up to what bare
	# ground allows; it does not take away what an early night had left you.
	_energy = maxi(_energy, MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP))
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")
	else:
		# The first night under his own roof. The old man has seen the house go
		# up, and comes round in the morning, when he steps out.
		for who: int in Folk.KINDS:
			if Folk.KINDS[who].get("comes", &"") == &"cama" \
					and not _village.lessons.has(who):
				_village.send_for(who)


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# Whichever building you are at that still has something to put up: yours,
	# or Urko's once he has shown you where.
	var site: House = null
	for building: House in _all:
		if not building.finished() and building.at_hand(cell, _player.position):
			site = building
			break

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not site and _lay_bridge(cell):
		return
	# You have to be at it, in it or a step from it. A house you can finish from
	# across the field is a menu entry, not a place.
	if not site:
		_hud.deny_materials()
		return
	if not _pay_for(site.stages()[site.next_stage()]):
		return
	_refresh_craft()
	_raise(site)


## Builds the stage that has just been paid for, by walking round the house and
## working at each side of it: the stage rises a quarter at a time, with every
## blow, and goes up for good when he is back at the door. At the door and not
## where he started, because where he started may be where a wall now stands.
##
## Paid first and built after, like every other job here, so a stage can never
## be half-paid; saving in the middle of it saves it as built (`_save`), because
## the price is already out of your bag.
func _raise(site: House) -> void:
	_building = true
	_site = site
	var stage: Dictionary = site.stages()[site.next_stage()]
	var middle := site.position + House.PLAN.get_center()
	var works := House.ROUND.filter(func(spot: Array) -> bool: return spot[1]).size()
	var done := 0
	site.hold_open(true)
	for spot: Array in House.ROUND:
		var at: Vector2 = site.position + spot[0]
		_player.walk_to(at, BUILD_HURRY)
		await _player.arrived
		if not spot[1]:
			continue
		_player.face(middle - at)
		_player.act(stage["acts"])
		await _player.action_hit
		_sound.play(ACTION_SOUNDS.get(stage["acts"], &"golpe"))
		var chips := Puff.of(stage["chips"])
		chips.position = at.lerp(middle, 0.35)
		_entities.add_child(chips)
		done += 1
		site.rise(float(done) / works)
	site.hold_open(false)
	var finished_stage := site.next_stage()
	site.advance()
	_building = false
	_site = null
	_refresh_craft()
	for who: int in _sites:
		if _sites[who] == site:
			if site.finished():
				_housed(who)
			return
	# What building it taught him, in pictures, one after the other.
	for kind in Toolkit.KINDS:
		if Toolkit.KINDS[kind]["learnt"] == finished_stage:
			_thought.think(Toolkit.KINDS[kind]["idea"])


## Whether he knows how to make a tool yet: read off the house, see
## `Toolkit.KINDS`' `learnt`, and off who has taught him.
func _knows(kind: int) -> bool:
	return Toolkit.known(kind, _house.built(), _village.taught())


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		_place_bridge(span, step)
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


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


func _found_house(centre: Vector2i) -> void:
	_house = _found(House.HOME, centre)


## Stakes out a building of `kind` on the ground, nothing built yet.
func _found(kind: int, centre: Vector2i) -> House:
	var building := House.new()
	building.kind = kind
	building.origin = centre
	building.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(building)
	_stand_in_front()
	_ground.cover(House.footprint(centre))
	_all.append(building)
	return building


## Whether a cell is under any building.
func _covered(cell: Vector2i) -> bool:
	for building: House in _all:
		if building.covers(cell):
			return true
	return false


## Whether a cell is taken up by the walls of any, for people walking round.
func _blocked(cell: Vector2i) -> bool:
	for building: House in _all:
		if building.blocks(cell):
			return true
	return false


## Pays out of the bag and the stores (`Bag.take`), and shows what changed.
## Check `_bag.can_pay` first.
func _pay(costs: Dictionary) -> void:
	_bag.take(costs)
	for resource: StringName in costs:
		_show_stock(resource)


## The corner's count of a material and the bag's, from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.stock()[resource], _bag.carried[resource], Bag.CARRY)


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, and the bag's count flashes.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	_hud.deny_bag(resource)
	return true


## Drops of sweat off his brow, a few, either side.
func _sweat() -> void:
	for i in 3:
		var drop := Sweat.new()
		drop.position = _player.position + Vector2(randf_range(-7.0, 7.0), -40.0)
		drop.side = -1.0 if i % 2 == 0 else 1.0
		drop.delay = i * 0.35
		_entities.add_child(drop)


## The store for a material: the finished building whose room keeps it, or null.
func _store_for(resource: StringName) -> House:
	for building: House in _sites.values():
		if building.finished() and building.row()["stores"] == resource:
			return building
	return null


## The action key in a room: whoever works here, if you are facing them, or
## else the store, if you are at it - and what you carry of what it keeps goes
## onto the heap.
func _act_indoors() -> void:
	var person := _village.ahead(true)
	if person:
		_talk(person)
		return
	var keeps: StringName = _inside_of.row()["stores"]
	if keeps == &"" or not _room.at_store(_player.position):
		return
	if _bag.carried[keeps] <= 0:
		_hud.deny_bag(keeps)
		return
	if not _player.act(Player.PLANT):
		return
	await _player.action_hit
	_bag.put_away(keeps)
	_sound.play(&"recoger")
	_show_stock(keeps)


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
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


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _bag.tools.has(kind):
		return
	_bag.held = Toolkit.NONE if _bag.held == kind else kind
	if _bag.held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_bag.wear(kind)
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not _bag.can_pay(Toolkit.KINDS[kind]["costs"]) or not _bench().has(kind):
		return
	_pay(Toolkit.KINDS[kind]["costs"])
	# One you already carry comes back as good as new, and a first one goes
	# straight into empty hands, ready to use (`Bag.make`).
	_sound.play(&"craftear")
	_bag.make(kind)
	if _bag.held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_bag.tools, _bag.held)
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with.
	_player.holding = _bag.held


func _refresh_craft() -> void:
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_house, _bag.seeds, _bag.sowing, _bench(), not _village.taught().is_empty())


## What can be made here: whatever the one whose bench this is teaches, and
## only at their bench. A tool is made with the one who knows how, in their
## workshop - the axe at Urko's, the pick at Tarsa's - so out in the field the
## workshop screen has no recipes in it.
func _bench() -> Dictionary:
	if not _village.host:
		return {}
	var row: Dictionary = Folk.KINDS[_village.host.who]
	return {row["teaches"]: true} if row.has("teaches") else {}


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


## Into the bag, as much as fits: what does not is left where it fell. The
## refusal is asked before any work starts (`_full`), so this only clips the last
## armful - three logs off a tree with two places left in the bag.
func _on_gathered(resource: StringName, amount: int) -> void:
	_bag.add(resource, amount)
	_show_stock(resource)
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	var stock := _bag.stock()
	for kind in Toolkit.KINDS:
		if _knows(kind) and Toolkit.affordable(stock, kind):
			_thought.think(&"taller")
			return


# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------

## Writes the game down and says whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save() -> void:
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
		"house": [_house.origin, _house.built() + (1 if _site == _house else 0)],
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(), "seen": _seen.keys(),
		"lessons": _village.lessons, "seen_map": _seen_map,
	})
	_quit.say("Partida guardada." if SaveGame.write(data) else "No se ha podido guardar.")


## Puts right what a game saved at a bad moment could leave behind: a teacher
## taught but with nowhere staked out (saved while they were still talking, before
## that was fixed), or one whose building is finished but who never moved in
## (saved during its last stage, which counts as built). Either left them with no
## bench for good.
func _mend_lessons() -> void:
	for who: int in _village.lessons.keys():
		var state: int = _village.lessons[who]
		if state == Folk.TAUGHT and Folk.KINDS[who].has("builds"):
			_found_site(who)
		elif state == Folk.BUILDING and _sites.has(who) and _sites[who].finished():
			_village.lessons[who] = Folk.HOUSED


## The teachers' buildings for a save: where, and how far up - counting the
## stage being built, which is paid for.
func _saved_sites() -> Dictionary:
	var out := {}
	for who: int in _sites:
		var site: House = _sites[who]
		out[who] = [site.origin, site.built() + (1 if _site == site else 0)]
	return out


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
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
		var sown: float = saved[1]
		# A game saved when crops still grew by the second kept the stage they had
		# reached instead: give them that much of their days.
		if saved.size() == 3:
			sown = _clock.now() - saved[1] / float(Crop.STAGES - 1) \
				* Crop.KINDS[saved[0]]["days"] * Clock.DAY
		_place_crop(cell, saved[0], sown)
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	if not data["house"].is_empty():
		# A game from before the plot could have its house anywhere.
		if data["house"][0] != _house.origin:
			_all.erase(_house)
			_house.queue_free()
			_found_house(data["house"][0])
			_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
		for i in data["house"][1]:
			_house.advance()
	for zone: int in data["seen"]:
		_seen[zone] = true
	_thought.remember(data["said"])
	_village.lessons = data.get("lessons", {})
	var sites: Dictionary = data.get("sites", {})
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		for i in sites[who][1]:
			_sites[who].advance()
	_mend_lessons()
	_seen_map = data.get("seen_map", PackedByteArray())
	# After the sites, because a bag from before there was a limit to it puts
	# what is over it into the store that would have kept it.
	_bag.restore(data, func(resource: StringName) -> bool: return _store_for(resource) != null)

	for resource in _bag.carried:
		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```

**`scripts/bag.gd`**

```gdscript
class_name Bag
extends RefCounted

## What you have: what is on your back, what is in the stores, the tools you have
## made and the seeds you carry.
##
## Only the arithmetic. `main.gd` owns one and is the only thing that calls it -
## it is still the one place that spends materials, it just does the sums here -
## and it says on screen what changed, because the HUD is its to talk to. Every
## dictionary holds only what exists: an exhausted entry is erased, so `has()` is
## the question.

## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling.
const CARRY := 10

## Material -> how many on your back. Always all four, even at nought, because
## the HUD shows all four.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
## Material -> how many put away in a store: the carpentry's log stack and the
## stoneyard's blocks.
var stored := {}
## Toolkit kind -> uses left, and which one is in your hands.
var tools := {}
var held := Toolkit.NONE
## Crop kind -> grains of it, and which of them the hoe is set to put in the
## ground. The grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var seeds := {}
var sowing := Crop.NONE


## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out


func can_pay(costs: Dictionary) -> bool:
	return Toolkit.can_pay(stock(), costs)


func shortfall(costs: Dictionary) -> Dictionary:
	return Toolkit.shortfall(stock(), costs)


## Pays out of the bag first and the stores after: what is on your back is what
## you would hand over, and the store makes up the rest. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		var from_bag := mini(costs[resource], carried[resource])
		carried[resource] -= from_bag
		var rest: int = costs[resource] - from_bag
		if rest > 0:
			stored[resource] -= rest
			if stored[resource] <= 0:
				stored.erase(resource)


## Whether there is no room on your back for any more of this. Nothing (`&""`)
## always fits.
func full(resource: StringName) -> bool:
	return resource != &"" and carried.get(resource, 0) >= CARRY


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] = mini(carried[resource] + amount, CARRY)


## Empties the bag's `resource` into its store, and says how much went.
func put_away(resource: StringName) -> int:
	var amount: int = carried[resource]
	carried[resource] = 0
	if amount > 0:
		stored[resource] = stored.get(resource, 0) + amount
	return amount


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func helping(prop_kind: int) -> int:
	if tools.get(held, 0) <= 0:
		return Toolkit.NONE
	return held if Toolkit.KINDS[held]["helps"] == prop_kind else Toolkit.NONE


## A new one, or one as good as new: making one you already carry renews it,
## because two axes of different wear in the same hands is not a choice worth
## having. Straight into empty hands.
func make(kind: int) -> void:
	tools[kind] = Toolkit.KINDS[kind]["uses"]
	if held == Toolkit.NONE:
		held = kind


## Uses a tool up by one job, and drops it when there is nothing left of it.
func wear(kind: int) -> void:
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE


## Takes one grain out of the bag, and forgets the crop entirely when that was
## the last one.
func take_seed(kind: int) -> void:
	seeds[kind] -= 1
	if seeds[kind] <= 0:
		seeds.erase(kind)
		sowing = first_seed()


## The first seed you ever see is the one the hoe is set to, so that finding
## one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	seeds[kind] = seeds.get(kind, 0) + amount
	if sowing == Crop.NONE:
		sowing = kind


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func first_seed() -> int:
	for kind in Crop.KINDS:
		if seeds.has(kind):
			return kind
	return Crop.NONE


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "sowing": sowing}


## And back. Merged rather than replaced, so a save from before a material
## existed still has all four. A bag from before there was a limit to it puts
## what is over the limit into the store that keeps it, if `keeps` says there is
## one, or loses it.
func restore(data: Dictionary, keeps: Callable) -> void:
	carried.merge(data["carried"], true)
	stored = data.get("stored", {})
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	sowing = data["sowing"]
	for resource: StringName in carried:
		var over: int = carried[resource] - CARRY
		if over > 0:
			carried[resource] = CARRY
			if keeps.call(resource):
				stored[resource] = stored.get(resource, 0) + over
```

**`scripts/village.gd`**

```gdscript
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
```

**`scripts/streamer.gd`**

```gdscript
class_name Streamer
extends Node

## The square of the world round him that is real: the props he could walk up
## to, the animals living among them, the walls that make water water and the
## ripples that say where the fish are.
##
## None of it is saved, because `World` can always say what belongs there and
## `main.gd` says what you did to it - which is why everything this needs to know
## about your work is asked of `main.gd` through the Callables below rather than
## kept here. `main.gd` owns it and is the only thing that calls it, and it
## changes nothing you own: a prop it brings in is handed to `wire`, and
## `main.gd` listens to it.
##
## It is one sweep of the square. It used to be four - props, animals, walls,
## ripples - each walking the same two and a half thousand cells.

const PropScene := preload("res://scenes/prop.tscn")

## How far a wall reaches out past its own cell, in pixels.
##
## It exists because of where the bank is *drawn*. A cell of dry land with the
## river beside it wears a bank tile, and that tile has water lapping into the
## outer few pixels of the cell - so standing right up against the boundary put
## him ankle deep in painted river. Growing the wall is the right half of that
## argument: the water in the picture is where the water is. Kept small enough
## that a one-cell gap is still a gap - 32 less twice this is 20 pixels, and he is
## 8 across - because the fords are one and two cells wide.
const BANK := 6.0

## Cell -> Harvestable, only the ones standing in the square.
var props := {}
## Home cell -> Critter, and when the one living on a cell last ran off, so it is
## not back the moment you turn round. Neither is saved: which rabbit has bolted
## is a thing of the afternoon.
var critters := {}
var fled := {}
## Cell -> the disc of a solid prop, so felling it takes away just that one.
var trunks := {}

var entities: Node2D
var player: Player
var clock: Clock
var walls: StaticBody2D
var shoals: Node2D
## What stands on a cell now (`main.gd`'s `_prop_kind`).
var kind_at: Callable
## Whether a cell has something of yours on it that no prop can share: a crop, a
## fire, a building.
var taken: Callable
## Whether a cell is as the world made it, for an animal to live on.
var untouched: Callable
## Whether a bridge's planks are over a cell.
var decked: Callable
## Every fire there is.
var fires: Callable
## Called with each prop brought in and its cell, to listen to it.
var wire: Callable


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
			if not decked.call(cell) and World.has_shoal(cell):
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


## A felled tree's trunk out of the way, or a grown one back in it, without
## rebuilding the walls of the whole square round it.
func retrunk(cell: Vector2i) -> void:
	if trunks.has(cell):
		trunks[cell].queue_free()
		trunks.erase(cell)
	if props.has(cell):
		_add_trunk(cell)


## A fire's ring of stones, which blocks the way from the moment it is laid.
func add_fire_wall(fire: Campfire) -> void:
	walls.add_child(Grid.box(Rect2(fire.position + Campfire.FOOTPRINT.position,
		Campfire.FOOTPRINT.size)))


## A prop that has gone from its cell for good: picked up, or burnt to nothing.
func forget(cell: Vector2i) -> void:
	props.erase(cell)


## A disc the size of a solid prop's base (`girth`), centred where it is drawn,
## so you slip between two trunks the way the picture says you can.
func _add_trunk(cell: Vector2i) -> void:
	var prop: Harvestable = props[cell]
	var girth: float = Harvestable.KINDS[prop.kind]["girth"]
	if girth > 0.0:
		trunks[cell] = Grid.disc(prop.position, girth)
		walls.add_child(trunks[cell])


## One run of water along a row: one box, not a box a cell.
func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	walls.add_child(Grid.box(rect.grow(BANK)))


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop: Harvestable = PropScene.instantiate()
	prop.kind = kind
	prop.look = World.roll(cell, 6151)
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	wire.call(prop, cell)
	entities.add_child(prop)
	props[cell] = prop


## An animal at home, a little off the middle of its cell, and its tree if it
## climbs and the tree is still a tree.
func _add_critter(home: Vector2i, kind: int) -> void:
	var critter := Critter.new()
	critter.kind = kind
	critter.home = home
	critter.watch = player
	critter.position = Grid.cell_to_world(home) + (World.prop_offset(home) * 0.5).round()
	if Critter.KINDS[kind]["climbs"]:
		var tree: Harvestable = props.get(World.refuge(home))
		if tree and tree.kind == Harvestable.TREE:
			critter.refuge = tree.position
	critter.fled.connect(func() -> void:
		fled[home] = clock.now()
		critters.erase(home))
	entities.add_child(critter)
	critters[home] = critter
```

**`scripts/grid.gd`**

```gdscript
class_name Grid
extends RefCounted

## Conversion helpers between grid cells and world positions.
## The world origin sits at the centre of cell (0, 0).

const TILE_SIZE := Vector2(32, 32)


static func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE_SIZE


static func world_to_cell(world: Vector2) -> Vector2i:
	# Tiles are centred on their cell, so shift by half before flooring.
	return Vector2i(
		floori(world.x / TILE_SIZE.x + 0.5),
		floori(world.y / TILE_SIZE.y + 0.5))


## A collision box over a rectangle of the world, ready to add to a body. Every
## wall in the game is one of these or `disc`: the river's runs, a building's
## walls, a room's furniture, a fire's ring of stones.
static func box(rect: Rect2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var hold := CollisionShape2D.new()
	hold.shape = shape
	hold.position = rect.get_center()
	return hold


## A round one, for a trunk.
static func disc(at: Vector2, radius: float) -> CollisionShape2D:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var hold := CollisionShape2D.new()
	hold.shape = shape
	hold.position = at
	return hold


static func in_bounds(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y
```

**`scripts/player.gd`**

```gdscript
class_name Player
extends CharacterBody2D

signal plant_requested
signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should. For an action that runs into another one - a cast into
## the wait that follows it - this fires at the end of the last, which is what
## makes the fish arrive after the waiting rather than before it.
signal action_hit
## Emitted when a walk started by `walk_to` gets where it was going.
signal arrived
## Emitted when a foot lands. The player knows *when* a step happens and nothing
## at all about what it happens on, so the noise is chosen by `main.gd`, which
## knows which zone you are in.
signal stepped

## Pixels per second.
##
## Slower than it was, so the walk is something you watch rather than a blur.
## It moves together with `walk_fps`: what decides whether his feet skate is how
## far he travels per frame of the cycle, and lowering one without the other is a
## man moonwalking or a man running on the spot. That distance is a stride, so it
## shrinks with him: drawn at 48 instead of 64 he covers the same ground on
## shorter legs, and the cycle runs faster to keep his feet planted - about eight
## pixels a frame instead of nine. And then a quarter quicker again, both
## together, because crossing the plain had become a wait.
@export var speed := 105.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 13.75
## Seconds per eighth of a turn. Turning round is four of them, so he comes about
## through the directions in between instead of snapping from one to its opposite.
@export var turn_step := 0.05

## The walk sheet's columns: him standing, then eight frames of stride.
##
## PixelLab's `walking-8-frames` template drew the far leg into the near one when
## he walked sideways, and lost whatever he carried on the far side - the axe
## going east or north was not there at all. The walks are now PixelLab's `v3`
## animation, told to keep both legs apart and the tool in his hand, which hands
## back the pose it started from as frame zero and the stride after it. So frame
## zero is the idle pose in every row (`STANDING`), and the cycle is the eight
## after it, looped without going back through the standing pose.
const WALK_FRAMES := 9
const STANDING := 0

## Which frames of the stride a foot lands on: two, half a cycle apart, because
## he has two feet.
const FOOTFALLS := [3, 7]

## How fast he breathes standing still, in radians a second.
##
## The walk sheet has no idle frame and the character used to freeze solid the
## instant you let go of the key, which is the stiffest thing on the screen - more
## than the cycle itself, because a still image reads as a bug and a plain cycle
## only reads as plain. One pixel up and down is enough to fix it and costs no art.
@export var breath := 2.1

## The eight ways he can face, clockwise from east - which is also the order of
## the walk sheet's rows, one heading per row.
##
## Eight rows and no mirroring. There used to be three, with the side row flipped
## for left, and the diagonals are why that stopped: a diagonal mirrored is the
## hide slung over the other shoulder, the same reason the front and back were
## never flipped. Every direction is drawn, so none has to be borrowed.
##
## Clockwise is load-bearing. Turning is adding or taking one, modulo eight, and
## the angle of the input divided by an eighth of a turn *is* the heading,
## because Godot's y points down the screen and so its angles already run
## clockwise from east.
const EAST := 0
const SOUTH_EAST := 1
const SOUTH := 2
const SOUTH_WEST := 3
const WEST := 4
const NORTH_WEST := 5
const NORTH := 6
const NORTH_EAST := 7
const HEADINGS := 8

## The eleven actions: three bare-handed, five with a tool in his hands, and
## three that are not blows at all. Tilling came late and so is near the end:
## breaking ground used to borrow the crouch from sowing, which is a man pushing
## in a seed with his thumb, and the hoe is a tool you swing. Straining is him
## bent double with a full load, wiping his brow: what reaching for one more
## log does when he cannot carry another. Waking is last, and is the sleeping
## played backwards, so it is the one with no rows of its own.
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5
const REST := 6
const WAIT := 7
const TILL := 8
const STRAIN := 9
## Getting up off the ground on the first morning. It has no rows of its own:
## see `plays`.
const WAKE := 10

## The sheet every action is drawn on, from PixelLab through `pixellab.py
## actions`: nine frames across, and down it eight rows per action, one per
## heading in the same clockwise order as the walk - so an action's row is its
## number times eight plus where he is facing, and nothing is ever flipped. The
## three sheets there used to be were drawn sideways only and mirrored for the
## left; PixelLab drew every action from all eight sides, which is what lets him
## swing at a tree that is above him and be seen to. The three tool blows - axe,
## pick, hoe - are animated from the character holding that tool, the same one
## he walks with, so the tool he swings is the tool he carries; asked of the
## bare-handed character, each blow drew a tool of its own.
const FRAMES := 9

## No hold: the action ends on the last frame of its last loop.
const NO_HOLD := 0

## Everything an action differs in.
##
## `fps` is how fast it plays, `from` the first frame of its row that is played,
## `loops` how many times those frames repeat, `holds` how long the last frame
## stays up after that, `lands` which frame is the one that counts, and `then`
## what it runs into when it is over.
##
## `lands` was the same for every blow when every row was four frames - the
## third. PixelLab's are nine and each one is paced its own way: the fists are
## up by the third frame and come down on the sixth, the axe is lifted for five and
## bites on the seventh, the pick on the fifth. So it is a column, read off the frames, and it is
## the frame the hands or the blade **arrive** rather than the one they start
## down on, because that is the frame the chip should fly off.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is him standing with the rod out, so it repeats - from the
## fourth frame, because the first three are him lifting the rod into place, and
## repeating those would have him put it down and pick it up again. Lying down to
## sleep is nine frames of *going* to sleep, played once, and then the last one,
## a man asleep, held.
##
## A `lands` of `FRAMES`, one past the last, is "when it is over": the three slow
## ones count at the end, not in the middle.
##
## `then` is what turns a cast into a cast followed by a wait - one action as far
## as everything else is concerned, because exactly one `action_hit` still comes
## out of it.
##
## Three columns only the waking needs, and so optional: `plays` is another
## action's rows to borrow, `backwards` runs them from the last frame to the first,
## and `lead` holds that first frame before anything moves. Waking up is lying
## down to sleep in reverse, from a man asleep to a man standing, and the
## sleeping lasts a moment first, so you see him lying there before he stirs.
const ACTIONS := {
	SWING: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PICK: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PLANT: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	CHOP: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},
	MINE: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	CAST: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": WAIT},
	REST: {"fps": 6.0, "from": 0, "loops": 1, "holds": 6,
		"lands": FRAMES, "then": -1},
	WAIT: {"fps": 6.0, "from": 3, "loops": 2, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	TILL: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	STRAIN: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	WAKE: {"fps": 6.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1, "plays": REST, "backwards": true, "lead": 9},
}

## Not doing anything in particular. Also what a tool with no gesture of its own
## puts in `Toolkit.KINDS[…]["acts"]`, and what `ACTIONS[…]["then"]` holds for an
## action that runs into nothing.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

## What he has in his hands as he walks: a `Toolkit` kind, or `Toolkit.NONE`.
## Set from `main.gd`, which is the one that knows. The walk sheet is six walks
## stacked - bare hands, then each tool in `Toolkit.KINDS` order - so this plus
## one is which block of eight rows he walks in, the same arithmetic the actions
## already use, and a sixth tool is eight more rows and nothing here.
var holding := -1

## How many walks that sheet stacks: bare hands and the five tools.
const WALKS := 6

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act
@onready var _rod: Rod = $Rod

## Somewhere he is walking to by himself, or `NOWHERE`. While he is, the keys do
## nothing: building a house is a walk round it that the game takes for you.
const NOWHERE := Vector2.INF
var _goal := NOWHERE
## How much faster than his own pace he goes there.
var _hurry := 1.0

var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1
var _action := NONE
var _action_time := 0.0
var _landed := false
## Where he is facing on screen, where the keys want him to face, and the last
## way he turned sideways. Three, because they answer three questions. `_want`
## jumps the moment the keys change and `_heading` follows it an eighth at a time.
## `_facing_left` is the last heading that had any left or right in it, which is
## what a diagonal counts as when it has to name a cell.
var _heading := SOUTH
var _want := SOUTH
var _turn_time := 0.0
var _facing_left := false


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	if _goal != NOWHERE:
		pace *= _hurry
		# Straight there, through whatever is in the way: the way round a house
		# is clear by the time there is a house, and a walk the game takes for
		# you must not be able to get stuck on a tree.
		var way := _goal - position
		if way.length() <= pace * delta:
			position = _goal
			_goal = NOWHERE
			input = Vector2.ZERO
			got_there = true
		else:
			input = way.normalized()
			position += input * pace * delta
	else:
		velocity = input * pace
		move_and_slide()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite - which is the same reason the game is
		# set to integer scaling in the first place.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		_walk.frame = _walk_row() * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step
	# Last, so that whoever was waiting can start an action straight away without
	# this frame's walking drawing over it.
	if got_there:
		arrived.emit()


## Walks him to a point in the world on his own, `hurry` times his usual pace -
## the cycle speeds up with it, so his feet still land; `arrived` says when he is
## there.
func walk_to(point: Vector2, hurry := 1.0) -> void:
	_goal = point
	_hurry = hurry


## Whether the game is walking him somewhere, which is also whether the keys are
## his.
func walking_to() -> bool:
	return _goal != NOWHERE


## Starts a one-shot action, or returns false if one is already playing.
##
## That refusal does two jobs. Every action that starts runs to the end and emits
## exactly one `action_hit` - counting whatever it runs into as part of itself -
## so whoever waits on it is never left hanging; and chopping cannot be sped up by
## hammering the key, because the animation is what sets the pace.
func act(action: int) -> bool:
	if _action != NONE:
		return false
	_begin(action)
	return true


## How long an action will take, in seconds, chain and all. `main.gd` asks so that
## the screen can start fading at the moment he actually falls asleep instead of
## at the moment he sits down.
static func length_of(action: int) -> float:
	var total := 0.0
	while action != NONE:
		var step: Dictionary = ACTIONS[action]
		total += ((FRAMES - step["from"]) * step["loops"] + step["holds"]
			+ step.get("lead", 0)) / step["fps"]
		action = step["then"]
	return total


func _begin(action: int) -> void:
	_action = action
	_breath_time = 0.0
	_walk.position.y = 0.0
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	_act.visible = true
	_act.frame = _frame_of(action, int(ACTIONS[action]["from"]))
	# The rod is in his hands for the two halves of fishing and nowhere else.
	# Behind him when he faces away, because then it is in front of him.
	_rod.visible = action == CAST or action == WAIT
	_rod.heading = _heading
	_rod.cast = 0.0 if action == CAST else 1.0
	move_child(_rod, 0 if _heading in Rod.AWAY else -1)


## Which row of the walk sheet: the block for what is in his hands, then the
## heading.
func _walk_row() -> int:
	return (holding + 1) * HEADINGS + _heading


## Where an action starts on the sheet: its block of eight - or the block of the
## action it borrows - then the heading.
func _row_of(action: int) -> int:
	return int(ACTIONS[action].get("plays", action)) * HEADINGS + _heading


## The sheet frame for the `index`th frame of an action's row, the other way
## round for one played backwards.
func _frame_of(action: int, index: int) -> int:
	if ACTIONS[action].get("backwards", false):
		index = FRAMES - 1 - index
	return _row_of(action) * FRAMES + index


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := maxi(0, int(_action_time) - int(step.get("lead", 0)))
	var first: int = step["from"]
	var length: int = FRAMES - first
	var playing: int = length * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - length + int(step["lands"]) - first:
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_act.visible = false
		_rod.visible = false
		_walk.visible = true
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		return

	if _action == CAST:
		_rod.cast = minf(_action_time / (FRAMES - first), 1.0)

	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_act.frame = _frame_of(_action, first + mini(frame, playing - 1) % length)


## Which way he is looking, as a step to the next cell.
##
## This is what a solid tree made necessary. The active cell used to be the one
## under his feet, full stop, and that worked because you could stand in
## everything; you cannot stand in a tree any more, so the thing he is about to
## work is the cell he is **facing**.
##
## A diagonal counts as sideways. It has to count as something, because a cell
## has four sides and not eight - and sideways is what the actions used to be
## drawn as, so it is what everything that was learned about felling was learned
## with. It also means he cannot fell a tree he is only touching at the corner.
## The actions are drawn diagonally now, so facing down and to the right he
## swings down and to the right, at the tree on his right: near enough that the
## blow still reads as landing on it.
func facing_step() -> Vector2i:
	if _heading == SOUTH:
		return Vector2i.DOWN
	if _heading == NORTH:
		return Vector2i.UP
	return Vector2i.LEFT if _facing_left else Vector2i.RIGHT


## Which of the eight ways he faces, for a saved game.
func heading() -> int:
	return _heading


## Where the float should land, in the world. Asked for before a cast, because
## where the water is is `main.gd`'s to know.
func fish_at(point: Vector2) -> void:
	_rod.target = (point - global_position).round()


## How far round from straight ahead something can be and still count as in
## front of him, as a dot product: -0.2 is a little past side on. What the action
## key reaches (`main.gd`'s `_target`) and who it talks to (`Village.ahead`).
const AHEAD := -0.2


## Which of the eight headings a direction on screen is closest to. Everybody's
## sprite rows are in this order - him, the villagers, the animals - so it is the
## one sum all of them do.
static func heading_of(way: Vector2) -> int:
	return wrapi(roundi(way.angle() / (TAU / HEADINGS)), 0, HEADINGS)


## The direction he is facing, as a unit vector.
func facing() -> Vector2:
	return Vector2.from_angle(_heading * TAU / HEADINGS)


## Turns him at once to face a direction on screen, for the things he does at
## something rather than where the keys point: casting at a shoal. Both where he
## faces and where he wants to, or `_turn` would swing him straight back.
func face(toward: Vector2) -> void:
	if toward == Vector2.ZERO:
		return
	_heading = heading_of(toward)
	_want = _heading
	if toward.x != 0.0:
		_facing_left = toward.x < 0.0


## Brings the heading one eighth of a turn closer to where the keys point.
##
## The first eighth is immediate and each one after it waits `turn_step`, so a
## small correction costs nothing and only a real about-face is seen to happen.
## A half turn has two ways round and takes the one past the camera: from east to
## west he turns to face you on the way, rather than showing you his back.
func _turn(delta: float) -> void:
	if _heading == _want:
		_turn_time = 0.0
		return
	_turn_time -= delta
	if _turn_time > 0.0:
		return
	_turn_time = turn_step
	var ahead := posmod(_want - _heading, HEADINGS)
	var way := 1 if ahead * 2 < HEADINGS else -1
	if ahead * 2 == HEADINGS:
		way = 1 if posmod(SOUTH - _heading, HEADINGS) * 2 < HEADINGS else -1
	_heading = posmod(_heading + way, HEADINGS)
	if _heading in [SOUTH_WEST, WEST, NORTH_WEST]:
		_facing_left = true
	elif _heading in [SOUTH_EAST, EAST, NORTH_EAST]:
		_facing_left = false


func _unhandled_input(event: InputEvent) -> void:
	if walking_to():
		return
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`scripts/villager.gd`**

```gdscript
class_name Villager
extends Node2D

## One of the twenty, wandering around where they live.
##
## Mounted exactly like the player - eight frames across, one row per heading
## down in `Player`'s clockwise order, feet on the node - because the sheets come
## out of the same PixelLab export, at the same 48-pixel canvas, as his. They are
## the same people as him, so they are the same size as him. What it does *not*
## share is the player's way of moving: a villager walks one whole cell at a time
## and only ever into a cell it has asked about, so it needs no physics of its
## own. It does have a body - `Body`, a disc at the feet like his - so that you
## walk round people rather than through them; it is a `StaticBody2D` carried
## along by the node, which is all it takes for him to bump into it. What stops
## it shoving you is the question it asks before each step: `can_stand` is false
## on the cell you are in.
##
## The wander is the one thing in this game that is *not* derived from the cell
## it happens in. Everything `World` knows is a function so it can be forgotten
## and asked again; this is forgotten and not asked again, and that is fine,
## because nothing later has to agree with where somebody was standing. What it
## buys is that twenty villagers do not step in time with each other, which they
## would if their wander came out of the same seeded roll their homes do.

## Which frame of each row they stand on: the first, as for the player, because
## they walk on the same PixelLab template and it starts every direction at rest.
const STANDING := Player.STANDING

## A foot has come down: frames 2 and 6 of PixelLab's eight-frame walking
## template, which every villager is drawn with - the widest stride, half a
## cycle apart.
signal stepped
const FOOTFALLS := [2, 6]

## They have finished saying what they were saying (`say`).
signal finished_speaking

## A step goes to one of the four cells beside them, `World.SIDES`. Diagonals
## are left out on purpose: a villager that can move diagonally cuts corners round
## a pond, and the whole reason this never needs a path is that every step is one
## cell it has checked.

## Slower than the player, and not by a little. They are not going anywhere, and
## anything close to his pace reads as twenty people with an errand.
@export var pace := 20.0
@export var walk_fps := 7.0
@export var breath := 1.7

## How long they stand about, once they have stopped.
@export var rest_min := 0.8
@export var rest_max := 3.5

## How often a step ends in standing still rather than another step, as a
## percentage. Low enough that they do get somewhere, high enough that they are
## not pacing.
const SETTLES := 45

var who := 0
var home := Vector2i.ZERO
## `main.gd`'s `_walkable`. Handed in rather than reached for, because whether a
## cell can be stood in depends on what the player has done to it - the planks
## over the river, the tree he felled - and that is `main.gd`'s to know.
var can_stand := Callable()

## Where they are spending this part of the day and how far they stray from it,
## from their `Routine`. Set before adding the node; home and their own `roam`
## if nobody says otherwise.
var anchor := Vector2i.ZERO
var reach := 0

## How far round a straight line a path may look before giving up, in cells: the
## search is a box round the two ends grown by this much, so it is bounded, and a
## place across the river with no ford inside that box is a place they do not go.
const DETOUR := 12

## How long they wait for whoever is standing in their way before looking for
## another way round, in seconds.
const BLOCKED := 1.5

## The cells still to walk to get to `anchor`, nearest first.
var _path: Array[Vector2i] = []

@onready var _sprite: Sprite2D = $Walk
var _speech: Speech

var _cell := Vector2i.ZERO
var _row := Player.SOUTH
var _rest := 0.0
var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1


func _ready() -> void:
	_sprite.texture = Folk.sheet_of(who)
	# Feet on the node. Measured from the sheet rather than written in the scene,
	# because PixelLab cuts each person's cell to what they reach - a broad man is
	# a taller cell than a slight woman - and the cell's bottom edge is the floor.
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_cell = Grid.world_to_cell(position)
	if reach == 0 and anchor == Vector2i.ZERO:
		anchor = home
		reach = Folk.KINDS[who]["roam"]
	_rest = randf_range(rest_min, rest_max)
	# Staggered on purpose: without it every villager in a village starts its
	# first step on the same frame and the place looks mechanical for as long as
	# it takes them to drift apart.
	_walk_time = randf() * _sprite.hframes
	_face(Player.SOUTH)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)


func _process(delta: float) -> void:
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		_stand(delta)
		return
	position = position.move_toward(goal, pace * delta)
	_walk_time += delta * walk_fps
	var step := int(_walk_time) % _sprite.hframes
	_sprite.frame = _row * _sprite.hframes + step
	if step != _last_step and step in FOOTFALLS:
		stepped.emit()
	_last_step = step
	_sprite.position.y = 0.0


## Standing still: breathe, and after a while decide where to go next.
func _stand(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	_sprite.frame = _row * _sprite.hframes + STANDING
	_breath_time += delta
	# A whole pixel or none, for the same reason the player's breath is: at this
	# scale half a pixel is not a smaller movement, it is a blurred sprite.
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	if not _path.is_empty():
		# Someone in the way - you, usually. Wait for the cell to clear, and if
		# it does not, look for another way round - unless it is the last step,
		# where there is no way round: then they wait for you to move. They used
		# to walk into you there, because the goal is exempt from `_find`'s check.
		if can_stand.is_valid() and not can_stand.call(_path[0]):
			_rest -= delta
			if _rest <= -BLOCKED and _path.size() > 1:
				_rest = 0.0
				_path = _find(_cell, anchor)
			return
		_step_to(_path.pop_front())
		return
	_rest -= delta
	if _rest <= 0.0:
		_pick()


## Sends them somewhere for the next part of the day, to wander `stray` cells
## round it once they get there. Walked, cell by cell, along a path found now; if
## there is none they stay where they are, which is better than walking into the
## river.
func go(to: Vector2i, stray: int) -> void:
	anchor = to
	reach = stray
	_path = _find(_cell, to)


## A shortest path of four-way steps through cells they can stand on, inside the
## box `DETOUR` allows, without the start; empty if there is none or they are
## there already.
func _find(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if from == to:
		return found
	var box := Rect2i(from, Vector2i.ZERO).expand(to).grow(DETOUR)
	box.size += Vector2i.ONE
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if at == to:
			while at != from:
				found.push_front(at)
				at = came[at]
			return found
		for step: Vector2i in World.SIDES:
			var next: Vector2i = at + step
			if came.has(next) or not box.has_point(next):
				continue
			if can_stand.is_valid() and not can_stand.call(next) and next != to:
				continue
			came[next] = at
			queue.append(next)
	return found


func _step_to(next: Vector2i) -> void:
	var step := next - _cell
	_cell = next
	_rest = 0.0
	_breath_time = 0.0
	_row = Player.heading_of(Vector2(step))


## Where to put a foot next, or nowhere.
##
## One cell, one of four, and only if it is somewhere a person can stand and
## still within `reach` of where they are spending the day. Shuffled rather than scanned in order, or every
## villager blocked on its east side would walk south for ever.
func _pick() -> void:
	_rest = randf_range(rest_min, rest_max)
	if randi() % 100 < SETTLES:
		return
	var ways := World.SIDES.duplicate()
	ways.shuffle()
	for step: Vector2i in ways:
		var next: Vector2i = _cell + step
		if maxi(absi(next.x - anchor.x), absi(next.y - anchor.y)) > reach:
			continue
		if can_stand.is_valid() and not can_stand.call(next):
			continue
		# The heading is the angle of the step, exactly as it is for the player:
		# east, south, west and north are rows 0, 2, 4 and 6. Every direction is
		# drawn, so nothing is mirrored.
		_step_to(next)
		return
	# Boxed in on all four sides. Stand still and try again in a moment rather
	# than shoving at whatever it is: this is the case where a felled tree has
	# not grown back yet and the way out will open on its own.


## Brightens them while the action key would talk to them, the way a prop is lit
## when it would work it.
func highlight(on: bool) -> void:
	_sprite.modulate = Color(1.3, 1.3, 1.25) if on else Color.WHITE


## Says these rows of pictures over their head, one after another.
func say(lines: Array) -> void:
	_speech.say(lines)


## Whether they have got where they were going and are standing there.
func settled() -> bool:
	return _path.is_empty() and position.is_equal_approx(Grid.cell_to_world(_cell))


## Turns to face a cell, as you do to somebody you are talking to.
func look_at_cell(cell: Vector2i) -> void:
	if cell == _cell:
		return
	_face(Player.heading_of(Vector2(cell - _cell)))
	_rest = maxf(_rest, rest_max)


func _face(row: int) -> void:
	_row = row
	_sprite.frame = _row * _sprite.hframes + STANDING

```

**`scripts/critter.gd`**

```gdscript
class_name Critter
extends Node2D

## A small animal that lives somewhere and runs off when you come near.
##
## Where they live is the world's to say, like everything else growing on it:
## `World.critter_at` answers which animal has its home on a cell, from a roll
## and the zone, without being asked first. `main.gd` brings them into being
## with the live square and lets them go with it, the way it does the props, and
## keeps the one thing the world cannot know - that this one has already run off
## today - in `_fled`.
##
## They are a row each in `KINDS`, the same as every other variant here. A rabbit
## sits in the open, nibbling and looking about, and when you get within `SCARE`
## it is off in fits and starts: a hop, a look round, a hop a different way,
## always more or less away from you, until it is off the edge of the screen. A squirrel lives beside a tree
## (`World.refuge`), and bolts *up* it: it runs to the trunk and vanishes into the
## canopy, which is where squirrels go. If the tree has been felled since, it
## runs off like a rabbit.
##
## Neither has a body. You cannot catch one, and an animal that stopped you was
## an animal you would walk round, which is the opposite of what it is for.

signal fled

const NONE := -1
const RABBIT := 0
const SQUIRREL := 1

## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second while its feet are off the ground; `climbs` whether it heads for its
## tree. `sheet` is a PixelLab character at 32 pixels, `pixellab.py <export>
## rotations,<move> ...`: eight rows of it standing, one per heading in
## `Player`'s order, then eight rows of the move. `air` is the part of each pass
## of the move it is airborne for, which is the only part it travels in: the
## rabbit's is a `v3` hop drawn whole - it gathers itself, leaps and sits back up
## - so it goes nowhere while crouching or settling; the squirrel's is a gallop,
## off the ground throughout.
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 230.0, "climbs": false, "air": Vector2(0.25, 0.75),
		"lift": 9.0, "sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true, "air": Vector2(0.0, 1.0),
		"lift": 4.0, "sheet": preload("res://assets/critter_squirrel.png")},
}

## How long the move is: the sheets' width, in frames, and how fast it plays.
## One pass of the eight is one bound, so a rabbit's spurt (`HOP`) is exactly
## one: gather, push off, fly, land, sit up.
const FRAMES := 8
const RUN_FPS := 14.0
## How high a bound lifts it off the ground is `lift` in the row, in pixels, over
## the airborne part of the bound. The drawing stretches it out, but seen from
## above a body that rises looks like one that moved up the screen; what says
## *off the ground* is the shadow (`SHADOW`) staying put underneath, and shrinking.
const SHADOW := Vector2(7.0, 2.5)
const SHADOW_TINT := Color(0.0, 0.0, 0.0, 0.22)
## How long the squash on touching down lasts, and how flat it goes. The landing
## is drawn, so this only adds the weight.
const LAND := 0.1
const SQUASH := Vector2(1.12, 0.88)
## How close you can get before it goes, in pixels.
const SCARE := 104.0
## A rabbit does not sprint off, it goes in spurts: a `HOP`-second bound,
## then a sit of somewhere in `PAUSE`, then the next spurt `SWERVE` radians
## either side of straight away from you. It keeps that up until it is off the
## screen, and is let go there; `BOLT` is the longest it is given to manage it,
## after which it fades where it is, and `FADE` is how long that takes. A squirrel
## running for its tree makes one dash of it.
const HOP := FRAMES / RUN_FPS
const PAUSE := Vector2(0.15, 0.5)
const SWERVE := 1.1
const BOLT := 20.0
const FADE := 0.25
## How far past the edge of the screen it has to be before it counts as gone.
const OFFSTAGE := 24.0
## How long, in game seconds, before one that ran off is back at home.
const HIDES := Clock.DAY * 0.5
## How long between looking round, sitting still.
const FIDGET := Vector2(1.5, 4.0)

var kind := RABBIT
## Where it lives, and the trunk it runs up, if it has one (`Vector2.INF` if not).
var home := Vector2i.ZERO
var refuge := Vector2.INF
## What it is afraid of. Read, never touched.
var watch: Node2D

var _sprite: Sprite2D
var _heading := Player.SOUTH
var _running := false
var _away := Vector2.ZERO
var _run_time := 0.0
var _fidget := 0.0
## How long is left of this spurt, or (below zero) of the sit after it.
var _spurt := 0.0
var _sit := 0.0
## How far through the current bound it is, 0 to 1.
var _stride := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = KINDS[kind]["sheet"]
	_sprite.hframes = FRAMES
	_sprite.vframes = Player.HEADINGS * 2
	# Standing on its feet, which are at the bottom of the cell.
	_sprite.offset.y = -_sprite.texture.get_height() / (Player.HEADINGS * 2.0) * 0.5
	add_child(_sprite)
	_heading = World.roll(home, 4001) % Player.HEADINGS
	_fidget = randf_range(FIDGET.x, FIDGET.y)
	_show()


func _process(delta: float) -> void:
	if _running:
		_run(delta)
		return
	if watch and watch.position.distance_to(position) < SCARE:
		_bolt()
		return
	# Sitting: now and then it turns to look somewhere else.
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(FIDGET.x, FIDGET.y)
		_heading = posmod(_heading + (1 if randf() < 0.5 else -1), Player.HEADINGS)
		_show()


## Off it goes: up its tree if it has one still standing, or else on the first
## hop away from you.
func _bolt() -> void:
	_running = true
	if refuge != Vector2.INF:
		_head((refuge - position).normalized())
		_spurt = INF
	else:
		_hop()


## The next spurt: away from wherever you are now, give or take `SWERVE`.
func _hop() -> void:
	var away := position - watch.position if watch else Vector2.RIGHT
	_head(away.normalized().rotated(randf_range(-SWERVE, SWERVE)))
	_spurt = HOP
	_sit = randf_range(PAUSE.x, PAUSE.y)
	_stride = 0.0


func _head(way: Vector2) -> void:
	_away = way
	_heading = Player.heading_of(_away)
	_show()


func _run(delta: float) -> void:
	_run_time += delta
	_spurt -= delta
	if _spurt <= 0.0:
		# Sitting between spurts, looking. You coming closer cuts it short.
		if _spurt <= -_sit \
				or (watch and watch.position.distance_to(position) < SCARE * 0.5):
			_hop()
		_sprite.frame_coords = Vector2i(0, _heading)
		_sprite.position.y = 0.0
	elif _aloft():
		var next: Vector2 = position + _away * KINDS[kind]["speed"] * delta
		# Into the water is the one way it will not go: it turns along the bank,
		# and the clock keeps running, so one cornered on a spit of sand still goes.
		if refuge == Vector2.INF and not World.walkable(Grid.world_to_cell(next)):
			_head(_away.rotated(PI * 0.5 * (1.0 if randf() < 0.5 else -1.0)))
		else:
			position = next
		_show()
	else:
		_show()
	var there := refuge != Vector2.INF and position.distance_to(refuge) < 6.0
	if refuge == Vector2.INF and _offstage():
		set_process(false)
		fled.emit()
		queue_free()
	elif there or _run_time >= BOLT:
		set_process(false)
		var fade := create_tween()
		if there:
			# Up the trunk: it rises as it goes.
			fade.parallel().tween_property(_sprite, "position:y", -22.0, FADE)
		fade.parallel().tween_property(self, "modulate:a", 0.0, FADE)
		await fade.finished
		fled.emit()
		queue_free()


## Whether it is out of the picture: past the edge of what the camera shows.
func _offstage() -> bool:
	var seen := get_viewport().get_canvas_transform().affine_inverse() \
		* get_viewport().get_visible_rect()
	return not seen.grow(OFFSTAGE).has_point(position)


## Feet down: a moment squashed flat, then back up to its own shape. Scaled
## round the feet, which are the sprite's bottom edge, so it squats rather than
## sinking into the ground.
func _land() -> void:
	_sprite.position.y = 0.0
	var squat := create_tween()
	squat.tween_property(_sprite, "scale", Vector2.ONE, LAND).from(SQUASH)


## How far through the current bound it is, 0 to 1: a spurt is one bound start
## to end, a dash to a tree is bound after bound.
func _bound() -> float:
	return 1.0 - _spurt / HOP if _spurt != INF else fmod(_run_time / HOP, 1.0)


## Where in the airborne part of the bound it is, 0 to 1, or -1 on the ground.
func _flight(bound: float) -> float:
	var air: Vector2 = KINDS[kind]["air"]
	if not _running or _spurt <= 0.0 or bound < air.x or bound >= air.y:
		return -1.0
	return (bound - air.x) / (air.y - air.x)


func _aloft() -> bool:
	return _flight(_bound()) >= 0.0


func _show() -> void:
	if not _running:
		_sprite.frame_coords = Vector2i(0, _heading)
		return
	var bound := _bound()
	var air: Vector2 = KINDS[kind]["air"]
	# Feet down: the moment the airborne part ends, or a gallop wraps round.
	if (_stride < air.y and bound >= air.y) or bound < _stride:
		_land()
	_stride = bound
	_sprite.frame_coords = Vector2i(mini(int(bound * FRAMES), FRAMES - 1),
		Player.HEADINGS + _heading)
	var flight := _flight(bound)
	_sprite.position.y = -roundf(sin(maxf(flight, 0.0) * PI) * KINDS[kind]["lift"])
	queue_redraw()


## Its shadow, which stays on the ground when it leaves it, and shrinks.
func _draw() -> void:
	var high: float = -_sprite.position.y / KINDS[kind]["lift"] if _sprite else 0.0
	var size := SHADOW * (1.0 - 0.3 * high)
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x, Color(SHADOW_TINT, SHADOW_TINT.a * (1.0 - 0.4 * high)))
```

**`scripts/harvestable.gd`**

```gdscript
class_name Harvestable
extends Node2D

## Anything in the field you can work on: trees and ore that take several hits,
## loose wood and stones you just pick up, and bushes you strip of herbs.
##
## The six of them behave the same way - take a hit, maybe hand something over,
## maybe turn into something else - so one script and one table covers them all.
## What each looks like is `LOOKS`: a row of props.png each, several to a kind,
## and most of them moving.

## Emitted when a hit hands something over.
signal gathered(resource: StringName, amount: int)
## Emitted when it turns into something else - a tree into a log, a stripped bush
## back into a bush. The world is a function of the cell, so it can say what
## *should* be standing here but not what you have already done to it: this is how
## `main.gd` gets to write that down, and it is why walking away from a felled
## tree and coming back does not find it standing again.
signal became(kind: int)
## Emitted when there is nothing left and the node is about to go away.
signal emptied

const TREE := 0
const WOOD := 1
const ORE := 2
const STONE := 3
const BUSH := 4
const PICKED_BUSH := 5
## What a felled tree leaves: its own foot, cut flat. A kind of its own rather
## than a look of `WOOD`, because a loose log in the grass and the stump of the
## tree you just felled are not the same picture - the stump is that tree's
## roots, and which tree it was is the cell's `look`, which both share.
const STUMP := 6

## What a kind turns into when it has nothing left to turn into.
const GONE := -1

## Everything the five differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what the last hit hands over, `becomes` what
## it leaves behind, `after` how long that takes to happen on its own - in the
## clock's seconds, and counted by `main.gd`, see `_regrow` - and `solid` whether
## you can walk through it.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And the six
## situations need only two animations: you swing at what is standing and stoop
## for what is lying about.
##
## **A felled tree pays twice**, and that is where most of the wood in the game
## comes from: the last blow hands over three, and the log it leaves is worth two
## more. Putting the bulk of it on the *tree* rather than on the log is what keeps
## a stray log lying in the grass worth picking up without making it the best
## source of timber in the world - which is what raising the log's own yield would
## have done, since the tree and the log are the same kind.
##
## `looks` is which rows of `LOOKS` it can be drawn as, and the cell picks one, so
## a wood is three kinds of tree without being three kinds of thing. A felled tree
## is a stump, and its `looks` are in the same order as the tree's - broadleaf,
## pine, oak - so the same `look` that chose the tree chooses its stump: the roots
## you were looking at a moment ago, sawn off. They are not drawn apart from the
## trees but cut out of them: each tree's first frame with everything above the
## trunk cleared, and only the sawn top asked of PixelLab, so every root is the
## tree's own pixel for pixel. A pile of logs lying about is `WOOD`.
##
## `chips` is what flies off each blow - a `Puff` row - and is wood off a trunk and
## grit off a rock, because a blow you can only hear is half a blow.
##
## `solid` is only true for the two things that take several blows, and that is
## not arbitrary either: those are the two that are **drawn standing up**. You can
## see that a tree occupies space, so being stopped by it is what you expect;
## being stopped by a stone lying flat on the ground is not.
##
## `girth` is how much of it stops you, as a radius in pixels round its base: the
## trunk, not the canopy, and the foot of the rock. It used to be the whole cell
## and a margin, which made a wood a wall - two trees side by side were one long
## box you could not slip between, when what the picture shows is two trunks with
## room for a man between them. Zero for everything you walk over.
const KINDS := {
	TREE: {"hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"wood", "amount": 3, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [0, 1, 2], "chips": Puff.WOOD},
	WOOD: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 2, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [4], "chips": Puff.NONE},
	ORE: {"hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"stone", "amount": 3, "becomes": STONE, "after": 0.0,
		"solid": true, "girth": 11.0, "looks": [5], "chips": Puff.STONE},
	STONE: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"stone", "amount": 2, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [6], "chips": Puff.NONE},
	BUSH: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [7], "chips": Puff.NONE},
	PICKED_BUSH: {"hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	STUMP: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 2, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [3, 9, 10], "chips": Puff.NONE},
}

## The rows of `props.png`, from PixelLab through `pixellab.py objects`, and what
## is in each, left to right. `idle` loops for as long as it stands there, `hit`
## plays once each time it is worked, and `fall` plays once when the last blow
## lands - on top of whatever it leaves behind, so the tree goes down over its own
## stump rather than vanishing and leaving one. A row with one idle frame is a
## picture that does not move. The numbers are the ones the script prints.
##
## `worn` is how many pictures of it being worn down follow those, each a still:
## the boulder cracks, splits and crumbles a blow at a time instead of shaking
## four times and turning into stones on the fifth. They are PixelLab *states* of
## the boulder, each asked of the one before, so they stay the same rock. The
## stages are spread evenly over its `hits`, and the last blow still leaves the
## kind's remains.
##
## The stripped grass is a picture of its own, a low ring of stubble, and it does
## not move: there is nothing left on it for the wind to catch. PixelLab was
## asked for it twice - the first time it drew the whole clump again in green -
## and also for the stubble growing back, which came out as stubble shuffling in
## place and is not used: the clump springing back a day later says it well
## enough.
const LOOKS := [
	{"idle": 9, "hit": 9, "fall": 9},  # broadleaf
	{"idle": 9, "hit": 9, "fall": 9},  # pine
	{"idle": 9, "hit": 9, "fall": 9},  # oak
	{"idle": 1, "hit": 0, "fall": 0},  # broadleaf stump
	{"idle": 1, "hit": 0, "fall": 0},  # logs
	{"idle": 1, "hit": 9, "fall": 0, "worn": 3},  # boulder, cracked, split, crumbled
	{"idle": 1, "hit": 0, "fall": 0},  # stones
	{"idle": 9, "hit": 0, "fall": 0},  # grass in seed
	{"idle": 1, "hit": 0, "fall": 0},  # stubble
	{"idle": 1, "hit": 0, "fall": 0},  # pine stump
	{"idle": 1, "hit": 0, "fall": 0},  # oak stump
]

## How fast each of the three plays. The idle is slow because it is wind, and a
## wood that sways at walking pace looks like it is in a gale; the blow is fast
## because it has to finish before the next one lands.
const IDLE_FPS := 7.0
const HIT_FPS := 20.0
const FALL_FPS := 12.0


## Whether a kind blocks the way. A free function because `main.gd` asks it about
## cells it has no node for - `_worked` remembers a kind, not a `Harvestable` -
## and `GONE` has to answer "no" without a row of its own.
static func blocks(kind: int) -> bool:
	return KINDS.get(kind, {}).get("solid", false)


## Whether a kind can be worked from the cell beside it rather than only from on
## top of it.
##
## Everything solid, because you cannot stand in it. And everything something
## solid leaves behind, because that is where you are standing when it appears:
## the last blow fells the tree or splits the boulder in the cell in front of you,
## and the logs or the stones it leaves were unreachable until you stepped onto
## them - there, highlighted for nobody, as if the work had not finished. Read off
## `becomes` rather than written down as a column of its own, so a new solid kind
## brings its remains along with it. Loose stones found lying about are the same
## kind, so they answer the same way, which is the point: what the boulder leaves
## is picked up like any stones you come across. Loose logs are not what a tree
## leaves - that is its stump - so they are picked up from on top, like a bush.
##
## Bushes are not, on purpose. They are everywhere, and anything reachable from
## beside you wins over what is in your hands - a hoe facing a bush would pick
## the bush instead of tilling where you stand.
static func reachable(kind: int) -> bool:
	if blocks(kind):
		return true
	for row: Dictionary in KINDS.values():
		if row["solid"] and row["becomes"] == kind:
			return true
	return false

## What a thing looks like when the action key is aimed at it, at the top and the
## bottom of its pulse.
##
## Warm rather than white: white washes the colour out of a sprite this small, and
## the point is to say "this one", not "this one, faded".
##
## And it pulses, because a steady tint on a tree in a wood full of trees is a
## tree that is slightly the wrong colour. The same reasoning the ripples on the
## water and the cross on the map were built on: at this size, movement is found
## before colour is.
const LIT := Color(1.55, 1.45, 1.10)
const LIT_LOW := Color(1.12, 1.08, 0.96)

## How long one breath of that pulse takes, one way.
const PULSE := 0.75

## Which of the six this one is. Set it before adding the node to the tree.
@export var kind := TREE
## Which of its kind's looks, as a number from 0 to 99 that is the cell's own -
## `main.gd` rolls it from the cell, so a tree you walk away from is the same tree
## when you come back. It also sets where in its sway it starts, so a wood does
## not move in step.
@export var look := 0

@onready var _sprite: Sprite2D = $Sprite2D

var _hits_left := 0
var _shake: Tween
var _pulse: Tween
var _veil: Tween
var _veiled := false
## Whether the last blow is still being played out. What it left is already there
## as far as `main.gd` knows, but hidden and not yet workable until it lands.
var _falling := false

## How see-through something gets while it stands between you and the camera.
## Enough to make him out through it, not so much that the tree stops being a tree.
const VEILED := 0.45
## How long it takes to fade either way. Quick, but not a cut: a canopy that blinks
## out the instant you step under it reads as a bug.
const VEIL_TIME := 0.18

## The sheet as pixels, so `covers` can ask whether a point of the drawing is
## actually drawn. One copy for every prop, read from the GPU texture the first time
## anybody asks, because every prop is cut from the same sheet.
static var _pixels: Image = null
var _row := 0
var _time := 0.0
## When the blow being played started, on `_time`, or below zero for none.
var _struck := -1.0


func _ready() -> void:
	_time = look / 100.0 * 9.0 / IDLE_FPS
	_take_shape()


## Only the rows that move ask for this, and a still one only while a blow plays:
## a forest is six hundred trees, and a stone does not need a clock.
func _process(delta: float) -> void:
	_time += delta
	var shape: Dictionary = LOOKS[_row]
	var first := _row * _sprite.hframes
	if _struck >= 0.0:
		var into := int((_time - _struck) * HIT_FPS)
		if into < shape["hit"]:
			_sprite.frame = first + shape["idle"] + into
			return
		_struck = -1.0
	_sprite.frame = _still()
	set_process(shape["idle"] > 1)


## The frame it stands on between blows: where it is in its idle, or, once it has
## been worked and its row draws wear, how worn it is.
func _still() -> int:
	var shape: Dictionary = LOOKS[_row]
	var first := _row * _sprite.hframes
	var stage := _wear()
	if stage > 0:
		return first + shape["idle"] + shape["hit"] + shape["fall"] + stage - 1
	return first + int(_time * IDLE_FPS) % int(shape["idle"])


## How worn it is, from 0 to its row's `worn`, by how many of its hits it has
## taken. With four hits and three stages each blow but the last is one stage.
func _wear() -> int:
	var worn: int = LOOKS[_row].get("worn", 0)
	var hits: int = KINDS[kind]["hits"]
	if worn == 0 or hits == 0:
		return 0
	return mini((hits - _hits_left) * (worn + 1) / hits, worn)


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## A tint on the sprite rather than an outline behind it: `modulate` multiplies,
## so lightening is the one thing it can do well and flattening to a silhouette is
## the one thing it cannot.
func highlight(on: bool) -> void:
	_pulse = glow(_sprite, _pulse, on)


## Lights a sprite with the pulse, or puts it back, and returns the pulse to keep
## (null when off) - stopping `old`, the one it had. A crop is lit the same way,
## and calls this rather than keeping a copy of the colours.
static func glow(sprite: CanvasItem, old: Tween, on: bool) -> Tween:
	if old:
		old.kill()
	if not on:
		sprite.modulate = Color.WHITE
		return null
	sprite.modulate = LIT
	var pulse := sprite.create_tween().set_loops()
	pulse.tween_property(sprite, "modulate", LIT_LOW, PULSE)
	pulse.tween_property(sprite, "modulate", LIT, PULSE)
	return pulse


## Whether this drawing, as it is right now, has paint at a point in the world.
## The picture rather than its cell, because a cell 96 wide round a pine 40 wide
## would fade the tree for walking past it.
func covers(point: Vector2) -> bool:
	if _pixels == null:
		_pixels = _sprite.texture.get_image()
	var size := Vector2(_sprite.texture.get_size()) / Vector2(_sprite.hframes, _sprite.vframes)
	var at := point - global_position - _sprite.position - _sprite.offset + size * 0.5
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return false
	var corner := Vector2(_sprite.frame % _sprite.hframes, _sprite.frame / _sprite.hframes) * size
	return _pixels.get_pixelv(Vector2i(corner + at)).a > 0.5


## Fades it so you can be seen through it, or brings it back. On the node rather
## than the sprite, so it multiplies with the highlight instead of fighting it.
func veil(on: bool) -> void:
	if on == _veiled:
		return
	_veiled = on
	if _veil:
		_veil.kill()
	_veil = create_tween()
	_veil.tween_property(self, "modulate:a", VEILED if on else 1.0, VEIL_TIME)


## Whether there is anything left to do here. Asked before charging for the
## effort, so a stripped bush is free to walk over and poke at.
func workable() -> bool:
	return _hits_left > 0 and not _falling


## Works this prop once. False if there is nothing left to do here.
func hit() -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_burst(KINDS[kind]["chips"])
	if _hits_left > 0:
		_flinch()
		return true

	var recipe: Dictionary = KINDS[kind]
	var was := _row
	if recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"])
	_become(recipe["becomes"])
	_fall(was, recipe["chips"])
	return true


func _take_shape() -> void:
	var looks: Array = KINDS[kind]["looks"]
	_row = looks[look % looks.size()]
	_sprite.frame = _row * _sprite.hframes
	_hits_left = KINDS[kind]["hits"]
	set_process(LOOKS[_row]["idle"] > 1)


## A blow that does not finish the job. Its own frames if it has any - the canopy
## jolts, chips fly off the rock - and a shove sideways if it has none, so a hit
## always reads as a hit. A worn rock plays its shudder only the first time:
## those frames are of the whole boulder, so after that it is the worn picture
## that takes the shove.
func _flinch() -> void:
	if LOOKS[_row]["hit"] == 0 or _wear() > 1:
		_sprite.frame = _still()
		_nudge()
		return
	_struck = _time
	set_process(true)


## The last blow, drawn as a copy of what was there going down. A copy, because
## the kind has already changed by now - `main.gd` needs to know what is there the
## moment the tree is felled, to take its wall down and write it into `_worked` -
## and the falling tree is something to watch, not something to hit.
##
## What it leaves stays hidden, and out of reach, until the copy has finished. The
## stump used to be there from the first frame with the tree still falling over
## it, which read as the remains arriving before the thing that left them had
## gone. A rock has no fall of its own: one that wears down has already crumbled
## by the last blow, so it goes straight to rubble in a second burst of grit; one
## that does not shakes a last time - its shudder stands in for a fall - and then
## it is rubble.
func _fall(row: int, chips: int) -> void:
	if LOOKS[row].get("worn", 0) > 0:
		_burst(chips)
		return
	var frames: int = LOOKS[row]["fall"]
	var from: int = LOOKS[row]["idle"] + LOOKS[row]["hit"]
	var fps := FALL_FPS
	if frames == 0:
		frames = LOOKS[row]["hit"]
		from = LOOKS[row]["idle"]
		fps = HIT_FPS
	if frames == 0 or not is_inside_tree():
		return
	if LOOKS[row]["fall"] > 0:
		_burst(Puff.LEAVES)
	var ghost := _sprite.duplicate() as Sprite2D
	ghost.modulate = Color.WHITE
	ghost.visible = true
	add_child(ghost)
	_sprite.visible = false
	_falling = true
	var first: int = row * _sprite.hframes + from
	var play := ghost.create_tween()
	play.tween_method(func(at: float) -> void: ghost.frame = first + int(at),
		0.0, frames - 0.01, frames / fps)
	play.tween_callback(func() -> void:
		ghost.queue_free()
		_sprite.visible = true
		_falling = false)


func _become(next: int) -> void:
	if next == GONE:
		emptied.emit()
		queue_free()
		return

	kind = next
	_take_shape()
	became.emit(kind)


## Turns into what this kind grows back as, on `main.gd`'s say-so. The prop does
## not keep the time itself: it is forgotten the moment you walk far enough away,
## and a wait kept on a node that is forgotten starts again every time you return.
func grow_back() -> void:
	_become(KINDS[kind]["becomes"])


## A burst at the foot of it, a little up so it comes off the thing and not the
## ground under it.
func _burst(what: int) -> void:
	if what == Puff.NONE or not is_inside_tree():
		return
	var puff := Puff.of(what)
	puff.position = Vector2(0.0, -6.0)
	add_child(puff)


func _nudge() -> void:
	# A shove sideways and back, so a hit that does not finish the job still
	# reads as a hit. Killing the previous one keeps fast taps from fighting
	# over the same property and leaving the sprite off-centre.
	if _shake:
		_shake.kill()
	_sprite.position.x = 0.0
	_shake = create_tween()
	_shake.tween_property(_sprite, "position:x", 2.0, 0.05)
	_shake.tween_property(_sprite, "position:x", 0.0, 0.10)
```

**`scripts/crop.gd`**

```gdscript
class_name Crop
extends Node2D

## What grows in a furrow: four crops, one scene and one table.
##
## They are the founder crops - wheat, barley, lentils and peas, the first four
## anybody sowed on purpose - and they differ in three numbers, so this is
## `Harvestable.KINDS` again with different columns. A kind's number is its *row*
## in crop.png, and a row is the sprout, the stalk and the ripe plant swaying, so
## a plant's frame is its kind's row plus how grown it is and there is nothing to
## keep in sync.
##
## **The grain is the seed.** You sow one and a ripe plant hands several back,
## which is how a field actually worked before anybody sold anything, and which
## saves the game a second set of counters: there is no "wheat seed" that is a
## different thing from "wheat". It is also the whole economy - a crop that gave
## back one would be a way to pass the time, and one that gives back four is a
## reason to clear ground.

## Emitted when the last stage is reached, so the field can say so without being
## asked every frame.
signal ripened

const TRIGO := 0
const CEBADA := 1
const LENTEJA := 2
const GUISANTE := 3

## No seed chosen. What `_sowing` holds before you have ever found one.
const NONE := -1

## How many stages of growth each crop is drawn in.
const STAGES := 3

## The ripe stage is not one picture but a sway, PixelLab's, of this many frames
## at this rate - which is what tells a field that is ready from one that is
## nearly ready at a glance, without a sparkle on top. Slower than the trees,
## because ears of grain are heavier than leaves, and it reads that way.
const SWAY := 9
const SWAY_FPS := 5.0

## Everything the four differ in: how many days it takes from sowing to ripe,
## and how many grains the ripe plant gives back for the one that went in.
##
## Fast and thin against slow and fat, which is the only decision a seed has to
## offer: barley is ready in two days, lentils take twice that and pay nearly
## double. Days of the game's clock (`Clock.DAY`), not seconds of yours: a field
## is something you come back to, and a night slept through is a night it grew.
## `name` is what the workshop calls it.
##
## `tint` is the colour of its grain in the quick bar, and it is a column here for
## the same reason `chart` is a column in `World.ZONES`: a crop you add is a row,
## and a crop with no colour is a slot you cannot tell from the one beside it.
## Four grains drawn in four colours rather than four tiny pictures, because at 22
## pixels the four plants are four green smudges - which is the same finding that
## put a word in the HUD instead of an icon.
const KINDS := {
	TRIGO: {"name": "Trigo", "days": 3.0, "gives": 3,
		"tint": Color(0.90, 0.74, 0.34)},
	CEBADA: {"name": "Cebada", "days": 2.0, "gives": 3,
		"tint": Color(0.82, 0.80, 0.56)},
	LENTEJA: {"name": "Lentejas", "days": 4.0, "gives": 5,
		"tint": Color(0.76, 0.45, 0.28)},
	GUISANTE: {"name": "Guisantes", "days": 3.5, "gives": 4,
		"tint": Color(0.54, 0.70, 0.36)},
}

## How many grains a slot draws, and where each sits in the box as a fraction of
## it. Three rather than one, because one grain reads as a bug and a little heap
## reads as a handful of seed - and they are placed by hand rather than on a line,
## for the same reason the campfire's stones are.
const GRAINS := [
	{"at": Vector2(0.32, 0.36), "size": 1.00},
	{"at": Vector2(0.64, 0.46), "size": 0.92},
	{"at": Vector2(0.44, 0.68), "size": 1.06},
]

## How big one grain is, in pixels, and how much darker its crease is.
const GRAIN := Vector2(5.0, 7.0)
const CREASE := 0.62


## Which of the four this is. Set it before adding the node to the tree.
@export var kind := TRIGO

@onready var _sprite: Sprite2D = $Sprite2D

## The clock it grows by, handed in by `main.gd`, and when on it this was sown.
## Its age is the difference, worked out each frame rather than counted up, so
## it cannot drift and the night `Clock.skip_to_dawn` jumps over counts.
var clock: Clock
var sown := 0.0

var _stage := 0
var _swaying := 0.0
var _pulse: Tween


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	if ripe():
		_swaying += delta
		_show()
		return
	if not clock:
		return
	var grown: float = (clock.now() - sown) / (KINDS[kind]["days"] * Clock.DAY)
	var stage := mini(int(grown * (STAGES - 1)), STAGES - 1)
	if stage == _stage:
		return
	_stage = stage
	_show()
	if ripe():
		ripened.emit()


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## The same warm pulse a prop gets (`Harvestable.glow`): one look for "this one".
func highlight(on: bool) -> void:
	_pulse = Harvestable.glow(_sprite, _pulse, on)


## Whether there is anything to pull up. The field asks this before it charges
## for the effort, the same way a stripped bush is free to poke at.
func ripe() -> bool:
	return _stage >= STAGES - 1


## What a saved game needs to know about it: when it was sown.
func growth() -> Array:
	return [sown]


## What pulling it up hands over, in grains of itself.
func harvest() -> int:
	return KINDS[kind]["gives"]


func _show() -> void:
	var sway := int(_swaying * SWAY_FPS) % SWAY if ripe() else 0
	_sprite.frame = kind * _sprite.hframes + _stage + sway


## Draws a little heap of one crop's grain into `box`, for whoever is drawing a
## slot. The mirror of `Toolkit.draw_icon`, and here rather than in the slot for
## the same reason: what a crop looks like is the crop's business.
##
## `faint` is how solid to draw it, so a slot for a crop you have no grain of can
## still show what belongs there.
static func draw_seeds(canvas: CanvasItem, crop: int, box: Rect2,
		faint := 1.0) -> void:
	var tint: Color = KINDS[crop]["tint"]
	tint.a *= faint
	var dark := Color(tint.r * CREASE, tint.g * CREASE, tint.b * CREASE, tint.a)
	for grain: Dictionary in GRAINS:
		var span: Vector2 = GRAIN * grain["size"]
		# Rounded, because a grain drawn on a half pixel is a grain with a soft
		# edge, and nothing else on this screen has one.
		var at: Vector2 = (box.position + box.size * grain["at"] - span * 0.5).round()
		# An oval built out of three courses rather than a polygon: at five pixels
		# across, a circle and a rounded rectangle are the same shape, and this one
		# lands on whole pixels by construction.
		canvas.draw_rect(Rect2(at + Vector2(1.0, 0.0),
			Vector2(span.x - 2.0, span.y)), tint)
		canvas.draw_rect(Rect2(at + Vector2(0.0, 1.0),
			Vector2(span.x, span.y - 2.0)), tint)
		# The crease down the middle, which is what makes it a seed and not a bead.
		canvas.draw_rect(Rect2(at + Vector2(roundf(span.x * 0.5) - 1.0, 2.0),
			Vector2(1.0, span.y - 4.0)), dark)
```

**`scripts/world.gd`**

```gdscript
class_name World
extends RefCounted

## The map: thirteen zones over 280 by 280 cells, and not one cell of it a node.
##
## The old field was 40x40 and was built in `_ready()`: a `Sprite2D` per tile and
## a node per prop. Fifty times the area is 78400 tiles and some eleven thousand
## props, which is not a bigger loop - it is a different design. So the world
## stopped being *built* and became something you can *ask*:
##
## - `ZONES` is the table. What a zone is called, what it is made of, whether you
##   can stand on it, sow it or fish it, and what grows there. Adding a zone is a
##   row, exactly like a prop, a tool or a moment of the day.
## - The geography is a **function**. `zone_at` works the answer out from a
##   handful of numbers - where the coast is, where the river runs, where the snow
##   starts - so nothing is generated up front, nothing is stored and nothing has
##   to be saved. Walking east for ten minutes costs no more memory than standing
##   still.
##
## Everything else follows from that. The ground is drawn from what the camera can
## see (`ground.gd`), the props and the walls exist only around you (`main.gd`),
## and both of them are free to forget, because asking again gives the same answer
## for ever. The one thing that is remembered is what *you* changed, which is a
## dictionary of the handful of cells you have actually touched.

## The grounds you walk on, one tileset each, from PixelLab (`pixellab.py
## tileset`). Each holds two faces of the same place - sparse grass and thick, leaf
## litter and moss, wet sand and dry - and every way one can sit against the other,
## which is what lets a zone be patchy rather than one tile repeated: see `BLOB`.
const PLAIN := preload("res://assets/tileset_plain.png")
const FOREST := preload("res://assets/tileset_forest.png")
const QUARRY := preload("res://assets/tileset_quarry.png")
const SNOWS := preload("res://assets/tileset_snow.png")
const BADLAND := preload("res://assets/tileset_badland.png")
const MARSHES := preload("res://assets/tileset_marsh.png")
const BOGS := preload("res://assets/tileset_bog.png")
const BEACH_SAND := preload("res://assets/tileset_beach.png")

## Water against sand, the one tileset that is not a zone's two faces but two
## zones' worth of edge. The water is its poor face, so a zone of water is simply
## a zone whose `lush` is nothing; the sand is the bank, see `_bank`.
const SHORE := preload("res://assets/tileset_shore.png")
## The crags: scree for the poor face and piled boulders for the rich one.
const CRAG := preload("res://assets/tileset_crag.png")

## The deep forest is still one tile: nobody walks on it, so nobody looks at it
## long enough to see it repeat. Its fringe is the last of the old transition
## strips, eight edges by three wanderings, built by `import_art.py edges`.
const CANOPY := preload("res://assets/tile_forest.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")

## That strip holds four straight edges and four corners, each drawn this many
## ways so a long edge does not repeat every 32 pixels.
const EDGE_VARIANTS := 3

const LLANADA := 0
const BOSQUE := 1
const CANTERA := 2
const CUMBRES := 3
const PARAMO := 4
const MARISMA := 5
const CIENAGA := 6
const PLAYA := 7
const VADO := 8
const RIO := 9
const MAR := 10
const POZA := 11
const FRONDA := 12
const LAGO := 13
const RISCOS := 14
const ARROYO := 15

## Everything the zones differ in.
##
## `ground` is what it is made of: a tileset of two faces, or one plain tile for
## the places you never stand in. `lush` is how much of a tileset's ground wears
## its rich face - thick grass rather than bare earth, snow rather than stone, moss
## rather than leaf litter - and it is a column because it is most of what makes
## the snowfield a snowfield and the badland bare. It is not quite a percentage:
## 50 is half and half, but three waves added together bunch up in the middle, so
## the ends come fast - 42 is under a third rich, 58 is seven tenths, 62 four
## fifths. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
## The forest's trees were halved when they were redrawn at PixelLab's size: at 24
## in a hundred, trees three cells across closed over the path, and over you.
## Then everything was halved again, every zone, keeping the proportions between
## them: a screen with something on every other step is a screen you pick your way
## through rather than look across, and what you find is worth more for being
## found. The deep forest is the exception, because its trees are not finds - you
## cannot walk in there - but the wall that says where the map ends.
##
## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
##
## `music` is which of the five beds plays there. Five for thirteen zones, because
## thirteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline and the badland are all
## the same kind of empty.
##
## `chart` is the one pixel it gets on the map, and it is a column rather than a
## palette somewhere in `chart.gd` for the reason every other column is here: a
## zone you add is a row, and a zone that exists but has no colour on the map is a
## hole in it.
##
## `note` is the line the notice shows the first time you stand in it, and it does
## *not* begin with the zone's name: the notice draws `name` above it as a
## heading, so a line that named the place again would say it twice. Empty for
## water and for the deep forest, because you never stand in those, and for the
## plain, because you wake in it and the first place is never announced.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.47, 0.63, 0.31),
		"note": "",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.21, 0.38, 0.21),
		"note": "Aquí hay más madera que en toda la llanada.",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"note": "Piedra a la vista por todas partes.",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.89, 0.91, 0.95),
		"note": "Hace frío, y la roca asoma entre la nieve.",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.60, 0.46, 0.31),
		"note": "Aquí no crece nada, pero la tierra está partida.",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.44, 0.50, 0.38),
		"note": "Barro blando, matas por todas partes y pozas.",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.24, 0.26, 0.20),
		"note": "Turba negra y agua quieta. Aquí no me quedo.",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 1},
		"step": &"paso_arena", "music": &"agua", "chart": Color(0.83, 0.75, 0.53),
		"note": "El mar abierto empieza aquí.",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura", "chart": Color(0.71, 0.66, 0.51),
		"note": "Piedras que asoman: por aquí se cruza el río sin mojarse.",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.29, 0.49, 0.63), "note": "",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.12, 0.27, 0.45), "note": "",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.31, 0.46, 0.56), "note": "",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba", "music": &"bosque", "chart": Color(0.12, 0.22, 0.14), "note": "",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 8, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.27, 0.47, 0.62), "note": "",
	},
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall, and `quiet` so that stepping over one does not announce it -
	# the place is still the place on both sides.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true, "sow": false,
		"fish": 3, "finds": {}, "step": &"paso_arena", "music": &"llanura", "chart": Color(0.33, 0.55, 0.68), "note": "",
		"quiet": true,
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 70}, "step": &"paso_piedra", "music": &"llanura", "chart": Color(0.45, 0.44, 0.42), "note": "",
	},
}

## The whole world, in cells. Fifty times the old field's 40x40, near enough:
## 78400 against 1600.
const SIZE := Vector2i(280, 280)

## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is deep forest to the north, west and south, and open sea to the east.
const BORDER := 8

## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`; the beach is
## the last `BEACH` cells of land before it. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248
const COAST_SWING := 9
const BEACH := 4
const BEACH_SWING := 3
const RIVER_Y := 118
const RIVER_SWING := 13
const RIVER_HALF := 2
const MOUTH_HALF := 6
const SNOW_Y := 24
const SNOW_SWING := 6
const PARAMO_Y := 238
const PARAMO_SWING := 9
const BOSQUE_X := 140

## How the land's frontiers are bent. Every frontier above is a line that wanders
## along one axis, and seen from above that is a coastline drawn with a ruler
## that wobbles: the snowline is a horizontal band, the wood ends at a vertical
## one, the marsh is a box. So the land zones are decided at a point shoved
## about in two dimensions - `WARP` cells over `WARP_SIZE`, and a finer
## `RAGGED` over `RAGGED_SIZE` on top - which turns each straight frontier into
## a coast with headlands and bays. Only the land: the river, the sea, the beach
## and the fords stay where they were, because the paths and the fords were laid
## out on them.
const WARP := 18.0
const WARP_SIZE := 22.0
const RAGGED := 5.0
const RAGGED_SIZE := 6.0

## And how they blur. Walking out of the plain into the wood should not be one
## step from grass to forest floor, so near a frontier the two lands interleave:
## a cell is *drawn* with the ground of a cell up to `BLEND` cells away
## (`ground_zone`), in patches, and what grows on it is rolled from the finds of
## somewhere up to `MINGLE` cells away (`prop_at`), so the first trees come
## before the forest does and thin out after it. `BLENDS` are the lands that
## take part: open ground you can walk on. Water, crags, the deep border forest
## and the paths keep their own edges.
const BLEND := 4.0
const BLEND_SIZE := 2.5
const MINGLE := 4
const BLENDS := [LLANADA, BOSQUE, CANTERA, CUMBRES, PARAMO, MARISMA, CIENAGA, PLAYA]

## Where the river is shallow enough to walk. Each entry is a stretch of `x`, and
## there are two of them: one within sight of where you start, because a river
## that separates the plain from the forest has to be crossable before you own
## anything, and one far east for when you are coming back from the quarry.
##
## The rest of the river is a wall with two doors in it - until you learn to lay a
## bridge, which is `bridge.gd`.
const FORDS := [Vector2i(86, 92), Vector2i(188, 194)]

## The marsh: the delta the river leaves where it meets the sea, and how many of
## its cells are standing water rather than mud.
const MARISMA_X := 196
const MARISMA_DEPTH := 46
const POZA_CHANCE := 12

## The peat bog, which is simply somewhere rather than something the coast and the
## river imply - so unlike everything else here it is a shape rather than a rule.
##
## An ellipse with a wobbling edge and not a rectangle, and that is a lesson the
## map taught rather than the ground. On the ground the boundary dither hides a
## straight edge well enough that nobody notices; seen from above at one pixel per
## two cells, a perfect box is the one thing in the whole world that looks drawn
## by a machine.
const CIENAGA_AT := Vector2i(34, 48)
const CIENAGA_SIZE := Vector2(26.0, 18.0)
const CIENAGA_WOBBLE := 0.22

## The brooks: the water coming down off the moor and the snow to the river,
## so the river is the bottom of a valley that drains into it rather than a
## line drawn across the map. Each is a line of cells from its spring to where it
## runs into the river, bent like the paths (`ROAD_WANDER`, `ROAD_BEND`) but
## narrower (`STREAM_HALF`), and you can wade them (`ARROYO`): a stream you had
## to bridge every few minutes would be a fence. Where one crosses a path, the
## path stops at the water on either side, which is what a ford looks like.
const STREAMS := [
	# Off the moor, west of the village, down to the river.
	[Vector2i(62, 252), Vector2i(63, 232), Vector2i(56, 212), Vector2i(60, 194),
		Vector2i(52, 172), Vector2i(55, 150), Vector2i(49, 132), Vector2i(47, 116)],
	# Off the snow, down through the wood.
	[Vector2i(112, 30), Vector2i(114, 50), Vector2i(106, 70), Vector2i(111, 90),
		Vector2i(110, 112)],
	# Off the moor to the east, past the crag, across both roads.
	[Vector2i(172, 242), Vector2i(166, 222), Vector2i(170, 204), Vector2i(162, 184),
		Vector2i(166, 162), Vector2i(160, 142), Vector2i(158, 120)],
]
const STREAM_HALF := 0.95


## The places you cannot go, which are what make the map somewhere to find
## your way round rather than an open field: lakes, and crags of piled rock.
## Each is a blob like the bog - a centre in cells and a half-size - with the same
## wobbling edge, and none of them is anywhere near the clearing or across a path.
## A lake is water with a sand bank, like the river, and has fish; a crag is rock
## you walk round.
const LAKES := [
	[Vector2i(28, 200), Vector2(9.0, 6.0)], [Vector2i(30, 90), Vector2(7.0, 5.0)],
	[Vector2i(185, 258), Vector2(8.0, 5.0)],
]
const CRAGS := [
	[Vector2i(152, 200), Vector2(8.0, 6.0)], [Vector2i(225, 45), Vector2(10.0, 7.0)],
	[Vector2i(58, 252), Vector2(8.0, 6.0)],
]
const BLOB_WOBBLE := 0.22

## Where you wake up on the first morning: in the plain, a few steps south of the
## first ford, so the river and the way across it are both the first things you
## see.
const START := Vector2i(89, 178)

## The clearing you wake up in: open plain round `START` with nothing standing on
## it, because it is where the village is going to go, a hut at a time. A radius
## in cells and not a zone, because it is the plain - same grass, same seed - with
## the trees and boulders taken off it; and its edge is ragged a cell or two
## either way, so the woods round it do not stop on a circle.
const CLEARING := 14.0

## The hearth in the middle of it, the one fire that was there before you were:
## you wake up beside it. One cell east of where you lie, so the first thing you
## see is you and it side by side.
const HEARTH := START + Vector2i(1, 0)

## Where the house goes: the middle of a five-cell square a few steps north of
## where you wake, in the clearing and in sight from the first moment. It is
## marked out - a square of trodden earth, a stake at each corner - from the
## start, because the first thing he wants is a roof and the first thing the
## player needs is to know where it will stand.
const PLOT := START + Vector2i(0, -6)

## The paths: trodden earth from the village out to everywhere worth going, so
## the world has a way through it and a reason to go one way rather than another.
## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of
## one - measured from a point shoved about by value noise (`ROAD_WANDER`, over
## `ROAD_BEND` cells), so a path bends round nothing in particular the way a path
## does. Where they meet the river they meet it at a ford.
##
## A path is not a zone. It is drawn over whatever zone it crosses and asks
## nothing of it: walking along one does not change the music or put up a
## notice, the woods are still the woods. What it does change is what grows on it
## - nothing, no tree, no flower, no crop - and what the ground looks like:
## `ROAD`, trodden earth of its own, with its edges reaching ragged into the grass
## the way every frontier does (`ROADED`).
const ROADS := [
	# North, through the village street, over the western ford and into the wood.
	[Vector2i(97, 178), Vector2i(98, 168), Vector2i(95, 155), Vector2i(91, 140),
		Vector2i(89, 128), Vector2i(89, 108), Vector2i(86, 98), Vector2i(78, 90),
		Vector2i(70, 82), Vector2i(60, 72)],
	# East, along the plain, over the eastern ford and up to the quarry.
	[Vector2i(98, 168), Vector2i(110, 160), Vector2i(122, 151), Vector2i(150, 146),
		Vector2i(178, 139), Vector2i(190, 130), Vector2i(191, 108), Vector2i(182, 97),
		Vector2i(168, 91), Vector2i(172, 80), Vector2i(175, 75)],
	# South, across the moor to the beach.
	[Vector2i(97, 178), Vector2i(98, 194), Vector2i(115, 212), Vector2i(145, 227),
		Vector2i(180, 236), Vector2i(215, 239), Vector2i(238, 237)],
	# A branch off the east road into the marsh.
	[Vector2i(178, 139), Vector2i(196, 141), Vector2i(206, 149), Vector2i(212, 158)],
]
const ROAD_HALF := 0.9
const ROAD_WANDER := 1.6
const ROAD_BEND := 9.0
## The zones a path is drawn on: the dry land. Not the fords - it is the water
## that says where to cross - nor the beach, where the sand is path enough.
const ROAD_ON := [LLANADA, BOSQUE, CANTERA, CUMBRES, PARAMO, MARISMA, CIENAGA]

## Added to a cell before it is hashed. Every scatter in the game is a hash of the
## coordinates, and a negative times an odd multiplier does not spread the same
## way a positive one does - the old border came out with a quarter as many shoals
## on its north bank as on its south for exactly this reason. The world now has
## cells outside itself, so every hash shifts first.
const SHIFT := 1024

## Which frame of a transition strip faces which way, for all sixteen ways water
## can surround a cell. The strips hold four straight edges and four corners, so a
## spit of land with water on three sides borrows the corner that turns its back
## on the open side. Index is the mask - 1 top, 2 right, 4 bottom, 8 left, which
## is `AROUND`'s order; the frame is the group, and the wandering within it is
## picked per cell.
## The four orthogonal steps. `AROUND` is the eight, and the two are not
## interchangeable: a mask of which sides have a bank wants all eight, and a
## distance to a frontier wants only the four that are actually one cell away.
const SIDES := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## The small things that grow on the ground and are only there to be walked over:
## flowers on the plain, for now, and in time a few for every zone.
##
## They are not props. A prop is a node you can work and the streamer keeps fifty
## cells of them alive round you; these are drawn by `ground.gd` in the same pass as
## the ground, under everything, and cost a lookup and a picture. That is also why
## they have to be low - anything tall enough to cover his feet would be drawn
## under them.
##
## `ADORNS` is by zone: the first picture of `decor.png` it draws from (`from`),
## and how the pictures after it split into species (`kinds`, a count of pictures
## per species, in order). A picture is a row of the sheet, and its columns are
## `DECOR_FRAMES` frames of it swaying in the breeze, frame 0 at rest - PixelLab
## `animate_object`s of each flower, the same as the grass. The cell is
## `DECOR_CELL`, and every picture stands on its base `DECOR_BASE` pixels down it,
## as `pixellab.py objects` prints them. A zone that is not here has none.
##
## Flowers do not grow evenly, and a roll per cell spread them as if they did: a
## plain sprinkled the same everywhere reads as wallpaper. So how thick they grow
## is a smooth field over the world, the same value noise that lays the rich
## ground (`MEADOWS`, two octaves): where it is over `meadow` they grow at up to
## `thick` percent, thinning to nothing across `edge`, and everywhere else only
## `stray` percent - the odd flower in the open. Each meadow is one species, because
## a field of daisies is a field of daisies: see `_species`. And none grow on
## bare earth - the poor face of the zone's ground, where the grass has worn
## through - which is also where you would least expect one.
const DECOR := preload("res://assets/decor.png")
const DECOR_CELL := Vector2(30.0, 30.0)
const DECOR_BASE := 30.0
const DECOR_FRAMES := 9
const ADORNS := {
	LLANADA: {"from": 0, "kinds": [4, 3, 3], "thick": 55, "stray": 1,
		"meadow": 0.58, "edge": 0.08},
}

## The density field: size in cells, weight, salt - as `LUMPS`, but over cells,
## and coarse enough that a meadow is a place and not a smudge.
const MEADOWS := [Vector3(11.0, 0.7, 7919.0), Vector3(4.0, 0.3, 6007.0)]
## How often a flower is not of its meadow's species, as a percentage: the odd
## one that seeded in from the next field, and no more.
const MIXED := 4


## Whether a cell is path. Remembered, like the zones, because the streamed
## square asks it of every cell each time it moves.
static var _roads := {}


static func on_road(cell: Vector2i) -> bool:
	var known: int = _roads.get(cell, -1)
	if known >= 0:
		return known == 1
	var found := zone_at(cell) in ROAD_ON and _water_ring(cell) == 0 \
		and _near_road(cell)
	_roads[cell] = 1 if found else 0
	return found


static func _near_road(cell: Vector2i) -> bool:
	return _near_line(cell, ROADS, ROAD_HALF)


## Whether a cell is within `half` of any of `lines` (each a list of cells),
## measured from a point shoved about by smooth noise so the line bends.
static func _near_line(cell: Vector2i, lines: Array, half: float) -> bool:
	var at := Vector2(cell) + Vector2(
		_smooth(cell, ROAD_BEND, 5501) - 0.5, _smooth(cell, ROAD_BEND, 7703) - 0.5) \
		* ROAD_WANDER * 2.0
	var reach := half + ROAD_WANDER
	for road: Array in lines:
		for i in road.size() - 1:
			var a := Vector2(road[i])
			var b := Vector2(road[i + 1])
			# The box round the segment first: almost every segment is nowhere
			# near, and this is four comparisons.
			if at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \
					or at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:
				continue
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= half:
				return true
	return false


## The picture growing on a cell, as a row of `decor.png`, or -1 for none.
##
## Never where something else stands - a prop, or the sand of a bank, which is
## the one place in the plain no flower grows - and the same every time, like
## everything else here: a clump of daisies you noticed is still there tomorrow.
##
## The roll comes before the zone and the field, because it is the cheap question
## and it says no to more than half the cells before anything is eased.
static func adorn_at(cell: Vector2i) -> int:
	var dice := roll(cell, 86028121)
	if dice >= _likeliest():
		return -1
	var zone := zone_at(cell)
	if not ADORNS.has(zone):
		return -1
	var adorn: Dictionary = ADORNS[zone]
	if dice >= _chance(cell, adorn):
		return -1
	if prop_at(cell) != Harvestable.GONE or _water_ring(cell) != 0 or on_road(cell):
		return -1
	if _on_earth(cell, ZONES[zone]["lush"]):
		return -1
	var kinds: Array = adorn["kinds"]
	var species := _species(cell, kinds.size())
	if roll(cell, 50331653) < MIXED:
		species = roll(cell, 25165843) % kinds.size()
	var first := 0
	for i in species:
		first += kinds[i]
	return int(adorn["from"]) + first + roll(cell, 104729) % int(kinds[species])


## The percentage of cells that flower here: `thick` inside a meadow, `stray`
## out in the open, and a ramp between so a meadow thins out rather than stops.
static func _chance(cell: Vector2i, adorn: Dictionary) -> float:
	var field := 0.0
	for octave: Vector3 in MEADOWS:
		field += _smooth(cell, octave.x, int(octave.z)) * octave.y
	var inside := clampf((field - adorn["meadow"]) / adorn["edge"], 0.0, 1.0)
	return lerpf(adorn["stray"], adorn["thick"], inside)


## Which species a meadow is, for a cell of it.
##
## A meadow is a bump in the density field round one of its lattice points - one
## whose roll came out high - so the meadow's species is that point's: of the four
## corners round the cell, the one that weighs most in the field here, its roll
## times how near it is. A field of its own for the species, as there was, drew
## its frontiers wherever its own noise crossed a third, which was straight
## through the middle of meadows; this draws them where one meadow gives way to
## the next, which is where a field of daisies stops.
static func _species(cell: Vector2i, count: int) -> int:
	var lattice: Vector3 = MEADOWS[0]
	var at := Vector2(cell) / lattice.x
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	var best := low
	var most := -1.0
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var near := (t.x if corner.x == 1 else 1.0 - t.x) * (t.y if corner.y == 1 else 1.0 - t.y)
		var weight := roll(low + corner, int(lattice.z)) * near
		if weight > most:
			most = weight
			best = low + corner
	return roll(best, 3011) % count


## Whether a cell's ground is bare earth, or touches it at its own corner: the
## patch it is a quarter of, and the three patches that corner looks onto, any of
## them on the poor face. Those are the patches its tile is drawn from, so a
## flower on a cell that passes this is on grass and not on the edge of a bald
## spot.
static func _on_earth(cell: Vector2i, lush: int) -> bool:
	var cut := lush / 100.0
	var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
	var out := (cell - patch * 2) * 2 - Vector2i.ONE
	for step: Vector2i in [Vector2i.ZERO, Vector2i(out.x, 0), Vector2i(0, out.y), out]:
		if _bareness(patch + step) >= cut:
			return true
	return false


## The highest `thick` in `ADORNS`, worked out once.
static var _most := -1


static func _likeliest() -> int:
	if _most < 0:
		for adorn: Dictionary in ADORNS.values():
			_most = maxi(_most, adorn["thick"])
	return _most


## Which tile of a tileset goes where, by which of its eight neighbours wear the
## same rich face.
##
## The mask is one bit per neighbour, clockwise from the north: N 1, NE 2, E 4,
## SE 8, S 16, SW 32, W 64, NW 128. A corner only counts when both of the sides
## beside it do, because a diagonal neighbour you do not share a side with changes
## nothing you can see - that is what brings 256 masks down to the 47 a "blob"
## tileset draws. The value is the tile's place in PixelLab's Godot layout, twelve
## to a row, and it was read off the art rather than off a template: each tile
## sampled at its centre, its four sides and its four corners.
##
## Two are missing. PixelLab's layout spends three places on solid rich ground and
## none on 119 and 221, the two with notches in opposite corners, and they are
## rare enough - a crossroads of four patches - that they are built out of
## quarters of other tiles instead. See `_tile_for`.
const BLOB := {
	0: 36, 1: 24, 4: 37, 5: 25, 7: 44, 16: 0, 17: 12, 20: 1, 21: 13, 23: 28,
	28: 8, 29: 16, 31: 20, 64: 39, 65: 27, 68: 38, 69: 26, 71: 41, 80: 3,
	81: 15, 84: 2, 85: 14, 87: 7, 92: 5, 93: 43, 95: 32, 112: 11, 113: 19,
	116: 6, 117: 40, 124: 10, 125: 9, 127: 17, 193: 47, 197: 42, 199: 45,
	209: 31, 213: 4, 215: 46, 223: 29, 241: 35, 245: 23, 247: 30, 253: 18,
}
## The three places that are all rich face, picked between per patch so a field
## of thick grass is not one tile; and the one that is all poor face.
const SOLID := [21, 33, 34]
const BARE := 22
const BLOB_TILE := 64
const BLOB_ROW := 12

## The eight neighbours in mask order, and which three of them a quarter of a tile
## depends on: the quarter's own corner and the two sides beside it.
const RING := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
const QUARTER_BITS := {
	Vector2i(0, 0): 1 | 64 | 128, Vector2i(1, 0): 1 | 2 | 4,
	Vector2i(0, 1): 16 | 32 | 64, Vector2i(1, 1): 4 | 8 | 16,
}

## How a tileset's two faces are laid out over the ground, in patches.
##
## A patch is two cells by two, because PixelLab draws its tiles at 64 pixels and a
## cell is 32: each cell is one quarter of its patch's tile, which is also why
## nothing here is ever scaled. Which face a patch wears is three waves of
## smoothed noise laid over each other, and they are three for different reasons.
## The widest is what makes one end of the plain lush and the other worn, so two
## stretches of the same zone do not look alike; the middle one is the size of a
## clearing; the finest roughens the edges so that a clearing is not a circle.
const LUMPS := [Vector3(14.0, 0.5, 3571.0), Vector3(5.0, 0.32, 1543.0),
	Vector3(2.0, 0.18, 7919.0)]


## Which zone a cell belongs to.
##
## The one function the whole map comes out of, and it reads top to bottom like a
## description of the place: the sea first, because it is the one thing that
## carries on past the edge of the world, then everything outside, then the river,
## which cuts the land in two before the land is asked what it is.
##
## Remembered once worked out, for the reason `_bare` is: everything streamed and
## everything drawn asks this first, three sweeps of two and a half thousand cells
## each time you cross a chunk, and every answer is half a dozen waves. A memo of a
## pure function, bounded by the cells you have been near.
static var _zones := {}


static func zone_at(cell: Vector2i) -> int:
	var known: int = _zones.get(cell, -1)
	if known >= 0:
		return known
	var zone := _zone_of(cell)
	_zones[cell] = zone
	return zone


static func _zone_of(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		return FRONDA

	# The river, taken before the beach so that it runs through it and out.
	var centre := RIVER_Y + roundi(_wave(cell.x, 7, 38) * RIVER_SWING)
	var half := RIVER_HALF + roundi((MOUTH_HALF - RIVER_HALF)
		* float(cell.x) / float(coast))
	if absi(cell.y - centre) <= half:
		for ford in FORDS:
			if cell.x >= ford.x and cell.x < ford.y:
				return VADO
		return RIO

	if cell.x >= coast - BEACH - roundi(_wave(cell.y, 29, 21) * BEACH_SWING):
		return PLAYA

	if not in_clearing(cell) and _near_line(cell, STREAMS, STREAM_HALF):
		return ARROYO

	for crag: Array in CRAGS:
		if _in_blob(cell, crag[0], crag[1]):
			return RISCOS
	for lake: Array in LAKES:
		if _in_blob(cell, lake[0], lake[1]):
			return LAGO

	# Which side of the river is decided on the cell itself, or the wood would
	# spill over the water; where on that side, on the bent point.
	var north := cell.y < centre
	var bent := _bent(cell)
	cell = Vector2i(bent.round())
	if north:
		if cell.y < SNOW_Y + roundi(_wave(cell.x, 23, 30) * SNOW_SWING):
			return CUMBRES
		if _in_cienaga(cell):
			return CIENAGA
		return BOSQUE if cell.x < BOSQUE_X + roundi(_wave(cell.y, 31, 26) * 8) \
			else CANTERA

	if cell.x >= MARISMA_X and cell.y < centre + MARISMA_DEPTH:
		# A pond is a cell of the marsh that happens to be under water, which is
		# why it is decided here with the rest of the geography rather than being
		# a column in the table: the marsh has ponds the way the north has snow.
		# Rolled per pair of cells rather than per cell, so a pond is a pool of
		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Where a cell is taken to be for deciding which land it is: itself, shoved by
## two layers of smooth noise (`WARP`, `RAGGED`).
static func _bent(cell: Vector2i) -> Vector2:
	return Vector2(cell) \
		+ Vector2(_smooth(cell, WARP_SIZE, 1301) - 0.5,
			_smooth(cell, WARP_SIZE, 2203) - 0.5) * WARP * 2.0 \
		+ Vector2(_smooth(cell, RAGGED_SIZE, 3307) - 0.5,
			_smooth(cell, RAGGED_SIZE, 4409) - 0.5) * RAGGED * 2.0


## Whether a cell is inside the bog. Two waves rather than an angle, because an
## `atan2` per cell is a real cost on a map that asks nineteen thousand of them and
## the wobble does not care where it comes from.
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge


## The same, for any of the lakes and crags. The box first, because almost
## every cell is nowhere near any of them.
static func _in_blob(cell: Vector2i, at: Vector2i, size: Vector2) -> bool:
	var away := Vector2(cell - at) / size
	if absf(away.x) > 1.5 or absf(away.y) > 1.5:
		return false
	var edge := 1.0 + (_wave(cell.x, 61, 9) + _wave(cell.y, 71, 7)) * BLOB_WOBBLE
	return away.length_squared() < edge * edge


## Whether a cell is part of the world proper, as opposed to the scenery around
## it. Nothing outside is ever reachable, so this is only asked by `zone_at`.
static func inside(cell: Vector2i) -> bool:
	return Grid.in_bounds(cell, SIZE)


## Whether your feet can be there.
static func walkable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["walk"]


## Whether seed takes there. The plain and the marsh, and nowhere else.
static func sowable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["sow"] and not on_road(cell)


## Whether there are fish under it, shoal or no shoal.
static func watery(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["fish"] > 0


## Whether this particular cell of water has a shoal in it.
##
## Fixed per cell rather than rolled, so a stretch of bank you learn is a good
## spot stays a good spot - and worked out on the spot rather than listed, which
## is what lets the sea be as big as it is.
static func has_shoal(cell: Vector2i) -> bool:
	var chance: int = ZONES[zone_at(cell)]["fish"]
	return chance > 0 and roll(cell, 45589) < chance


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	if in_clearing(cell) or on_road(cell):
		return Harvestable.GONE
	var zone := zone_at(cell)
	# Near a frontier, rolled against a neighbour's scatter as often as not:
	# the cell `MINGLE` cells or less away that this one's dice point at. The
	# further from the frontier, the fewer of those land across it, which is
	# what makes the trees thin out rather than stop.
	if zone in BLENDS:
		var other := zone_at(cell + Vector2i(roll(cell, 6067) % (MINGLE * 2 + 1) - MINGLE,
			roll(cell, 8111) % (MINGLE * 2 + 1) - MINGLE))
		if other in BLENDS:
			zone = other
	var finds: Dictionary = ZONES[zone]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


## Which animal has its home on a cell, or `Critter.NONE`: a roll in ten
## thousand against each kind's `share`, where it lives, and only on open
## walkable ground - not on a prop, a bank, a path or in the clearing, where
## people are. A squirrel's home also has to have a tree beside it to run up.
static func critter_at(cell: Vector2i) -> int:
	var dice := roll(cell, 40009) * 100 + roll(cell, 52183)
	for kind: int in Critter.KINDS:
		var row: Dictionary = Critter.KINDS[kind]
		if dice >= row["share"] or not zone_at(cell) in row["zones"]:
			continue
		if not walkable(cell) or prop_at(cell) != Harvestable.GONE \
				or _water_ring(cell) != 0 or on_road(cell) or in_clearing(cell):
			return Critter.NONE
		if row["climbs"] and refuge(cell) == cell:
			return Critter.NONE
		return kind
	return Critter.NONE


## The tree beside a cell, for a squirrel to run up - or the cell itself, which
## means there is none.
static func refuge(cell: Vector2i) -> Vector2i:
	for step: Vector2i in RING:
		if prop_at(cell + step) == Harvestable.TREE:
			return cell + step
	return cell


## Whether a cell is in the clearing round `START`.
static func in_clearing(cell: Vector2i) -> bool:
	return Vector2(cell - START).length() <= CLEARING - roll(cell, 92821) % 3


## How far off its cell centre a prop is shoved, so a stand of trees does not
## line up on the grid and read as an orchard. Half a tile at most: any more and
## a trunk ends up in the cell next door, where nobody would think to stand.
static func prop_offset(cell: Vector2i) -> Vector2:
	var noise := roll(cell, 68111)
	return Vector2(noise % 17 - 8, (noise * 7) % 13 - 6)


## What a cell is drawn with, as `[texture, region]`: the 32 pixels of which
## picture go there.
##
## Two things happen here. A cell with water against it is drawn as a piece of
## sand bank cut to face the water, which is what gives the river its shore and
## the sea its beach for free. Everywhere else, the cell is its quarter of its
## patch's tile. Where two zones meet the cell is still all its own zone: the
## ragged line between them is drawn on top, by `ground.gd`, from `look_of` and
## `ground_as`.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var frame: int = EDGE_FRAME[mask] * EDGE_VARIANTS \
				+ roll(cell, 15485863) % EDGE_VARIANTS
			return [FOREST_EDGE, Rect2(Vector2(frame, 0) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	if ZONES[zone]["walk"]:
		var wet := _water_ring(cell)
		if wet != 0:
			return _bank(cell, wet)
	if on_road(cell):
		var quarter := Vector2i(posmod(cell.x, 2), posmod(cell.y, 2))
		return [ROAD, Rect2(Vector2(BARE % BLOB_ROW, BARE / BLOB_ROW) * BLOB_TILE
			+ Vector2(quarter) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	return ground_as(cell, ground_zone(cell))


static var _grounds := {}


## Which land's ground a cell is drawn with: near a frontier, often the one
## across it. The point looked at is shoved by up to `BLEND` cells of noise at
## the scale of a patch or two, so the two grounds meet as islands and inlets of
## each other over a band several cells wide - each still with the ragged edge
## every frontier gets (`look_of`) - rather than along one line. Memoised like
## the zones.
static func ground_zone(cell: Vector2i) -> int:
	var known: int = _grounds.get(cell, -1)
	if known >= 0:
		return known
	var zone := zone_at(cell)
	if zone in BLENDS:
		var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
		var shove := Vector2(_smooth(patch, BLEND_SIZE, 5003) - 0.5,
			_smooth(patch, BLEND_SIZE, 6007) - 0.5) * BLEND * 2.0
		var other := zone_at(cell + Vector2i(shove.round()))
		if other in BLENDS:
			zone = other
	_grounds[cell] = zone
	return zone


## What a cell would be drawn with if it were in `zone`: the zone's own ground,
## with none of the bank. This is what lets one zone's ground reach a few pixels
## into the cell next door and meet its own ground there without a seam - the
## patch and its noise are the cell's, so the borrowed piece is the piece that
## would have been there.
static func ground_as(cell: Vector2i, zone: int) -> Array:
	var ground: Texture2D = ZONES[zone]["ground"]
	if ground.get_size() == Grid.TILE_SIZE:
		return [ground, Rect2(Vector2.ZERO, Grid.TILE_SIZE)]
	var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
	var quarter := cell - patch * 2
	var slot := _tile_for(patch, quarter, zone)
	var at := Vector2(slot % BLOB_ROW, slot / BLOB_ROW) * BLOB_TILE \
		+ Vector2(quarter) * Grid.TILE_SIZE
	return [ground, Rect2(at, Grid.TILE_SIZE)]


## What a cell looks like, for the purpose of deciding where a frontier is
## drawn: its zone, or `BANKED` for a cell of sand bank, which looks like none of
## them.
const BANKED := -1
## And `ROADED` for a cell of path, which looks like none of them either and
## reaches into all of them.
const ROADED := -2
## What a path is drawn with: the bare face of a tileset of its own - packed
## pale earth and pebbles - because it used to be the plain's bare face, and a
## path through the plain was then only a patch of the plain with no grass on it.
const ROAD := preload("res://assets/tileset_road.png")


static func look_of(cell: Vector2i) -> int:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] and _water_ring(cell) != 0:
		return BANKED
	if on_road(cell):
		return ROADED
	return ground_zone(cell)


## How many of a patch's sixteen lookouts (`LOOKOUTS`) are in another land,
## memoised per patch and zone: 0 deep inside a zone, rising towards a half on
## the frontier.
static var _nearness := {}
const LOOKOUTS := [4, 8]


## A zone's `lush` where the patch is, which is its own `lush` deep inside it
## and moves towards its `edge` as another land gets near. This is the other
## half of a progressive frontier, and the half that does most of it: each
## ground's two faces are already a step towards the next land - the plain's
## bare face is earth, the moor's rich one is tufted dirt - so the plain going
## bald and the moor growing tufts as they meet is grass, then earth, then
## tufts, then cracked clay, with no one step between any two. A zone without an
## `edge` keeps its `lush` right up to its frontier.
static func _lush(patch: Vector2i, zone: int) -> int:
	var row: Dictionary = ZONES[zone]
	if not row.has("edge"):
		return row["lush"]
	var key := Vector3i(patch.x, patch.y, zone)
	var near: float = _nearness.get(key, -1.0)
	if near < 0.0:
		var centre := patch * 2 + Vector2i.ONE
		var other := 0
		for reach: int in LOOKOUTS:
			for step: Vector2i in RING:
				var there := zone_at(centre + step * reach)
				if there != zone and there in BLENDS:
					other += 1
		near = other / float(LOOKOUTS.size() * RING.size())
		_nearness[key] = near
	return roundi(lerpf(row["lush"], row["edge"], minf(1.0, near * 2.0)))


## Which tile of the tileset a patch wears, for the quarter of it being drawn.
##
## How rich a patch has to be is the zone of the cell asking, not of the patch, so
## two cells of one patch on either side of a frontier may disagree about it. They
## are on either side of a frontier: the ground changes there anyway.
static func _tile_for(patch: Vector2i, quarter: Vector2i, zone: int) -> int:
	if not _rich(patch, zone):
		return BARE
	var mask := 0
	for i in RING.size():
		if _rich(patch + RING[i], zone):
			mask |= 1 << i
	mask = _blob(mask)
	if mask == 255:
		return SOLID[roll(patch, 2750159) % SOLID.size()]
	if not BLOB.has(mask):
		# One of the two missing tiles. This quarter only shows its own corner and
		# the two sides beside it, so any tile that agrees on those three draws it
		# the same: keep them and fill the rest in rich, which always exists.
		mask = _blob(mask | (255 & ~QUARTER_BITS[quarter]))
		if mask == 255:
			return SOLID[0]
	return BLOB[mask]


## Whether a patch wears the rich face, as `zone` would draw it. Each patch
## against its own `_lush`, the neighbours too, so two patches either side of a
## step in `_lush` agree about each other and the edge between them is drawn.
static func _rich(patch: Vector2i, zone: int) -> bool:
	return _bareness(patch) < _lush(patch, zone) / 100.0


## Each corner bit, and the two side bits it needs.
const CORNERS := {2: 1 | 4, 8: 4 | 16, 32: 16 | 64, 128: 64 | 1}


## A mask with every corner cleared that does not have both of its sides.
static func _blob(mask: int) -> int:
	for corner: int in CORNERS:
		if mask & CORNERS[corner] != CORNERS[corner]:
			mask &= ~corner
	return mask


## Every patch's bareness worked out so far. Each cell asks after nine patches,
## its own and the eight round it, and each of those is twelve rolls: asking
## afresh took a screen of ground from 22 ms to 41, paid every time you cross a
## cell. With this it is 24. It is a
## memo and not state: a pure function's answers, which could be thrown away at
## any moment and worked out again the same. It is bounded by the world, a
## hundred and fifty patches square.
static var _bare := {}


## How bare a patch's ground is, from 0 to 1: the three lumps added up. A patch
## wears the rich face when this is under the zone's `lush`.
static func _bareness(patch: Vector2i) -> float:
	if _bare.has(patch):
		return _bare[patch]
	var sum := 0.0
	for lump: Vector3 in LUMPS:
		sum += _smooth(patch, lump.x, int(lump.z)) * lump.y
	_bare[patch] = sum
	return sum


## Value noise: a roll at every `size` patches, eased between in both directions.
static func _smooth(patch: Vector2i, size: float, salt: int) -> float:
	var at := Vector2(patch) / size
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	t = t * t * (Vector2(3.0, 3.0) - 2.0 * t)
	var top := lerpf(roll(low, salt), roll(low + Vector2i(1, 0), salt), t.x)
	var bottom := lerpf(roll(low + Vector2i(0, 1), salt),
		roll(low + Vector2i(1, 1), salt), t.x)
	return lerpf(top, bottom, t.y) / 100.0


## A cell of bank: one quarter of a shore tile, chosen so that its corner faces
## the water.
##
## The shore tileset is drawn at 64 pixels like the others, but the river is
## decided cell by cell, so a bank cannot wait for a patch: it is one cell wide
## and it has to face the water that is actually there. A quarter of a tile only
## shows its own corner and the two sides beside it, so the quarter picked is the
## one that covers the most of the water round this cell, and the tile is the one
## with exactly that water against that corner and sand everywhere else. A strip
## of land with water on two opposite sides is the one thing a quarter cannot
## draw; it shows the side it can, and the other meets the water with no edge.
static func _bank(cell: Vector2i, wet: int) -> Array:
	var best: Array[Vector2i] = []
	var most := 0
	for quarter: Vector2i in QUARTER_BITS:
		var covers := _bits(wet & QUARTER_BITS[quarter])
		if covers > most:
			most = covers
			best = [quarter]
		elif covers == most:
			best.append(quarter)
	var quarter: Vector2i = best[roll(cell, 15485863) % best.size()]
	var mask := _blob(255 & ~(wet & QUARTER_BITS[quarter]))
	var slot: int = BLOB[mask]
	var at := Vector2(slot % BLOB_ROW, slot / BLOB_ROW) * BLOB_TILE \
		+ Vector2(quarter) * Grid.TILE_SIZE
	return [SHORE, Rect2(at, Grid.TILE_SIZE)]


static func _bits(mask: int) -> int:
	var count := 0
	while mask:
		count += mask & 1
		mask >>= 1
	return count


## Which of a cell's eight neighbours are river or sea, in `RING`'s order.
##
## The river and the sea only. The marsh's ponds are water you can fish too, but
## they are puddles in mud, and a bank is a strip of sand - laid round a one-cell
## pond in the middle of a marsh, that draws a little beach. A bank belongs to
## something with two sides.
static func _water_ring(cell: Vector2i) -> int:
	return _water_mask(cell, RING)


## Which sides of a deep-forest cell have water against them, for the canopy
## fringe.
static func _water_around(cell: Vector2i) -> int:
	return _water_mask(cell, AROUND)


## A bit per step, in the steps' order, for each that lands in deep water.
static func _water_mask(cell: Vector2i, steps: Array) -> int:
	var mask := 0
	for i in steps.size():
		if deep(zone_at(cell + steps[i])):
			mask |= 1 << i
	return mask


## Whether a zone is water with two sides to it - river, sea or lake - and so
## something with a sandy bank; the marsh's ponds are not.
static func deep(zone: int) -> bool:
	return zone == RIO or zone == MAR or zone == LAGO


## A cell's own number from 0 to 99, for whichever scatter `salt` stands for.
## Every "roughly this fraction of the world" in the game comes through here.
static func roll(cell: Vector2i, salt: int) -> int:
	return absi(((cell.x + SHIFT) * salt) ^ ((cell.y + SHIFT) * 196613)) % 100


## A smooth wander between -1 and 1 along one axis: a hashed value every `period`
## cells, eased between them. This is what keeps the river and the coast from
## being straight lines without storing a single point of either.
static func _wave(along: int, seed: int, period: int) -> float:
	var step := floori(float(along) / period)
	var at := float(along - step * period) / period
	at = at * at * (3.0 - 2.0 * at)
	return lerpf(_hash(step, seed), _hash(step + 1, seed), at) * 2.0 - 1.0


static func _hash(i: int, seed: int) -> float:
	return float(absi(((i + SHIFT) * 73856093) ^ (seed * 19349663)) % 1024) / 1024.0
```

**`scripts/toolkit.gd`**

```gdscript
class_name Toolkit
extends RefCounted

## The five things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all five and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`5` work without a
## lookup table of its own - a fifth tool is a row here and one more line in the
## input map, and nothing else anywhere.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3
const HOE := 4

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## The `learnt` of a tool no stage of the house teaches: `House.DONE` is one past
## the last stage, and `known` asks for more stages up than there are.
const UNTAUGHT := House.DONE

## Everything the four differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two that help
## with no harvestable at all — and `acts` how the caveman moves while using it.
##
## The hoguera is the odd one and says something about the shape: it survives one
## "job", because its job is being put down. Carrying it and pressing the gather
## key plants it in the ground and it is gone from your hands, which is the same
## trick the rod pulled - what is in your hands decides what that key means - and
## it is why lighting a fire needed no key of its own either.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
##
## `sign` is its pictogram (`Bubble.GLYPHS`), for when somebody draws it.
##
## `learnt` is the `House` stage after which he knows how to make it, and `idea`
## the thought in which he works it out. He starts knowing none of them: the
## first thing he wants is a roof, and building it is how he learns - splitting
## stone for the floor gives him the axe and the pick, putting up walls the fire
## he can carry and the rod, and a roof over his head the time to till. Which
## tools he knows is not kept anywhere; it is read off how far the house has got,
## so there is nothing to save and nothing to fall out of step with it.
##
## All five are `UNTAUGHT` for now. The axe and the pick came with the floor,
## which had him wanting to make tools the moment the first stones were down,
## and the other three still arrived as pictograms the moment their stage was
## up. No stage of the house teaches any of them now, and the paragraph above is
## the record of what each stage used to teach. They are learnt from people
## instead: a villager with a `teaches` column in `Folk.KINDS` shows him one -
## the old man, the axe - and `known`'s `taught` is who has. The other four are
## still waiting for somebody to teach them.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png"),
		"learnt": UNTAUGHT, "idea": &"idea_hoguera",
		"sign": &"fire"},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png"),
		"learnt": UNTAUGHT, "idea": &"idea_hacha",
		"sign": &"axe"},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png"),
		"learnt": UNTAUGHT, "idea": &"idea_pico",
		"sign": &"pick"},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png"),
		"learnt": UNTAUGHT, "idea": &"idea_cana",
		"sign": &"rod"},
	HOE: {"name": "Azada", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.TILL,
		"icon": preload("res://assets/ui/icon_hoe.png"),
		"learnt": UNTAUGHT, "idea": &"idea_azada",
		"sign": &"hoe"},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}


## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], RESOURCES[resource]])
	return " + ".join(parts)


## Whether a bag holds enough. Lives here rather than in each of the places that
## ask, so a greyed-out button and the refusal behind it can never disagree.
static func can_pay(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## What a bag is short of a bill: resource -> how many more, only the ones that
## are short. Empty is "you can pay", which is `can_pay` said the other way round,
## and the two are written next to each other so they cannot come apart.
static func shortfall(carried: Dictionary, costs: Dictionary) -> Dictionary:
	var missing := {}
	for resource in costs:
		var short: int = costs[resource] - carried.get(resource, 0)
		if short > 0:
			missing[resource] = short
	return missing


## A shortfall as one line of Spanish: "Falta 1 madera", "Faltan 2 madera y 1
## piedra". Plural on the verb when more than one thing is missing in all, which
## is how anybody would say it.
static func lacking(missing: Dictionary) -> String:
	var total := 0
	for resource in missing:
		total += missing[resource]
	return ("Faltan " if total > 1 else "Falta ") + listed(missing)


## Amounts as they would be said: "1 madera", "1 madera y 2 piedra", "2 madera,
## 1 piedra y 1 hierba".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], RESOURCES[resource]])
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]


static func cost_text(kind: int) -> String:
	return bill(KINDS[kind]["costs"])


static func affordable(carried: Dictionary, kind: int) -> bool:
	return can_pay(carried, KINDS[kind]["costs"])


## Whether he knows how to make a tool, with `built` stages of the house up, or
## because somebody in `taught` (tool kinds) showed him.
static func known(kind: int, built: int, taught := {}) -> bool:
	return taught.has(kind) or built > KINDS[kind]["learnt"]


## Draws a tool inside `box`, faded by `alpha`.
##
## These four used to be drawn here out of lines and triangles, on the grounds that
## a shape built from the table cannot fall out of step with it. What changed is
## that the tools stopped being icons: the caveman now holds them, drawn, in
## `player_tool.png`, and a line-drawn axe with a blade next to a sprite swinging a
## blunt stone mallet is exactly the falling out of step that reasoning was meant
## to prevent. So the picture comes from the same generated art as the sprite, and
## the table holds it in a column like everything else.
##
## Centred rather than stretched, because the icons are imported at the size the
## slot shows them: 22x20 after padding, the same in the quick bar and in the
## workshop. `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
```

**`scripts/folk.gd`**

```gdscript
class_name Folk
extends RefCounted

## The people who live here, one row each.
##
## The tenth table, and it follows the same rule as the other nine: a person is
## a row, not a branch. A villager's *number* is also its sheet - villager 7 is
## `assets/villager_07.png` - which is the same correspondence a tool's number
## has with its place in the quick bar, so there is nothing to keep in sync
## between this table and a directory listing.
##
## There are two rows for now, and that is on purpose. Twenty placeholders drawn
## by a script are twenty people who all move like the same person; the real
## sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. The other nineteen are written out below
## rather than deleted, because the one column that had to be *measured* is
## already right in them.
##
## `home` is that column. A cell picked off the map by eye is a cell that turns
## out to be in the river, or inside a tree, or on top of a neighbour: each of
## the cells below was searched outwards from where the person was wanted until
## `World` agreed it was somewhere a person can stand, nothing is growing on it,
## and no one else is already there. They are written down rather than searched
## for at load because the answer cannot change while the world's numbers do not
## - which is the same bargain `World.FORDS` makes.
##
## `roam` is how far from home they will wander, and it is a column because it
## is genuinely different per person rather than a constant somebody would have
## to remember to special-case: a child does not leave the village, a hunter
## covers ground.
##
## `focus` is what they are for, and it is the one column nothing reads yet
## beyond the colour of the band they wear. The roles come later; this is where
## they will hang, and it is already what decided who lives where.
##
## Waiting on their art, with the cells already measured. Ten of them live
## within half a minute's walk of where you wake up and ten are out where their
## trade is - the quarry, the deep forest, the marsh - which is the split to
## keep as they come back: a village you can see all of at once is a village
## with nothing behind it.
##
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
##	3: {"name": "Dorn", "home": Vector2i(72, 84), "focus": &"madera", "roam": 4},
##	4: {"name": "Enna", "home": Vector2i(104, 164), "focus": &"campo", "roam": 5},
##	5: {"name": "Fesk", "home": Vector2i(98, 170), "focus": &"", "roam": 3},
##	6: {"name": "Gala", "home": Vector2i(101, 167), "focus": &"fuego", "roam": 2},
##	7: {"name": "Hurn", "home": Vector2i(112, 132), "focus": &"caza", "roam": 8},
##	8: {"name": "Ika", "home": Vector2i(96, 166), "focus": &"cuero", "roam": 4},
##	9: {"name": "Juno", "home": Vector2i(60, 72), "focus": &"madera", "roam": 5},
##	10: {"name": "Kesh", "home": Vector2i(103, 172), "focus": &"", "roam": 3},
##	11: {"name": "Lira", "home": Vector2i(175, 75), "focus": &"piedra", "roam": 5},
##	12: {"name": "Mok", "home": Vector2i(94, 170), "focus": &"cuero", "roam": 2},
##	13: {"name": "Nara", "home": Vector2i(106, 169), "focus": &"campo", "roam": 5},
##	14: {"name": "Odro", "home": Vector2i(99, 163), "focus": &"fuego", "roam": 3},
##	15: {"name": "Pila", "home": Vector2i(212, 159), "focus": &"hierbas", "roam": 6},
##	16: {"name": "Quel", "home": Vector2i(120, 150), "focus": &"caza", "roam": 8},
##	17: {"name": "Rhea", "home": Vector2i(93, 165), "focus": &"hierbas", "roam": 3},
##	18: {"name": "Suna", "home": Vector2i(100, 174), "focus": &"", "roam": 3},
##	19: {"name": "Turok", "home": Vector2i(207, 149), "focus": &"pesca", "roam": 4},
##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`), because nobody has words yet -
## what they are about, more or less.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`main.gd`'s `_lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` and `after` say when a teacher sets off to find you: `&"cama"` the
## morning after your first night in your own bed, or `after` another teacher
## has taught you their tool, a little while after.
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
const KINDS := {
	0: {"name": "Ameka", "home": Vector2i(96, 126), "focus": &"pesca", "roam": 4,
		"says": [&"rod"]},
	1: {"name": "Bruk", "home": Vector2i(168, 91), "focus": &"piedra", "roam": 5,
		"says": [&"pick", &"stone"]},
	ELDER: {"name": "Urko", "home": Vector2i(102, 187), "focus": &"herramientas",
		"roam": 3, "says": [&"wood", &"arrow", &"axe"], "teaches": Toolkit.AXE,
		"builds": House.WORKSHOP, "site": Vector2i(102, 184), "comes": &"cama"},
	MASON: {"name": "Tarsa", "home": Vector2i(79, 181), "focus": &"piedra",
		"roam": 3, "says": [&"stone", &"arrow", &"pick"], "teaches": Toolkit.PICK,
		"builds": House.STONEYARD, "site": Vector2i(79, 178), "after": ELDER},
}

## The old man who lives at the edge of the clearing. Twenty, past the nineteen
## waiting for their art, so his sheet (`villager_20.png`) takes nobody's number.
const ELDER := 20
## The stonemason, who comes once Urko has taught you the axe, teaches the pick
## and wants a stoneyard: a workshop and a store for cut stone.
const MASON := 21

## How far a lesson has got, per teacher. Nothing at all is "not yet": they have
## not come. `COMING` is on the way to you, `ASKING` has told you what they want,
## `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered, so "has taught" is `>= TAUGHT`.
const COMING := 0
const ASKING := 1
const TAUGHT := 2
const BUILDING := 3
const HOUSED := 4


## Materials as pictures: each kind once, with how many in front of it as a
## number and a multiplier (`Speech` draws an int as "12x"), and `plus` between
## kinds. It used to be one picture per piece, so that nobody had to have
## invented numbers - which was true to the age and unreadable at twelve logs.
static func signs(amounts: Dictionary) -> Array:
	var row := []
	for resource: StringName in amounts:
		if not row.is_empty():
			row.append(&"plus")
		if amounts[resource] > 1:
			row.append(amounts[resource])
		row.append(resource)
	return row


## What a teacher draws when you first talk to them: the tool, and then what it
## is made of making it. The bill is the tool's own row, so the pictures and the
## price cannot disagree.
static func asking(kind: int) -> Array:
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	return [[tool], signs(Toolkit.KINDS[kind]["costs"]) + [&"arrow", tool]]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```

**`scripts/house.gd`**

```gdscript
class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## It used to be drawn - log walls rising up the screen from their ground lines, a
## thatch roof in courses, a ridge pole - because a hut is a box and a pitched
## roof and drawing it meant it would fit whatever `SIZE` was. PixelLab drew all
## three stages of it in the same three-quarter view the rest of the game is seen
## in, with more in them than the drawing ever had, and `SIZE` had been three since
## the day it was written. So the stages are pictures now, one per row of
## `house.png`, and the finished house has smoke coming out of it, which is the
## one thing that says somebody lives there. The house grew to five cells, and
## PixelLab drew it again, bigger - but at an angle, a diagonal house in a game
## seen from the front, so it filled the bottom of its square and left the back
## two rows empty. It is drawn a third time now, square on, as wide as its five
## cells and as tall as them, and its smoke is drawn here: PixelLab's came out
## as white sticks, so it is a few puffs that rise, drift and thin out, the way
## the fire's glow is.
##
## Its roof was a long ridge with tall plank gables at either end, which looked
## like one house cut out of a terrace. From the walls up it is drawn a fourth
## time, with a hipped roof - thatch down all four sides - and four walls of the
## same low height, so it stands on its own. Its door was then made big enough
## for him - in the finished picture by PixelLab, with the thatch lifted in an
## arch over it, and in the others by copying that door into them, because asked
## for separately each stage drew a door of its own width.
##
## And it goes up a picture at a time. It used to be the finished drawing cut
## off at a height, which put the top half of a door frame on bare earth; now
## every blow of the building puts up the next of `PICTURES`, each a PixelLab
## *state* of the finished house - asked for backwards, a piece taken away at a
## time, so they are all the same house on the same canvas.

## And there is more than one now. Urko's workshop goes up the same way, on the
## same five cells, a picture a blow - but it is a different building: an open
## shed on posts, then its thatch, then a bench, a sawhorse and a woodpile
## inside. So what differs between them is a row of `KINDS`, like everything
## else here, and the constants below are the house's row, kept by name because
## the house is what most of the game means by a house.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself. Five,
## where it was three: a house for a family in the middle of a clearing for a
## village, and big enough that walking round it to build it is a walk.
const SIZE := 5

const FLOOR := 0
const WALLS := 1
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
##
## `acts` is the gesture he works it with and `chips` what flies off each time -
## stones are set down crouching, logs are knocked in with both fists, and thatch
## is bent over and tucked - so that walking round the plot raising a stage looks
## like the stage it is.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 10}, "energy": 14,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## Where the house actually stands, in pixels from its node: the floor and its
## stone footing, read off the pictures. Not the five-cell square. The house is
## drawn square on and seen from above at an angle, so its floor is the front
## three rows of the square and the roof rises over the two behind - the square
## is what it covers, this is what it stands on, and the walk round it and its
## walls are this.
const PLAN := Rect2(-77.0, -14.0, 155.0, 95.0)

## The room inside the walls, where a night counts as a night under a roof.
const INSIDE := Rect2(-60.0, 2.0, 120.0, 62.0)

## The bottoms of the walls, which is what stops you: the back, the two sides,
## and the front either side of the doorway. Only once the walls are up.
const WALLED_IN := [
	Rect2(-77.0, -14.0, 155.0, 16.0), Rect2(-77.0, -14.0, 17.0, 95.0),
	Rect2(60.0, -14.0, 18.0, 95.0), Rect2(-77.0, 64.0, 58.0, 17.0),
	Rect2(19.0, 64.0, 59.0, 17.0),
]

## The doorway, between those two front walls: once the house is finished,
## stepping into it takes you indoors (`Interior`). As wide as the door drawn in
## it, which was made big enough for him - it used to be a hatch he could not
## have got his head through.
const DOOR := Rect2(-17.0, 66.0, 34.0, 15.0)
## Where he comes out: in front of the door, facing away from it.
const OUTSIDE := Vector2(0.0, 98.0)

## Where he goes to work on it, in pixels from the node, in the order he goes:
## round `PLAN` clockwise from the front, half a step outside it, stopping to
## work at the middle of each side (`true`) and only passing the corners
## (`false`), so he walks round the house rather than through it. It used to be
## the five-cell square, a step outside, which had him working the back of the
## floor from two cells behind it.
const ROUND := [
	[Vector2(0, 99), true], [Vector2(-95, 99), false], [Vector2(-95, 33), true],
	[Vector2(-95, -32), false], [Vector2(0, -32), true], [Vector2(96, -32), false],
	[Vector2(96, 33), true], [Vector2(96, 99), false], [Vector2(0, 99), false],
]

## Every picture of it, left to right on one row of `house.png`, from PixelLab
## through `pixellab.py objects`, standing on their base `BASE` pixels down the
## cell. The base goes on the near edge of the plot, which is where the front of
## the house meets the ground.
##
## The first is the plot as it is before anything is paid for: earth marked out
## with a stake at each corner. Then four per stage, one for each blow of the
## walk round it (`ROUND`), the fourth being the stage done: the footing, a
## third of the floor, two thirds, the floor; posts, the walls a third up, two
## thirds, full height; the bare rafters, the eaves thatched, two thirds, the
## finished house.
const SHEET := preload("res://assets/house.png")
const PICTURES := 13
const BLOWS := 4
const BASE := 167.0
## The first picture with walls high enough to hide him behind them, and so the
## first that fades while he is inside.
const WALLED := 6

## Where the smoke comes out, from the top left of the picture: the middle of
## the ridge, read off the sheet by eye.
const CHIMNEY := Vector2(104.0, 5.0)
## How many puffs are in the air at once, how long each one lasts, how high it
## gets and how far the wind takes it.
const PUFFS := 4
const PUFF_LIFE := 3.2
const PUFF_RISE := 30.0
const PUFF_DRIFT := 9.0
const SMOKE := Color(0.86, 0.85, 0.82)

## The workshop: three stages, two pictures each, so seven pictures with its plot
## (`workshop.png`). The frame first - posts, beams and the low back and side
## walls, which is when it starts to stop you - then the roof, then what makes
## it a carpenter's. No front wall and no door in one: the front is open, and
## walking in under the roof is going into its room (`Interior`), where Urko works
## and the wood is kept. It stands on the same floor and is walked round the same
## way as the house, because PixelLab drew it on the house's own canvas.
const WORKSHOP_STAGES := [
	{"name": "Armazón", "costs": {&"wood": 10}, "energy": 12,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
	{"name": "Taller", "costs": {&"wood": 8, &"stone": 4}, "energy": 8,
		"acts": Player.PLANT, "chips": Puff.WOOD},
]

## Tarsa's stoneyard: dry-stone walls first, then a roof of stone slabs on
## posts, then the stone worktable, the mallet and chisels, and a stack of cut
## blocks - a store as much as a workshop. Mostly stone, as it should be.
const STONEYARD_STAGES := [
	{"name": "Muros", "costs": {&"stone": 10, &"wood": 2}, "energy": 12,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Techo", "costs": {&"stone": 6, &"wood": 6}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Taller", "costs": {&"stone": 10, &"wood": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.STONE},
]

## A shed's walls: the house's back and sides (`WALLED_IN`), and no front.
const SHED_WALLS := [WALLED_IN[0], WALLED_IN[1], WALLED_IN[2]]
## The way into a shed: the front middle of its floor.
const SHED_DOOR := Rect2(-24.0, 44.0, 48.0, 30.0)

const HOME := 0
const WORKSHOP := 1
const STONEYARD := 2

## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` the material its
## room keeps (`Interior.ROOMS`' `store`), or nothing.
##
## The two workshops have no front wall, so their `door` is not a gap in one:
## it is the middle of the open front, under the roof, where walking in is going
## in. `OUTSIDE` is where he comes out of all three.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY,
		"stores": &""},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": &"wood"},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": &"stone"},
}

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on, and which of `KINDS` it is. Set both
## before adding the node to the tree.
var origin := Vector2i.ZERO
var kind := HOME

var _built := 0
## How much of the next stage is up, while he is building it: 0 is none of it,
## and a quarter more with every blow.
var _rising := 0.0
## Whether the plot is asking to be built on: it pulses, the way a prop does
## when `E` is aimed at it, once you are carrying a floor's worth.
var _beckon: Tween
var _glow := Color.WHITE
## The walls' body, and whether it is held open while he builds: the walk round
## the house starts wherever he pressed the key, which may well be indoors.
var _body: StaticBody2D
var _open := false
var _time := 0.0
var _roof := 1.0
var _roof_wanted := 1.0
var _fade: Tween


## Every cell a house centred here would cover. Static because the check for
## whether there is room has to happen *before* there is a house to ask.
static func footprint(centre: Vector2i) -> Array:
	var cells := []
	var reach := SIZE / 2
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(centre + Vector2i(x, y))
	return cells


func _ready() -> void:
	# A plot with nothing on it but its stakes: the floor is the first thing
	# that is built, and it is built the way the other two are.
	set_process(false)
	_body = StaticBody2D.new()
	for wall: Rect2 in row()["walls"]:
		_body.add_child(Grid.box(wall))
	add_child(_body)
	_solidify()


## Its row of `KINDS`.
func row() -> Dictionary:
	return KINDS[kind]


## What each stage costs and how it is built.
func stages() -> Array:
	return row()["stages"]


## Whether the walls stop you: once they are up, and not while he is building.
func solid() -> bool:
	return _built > row()["solid_after"] and not _open


## Holds the walls open while he walks round building, or shuts them again.
func hold_open(open: bool) -> void:
	_open = open
	_solidify()


func _solidify() -> void:
	if not _body:
		return
	for hold: CollisionShape2D in _body.get_children():
		hold.set_deferred("disabled", not solid())


## Whether his feet are in the doorway of a finished house, which is going in.
func at_door(at: Vector2) -> bool:
	return finished() and row()["door"].has_point(at - position)


## Whether a point of the world is indoors.
func inside(at: Vector2) -> bool:
	return row()["inside"].has_point(at - position)


## Whether he is at the house, for building it: on its square, or within a step
## of where it stands - which is where every walk round it ends.
func at_hand(cell: Vector2i, at: Vector2) -> bool:
	return covers(cell) or PLAN.grow(Grid.TILE_SIZE.x).has_point(at - position)


## Whether a cell is taken up by the house for someone walking round it: the
## cells whose middle is on its floor, once the walls are up.
func blocks(cell: Vector2i) -> bool:
	return solid() and PLAN.has_point(Grid.cell_to_world(cell) - position)


## Only for the smoke, so only once there is a roof for it to come out of.
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < stages().size() else DONE


func finished() -> bool:
	return _built >= stages().size()


## How many stages are up, for a saved game.
func built() -> int:
	return _built


func advance() -> void:
	_built += 1
	_rising = 0.0
	_solidify()
	set_process(finished() and row()["chimney"] != null)
	queue_redraw()


## Raises the stage being built to `part` of the way up, while he works on it.
func rise(part: float) -> void:
	_rising = part
	queue_redraw()


## Which picture is up: the plot, or how far the building has got, a picture a
## blow.
func picture() -> int:
	var blows: int = row()["blows"]
	return mini(_built * blows + roundi(_rising * blows), row()["pictures"] - 1)


## Makes the empty plot pulse, or stops it. Only ever the plot: once the floor
## is going in there is no doubt left about where the house is.
func beckon(on: bool) -> void:
	on = on and _built == 0 and _rising == 0.0
	if (_beckon != null) == on:
		return
	if _beckon:
		_beckon.kill()
		_beckon = null
		_set_glow(Color.WHITE)
		return
	_beckon = create_tween().set_loops()
	_beckon.tween_method(_set_glow, Color.WHITE, Harvestable.LIT, Harvestable.PULSE)
	_beckon.tween_method(_set_glow, Harvestable.LIT, Color.WHITE, Harvestable.PULSE)


func _set_glow(value: Color) -> void:
	_glow = value
	queue_redraw()


func covers(cell: Vector2i) -> bool:
	var away := cell - origin
	var reach := SIZE / 2
	return absi(away.x) <= reach and absi(away.y) <= reach


## Fades the roof while you are under it. Without this the house would be a place
## you can only be told you are inside of.
func show_inside(inside: bool) -> void:
	var wanted := ROOF_INSIDE if inside else 1.0
	if is_equal_approx(_roof_wanted, wanted):
		return
	_roof_wanted = wanted
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_roof, _roof, wanted, FADE)


func _set_roof(value: float) -> void:
	_roof = value
	queue_redraw()


## The picture it is up to, faded while you are inside it once it has walls to
## hide you - a floor has nothing to see through.
func _draw() -> void:
	var sheet: Texture2D = row()["sheet"]
	var size := sheet.get_size() / Vector2(row()["pictures"], 1)
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	var at := Vector2(-size.x * 0.5, front - row()["base"])
	var shown := picture()
	var tone := Color(_glow, _roof if shown >= row()["walled"] else 1.0)
	draw_texture_rect_region(sheet, Rect2(at, size),
		Rect2(Vector2(shown, 0) * size, size), tone)
	if finished() and row()["chimney"] != null:
		_smoke(at + row()["chimney"])


## Puffs on a staggered loop: each one is born small at the chimney, swells,
## leans with the wind and fades, and the next one is already on its way. Whole
## pixels, like everything else drawn over the art.
func _smoke(from: Vector2) -> void:
	var tone := Color(SMOKE, SMOKE.a * _roof)
	for i in PUFFS:
		var age := fmod(_time / PUFF_LIFE + float(i) / PUFFS, 1.0)
		var where := from + Vector2(sin(age * 4.0 + i) * 2.0 + age * PUFF_DRIFT,
			-age * PUFF_RISE)
		draw_circle(where.round(), roundf(2.0 + age * 3.5),
			Color(tone, tone.a * 0.8 * (1.0 - age)))
```

**`scripts/interior.gd`**

```gdscript
class_name Interior
extends Node2D

## The inside of a building, which is somewhere else.
##
## The house is drawn the way the rest of the world is, from above at an angle,
## and its roof faded while you were under it so you could see yourself indoors.
## That showed a room the size of the house's floor, which is five cells by
## three - enough to stand in, not enough to live in. So the door goes to a room
## of its own, seven cells by six: about three times the floor, which is a lie
## every game tells about houses and the one that makes the inside worth going to.
##
## It is not on the map. Each room stands at `AT` plus its own `SPACING` along,
## far outside the world, and going in is moving him there behind a blink;
## nothing about the world has to know, and `main.gd` stops asking the world
## about where he is while he is in one.
##
## Every building has one now, and they are rows of `ROOMS`, keyed by
## `House.KINDS`: your hut, Urko's carpentry and Tarsa's stoneyard. Each is one
## PixelLab `create_room`, used as it came: walls, floor and furniture painted
## together. Which is why the furniture needs `blocks` - a room picture has no
## idea what can be walked through. The two workshops have two things the hut
## does not: a `store`, the heap their material is kept in - the log stack, the
## stacked blocks - which is where you put down what you carry, and a `master`
## spot, where whoever works there is standing when you come in.

## Where the rooms stand: well outside the world and its border, so the camera
## can never show the world and a room together, nor two rooms.
const AT := Vector2(-4096.0, -4096.0)
const SPACING := Vector2(0.0, -4096.0)

## The walls round a seven-by-six floor with a doorway in the middle of the
## bottom one, which all three rooms are.
const WALLS := [
	Rect2(0, 0, 256, 48), Rect2(0, 0, 16, 256), Rect2(240, 0, 16, 256),
	Rect2(0, 240, 112, 16), Rect2(144, 240, 112, 16),
]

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
## waiting to be split, and the stacked cut blocks, its store.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96)},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160)},
}

const DOOR := Rect2(112, 242, 32, 14)
const ARRIVE := Vector2(128, 224)

## How close to the store his feet have to be for the action key to reach it.
const STORE_REACH := 24.0

## What lies round the room, where the world would be.
const OUTSIDE := Color(0.05, 0.04, 0.03)

## Which room this is: a `House` kind. Set before adding it to the tree.
var kind := House.HOME


## Every room, each at its own place, ready to be added.
static func build_all() -> Dictionary:
	var rooms := {}
	for kind: int in ROOMS:
		var room := Interior.new()
		room.kind = kind
		room.position = AT + SPACING * kind
		rooms[kind] = room
	return rooms


func _ready() -> void:
	var body := StaticBody2D.new()
	for block: Rect2 in WALLS + ROOMS[kind]["blocks"]:
		body.add_child(Grid.box(block))
	add_child(body)


## Where he appears, coming in.
func arrival() -> Vector2:
	return position + ARRIVE


## Whether his feet are in the doorway, on the way out.
func leaving(at: Vector2) -> bool:
	return DOOR.has_point(at - position)


## Where whoever works here stands, in the world.
func master_spot() -> Vector2:
	return position + ROOMS[kind]["master"]


## Whether he is close enough to the store to put something in it.
func at_store(at: Vector2) -> bool:
	var store: Rect2 = ROOMS[kind]["store"]
	return store.has_area() and store.grow(STORE_REACH).has_point(at - position)


## The room, for the camera to sit on.
func view() -> Rect2:
	return Rect2(position, ROOMS[kind]["picture"].get_size())


func _draw() -> void:
	# Dark all round, so there is no world to see past the walls whatever size the
	# screen is.
	var picture: Texture2D = ROOMS[kind]["picture"]
	var room := picture.get_size()
	draw_rect(Rect2(-room * 4.0, room * 9.0), OUTSIDE)
	draw_texture(picture, Vector2.ZERO)
```

**`scripts/ground.gd`**

```gdscript
extends Node2D

## The ground, drawn one screenful at a time.
##
## There used to be a `Sprite2D` for every cell, built in `_ready()`. At 40x40
## that is 3136 nodes and nobody notices; at 280x280 it is ninety-six thousand,
## and the game never gets as far as the first frame.
##
## So the ground is not nodes any more, it is a `_draw`. `World.ground_of` can
## answer what any cell looks like without being asked first, so there is nothing
## to build and nothing to keep: this walks the cells the camera can actually see
## - about six hundred of them - and draws those. Which is the same reasoning the
## highlight, the energy bar and the hut were already drawn under, applied to the
## one thing in the game there is far too much of.
##
## It redraws when the visible rectangle changes and not otherwise, so standing
## still costs nothing and walking costs one redraw every 32 pixels. A redraw used
## to ask `World` about every cell on screen again, which is 25 milliseconds of
## patches and noise - a dropped frame every time you crossed a cell, and with the
## camera easing after you, the whole screen jumped. So each cell's answer is kept
## the first time it is asked (`_tiles`, `_adorns`), and a redraw is only drawing:
## walking a row along asks about the one new row. That is not storing the world -
## it is remembering what you have looked at, and the world is a function, so the
## answer kept is the answer it would give again.

## The one tile that is not geography: what you leave behind when you sow.
## Everything else comes from `World`, which is a function of the cell and cannot
## know about it - so the cells you have *changed* are kept here, and there are
## only ever a handful. The hut used to lay a floor tile here too; its PixelLab
## drawing brings its own stone floor, and a square of tiles behind it was a
## second floor sticking out round the first.
const TILLED := preload("res://assets/tile_tilled.png")

## How many cells beyond the view to draw. One would do; two means a redraw can
## land a frame late without a bare stripe appearing at the edge of the screen.
const MARGIN := 2

var _changed := {}  # Vector2i -> Texture2D
## Cells something has been built over, where nothing may grow any more.
var _covered := {}  # Vector2i -> true
var _shown := Rect2i()
## Cell -> `World.ground_of(cell)`, for every cell that has been on screen.
var _tiles := {}
## Cell -> `World.adorn_at(cell)`, the same way.
var _adorns := {}

## Where the flowers go, handed in by `main.gd`: a Y-sorted node among the
## entities. A flower is not ground. Drawn here, under everything, it was a
## picture of a flower printed on the grass, and he walked over its head; as a
## sprite sorted by its base, it stands in front of his feet when he is behind
## it, the way a tree does. It has no body - you walk through flowers - and only
## the ones in view exist, the same cells this draws, so a meadow is a few
## hundred sprites at most and they come and go as the view moves.
var flowers: Node2D

## How fast a flower sways, in frames a second; how often a gust comes, in those
## frames; and how many frames later it reaches the next cell to the east.
const BREEZE_FPS := 9.0
const GUST := 54
const LAG := 2
var _wind := 0.0
var _beat := -1
## Cell -> the flower's `Sprite2D`, for the cells in view that have one.
var _blooms := {}
## Cell -> the pieces of neighbouring ground drawn over its edges, the same way.
var _edges := {}

## How far a neighbour's ground reaches into a cell, in pixels: at least `REACH.x`,
## at most `REACH.y`, wandering between along the edge. Into a strip of sand bank
## it reaches half as far, because the sand is only a few pixels wide before the
## water starts and grass on the water is worse than a straight line.
const REACH := Vector2(3.0, 13.0)
## How often the edge changes its mind about how far it reaches, in pixels. A
## point every `STEP` pixels and a straight line between, so the edge is a line
## drawn in pixels rather than a curve smoothed by the GPU.
const STEP := 2
const WOBBLE := 6


## How many cells the caches may hold before the ones far from the view are
## dropped, and how far is far, in cells. A screen is about six hundred cells,
## and the caches are only worth having for the ones you might walk back over;
## without a bound they held every cell ever seen, polygons and all.
const KEEP := 6000
const KEEP_NEAR := 24


func _process(delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		_show_flowers()
		if _tiles.size() > KEEP:
			_forget_far()
	_breeze(delta)


## Lets go of what the caches hold for cells well out of view. Asking again gives
## the same answer, which is what makes them caches.
func _forget_far() -> void:
	var near := _shown.grow(KEEP_NEAR)
	for cache: Dictionary in [_tiles, _adorns, _edges]:
		for cell: Vector2i in cache.keys():
			if not near.has_point(cell):
				cache.erase(cell)


## The breeze through the flowers: a gust every `GUST` beats, blowing from the
## west, so it reaches each flower `LAG` beats per cell later than the one to its
## left and crosses a meadow as a wave. A flower sways through its frames as the
## gust passes and stands still at rest the rest of the time - a meadow that
## swayed all the time, every flower on its own beat, was a meadow shivering.
## Only on a new beat, and only the flowers in view.
func _breeze(delta: float) -> void:
	_wind += delta * BREEZE_FPS
	var beat := int(_wind)
	if beat == _beat:
		return
	_beat = beat
	for cell: Vector2i in _blooms:
		var through := posmod(beat - cell.x * LAG - World.roll(cell, 3571) % 3, GUST)
		var bloom: Sprite2D = _blooms[cell]
		bloom.frame_coords.x = through if through < World.DECOR_FRAMES else 0


## Lays soil over a cell, for good. Takes the texture rather than a name because
## the two callers already know which one they mean.
func change(cell: Vector2i, tile: Texture2D) -> void:
	_changed[cell] = tile
	_pick(cell)
	queue_redraw()


## Keeps the flowers off cells something now stands on: the house, which is
## drawn from its front edge up and would have them poking out round its walls,
## and a fire, which would have one standing in its flames.
func cover(cells: Array) -> void:
	for cell in cells:
		_covered[cell] = true
		_pick(cell)
	queue_redraw()


func till(cell: Vector2i) -> void:
	change(cell, TILLED)


## Which cells the camera can see, in cells. The canvas transform is what the
## camera does to the world, so undoing it turns the screen back into a rectangle
## of world - and this node sits at the world origin, so that is the whole sum.
func _in_view() -> Rect2i:
	var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() \
		* get_viewport_rect()
	var from := Grid.world_to_cell(seen.position) - Vector2i.ONE * MARGIN
	var to := Grid.world_to_cell(seen.end) + Vector2i.ONE * MARGIN
	return Rect2i(from, to - from)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var at := Grid.cell_to_world(cell) - half
			var tile: Texture2D = _changed.get(cell)
			if tile:
				draw_texture(tile, at)
				continue
			var ground: Array = _tiles.get(cell, [])
			if ground.is_empty():
				ground = World.ground_of(cell)
				_tiles[cell] = ground
			draw_texture_rect_region(ground[0],
				Rect2(at, Grid.TILE_SIZE), ground[1])

	# The frontiers, in a pass of their own for the same reason as the flowers:
	# a neighbour's ground reaching into this cell would be drawn over by the
	# cell's own tile if it came first.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _changed.has(cell):
				continue
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])


## Brings the flowers in view into being and lets the ones out of view go.
func _show_flowers() -> void:
	if not flowers:
		return
	for cell: Vector2i in _blooms.keys():
		if not _shown.has_point(cell):
			_blooms[cell].queue_free()
			_blooms.erase(cell)
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _blooms.has(cell) or _changed.has(cell) or _covered.has(cell):
				continue
			var frame: int = _adorns.get(cell, -2)
			if frame == -2:
				frame = World.adorn_at(cell)
				_adorns[cell] = frame
			if frame < 0:
				continue
			var bloom := Sprite2D.new()
			bloom.texture = World.DECOR
			bloom.hframes = World.DECOR_FRAMES
			bloom.vframes = int(World.DECOR.get_height() / World.DECOR_CELL.y)
			bloom.frame_coords = Vector2i(0, frame)
			# The node on its base, which is what it is sorted by: in the lower
			# half of the cell, and shoved about a little like the props, so a
			# meadow is not planted in rows.
			bloom.position = Grid.cell_to_world(cell) \
				+ (World.prop_offset(cell) * 0.5).round() + Vector2(0.0, 8.0)
			bloom.offset.y = World.DECOR_CELL.y * 0.5 - World.DECOR_BASE
			if World.roll(cell, 7727) < Bees.SHARE:
				var bees := Bees.new()
				bees.salt = World.roll(cell, 9091) / 100.0
				bees.count = 1 + World.roll(cell, 6133) % 2
				bloom.add_child(bees)
			flowers.add_child(bloom)
			_blooms[cell] = bloom


## Takes away the flower on a cell, if there is one: it has just been dug up or
## built over.
func _pick(cell: Vector2i) -> void:
	if _blooms.has(cell):
		_blooms[cell].queue_free()
		_blooms.erase(cell)


## The pieces of neighbouring ground that reach into a cell, each as
## `[texture, points, uvs]`, ready to draw.
##
## A frontier used to be a dither: cells near the line swapped their whole tile
## for the neighbour's, and a field of 32-pixel squares is a frontier drawn in
## squares. Now each zone stays inside its own cells and the line is drawn: where
## a cell meets a different ground on one of its four sides, that ground reaches
## a few pixels into it along a ragged edge. Which one reaches into which is the
## zone with the higher number into the lower - any order would do, so long as
## it is always the same - and land always into water and into sand bank, which
## rounds the ponds and roughens the line where the grass meets the beach. A
## path reaches into everything it runs through.
func _frontier(cell: Vector2i) -> Array:
	var mine := World.look_of(cell)
	var out := []
	for side: Vector2i in World.SIDES:
		var theirs := World.look_of(cell + side)
		if not _reaches(theirs, mine):
			continue
		var reach := REACH * (0.5 if mine == World.BANKED else 1.0)
		var points := _ragged(cell, side, reach)
		# The neighbour's own tile, folded back over the edge the two cells
		# share: the pixel just inside this cell is the one just inside that
		# one. Asking what this cell would be as that zone was the first try,
		# and the tile that comes back can be one with the tileset's dark
		# rim on it, which drew a black line round every pond.
		var tile: Array = World.ground_of(cell + side)
		var texture: Texture2D = tile[0]
		var region: Rect2 = tile[1]
		var corner := Grid.cell_to_world(cell + side) - Grid.TILE_SIZE * 0.5
		var uvs := PackedVector2Array()
		for point in points:
			var at := point - corner
			uvs.append((region.position + Vector2(_fold(at.x), _fold(at.y))) \
				/ texture.get_size())
		out.append([texture, points, uvs])
	return out


## Whether ground that looks like `theirs` reaches into a cell that looks like
## `mine`. Only land reaches, and never a bank: sand is drawn against the water
## it faces and has nothing to say to the cell beside it.
func _reaches(theirs: int, mine: int) -> bool:
	if theirs == mine or theirs == World.BANKED or mine == World.ROADED:
		return false
	# A path is trodden into whatever it runs through, and nothing grows back
	# over its edge: it reaches into the land beside it and nothing reaches into
	# it.
	if theirs == World.ROADED:
		return mine != World.BANKED and World.ZONES[mine]["walk"]
	# A brook is water you can wade, but it is still water: the banks reach
	# into it, not it into them, or it would spread into a marsh.
	if theirs == World.ARROYO:
		return false
	if mine == World.ARROYO:
		return World.ZONES[theirs]["walk"]
	if not World.ZONES[theirs]["walk"]:
		return false
	if mine == World.BANKED or not World.ZONES[mine]["walk"]:
		return true
	return theirs > mine


## The outline of the piece that reaches in from `side`: the shared edge, then
## back along it at a depth that wanders.
##
## The depth is a function of where on the map the point is, not of the cell, so
## the next cell along the same frontier picks up the edge exactly where this one
## leaves it. Where the frontier turns a corner and stops, the depth runs down to
## nothing over the last few pixels, so a point of one ground sticking into
## another comes to a point rather than ending in a square.
func _ragged(cell: Vector2i, side: Vector2i, reach: Vector2) -> PackedVector2Array:
	var size := Grid.TILE_SIZE.x
	var corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
	var along := Vector2(absi(side.y), absi(side.x))
	var inward := -Vector2(side)
	var start := corner + (Vector2(side).clamp(Vector2.ZERO, Vector2.ONE) * size)
	var mine := World.look_of(cell)
	var theirs := World.look_of(cell + side)
	var step := Vector2i(along)
	# Whether the frontier carries on past each end of this edge. It does if the
	# cell along is the same and so is its neighbour across, or if the cell along
	# is already the other ground, which is a corner going the other way.
	var goes_back := _continues(cell - step, side, mine, theirs)
	var goes_on := _continues(cell + step, side, mine, theirs)
	var points := PackedVector2Array([start])
	for t in range(0, int(size) + 1, STEP):
		var at := start + along * t
		var depth := _depth(at.dot(along), at.dot(Vector2(absi(side.x), absi(side.y))),
			reach)
		if not goes_back:
			depth *= clampf(t / (size * 0.5), 0.0, 1.0)
		if not goes_on:
			depth *= clampf((size - t) / (size * 0.5), 0.0, 1.0)
		var point := at + inward * roundf(depth)
		# A tapered end puts a point on the corner it starts from, and a polygon
		# with the same point twice is one Godot cannot cut into triangles - it
		# draws nothing at all, without a word.
		if point != points[points.size() - 1]:
			points.append(point)
	if points[points.size() - 1] != start + along * size:
		points.append(start + along * size)
	return points


## A coordinate outside a 32-pixel tile, mirrored back into it, in pixels of the
## tile. The caller divides by the texture's size, because `draw_polygon`'s uvs
## are normalised - pixels draw nothing recognisable.
func _fold(v: float) -> float:
	var size := Grid.TILE_SIZE.x
	if v < 0.0:
		return -v
	if v > size:
		return size * 2.0 - v
	return v


func _continues(next: Vector2i, side: Vector2i, mine: int, theirs: int) -> bool:
	var there := World.look_of(next)
	return there == theirs or (there == mine and World.look_of(next + side) == theirs)


## How far in the edge is at a point `u` along a frontier line at `line`: value
## noise, a roll every `WOBBLE` pixels eased between, scaled into `reach`.
func _depth(u: float, line: float, reach: Vector2) -> float:
	var k := floori(u / WOBBLE)
	var t := u / WOBBLE - k
	t = t * t * (3.0 - 2.0 * t)
	var row := int(line)
	var a := World.roll(Vector2i(k, row), 2654435) / 100.0
	var b := World.roll(Vector2i(k + 1, row), 2654435) / 100.0
	return lerpf(reach.x, reach.y, lerpf(a, b, t))
```

**`scripts/bees.gd`**

```gdscript
class_name Bees
extends Node2D

## A bee or two round a flower, now and then.
##
## Drawn, not imported, like the rest of the small things: a bee on this screen
## is a few pixels of body and a flicker of wing, and a PixelLab sprite of that
## would be a picture of a dozen pixels. It is a child of the flower it visits, so
## it is made and freed with the flower (`ground.gd`'s `_show_flowers`) and costs
## nothing anywhere you are not looking.
##
## Only some flowers ever get one (`SHARE`), and those only for part of a visit
## (`STAY` of every `VISIT`): the bees fly in from off to one side, wander round
## the flower head and fly off again. Each flower is at its own point in that
## cycle (`salt`), so a meadow has a bee here and a bee there and never all at
## once.

## How many flowers in a hundred have bees at all.
const SHARE := 10
## Seconds from one visit to the next, and the part of it they are there for.
const VISIT := 16.0
const STAY := 0.4
## How long, as a share of the stay, coming in and going off take.
const FLIGHT := 0.18
## How far round the flower a bee wanders, and how high over its base it
## hovers: over the flower heads rather than on them, because an amber bee on a
## dandelion is a bee nobody sees.
const ORBIT := Vector2(10.0, 4.0)
const HOVER := 33.0
## How far away it comes in from.
const AWAY := Vector2(70.0, -40.0)

const BODY := Color(0.86, 0.55, 0.10)
const STRIPE := Color(0.10, 0.07, 0.05)
const WING := Color(0.96, 0.98, 1.0, 0.95)

## No bees at night. Written by `main.gd` when the phase changes, because it is
## the clock's to know and there may be hundreds of these.
static var out := true

## Where this flower's visit is in the cycle, 0 to 1, and how many come.
var salt := 0.0
var count := 1

var _time := 0.0
var _was_showing := true


func _process(delta: float) -> void:
	_time += delta
	# Redrawn only while there is a bee to draw, or on the frame the last one
	# leaves: most of a visit, and all night, there is nothing here.
	var showing := out and fmod(_time / VISIT + salt, 1.0) <= STAY
	if showing or _was_showing:
		queue_redraw()
	_was_showing = showing


func _draw() -> void:
	if not out:
		return
	var cycle := fmod(_time / VISIT + salt, 1.0)
	if cycle > STAY:
		return
	# 0 while flying in or off, 1 once there: the swirl round the flower is the
	# same throughout and the distance is laid on top of it.
	var there := clampf(minf(cycle, STAY - cycle) / (STAY * FLIGHT), 0.0, 1.0)
	var coming := cycle < STAY * 0.5
	for i in count:
		var turn := _time * (2.6 + i * 0.9) + i * 2.4 + salt * 40.0
		var at := Vector2(cos(turn), sin(turn * 1.7)) * ORBIT + Vector2(0.0, -HOVER)
		var off := AWAY * Vector2(-1.0 if coming else 1.0, 1.0)
		at += off * (1.0 - there) * (1.0 - there)
		at = at.round()
		# Four pixels by three, head to one side: amber with two dark bands, and
		# the head the way it is going, roughly.
		var left := sin(turn) > 0.0
		draw_rect(Rect2(at, Vector2(4.0, 3.0)), BODY)
		draw_rect(Rect2(at + Vector2(1.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(3.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(0.0 if left else 3.0, 1.0), Vector2(1.0, 1.0)),
			STRIPE)
		# The wings beat too fast to see, so they are drawn as a blur that is up
		# one frame and spread the next.
		if int(_time * 24.0 + i) % 2 == 0:
			draw_rect(Rect2(at + Vector2(0.0, -2.0), Vector2(2.0, 2.0)), WING)
			draw_rect(Rect2(at + Vector2(2.0, -2.0), Vector2(2.0, 2.0)), WING)
		else:
			draw_rect(Rect2(at + Vector2(1.0, -1.0), Vector2(2.0, 1.0)), WING)
```
