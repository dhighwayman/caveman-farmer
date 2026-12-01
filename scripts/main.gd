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
## How close to a fire you are by it, in pixels: near enough for a cold one to
## ask you for its wood, and for a burning one to be the one you came back to.
const FIRE_ASKS := 80.0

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

## How far a spear flies, in pixels: about twice how near an animal lets you
## come (`Critter.SCARE`), so there is a moment to throw before it goes. What a
## throw takes out of you, and how often it lands on one sitting still and on
## one already running.
const THROW_REACH := 220.0
const THROW_ENERGY := 3
const HIT_SITTING := 70
const HIT_RUNNING := 30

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
@onready var _bench: Bench = $Bench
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
## Whose bench is open, or was last: who is making for you, or -1.
var _maker := -1
## Whether he has been away from every burning fire since the game began: he
## wakes beside the hearth, and coming back to a fire is the moment to think
## what it is for - not the moment he opens his eyes.
var _left_fire := false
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
## Whether something is being shown rather than played - a tool changing hands
## (`_exchange`), the camera off at a new site (`_show_site`) - and which site.
var _handing := false
var _showing: House = null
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
## Which zone you are in, for its music. `-1` is no zone at all, so waking up
## starts the plain's.
var _zone := -1


func _ready() -> void:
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
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()
	_quit.save_requested.connect(_save)
	if SaveGame.resume:
		SaveGame.resume = false
		_load(SaveGame.read())
	else:
		_wake()


