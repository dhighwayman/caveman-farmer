# 25. Ruma y la hoguera que se lleva

Hasta ahora el único fuego al aire libre es la hoguera del claro junto a la que
despiertas, y fuera de casa sólo se puede dormir junto a un fuego. En esta lección
llega Ruma, la que cuida el fuego y la quinta maestra de la cadena: te enseña a
hacer una hoguera que se lleva en la mano y se planta donde haga falta. Con ella
puedes trabajar lejos del pueblo y dormir allí. Y como es el primer fuego que
no es el del claro, es también el primero que se apaga: arde una noche, y luego
pide su leña para volver a prender.

## Ruma

Ruma es la fila `FIREKEEPER` de `Folk.KINDS`. Su número es el 22, así que su dibujo
es `villager_22.png`. Como los demás maestros tiene `teaches` (la hoguera,
`Toolkit.FIRE`) y `after: FARMER`, que la hace venir cuando Bruk te ha enseñado la
azada. Pero no tiene `builds` ni `site`: no te pide ningún edificio. Sin taller
propio, te enseña y te hace la hoguera allí donde la encuentres, como Ameka y Bruk
(lección 21, `_bench`).

<!-- código: scripts/folk.gd -->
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
## There are six rows, every one of them a teacher, and that is on purpose:
## the sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. Eighteen more
## are written out below, waiting, because the one column that had to be
## *measured* is already right in them.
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
## person is not about until they come to you (`Village.lessons`, which is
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
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON},
	FARMER: {"name": "Bruk", "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"cama"},
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER},
	FIREKEEPER: {"name": "Ruma", "home": Vector2i(93, 177), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond; the farmer, who teaches the hoe after her and
## wants a granary; and the fire-keeper, who teaches the fire you can carry and
## builds nothing - she makes it wherever you find her.
const FISHER := 0
const FARMER := 1
const FIREKEEPER := 22

## The old man who lives at the edge of the clearing. Twenty, past the numbers
## kept for those waiting on their art, so his sheet (`villager_20.png`) takes
## nobody's.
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


## What a teacher draws when you first talk to them: the tool, and then what it
## is made of making it. The bill is the tool's own row, so the pictures and the
## price cannot disagree.
static func asking(kind: int) -> Array:
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	return [[tool], Speech.signs(Toolkit.KINDS[kind]["costs"]) + [&"arrow", tool]]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```
<!-- /código -->

Su rutina la tiene junto a la hoguera del claro al amanecer y al atardecer, y en
casa el resto del día. Crea `data/rutinas/ruma.txt`:

<!-- código: data/rutinas/ruma.txt -->
**`data/rutinas/ruma.txt`**

```text
# La rutina de Ruma, que cuida el fuego. Mira data/rutinas/ameka.txt para lo
# que significa cada cosa.

Amanecer:   hoguera    quieto
Mediodía:   casa       pasear
Atardecer:  hoguera    quieto
Medianoche: casa       quieto
```
<!-- /código -->

## Plantar la hoguera

La hoguera ya era una herramienta desde la lección 20, con una fila rara en
`Toolkit.KINDS`: `uses: 1`, porque su único trabajo es ponerla en el suelo, y
`acts: Player.PLANT`, porque dejar un fuego en el suelo es el mismo gesto agachado
que meter una semilla. Faltaba lo que hace la tecla.

Y la tecla es otra vez `gather` (E). Es la misma regla que siguen la caña, el
surco y la azada: cuando no hay nada que trabajar bajo tus pies, lo que llevas en
las manos decide qué significa. Con la hoguera en las manos, la planta.

`_light_fire` comprueba que la casilla está libre (que se puede pisar y no hay un
prop, un cultivo ni otro fuego; si no, destellan los materiales), cobra
`FIRE_ENERGY` y gasta la hoguera en el momento de agacharse, como cualquier otra
herramienta: lo que llevas es leña para un hogar, y deja de ser tuya ahí. Después
del gesto, `_place_fire` hace el resto. Esa función ya existe desde la lección 15
y es la misma que pone la hoguera del claro: añade el `Campfire` a `Entities`,
quita las flores de la casilla y pone sus piedras como obstáculo. La tecla que la
llama llega más abajo, con `_on_gather_requested`.

Recuerda que en un bloque de cambios cada función que aparece se sustituye entera;
`_light_fire` es nueva.

<!-- código: scripts/main.gd _light_fire -->
**`scripts/main.gd`** (cambios)

```gdscript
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


func _place_fire(cell: Vector2i) -> Campfire:
	...
```
<!-- /código -->

## Una hoguera que se apaga

Hasta ahora el único fuego de fuera era el del claro, que arde siempre. Una hoguera
plantada no: es un campamento pequeño, no una dirección permanente. Arde
`NIGHTS` noches, una sola, y cada vez que duermes a su lado `burn()` quema una:
el fuego es para esta noche, y el de mañana vuelve a querer su leña. Eso es lo que
hace que dormir cueste algo más que la noche misma, y que un campamento sea algo
que se mantiene y no algo que se tiene. Es un número y no una regla porque
podría ser otro: el contador funciona igual con una noche que con tres. La
hoguera del claro (`everlasting`) no quema ninguna.

Cero noches no es desaparecer: el fuego se apaga y se queda donde está, un
anillo de piedras ennegrecidas, y un poco de leña lo vuelve a encender
(`relight`), desde el primer fotograma de prender. Encenderlo de nuevo cuesta
menos que uno nuevo porque el círculo de piedras ya está: lo que se ha quemado es
la madera.

En `scripts/campfire.gd` todo esto es un solo número, `_nights`, y lo que se
pregunta sobre él:

- `lit()` es si le queda alguna noche. Si no, `_draw` dibuja la fila `OUT` de
  `campfire.png` (el anillo frío, sin luz ni llamas). La fila `EMBERS` (brasas)
  sigue en el dibujo pero ya no se usa: con una sola noche no hay una última
  noche distinta de las demás que avisar.
- `burn()` quita una noche; con la última, apaga el `_process`, porque en un
  anillo frío no se mueve nada. `relight()` le devuelve las `NIGHTS` noches y
  vuelve a empezar la animación.
- Un fuego apagado pide su leña como el hogar de la casa (lección 16): en
  `_ready` crea su `Speech` a la altura `ASK_ABOVE`, y `ask(on, wants)` pone
  encima lo que hace falta, la flecha y el fuego, sólo si está apagado y sólo
  cuando cambia lo que pide.

<!-- código: scripts/campfire.gd -->
**`scripts/campfire.gd`** (cambios)

```gdscript
## How many nights one fire lasts. One: a fire is for tonight, and tomorrow's
## wants its wood again - which is what makes a camp something you keep up
## rather than something you have.
const NIGHTS := 1
const ASK_ABOVE := 34.0
```

**`scripts/campfire.gd`** (cambios)

```gdscript
var _nights := NIGHTS
var _time := 0.0


var _balloon: Speech
## What a cold one asked for last, so it only speaks up when that changes.
var _asked := {}


func say(signs: Array) -> void:
	...


## Says over itself, cold, what it takes to burn again - `wants`, in pictures -
## or stops saying it. A fire asks for its own wood, the way a building asks for
## its materials. Asked every frame, so it only speaks up when that changes.
func ask(on: bool, wants: Dictionary) -> void:
	var wanted := wants if on and not lit() else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_balloon.release()
	else:
		_balloon.hold(Speech.signs(wanted) + [&"arrow", &"fire"])


func _process(delta: float) -> void:
	...


func lit() -> bool:
	return _nights > 0


## Burns one night. The fire is what makes sleeping possible, so it is also what
## makes sleeping cost something other than the night itself.
func burn() -> void:
	if everlasting:
		return
	_nights -= 1
	if _nights <= 0:
		# Nothing moves on a cold hearth, so there is nothing to redraw.
		set_process(false)
		queue_redraw()


## Lights it again for its night. From the first frame of catching,
## because a fire that comes back already roaring has skipped the part where you
## got it going.
func relight() -> void:
	_nights = NIGHTS
	_time = 0.0
	set_process(true)


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, ROWS)
	if not lit():
		draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
			Rect2(Vector2(0, OUT) * size, size))
		return
	_glow(1.0 + sin(_time * 2.7) * 0.05)
	var row := BURNING
	var frame := int(_time * FPS)
	if frame < FRAMES:
		row = CATCHING
	draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, row) * size, size))
