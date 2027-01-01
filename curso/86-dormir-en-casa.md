# 86. Dormir en casa

De noche, los vecinos se van a dormir a su casa (la rutina `dormir`) y
desaparecen de la calle. Pero si entrabas en su casa, estaban en su banco
trabajando. Ahora, si entras de noche, el que vive allí está tumbado
durmiendo junto a su fuego encendido, con un pictograma de sueño que sube
de él. No se le puede hablar: la tecla de acción lo deja estar.

## El arte

Cada vecino tiene una animación v3 de PixelLab, de una dirección (este) y
ocho fotogramas, en la que se tumba de lado y se duerme. Al principio de la
animación aún está de pie, así que nos quedamos con los tres últimos (ya
tumbado), con la nueva opción `--pick` de `pixellab.py`, que elige
fotogramas por número y en orden:

```bash
python3 tools/pixellab.py art_src/pixellab/urko48_work sleep_flat villager_20_sleep.png east --pick 6,7,8
```

Esos tres se reproducen de ida y vuelta, despacio, como una respiración.
Urko, Ameka y Ruma se agachaban sin llegar a tumbarse con la primera
descripción, así que su animación es `sleep_flat` ("lies completely flat on
the floor on his side"). Los demás usan `sleep`.

## Fuego y cama en cada cuarto

La cabaña de pesca y el ahumadero ya tenían un fuego pintado que se encendía
de noche. Los otros talleres (la carpintería, la cantería, el granero y el
taller de Ruma) no tenían ninguno. Ahora tienen un `fire` con `ring`: un
anillo de piedras de la hoja de la hoguera (`Campfire.SHEET`), con su fila
apagada de día y la que arde de noche, y bloqueado como el de fuera
(`Campfire.FOOTPRINT`). Como tiene `fire`, `burns_at_night` ya lo enciende al
caer la noche.

Cada cuarto tiene además una `bed`: junto al fuego, apartada de la puerta y
del camino al banco. En la cantina es el jergón de paja de la cabaña.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one), beside what they work at, and `works` the way they face it.
## The rooms with no fire painted in them have one all the same, a campfire's
## ring of stones set on the floor (`fire` with `ring`), and every room a `bed`,
## where whoever lives there sleeps at night, by the fire.
## The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), the herbs and the flax on
## the floor below them, baskets, a big pot and a quern. The fishing hut: the baskets of fish (the store), the drying racks, the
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
		"store": Rect2(16, 88, 40, 78), "master": Vector2(160, 128), "works": Player.EAST,
		"hearth": Vector2.INF, "fire": Vector2(84, 188), "ring": true, "bed": Vector2(168, 196),
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)},
			&"yew": {"art": preload("res://assets/interior/carpentry_yew.png"),
			"at": Vector2(140, 128)}}},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28), Rect2(54, 188, 32, 28)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "works": Player.NORTH,
		"hearth": Vector2.INF, "fire": Vector2(176, 192), "ring": true, "bed": Vector2(84, 166),
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)},
			&"resin": {"art": preload("res://assets/interior/stoneyard_resin.png"),
			"at": Vector2(48, 176)}}},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30), Rect2(26, 188, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 128), "works": Player.WEST,
		"hearth": Vector2.INF, "fire": Vector2(156, 188), "ring": true, "bed": Vector2(184, 136),
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)},
			&"flax": {"art": preload("res://assets/interior/granary_flax.png"),
			"at": Vector2(20, 176)}}},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(160, 192), "works": Player.EAST,
		"hearth": Vector2.INF, "bed": Vector2(188, 128),
		"heap": preload("res://assets/interior/fishery_store.png"), "heap_at": Vector2(8, 92),
		"fire": Vector2(128, 166)},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(192, 128), "works": Player.EAST,
		"hearth": Vector2.INF, "bed": Vector2(112, 150),
		"heap": preload("res://assets/interior/smokehouse_store.png"), "heap_at": Vector2(56, 32),
		"fire": Vector2(181, 163)},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(192, 128), "works": Player.WEST,
		"hearth": Vector2(128, 145), "bed": Vector2(60, 76),
		"heap": preload("res://assets/interior/cantina_store.png"), "heap_at": Vector2(128, 28)},
	House.INVENTOR: {"picture": preload("res://assets/interior/inventor.png"),
		"blocks": [Rect2(88, 52, 64, 22), Rect2(20, 60, 52, 38), Rect2(198, 56, 42, 22),
			Rect2(218, 84, 20, 12), Rect2(22, 124, 24, 46), Rect2(218, 118, 22, 40)],
		"store": Rect2(), "master": Vector2(128, 96), "works": Player.NORTH,
		"hearth": Vector2.INF, "fire": Vector2(176, 176), "ring": true, "bed": Vector2(88, 180)},
}


## Whether its hearth is burning.
var lit := false:
	set(value):
		lit = value
		if _flames:
			_flames.visible = lit or ROOMS[kind].get("ring", false)
			if not lit and ROOMS[kind].get("ring", false):
				_flames.frame = Campfire.OUT * Campfire.FRAMES
		set_process(lit)
		queue_redraw()


