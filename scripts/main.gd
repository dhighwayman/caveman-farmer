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
	Player.THATCH: &"recoger",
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

## Breath, for running (`Player.RUNNING`): `STAMINA` of it, `RUN_DRAIN` gone a
## second of running, coming back at `CATCH_BREATH` a second once he has
## stopped for `BREATHER`. Run dry, he cannot run again until it is back to
## `BLOWN_UNTIL` of it, and below `WINDED_BELOW` even the walk drags
## (`Player.winded_pace`). A run also wears on the day: a point of energy every
## `RUN_COST` seconds of it, and none left to spare (tired) is no running at all.
const STAMINA := 100.0
const RUN_DRAIN := 22.0
const CATCH_BREATH := 16.0
const BREATHER := 0.8
const BLOWN_UNTIL := 0.3
const WINDED_BELOW := 0.25
const RUN_COST := 4.0
## How near its lair you come before the homotherium is there (in cells), and
## how far off it is let go again, when it is not after you.
const PROWLS := 26
## Hunger and sleep, each a bar that empties on its own. `FED` is a full belly,
## gone in `HUNGRY_IN` seconds of the clock, and a night asleep eats `NIGHT_HUNGER`
## of it; empty, you are starving, and every `STARVE` seconds it costs a point
## of energy. `RESTED` is a night's sleep, gone in `SLEEPY_IN` seconds; a bench
## gives back `NAP` of it. Run out of it and he drops where he stands
## (`_collapse`) and wakes at dawn with only `COLLAPSED` energy, because the
## bare ground is no rest. Below `PECKISH` and `DROWSY` he says so, once.
const FED := 100.0
const HUNGRY_IN := Clock.DAY * 1.0
const NIGHT_HUNGER := 30.0
const STARVE := 6.0
const RESTED := 100.0
const SLEEPY_IN := Clock.DAY * 1.3
const NAP := 25.0
const COLLAPSED := MAX_ENERGY / 4
const PECKISH := 0.25
const DROWSY := 0.15
const PROWL_GONE := 40

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How long a shoal you fished out stays gone, in clock seconds, and how far
## along the water it goes, in cells: out of the reach of where you stood, and
## not so far you have to go looking.
const FISH_BACK := Clock.DAY * 0.5
const FISH_MOVE := Vector2i(3, 7)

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

## How far from where he woke, in cells, is far enough to want the map: past the
## clearing and the first trees, out of sight of the hearth.
const FAR := 30.0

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
@onready var _stall: Stall = $Stall
@onready var _map: CanvasLayer = $MapScreen
## What people say, out of their Yarn scripts.
@onready var _dialogue: Dialogue = $Dialogue
## Folk number -> the day they last told you a chapter of their story
## (`_chat_with`): one a day. Saved; which chapters is `Village.heard`.
var _told_on := {}
## Whoever he is in a conversation with (`_converse`), for as long as it lasts.
var _conversing: Villager = null
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox
@onready var _sound: Sound = $Sound
@onready var _quit: CanvasLayer = $QuitDialog
@onready var _slots: Slots = $Slots
@onready var _help: CanvasLayer = $Instructions
## The name this game is saved under and the slot it was loaded from or last
## saved to, so saving again offers both back: empty and `SaveGame.NEW` for a
## game that has never been saved.
var _title := ""
var _slot := SaveGame.NEW

var _crops := {}  # Vector2i -> Node2D
## What is real round him: props, animals, walls and ripples.
var _streamer := Streamer.new()
## Where everybody is, and how far each teacher has got with you.
var _village := Village.new()
## Today's weather, rolled at each dawn, falling round the camera.
var _weather := Weather.new()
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
## Where fish have moved lately: cell -> `[here, when]` (`Clock.now`), false
## for a shoal fished out and true for where it went (`World.has_shoal`). Both
## go back after `FISH_BACK`. Not saved - a loaded game finds the water as it
## was, which nobody could tell apart from fish that went home.
var _fished := {}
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
## The caves (`Cave`, by their mouth's number), and the one he is in: inside
## one he is `_indoors` too, with no `_room`.
var _caves := {}
var _cave: Cave = null
## Whose bench is open, or was last: who is making for you, or -1.
var _maker := -1
## Whether he has been away from every burning fire since the game began: he
## wakes beside the hearth, and coming back to a fire is the moment to think
## what it is for - not the moment he opens his eyes.
var _left_fire := false
## Going in or out takes a blink, and the doorway must not fire again during it.
var _crossing := false
var _fires := {}  # Vector2i -> Campfire
## What you have set down from Ruma's bench - fences, signs, benches. Few, and
## yours, so every one stays a node, like the fires; saved.
var _placed := {}  # Vector2i -> Work
## The work in your hands, drawn where it would go (`_show_ghost`), and which
## side of its cell a fence would stand on - south, east, north, west - turned
## with `rotate` or the wheel.
var _ghost: Work = null
var _fence_side := 0
## Whether that is where the pointer is (the mouse moved last) or the cell he
## faces (a key was pressed last): the shadow follows whichever you are using.
var _aim_mouse := false
## A cell clicked too far off to reach with the work in your hands: it goes
## down there once he has walked beside it (`NOWHERE` for none).
var _set_at := NOWHERE
## Dako's bear hunt (`Bear`): `stage`, `den`, `trail`, and `set`, the clock time
## the trap went down. Empty until he asks; saved. The prints, and the bear at
## its den while it is free, and the clock time it keeps away until after it
## has run off (not saved: a load finds it home).
var _bear := {}
var _trail: Bear = null
var _beast: Critter = null
var _bear_shy := 0.0
## The breath left for running, how long until it starts coming back, whether
## he ran it dry, and how long he has run since the last point of energy it
## cost. Not saved: a load finds him rested.
var _stamina := STAMINA
var _breather := 0.0
var _blown := false
var _run_spent := 0.0
## The homotherium prowling round today's lair (`Critter.lair`), while you are
## near it; nothing about it is saved, since the lair is the day's.
var _prowler: Critter = null
## How full he is and how rested, and how long he has been starving since the
## last point of energy it cost. Saved.
var _fed := FED
var _rested := RESTED
var _starving := 0.0
## The market by the shore (`Market`), and what you have bought there, good ->
## true; saved. Fossils, what it is paid in, are in the bag (`Bag.fossils`).
var _market: Market
var _bought := {}
## Tarsa's mammoth (`Statue`): `given`, the bones on the plinth, `carried`, the
## ones you have picked up, and `bones`, the cells where the rest still lie.
## Empty until she proposes it; saved. The plinth, and a picture per bone left.
var _statue := {}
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
var _plinth: Statue = null
var _bones := {}  # Vector2i -> Sprite2D
## The animals you have speared and not yet picked up, lying where they fell.
## Not saved: they go of themselves before long anyway (`Critter.ROTS`).
var _carcasses: Array[Critter] = []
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
## Set the moment he is first spent, and acted on once he is free: the camera
## goes to the village's hearth to show him where a night's sleep is. Not
## saved - `cansado` is, and it is what says this has happened.
var _hearth_due := false
## The mission followed on the maps: a building's kind, or -1 for the default
## (`_tracked_mission`). Not saved: a loaded game follows the default again.
var _tracking := -1
## Villager -> the errand they sent you on (`Errand`): `find` its kind, `cell`
## where it is, `found` whether you have it. Saved, like when each was last
## done (`_errand_done`, clock time), which is what spaces them out.
var _errands := {}
var _errand_done := {}
## Who has just offered to take you on their errand and waits for a yes - the
## action key, `_accept_errand` - or -1. Walking off is a no, and they ask
## again the next day: `_turned_down`, villager -> the day, saved.
var _offered := -1
var _turned_down := {}
## Villager -> the find standing in the world for their errand, until picked.
var _finds := {}
var _rng := RandomNumberGenerator.new()
## Where everybody has walked lately; see `Tracks`.
var _tracks: Tracks
## What he says out loud, over his own head: that the bag is full, and the
## first-time lines of `Thought.HINTS` that have `says`.
var _says: Speech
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
	# The market's fire, and its stalls and traders: a place, like the hearth.
	_place_fire(World.MARKET)
	_market = Market.new()
	_market.watch = _player
	_entities.add_child(_market)
	# A static, so a game started after another must not keep its amulet.
	_wear_goods()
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
	_village.ground = _step_at
	_player.climb.ground = _step_at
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
	# The caves too, and their mouths in the crags.
	for number in Cave.MOUTHS.size():
		_caves[number] = Cave.dig(number)
		add_child(_caves[number])
		move_child(_caves[number], _entities.get_index())
		_entities.add_child(Cave.mouth(number))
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
	_craft.food_picked.connect(_take_raw)
	_stall.buy_requested.connect(_buy)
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


## How long the camera takes to go over to a new building site, how long it
## stays there, and how long it takes to come back.
const SHOW_GO := 1.2
const SHOW_HOLD := 2.0
const SHOW_BACK := 0.9
## How long he has been saying he is spent before the camera sets off for the
## hearth: long enough to read that it is about him.
const HEARTH_LEAD := 1.5
## Where somebody whose building you just finished comes to stand to thank
## you, from your cell; how long they keep trying to reach you, and how often
## they look up to see where you went.
const THANK_FROM := Vector2i(2, 1)
const COME_FOR := 30.0
const COME_CHECK := 0.5
## How long after you walk into a teacher's room they start showing you round:
## the blink has to have cleared first.
const ROUND_LEAD := 0.6

## How long the camera takes to pull back from the opening shot's fire to where
## it stays, and how close it then goes in on the plot his house goes on.
const OPENING_OUT := 3.0
const PLOT_ZOOM := 1.6
## How long after the house is finished the old man sets off, in real
## milliseconds: time to say so, and to go in and look round.
const NEIGHBOUR_COMES := 6000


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
	# The plot is not there yet: it is staked out when he decides where to live.
	_house.modulate.a = 0.0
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
	await tween.finished
	# Then why he wants a house and where: three things said, standing still -
	# the night, the fire nobody is tending, the place - and then the plot
	# appears where he means as the camera goes in on it, and its board says
	# what it wants. Nothing he says lists materials: that is the board's.
	_handing = true
	_player.still = true
	await _muse(&"mala_noche")
	await _muse(&"fuego")
	await _muse(&"casa")
	_handing = false
	_player.still = false
	create_tween().tween_property(_house, "modulate:a", 1.0, SHOW_GO)
	_show_site(_house, PLOT_ZOOM)


## Says a line of `Thought.HINTS` and waits until it has been said (or put
## away); nothing to wait for if it had been said before.
func _muse(id: StringName) -> void:
	if _thought.think(id):
		await _says.finished


