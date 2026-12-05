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
(lección 21, `_bench`). Y su oficio es la leña: árboles, tocones y troncos, que
lleva a la hoguera del claro (quien no tiene edificio deja lo suyo en el fuego,
`World.HEARTH`), y empieza en cuanto te ha enseñado.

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
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words. `meets` is how they introduce
## themselves the first time, over the tool they have come to teach.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` and `after` say when a teacher sets off to find you: `&"casa"` a
## little while after your house is finished, or `after` another teacher has
## taught you their tool, a little while after.
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
##
## `works` is their trade, plied once that building is up (or, for one who
## builds nothing, once they have taught you): what their routine's `trabajar`
## goes out to do. `props` is what they work at - `Harvestable` kinds, the
## nearest few to the routine's place - or `water` for somewhere to fish, and
## neither for a hunter, who works the open ground; `chips` is what flies off
## each blow (a `Puff` row), `carries` the material they take home (hugged on
## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## Nothing they make is yours: it is a village going about its life.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"meets": "Soy Ameka. En el agua hay peces, y con una caña puedes sacarlos. Yo sé hacerlas.",
		"tells": "Los peces se mueven: si dejan de picar, prueba más allá en la orilla.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi pesquero. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado.",
		"bench": "Aquí te hago una caña cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas rejillas puedes dejar tu pescado. Acércate con él y déjalo {gather}: lo guardado lo puedes gastar en cualquier sitio.",
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},
	FARMER: {"name": "Bruk", "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"meets": "Soy Bruk. Con una azada abres surcos en la tierra y puedes sembrar.",
		"tells": "Ara {gather} con la azada, siembra {gather} y espera unos días: la cosecha te da más semillas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi granero. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba.",
		"bench": "Aquí te hago una azada cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas tinajas puedes guardar tus semillas y tu hierba. Acércate y déjalas {gather}: lo guardado lo puedes sembrar o gastar en cualquier sitio.",
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"}},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"meets": "Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.",
		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera.",
		"bench": "Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y esa pila es para tu madera. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"meets": "Soy Tarsa. Urko me ha hablado de ti. Con un pico sacarás piedra de las rocas sin dejarte las manos.",
		"tells": "Trabajo la piedra. Si necesitas otro pico, búscame en la cantería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantería. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra.",
		"bench": "Aquí te hago un pico cuando lo necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ese montón es para tu piedra. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},
	FIREKEEPER: {"name": "Ruma", "home": Vector2i(93, 177), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
		"works": {"props": [Harvestable.TREE, Harvestable.STUMP, Harvestable.WOOD],
			"chips": Puff.WOOD, "carries": &"wood"}},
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


## What a teacher says when you first talk to them: who they are over the tool,
## and then what it is made of making it. The bill is the tool's own row, so
## the words, the pictures and the price cannot disagree.
static func asking(who: int) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	return [[KINDS[who]["meets"], tool],
		[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)] + Speech.signs(costs) + [&"arrow", tool]]


## What they are about, in words and pictures.
static func telling(who: int) -> Array:
	return [KeyPad.keyed(KINDS[who]["tells"])] + KINDS[who]["says"]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)


## The same walk with what they take home from work in their arms, for the way
## back (`Villager._carry`): a PixelLab state of the same person, walked with the
## same template, in the same rows.
static func laden_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_carry.png" % who)
```
<!-- /código -->

Trabaja en la leñera, unos árboles al sur del pueblo: otra línea en
`data/lugares.txt`.

<!-- código: data/lugares.txt -->
**`data/lugares.txt`**

```text
# Lugares con nombre para las rutinas de los aldeanos.
#
# Una línea por lugar: un nombre sin espacios y una casilla x,y del mundo.
# Lo que va detrás de # no cuenta.
#
# Las rutinas entienden además «casa», que es la casa de cada aldeano, y una
# casilla escrita tal cual, como 96,126. Donde despiertas es 89,178, y la
# hoguera del claro está en 90,178.

hoguera      90,180     # dos pasos al sur del fuego, para no pisarlo
fuego        90,178     # el fuego mismo: para un corro a su alrededor
laguna       81,195     # la orilla este del lago del pueblo, donde se pesca

# Donde trabaja cada uno una vez tiene su casa (ver «trabajar» en
# data/rutinas/ameka.txt): un sitio con lo suyo a menos de cinco pasos.
arboleda     95,160     # árboles al norte de la carpintería, para Urko
pedregal     81,163     # rocas al norte de la cantería, para Tarsa
matorral     105,190    # matas al este del granero, para Bruk
leñera       88,194     # árboles al sur del pueblo, para la leña de Ruma
```
<!-- /código -->

Su rutina: haciendo leña en la leñera desde el amanecer, en el corro del fuego al
atardecer y en casa, durmiendo, desde el anochecer. Crea `data/rutinas/ruma.txt`:

<!-- código: data/rutinas/ruma.txt -->
**`data/rutinas/ruma.txt`**

```text
# La rutina de Ruma, que cuida el fuego. Mira data/rutinas/ameka.txt para lo
# que significa cada cosa.

Amanecer:   leñera     trabajar
Atardecer:  fuego      corro
Anochecer:  casa       dormir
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
llama llega más abajo, en `_intent`.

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
  está en el dibujo pero no se usa: con una sola noche no hay una última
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


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Already roaring: nobody saw it catch.
	if everlasting:
		_time = float(FRAMES) / FPS
	_balloon = Speech.new()
	_balloon.above = ASK_ABOVE
	add_child(_balloon)
	_light = NightLight.fire()
	_light.position = Vector2(0.0, -6.0)
	_light.visible = lit()
	add_child(_light)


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
		_light.visible = false
		queue_redraw()


## Lights it again for its night. From the first frame of catching,
## because a fire that comes back already roaring has skipped the part where you
## got it going.
func relight() -> void:
	_nights = NIGHTS
	_time = 0.0
	set_process(true)
	_light.visible = true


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
		_room.store_lit = not _storable().is_empty()
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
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
	_village.tend(_building)
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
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
	_energy = MAX_ENERGY
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
```
<!-- /código -->

## Volver a encenderla

Todo pasa por la tecla de acción. En `_intent`, antes que los objetos,
`_cold_fire` busca una hoguera apagada en los dos sitios donde mira `_target`,
bajo los pies y delante, en el mismo orden. Va antes de los objetos porque en la
casilla de un fuego no puede haber otra cosa, y antes de lo que llevas en las
manos porque, con la hoguera nueva en las manos junto a una apagada, plantar otra
al lado no es lo que nadie quiere decir.

Si no hay ninguna, la tecla sigue la misma regla que con la caña, el surco y la
azada: cuando no hay nada que trabajar bajo tus pies, dónde estás y lo que llevas
en las manos deciden qué significa. La rama de las manos vacías gana una pregunta,
y el orden queda así: junto a un fuego encendido, duermes (`_sleep`, que sigue
yendo primero); con la hoguera en las manos, `_light_fire` la planta
(«Encender», la palabra de la hoguera en `Toolkit.KINDS`); con la caña junto al
agua, pescas; sobre un surco abierto, siembras; con la azada, aras. La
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
	return []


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

Por la mañana, Ruma hace leña en los árboles al sur del pueblo y vuelve con un
tronco en los brazos, que echa junto a la hoguera del claro.