func _ready() -> void:
	var body := StaticBody2D.new()
	for block: Rect2 in WALLS + ROOMS[kind]["blocks"]:
		body.add_child(Grid.box(block))
	if ROOMS[kind].get("ring", false):
		var ring := Campfire.FOOTPRINT
		body.add_child(Grid.box(Rect2(_flame_at() + ring.position, ring.size)))
	add_child(body)
	if ROOMS[kind].get("ring", false):
		# No fire painted in this room: a campfire's own ring of stones, cold
		# by day, its burning row at night.
		_flames = Sprite2D.new()
		_flames.texture = Campfire.SHEET
		_flames.hframes = Campfire.FRAMES
		_flames.vframes = Campfire.ROWS
		_flames.offset.y = Campfire.SHEET.get_height() / float(Campfire.ROWS) * 0.5 - Campfire.BASE
		_flames.position = _flame_at()
		add_child(_flames)
	elif _flame_at() != Vector2.INF:
		_flames = Sprite2D.new()
		_flames.texture = FLAMES
		_flames.hframes = FLAME_FRAMES
		_flames.offset.y = -FLAMES.get_height() * 0.5
		_flames.position = _flame_at()
		add_child(_flames)
	if has_hearth():
		_asking = Speech.new()
		_asking.position = ROOMS[kind]["hearth"]
		_asking.above = Campfire.ASK_ABOVE
		add_child(_asking)
	lit = lit


func _process(delta: float) -> void:
	_time += delta
	if ROOMS[kind].get("ring", false):
		_flames.frame = Campfire.BURNING * Campfire.FRAMES + int(_time * Campfire.FPS) % Campfire.FRAMES
	else:
		_flames.frame = int(_time * FLAME_FPS) % FLAME_FRAMES


func master_spot() -> Vector2:
	...


## Where whoever works here sleeps, in the world: by their fire, or on the
## cantina's straw bed.
func bed_spot() -> Vector2:
	return position + ROOMS[kind]["bed"]
```
<!-- /código -->

<!-- código: scripts/folk.gd -->
**`scripts/folk.gd`** (cambios)

```gdscript
static func work_of(who: int) -> Texture2D:
	...


## Their sleep: one row of `SLEEP_FRAMES`, the last of a PixelLab "lies down
## and sleeps" clip, played there and back as breathing (`Villager.lie_down`).
const SLEEP_FRAMES := 3


static func sleep_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_sleep.png" % who)
```
<!-- /código -->

## Tumbarse

`Villager.lie_down` cambia la hoja por la de dormir y pone encima el
pictograma `sleep` de `Bubble.SIGNS` a media escala. Mientras `sleeping`,
su `_process` solo respira (`_breathe`): ni anda ni trabaja en el banco.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
var _working := false
## Asleep in their room at night (`lie_down`): the last frames of their
## PixelLab sleep (`Folk.sleep_of`) breathing there and back at `SLEEP_FPS`,
## and the `sleep` pictogram rising off them every `DREAM_FOR` seconds.
var sleeping := false
const SLEEP_FPS := 1.6
const DREAM_FOR := 2.4
const DREAM_RISE := 14.0
var _dream: Sprite2D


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


func _at_bench(on: bool) -> void:
	...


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
```
<!-- /código -->

`Village.welcome` recibe la cama: si la hay, lo pone allí tumbado y no hace
nada más.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
## Somebody at home: stood at `at`, in a room, with nowhere to wander - one
## cell, and nobody else's to share, at work facing `facing`. One you left
## out in the street (`door` given) follows you in: `FOLLOWS_IN` seconds later
## they come through the door and walk to their place, instead of being there
## already as you step in, which had them in two places at once.
func welcome(who: int, at: Vector2, facing: int, door := Vector2.INF,
		bed := Vector2.INF) -> void:
	# At night they are in already, asleep where they sleep.
	if bed != Vector2.INF:
		host = _spawn(who, bed, func(_cell: Vector2i) -> bool: return true, false)
		host.lie_down()
		return
	var visit := _visit
	var outside := door != Vector2.INF
	if outside:
		await get_tree().create_timer(FOLLOWS_IN).timeout
		if visit != _visit:
			return
	host = _spawn(who, door if outside else at, func(_cell: Vector2i) -> bool: return true, false)
	host.home = Grid.world_to_cell(at)
	host.anchor = host.home
	host.reach = 0
	# At their bench, working, until you speak to them.
	host.bench = facing
	if not outside:
		return
	# At a guide's pace: you are waiting, and it is their own floor.
	host.pace = LEAD_PACE
	host.walk_fps = LEAD_FPS
	host.go(host.home, 0)
	# They come in through the door he has just come through and is still
	# standing in: solid, their disc lands on his and shoves him across the
	# room. So they walk through him, and are only solid again at their place
	# with him out of the way.
	var walking := host
	walking.solid(false)
	while is_instance_valid(walking) and walking == host and (not walking.settled()
			or walking.global_position.distance_to(player.global_position) < CLEAR_OF):
		await get_tree().process_frame
	if is_instance_valid(walking) and walking == host:
		walking.solid(true)
```
<!-- /código -->

En `main.gd`, `_go_in` decide que duerme cuando es de noche y no está
despierto por la calle (o no está cerca). Entonces tampoco hay visita guiada
por el cuarto. Y ni se ilumina ni se le habla.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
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
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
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
		fire.ask(not _building and near, RELIGHT)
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
```
<!-- /código -->