func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	_breathe()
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
	if _cave:
		if _cave.leaving(_player.position):
			_leave_cave()
			return
		_aim(_player_cell())
		_name_action()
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
			host.highlight(not (_room.store_lit or host.sleeping) and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), _relight_cost())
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
		for number in Cave.MOUTHS.size():
			if _player.position.distance_to(Cave.mouth_spot(number)) < Cave.ENTER:
				_enter_cave(number)
				return
	_village.tend(_building)
	_watch_offer()
	_tend_bear()
	_tend_prowler()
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
		fire.ask(not _building and near, _relight_cost())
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


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building or _handing or _player.listening:
		return
	if event is InputEventMouseMotion:
		_aim_mouse = true
	elif event is InputEventKey and event.pressed and not event.is_action("rotate"):
		_aim_mouse = false
	# A fence in your hands turns, with its key or the wheel.
	var wheel: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	if (event.is_action_pressed("rotate") or wheel) and _bag.held == Bag.WORK \
			and _bag.placing == Work.FENCE:
		var back: bool = event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_WHEEL_UP
		_fence_side = posmod(_fence_side + (-1 if back else 1), 4)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_click((make_input_local(event) as InputEventMouseButton).position,
			event.button_index == MOUSE_BUTTON_RIGHT)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(), _snapshots(), _fires.keys(), _decks.keys(),
			_village.whereabouts(), _seen_map, _tracked_mission(_missions()), _beckoning())
		get_viewport().set_input_as_handled()
		return
	# A key for each thing the hands can hold: `0` for nothing, a tool's number
	# plus one for the tool, and `SEED_KEY` for whatever the inventory last gave
	# you (`Bag.item`) - a crop's seed, a dish, a work - so one key however many
	# things there are.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE,
		"slot_%d" % ToolSlot.SEED_KEY: _bag.item}
	for kind in Toolkit.KINDS:
		keys["slot_%d" % (kind + 1)] = kind
	for key: String in keys:
		if event.is_action_pressed(key):
			_hold(keys[key])
			get_viewport().set_input_as_handled()
			return


## How far from him, in pixels from his middle, the pointer can be and a click
## still act rather than walk: beside him, as the key only reaches beside him.
const CLICK_REACH := 60.0
const MIDDLE := Vector2(0, -20)


## Whether he is his own to move: not walked by the game, not mid-blow, not
## being shown something.
func _free() -> bool:
	return not (_crossing or _building or _handing or _resting or _player.still
		or _player.listening or _player.walking_to() or _player.acting())


## What the action key would do if he were facing `point`, which must be beside
## him: `_intent`'s answer, asked with him turned there for the asking and turned
## straight back. The same question as the key's, so a click can do nothing the
## key could not.
func _intent_at(point: Vector2) -> Array:
	if not _free() or point.distance_to(_player.position + MIDDLE) > CLICK_REACH:
		return []
	var was := _player.turned()
	_player.face(point - _player.position)
	var intent := _intent()
	_player.turn_back(was)
	return intent


## The pictogram the pointer wears over what a click there would act on: whose
## voice, or what in his hands, or his fist; `&""` for the arrowhead.
const POINTERS := {&"_talk": &"hello", &"_sleep": &"sleep", &"_relight": &"fire",
	&"_light_fire": &"fire", &"_light_hearth": &"fire", &"_cast": &"rod", &"_till": &"hoe",
	&"_untill": &"hoe", &"_hunt": &"spear", &"_build": &"house", &"_store": &"store"}


func _pointer() -> StringName:
	var intent := _intent_at(get_global_mouse_position())
	if intent.is_empty():
		return &""
	var does: Callable = intent[1]
	if POINTERS.has(does.get_method()):
		return POINTERS[does.get_method()]
	if does.get_method() == &"_work":
		var prop: Harvestable = _streamer.props.get(does.get_bound_arguments()[0])
		var tool := _bag.helping(prop.kind) if prop else Toolkit.NONE
		if tool != Toolkit.NONE:
			return Toolkit.KINDS[tool]["sign"]
	return &"fist"


## A click. The left button only ever walks him there. The right one is the
## action key: on something beside him the key would act on, under the pointer,
## it acts on that, him turned to it first; anywhere else it does what the key
## would. Two buttons, because one that sometimes walked and sometimes swung
## had you chopping a tree you only meant to walk past.
func _click(point: Vector2, acts: bool) -> void:
	if not _free():
		return
	# A work in your hands goes where you click, if it can: walked to first
	# when it is out of reach.
	var cell := Grid.world_to_cell(point)
	if acts and not _indoors and _can_set(cell):
		_set_from_afar(cell)
		return
	if acts:
		var intent := _intent_at(point)
		if intent.is_empty():
			_on_gather_requested()
			return
		_player.halt()
		_player.face(point - _player.position)
		intent[1].call()
		return
	_player.follow(_way_to(point))
	# Where it sent him, on the floor under everyone (just before `Entities`,
	# after the rooms, so it shows indoors too).
	var mark := ClickMark.new()
	mark.position = point
	add_child(mark)
	move_child(mark, _entities.get_index())


## The points he walks through to get to `point`: round what is in the way
## (`Route`), as near as he can get if he cannot get there, and in through the
## door of a finished building clicked on. Indoors straight there - a room is
## one open floor - and never asking `World`, which does not know rooms.
func _way_to(point: Vector2) -> Array[Vector2]:
	var straight: Array[Vector2] = [point]
	if _cave:
		var open := func(cell: Vector2i) -> bool:
			return _cave.walkable(cell) and not Harvestable.blocks(_prop_kind(cell))
		return Route.points(_player.position,
			Route.find(_player_cell(), Grid.world_to_cell(point), open), point, open)
	if _indoors:
		return straight
	var to := Grid.world_to_cell(point)
	if to == _player_cell():
		return straight
	var stand := func(cell: Vector2i) -> bool:
		return _walkable(cell) and not _blocked(cell)
	var way := Route.points(_player.position, Route.find(_player_cell(), to, stand),
		point, stand)
	for building: House in _all:
		if building.finished() and building.blocks(to):
			way.append(building.position + building.row()["door"].get_center())
	return way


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
	# Whoever lives here is in, at their bench, looking at the door - or, if
	# they were out in the street, comes in after you.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		var out: Villager = _village.folk.get(who)
		# At night they are in bed - out of sight in the street, or not about.
		var night: bool = Clock.PHASES[_clock.moment()[1]]["night"]
		var sleeping := night and (out == null or out.asleep())
		_village.welcome(who, _room.master_spot(), _room.works_facing(),
			_room.arrival() if out and not out.asleep() else Vector2.INF,
			_room.bed_spot() if sleeping else Vector2.INF)
		if not sleeping:
			_show_round(building, who)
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


## Into a cave, behind a blink like a door: the ground put away as for a
## room, the cave's rock stood up where it has not been quarried (or has come
## back), and the camera free to follow him round it, stopped at its rock.
func _enter_cave(number: int) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_cave = _caves[number]
	_weather.indoors = true
	_hud.show_minimap(false)
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	for cell: Vector2i in _cave.rocks():
		var kind := _prop_kind(cell)
		if kind != Harvestable.GONE and not _streamer.props.has(cell):
			_streamer.place(cell, kind)
	_player.position = _cave.arrival()
	_player.face(Vector2.UP)
	_cave.enter(_player)
	var camera: Camera2D = _player.get_node("Camera2D")
	var view := _cave.view()
	camera.limit_left = int(view.position.x)
	camera.limit_top = int(view.position.y)
	camera.limit_right = int(view.end.x)
	camera.limit_bottom = int(view.end.y)
	camera.reset_smoothing()
	_thought.think(&"cueva")
	_crossing = false


## And out at its mouth, the world streamed back round him - which lets the
## cave's rocks go, since no square of the world has them in.
func _leave_cave() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
	_weather.indoors = false
	_hud.show_minimap(true)
	_ground.visible = true
	_ground.process_mode = Node.PROCESS_MODE_INHERIT
	_player.position = Cave.outside(_cave.index)
	_cave.leave()
	_cave = null
	_player.face(Vector2.DOWN)
	_stream()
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


## Says on the action button what the key would do: the word `_intent` gives,
## or none while the game is doing something for you and the key is not yours.
func _name_action() -> void:
	var busy := _building or _handing or _resting or _player.walking_to()
	var intent := [] if busy else _intent()
	_hud.show_action(intent[0] if not intent.is_empty() else "")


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
## With seed in your hands, the same mark says whether it would go in here: an
## open furrow, nothing growing in it, and a grain left to sow (`_intent`'s and
## `_sow`'s questions).
func _mark_plot(cell: Vector2i) -> void:
	if _bag.held == Bag.GRAIN:
		_plot.show_at(cell, _tilled.has(cell) and not _crops.has(cell)
			and _bag.seeds_of(_bag.sowing) > 0)
		return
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
			if not _decks.has(cell + step) and World.has_shoal(cell + step, _fished):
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


## A footprint where someone has just put a foot down, unless it is on planks,
## and the flowers round it pushed aside.
func _footprint(walker: Node2D) -> void:
	_ground.brush(walker, walker.position)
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
	var changed := false
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			if not _seen_map[y * side.x + x]:
				_seen_map[y * side.x + x] = 1
				changed = true
	if changed:
		_hud.map_seen(_seen_map)


## Every building as it stands, for the maps to draw.
func _snapshots() -> Array:
	return _all.map(func(building: House) -> Dictionary: return building.snapshot())


# --------------------------------------------------------------------------
# People
# --------------------------------------------------------------------------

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


## What `who` says at `moment` (`Dialogue.MOMENTS`), page by page: their Yarn
## node. `signs` go on the last page: what the game knows and the words do
## not, like a price or a tool.
func _words(who: int, moment: StringName, signs: Array = []) -> Array:
	var pages: Array = await _dialogue.lines(Dialogue.node_of(who, moment))
	pages[-1] = pages[-1] + signs
	return pages


## Talking for the sake of it, to somebody settled with nothing to ask of you:
## the next chapter of their story, if you have not had one from them today -
## so a friendship grows a day at a time - else a line for the moment: hunger,
## rain, the fire at dusk, their trade's advice now and then, or just a word.
func _chat_with(person: Villager) -> void:
	var who := person.who
	person.met = true
	var today: int = _clock.moment()[0]
	var told := 1
	while _village.heard.has(Dialogue.chapter(who, told)):
		told += 1
	var next := Dialogue.chapter(who, told)
	if _told_on.get(who, 0) != today and _dialogue.has(next):
		_told_on[who] = today
		_village.heard[next] = true
		_converse(person, await _dialogue.turns(next))
		return
	var moment := &"chats"
	if _upset == Village.UNHAPPY:
		moment = &"hungry"
	elif _weather.kind == Weather.RAIN and randi() % 2 == 0:
		moment = &"rain"
	elif person.round_the_fire():
		moment = &"fireside"
	elif randi() % 4 == 0:
		moment = &"tells"
	var line := _dialogue.pick(Dialogue.node_of(who, moment))
	if line.is_empty():
		_speak(person, &"tells")
		return
	person.say([line])


