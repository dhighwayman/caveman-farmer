class_name Villager
extends Node2D

## One of the twenty, going about their day where they live.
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
## What they do with a part of the day is their routine's (`Routine.at`): stand
## somewhere, wander round it, walk a round of places, or ply their trade - out
## to where it is done, at it a while, and home with what it got, carried where
## you can see it (`follow`). The wander is the one thing in this game that is
## *not* derived from the cell it happens in. Everything `World` knows is a function so it can be forgotten
## and asked again; this is forgotten and not asked again, and that is fine,
## because nothing later has to agree with where somebody was standing. What it
## buys is that twenty villagers do not step in time with each other, which they
## would if their wander came out of the same seeded roll their homes do.

## Which frame of each row they stand on: the first, as for the player, because
## they walk on the same PixelLab template and it starts every direction at rest.
const STANDING := Player.STANDING
## How many frames a row of their sheet has: the template's eight, as the
## scene's `hframes` says. The map reads it to cut one out.
const FRAMES := 8

## At their bench, indoors: the heading they work facing (`Interior.ROOMS`'
## `works`), or -1. They work a PixelLab loop of their trade there
## (`Folk.work_of`: one row, frame 0 standing, then eight of the work), played
## there and back so it needs no seam, `WORK_FPS`; spoken to, they turn to
## you on their walking sheet and go back to it after.
var bench := -1
const WORK_FPS := 8.0
var _work_time := 0.0
var _working := false
## Asleep in their room at night (`lie_down`): the last frames of their
## PixelLab sleep (`Folk.sleep_of`) breathing there and back at `SLEEP_FPS`,
## and the `sleep` pictogram rising off them every `DREAM_FOR` seconds.
var sleeping := false
const SLEEP_FPS := 1.6
const DREAM_FOR := 2.4
const DREAM_RISE := 14.0
var _dream: Sprite2D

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
## Whoever they talk to - you. While their balloon is up they stop where they
## are, once the step they are on is over, and stand facing you: somebody who
## talks to you while walking off reads as somebody who is not talking to you.
var listener: Node2D = null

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

## How far, in pixels, and how quickly they lean in to hand something over.
const LEAN := 4.0
const LEAN_TIME := 0.18

## The cells still to walk to get to `anchor`, nearest first.
var _path: Array[Vector2i] = []

## What they are doing with this part of the day: a verb of `Routine.DOES`, the
## stops of a round, which one they are making for, and whether they have
## stopped at it yet.
var _does := "pasear"
var _stops: Array[Vector2i] = []
var _stop := 0
var _paused := false
## Where a `corro` looks: the middle of the ring.
var _looks_at := Vector2i.ZERO

## How long they stop at each place of a round, in seconds, at least and at most.
const STOP_PAUSE := Vector2(2.0, 5.0)

## Their trade (`Folk.KINDS`' `works`), and the three things about it only the
## village can answer: where to work, given the routine's place - `[stand,
## face]`, or empty for anywhere there - whether a cell is still something of
## their trade, and where what they bring home goes.
var trade := {}
var find_work := Callable()
var works_at := Callable()
var drop_at := Vector2.ZERO
## And the village's three about the day's work (`Village`): a load is home
## (`bring`, into the stores), whether their day's work is done - `Folk.GATHERS`
## loads, fewer while the village is hungry (`done`) - and what to do with the
## rest of it then (`pastime`, a plan like `Routine.at`'s).
var bring := Callable()
var done := Callable()
var pastime := Callable()
## Whether they may say their next line of a chat now (`Village.may_speak`):
## near him, one voice at a time.
var may_speak := Callable()
## How much longer each blow and each breather at the door takes: more than one
## while the village is hungry (`Village.SLOW`).
var slow := 1.0

