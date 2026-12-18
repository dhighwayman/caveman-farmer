# 16. La puerta y la habitación

Hasta ahora la casa terminada era un tejado que se desvanecía al pasar por debajo:
se veía un suelo de cinco casillas por tres, bastante para estar de pie y poco
para vivir. Al terminar esta lección la puerta de la casa lleva a una habitación
de verdad, siete casillas por seis, con un hogar de piedras en el centro que se
enciende con dos troncos y arde hasta que duermes. Dormir dentro, junto a ese
hogar, es una noche entera bajo techo.

## La habitación está en otra parte

La idea de toda la lección cabe en una frase: **la habitación no está en el
mapa**. Está muy lejos del mundo, en `(-4096, -4096)`, y entrar es mover al
cavernícola allí mientras la pantalla parpadea. El mundo no se entera de nada:
no hay que abrir un hueco en el terreno, ni ocultar árboles, ni pensar qué pasa
si la cámara asoma por encima del tejado. A cambio, mientras él está dentro,
`main.gd` deja de preguntarle al mundo dónde está, porque la respuesta no tiene
sentido.

¿Por qué no simplemente agrandar la casa? Porque la casa se dibuja como el resto
del mundo, desde arriba y en ángulo, y su planta mide lo que mide. Que la
habitación sea unas tres veces más grande que la casa vista desde fuera es una
mentira que cuentan todos los juegos, y es la que hace que merezca la pena
entrar.

## La puerta de la casa

En `scripts/house.gd` la casa gana su puerta: `DOOR` es el hueco entre los dos
trozos de la pared delantera, tan ancho como la puerta dibujada, y `OUTSIDE` el
punto donde aparece él al salir, delante de la puerta y mirando hacia fuera. La
fila de `KINDS` recibe una columna nueva, `door`, para que cada edificio pueda
tener la suya (o ninguna, con un rectángulo vacío). `at_door` contesta si los
pies están en el umbral de una casa **terminada**: una obra a medias no tiene
dentro.

Recuerda la convención de los bloques de cambios: lo que ya existe se sustituye
entero, lo nuevo va junto a lo que tiene al lado en el bloque.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
const WALLED_IN := [
	...

## The doorway, between those two front walls: once the house is finished,
## stepping into it takes you indoors (`Interior`). As wide as the door drawn in
## it, which was made big enough for him - it used to be a hatch he could not
## have got his head through.
const DOOR := Rect2(-17.0, 66.0, 34.0, 15.0)
## Where he comes out: in front of the door, facing away from it.
const OUTSIDE := Vector2(0.0, 98.0)


## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere. `OUTSIDE` is where he comes out.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY},
}


func _solidify() -> void:
	...


## Whether his feet are in the doorway of a finished house, which is going in.
func at_door(at: Vector2) -> bool:
	return finished() and row()["door"].has_point(at - position)