## A conversation: their lines over their head and his own (`Dialogue.ME`)
## over his, a turn at a time, for as long as he stays to hear it. Esc on
## either balloon ends it.
func _converse(person: Villager, lines: Array) -> void:
	_conversing = person
	var over := [false]
	var stop := func() -> void: over[0] = true
	for turn: Array in Dialogue.by_turns(lines):
		if not is_instance_valid(person) \
				or person.position.distance_to(_player.position) > Village.FORGET:
			break
		var voice: Speech = _says if turn[0] == Dialogue.ME else person.voice()
		if voice == _says:
			_says.say(turn[1])
		else:
			person.say(turn[1])
		voice.hushed.connect(stop)
		while not over[0] and is_instance_valid(voice) and voice.busy():
			await get_tree().process_frame
		if is_instance_valid(voice):
			voice.hushed.disconnect(stop)
		if over[0]:
			break
	_conversing = null


## Has somebody say it, if they are still about once it has been read.
func _speak(person: Villager, moment: StringName, signs: Array = []) -> void:
	var pages := await _words(person.who, moment, signs)
	if is_instance_valid(person):
		person.say(pages)


## The cook's first words: who he is and what he wants, and the cantina is
## staked out there and then - before the words, like a teacher's building
## (`_learn`), so a game saved while he talks has somewhere to build.
func _commission(who: int, person: Villager) -> void:
	_found_site(who)
	_refresh_craft()
	await _speak(person, &"meets", [&"house", &"arrow", &"plot"])
	if not is_instance_valid(person):
		return
	await person.finished_speaking
	if not is_instance_valid(person):
		return
	await _show_site(_sites[who])
	if is_instance_valid(person):
		_ask_for_a_house(who, person)


## Whether somebody has an errand for you: they have one in their row, they are
## settled (`Village.works`), you are not on one of theirs already, and a day
## has gone by since the last. Only out of doors: at their bench they make
## things, and the first time in, they show you round.
func _errand_due(who: int, person: Villager) -> bool:
	return person != _village.host and _errand_waits(who)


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


## Whether the masters' tools you have still to make want more of a find than
## you have, kept by the villagers or carried.
func _errand_wanted(find: int) -> bool:
	var wanted := 0
	for tool: int in Toolkit.MASTERS:
		if not _bag.masters.has(tool):
			wanted += Toolkit.MASTERS[tool]["finds"].get(find, 0)
	return _bag.all_finds().get(find, 0) < wanted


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


## Whether you have what somebody sent you for: the find picked up, or, for
## one that grows, as many as they want of it in the bag.
func _errand_ready(who: int) -> bool:
	var errand: Dictionary = _errands[who]
	if errand.has("wants"):
		return _have_of(errand["find"]) >= errand["wants"]
	return errand["found"]


## How much of a find you have: in `Bag.finds`, or, for one that is a material
## (obsidian), everything you have of the material, bag and stores.
func _have_of(find: int) -> int:
	var material: StringName = Errand.KINDS[find].get("material", &"")
	if material != &"":
		return _bag.stock()[material]
	return _bag.finds.get(find, 0)


## The find for somebody's errand, put where it is.
func _place_find(who: int) -> void:
	var errand: Dictionary = _errands[who]
	var find := Errand.make(errand["find"], errand["cell"])
	_entities.add_child(find)
	_finds[who] = find
	_stand_in_front()


## Whose find is within reach, or -1.
func _find_at_hand() -> int:
	for who: int in _finds:
		if _finds[who].position.distance_to(_player.position) < Errand.REACH:
			return who
	return -1


## Takes the find: it goes in the bag, and the errand turns into taking it home.
func _pick_find(who: int) -> void:
	var find: Sprite2D = _finds.get(who)
	var kind: int = _errands[who]["find"]
	_player.face(find.position - _player.position)
	if not _player.act(Errand.KINDS[kind]["acts"]):
		return
	await _player.action_hit
	if not _finds.has(who):
		return
	_finds[who].queue_free()
	_finds.erase(who)
	_bag.finds[kind] = _bag.finds.get(kind, 0) + 1
	_errands[who]["found"] = true
	_sound.play(&"recoger")
	_refresh_craft()
	_says.say([["¡Ya lo tengo! Se lo llevo a %s." % Folk.KINDS[who]["name"],
		Errand.icon(kind), &"arrow", &"hello"]])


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
	if not is_instance_valid(person):
		return
	var lines := [[Errand.KINDS[kind]["thanks"], Errand.icon(kind)]]
	# Now and then they pay, in the one thing the market takes.
	if _rng.randi() % 100 < Market.ERRAND_CHANCE:
		var fossils := _rng.randi_range(Market.ERRAND_PAYS.x, Market.ERRAND_PAYS.y)
		_pay_fossils(fossils, person.position)
		lines.append(["Y toma: lo que me encontré por ahí. Dicen que en el mercado de la costa lo aceptan.",
			fossils, Market.icon(-1)])
	person.say(lines)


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
	await _exchange(person, costs, Toolkit.KINDS[kind]["icon"])
	if not is_instance_valid(person):
		return
	# The price was the exchange itself; what is left to say is what it was for.
	person.say([["Toma, es para ti. Desde hoy el oficio también es tuyo. Si un día se te rompe, vuelve a verme.",
		Toolkit.KINDS[kind]["sign"]]])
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
## only the seeing of it, and nothing else starts until it is over. `made` is
## the picture of what comes back, and `icons` what the price is drawn as.
func _exchange(person: Villager, costs: Dictionary, made: Texture2D,
		icons: Variant = Handover.ICONS) -> void:
	_handing = true
	_player.still = true
	_player.face(person.position - _player.position)
	_player.act(Player.GIVE)
	var paid := Handover.pay(_entities, costs, _player.position, person.position,
		Handover.REACH, icons)
	if paid:
		await paid.landed
	if is_instance_valid(person):
		person.reach_out(_player.position)
		var back := Handover.throw(_entities, made, person.position, _player.position)
		# Hands out again to take it, unless they never went down.
		_player.act(Player.GIVE)
		await back.landed
	_sound.play(&"craftear")
	_show_tools()
	_player.still = false
	_handing = false


## A building just staked out is somewhere you have not looked yet: the camera
## goes over to it, lets it pulse and ask for a moment, and comes back. He stands
## and waits meanwhile, so you are looking at the plot and not at him. `zoom`
## goes in closer while it is there, and `line` is a `Thought.HINTS` row he says
## as the camera comes back to him.
func _show_site(site: House, zoom := 1.0, line := &"") -> void:
	_showing = site
	await _show_place(site.position + House.PLAN.get_center(), zoom, line)
	_showing = null


## The camera's trip, to anywhere: over to `at`, a hold, and back to him, with
## input off throughout. `line` is said as it turns back; `there` is called on
## arriving, for whatever is shown to speak up.
func _show_place(at: Vector2, zoom := 1.0, line := &"", there := Callable()) -> void:
	_handing = true
	_player.still = true
	var camera: Camera2D = _player.get_node("Camera2D")
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "offset", at - _player.position, SHOW_GO)
	tween.parallel().tween_property(camera, "zoom", Vector2.ONE * zoom, SHOW_GO)
	if there.is_valid():
		tween.tween_callback(there)
	tween.tween_interval(SHOW_HOLD)
	if line != &"":
		tween.tween_callback(Callable(_thought, &"think").bind(line))
	tween.tween_property(camera, "offset", Vector2.ZERO, SHOW_BACK)
	tween.parallel().tween_property(camera, "zoom", Vector2.ONE, SHOW_BACK)
	await tween.finished
	_player.still = false
	_handing = false


## The first time he is spent: he says so, and while he says it the camera goes
## to the village's hearth, which never goes out, and the fire says over itself
## what it is for. Wherever he is, it is the one fire he can always find again.
func _show_hearth() -> void:
	var hearth: Campfire = _fires.get(World.HEARTH)
	if not hearth or _indoors:
		return
	await get_tree().create_timer(HEARTH_LEAD).timeout
	# He may have walked in a door meanwhile; the hearth will keep.
	if _indoors or _building or _handing:
		return
	await _show_place(hearth.position, PLOT_ZOOM, &"",
		hearth.say.bind([&"fire", &"plus", &"sleep", &"arrow", &"full"]))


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
	person.say([["Y ahora, un favor: ayúdame a levantar mi %s, allí. Sin un techo, un oficio no aguanta un invierno."
		% House.KINDS[Folk.KINDS[who]["builds"]]["name"], &"house", &"arrow", &"plot"]])
	person.go(Folk.KINDS[who]["home"], 1)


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
	# What they will bring the village's stores every day, and what they do
	# once it is in...
	var trade: Dictionary = Folk.KINDS[who].get("works", {})
	if trade.has("carries") and is_instance_valid(person):
		person.say([[("Cada día traeré %d de %s al almacén, y lo verás llegar junto al reloj. "
			+ "Hecho eso, el resto del día es mío: me verás en el estanque, paseando "
			+ "o de charla.") % [Folk.GATHERS, Bag.NAMES[trade["carries"]]],
			Folk.GATHERS, Handover.ICONS[trade["carries"]], &"arrow", &"store"]])
		await person.finished_speaking
	# ...and what the village needs of you for it.
	var upkeep: Dictionary = Folk.KINDS[who].get("upkeep", {})
	if not upkeep.is_empty() and is_instance_valid(person):
		var takes: Variant = Dish.CROP_ICONS[0] if upkeep["takes"] == Bag.HARVEST \
			else Handover.ICONS[upkeep["takes"]]
		person.say([[upkeep["says"], &"store", takes, &"arrow",
			&"house" if upkeep["per"] == Folk.PER_HOUSE else &"hello"]])
		await person.finished_speaking
	if is_instance_valid(person):
		_village.send_home(who)