## How far a trip to work has got, how many blows it has left, the cell they
## work at, and the fisherwoman's rod.
var _job := IDLE
var _beats := 0
var _facing_cell := Vector2i.ZERO
var _tool: Rod
## Where they meant to stand to work, and how many spots they have set out for
## and found no work at since they last did any.
var _work_from := Vector2i.ZERO
var _tries := 0
## How many of those before they give up on work until the next part of the day.
const TRIES := 3
## How far they stroll round the place instead.
const STROLL := 2

## The legs of a trip to work: not on one, on the way out, at it, on the way
## home with a load, and the breather at the door before setting out again.
const IDLE := 0
const GOING := 1
const WORKING := 2
const HOMING := 3
const RESTING := 4

## How many blows a load takes and how long each is, and how long they stop at
## the door between trips.
const BEATS := 5
const BEAT := 0.9
const DOOR_PAUSE := 2.5
## The rows facing away from the camera, where what they hold is behind them.
const AWAY := [Player.NORTH_WEST, Player.NORTH, Player.NORTH_EAST]

@onready var _sprite: Sprite2D = $Walk
## Up and down the steps in the land, as he does (`Climb`).
var climb := Climb.new()
var _speech: Speech

## A PixelLab exclamation mark over their head while they have something to send
## you off on (`main.gd`'s `_beckoning`), bobbing so it is seen from afar.
const BECKON := preload("res://assets/ui/icon_beckon.png")
const BECKON_BOB := 2.0
const BECKON_SPEED := 4.0
var beckons := false
var _beckon: Sprite2D
## A PixelLab storm cloud in its place while the village is angry
## (`Village._process`), so you see it from afar as you see a `!`.
const CROSS := preload("res://assets/ui/icon_angry.png")
var cross := false
var _cross: Sprite2D

## Who they are chatting with, on their own time (`charla`, from `pastime`),
## and how many more things they have to say before they go their way.
var _partner: Villager = null
var _chat_left := 0
const CHAT_LINES := 3
## A chat written for the two of them (`Village._exchange`), `[who, page]` a
## line still to say: one Array the two share, so each says their own lines in
## turn and either can see it run out. Empty for a chat of odd things said.
var _script: Array = []
var _scripted := false
## How much longer a written chat may take, a line.
const CHAT_LINE_FOR := 8.0
## The last one they chatted with: not straight away again (`Village._company`).
var chatted: Villager = null
## How long a chat may take, meeting included, in seconds: two who cannot reach
## each other give up.
const CHAT_FOR := 30.0
## How long they leave between one thing said and the next, at least and most.
const CHAT_PAUSE := Vector2(1.5, 3.5)
## How long a pastime lasts before they think of another, at least and most,
## in seconds: their own time is a few things, not one walk all afternoon.
const SPARE := Vector2(20.0, 40.0)
var _spare := INF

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
	_beckon = Sprite2D.new()
	_beckon.texture = BECKON
	_beckon.centered = false
	_beckon.visible = false
	add_child(_beckon)
	_cross = Sprite2D.new()
	_cross.texture = CROSS
	_cross.centered = false
	_cross.visible = false
	add_child(_cross)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)
	if trade.get("rod", false):
		_tool = Rod.new()
		_tool.visible = false
		add_child(_tool)


func _process(delta: float) -> void:
	if sleeping:
		_breathe(delta)
		return
	_show_beckon()
	_spare -= delta
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		if _speech.busy() and (listener or _speech.aside):
			_listen(delta)
			return
		_stand(delta)
		return
	var climbing := climb.step(position, goal - position, delta)
	position = position.move_toward(goal, pace * climbing.x * delta)
	if not climb.airborne():
		_walk_time += delta * walk_fps * climbing.x
	var step := int(_walk_time) % _sprite.hframes
	if climb.landed:
		stepped.emit()
	_sprite.frame = _row * _sprite.hframes + step
	if step != _last_step and step in FOOTFALLS:
		stepped.emit()
	_last_step = step
	_sprite.position.y = -climbing.y


