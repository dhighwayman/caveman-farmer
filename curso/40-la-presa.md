# 40. La presa

Desde la lección 26, cuando la lanza acierta a un conejo o a una ardilla, la
carne entra en la bolsa en el acto, y el animal se hunde en el suelo un momento
después. Es cómodo, pero no parece una caza: no has ido a por nada. En esta
lección el animal **se queda donde cae**, y hay que acercarse y pulsar la tecla
de acción (**Recoger carne**) para llevarse su carne.

## El animal, en el suelo

En `critter.gd`, `hunted` ya no acaba hundiéndolo: tras el golpe y el polvo,
marca `dead` y espera. `taken` es lo que antes era el final, hundirse y
desaparecer, y lo llaman dos cosas: recogerlo, o haberlo dejado ahí demasiado
tiempo (`ROTS`, tres minutos), para que el mundo no se llene de animales
muertos que nadie recoge.

<!-- código: scripts/critter.gd -->
**`scripts/critter.gd`**

```gdscript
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

const NONE := -1
const RABBIT := 0
const SQUIRREL := 1
## The bear lives nowhere the world says: it is put at the end of its trail
## (`Bear`) while Dako's hunt is on, and is never hunted with a spear.
const BEAR := 2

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
		"sheet": preload("res://assets/critter_bear.png")},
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
```
<!-- /código -->

## Recogerlo

En `main.gd`, un acierto ya no llama a `_on_gathered`: mete el animal en
`_carcasses`. `_carcass_at_hand` busca el más cercano que esté en el suelo y al
alcance (el mismo `Errand.REACH` que los hallazgos de los encargos), y
`_intent` lo ofrece antes que lanzar la lanza otra vez. `_pick_meat` es como
recoger un hueso del mamut: se agacha (`Player.PICK`), el animal desaparece y
la carne le salta a las manos (`Handover`).

La comprobación de que la bolsa de carne no esté llena (`_full`) pasa de lanzar
a recoger: es al recoger cuando metes algo en la bolsa. Con la bolsa llena, el
animal sigue en el suelo esperando a que hagas sitio.

`_carcasses` no se guarda: los animales se van solos en unos minutos, y una
partida cargada empieza sin ninguno, igual que sin conejos asustados.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _bones := {}  # Vector2i -> Sprite2D
## The animals you have speared and not yet picked up, lying where they fell.
## Not saved: they go of themselves before long anyway (`Critter.ROTS`).
var _carcasses: Array[Critter] = []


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
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead) \
			and (_bag.placing != Work.TRAP or _at_den(ahead)):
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
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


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
		_hud.deny_catch(&"meat")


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
	_on_gathered(&"meat", Critter.KINDS[body.kind]["meat"])
```
<!-- /código -->

## Pruébalo

Pulsa **F5**, coge la lanza y acierta a un conejo. Se queda tumbado donde cae.
Acércate: el botón de acción dice **Recoger carne**. Púlsalo, y la carne sube a
tu bolsa.