## The first time in a teacher's finished building, they show you round it:
## first themselves - what talking to them at their bench is for - and then
## the store, each lit with its key while the rest goes dark. Every step checks
## he is still in the room, because he can walk out halfway through.
func _show_round(building: House, who: int) -> void:
	if not _thought.first(StringName("dentro_%d" % building.kind)):
		return
	var row: Dictionary = Folk.KINDS[who]
	await get_tree().create_timer(ROUND_LEAD).timeout
	# One following you in from the street shows you round once at their place.
	while _indoors and _inside_of == building \
			and not (is_instance_valid(_village.host) and _village.host.settled()):
		await get_tree().process_frame
	var host := _village.host
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	host.look_at_cell(_player_cell())
	var makes: Variant = Toolkit.KINDS[row["teaches"]]["sign"] if row.has("teaches") \
		else Dish.ICONS[Dish.GUISO]
	await _speak(host, &"bench", [makes])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	_hud.spotlight(&"gather", "", host.voice())
	await _hud.spot_ended
	# A room that keeps nothing - Ruma's - has no heap to show.
	if not _dialogue.has(Dialogue.node_of(who, &"heap")):
		return
	# Talking opens the bench, which pauses everything: the store waits for it
	# to close, and for what they were saying to end.
	while get_tree().paused or (is_instance_valid(host) and host.voice().busy()):
		await get_tree().process_frame
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var signs := (building.row()["stores"] as Array).map(func(keeps: StringName) -> Variant:
		if keeps == Bag.SEEDS:
			return &"bag"
		return Dish.CROP_ICONS[Crop.TRIGO] if keeps == Bag.HARVEST else Handover.ICONS[keeps])
	await _speak(host, &"heap", signs + [&"arrow", &"store"])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var room := _room
	_hud.spotlight(&"gather", "", host.voice(), func() -> Rect2:
		return get_viewport().get_canvas_transform() * room.store_rect())
	await _hud.spot_ended


# --------------------------------------------------------------------------
# The world round him
# --------------------------------------------------------------------------

## Listens to a prop the streamer has brought in.
func _wire_prop(prop: Harvestable, cell: Vector2i) -> void:
	prop.gathered.connect(_on_gathered.bind(Grid.cell_to_world(cell)))
	prop.found.connect(_on_found.bind(prop))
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
		# A cave's rock is there again in a few days: it is rock all the way.
		if Cave.holding(cell) >= 0:
			_regrows[cell] = _clock.now() + Cave.REGROWS
			# Now and then the rock had a stone shell in it.
			if _rng.randi() % Market.ROCK_ODDS == 0:
				_pay_fossils(1, Grid.cell_to_world(cell))
		_streamer.forget(cell))


