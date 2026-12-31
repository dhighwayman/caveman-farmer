class_name Critter
extends Node2D

## A small animal that lives somewhere and runs off when you come near.
##
## Where they live is the world's to say, like everything else growing on it:
## `World.critter_at` answers which animal has its home on a cell, from a roll
## and the zone, without being asked first. The `Streamer` brings them into
## being with the live square and lets them go with it, the way it does the
## props, and keeps the one thing the world cannot know - that this one has
## already run off today - in its `fled`.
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
## It went for you and reached you: only a kind that `charges` does.
signal mauled

const NONE := -1
const RABBIT := 0
const SQUIRREL := 1
## The bear lives nowhere the world says: it is put at the end of its trail
## (`Bear`) while Dako's hunt is on, and is never hunted with a spear.
const BEAR := 2
## The homotherium lives nowhere the world says either: `main.gd` keeps its lair
## (`_prowler`), somewhere new every dawn, and it is never hunted at all.
const HOMOTHERIUM := 3

## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second while its feet are off the ground; `climbs` whether it heads for its
## tree. `sheet` is a PixelLab character at 32 pixels, `pixellab.py <export>
## rotations,<move> ...`: eight rows of it standing, one per heading in
## `Player`'s order, then eight rows of the move. `air` is the part of each pass
## of the move it is airborne for, which is the only part it travels in: the
## rabbit's is a `v3` hop drawn whole - it gathers itself, leaps and sits back up
## - so it goes nowhere while crouching or settling; the squirrel's is a gallop,
## off the ground throughout. `meat` is what one gives a hunter, and `shadow`
## the size of its shadow, for one bigger than a rabbit. One that `charges`
## does not run from you at all: it goes for you (`CHARGE`).
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 230.0, "climbs": false, "air": Vector2(0.25, 0.75),
		"lift": 9.0, "meat": 2, "sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true, "air": Vector2(0.0, 1.0),
		"lift": 4.0, "meat": 1, "sheet": preload("res://assets/critter_squirrel.png")},
	BEAR: {"name": "oso", "zones": [], "share": 0, "speed": 70.0, "climbs": false,
		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(22.0, 7.0),
		"charges": true, "sheet": preload("res://assets/critter_bear.png"),
		"mauls": "¡Ay! Menudo zarpazo. Mejor no acercarme a su guarida mientras él esté dentro."},
	HOMOTHERIUM: {"name": "homoterio", "zones": [], "share": 0, "speed": PROWL, "climbs": false,
		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(24.0, 7.0),
		"stalks": true, "moves": 2, "sheet": preload("res://assets/critter_homotherium.png"),
		"mauls": "¡Ay! Ese colmillo... Si lo veo otra vez, a correr {run}, o agachado {sneak} para que no me vea."},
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
## A bear's charge: within `CHARGE` pixels it turns on you and stands a beat
## (`WIND_UP`), which is the warning, then runs at where you were at
## `RUSH` pixels a second, for at most `RUSH_FOR` seconds. The line is fixed
## when it sets off, so stepping aside is how you get out of it; within
## `HIT` of you it has you (`mauled`). Either way it then lumbers off.
const CHARGE := 120.0
const WIND_UP := 0.6
const RUSH := 190.0
const RUSH_FOR := 1.2
const HIT := 22.0
## Creeping (`Player.sneaking`), you are seen this much closer: everything here
## that runs from you or goes for you looks with its eyes, and a crouched man
## among the grass is not much to look at.
const SNEAK_SIGHT := 0.3
## The homotherium (`stalks`): it pads about its lair at `PROWL`, within `ROAM`
## cells of it, resting `LOUNGE` between walks; within `SIGHT` of you it gives
## chase at `CHASE` - faster than your walk, slower than your run
## (`Player.GAITS`) - turning after you as you go, and past `LOSES` it has lost
## you and goes back. Once it has had you it leaves you be for `SATED`.
const PROWL := 42.0
const ROAM := 5
const LOUNGE := Vector2(2.0, 6.0)
const SIGHT := 210.0
const CHASE := 165.0
const LOSES := 380.0
const SATED := 30.0
const WALK_FPS := 9.0
const LAIR_FAR := 45.0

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
## Where a charge is in it: below zero for none, else the seconds since it
## turned on you (the wind-up, then the rush).
var _charge := -1.0
## The homotherium's: where it is walking to (`Vector2.INF` for resting there),
## how long it rests yet, whether it is after you, how long it lets you be, and
## how far through its stride.
var _goal := Vector2.INF
var _lounge := 0.0
var _chasing := false
var _sated := 0.0
var _pad := 0.0
## How far the beasts that go for you see you, times their own reach: set by
## `main.gd` when you wear the fang (`Market.FANG`).
static var charm := 1.0

