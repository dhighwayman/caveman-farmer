class_name Player
extends CharacterBody2D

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
## And once you are out of breath (`winded`): the walk drags until it is back.
@export var winded_pace := 0.8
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
## log does when he cannot carry another. Giving is both arms held out, palms
## up: what he does handing materials over and taking a tool back, because at
## this size the two are the same picture. Waking is last, and is the sleeping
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
const GIVE := 10
## Throwing the spear: drawn back over the shoulder and hurled.
const THROW := 11
## Building, a gesture a kind of stage (`House.STAGES`' `acts`): kneeling to
## set a flat stone down for a floor, pounding a post in with a stone mallet
## for walls and frames, and pushing a bundle of straw up overhead for a roof.
## They used to borrow sowing, the bare-handed blow and the gathering bend,
## and a house going up looked like a man weeding round it.
const LAY := 12
const POUND := 13
const THATCH := 14
## Getting up off the ground on the first morning. It has no rows of its own:
## see `plays`.
const WAKE := 15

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
## repeating those would have him put it down and pick it up again; and it holds
## its last frame after the bite, while the fish comes up on the line. Lying down to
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
	WAIT: {"fps": 6.0, "from": 3, "loops": 3, "holds": 4,
		"lands": FRAMES, "then": -1},
	TILL: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	STRAIN: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	GIVE: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	THROW: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},
	LAY: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	POUND: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 7, "then": -1},
	THATCH: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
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

## How many walks that sheet stacks: bare hands and the six tools.
const WALKS := 7

## The three ways he goes, a row each: the walk, a run (`run` held, while
## `may_run`) and creeping along crouched (`sneak`, pressed to start and to
## stop), which animals see from much closer (`Critter.SNEAK_SIGHT`). `pace` is
## times his `speed`, `cycle` times the walk's `walk_fps` on top of the pace -
## a run's stride is longer, so its legs turn over slower than the pace alone
## says. A gait with a `sheet` walks in it, eight headings of PixelLab `v3`
## (`run_v3`, `sneak_v3`), bare-handed and with no sack: whatever he carries
## comes back in his hands when he walks again. `offset` stands it on its feet.
const WALKING := 0
const RUNNING := 1
const SNEAKING := 2
const GAITS := {
	WALKING: {"pace": 1.0, "cycle": 1.0},
	RUNNING: {"pace": 1.9, "cycle": 0.75, "offset": -27.0,
		"sheet": preload("res://assets/player_run.png")},
	SNEAKING: {"pace": 0.55, "cycle": 1.0, "offset": -25.0,
		"sheet": preload("res://assets/player_sneak.png")},
}
## How he is going now, moving or not.
var gait := WALKING
## Set from `main.gd`, which keeps the stamina: whether he has the breath and
## the strength left to run, and whether he is so out of breath the walk drags.
var may_run := true
var winded := false
## Times every pace, set from `main.gd`: more than one in the market's sandals.
var shod := 1.0
## Whether he has crouched down to creep (`sneak`): he stays down until the
## key again, or a run.
var _crouched := false
## The walk sheet as the scene has it, for going back to it after a run.
var _plain: Texture2D
var _plain_rows := 0
var _plain_offset := 0.0

## Up and down the steps in the land: a scramble and a hop (`Climb`), its
## `ground` handed in by `main.gd`, which knows when he is indoors.
var climb := Climb.new()

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act
@onready var _rod: Rod = $Rod
## The sack on his back, and what pokes out of its mouth: PixelLab equipment,
## drawn for the bare-handed walk and worn over all seven - the stride is the
## same with a tool in his hands, so a layer's frame is the walk's column in the
## heading's row of its block. Children of the walk, so they go when an action
## takes the walk's place: no action was drawn with them. The sack, then the
## second most carried material, then the most carried, each over the last.
@onready var _sacks: Array[Sprite2D] = [$Walk/Sack, $Walk/Poke, $Walk/Topmost]
const SACK_BEHIND := [SOUTH_EAST, SOUTH, SOUTH_WEST]
## The blocks of `player_sack.png`, eight headings each: the sack nearly empty,
## half full and full, then each material sticking out of its mouth. Those were
## drawn on the half-full sack and carry a little of it, so they go on it and
## the full one, which covers that, and not on the flat one - nothing pokes out
## of a nearly empty sack anyway.
const FLAT := 0
const HALF := 1
const FULL := 2
const POKES := {&"wood": 3, &"stone": 4, &"herb": 5, &"fish": 6, &"meat": 7}
## How much in the bag, all materials together, makes the sack half full, and
## full: a fifth and two fifths of all five bags' worth.
const HALF_FROM := 10
const FULL_FROM := 20