```
<!-- /código -->

## La habitación

Crea `scripts/interior.gd` y pega el bloque. Es un `Node2D` que se dibuja a sí
mismo; no hace falta escena, porque `main.gd` lo crea por código. La cabecera
del fichero describe ya todas las habitaciones del juego terminado (la
carpintería, la cantería y las demás); de momento la tabla `ROOMS` tiene una
sola fila, la de tu choza.

Cada habitación es **un único dibujo** de PixelLab, `assets/interior/hut.png`:
paredes, suelo y muebles pintados juntos. Por eso la fila necesita `blocks`: un
dibujo no sabe qué se puede atravesar. Son los pies de los muebles, sólo los
pies, para que puedas quedarte un poco detrás de una vasija y que se vea bien.
La cama de paja no está, porque sirve para tumbarse. `WALLS` son las paredes
alrededor del suelo de siete por seis, con el hueco de la puerta en la de abajo,
y son iguales en todas las habitaciones; también `DOOR` (por donde se sale) y
`ARRIVE` (donde apareces al entrar).

`build_all` crea una habitación por fila de `ROOMS`, cada una en `AT` más
`SPACING` por su tipo, de modo que dos habitaciones tampoco se ven nunca a la
vez. En `_ready` cada una se pone sus paredes con `Grid.box`, igual que el agua.

El hogar es un círculo de piedras ya pintado en el dibujo. Encenderlo añade las
llamas encima (`assets/hearth.png`, un objeto de PixelLab con su parpadeo de
ocho fotogramas) y un resplandor dibujado en `_draw`, como el de la hoguera.
Las llamas no son las de la hoguera de fuera porque su dibujo trae su propio
anillo de piedras, y quedaría un anillo encima de otro. `lit` es una propiedad
con *setter*: al cambiarla se encienden o apagan las llamas, el `_process` y el
dibujo, y nadie más tiene que acordarse de nada.

Un hogar frío pide su leña como un edificio pide sus materiales: `ask` pone un
`Speech` encima con lo que cuesta encenderlo, y sólo lo cambia si ha cambiado lo
que pide. `near_hearth` (para pedir) y `at_hearth` (para alcanzarlo) usan dos
distancias distintas, `HEARTH_ASKS` y `HEARTH_REACH`: te lo pide antes de que
llegues.

El bocadillo del hogar se coloca a la misma altura que el de una hoguera, por
encima de las piedras, donde irían las llamas: la habitación lee
`Campfire.ASK_ABOVE` (de la lección anterior) en vez de tener su propio número,
así que los dos fuegos piden a la misma altura.

`_draw` pinta primero un rectángulo oscuro enorme alrededor. La pantalla es más
grande que la habitación, y así lo que se ve más allá de las paredes es negro y
no el vacío gris del motor.

<!-- código: scripts/interior.gd -->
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
## `House.KINDS`: your hut and the five the teachers want. Each is one PixelLab
## `create_room`, used as it came: walls, floor and furniture painted together.
## Which is why the furniture needs `blocks` - a room picture has no idea what
## can be walked through. The teachers' rooms have two things the hut does not:
## a `store`, the heap what they deal in is kept in - logs, cut blocks, seed,
## fish, meat - which is where you put down what you carry, and a `master` spot,
## where whoever works there is standing when you come in. The hut has a
## `hearth`: the ring of stones in the middle of the floor, which takes a couple
## of logs to light (`main.gd`'s `_light_hearth`) and burns until you sleep.

## Where the rooms stand: well outside the world and its border, so the camera
## can never show the world and a room together, nor two rooms.
const AT := Vector2(-4096.0, -4096.0)
const SPACING := Vector2(0.0, -4096.0)

## The walls round a seven-by-six floor with a doorway in the middle of the
## bottom one, which every room is.
const WALLS := [
	Rect2(0, 0, 256, 48), Rect2(0, 0, 16, 256), Rect2(240, 0, 16, 256),
	Rect2(0, 240, 112, 16), Rect2(144, 240, 112, 16),
]

## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them. The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"hearth": Vector2(128, 145)},
}

const DOOR := Rect2(112, 242, 32, 14)
const ARRIVE := Vector2(128, 224)

## How close to the hearth his feet have to be for the action key to reach it,
## and for it to ask.
const HEARTH_REACH := 48.0
const HEARTH_ASKS := 90.0

## The flames that sit in the hearth's ring when it is lit: a PixelLab object
## with a flicker, `pixellab.py objects ... hearth.png "hearth_flames@burning"`,
## standing on its base. Not the campfire, whose sheet brings its own ring of
## stones to set down on top of the one painted in the room.
const FLAMES := preload("res://assets/hearth.png")
const FLAME_FRAMES := 8
const FLAME_FPS := 9.0
## The warm light on the floor round it, drawn like the campfire's.
const GLOW := Color(1.00, 0.60, 0.22, 0.12)
const GLOW_RINGS := 5
const GLOW_REACH := 44.0

## What lies round the room, where the world would be.
const OUTSIDE := Color(0.05, 0.04, 0.03)

## Which room this is: a `House` kind. Set before adding it to the tree.
var kind := House.HOME

## Whether its hearth is burning.
var lit := false:
	set(value):
		lit = value
		if _flames:
			_flames.visible = lit
		set_process(lit)
		queue_redraw()

var _flames: Sprite2D
var _time := 0.0
## The balloon over a cold hearth asking for its wood, and what it asked last.
var _asking: Speech
var _asked := {}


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
	if has_hearth():
		_flames = Sprite2D.new()
		_flames.texture = FLAMES
		_flames.hframes = FLAME_FRAMES
		_flames.offset.y = -FLAMES.get_height() * 0.5
		_flames.position = ROOMS[kind]["hearth"]
		add_child(_flames)
		_asking = Speech.new()
		_asking.position = ROOMS[kind]["hearth"]
		_asking.above = Campfire.ASK_ABOVE
		add_child(_asking)
	lit = lit


func _process(delta: float) -> void:
	_time += delta
	_flames.frame = int(_time * FLAME_FPS) % FLAME_FRAMES


## Where he appears, coming in.
func arrival() -> Vector2:
	return position + ARRIVE


## Whether his feet are in the doorway, on the way out.
func leaving(at: Vector2) -> bool:
	return DOOR.has_point(at - position)


func has_hearth() -> bool:
	return ROOMS[kind]["hearth"] != Vector2.INF


## Says over a cold hearth what lighting it takes, like a cold fire outside.
func ask(on: bool, wants: Dictionary) -> void:
	if not has_hearth():
		return
	var wanted := wants if on and not lit else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_asking.release()
	else:
		_asking.hold(Speech.signs(wanted) + [&"arrow", &"fire"])


## Whether he is near enough to the hearth for it to ask.
func near_hearth(at: Vector2) -> bool:
	return has_hearth() and (at - position).distance_to(ROOMS[kind]["hearth"]) < HEARTH_ASKS


## Whether he is close enough to the hearth to light it.
func at_hearth(at: Vector2) -> bool:
	return has_hearth() and (at - position).distance_to(ROOMS[kind]["hearth"]) < HEARTH_REACH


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
	if lit:
		var at: Vector2 = ROOMS[kind]["hearth"] + Vector2(0, -8)
		for ring in GLOW_RINGS:
			draw_circle(at, GLOW_REACH * (1.0 - float(ring) / GLOW_RINGS), GLOW)
```
<!-- /código -->