## The mark over the head: above the top of their cell, and out of the way
## while they speak, since the balloon hangs in the same place.
## The cloud of an angry villager hangs there too, unless a `!` has it.
func _show_beckon() -> void:
	_beckon.visible = beckons and not _speech.busy()
	_cross.visible = cross and not beckons and not _speech.busy() and visible
	var top := _sprite.offset.y * 2.0
	var bob := roundf(sin(Time.get_ticks_msec() / 1000.0 * BECKON_SPEED) * BECKON_BOB)
	if _beckon.visible:
		_beckon.position = Vector2(-BECKON.get_width() / 2, top - BECKON.get_height() + bob).round()
	if _cross.visible:
		_cross.position = Vector2(-CROSS.get_width() / 2, top - CROSS.get_height() + bob).round()


## Talking to you: standing where they are, turned to you, breathing - and
## their plans waiting until they have finished, wherever they were going.
## Chatting, it is the one they chat with they turn to.
func _listen(delta: float) -> void:
	_at_bench(false)
	position = Grid.cell_to_world(_cell)
	var to: Node2D = _partner if _speech.aside and is_instance_valid(_partner) else listener
	if to and to.position.distance_to(position) > 1.0:
		_face(Player.heading_of(to.position - position))
	_breath_time += delta
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)