## Grows back whatever has waited long enough. Through the prop when it is
## standing near you, so it is seen to change and `became` writes it down; straight
## into `_worked` when it is not, and the stream finds it grown when you return.
## Fish come back to a shoal fished out long enough ago, too, seen next time the
## water is streamed.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _fished.keys():
		if now - _fished[cell][1] >= FISH_BACK:
			_fished.erase(cell)
	for cell: Vector2i in _regrows.keys():
		if _regrows[cell] > now:
			continue
		_regrows.erase(cell)
		var number := Cave.holding(cell)
		if number >= 0:
			# Back to what the cave was dug with, and stood up if he is in it.
			_worked.erase(cell)
			if _cave and _cave.index == number and not _streamer.props.has(cell):
				_streamer.place(cell, _prop_kind(cell))
			continue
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
	if _fires.has(cell) or _placed.has(cell):
		return false
	if _plinth and Statue.blocks(cell):
		return false
	if _covered(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_streamer.props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	return not Harvestable.blocks(_prop_kind(cell))


## The step in the land under a point, for anyone's hop up or down (`Climb`):
## none indoors, where the rooms are far off the map and its noise means
## nothing.
func _step_at(at: Vector2) -> int:
	return -1 if _indoors else _ground.step_at(at)


## What stands on a cell now: what you made of it, or what the world grew there.
## Asked as a question first rather than `_worked.get(cell, World.prop_at(cell))`,
## which works out the world's answer even when it is not wanted - and this is
## asked from inside every villager's path search.
func _prop_kind(cell: Vector2i) -> int:
	if _worked.has(cell):
		return _worked[cell]
	var number := Cave.holding(cell)
	if number >= 0:
		return _caves[number].rock_at(cell)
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
	# The first tree and the first rock he could beat at with his fists: he says
	# what is in them, and the key that does it lights up.
	var prop: Harvestable = _streamer.props.get(_target(cell))
	if prop and prop.workable() and Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
			and _bag.helping(prop.kind) == Toolkit.NONE:
		if _thought.think(StringName("golpear_%s" % Harvestable.KINDS[prop.kind]["gives"])):
			return
	# The first time he is at the plot with something it wants.
	if _site_at_hand() == _house and _house.given.is_empty() and _carries_any(_house.needs()):
		if _thought.think(&"empezar"):
			return
	# The first time he is a long way from home, the map.
	if Vector2(cell - World.START).length() > FAR and _thought.think(&"mapa"):
		return
	if Market.within(cell) and _thought.think(&"mercado"):
		return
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
## nothing grows on it. Stubble is not in the way: the hoe digs it under.
func _sowable(cell: Vector2i) -> bool:
	var prop: Harvestable = _streamer.props.get(cell)
	if not World.sowable(cell) or _crops.has(cell) or _fires.has(cell) \
			or (prop and not Harvestable.ploughed(prop.kind)):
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
	if not _has_energy(_hoe_effort()) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(_hoe_effort())
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	# The stubble may have grown back into a bush while the hoe was up.
	if not _sowable(cell):
		return
	_sound.play(&"sembrar")
	_plough_under(cell)
	_ground.till(cell)
	_tilled[cell] = true


## What a swing of the hoe takes out of you: less with the plough.
func _hoe_effort() -> int:
	return TILL_ENERGY / Toolkit.MASTER_EASE if _bag.masters.has(Toolkit.HOE) else TILL_ENERGY


## Smooths an empty furrow over again, with the same swing that broke it: a
## field dug in the wrong place is not there for good. One with a crop in it is
## left alone - that one is emptied by harvesting.
func _untill(cell: Vector2i) -> void:
	if not _tilled.has(cell) or _crops.has(cell):
		return
	if not _has_energy(_hoe_effort()) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(_hoe_effort())
	_wear(Toolkit.HOE)

	await _player.action_hit

	if not _tilled.has(cell) or _crops.has(cell):
		return
	_sound.play(&"sembrar")
	_ground.untill(cell)
	_tilled.erase(cell)


## The stubble on a cell the hoe has just opened goes under the furrow, and does
## not grow back: `plough` empties it, which writes it down as gone.
func _plough_under(cell: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(cell)
	if prop and Harvestable.ploughed(prop.kind):
		_regrows.erase(cell)
		prop.plough()


## Drops a seed into the open furrow underfoot. Everything it needs has
## somewhere to say so.
func _sow(cell: Vector2i) -> void:
	# The seed is the one in your hands (`SEED_KEY`), of the crop chosen in the
	# inventory: which crop is a setting, but taking seed up to sow is a choice
	# you make while working, the same as taking up the hoe.
	if _bag.seeds_of(_bag.sowing) <= 0:
		_hud.deny_seed()
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	var sown := _bag.sowing
	_bag.take_seed(sown)
	# The last grain may have emptied the hand as well as the slot.
	_show_tools()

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
	var intent := _intent()
	if not intent.is_empty():
		intent[1].call()


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _cave:
		return _intent_in_cave()
	if _indoors:
		return _intent_indoors()
	# Offered to take you on their errand: the key is yes.
	if _offered >= 0 and _village.folk.has(_offered) \
			and _village.folk[_offered].position.distance_to(_player.position) <= Village.FORGET:
		return ["Ir con %s" % Folk.KINDS[_offered]["name"], _accept_errand.bind(_offered)]
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var trader := _market.trader_near(_player.position)
	if trader:
		return ["Hablar con %s" % trader.name_of(), _trade.bind(trader)]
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
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _peckish():
		return ["Comer", _eat.bind(_bag.eating)]
	# Fish or meat in your hands: roasted at a burning fire, else eaten raw.
	if _raw_in_hand():
		if _fire_near(cell):
			return ["Asar", _roast]
		if _peckish():
			return ["Comer crudo", _eat_raw]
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


## Works the prop at `at`: a blow, a pull, a stoop, whatever it takes.
func _work(at: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return
	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != _player_cell():
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full_of_find(recipe["find"]) if recipe.has("find") else _full(prop.gives()):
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
		var gives := 1
		if helping != Toolkit.NONE:
			gives = Toolkit.MASTER_YIELD if _bag.masters.has(helping) else Toolkit.YIELD
		still.hit(gives)
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	# No refusal for a bag full of its grain: what does not fit is left in the
	# field (`Bag.give_seed`), and the crop is worth picking all the same.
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
	# The crop itself and its seed, as much of each: the seed to sow again, the
	# crop for the cook - who sets off to find you after the first one.
	var at := _gained_at(Grid.cell_to_world(cell))
	_give_seed(still.kind, still.harvest(), at)
	var had: int = _bag.harvest.get(still.kind, 0)
	_bag.give_harvest(still.kind, still.harvest())
	Gain.pop(_entities, at, _bag.harvest.get(still.kind, 0) - had,
		Dish.CROP_ICONS[still.kind], Crop.NONE, 1)
	_send_for_neighbours(&"cosecha")
	_refresh_craft()
	still.queue_free()


## Where a gain is said: over what gave it, unless that was under his feet - a
## crop, a bush he stands in - where it rose out of his own head and he hid
## it. Then over his head.
func _gained_at(at: Vector2) -> Vector2:
	if Grid.world_to_cell(at) == _player_cell():
		return _player.position + Gain.OVERHEAD
	return at


## Grain into the bag, from a harvest or a bush at `at`, said there (`line`
## up if something else of the same blow is said there too).
func _give_seed(kind: int, amount: int, at: Vector2, line := 0) -> void:
	var had := _bag.seeds_of(kind)
	_bag.give_seed(kind, amount)
	Gain.pop(_entities, at, _bag.seeds_of(kind) - had, null, kind, line)
	_show_seeds()


## Chooses, in the inventory, which crop the next seed comes from, and puts a
## handful of it in your hands: choosing what to sow is about to sow it.
##
## Refuses out loud rather than silently, because a button that does nothing is
## indistinguishable from one that is broken: picking barley with none in the
## bag has to say *no barley*.
func _sow_with(kind: int) -> void:
	if _bag.seeds_of(kind) <= 0:
		_hud.deny_seed()
		return
	_bag.sowing = kind
	_bag.item = Bag.GRAIN
	_bag.held = Bag.GRAIN
	_show_tools()
	_refresh_craft()


## The last slot of the quick bar, whatever it holds.
func _show_seeds() -> void:
	var picture: Texture2D = null
	if _bag.item == Bag.DISH and _bag.eating >= 0:
		picture = Dish.ICONS[_bag.eating]
	elif _bag.item == Bag.WORK:
		picture = Work.icon(_bag.placing)
	elif _bag.item == Bag.RAW:
		picture = Handover.ICONS[_bag.raw]
	_hud.show_item(_bag.sowing if _bag.item == Bag.GRAIN else Crop.NONE, picture,
		_bag.items(), _bag.held == _bag.item)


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
	# Only noted here: tiredness lands mid-swing or mid-building, and the walk
	# to the hearth waits until he is his own again (`_process`).
	if _tired():
		_hearth_due = true


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


## Breath: spent running, back by itself a moment after he stops, and what it
## lets him do next - run or not, walk at his pace or drag.
func _breathe() -> void:
	var delta := get_process_delta_time()
	if _player.running():
		_stamina = maxf(_stamina - RUN_DRAIN * delta, 0.0)
		_breather = BREATHER
		_run_spent += delta
		if _run_spent >= RUN_COST:
			_run_spent -= RUN_COST
			_spend(mini(1, _energy))
		if _stamina <= 0.0:
			_blown = true
			_thought.think(&"sin_aliento")
	else:
		_breather -= delta
		if _breather <= 0.0:
			_stamina = minf(_stamina + CATCH_BREATH * delta
				* (Market.WATERSKIN_BREATH if _bought.has(Market.WATERSKIN) else 1.0), STAMINA)
	if _blown and _stamina >= STAMINA * BLOWN_UNTIL:
		_blown = false
	_player.may_run = not _blown and not _tired() and _stamina > 0.0
	_player.winded = _stamina < STAMINA * WINDED_BELOW
	_hud.show_stamina(_stamina / STAMINA)
	_hunger_and_sleep(delta)


## The belly and the eyelids: both go down with time; an empty belly costs
## energy, and empty eyelids drop him where he stands.
func _hunger_and_sleep(delta: float) -> void:
	if get_tree().paused or _resting:
		return
	_fed = maxf(_fed - FED / HUNGRY_IN * delta, 0.0)
	_rested = maxf(_rested - RESTED / SLEEPY_IN * delta, 0.0)
	if _fed < FED * PECKISH:
		_thought.think(&"hambre")
	if _fed <= 0.0:
		_starving += delta
		if _starving >= STARVE:
			_starving -= STARVE
			_spend(mini(1, _energy))
	if _rested < RESTED * DROWSY:
		_thought.think(&"sueno")
	if _rested <= 0.0 and _free():
		_collapse()
	_hud.show_hunger(_fed / FED)
	_hud.show_sleep(_rested / RESTED)


## Out on his feet: he lies down where he is, and the night passes, but on the
## bare ground, with no fire, it gives back almost nothing.
func _collapse() -> void:
	if not _player.act(Player.REST):
		return
	_resting = true
	await _player.action_hit
	await _hud.blink()
	_clock.skip_to_dawn()
	_fed = maxf(_fed - NIGHT_HUNGER, 0.0)
	_rested = RESTED
	_energy = maxi(_energy, COLLAPSED)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	_says.say([["Me he quedado dormido en el suelo, sin fuego. Apenas he descansado.",
		&"tired", &"arrow", &"fire", &"plus", &"sleep"]])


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
		if not _decks.has(cell + step) and World.has_shoal(cell + step, _fished) \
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
	# One of the shoal's fish comes over to the float once it is down.
	_shoals.lure(Grid.cell_to_world(shoal))

	await _player.action_hit

	var splash := Puff.of(Puff.SPLASH)
	splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
	_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_player.reel(true)
		_on_gathered(&"fish", Toolkit.MASTER_CATCH if _bag.masters.has(Toolkit.ROD) else 1,
			Grid.cell_to_world(shoal))
		# Those fish are caught or scared off: the shoal moves along the water.
		_move_shoal(shoal)
		_streamer.reshoal(_live())
		_reach_key = []
	else:
		_player.reel(false)
		_shoals.scare()
		_hud.deny_catch()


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
## with every throw, landed or not. A hit leaves the animal lying where it fell
## (`_carcasses`), for you to go and pick up (`_pick_meat`), and a miss only
## flashes the meat counter: the animal was already watching you, and runs or
## sits as it would have anyway.
func _hunt(prey: Critter) -> void:
	if not _has_energy(THROW_ENERGY):
		return
	_player.face(prey.position - _player.position)
	if not _player.act(Toolkit.KINDS[Toolkit.SPEAR]["acts"]):
		return
	_spend(THROW_ENERGY)
	_wear(Toolkit.SPEAR)
	var chance := HIT_RUNNING if prey.running() else HIT_SITTING
	if _bag.masters.has(Toolkit.SPEAR):
		chance += Toolkit.MASTER_AIM
	await _player.action_hit
	if not is_instance_valid(prey):
		return
	var spear := Handover.throw(_entities, Toolkit.icon_of(Toolkit.SPEAR, _bag.masters.has(Toolkit.SPEAR)),
		_player.position, prey.position)
	await spear.landed
	if not is_instance_valid(prey):
		return
	if randi() % 100 < chance:
		_sound.play(&"golpe")
		prey.hunted(_player.position)
		_carcasses.append(prey)
	else:
		_hud.deny_catch()


## The animal you felled that is lying nearest, within reach, or nobody. The
## ones gone of themselves (`Critter.ROTS`) are let go of here.
func _carcass_at_hand() -> Critter:
	_carcasses.assign(_carcasses.filter(is_instance_valid))
	for body: Critter in _carcasses:
		if body.dead and body.position.distance_to(_player.position) < Errand.REACH:
			return body
	return null


## Picks up what you hunted: he bends for it, it goes, and its meat flies up into
## his hands - asked of the bag first, like everything else you gather, so a full
## bag of meat leaves it lying there for when you have room.
func _pick_meat(body: Critter) -> void:
	_player.face(body.position - _player.position)
	if _full(&"meat") or not _player.act(Player.PICK):
		return
	await _player.action_hit
	if not is_instance_valid(body) or not body.dead:
		return
	_carcasses.erase(body)
	body.taken()
	_sound.play(&"recoger")
	Handover.throw(_entities, Handover.ICONS[&"meat"], body.position, _player.position)
	_on_gathered(&"meat", Critter.KINDS[body.kind]["meat"], body.position)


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
	fire.everlasting = cell == World.HEARTH or cell == World.MARKET
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_ground.cover([cell])
	# Its stones block the way from now, not from the next time the square is
	# streamed. Before the first stream there are no walls to add it to.
	if _chunk != NOWHERE:
		_streamer.add_fire_wall(fire)
	return fire


## Whether a work can go down on a cell: open ground with nothing on it -
## nothing growing, nothing built, nobody standing there, not a furrow or a
## bridge. Never his own cell, or he would be standing inside a fence.
func _open_ground(cell: Vector2i) -> bool:
	if not World.walkable(cell) or cell == _player_cell() or _decks.has(cell):
		return false
	if _placed.has(cell) or _fires.has(cell) or _crops.has(cell) or _tilled.has(cell):
		return false
	if _streamer.props.has(cell) or _covered(cell) or World.on_road(cell):
		return false
	return not _village.folk.values().any(func(person: Villager) -> bool:
		return Grid.world_to_cell(person.position) == cell)


## Whether the work in your hands can go down on `cell`: open ground, and for
## the trap, the den.
func _can_set(cell: Vector2i) -> bool:
	return _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(cell) \
		and (_bag.placing != Work.TRAP or _at_den(cell))


## Whether `cell` is one of the eight round him: near enough to set a work on.
func _beside(cell: Vector2i) -> bool:
	var off := cell - _player_cell()
	return off != Vector2i.ZERO and absi(off.x) <= 1 and absi(off.y) <= 1


## A click with a work in your hands: down there now if it is beside him,
## otherwise he walks to the nearest open cell beside it and `_process` sets it
## down when he gets there (`_set_at`).
func _set_from_afar(cell: Vector2i) -> void:
	if _beside(cell):
		_player.halt()
		_set_down(cell)
		return
	var best := NOWHERE
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var spot := cell + Vector2i(dx, dy)
			if spot == cell or not _walkable(spot) or _blocked(spot):
				continue
			if best == NOWHERE or Vector2(spot - _player_cell()).length() \
					< Vector2(best - _player_cell()).length():
				best = spot
	if best == NOWHERE:
		return
	_player.follow(_way_to(Grid.cell_to_world(best)))
	_set_at = cell


## Where the work in your hands would go: under the pointer if the mouse moved
## last, else the cell he faces, which is where the key puts it.
func _aim_cell() -> Vector2i:
	if _aim_mouse:
		return Grid.world_to_cell(get_global_mouse_position())
	return _player_cell() + _player.facing_step()


## How the shadow of the work in your hands is tinted: where it would go down,
## and where it would not.
const GHOST_OK := Color(0.55, 1.00, 0.50, 0.75)
const GHOST_NO := Color(1.00, 0.30, 0.25, 0.75)


## The work in your hands, see-through, where it would go: green where it can,
## red where it cannot, a fence turned the way it would stand.
func _show_ghost() -> void:
	if _indoors or _bag.held != Bag.WORK or not _bag.works.has(_bag.placing):
		if _ghost:
			_ghost.visible = false
		return
	if not _ghost or _ghost.kind != _bag.placing:
		if _ghost:
			_ghost.queue_free()
		_ghost = Work.new()
		_ghost.kind = _bag.placing
		_ghost.ghost = true
		_entities.add_child(_ghost)
		_stand_in_front()
	# A fence in hand for the first time: how it turns and how it goes down.
	if _bag.placing == Work.FENCE and not (_building or _handing):
		_thought.think(&"valla")
	var cell := _aim_cell()
	_ghost.visible = true
	_ghost.across = _fence_side % 2 == 0
	_ghost.flip = _fence_side >= 2
	_ghost.position = Grid.cell_to_world(cell) + _ghost.stands()
	_ghost.modulate = GHOST_OK if _can_set(cell) else GHOST_NO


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
	_place_work(kind, cell, _fence_side % 2 == 0, _fence_side >= 2)
	if kind == Work.TRAP:
		_trap_set(cell)
	_sound.play(&"craftear")
	_show_tools()
	_refresh_craft()


## A work standing on a cell, a fence on whichever side of it it was turned to.
## Shared by setting one down and by loading a game.
func _place_work(kind: int, cell: Vector2i, across := true, flip := false) -> Work:
	var work := Work.new()
	work.kind = kind
	work.cell = cell
	work.across = across
	work.flip = flip
	work.position = Grid.cell_to_world(cell) + work.stands()
	_entities.add_child(work)
	_stand_in_front()
	_placed[cell] = work
	_ground.cover([cell])
	return work


## Takes a work down with the axe: back into the bag, whole.
func _take_down(cell: Vector2i) -> void:
	var work: Work = _placed.get(cell)
	if not work or _row_full(Bag.ROW_WORK, work.kind) \
			or not _player.act(Toolkit.KINDS[Toolkit.AXE]["acts"]):
		return
	await _player.action_hit
	if not is_instance_valid(work):
		return
	_placed.erase(cell)
	_bag.make_work(work.kind)
	var chips := Puff.of(Puff.WOOD)
	chips.position = work.position
	_entities.add_child(chips)
	work.queue_free()
	_sound.play(&"recoger")
	_refresh_craft()


## What a work does: a sign says where you are and which way home is; a bench
## is a rest - a moment of the day goes by, and some strength comes back.
func _use_work(work: Work) -> void:
	_player.face(work.position - _player.position)
	if work.kind == Work.SIGN:
		_read_sign(work)
	elif work.kind == Work.BENCH:
		_rest(work)


func _read_sign(work: Work) -> void:
	var cell := work.cell
	var zone: String = World.ZONES[World.zone_at(cell)]["name"]
	var home := Vector2(World.START - cell)
	var line := "%s." % zone
	if home.length() > 3.0:
		line += " El pueblo queda %s, a %d pasos." % [_heading_word(home), roundi(home.length())]
	else:
		line += " Estás en el pueblo."
	_says.say([[line, &"house", &"arrow"]])


## The way a vector points, as a Spanish phrase: "al norte", "al sureste".
static func _heading_word(towards: Vector2) -> String:
	const WORDS := ["al este", "al sureste", "al sur", "al suroeste", "al oeste",
		"al noroeste", "al norte", "al noreste"]
	return WORDS[posmod(roundi(towards.angle() / (TAU / 8.0)), 8)]


func _rest(work: Work) -> void:
	if _resting or _energy >= MAX_ENERGY:
		return
	if not _player.act(Player.REST):
		return
	_resting = true
	await _player.action_hit
	await _hud.blink()
	_clock.pass_phase()
	_rested = minf(_rested + NAP, RESTED)
	_energy = mini(_energy + Work.REST, MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if is_instance_valid(work):
		_player.face(work.position - _player.position)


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
	if not _bag.can_pay(_relight_cost()):
		_hud.deny_materials(_bag.shortfall(_relight_cost()))
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	_pay(_relight_cost())
	_spend(FIRE_ENERGY)

	await _player.action_hit

	_sound.play(&"hoguera")
	fire.relight()


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## and it burns one of its nights for the trouble. Any fire gives a whole night's
## sleep, out in the open or on your own hearth: it used to be most of one in the
## open, and a rule you could only learn by losing to it was a rule that read as
## the game short-changing you. What the roof gives now is a fire that never has
## to be carried.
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

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	if fire:
		fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	# The hearth burns through the night and is ash by morning.
	_rooms[House.HOME].lit = false
	_rested = RESTED
	_fed = maxf(_fed - NIGHT_HUNGER, 0.0)
	_energy = MAX_ENERGY
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


## The building that still has something to put up close enough for the
## action key to reach - yours, or a teacher's once they have shown you where -
## or null. Close, because a house you can finish from across the field is a
## menu entry, not a place.
func _site_at_hand() -> House:
	for building: House in _all:
		if not building.finished() and building.near(_player.position):
			return building
	return null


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
	if site == _house and site.finished():
		_thought.think(&"casa_hecha")
		_send_for_neighbours()


## The house is up: the old man has seen it go up, and comes round a little
## later - to the door, once he is outside.
func _send_for_neighbours(when := &"casa") -> void:
	for who: int in Folk.KINDS:
		if Folk.KINDS[who].get("comes", &"") == when and not _village.lessons.has(who):
			_village.send_for(who, NEIGHBOUR_COMES)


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
	return _plinth != null and Statue.blocks(cell)


## Pays out of the bag and the stores (`Bag.take`), and shows what changed.
## Check `_bag.can_pay` first.
func _pay(costs: Dictionary) -> void:
	_bag.take(costs)
	for resource: StringName in costs:
		_show_stock(resource)


## A material in the bag changed: the sack on his back shows it. How much is
## the inventory's to say.
func _show_stock(_resource: StringName) -> void:
	_player.carrying = _bag.carried


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the inventory's button shakes, and he says so over
## his head, because the strain only says that something is too much.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	_bag_is_full(resource)
	return true


## He strains, sweats and says there is no place left for `what` (a material,
## or the icon of a find).
func _bag_is_full(what: Variant) -> void:
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe nada más: tengo los %d huecos de la mochila llenos." % _bag.places,
			&"bag", &"full", what]])
	_hud.deny_bag()


## The same refusal for one of the errands' finds, kept by kind in
## `Bag.finds` rather than as a material.
func _full_of_find(find: int) -> bool:
	if _bag.row_room(Bag.ROW_FIND, find) > 0:
		return false
	_bag_is_full(Errand.icon(find))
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
	if not _bag.can_pay(_relight_cost()):
		_hud.deny_materials(_bag.shortfall(_relight_cost()))
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	_pay(_relight_cost())
	_spend(FIRE_ENERGY)
	await _player.action_hit
	_sound.play(&"hoguera")
	_room.lit = true


## What the store here would take off you if you pressed the action key now -
## every one of its materials (seed, in the granary, and herbs) that you have
## some of in the bag, with you beside its heap - or nothing.
func _storable() -> Array:
	if not _room.at_store(_player.position):
		return []
	return (_inside_of.row()["stores"] as Array).filter(func(keeps: StringName) -> bool:
		return _bag.has_for(keeps))


## How much a building's store holds of each thing it keeps, for its heaps.
func _heap_of(building: House) -> Dictionary:
	var out := {}
	for keeps: StringName in building.row()["stores"]:
		out[keeps] = _bag.kept(keeps)
	return out


## In a cave the key quarries what is ahead, and a dish in your hands is
## eaten; there is nothing else down there.
func _intent_in_cave() -> Array:
	var at := _target(_player_cell())
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _peckish():
		return ["Comer", _eat.bind(_bag.eating)]
	if _raw_in_hand() and _peckish():
		return ["Comer crudo", _eat_raw]
	return []


## The action key in a room: the store, if you are at it with something for it -
## what you carry of what it keeps goes onto the heap - or else whoever works
## here, if you are facing them, or the hearth: cold, the key lights it;
## burning, in your own room, you lie down beside it - the same rule as outside,
## a fire to sleep by.
func _intent_indoors() -> Array:
	var keeps := _storable()
	if not keeps.is_empty():
		return ["Guardar", _store.bind(keeps)]
	var person := _village.ahead(true)
	if person and not person.sleeping:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	if _room.at_hearth(_player.position):
		if not _room.lit:
			return ["Encender", _light_hearth]
		if _room.kind == House.HOME:
			return ["Dormir", _sleep]
	return []


## What you carry of what this room keeps, onto its heap - all of it at once,
## seed and herbs together in the granary. Handed over like anything else:
## hands out to the heap, and what goes on it flies there. Seed has no picture
## of its own, so only the hands.
func _store(keeps: Array) -> void:
	var heap := _room.store_spot()
	_player.face(heap - _player.position)
	if not _player.act(Player.GIVE):
		return
	# What flies to the heap is what goes on it: the materials as their
	# pictures, the field's crops as theirs and seed as its grain - those two
	# flew nothing, and the hands went out to an empty heap.
	var flying := {}
	var delay := Handover.REACH
	for material: StringName in keeps:
		if Handover.ICONS.has(material):
			flying[material] = _bag.carried[material]
	if not flying.is_empty():
		Handover.pay(_entities, flying, _player.position, heap - Handover.HANDS)
		delay += Handover.STAGGER * flying.size()
	if Bag.HARVEST in keeps:
		Handover.pay(_entities, _bag.harvest, _player.position, heap - Handover.HANDS,
			delay, Dish.CROP_ICONS)
		delay += Handover.STAGGER * _bag.harvest.size()
	if Bag.SEEDS in keeps:
		Handover.pay(_entities, _bag.seeds, _player.position, heap - Handover.HANDS,
			delay, null)
	await _player.action_hit
	_sound.play(&"recoger")
	for material: StringName in keeps:
		_bag.put_away(material)
		if material == Bag.SEEDS:
			_show_seeds()
		elif material == Bag.HARVEST:
			_refresh_craft()
		else:
			_show_stock(material)


## The village's finished buildings whose stores would take something you
## carry, building -> what of it: only in the village or in one of its rooms,
## because "Guardar todo" is going home, not a pocket that reaches the stores
## from the far end of the map.
func _homes() -> Dictionary:
	if not (_room or not _indoors and World.in_clearing(_player_cell())):
		return {}
	var out := {}
	for building: House in _all:
		if not building.finished():
			continue
		var keeps := (building.row()["stores"] as Array).filter(func(what: StringName) -> bool:
			return _bag.has_for(what))
		if not keeps.is_empty():
			out[building] = keeps
	return out


## "Guardar todo", from the inventory: everything that has a store goes into
## it, every building at once - what `_store` does at one heap. What has no
## store (dishes, works, finds, and whatever a building not yet up would keep)
## stays in the bag.
func _store_all() -> void:
	var homes := _homes()
	if homes.is_empty():
		return
	for building: House in homes:
		for keeps: StringName in homes[building]:
			_bag.put_away(keeps)
	_sound.play(&"recoger")
	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_show_seeds()
	_refresh_craft()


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

## Puts something in your hands: a tool, what the last slot holds (seed, a
## dish, a work: `Bag.item`), or nothing (`Toolkit.NONE`, the `0` key) - which
## is what bare-handed work is done with, so it is a choice of its own rather
## than pressing a tool's key again to put it down. Reaching for a tool you have
## not made does nothing at all; for a last slot with none left, it says so,
## the slot flashing.
func _hold(kind: int) -> void:
	if kind < Toolkit.NONE and _bag.items() <= 0:
		_hud.deny_seed()
		return
	if kind >= 0 and not _bag.tools.has(kind):
		return
	_bag.held = kind
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_bag.wear(kind)
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	if _maker >= 0 and Folk.KINDS[_maker].has("cooks"):
		_cook(kind)
		return
	if kind >= Bag.SACK_ROW:
		_make_sack(kind - Bag.SACK_ROW)
		return
	if kind >= Toolkit.MASTER_ROW:
		_make_master(kind - Toolkit.MASTER_ROW)
		return
	if kind >= Work.ROW:
		_make_work(kind - Work.ROW)
		return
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
		_exchange(maker, Toolkit.KINDS[kind]["costs"], Toolkit.KINDS[kind]["icon"])
	else:
		_sound.play(&"craftear")
		_show_tools()


## The cook makes a dish: the crops are paid out of the bag and the pots, and
## the bowl comes back across the room like a tool from a teacher.
func _cook(kind: int) -> void:
	var costs: Dictionary = Dish.KINDS[kind]["costs"]
	if not Bag.enough(_bag.all_harvest(), costs) or _row_full(Bag.ROW_DISH, kind):
		return
	_bag.take_harvest(costs)
	_bag.cook(kind)
	_refresh_craft()
	var cook: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if cook:
		await _exchange(cook, costs, Dish.ICONS[kind], Dish.CROP_ICONS)
	_thought.think(&"comer")


## Whether the bag has no room for one more of this (`Bag.row_room`),
## and if so, says so - after closing the bench, which stops the world and
## with it the balloon.
func _row_full(what: int, kind: int) -> bool:
	if _bag.row_room(what, kind) > 0:
		return false
	if _bench.visible:
		_bench.close()
	_hud.deny_materials()
	if not _says.busy():
		_says.say([["No me cabe nada más en la mochila: tiene %d huecos." % _bag.places, &"bag", &"full"]])
	return true


## Ruma makes one of his works: paid like a tool, handed over like one, and
## into the bag (`Bag.works`) to be set down from the inventory.
func _make_work(kind: int) -> void:
	var costs: Dictionary = Work.KINDS[kind]["costs"]
	if _maker < 0 or not Folk.KINDS[_maker].has("invents") or not _bag.can_pay(costs) \
			or _offered_works().has(kind) or _row_full(Bag.ROW_WORK, kind):
		return
	_pay(costs)
	_bag.make_work(kind)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, costs, Work.icon(kind))
	_thought.think(&"obras")