## How long the camera takes to go over to a new building site, how long it
## stays there, and how long it takes to come back.
const SHOW_GO := 1.2
const SHOW_HOLD := 2.0
const SHOW_BACK := 0.9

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
	# The place's music starts under the painting, not after it: the jukebox
	# plays through a pause, and the zone check that would start it waits for
	# the game. Asking again then for the same piece changes nothing.
	_jukebox.play(World.ZONES[World.zone_at(_player_cell())]["music"])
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
		_room.store_lit = _storable() != &""
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		_room.ask(_room.near_hearth(_player.position), RELIGHT)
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
		building.ask(shown or not _building and building.near(_player.position))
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


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building or _handing:
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			_all.reduce(func(cells: Array, b: House) -> Array:
				return cells + House.footprint(b.origin), []),
			_fires.keys(), _decks.keys(), _village.whereabouts(), _seen_map)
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
	if building == _house:
		_thought.think(&"bajo_techo")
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
	var cell := Grid.world_to_cell(walker.position)
	if not _decks.has(cell):
		_tracks.press(walker, World.print_of(cell))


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
# People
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
		# Their house, over there: what it wants, it asks for itself.
		person.say([[&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if row.has("teaches") and state >= Folk.TAUGHT \
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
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
		person.say([Speech.signs(missing)])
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
	_village.next_after(who)
	var builds: bool = Folk.KINDS[who].has("builds")
	if builds:
		_found_site(who)
	_refresh_craft()
	await _exchange(person, costs, kind)
	if not is_instance_valid(person):
		return
	# The price was the exchange itself; what is left to say is what it was for.
	person.say([[Toolkit.KINDS[kind]["sign"]]])
	await person.finished_speaking
	if not is_instance_valid(person):
		return
	if builds:
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
	else:
		_village.send_home(who)


## The exchange, played out (`Handover`): he holds his hands out, what he pays
## flies to them a piece at a time, they lean in with what they made and it
## flies back into his hands. All of it has already happened in the bag; this is
## only the seeing of it, and nothing else starts until it is over.
func _exchange(person: Villager, costs: Dictionary, kind: int) -> void:
	_handing = true
	_player.still = true
	_player.face(person.position - _player.position)
	_player.act(Player.GIVE)
	var paid := Handover.pay(_entities, costs, _player.position, person.position)
	if paid:
		await paid.landed
	if is_instance_valid(person):
		person.reach_out(_player.position)
		var made := Handover.throw(_entities, Toolkit.KINDS[kind]["icon"],
			person.position, _player.position)
		# Hands out again to take it, unless they never went down.
		_player.act(Player.GIVE)
		await made.landed
	_sound.play(&"craftear")
	_show_tools()
	_player.still = false
	_handing = false


## A building just staked out is somewhere you have not looked yet: the camera
## goes over to it, lets it pulse and ask for a moment, and comes back. He stands
## and waits meanwhile, so you are looking at the plot and not at him.
func _show_site(site: House) -> void:
	_handing = true
	_player.still = true
	_showing = site
	var camera: Camera2D = _player.get_node("Camera2D")
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "offset",
		site.position + House.PLAN.get_center() - _player.position, SHOW_GO)
	tween.tween_interval(SHOW_HOLD)
	tween.tween_property(camera, "offset", Vector2.ZERO, SHOW_BACK)
	await tween.finished
	_showing = null
	_player.still = false
	_handing = false


## A teacher's building, staked out where they say - `site` in their row - and
## waiting for you to put it up: the action key beside it, a stage at a time,
## like yours.
func _found_site(who: int) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_village.lessons[who] = Folk.BUILDING
	if not _sites.has(who):
		_sites[who] = _found(row["builds"], row["site"])


## And then they say so: they draw it for you, and go and wait by it.
func _ask_for_a_house(who: int, person: Villager) -> void:
	person.say([[&"house", &"arrow", &"plot"]])
	person.go(Folk.KINDS[who]["home"], 1)


## Their house is up: they move in, and say what they are about now that they
## have somewhere to be it.
func _housed(who: int) -> void:
	_village.lessons[who] = Folk.HOUSED
	var person: Villager = _village.folk.get(who)
	if person:
		person.say([Folk.KINDS[who]["says"]])


# --------------------------------------------------------------------------
# The world round him
# --------------------------------------------------------------------------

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
## It matters because working something can mean standing *in* it - a crop, a
## bush, a fire - and both sprites then sit on the same `y`, where whoever was
## added last wins: a swing would happen behind a bush planted after you. Being last is the one place where "you are in front" is the right answer,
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

## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the thoughts need no state of their own.
func _notice(cell: Vector2i) -> void:
	# A floor's worth in the bag is the moment to say where it goes. The plot
	# pulses as well (`_process`), so the picture has somewhere to point.
	if _house.next_stage() == House.FLOOR and _house.given.is_empty() \
			and Bag.enough(_bag.carried, _house.needs()):
		_thought.think(&"cimientos")


## Whether the bag holds any of what something wants.
func _carries_any(wanted: Dictionary) -> bool:
	for resource: StringName in wanted:
		if _bag.carried.get(resource, 0) > 0:
			return true
	return false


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


## Drops a seed into the open furrow underfoot. Everything it needs has
## somewhere to say so.
func _sow(cell: Vector2i) -> void:
	# The seed has to be in a slot you have chosen, which is what the four
	# boxes at the end of the quick bar are for. It used to be a setting in the
	# workshop and a line of text in a corner, and a choice you make while working
	# does not belong three keys deep in a menu.
	if _bag.seeds_of(_bag.sowing) <= 0:
		_hud.deny_seed()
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
	# With a spear in your hands, an animal in range is what the key is for.
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			_hunt(prey)
			return
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it.
	if _build():
		return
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
		# Nothing to work underfoot, so where you are and what is in your hands
		# decide what that key means: beside a burning fire you lie down to
		# sleep, the rod casts a line, the hoguera goes in the ground, an open
		# furrow takes a seed, the hoe breaks new ground, and on a bank with
		# nothing else to do it lays a bridge. One key for all of it, because
		# what he can do is always plain from where he is.
		if _fire_near(cell):
			_sleep()
		elif _bag.held == Toolkit.FIRE:
			_light_fire(cell)
		elif _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _tilled.has(cell) and not _crops.has(cell):
			_sow(cell)
		elif _bag.held == Toolkit.HOE:
			_till(cell)
		else:
			_lay_bridge(cell)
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


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	# Grain goes in the bag like anything else, ten of a crop at most: a full
	# bag of it is a walk to the granary first.
	if _bag.seeds_full(crop.kind):
		if _player.act(Player.STRAIN):
			_sweat()
		_hud.deny_seed()
		return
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
	if _bag.seeds_of(kind) <= 0:
		_hud.deny_seed()
		return
	_bag.sowing = kind
	_show_seeds()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_bag.all_seeds(), _bag.sowing)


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
	_player.tired = _tired()
	# The one place energy leaves is the one place that can notice you are spent.
	if _tired():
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
# Hunting
# --------------------------------------------------------------------------

## The nearest animal a spear would reach, or nobody.
func _prey() -> Critter:
	var best: Critter = null
	var nearest := THROW_REACH
	for critter: Critter in _streamer.critters.values():
		var away := critter.position.distance_to(_player.position)
		if away < nearest:
			nearest = away
			best = critter
	return best


## Throws the spear at an animal: he turns to it, draws back and hurls, and the
## spear flies to where it was (`Handover`, the same arc a gift takes). It wears
## with every throw, landed or not. A hit gives its meat - asked of the bag
## before anything is spent, like every other gathering - and a miss only
## flashes the meat counter: the animal was already watching you, and runs or
## sits as it would have anyway.
func _hunt(prey: Critter) -> void:
	if _full(&"meat") or not _has_energy(THROW_ENERGY):
		return
	_player.face(prey.position - _player.position)
	if not _player.act(Toolkit.KINDS[Toolkit.SPEAR]["acts"]):
		return
	_spend(THROW_ENERGY)
	_wear(Toolkit.SPEAR)
	var chance := HIT_RUNNING if prey.running() else HIT_SITTING
	await _player.action_hit
	if not is_instance_valid(prey):
		return
	var spear := Handover.throw(_entities, Toolkit.KINDS[Toolkit.SPEAR]["icon"],
		_player.position, prey.position)
	await spear.landed
	if not is_instance_valid(prey):
		return
	if randi() % 100 < chance:
		_sound.play(&"golpe")
		var meat: int = Critter.KINDS[prey.kind]["meat"]
		prey.hunted()
		_on_gathered(&"meat", meat)
	else:
		_hud.deny_catch(&"meat")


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


## A fire on the ground at a cell, burning. Shared by lighting one and by loading
## a game that had one.
func _place_fire(cell: Vector2i) -> Campfire:
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.everlasting = cell == World.HEARTH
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
func _sleep() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	# Indoors the fire is the hearth, which whoever sent him to bed has
	# already seen burning; the room with the roof over it is the whole of a
	# night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:
		_hud.deny_energy()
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
	# The hearth burns through the night and is ash by morning.
	_rooms[House.HOME].lit = false
	# Never less than you lay down with. A rough night tops you up to what bare
	# ground allows; it does not take away what an early night had left you.
	_energy = maxi(_energy, MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP))
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if indoors:
		# The first night under his own roof. The old man has seen the house go
		# up, and comes round in the morning, when he steps out.
		for who: int in Folk.KINDS:
			if Folk.KINDS[who].get("comes", &"") == &"cama" \
					and not _village.lessons.has(who):
				_village.send_for(who)