## Standing still: breathe, and after a while decide where to go next - or,
## at their bench, work.
func _stand(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	if bench >= 0 and _path.is_empty():
		_toil(delta)
		return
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
		_next()


## A frame of work at the bench: their loop, out and back.
func _toil(delta: float) -> void:
	if not _working:
		_face(bench)
		_at_bench(true)
	_work_time += delta * WORK_FPS
	var beat := int(_work_time) % ((_sprite.hframes - 2) * 2)
	_sprite.frame = 1 + beat if beat < _sprite.hframes - 1 else (_sprite.hframes - 1) * 2 - 1 - beat
	_sprite.position.y = 0.0


## Puts on their sheet of work (one row, facing the bench), or back to their
## walk.
func _at_bench(on: bool) -> void:
	if on == _working:
		return
	_working = on
	_sprite.texture = Folk.work_of(who) if on else Folk.sheet_of(who)
	_sprite.hframes = Folk.WORK_FRAMES if on else FRAMES
	_sprite.vframes = 1 if on else Player.HEADINGS
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_sprite.frame = STANDING if on else _row * FRAMES + STANDING


## Lies down where they stand, asleep until they are freed: nothing to say,
## nowhere to go, no bench.
func lie_down() -> void:
	sleeping = true
	bench = -1
	_beckon.visible = false
	_sprite.texture = Folk.sleep_of(who)
	_sprite.hframes = Folk.SLEEP_FRAMES
	_sprite.vframes = 1
	_sprite.offset.y = -_sprite.texture.get_height() / 2.0
	_sprite.frame = 0
	_dream = Sprite2D.new()
	var sign := AtlasTexture.new()
	sign.atlas = Bubble.SIGNS
	sign.region = Rect2(Vector2(Bubble.GLYPHS.find(&"sleep") * Bubble.GLYPH.x, 0.0), Bubble.GLYPH)
	_dream.texture = sign
	_dream.scale = Vector2(0.5, 0.5)
	add_child(_dream)


func _breathe(delta: float) -> void:
	_work_time += delta
	var beats := Folk.SLEEP_FRAMES * 2 - 2
	var beat := int(_work_time * SLEEP_FPS) % beats
	_sprite.frame = beat if beat < Folk.SLEEP_FRAMES else beats - beat
	var t := fmod(_work_time, DREAM_FOR) / DREAM_FOR
	_dream.position = Vector2(8.0, _sprite.offset.y - 4.0 - DREAM_RISE * t)
	_dream.modulate.a = sin(t * PI)


## Leading him to an errand's find (`Village.lead`): a leg of the way at a
## time, `way` the cells of it, at `brisk` pace, and nothing of their routine
## meanwhile - `guiar` is a plan with no next step. `waiting` is the village's:
## whether they have stopped for him to catch up.
func lead(way: Array[Vector2i], brisk: float, fps: float) -> void:
	if _own_pace < 0.0:
		_own_pace = pace
		_own_fps = walk_fps
	pace = brisk
	walk_fps = fps
	_indoors(false)
	_carry(false)
	_show_tool(false)
	_partner = null
	_job = IDLE
	_does = "guiar"
	anchor = way[-1] if not way.is_empty() else _cell
	reach = 0
	_path = way.duplicate()


## Their own pace again, the errand over.
func unlead() -> void:
	waiting = false
	if _own_pace >= 0.0:
		pace = _own_pace
		walk_fps = _own_fps
		_own_pace = -1.0


## The cell they stand in, or are stepping into.
func cell() -> Vector2i:
	return _cell


## Whether they have walked the way they were given and stand at its end.
func idle() -> bool:
	return settled()


var waiting := false
var _own_pace := -1.0
var _own_fps := 0.0


## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. `working` is whether they have a trade to ply yet - until then a trip
## to work is a walk there and back, a round of two.
func follow(plan: Dictionary, working: bool) -> void:
	_spare = INF
	# The day's work done - less of it while the village is hungry: the working
	# part of the day is their own.
	if plan["does"] == "trabajar" and working and not trade.is_empty() and _done():
		plan = pastime.call()
		_spare = randf_range(SPARE.x, SPARE.y)
	_partner = plan.get("with")
	_chat_left = CHAT_LINES
	_script = plan.get("says", [])
	_scripted = not _script.is_empty()
	if _partner:
		chatted = _partner
		_spare = CHAT_FOR + _script.size() * CHAT_LINE_FOR
	_carry(false)
	_show_tool(false)
	_job = IDLE
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_tries = 0
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar" and not (working and not trade.is_empty()):
		_does = "ronda"
		_stops.assign([home, plan["at"]])
	match _does:
		"ronda":
			_head_to(_stops[0])
		"trabajar":
			_to_work()
		_:
			go(plan["at"], plan["reach"])
			_does = plan["does"]


## What to do next, standing where the last thing left them.
func _next() -> void:
	if _spare <= 0.0 and _does in ["pasear", "ronda"] and _done():
		_take_pastime()
		return
	match _does:
		"pasear":
			_pick()
		"ronda":
			_round()
		"trabajar":
			_work()
		"corro":
			look_at_cell(_looks_at)
		"charla":
			_chat()
		"dormir":
			_indoors(true)
		_:
			_rest = rest_max


## In for the night, or out again: home and out of sight, and out of the way -
## their body would otherwise stand on their own doorstep all night.
func _indoors(on: bool) -> void:
	visible = not on
	$Body/CollisionShape2D.set_deferred("disabled", on)


## Whether you bump into them, or walk through them: off while they come in
## through a door you are standing in (`Village.welcome`).
func solid(on: bool) -> void:
	$Body/CollisionShape2D.set_deferred("disabled", not on)


## Whether they are in bed, out of sight: nobody to talk to.
func asleep() -> bool:
	return not visible


## A round: at each stop a pause, looking about, then on to the next.
func _round() -> void:
	if not _paused:
		_paused = true
		_rest = randf_range(STOP_PAUSE.x, STOP_PAUSE.y)
		_face(posmod(_row + (2 if randf() < 0.5 else -2), Player.HEADINGS))
		return
	_paused = false
	_stop = (_stop + 1) % _stops.size()
	_head_to(_stops[_stop])


## A trip to work, one leg at a time.
func _work() -> void:
	match _job:
		GOING:
			if not _at_work():
				_to_work()
				return
			_tries = 0
			_face(Player.heading_of(Vector2(_facing_cell - _cell)))
			_job = WORKING
			_beats = BEATS
			_show_tool(true)
			_rest = BEAT
		WORKING:
			if _beats > 0 and not _at_work():
				# Gone from under them: off to the next, as if they had not set out.
				_job = IDLE
				_rest = BEAT
				return
			if _beats > 0:
				_beats -= 1
				_blow(_beats == 0)
				_rest = BEAT * slow
				return
			_show_tool(false)
			_carry(true)
			_job = HOMING
			_head_to(home)
		HOMING:
			_face(Player.NORTH)
			if visible and is_inside_tree():
				Handover.throw(get_parent(), Handover.ICONS[trade["carries"]], position,
					drop_at - Handover.HANDS)
			# One load, into the village's stores.
			if bring.is_valid():
				bring.call()
			_carry(false)
			_job = RESTING
			_rest = DOOR_PAUSE * slow
		_:
			if _done():
				_take_pastime()
				return
			_to_work()


## Whether their day's work is over (`done`): it never is for one who has no
## village to ask.
func _done() -> bool:
	return done.is_valid() and pastime.is_valid() and done.call()


## Something else to do with their own time, for a while.
func _take_pastime() -> void:
	follow(pastime.call() if pastime.is_valid() else Routine.plan(home, reach), true)
	_spare = randf_range(SPARE.x, SPARE.y)


## A chat: once the two of them are both standing where they meant to meet,
## turns at saying something, never both at once, and then each their own way.
func _chat() -> void:
	_rest = 0.5
	if not is_instance_valid(_partner) or _partner._partner != self or _spare <= 0.0:
		_partner = null
		_take_pastime()
		return
	if not (settled() and _partner.settled()):
		return
	_face(Player.heading_of(_partner.position - position))
	if _speech.busy() or _partner.voice().busy() \
			or may_speak.is_valid() and not may_speak.call(self):
		return
	if _chat_left <= 0 or _scripted and _script.is_empty():
		# Said their piece: off, and the other one finds the chat over.
		_partner = null
		_take_pastime()
		return
	if _scripted:
		# A written chat: their own line when it is their turn, over when the
		# lines are.
		if _script[0][0] == who:
			remark(_script.pop_front()[1])
			_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)
		return
	_chat_left -= 1
	remark(Village.chatter(who, slow > 1.0))
	_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)


