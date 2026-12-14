# 9. Animales

Al terminar esta lección, los llanos, el páramo y la marisma tienen conejos y el
bosque tiene ardillas. Están quietos, mirando a un lado y a otro, y cuando te
acercas salen corriendo: el conejo a saltos, alejándose de ti hasta salir de la
pantalla; la ardilla, derecha a su árbol y tronco arriba. Al rato vuelven a estar
en su sitio.

## Dónde vive cada animal

Un animal es como un árbol: el mundo decide dónde está sin guardarlo en ningún
sitio. `World.critter_at(cell)` responde qué animal tiene su madriguera en una
casilla, con una tirada sobre diez mil (`roll`, la misma que ya usan los
accesorios) contra la columna `share` de cada tipo y la lista de zonas donde vive.
Sólo en suelo abierto: ni sobre un accesorio, ni en una orilla, ni en un camino, ni
en el claro, que es donde vivirá la gente. La ardilla además necesita un árbol al
lado para subirse; `World.refuge(cell)` lo busca en el anillo de vecinas y, si no
hay, devuelve la propia casilla, que quiere decir «ninguno».

Abre `scripts/world.gd` y añade estas dos funciones estáticas:

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
static func prop_at(cell: Vector2i) -> int:
	...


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
```
<!-- /código -->

## El animal

Crea `scripts/critter.gd`. Es un `Node2D` que se monta solo: en `_ready` crea su
`Sprite2D`, así que no hace falta escena. La cabecera habla de `main.gd` y de
`_fled`; en realidad de traerlos y llevárselos se encarga el `Streamer`, que es
lo siguiente.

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

## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second while its feet are off the ground; `climbs` whether it heads for its
## tree. `sheet` is a PixelLab character at 32 pixels, `pixellab.py <export>
## rotations,<move> ...`: eight rows of it standing, one per heading in
## `Player`'s order, then eight rows of the move. `air` is the part of each pass
## of the move it is airborne for, which is the only part it travels in: the
## rabbit's is a `v3` hop drawn whole - it gathers itself, leaps and sits back up
## - so it goes nowhere while crouching or settling; the squirrel's is a gallop,
## off the ground throughout. One that `charges`
## does not run from you at all: it goes for you (`CHARGE`).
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
<!-- /código -->

Lo importante:

- **Una fila por tipo en `KINDS`**, como todo en este juego: dónde vive
  (`zones`), cuántos hay (`share`), a qué velocidad corre (`speed`), si trepa
  (`climbs`), su hoja de dibujos (`sheet`) y dos números para el salto (`air` y
  `lift`). Un tercer animal sería una fila más.
- **La hoja** (`assets/critter_rabbit.png`, `assets/critter_squirrel.png`) son
  dieciséis filas de ocho fotogramas: ocho filas del animal quieto, una por
  dirección en el mismo orden que las del jugador, y debajo otras ocho del
  movimiento. Por eso `vframes` es `Player.HEADINGS * 2` y la fila de correr es
  `Player.HEADINGS + _heading`.
- **Quieto**, cada pocos segundos (`FIDGET`) gira la cabeza a una dirección
  vecina. Cuando el jugador (`watch`) está a menos de `SCARE` píxeles, `_bolt`.
- **El conejo no esprinta, va a arreones.** Cada arreón (`_hop`) es exactamente
  una pasada de los ocho fotogramas del salto (`HOP`): se agacha, se impulsa,
  vuela, cae y se incorpora. Luego se sienta un rato (`PAUSE`) y salta otra vez,
  siempre más o menos en dirección contraria a ti pero torciendo hasta `SWERVE`
  radianes a cada lado, que es lo que hace que parezca un conejo y no una bala.
  Si te acercas mientras está sentado, salta antes.