## What is in his bag, material -> how many, set from `main.gd`: the sack is the
## bag, so it is on his back only when something is in it, as full as it is,
## with the two things he has most of sticking out.
var carrying := {}:
	set(value):
		carrying = value
		if is_node_ready():
			_pack()
## Which block each of `_sacks` shows, or `NONE`.
var _blocks := [NONE, NONE, NONE]

## Somewhere he is walking to by himself, or `NOWHERE`. While he is, the keys do
## nothing: building a house is a walk round it that the game takes for you.
const NOWHERE := Vector2.INF
var _goal := NOWHERE
## How much faster than his own pace he goes there.
var _hurry := 1.0
## Where a click sent him: points to walk through, the next first. Unlike `_goal`
## this is his own walk, so he walks it as he walks with the keys - into trees,
## round villagers - and a key, or getting stuck, ends it.
var _route: Array[Vector2] = []
## How close to a point of the route counts as there, and how long he may push
## without getting anywhere before he gives up on it: a villager standing in
## the way would otherwise have him treading on the spot for good.
const ARRIVE := 3.0
const STUCK := 0.4
var _stuck := 0.0
## Whether the keys are off for a moment while the game shows him something -
## a tool changing hands, a new building site. He stands, breathing.
var still := false
## Whether somebody is talking to him: he stands and listens until they are
## done, or a key puts the line away (`Speech`). Set every frame by `main.gd`,
## so apart from `still`, which the game sets and clears around what it shows.
var listening := false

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


func _ready() -> void:
	_plain = _walk.texture
	_plain_rows = _walk.vframes
	_plain_offset = _walk.offset.y
	_walk.frame_changed.connect(_wear_sack)
	_pack()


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
	if still or listening:
		input = Vector2.ZERO
		_route.clear()
	if input != Vector2.ZERO:
		_route.clear()

	_go_as(_gait_for(input))
	var pace: float = speed * GAITS[gait]["pace"] * shod
	if gait == WALKING:
		pace *= (tired_pace if tired else 1.0) * (winded_pace if winded else 1.0)
	var got_there := false
	var routed := _goal == NOWHERE and _steer(pace * delta)
	if routed:
		input = (_route[0] - position).normalized()
	# Only on his own feet: a walk the game takes for him goes round a house.
	var lift := 0.0
	if _goal == NOWHERE and input != Vector2.ZERO:
		var climbing := climb.step(position, input, delta)
		pace *= climbing.x
		lift = climbing.y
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
		var was := position
		velocity = input * pace
		move_and_slide()
		if routed:
			_stuck = _stuck + delta if position.distance_to(was) < pace * delta * 0.25 else 0.0
			if _stuck > STUCK:
				_route.clear()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite, and the screen is scaled by any
		# fraction, so nothing downstream would round it back.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = -lift
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		# In the air the legs hold their stride.
		if not climb.airborne():
			_walk_time += delta * walk_fps * (pace / speed) * GAITS[gait]["cycle"]
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		if climb.landed:
			stepped.emit()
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
	_route.clear()


## Sends him along `route`, a click's way somewhere: through each point in
## turn, walking as the keys walk him.
func follow(route: Array[Vector2]) -> void:
	_route = route
	_stuck = 0.0


## Stops a click's walk where he is.
func halt() -> void:
	_route.clear()


## Whether he is still on a click's way somewhere.
func following() -> bool:
	return not _route.is_empty()


## Drops the points of the route he has reached; whether any are left to go to.
func _steer(step: float) -> bool:
	while not _route.is_empty() and position.distance_to(_route[0]) <= maxf(ARRIVE, step):
		_route.remove_at(0)
	return not _route.is_empty()