## How many clear rows there are under each row's feet, per sheet: PixelLab
## leaves a margin under some drawings (the bear's is up to nine pixels), and a
## sprite pinned by the bottom of its cell stands that far over its shadow.
static var _feet := {}


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = KINDS[kind]["sheet"]
	_sprite.hframes = FRAMES
	_sprite.vframes = Player.HEADINGS * (1 + KINDS[kind].get("moves", 1))
	add_child(_sprite)
	_heading = World.roll(home, 4001) % Player.HEADINGS
	_fidget = randf_range(FIDGET.x, FIDGET.y)
	_show()


func _process(delta: float) -> void:
	if KINDS[kind].get("stalks", false):
		_stalk(delta)
		return
	if _charge >= 0.0:
		_charging(delta)
		return
	if _running:
		_run(delta)
		return
	var near: bool = watch and watch.position.distance_to(position) \
		< _sees(CHARGE if KINDS[kind].get("charges", false) else SCARE)
	if near and KINDS[kind].get("charges", false):
		_charge = 0.0
		_head((watch.position - position).normalized())
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		return
	if near:
		_bolt()
		return
	# Sitting: now and then it turns to look somewhere else.
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(FIDGET.x, FIDGET.y)
		_heading = posmod(_heading + (1 if randf() < 0.5 else -1), Player.HEADINGS)
		_show()


## Turned on you: the beat standing there, then the rush along the line it
## set off on, until it has you, runs out of rush or hits water.
func _charging(delta: float) -> void:
	_charge += delta
	if _charge < WIND_UP:
		return
	var rush := _charge - WIND_UP
	_sprite.frame_coords = Vector2i(int(rush * RUN_FPS) % FRAMES, Player.HEADINGS + _heading)
	_stand()
	var next: Vector2 = position + _away * RUSH * delta
	if watch and next.distance_to(watch.position) < HIT:
		_charge = -1.0
		mauled.emit()
		_bolt()
		return
	if rush >= RUSH_FOR or not World.walkable(Grid.world_to_cell(next)):
		_charge = -1.0
		_bolt()
		return
	position = next


## How far it sees you from: `reach`, or much less while you creep.
func _sees(reach: float) -> float:
	var fierce: bool = KINDS[kind].get("charges", false) or KINDS[kind].get("stalks", false)
	return reach * (SNEAK_SIGHT if watch is Player and watch.sneaking() else 1.0) \
		* (charm if fierce else 1.0)