## A teacher makes the master's version of their tool: materials paid like any
## tool's, and the finds out of what the villagers kept of your errands. It
## takes the plain one's place for good (`Bag.make_master`).
func _make_master(kind: int) -> void:
	var master: Dictionary = Toolkit.MASTERS[kind]
	if _maker < 0 or Folk.KINDS[_maker].get("teaches", Toolkit.NONE) != kind \
			or _bag.masters.has(kind) or not _bag.can_pay(master["costs"]) \
			or not Bag.enough(_bag.all_finds(), master["finds"]):
		return
	_pay(master["costs"])
	_bag.make_master(kind)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, master["costs"], master["icon"])
	else:
		_show_tools()
	_says.say([[master["does"], master["icon"]]])


## Buys Bruk's next sack (`Bag.SACKS`): only the next one, only from him, and
## only if you can pay. Every count of the bag says the new size at once.
func _make_sack(sack: int) -> void:
	if _maker < 0 or not Folk.KINDS[_maker].get("sacks", false) or sack != _bag.sacks \
			or sack >= Bag.SACKS.size() or not _bag.can_pay(Bag.SACKS[sack]["costs"]):
		return
	var row: Dictionary = Bag.SACKS[sack]
	_pay(row["costs"])
	_bag.sacks += 1
	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_show_seeds()
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, row["costs"], row["icon"])
	_says.say([[row["does"], row["icon"]]])