## Out to work: to a spot beside something of their trade near the routine's
## place, or to the place itself if there is nothing there.
func _to_work() -> void:
	var place: Vector2i = _stops[0] if not _stops.is_empty() else anchor
	var spot: Array = find_work.call(place) if find_work.is_valid() else []
	if (spot.is_empty() and _aims()) or _tries >= TRIES:
		# Nothing of their trade left near, or none they can get to: no blows
		# at thin air, a stroll round the place instead.
		go(place, STROLL)
		return
	_tries += 1
	if spot.is_empty():
		spot = [place, place + Vector2i(randi_range(-1, 1), 1)]
	_work_from = spot[0]
	_facing_cell = spot[1]
	_job = GOING
	_head_to(spot[0])


## Whether their work is at a thing - a rock, a tree, water - rather than
## anywhere, like the hunter's.
func _aims() -> bool:
	return trade.has("props") or trade.has("water")


## Whether they are where they set out to stand and what they came for is still
## there in front of them. A path can end short (`DETOUR`), and you may have
## picked the rock clean on their way.
func _at_work() -> bool:
	return not _aims() or not works_at.is_valid() \
		or (_cell == _work_from and works_at.call(_facing_cell))


## One blow at the work: they lean into it and something flies off it. The
## last of a hunter's is the spear going.
func _blow(last: bool) -> void:
	var at := Grid.cell_to_world(_facing_cell)
	reach_out(at)
	var chips: int = trade.get("chips", Puff.NONE)
	if chips != Puff.NONE and (last or chips != Puff.SPLASH):
		var puff := Puff.of(chips)
		puff.position = at + Vector2(0.0, Puff.BASE * 0.5 if chips == Puff.SPLASH else 0.0)
		get_parent().add_child(puff)
	if last and trade.get("spear", false):
		Handover.throw(get_parent(), Toolkit.KINDS[Toolkit.SPEAR]["icon"], position,
			position + Vector2.from_angle(_row * TAU / Player.HEADINGS) * 64.0)