## The action key at a building that still has something to put up: it hands
## over what the next stage wants, and once nothing is missing, puts it up.
## Returns whether there was one at hand - close enough for it to be asking,
## because a house you can finish from across the field is a menu entry, not a
## place.
func _build() -> bool:
	# Yours, or a teacher's once they have shown you where.
	var site: House = null
	for building: House in _all:
		if not building.finished() and building.near(_player.position):
			site = building
			break
	if not site:
		return false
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
		return true
	# Everything is there: the work itself, if there is the strength for it.
	var stage: Dictionary = site.stages()[site.next_stage()]
	if not _has_energy(stage["energy"]):
		return true
	_spend(stage["energy"])
	_sound.play(&"construir")
	site.ask(false)
	_refresh_craft()
	_raise(site)
	return true


## Builds the stage that has just been given everything it wanted, by walking round the house and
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
	var pieces := _pieces(stage["costs"])
	site.hold_open(true)
	for spot: Array in House.ROUND:
		var at: Vector2 = site.position + spot[0]
		_player.walk_to(at, BUILD_HURRY)
		await _player.arrived
		if not spot[1]:
			continue
		_player.face(middle - at)
		_use(pieces, done, works, at, middle)
		_player.act(stage["acts"])
		await _player.action_hit
		_sound.play(ACTION_SOUNDS.get(stage["acts"], &"golpe"))
		var chips := Puff.of(stage["chips"])
		chips.position = at.lerp(middle, 0.35)
		_entities.add_child(chips)
		done += 1
		site.rise(float(done) / works)
	site.hold_open(false)
	site.advance()
	_building = false
	_site = null
	_refresh_craft()
	var who := _owner_of(site)
	if who >= 0 and site.finished():
		_housed(who)