## The homotherium's day: padding about its lair and resting, until it sees
## you; then after you, until it has you, or you have got away.
func _stalk(delta: float) -> void:
	_sated -= delta
	var to_you: Vector2 = watch.position - position if watch else Vector2.INF
	if _chasing:
		if to_you.length() > LOSES:
			_chasing = false
			_goal = Grid.cell_to_world(home)
		else:
			_head(to_you.normalized())
			if to_you.length() < HIT:
				_chasing = false
				_sated = SATED
				_goal = Grid.cell_to_world(home)
				mauled.emit()
				return
			_pace(CHASE, 2, RUN_FPS, delta)
			return
	if _sated <= 0.0 and to_you.length() < _sees(SIGHT):
		_chasing = true
		_goal = Vector2.INF
		return
	if _goal == Vector2.INF:
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		_lounge -= delta
		if _lounge <= 0.0:
			var cell := home + Vector2i(randi_range(-ROAM, ROAM), randi_range(-ROAM, ROAM))
			if World.walkable(cell):
				_goal = Grid.cell_to_world(cell)
		return
	var way := _goal - position
	if way.length() < 4.0:
		_goal = Vector2.INF
		_lounge = randf_range(LOUNGE.x, LOUNGE.y)
		return
	_head(way.normalized())
	_pace(PROWL, 1, WALK_FPS, delta)


## A step of `speed` along its heading, its legs in block `block` of the sheet:
## nowhere it cannot stand, where a walk gives up and a chase waits at the edge.
func _pace(speed: float, block: int, fps: float, delta: float) -> void:
	_pad += delta * fps
	_sprite.frame_coords = Vector2i(int(_pad) % FRAMES, Player.HEADINGS * block + _heading)
	_stand()
	var next := position + _away * speed * delta
	if World.walkable(Grid.world_to_cell(next)):
		position = next
	elif not _chasing:
		_goal = Vector2.INF


## Where the homotherium has its lair on `day`: somewhere new every dawn,
## anywhere you can walk at least `LAIR_FAR` cells from the hearth, worked out
## from the day alone - asking again, after a load, finds it in the same place.
static func lair(day: int) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([day, &"homoterio"])
	for i in Errand.TRIES:
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() >= LAIR_FAR and World.walkable(cell) \
				and World.prop_at(cell) == Harvestable.GONE and not World.on_road(cell):
			return cell
	return Errand.NOWHERE


## Whether it is after you: what the game plays its warning on.
func chasing() -> bool:
	return _chasing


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
				or (watch and watch.position.distance_to(position) < _sees(SCARE) * 0.5):
			_hop()
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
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


## Whether it is off already, running or climbing: a harder thing to hit.
func running() -> bool:
	return _running