- **Sólo avanza en el aire.** `air` es el tramo de cada salto en que tiene los
  pies despegados; fuera de él el dibujo se agacha o se sienta pero el nodo no se
  mueve. En el aire sube `lift` píxeles siguiendo un seno, y lo que dice de verdad
  «está en el aire» es la **sombra**, que `_draw` deja en el suelo y encoge. Al
  tocar tierra, `_land` lo aplasta un instante (`SQUASH`) para darle peso.
- **No se mete en el agua**: si el siguiente paso cae en una casilla no
  transitable, gira noventa grados y sigue por la orilla.
- **Se va cuando sale de la pantalla** (`_offstage`, con `OFFSTAGE` píxeles de
  margen): emite `fled` y se libera. La ardilla, en cambio, corre hasta su árbol
  (`refuge`) de una tirada, y al llegar sube y se desvanece. Si en `BOLT`
  segundos no lo ha conseguido, se desvanece donde esté.
- **No tiene cuerpo.** No choca con nada ni te para: un animal que te cortara
  el paso sería un estorbo que rodear, justo lo contrario de lo que pretende.

## Traerlos y llevárselos

Los animales se traen con el cuadrado vivo, igual que los accesorios. En
`scripts/streamer.gd`, `critters` guarda los que hay (madriguera → animal) y
`fled` cuándo huyó por última vez el de cada madriguera, para que no reaparezca
en cuanto te das la vuelta: vuelve cuando han pasado `Critter.HIDES` segundos de
juego, medio día. Por eso el `Streamer` necesita ahora el reloj (`clock`).
Ninguno de los dos se guarda en la partida: qué conejo ha huido es cosa de una
tarde.

`untouched` es un `Callable` que pregunta si una casilla sigue como la hizo el
mundo. Ahora mismo no se puede cambiar nada, así que la respuesta es siempre
que sí; más adelante, cuando talar y arar dejen huella, `main.gd` le dará una
respuesta de verdad.

En `stream`, los animales se apuntan en la misma pasada que los accesorios pero se
crean al final, porque el árbol de una ardilla puede estar más abajo en el
cuadrado que su madriguera. `_add_critter` coloca el animal un poco descentrado
en su casilla y, si trepa y su árbol sigue en pie, le da su posición como
`refuge`.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
var props := {}
## Home cell -> Critter, and when the one living on a cell last ran off, so it is
## not back the moment you turn round. Neither is saved: which rabbit has bolted
## is a thing of the afternoon.
var critters := {}
var fled := {}


var player: Player
var clock: Clock


var taken: Callable
## Whether a cell is as the world made it, for an animal to live on.
var untouched: Callable


## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop and
## animal.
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
			var solid: bool = inside and not World.walkable(cell)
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

	# Animals after props, because a squirrel's tree may be further down the
	# square than its home.
	for home: Array in homes:
		_add_critter(home[0], home[1])
	for cell: Vector2i in props:
		_add_trunk(cell)
	entities.move_child(player, -1)


func _add_prop(cell: Vector2i, kind: int) -> void:
	...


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
<!-- /código -->

Por último, en `scripts/main.gd`, `_ready` le pasa al `Streamer` el reloj y la
respuesta provisional de `untouched`:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_limit_camera()
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = World.prop_at
	_streamer.taken = func(_cell: Vector2i) -> bool:
		return false
	_streamer.untouched = func(_cell: Vector2i) -> bool:
		return true
	add_child(_streamer)
	_clock.phase_changed.connect(_hud.show_phase)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y sal del claro hacia los llanos. Busca bultos pequeños sobre la
hierba: son conejos, quietos, que de vez en cuando giran la cabeza. Acércate y
verás que se van a saltos, con la sombra pegada al suelo, cambiando un poco de
rumbo en cada salto, hasta salir de la pantalla. Si vuelves enseguida, no están;
espera medio día de juego y vuelven.

En el bosque, las ardillas corren hacia el árbol de al lado y desaparecen en la
copa. Ninguno de los dos te impide el paso.