## What a stage was paid with, one entry per piece: what he works into it.
func _pieces(costs: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for resource: StringName in costs:
		for i in costs[resource]:
			out.append(resource)
	return out


## Blow `done` of `works` uses up its share of the pieces: each flies from his
## hands into the middle of the floor (`Handover`) as he swings, so the materials
## you handed the building are seen going into it rather than just gone.
func _use(pieces: Array[StringName], done: int, works: int, at: Vector2, spot: Vector2) -> void:
	var first := done * pieces.size() / works
	var last := (done + 1) * pieces.size() / works
	for n in range(first, last):
		Handover.throw(_entities, Handover.ICONS[pieces[n]], at, spot - Handover.HANDS,
			(n - first) * Handover.STAGGER)


## Lays planks over the water in front of you, if there is water with land
## beyond it on one of the four sides - on a bank there is only ever one - and
## you can pay for them; `_pay_for` says so if you cannot.
func _lay_bridge(cell: Vector2i) -> void:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			return
		_place_bridge(span, step)
		# The walls were built when those cells were still water.
		_stream()
		return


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


## Lights the fire in the middle of the hut: the wood a cold hearth takes
## (`RELIGHT`), a crouch, and it burns until morning.
func _light_hearth() -> void:
	if not _bag.can_pay(RELIGHT):
		_hud.deny_materials(_bag.shortfall(RELIGHT))
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	_pay(RELIGHT)
	_spend(FIRE_ENERGY)
	await _player.action_hit
	_sound.play(&"hoguera")
	_room.lit = true


## What the store here would take off you if you pressed the action key now -
## its material (or seed, in the granary), with you beside its heap and some of
## it in the bag - or nothing.
func _storable() -> StringName:
	var keeps: StringName = _inside_of.row()["stores"]
	if keeps == &"" or not _bag.has_for(keeps) or not _room.at_store(_player.position):
		return &""
	return keeps


## The action key in a room: the store, if you are at it with something for it -
## what you carry of what it keeps goes onto the heap - or else whoever works
## here, if you are facing them, or the hearth.
func _act_indoors() -> void:
	var keeps := _storable()
	if keeps != &"":
		# Handed over like anything else: hands out to the heap, and what goes
		# on it flies there. Seed has no picture of its own, so only the hands.
		var heap := _room.store_spot()
		_player.face(heap - _player.position)
		if not _player.act(Player.GIVE):
			return
		if keeps != Bag.SEEDS:
			Handover.pay(_entities, {keeps: _bag.carried[keeps]}, _player.position,
				heap - Handover.HANDS)
		await _player.action_hit
		_bag.put_away(keeps)
		_sound.play(&"recoger")
		if keeps == Bag.SEEDS:
			_show_seeds()
		else:
			_show_stock(keeps)
		return
	var person := _village.ahead(true)
	if person:
		_talk(person)
		return
	# At the hearth: cold, the key lights it; burning, in your own room, you
	# lie down beside it - the same rule as outside, a fire to sleep by.
	if _room.at_hearth(_player.position):
		if not _room.lit:
			_light_hearth()
		elif _room.kind == House.HOME:
			_sleep()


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


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _bag.tools.has(kind):
		return
	_bag.held = Toolkit.NONE if _bag.held == kind else kind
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
	if _maker < 0 or Folk.KINDS[_maker]["teaches"] != kind \
			or not _bag.can_pay(Toolkit.KINDS[kind]["costs"]):
		return
	_pay(Toolkit.KINDS[kind]["costs"])
	# One you already carry comes back as good as new, and a first one goes
	# straight into empty hands, ready to use (`Bag.make`).
	_bag.make(kind)
	_refresh_craft()
	# Made by somebody, so handed over by them: the screen closes on it and you
	# watch it change hands.
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		_exchange(maker, Toolkit.KINDS[kind]["costs"], kind)
	else:
		_sound.play(&"craftear")
		_show_tools()


func _show_tools() -> void:
	_hud.show_tools(_bag.tools, _bag.held)
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with.
	_player.holding = _bag.held


func _refresh_craft() -> void:
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing)


## Opens `who`'s bench: what they make, and nothing of yours but what it costs.
## A tool is made with the one who knows how - the axe at Urko's bench, the rod
## with Ameka - so there is no making anything from the inventory.
func _open_bench(who: int) -> void:
	_maker = who
	_bench.open(who, _bag.stock(), _bag.tools)


## A new day only turns the counter: energy comes back from sleeping, and where
## you sleep decides how much, because time passing is not rest.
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
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
	})
	_quit.say("Partida guardada." if SaveGame.write(data) else "No se ha podido guardar.")


func _restore_building(building: House, saved: Array) -> void:
	for i in saved[0]:
		building.advance()
	building.given = saved[1]


## The teachers' buildings for a save: where, and how far up - counting the
## stage being built, which is paid for.
func _saved_sites() -> Dictionary:
	var out := {}
	for who: int in _sites:
		out[who] = [_sites[who].origin] + _saved_building(_sites[who])
	return out


## How far up a building is, counting the stage going up (everything for it is
## already handed over), and what has been given towards the next.
func _saved_building(building: House) -> Array:
	if _site == building:
		return [building.built() + 1, {}]
	return [building.built(), building.given]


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
		_place_crop(cell, saved[0], saved[1])
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	_restore_building(_house, data["house"])
	_thought.remember(data["said"])
	_village.lessons = data["lessons"]
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)

	for resource in _bag.carried:
		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