## The rod out over the water while they fish, and put away after.
func _show_tool(on: bool) -> void:
	if not _tool:
		return
	_tool.visible = on
	_tool.heading = _row
	_tool.target = (Grid.cell_to_world(_facing_cell) - position).round()
	_tool.cast = 1.0
	_tool.position.y = -1.0 if _row in AWAY else 1.0


## Picks up what the work gave, or puts it down: home they walk hugging it, on a
## sheet of their own (`Folk.laden_of`) - a log in Urko's arms, not a picture of
## one floating at his chest, which is what it was and what it looked like. The
## feet are measured again as in `_ready`, because PixelLab cut the laden walk
## to its own box.
func _carry(on: bool) -> void:
	if not _sprite:
		return
	_sprite.texture = Folk.laden_of(who) if on and trade.has("carries") else Folk.sheet_of(who)
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0


func _head_to(cell: Vector2i) -> void:
	anchor = cell
	reach = 0
	_path = _find(_cell, cell)


## Sends them somewhere for the next part of the day, to wander `stray` cells
## round it once they get there. Walked, cell by cell, along a path found now; if
## there is none they stay where they are, which is better than walking into the
## river.
func go(to: Vector2i, stray: int) -> void:
	_indoors(false)
	_carry(false)
	_show_tool(false)
	_job = IDLE
	_does = "pasear" if stray > 0 else "quieto"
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
	_face(Player.heading_of(Vector2(step)))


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


## Leans towards a point and back: handing something over. Villagers have only
## their walk drawn, so the giving is the body going with the arm, a few whole
## pixels there and back, and the thing itself (`Handover`) says the rest.
func reach_out(toward: Vector2) -> void:
	var lean := ((toward - position).normalized() * LEAN).round()
	var tween := create_tween()
	tween.tween_property(_sprite, "position", lean, LEAN_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_sprite, "position", Vector2.ZERO, LEAN_TIME).set_trans(Tween.TRANS_SINE)


## Their balloon, for a spotlight to leave lit with them under it.
func voice() -> Speech:
	return _speech


## Says these rows of pictures over their head, one after another: to you, so
## whatever they were saying to somebody else is cut off.
func say(lines: Array) -> void:
	_speech.aside = false
	_speech.say(lines)


## Says one line to whoever is beside them, not to him: no key is its, and he
## does not stop to hear it (`Speech.aside`).
func remark(line: Array) -> void:
	_speech.aside = true
	_speech.say([line])


## Whether they have said hello to him since he last came up to them; `Village`
## forgets it once he walks off.
var met := false

## How long the wave is up before what they have to say replaces it, and how
## high the little hop that goes with it is.
const GREETING := 0.9
const WAVE_HOP := 3.0


## Hello, the first time he comes up to them: a hand raised in the balloon and a
## little hop on the spot, which is how a conversation begins when nobody has
## words. Returns whether they waved, so the one talking to them can wait for
## it; after that, the next thing they say cuts the hand off.
func greet() -> bool:
	if met:
		return false
	met = true
	say([["¡Hola!", &"hello"]])
	var hop := create_tween()
	for i in 2:
		hop.tween_property(_sprite, "position:y", -WAVE_HOP, 0.1)
		hop.tween_property(_sprite, "position:y", 0.0, 0.1)
	return true


## Whether they are chatting with somebody, or on their way to.
func chatting() -> bool:
	return _partner != null


## Whether they are working at their trade right now, rather than strolling for
## want of anything of it near (`Village._process`).
func working() -> bool:
	return _does == "trabajar"


## Whether they are sitting in the ring round the fire at dusk (`corro`).
func round_the_fire() -> bool:
	return _does == "corro" and settled()


## Whether they are out on their own time (`pastime`), free for a chat.
func at_leisure() -> bool:
	return _partner == null and _job == IDLE and _does in ["pasear", "ronda"] and _done()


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
	# Turning to anything is leaving the bench: its sheet has the one way.
	_at_bench(false)
	_row = row
	_sprite.frame = _row * _sprite.hframes + STANDING