## A work picked off the inventory's shelf: in your hands, to set down, and in
## the last slot of the quick bar to take up again.
func _take_up(kind: int) -> void:
	_bag.item = Bag.WORK
	_bag.held = Bag.WORK
	_bag.placing = kind
	_show_tools()
	_refresh_craft()


## A dish picked off the inventory's shelf: in your hands, to eat with the
## action key, and in the last slot like a work.
func _take_dish(kind: int) -> void:
	if not _bag.dishes.has(kind):
		return
	_bag.item = Bag.DISH
	_bag.held = Bag.DISH
	_bag.eating = kind
	_show_tools()
	_refresh_craft()


## Eats the dish in your hands: its energy back at once, as far as full, and
## its `fills` off the hunger. Not when he is full of both already - that
## would be throwing it away.
func _eat(kind: int) -> void:
	if not _bag.dishes.has(kind) or not _peckish():
		return
	_bag.eat(kind)
	_fed = minf(_fed + Dish.KINDS[kind]["fills"], FED)
	_energy = mini(_energy + Dish.KINDS[kind]["energy"], MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_sound.play(&"recoger")
	_show_tools()
	_refresh_craft()


## What lighting a cold fire costs: the wood, unless you have the stone that
## strikes the spark (`Market.FIRESTONE`).
func _relight_cost() -> Dictionary:
	return {} if _bought.has(Market.FIRESTONE) else RELIGHT


## Fossils into the pouch, rising where they came from.
func _pay_fossils(count: int, at: Vector2) -> void:
	_bag.fossils += count
	Gain.pop(_entities, at, count, Market.icon(-1))
	_thought.think(&"fosil")
	_refresh_craft()


## A trader's stall, opened on the action key.
func _trade(trader: Trader) -> void:
	_player.face(trader.global_position - _player.position)
	_stall.open(trader.number, _bag.fossils, _bought)


## Bought at a stall: the fossils go, the thing is yours for good, and it
## changes what it changes from now on (`_wear_goods`).
func _buy(good: int) -> void:
	var price: int = Market.GOODS[good]["price"]
	if _bought.has(good) or _bag.fossils < price:
		return
	_bag.fossils -= price
	_bought[good] = true
	_wear_goods()
	_sound.play(&"recoger")
	_stall.show_state(_bag.fossils, _bought)
	_refresh_craft()


## What the market's goods change that is not asked for where it happens:
## how far beasts see you, and how fast you go.
func _wear_goods() -> void:
	Critter.charm = Market.FANG_SIGHT if _bought.has(Market.FANG) else 1.0
	_player.shod = Market.SANDALS_PACE if _bought.has(Market.SANDALS) else 1.0


## Whether eating would do anything: room in the belly or in the energy.
func _peckish() -> bool:
	return _energy < MAX_ENERGY or _fed < FED - 1.0


## Fish or meat picked off the inventory's shelf: in your hands, to eat raw or
## roast at a fire, in the last slot like a dish.
func _take_raw(material: StringName) -> void:
	if _bag.carried.get(material, 0) <= 0:
		return
	_bag.item = Bag.RAW
	_bag.held = Bag.RAW
	_bag.raw = material
	_show_tools()
	_refresh_craft()


## Whether the fish or meat in your hands is there to eat or roast.
func _raw_in_hand() -> bool:
	return _bag.held == Bag.RAW and _bag.carried.get(_bag.raw, 0) > 0


## Eats the fish or meat in your hands as it is: a mouthful.
func _eat_raw() -> void:
	if not _raw_in_hand() or not _peckish():
		return
	var food: Dictionary = Dish.RAW[_bag.raw]
	_bag.carried[_bag.raw] -= 1
	_show_stock(_bag.raw)
	_fed = minf(_fed + food["fills"], FED)
	_energy = mini(_energy + food["energy"], MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_sound.play(&"recoger")
	_thought.think(&"crudo")
	_show_seeds()
	_refresh_craft()


## Roasts the fish or meat in your hands at the fire beside you: the crouch to
## set it in the embers, and it comes back a dish, into the bag.
func _roast() -> void:
	if not _raw_in_hand():
		return
	var kind: int = Dish.RAW[_bag.raw]["roasts"]
	if _row_full(Bag.ROW_DISH, kind) or not _player.act(Player.PLANT):
		return
	var material := _bag.raw
	await _player.action_hit
	if _bag.carried.get(material, 0) <= 0:
		return
	_bag.carried[material] -= 1
	_show_stock(material)
	_bag.cook(kind)
	_sound.play(&"hoguera")
	Gain.pop(_entities, _player.position + Gain.OVERHEAD, 1, Dish.ICONS[kind])
	_show_seeds()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_bag.tools, _bag.held, _bag.masters)
	# The seed slot lights with the seed in hand, so it hears too.
	_show_seeds()
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with. A handful of grain is walked
	# with bare hands.
	_player.holding = maxi(_bag.held, Toolkit.NONE)


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.fossils = _bag.fossils
	_craft.show_state(_bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.sowing if _bag.held == Bag.GRAIN else Crop.NONE, missions, _bag.row(),
		_bag.places, _bag.placing if _bag.held == Bag.WORK else -1,
		_bag.eating if _bag.held == Bag.DISH else -1, _in_stores(), not _homes().is_empty())
	# What was cooked, made or taken down may be what the last slot shows.
	_show_seeds()


## Store -> what is in it, every material and the field's (`Bag.HARVEST`):
## what the HUD's village panel unfolds to.
func _in_stores() -> Dictionary:
	var out := {}
	for resource: StringName in _bag.carried:
		out[resource] = _bag.in_stores(resource)
	out[Bag.HARVEST] = _bag.in_stores(Bag.HARVEST)
	return out


## The mission on the maps: the one chosen, while it lasts, or else the newest -
## the building most lately staked out, which is the one just asked for.
func _tracked_mission(missions: Array) -> Dictionary:
	for mission: Dictionary in missions:
		if mission["tracked"]:
			return mission
	return {}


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


## Opens `who`'s bench: what they make, and nothing of yours but what it costs.
## A tool is made with the one who knows how - the axe at Urko's bench, the rod
## with Ameka - so there is no making anything from the inventory.
func _open_bench(who: int) -> void:
	_maker = who
	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works(),
		_bag.all_finds(), _bag.masters, _bag.sacks)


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


# --------------------------------------------------------------------------
# The village's upkeep
# --------------------------------------------------------------------------

## Every building standing finished, yours too: what `Folk.PER_HOUSE` counts.
func _houses() -> int:
	return _all.filter(func(building: House) -> bool: return building.finished()).size()


## The people living in the village, you not among them: `Folk.PER_HEAD`.
func _heads() -> int:
	return Folk.KINDS.keys().filter(_village.works).size()


## What the village eats a day, store -> how much: every housed villager's
## `upkeep`, counted by houses or by heads.
func _upkeep() -> Dictionary:
	var out := {}
	for who: int in Folk.KINDS:
		var upkeep: Dictionary = Folk.KINDS[who].get("upkeep", {})
		if upkeep.is_empty() or _village.state(who) < Folk.HOUSED:
			continue
		var count := _houses() if upkeep["per"] == Folk.PER_HOUSE else _heads()
		if count > 0:
			out[upkeep["takes"]] = out.get(upkeep["takes"], 0) + count
	return out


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


## A find worked off something growing - a yew, a resin pine, flax, obsidian:
## into the bag, as much as fits, its picture flying up to his hands, and the
## errand that wants it told.
func _on_found(find: int, amount: int, prop: Harvestable) -> void:
	var given := _bag.give_find(find, amount)
	if given <= 0:
		return
	if is_instance_valid(prop):
		Handover.throw(_entities, Errand.icon(find), prop.position, _player.position)
		Gain.pop(_entities, _gained_at(prop.position), given, Errand.icon(find))
	_refresh_craft()