## Struck by a spear thrown from `from`: a flash, a toss up and over away from
## the blow, a thud onto its side in a puff of dust, and there it lies until you
## come and pick it up (`taken`) - or, left long enough (`ROTS`), it sinks out
## of sight on its own. Its cell stays empty for as long as a frightened one's
## would (`fled`), so the next is not there the moment you look back.
##
## It used to tip over a quarter turn where it sat and fade, which read as the
## animal deciding to lie down: what says *struck* is the flash and being
## knocked off its feet, and what says *dead* is the stillness after. It used to
## sink away by itself a moment later, too, with the meat already in the bag;
## walking over to it is what makes it something you caught.
func hunted(from := Vector2.INF) -> void:
	set_process(false)
	_running = false
	fled.emit()
	var away := Vector2.RIGHT if from == Vector2.INF else (position - from).normalized()
	var side := 1.0 if away.x >= 0.0 else -1.0
	_sprite.frame_coords = Vector2i(0, _heading)
	_stand()
	_sprite.position = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	var fall := create_tween()
	fall.tween_property(_sprite, "modulate", Color.WHITE, STRUCK).from(Color(4.0, 4.0, 4.0))
	fall.parallel().tween_property(self, "position", (position + away * KNOCK).round(),
		TUMBLE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_method(_tumble.bind(side), 0.0, 1.0, TUMBLE)
	fall.tween_callback(_thud)
	fall.tween_callback(func() -> void: dead = true)
	fall.tween_interval(ROTS)
	fall.tween_callback(taken)


## Picked up, or left too long: it sinks out of sight and is gone.
func taken() -> void:
	if _going:
		return
	_going = true
	dead = false
	var sink := create_tween()
	sink.tween_property(_sprite, "modulate:a", 0.0, SINK)
	sink.parallel().tween_property(_sprite, "position:y", 3.0, SINK)
	await sink.finished
	queue_free()


## Down and lying there, waiting to be picked up.
var dead := false
var _going := false

## How it goes down: how long the flash takes to fade, how far it is knocked and
## how high it is tossed, how long that takes, how long it lies before it goes
## by itself (a few minutes: long enough to walk to, short enough that the
## world is not strewn with them) and how long it takes to sink away; and the
## dust it raises landing.
const STRUCK := 0.25
const KNOCK := 10.0
const TOSS := 8.0
const TUMBLE := 0.32
const ROTS := 180.0
const SINK := 0.6
const DUST := 0.45
const DUST_TINT := Color(0.72, 0.62, 0.45)

## How far the dust has spread, 0 to 1, or below 0 for none.
var _dust := -1.0


## Partway through being knocked over: up and back down on an arc, turning onto
## its side round its feet, which is where the sprite is pinned.
func _tumble(part: float, side: float) -> void:
	_sprite.position.y = -roundf(sin(part * PI) * TOSS)
	_sprite.rotation = side * PI * 0.5 * part
	queue_redraw()


## On the ground: a squash and a puff of dust.
func _thud() -> void:
	_sprite.position.y = 0.0
	create_tween().tween_property(_sprite, "scale", Vector2.ONE, LAND * 2.0).from(SQUASH)
	var dust := create_tween()
	dust.tween_method(func(part: float) -> void:
		_dust = part
		queue_redraw(), 0.0, 1.0, DUST)
	dust.tween_callback(func() -> void:
		_dust = -1.0
		queue_redraw())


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
		_stand()
		return
	var bound := _bound()
	var air: Vector2 = KINDS[kind]["air"]
	# Feet down: the moment the airborne part ends, or a gallop wraps round.
	if (_stride < air.y and bound >= air.y) or bound < _stride:
		_land()
	_stride = bound
	_sprite.frame_coords = Vector2i(mini(int(bound * FRAMES), FRAMES - 1),
		Player.HEADINGS + _heading)
	_stand()
	var flight := _flight(bound)
	_sprite.position.y = -roundf(sin(maxf(flight, 0.0) * PI) * KINDS[kind]["lift"])
	queue_redraw()


## Pins the sprite by its feet: the bottom of its cell, less the clear rows
## under this row's drawing.
func _stand() -> void:
	pin(_sprite, kind)


## The same for any sprite showing a kind's sheet - the bear in a trap too.
static func pin(sprite: Sprite2D, of: int) -> void:
	var rows := sprite.vframes
	var height := sprite.texture.get_height() / rows
	if not _feet.has(of):
		var sheet := sprite.texture.get_image()
		var gaps := []
		for row in rows:
			var used := sheet.get_region(Rect2i(0, row * height, sheet.get_width(), height)) \
				.get_used_rect()
			gaps.append(height - used.end.y if used.has_area() else 0)
		_feet[of] = gaps
	sprite.offset.y = -height * 0.5 + _feet[of][sprite.frame_coords.y]


## Its shadow, which stays on the ground when it leaves it, and shrinks.
func _draw() -> void:
	var high: float = -_sprite.position.y / KINDS[kind]["lift"] if _sprite else 0.0
	var size: Vector2 = KINDS[kind].get("shadow", SHADOW) * (1.0 - 0.3 * high)
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x, Color(SHADOW_TINT, SHADOW_TINT.a * (1.0 - 0.4 * high)))
	draw_set_transform(Vector2.ZERO)
	if _dust < 0.0:
		return
	# Six specks kicked out sideways and fading, whole pixels.
	for i in 6:
		var way := Vector2.from_angle(PI + i * PI / 5.0) * Vector2(1.0, 0.5)
		var at := (way * (4.0 + 10.0 * _dust)).round()
		draw_rect(Rect2(at, Vector2(2.0, 2.0)), Color(DUST_TINT, 1.0 - _dust))