## Cuatro pensamientos nuevos

La casa terminada le da cuatro cosas en que pensar, cuatro filas más de `HINTS`
en `scripts/thought.gd`, cada una en su momento:

- `casa_hecha`, al poner la última etapa: ya está, y se puede entrar.
- `dentro`, la primera vez que cruza la puerta: aquí está a cubierto, y con el
  hogar encendido podrá descansar.
- `hogar`, la primera vez que se acerca al hogar frío: con un poco de madera se
  enciende.
- `dormir_casa`, la primera vez que se acerca a él ardiendo: durmiendo a su lado,
  bajo su techo, recupera todas las fuerzas.

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"]},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"]},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"]},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},
	&"casa_hecha": {"says": "Esto ya sí que es una casa. Ahora podré descansar dentro.",
		"draws": [&"house"]},
	&"dentro": {"says": "Aquí dentro estoy a cubierto. Si enciendo el hogar {gather}, podré descansar.",
		"draws": [&"fire", &"plus", &"house", &"arrow", &"sleep"]},
	&"hogar": {"says": "Con un poco de madera enciendo el fuego {gather}.",
		"draws": [&"wood", &"arrow", &"fire"]},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"]},
}
```
<!-- /código -->

## Entrar y salir

Ahora `main.gd`. Primero el estado: `_rooms` (cada habitación por tipo de
edificio), `_room` (en la que está), `_inside_of` (el edificio al que pertenece)
y `_indoors`. `_crossing` existe porque entrar y salir lleva un parpadeo, y
durante ese parpadeo él sigue pisando el umbral: sin ella, la puerta se
dispararía en cada fotograma.

En `_ready` se construyen todas las habitaciones y se colocan en el árbol
**justo antes** de `Entities`, para que el cavernícola se dibuje encima del
suelo de la habitación.

<!-- código: scripts/main.gd _rooms _room _inside_of _indoors _crossing _ready -->
**`scripts/main.gd`** (cambios)

```gdscript
var _site: House = null
## Every building's room (`House` kind -> `Interior`), the one he is in, the
## building it belongs to, and whether he is in one. While he is, he is not
## anywhere in the world: `_process` stops asking it where he is, and the keys
## that act on the world have nothing to act on.
var _rooms := {}
var _room: Interior = null
var _inside_of: House = null
var _indoors := false
```

**`scripts/main.gd`** (cambios)

```gdscript
var _left_fire := false
## Going in or out takes a blink, and the doorway must not fire again during it.
var _crossing := false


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
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))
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
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()
```
<!-- /código -->

`_go_in` hace el viaje: activa `_crossing`, espera el parpadeo del HUD
(`_hud.blink`), y con la pantalla en negro mueve al jugador a `arrival()`, le
hace mirar hacia arriba, oculta el suelo y **desactiva su proceso**. `Ground`
dibuja las casillas que ve la cámara, y la cámara está a punto de estar donde el
mundo no tiene nada que dibujar. Si es tu casa, piensa `dentro`. `_go_out`
deshace todo eso y lo deja en `House.OUTSIDE` mirando hacia abajo, con los
límites de cámara de siempre (`_limit_camera`).

`_frame_camera` es el truco para que la cámara no se mueva dentro: la
habitación es más pequeña que la pantalla, así que pone los límites de la
cámara a una pantalla exacta centrada en la habitación. La cámara sigue al
jugador como siempre, pero no tiene a dónde ir.

En `_process`, mientras dura un cruce no se hace nada. Dentro, sólo se vigila la
salida y se deja que el hogar pida su leña; y, junto al hogar de tu casa, piensa
`hogar` si está frío o `dormir_casa` si arde. Nada más de lo que hace
`_process` (zonas, apuntar, el mundo que se carga alrededor) tiene sentido en
la habitación. Fuera, y si no está construyendo, cualquier edificio de `_all`
con el jugador en su umbral lo mete dentro.

<!-- código: scripts/main.gd _go_in _go_out _frame_camera _process -->
**`scripts/main.gd`** (cambios)

```gdscript
func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		_room.ask(_room.near_hearth(_player.position), RELIGHT)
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
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	# A burning fire, the first time you come back to one, says over itself what
	# a night beside it is worth - the fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		if fire.position.distance_to(_player.position) < FIRE_ASKS:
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
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _limit_camera() -> void:
	...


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
		_thought.think(&"dentro")
	_crossing = false


## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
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
```
<!-- /código -->

## Las teclas dentro

Dentro, la tecla de acción no construye ni trabaja el suelo: lo primero que
pregunta `_intent` es si estás dentro, y entonces la respuesta es de
`_intent_indoors`, que se explica abajo. Los pasos suenan a piedra en
`_on_stepped`, sin preguntarle al mundo qué zona pisa.

<!-- código: scripts/main.gd _on_stepped -->
**`scripts/main.gd`** (cambios)

```gdscript
func _on_stepped() -> void:
	if _indoors:
		_sound.play(&"paso_piedra")
		return
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])
```
<!-- /código -->

## Encender el hogar y dormir junto a él

`_intent_indoors`, lo que hace la tecla de acción (`gather`, **E**) dentro de una
habitación, de momento sólo sabe de una cosa, el hogar (`at_hearth`), y es la
misma regla que fuera: si está frío, «Encender»; si arde y la habitación es la
tuya (`House.HOME`; más adelante habrá habitaciones de otros), «Dormir». Encenderlo es el primer fuego que
enciendes tú, y trae lo que cuesta:

- `RELIGHT` es la leña de un fuego, dos troncos. Es el mismo diccionario que
  usa el hogar para pedirla en su bocadillo (en `_process`), así que lo que pide
  y lo que cobra no pueden no coincidir.
- `_light_hearth` comprueba primero que llevas la leña (`_bag.can_pay`; si no,
  destellan los materiales que faltan) y que te queda la energía
  (`FIRE_ENERGY`, la energía que cuesta encender un fuego), y sólo entonces se agacha
  (`Player.PLANT`, el mismo gesto que plantar), paga y gasta. Si el gesto no
  puede empezar porque ya hay otro en marcha, no se cobra nada. Al llegar el
  golpe de la animación suena el fuego y el hogar se enciende.
- `_pay` es la forma de pagar con la bolsa: la cobra (`Bag.take`) y actualiza
  los contadores de lo que ha cambiado. Hay que haber comprobado antes que
  alcanza.

Y `_sleep` aprende a dormir dentro. El fuego que exige fuera, dentro es el hogar,
y quien te ha mandado a dormir ya lo ha visto arder, así que no lo busca:
`fire` queda vacío si estás dentro (`_indoors`), y la noche es entera como
cualquier otra. Al despertar, el hogar se ha apagado (`lit` a falso): arde toda la
noche y por la mañana es ceniza.

Por último, `_raise` piensa `casa_hecha` cuando la etapa que acaba de levantar
termina tu casa.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
const FIRE_ENERGY := 3

## What lighting a cold hearth again takes: the wood a fire burns, without the herb
## or the stones a new one is built from. Cheaper than a new fire, which is what
## makes a hearth worth coming back to rather than leaving behind.
const RELIGHT := {&"wood": 2}
const FIRE_ASKS := 80.0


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
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	return []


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
	await _hud.blink()

	_clock.skip_to_dawn()
	# The hearth burns through the night and is ash by morning.
	_rooms[House.HOME].lit = false
	_energy = MAX_ENERGY
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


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
	site.advance()
	_building = false
	_site = null
	if site == _house and site.finished():
		_thought.think(&"casa_hecha")


func _covered(cell: Vector2i) -> bool:
	...


## Pays out of the bag (`Bag.take`), and shows what changed.
## Check `_bag.can_pay` first.
func _pay(costs: Dictionary) -> void:
	_bag.take(costs)
	for resource: StringName in costs:
		_show_stock(resource)


func _sweat() -> void:
	...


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


## The action key in a room: the hearth. Cold, the key lights it; burning, in
## your own room, you lie down beside it - the same rule as outside, a fire to
## sleep by.
func _intent_indoors() -> Array:
	if _room.at_hearth(_player.position):
		if not _room.lit:
			return ["Encender", _light_hearth]
		if _room.kind == House.HOME:
			return ["Dormir", _sleep]
	return []
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y termina la casa: al poner la última etapa, piensa que ya puede
entrar.
Camina hasta la puerta: la pantalla parpadea y estás dentro de la choza, con la
cámara quieta, y piensa en el fuego y el descanso. Choca con las vasijas, las cestas, la leña y el círculo de piedras; la cama no
te para.
Acércate al círculo de piedras sin leña: piensa en la madera, y verás el
bocadillo que la pide (dos troncos, flecha, fuego); pulsa **E** y sólo destella el contador de madera. Con
dos troncos en la bolsa, pulsa **E**: se agacha y el hogar se enciende, y piensa que a su lado se duerme. Pulsa
**E** otra vez junto al fuego: se tumba, duerme, y despierta con la barra de
energía llena y el hogar apagado. Sal por el
hueco de abajo y apareces delante de la puerta, de espaldas a ella.