## Whether an action is playing: a click does nothing until it is over, as the
## key does nothing.
func acting() -> bool:
	return _action != NONE


## Which way he faces, as `face` leaves it, to put back with `turn_back`: asking
## what the key would do towards the pointer means turning him there for a
## moment without him being seen to turn.
func turned() -> Array:
	return [_heading, _want, _facing_left]


func turn_back(was: Array) -> void:
	_heading = was[0]
	_want = was[1]
	_facing_left = was[2]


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


## The sack's frame for the walk's. Over him, as PixelLab drew it, except when he
## faces us: then it is behind him, because over him its strap crosses the arms
## that hold a tool, which the layer was drawn without. Sideways it has to be
## over him, or the hide on his back shows through it like a hole.
func _wear_sack() -> void:
	for i in _sacks.size():
		var sack := _sacks[i]
		sack.visible = _blocks[i] != NONE and gait == WALKING
		if sack.visible:
			sack.frame = (_blocks[i] * HEADINGS + _heading) * sack.hframes \
				+ _walk.frame % _walk.hframes
			sack.show_behind_parent = _heading in SACK_BEHIND


## Which sack, and what in it shows, for what he is carrying.
func _pack() -> void:
	var total := 0
	var kinds: Array = []
	for material: StringName in carrying:
		if carrying[material] > 0:
			total += carrying[material]
			kinds.append(material)
	kinds.sort_custom(func(a: StringName, b: StringName) -> bool:
		return carrying[a] > carrying[b])
	_blocks = [NONE, NONE, NONE]
	if total > 0:
		_blocks[0] = FULL if total >= FULL_FROM else HALF if total >= HALF_FROM else FLAT
	if _blocks[0] != FLAT and total > 0:
		# The most carried last, so it is the one on top.
		_blocks[2] = POKES.get(kinds[0], NONE)
		if kinds.size() > 1:
			_blocks[1] = POKES.get(kinds[1], NONE)
	_wear_sack()


## Which row of the walk sheet: the block for what is in his hands, then the
## heading. A run or a creep has a sheet of its own, one block.
func _walk_row() -> int:
	if gait != WALKING:
		return _heading
	return (holding + 1) * HEADINGS + _heading


## The gait the keys ask for: a run while `run` is held and he may, the
## creep while crouched, else the walk. A walk the game takes him on is a walk.
func _gait_for(input: Vector2) -> int:
	if Input.is_action_just_pressed("sneak") and not still and not listening:
		_crouched = not _crouched
	if _goal != NOWHERE:
		return WALKING
	if Input.is_action_pressed("run") and may_run and input != Vector2.ZERO:
		_crouched = false
		return RUNNING
	return SNEAKING if _crouched else WALKING


## Whether he is running right now: what spends the stamina, in `main.gd`.
func running() -> bool:
	return gait == RUNNING


## Whether he is creeping: what animals ask before they see him.
func sneaking() -> bool:
	return gait == SNEAKING


## Into a gait's sheet, or back to the walks.
func _go_as(next: int) -> void:
	if next == gait:
		return
	gait = next
	var sheet: Texture2D = GAITS[gait].get("sheet", _plain)
	# Back to the first frame before the rows change, or it points past the
	# end of a shorter sheet.
	_walk.frame = 0
	_walk.texture = sheet
	_walk.vframes = HEADINGS if GAITS[gait].has("sheet") else _plain_rows
	_walk.offset.y = GAITS[gait].get("offset", _plain_offset)
	_wear_sack()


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


## How the wait for a bite ended, told when it does (`action_hit`): a fish on
## the line comes up out of the water on it, an empty hook just goes slack. The
## wait `holds` its last frame for as long as that takes to see.
func reel(caught: bool) -> void:
	_rod.reel(caught)


## How long a cast takes, from the key to the float on the water.
static func cast_time() -> float:
	return float(FRAMES) / ACTIONS[CAST]["fps"]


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
	if walking_to() or still or listening:
		return
	if event.is_action_pressed("gather"):
		gather_requested.emit()