## Into the bag, as much as fits: what does not is left where it fell. The
## refusal is asked before any work starts (`_full`), so this only clips the last
## armful - three logs off a tree with two places left in the bag. What did go in
## is said where it came from (`at`): "+3" and a log rising off the tree.
func _on_gathered(resource: StringName, amount: int, at: Vector2) -> void:
	var had: int = _bag.carried[resource]
	_bag.add(resource, amount)
	_show_stock(resource)
	at = _gained_at(at)
	Gain.pop(_entities, at, _bag.carried[resource] - had, Handover.ICONS[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1, at, 1)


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
## trail are picked there and then, and the map points at the den, where the
## trap goes.
func _ask_bear(person: Villager) -> bool:
	var plan := Bear.plan(_rng)
	if plan.is_empty():
		return false
	_bear = plan
	_show_bear()
	_tracking = Bear.MISSION
	_refresh_craft()
	var zone: String = World.ZONES[World.zone_at(_bear["den"])]["name"]
	person.say([["Huellas frescas en %s. Es él, el oso que nos echó del claro: no hay otras garras así." % zone],
		[KeyPad.keyed("Pídele a Ruma una trampa, sigue el rastro hasta su guarida y ponla allí. Te lo marco en el mapa {map}."),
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
	_beast.mauled.connect(_mauled.bind(_beast))
	_entities.add_child(_beast)
	_stand_in_front()


## The homotherium round today's lair while you are near it: there when you
## come within `PROWLS` cells, let go past `PROWL_GONE` unless it is after you,
## and at a new lair at dawn. The first time it gives chase, he knows to run.
func _tend_prowler() -> void:
	var lair := Critter.lair(_day)
	if _prowler and not is_instance_valid(_prowler):
		_prowler = null
	if _prowler:
		if _prowler.chasing():
			_thought.think(&"homoterio")
		elif _prowler.home != lair \
				or _player.position.distance_to(_prowler.position) > PROWL_GONE * Grid.TILE_SIZE.x:
			_prowler.queue_free()
			_prowler = null
		return
	if lair == Errand.NOWHERE or Vector2(_player_cell() - lair).length() > PROWLS:
		return
	_prowler = Critter.new()
	_prowler.kind = Critter.HOMOTHERIUM
	_prowler.home = lair
	_prowler.watch = _player
	_prowler.position = Grid.cell_to_world(lair)
	_prowler.mauled.connect(_mauled.bind(_prowler))
	_entities.add_child(_prowler)
	_stand_in_front()


## The bear or the homotherium has you: a blow that costs `Bear.MAUL` energy
## and throws you back the way it came, as far as there is ground to land on.
func _mauled(by: Critter) -> void:
	if not is_instance_valid(by):
		return
	var away := (_player.position - by.position).normalized()
	_spend(mini(Bear.MAUL, _energy))
	_hud.deny_energy()
	_sound.play(&"golpe")
	_player.move_and_collide(away * Bear.THROWN)
	var flash := _player.create_tween()
	flash.tween_property(_player, "modulate", Color.WHITE, 0.4).from(Color(2.2, 0.6, 0.5))
	_says.say([[KeyPad.keyed(Critter.KINDS[by.kind]["mauls"]), &"energy"]])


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
	_says.say([["Ya está puesta. Ahora, a alejarme sin hacer ruido... y a esperar.", Work.icon(Work.TRAP)]])


## On every moment of the day: a trap set long enough ago, with nobody near
## it, has the bear in it. A night slept counts as long enough whenever the
## trap went down: waking to find it still empty would say the night had not
## passed.
func _spring_trap() -> void:
	if _bear.get("stage", -1) != Bear.TRAPPED:
		return
	var waited: float = _clock.now() - _bear["set"]
	var slept := int(_clock.now() / Clock.DAY) > int(_bear["set"] / Clock.DAY)
	if waited < Bear.SETTLE and not slept:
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
	var room := _bag.room(&"meat")
	_bag.add(&"meat", Bear.MEAT)
	if Bear.MEAT > room:
		_bag.stored[&"meat"] = _bag.stored.get(&"meat", 0) + Bear.MEAT - room
	_show_stock(&"meat")
	_refresh_craft()
	Handover.throw(_entities, Handover.ICONS[&"meat"], person.position, _player.position)
	_pay_fossils(Market.HUNT_PAYS, person.position)
	person.say([["¡Lo tenemos! Después de tantos inviernos... Ya nadie tendrá que huir de este claro."],
		["Toma tu parte de la carne: lo que no te quepa está en mi ahumadero.", Bear.MEAT, &"meat"],
		["Y estos fósiles, que guardaba para quien lo cazara.", Market.HUNT_PAYS, Market.icon(-1)]])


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
		step = "Pon la trampa en su guarida"
		at = Grid.cell_to_world(_bear["den"])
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
## bear to set it for and you have none. Work -> why not, for the ones it
## shows greyed; the rest are not in it.
func _offered_works() -> Dictionary:
	if _bag.works.has(Work.TRAP):
		return {Work.TRAP: "ya tienes una"}
	if _bear.get("stage", -1) != Bear.HUNTING:
		return {Work.TRAP: "solo con un oso que cazar"}
	return {}


# --------------------------------------------------------------------------
# Tarsa's mammoth
# --------------------------------------------------------------------------

## Whether Tarsa has a statue to propose: her stoneyard is up and she has not
## yet.
func _statue_due() -> bool:
	return _statue.is_empty() and _village.state(Folk.MASON) >= Folk.HOUSED


## Whether there are still bones to find or to put on the plinth: what makes it
## a mission.
func _gathering_bones() -> bool:
	return not _statue.is_empty() and _statue["given"] < Statue.BONES


## Tarsa proposes the mammoth: the plinth goes up in the square at once, and the
## bones are scattered over the world.
func _propose_statue(person: Villager) -> bool:
	var bones := Statue.scatter(_rng)
	if bones.is_empty():
		return false
	_statue = {"given": 0, "carried": 0, "bones": bones}
	_show_statue()
	_tracking = Statue.MISSION
	_refresh_craft()
	person.say([["Antes del invierno largo había un mamut en la plaza: sus huesos, sobre una piedra que tallé yo. Era el orgullo del clan."],
		["Cuando huimos, las bestias se llevaron los huesos y los desperdigaron por todo el valle."],
		["Tráeme los %d y lo levantamos otra vez. Tendrás que buscarlos tú: nadie sabe dónde acabó cada uno." % Statue.BONES,
		Statue.BONES, Statue.ICON, &"arrow", &"house"]])
	return true


## The plinth with the bones on it, and every bone still lying out there, as
## `_statue` has them: when Tarsa proposes it and on loading.
func _show_statue() -> void:
	if _plinth:
		_plinth.queue_free()
		_plinth = null
	for bone: Sprite2D in _bones.values():
		bone.queue_free()
	_bones.clear()
	if _statue.is_empty():
		return
	_plinth = Statue.new()
	_plinth.given = _statue["given"]
	_entities.add_child(_plinth)
	_ground.cover(Statue.cells())
	for cell: Vector2i in _statue["bones"]:
		_bones[cell] = Statue.make(cell)
		_entities.add_child(_bones[cell])
	_stand_in_front()


## The bone within reach, or `Errand.NOWHERE`.
func _bone_at_hand() -> Vector2i:
	for cell: Vector2i in _bones:
		if _bones[cell].position.distance_to(_player.position) < Errand.REACH:
			return cell
	return Errand.NOWHERE


## Picks a bone up: he bends for it, and it is one more to carry home.
func _pick_bone(cell: Vector2i) -> void:
	_player.face(_bones[cell].position - _player.position)
	if not _player.act(Player.PICK):
		return
	await _player.action_hit
	if not _bones.has(cell):
		return
	_bones[cell].queue_free()
	_bones.erase(cell)
	_statue["bones"].erase(cell)
	_statue["carried"] += 1
	_sound.play(&"recoger")
	_refresh_craft()
	var line := "Un hueso de mamut. Ya llevo %d." % _statue["carried"]
	if _statue["bones"].is_empty():
		line = "¡El último! Ya puedo llevárselos a Tarsa, a la plaza."
	_says.say([[line, _statue["carried"], Statue.ICON]])


## Puts every bone carried on the plinth: they fly to it, and it is drawn with
## them in place. The last one finishes the mammoth.
func _give_bones() -> void:
	var count: int = _statue["carried"]
	_statue["carried"] = 0
	_statue["given"] += count
	_player.face(_plinth.position - _player.position)
	_player.act(Player.GIVE)
	var last: Handover = null
	for i in count:
		last = Handover.throw(_entities, Statue.ICON, _player.position,
			_plinth.position + Vector2(0.0, -40.0), Handover.REACH + i * Handover.STAGGER)
	await last.landed
	if not _plinth:
		return
	_plinth.given = _statue["given"]
	var dust := Puff.of(Puff.STONE)
	dust.position = _plinth.position
	_entities.add_child(dust)
	_sound.play(&"recoger")
	_refresh_craft()
	if _plinth.finished():
		_pay_fossils(Market.HUNT_PAYS, _plinth.position)
		_plinth.say([["¡El mamut, entero otra vez! El clan vuelve a tener su orgullo.", Statue.ICON],
			["Entre sus huesos había fósiles: son tuyos.", Market.HUNT_PAYS, Market.icon(-1)]])
	else:
		_plinth.say([[Statue.BONES - _statue["given"], Statue.ICON]])


## The mammoth, as a mission: the bones still to find, then the plinth. The
## bones are not marked on the map - finding them is the errand - so it points
## nowhere until they are all found, and then at the plinth.
func _statue_mission(tracked: bool) -> Dictionary:
	var mission := {"id": Statue.MISSION, "title": "El mamut de Tarsa",
		"step": "Lleva los huesos a la plaza",
		"needs": [{"icon": Statue.ICON, "name": "huesos",
			"have": _statue["given"] + _statue["carried"], "want": Statue.BONES}],
		"tracked": tracked}
	if (_statue["bones"] as Array).is_empty():
		mission["at"] = _plinth.position
	else:
		mission["step"] = "Busca huesos de mamut"
	return mission


# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------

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
		"at": _outside() if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"fed": _fed,
		"bought": _bought,
		"rested": _rested,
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


## Where he is in the world while he is in a room or a cave: at its door.
func _outside() -> Vector2:
	if _cave:
		return Cave.outside(_cave.index)
	return _inside_of.position + House.OUTSIDE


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
	_title = data["title"]
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	# Games saved before hunger and sleep start fed and rested.
	_fed = data.get("fed", FED)
	_rested = data.get("rested", RESTED)
	_bought = data.get("bought", {})
	_wear_goods()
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