```
<!-- /código -->

En `scripts/main.gd`, `_process` pide la leña de cada hoguera apagada que tengas
cerca (a menos de `FIRE_ASKS`, salvo mientras construyes), con el mismo `RELIGHT`
del hogar de la casa. Y el pensamiento `junto_al_fuego` sólo cuenta ya los
fuegos encendidos: volver a un anillo frío no es volver a un fuego. Por lo mismo,
`_fire_near` ya no devuelve un fuego apagado, y no se puede dormir junto a él. Y
`_sleep` quema una noche del fuego junto al que duermes (`burn`), en el momento en
que se queda dormido.

<!-- código: scripts/main.gd _process _fire_near _sleep -->
**`scripts/main.gd`** (cambios)

```gdscript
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
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## The fire you could lie down beside, or null. A cold hearth is not one.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire and fire.lit():
			return fire
	return null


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
```
<!-- /código -->

## Volver a encenderla

Todo pasa por la tecla de acción. En `_on_gather_requested`, antes que nada,
`_cold_fire` busca una hoguera apagada en los dos sitios donde mira `_target`,
bajo los pies y delante, en el mismo orden. Va antes de los objetos porque en la
casilla de un fuego no puede haber otra cosa, y antes de lo que llevas en las
manos porque, con la hoguera nueva en las manos junto a una apagada, plantar otra
al lado no es lo que nadie quiere decir.

Si no hay ninguna, la tecla sigue la misma regla que con la caña, el surco y la
azada: cuando no hay nada que trabajar bajo tus pies, dónde estás y lo que llevas
en las manos deciden qué significa. La rama de las manos vacías gana una pregunta,
y el orden queda así: junto a un fuego encendido, duermes (`_sleep`, que sigue
yendo primero); con la hoguera en las manos, `_light_fire` la planta; con la caña
junto al agua, lanza; sobre un surco abierto, siembra; con la azada, labra. La
hoguera va antes que las otras herramientas porque llevarla en las manos no tiene
otro sentido que ponerla en el suelo; para plantarla, apártate un paso de la que
ya arde, o la tecla te acostará. Ni dormir, ni pescar, ni sembrar, ni encender un
fuego han necesitado una tecla propia.

`_relight` es como encender el hogar de la casa (`_light_hearth`): comprueba la
leña (`RELIGHT`) y la energía **antes** de nada, se agacha, cobra con `_pay` y,
al llegar el gesto, suena y prende.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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
		# furrow takes a seed and the hoe breaks new ground. One key for all of
		# it, because what he can do is always plain from where he is.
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


func _fire_near(cell: Vector2i) -> Campfire:
	...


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
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Ruma llega después de que Bruk te enseñe la azada. Habla con ella con
**E**: te pide madera y hierba. Vuelve con ellas y te hace la hoguera.

Cógela (**1**), aléjate del claro y pulsa **E** en una casilla libre: se agacha y
aparece una hoguera que prende, y el hueco de la barra se vacía. Pulsa **E** en
una casilla que no está libre, por ejemplo encima de un cultivo que todavía no
ha madurado, y sólo destellan los materiales.

Duerme junto a tu hoguera nueva con **E**. A la mañana siguiente es un anillo de
piedras frías, sin luz. Al acercarte, el anillo pide su leña en un bocadillo (dos
troncos, flecha, fuego), y a su lado ya no puedes dormir. Con dos troncos en la
bolsa, pulsa **E** junto a él: se agacha, el fuego vuelve a prender y el bocadillo
desaparece; esa noche puedes volver a dormir a su lado. La hoguera del claro, mientras
tanto, sigue ardiendo como siempre.
