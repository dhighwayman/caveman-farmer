# 21. Tarsa y los almacenes

Urko fue el primer maestro y costó una lección entera. Al terminar esta, llega
la segunda casi sin código nuevo: Tarsa, la cantera, sale a buscarte un rato
después de que Urko te enseñe el hacha, te enseña a hacer el pico y te pide una
cantería al otro lado de tu casa. Y con los dos talleres llega algo que hacía
falta: un sitio donde dejar lo que no cabe en la bolsa. La pila de troncos de la
carpintería guarda madera y la de bloques de la cantería guarda piedra, y lo que
hay en ellas cuenta como tuyo estés donde estés.

## Una maestra que llega detrás de otro

Tarsa es una fila más en `scripts/folk.gd` (`MASON`, número 21, dibujo
`villager_21.png`). En vez de `comes` tiene `after: ELDER`: sale a buscarte
cuando Urko te ha enseñado. Así es como se encadenan todos los maestros que
quedan: cada uno «después» del anterior. Su oficio (`works`) es picar rocas
(`Harvestable.ORE`), con esquirlas de piedra en cada golpe, y llevar piedra a su
cantería. Y una columna nueva, que también gana Urko: `heap`, lo que dice de su
almacén cuando te enseña su taller por primera vez.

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
		"focus": &"pesca", "roam": 4, "says": [&"rod"],
		"tells": "Vivo junto a la laguna. Algún día te enseñaré lo que sé del agua."},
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
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who lives by the pond.
const FISHER := 0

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

Trabaja en el pedregal, unas rocas al norte de su cantería: una línea más en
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

# Donde trabaja cada uno una vez tiene su casa (ver «trabajar» en
# data/rutinas/ameka.txt): un sitio con lo suyo a menos de cinco pasos.
arboleda     95,160     # árboles al norte de la carpintería, para Urko
pedregal     81,163     # rocas al norte de la cantería, para Tarsa
```
<!-- /código -->

Su rutina es la misma que la de Urko con otro sitio: a trabajar al pedregal desde
el amanecer, al corro del fuego al atardecer y a dormir al anochecer.

<!-- código: data/rutinas/tarsa.txt -->
**`data/rutinas/tarsa.txt`**

```text
# La rutina de Tarsa, la cantera, que enseña a hacer picos y vive al oeste del
# claro. No aparece hasta que Urko te ha enseñado el hacha (ver scripts/folk.gd).
#
#     Momento:   lugar   qué-hace
#
# Mira data/rutinas/ameka.txt para lo que significa cada cosa.

Amanecer:   pedregal   trabajar
Atardecer:  fuego      corro
Anochecer:  casa       dormir
```
<!-- /código -->

En `scripts/village.gd`, `next_after` manda a buscar a quien estuviera esperando
a que este maestro enseñara, pero con `NEXT_TEACHER` milisegundos de retraso
(treinta segundos): un maestro pisándole los talones a otro no deja ni mirar el
hacha nueva.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
const COME_FROM := 16
## How long after one teacher has taught you the next sets off, in real
## milliseconds.
const NEXT_TEACHER := 30000


func send_for(who: int, after := 0) -> void:
	...


## Whoever was waiting for this teacher's lesson to be given sets off now.
func next_after(who: int) -> void:
	for next: int in Folk.KINDS:
		if Folk.KINDS[next].get("after", -1) == who and not lessons.has(next):
			send_for(next, NEXT_TEACHER)
```
<!-- /código -->

Y en `scripts/main.gd`, `_learn` lo llama en cuanto la lección queda dada, con
el resto de las cosas que pasan a la vez.

<!-- código: scripts/main.gd _learn -->
**`scripts/main.gd`** (cambios)

```gdscript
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
	await _exchange(person, costs, kind)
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
```
<!-- /código -->

## La cantería

Otra fila en `House.KINDS`: `STONEYARD`, con sus tres fases (`STONEYARD_STAGES`:
muros de piedra seca, techo de losas y el taller) y sus siete dibujos en
`assets/stoneyard.png`. Casi todo piedra, como debe ser. Es un cobertizo como la
carpintería, pero su frente no está abierto del todo: a la izquierda tiene un
murete de piedra y a la derecha el montón de sillares. Así que lleva sus propias
paredes, `STONEYARD_WALLS` (las del cobertizo más esos dos trozos de frente), y
su propia entrada, `STONEYARD_DOOR`, el hueco entre ellos, medidos sobre el
dibujo. Su `base` es otra porque el dibujo es de otra altura.

La columna nueva es `stores`: la lista de materiales que guarda su habitación. La
casa no guarda nada (`[]`), la carpintería madera (`[&"wood"]`) y la cantería
piedra. Es una lista y no un solo material porque algún almacén guardará más de
una cosa: el granero, más adelante, guarda semillas y hierba. Recuerda que en
un bloque de cambios lo que ya existe se sustituye entero.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
## The workshop: three stages, two pictures each, so seven pictures with its plot
## (`workshop.png`). The frame first - posts, beams and the low back and side
## walls, which is when it starts to stop you - then the roof, then what makes
## it a carpenter's. No front wall and no door in one: the front is open, and
## walking in under the roof is going into its room (`Interior`), where Urko works
## and the wood is kept. It stands on the same floor and is walked round the same
## way as the house, because PixelLab drew it on the house's own canvas.
const WORKSHOP_STAGES := [
	{"name": "Armazón", "costs": {&"wood": 12}, "energy": 12,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
	{"name": "Taller", "costs": {&"wood": 8, &"stone": 4}, "energy": 8,
		"acts": Player.PLANT, "chips": Puff.WOOD},
]

## Tarsa's stoneyard: dry-stone walls first, then a roof of stone slabs on
## posts, then the stone worktable, the mallet and chisels, and a stack of cut
## blocks - a store as much as a workshop. Mostly stone, as it should be.
const STONEYARD_STAGES := [
	{"name": "Muros", "costs": {&"stone": 12, &"wood": 2}, "energy": 12,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Techo", "costs": {&"stone": 6, &"wood": 6}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Taller", "costs": {&"stone": 10, &"wood": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.STONE},
]


const SHED_DOOR := Rect2(-60.0, 44.0, 120.0, 30.0)
## The stoneyard is drawn with a low stone wall across the left of its front and
## the cut blocks heaped across the right, so those stop you and the way in is
## the gap between them, read off the picture.
const STONEYARD_WALLS := [WALLED_IN[0], WALLED_IN[1], WALLED_IN[2],
	Rect2(-77.0, 64.0, 41.0, 17.0), Rect2(38.0, 64.0, 40.0, 17.0)]
const STONEYARD_DOOR := Rect2(-36.0, 44.0, 74.0, 30.0)


const WORKSHOP := 1
const STONEYARD := 2
```

**`scripts/house.gd`** (cambios)

```gdscript
## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): its materials, or none.
##
## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`). `OUTSIDE` is where he comes out of
## every one.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY,
		"stores": []},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"wood"]},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone"]},
}
```
<!-- /código -->

## El montón donde se deja

`scripts/interior.gd` sale entero. La cantería tiene su habitación
(`assets/interior/stoneyard.png`, con la mesa de piedra, el abrevadero, un
bloque para sentarse, una roca esperando a que la partan y la pila de bloques),
y cada fila gana `store`: el rectángulo del montón donde se deja lo que traes, o
uno vacío. En la carpintería es la pila de troncos; en la cantería, la de
bloques.

`at_store` dice si estás bastante cerca del montón (`STORE_REACH`),
`store_spot` dónde está su centro en el mundo (adonde vuela lo que dejas), y
`store_lit` lo ilumina. El montón es parte del dibujo de la habitación, así que
no hay un nodo al que cambiarle el color: se ilumina volviendo a dibujar su
esquina del dibujo, más clara, con el mismo `Harvestable.LIT` con que se ilumina
un árbol, porque es la misma promesa: si pulsas la tecla, pasará algo aquí.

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
## bottom one, which all three rooms are.
const WALLS := [
	Rect2(0, 0, 256, 48), Rect2(0, 0, 16, 256), Rect2(240, 0, 16, 256),
	Rect2(0, 240, 112, 16), Rect2(144, 240, 112, 16),
]

## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF},
}

const DOOR := Rect2(112, 242, 32, 14)
const ARRIVE := Vector2(128, 224)

## How close to the store his feet have to be for the action key to reach it,
## and to the hearth.
const STORE_REACH := 40.0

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

## Whether the store is lit up: the action key would put what you carry on it.
## The heap is part of the room's picture, so it is lit by drawing its corner of
## the picture again brighter - the same `Harvestable.LIT` a prop is lit with,
## because it is the same promise.
var store_lit := false:
	set(value):
		if value != store_lit:
			store_lit = value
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


## Where whoever works here stands, in the world.
func master_spot() -> Vector2:
	return position + ROOMS[kind]["master"]


## The middle of the store's heap, in the world: where what is put away goes.
func store_spot() -> Vector2:
	return position + (ROOMS[kind]["store"] as Rect2).get_center()


## Whether he is close enough to the store to put something in it.
func at_store(at: Vector2) -> bool:
	var store: Rect2 = ROOMS[kind]["store"]
	return store.has_area() and store.grow(STORE_REACH).has_point(at - position)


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
	if store_lit:
		var store: Rect2 = ROOMS[kind]["store"]
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
	if lit:
		var at: Vector2 = ROOMS[kind]["hearth"] + Vector2(0, -8)
		for ring in GLOW_RINGS:
			draw_circle(at, GLOW_REACH * (1.0 - float(ring) / GLOW_RINGS), GLOW)
```
<!-- /código -->

## La bolsa y los almacenes

`Bag.stored` es lo que hay guardado, material → cantidad. Lo importante es
dónde se lee:

- `stock`, contra lo que se comprueba **todo** precio, es ahora la bolsa más los
  almacenes. La madera guardada en la carpintería se puede gastar en cualquier
  sitio: una bolsa llena es un paseo hasta el taller, no un techo.
- `take` paga primero de la bolsa y luego del almacén: lo que llevas encima es lo
  que darías, y el almacén pone el resto.
- `take_out`, lo que se entrega a un edificio, igual: una pila de troncos en la
  carpintería levanta tu casa igual que lo que llevas a la espalda.
- `has_for` y `put_away`: si llevas algo de lo que guarda un almacén, y vaciarlo
  en él.

Un almacén que se queda a cero se **borra** de `stored`, como todo diccionario
del juego que sólo guarda lo que existe.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling.
const CARRY := 10


var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
## Material -> how many put away in a store: the carpentry's log stack and the
## stoneyard's blocks.
var stored := {}


## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out


## Pays out of the bag first and the stores after: what is on your back is what
## you would hand over, and the store makes up the rest. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		var from_bag := mini(costs[resource], carried[resource])
		carried[resource] -= from_bag
		var rest: int = costs[resource] - from_bag
		if rest > 0:
			stored[resource] -= rest
			if stored[resource] <= 0:
				stored.erase(resource)


## Takes up to `most` of a material, out of the bag first and then the store,
## and says how many came. What a building is handed: the store is yours
## wherever you are (`stock`), so a log stack in the carpentry builds the house
## as well as anything on your back does.
func take_out(resource: StringName, most: int) -> int:
	var from_bag := mini(most, carried[resource])
	carried[resource] -= from_bag
	var from_store := mini(most - from_bag, stored.get(resource, 0))
	if from_store > 0:
		stored[resource] -= from_store
		if stored[resource] <= 0:
			stored.erase(resource)
	return from_bag + from_store


## Whether there is anything in the bag a store of `keeps` would take.
func has_for(keeps: StringName) -> bool:
	return carried.get(keeps, 0) > 0


## Empties what the bag holds of `keeps` into its store, and says how much went.
func put_away(keeps: StringName) -> int:
	var amount: int = carried[keeps]
	carried[keeps] = 0
	if amount > 0:
		stored[keeps] = stored.get(keeps, 0) + amount
	return amount
```
<!-- /código -->

## Lo guardado, en su fila

Lo que hay en la bolsa y lo que hay guardado son dos respuestas distintas, y van
en dos filas, cada una detrás de su dibujo: la bolsa de la lección 11 y, debajo,
un almacén (`store`, el pictograma de un montón bajo un tejado). En
`scenes/hud.tscn`, debajo de `Bag` en `Panel/Box`, añade un **`HBoxContainer`**
**`Store`** igual que `Bag`: separación `8`, un `TextureRect` `Sign` con un
`AtlasTexture` de `glyphs.png` en la región `560, 0, 28, 30`, y los cuatro grupos
de icono y `Label`, esta vez con texto `0`. Desmarca su *Visible*: no hay
almacenes hasta que hay un taller acabado.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=12 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)

[sub_resource type="AtlasTexture" id="AtlasTexture_store"]
atlas = ExtResource("13_glyphs")
region = Rect2(560, 0, 28, 30)

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Panel" type="PanelContainer" parent="."]
offset_left = 4.0
offset_top = 4.0
offset_right = 4.0
offset_bottom = 4.0

[node name="Box" type="VBoxContainer" parent="Panel"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Bag" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
layout_mode = 2
texture = SubResource("AtlasTexture_bag")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Store" type="HBoxContainer" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Store"]
layout_mode = 2
texture = SubResource("AtlasTexture_store")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Fish"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Short" type="Label" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_colors/font_color = Color(1, 0.62, 0.5, 1)

[node name="Clock" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -4.0
offset_top = 4.0
offset_right = -4.0
offset_bottom = 4.0
grow_horizontal = 0

[node name="Box" type="HBoxContainer" parent="Clock"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Dial" type="Control" parent="Clock/Box"]
custom_minimum_size = Vector2(32, 32)
layout_mode = 2
script = ExtResource("6_dial")

[node name="Text" type="VBoxContainer" parent="Clock/Box"]
layout_mode = 2
theme_override_constants/separation = 2
alignment = 1

[node name="Day" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Día 1"

[node name="Moment" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Amanecer"

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_top = -4.0
offset_bottom = -4.0
grow_horizontal = 2
grow_vertical = 0

[node name="Rows" type="VBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
script = ExtResource("7_row")
holds = 1

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```
<!-- /código -->

En `scripts/hud.gd`, `_stored` son esos contadores. `show_amount` recibe también
lo guardado y hace destellar cada número sólo si ha cambiado, así que guardar
madera enciende los dos. `show_stores` enseña sólo los materiales que tienen ya
un almacén, y la fila entera sólo cuando hay alguno. Y `deny_materials` hace
destellar también lo guardado, porque un precio se paga de las dos filas.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _bag := {
	...
@onready var _stored := {
	&"wood": $Panel/Box/Store/Wood/Count,
	&"stone": $Panel/Box/Store/Stone/Count,
	&"herb": $Panel/Box/Store/Herb/Count,
	&"fish": $Panel/Box/Store/Fish/Count,
}
@onready var _stores: Control = $Panel/Box/Store


## How much of something is in the bag, out of `most`, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
func show_amount(resource: StringName, carried: int, most: int, stored: int) -> void:
	var bag := "%d/%d" % [carried, most]
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag
	if _stored[resource].text != str(stored):
		_flash(_stored[resource], GAIN)
	_stored[resource].text = str(stored)


## Which materials have a store built for them: only those show in the stores'
## row, and the row only once there is one.
func show_stores(open: Dictionary) -> void:
	for resource: StringName in _stored:
		_stored[resource].get_parent().visible = open.has(resource)
	_stores.visible = not open.is_empty()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
##
## `missing` is `Bag.shortfall`: only those counters flash, and a line under
## them says how many more of each, because "not enough" sends you off to fetch
## you do not know how much. Empty is a refusal that was not about the bag at all
## (the wrong place for a fire, say), and then every counter flashes as before.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _bag:
		if missing.is_empty() or missing.has(resource):
			_flash(_bag[resource], SHORT)
			_flash(_stored[resource], SHORT)
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)
```
<!-- /código -->

Antes eran el total en la esquina y la bolsa sobre la barra rápida, que decían
«tienes doce» y «tienes tres» de los mismos troncos y te dejaban a ti averiguar
dónde estaban los otros nueve.

## Dejarlo en el montón

En `main.gd`, `_storable` contesta qué materiales se llevaría el almacén si
pulsaras la tecla de acción ahora mismo: los que guarda de los que llevas algo
(`Bag.has_for`), si estás junto al montón. Si no, una lista vacía. `_intent_indoors` lo pregunta primero, con la
palabra «Guardar», y `_store` es dejarlo, que se ve como cualquier otra entrega: se vuelve hacia el montón,
tiende los brazos (`Player.GIVE`, el gesto de pagar a un maestro) y lo que lleva
vuela hasta él con `Handover.pay`, como los materiales que le das a Urko. `pay`
lanza desde la altura de las manos (`Handover.HANDS`) en las dos puntas; aquí el
destino es el propio montón, en el suelo, y por eso se le resta `HANDS` a
`store_spot()`. Al llegar el golpe de la animación vacía en el montón todo lo que
llevas de cada uno, de una vez, y actualiza sus contadores. Si no hay montón, lo demás sigue como
estaba: el maestro, y si no el hogar, que se enciende o, en tu casa, te acuesta.

`_show_stock` pasa al HUD los dos números de un material, y `_show_stores` le
dice qué almacenes hay: todos los materiales de los `stores` de cada edificio
acabado. Se llama al acabar cada fase, en `_raise`.

<!-- código: scripts/main.gd _storable _intent_indoors _store _show_stock _show_stores -->
**`scripts/main.gd`** (cambios)

```gdscript
## The corner's two counts of a material, the bag's and the stores', from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.carried[resource], Bag.CARRY,
		_bag.stored.get(resource, 0))
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))


## Which materials there is somewhere to store, for the HUD's stores' row: those
## a finished building `stores`.
func _show_stores() -> void:
	var open := {}
	for building: House in _all:
		for keeps: StringName in building.row()["stores"]:
			if building.finished() and _bag.carried.has(keeps):
				open[keeps] = true
	_hud.show_stores(open)


func _light_hearth() -> void:
	...


## What the store here would take off you if you pressed the action key now -
## every one of its materials that you have some of in the bag, with you beside
## its heap - or nothing.
func _storable() -> Array:
	if not _room.at_store(_player.position):
		return []
	return (_inside_of.row()["stores"] as Array).filter(func(keeps: StringName) -> bool:
		return _bag.has_for(keeps))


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
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	if _room.at_hearth(_player.position):
		if not _room.lit:
			return ["Encender", _light_hearth]
		if _room.kind == House.HOME:
			return ["Dormir", _sleep]
	return []


## What you carry of what this room keeps, onto its heap - all of it at once.
## Handed over like anything else: hands out to the heap, and what goes on it
## flies there.
func _store(keeps: Array) -> void:
	var heap := _room.store_spot()
	_player.face(heap - _player.position)
	if not _player.act(Player.GIVE):
		return
	var flying := {}
	for material: StringName in keeps:
		flying[material] = _bag.carried[material]
	Handover.pay(_entities, flying, _player.position, heap - Handover.HANDS)
	await _player.action_hit
	_sound.play(&"recoger")
	for material: StringName in keeps:
		_bag.put_away(material)
		_show_stock(material)
```
<!-- /código -->

En `_process`, el montón se ilumina cuando la tecla lo usaría, igual que un
árbol se ilumina cuando la tecla lo talaría; si no, un almacén sería una esquina
de un dibujo que alguien tendría que explicarte. Y gana al maestro, cuyo banco
nunca está lejos: mientras el montón está iluminado, el maestro no.

<!-- código: scripts/main.gd _process -->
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
```
<!-- /código -->

`_pay` no cambia de código, sólo de comentario: ya pagaba con `Bag.take`, y
`take` es ahora quien sabe de almacenes.

Y la visita de la lección anterior tiene ahora una segunda parte. Después de
hablar de su banco, `_show_round` espera a que cierres el banco si lo has
abierto (que pausa el árbol) y a que el maestro termine de hablar; comprueba otra
vez que sigues dentro, y entonces dice su `heap` con el dibujo de cada material
que guarda (`stores`), una flecha y el almacén.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The first time in a teacher's finished building, they show you round it:
## first themselves - what talking to them at their bench is for - and then
## the store. Every step checks he is still in the room, because he can walk
## out halfway through.
func _show_round(building: House, who: int) -> void:
	if not _thought.first(StringName("dentro_%d" % building.kind)):
		return
	var row: Dictionary = Folk.KINDS[who]
	await get_tree().create_timer(ROUND_LEAD).timeout
	var host := _village.host
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	host.look_at_cell(_player_cell())
	host.say([[KeyPad.keyed(row["bench"]), Toolkit.KINDS[row["teaches"]]["sign"]]])
	# Talking opens the bench, which pauses everything: the store waits for it
	# to close, and for what they were saying to end.
	while get_tree().paused or (is_instance_valid(host) and host.voice().busy()):
		await get_tree().process_frame
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var signs := (building.row()["stores"] as Array).map(func(keeps: StringName) -> Variant:
		return Handover.ICONS[keeps])
	host.say([[KeyPad.keyed(row["heap"])] + signs + [&"arrow", &"store"]])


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
	_show_stores()
	var who := _owner_of(site)
	if who >= 0 and site.finished():
		_housed(who)
	if site == _house and site.finished():
		_thought.think(&"casa_hecha")
		_send_for_neighbours()


## Pays out of the bag and the stores (`Bag.take`), and shows what changed.
## Check `_bag.can_pay` first.
func _pay(costs: Dictionary) -> void:
	_bag.take(costs)
	for resource: StringName in costs:
		_show_stock(resource)
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y llega hasta que Urko te enseñe el hacha. Unos treinta segundos
después, Tarsa aparece por la izquierda de la pantalla y viene hasta tu puerta.
Háblale: dibuja un pico y lo que cuesta. Dáselo, mira cómo vuelan las piedras y
el pico, y la cámara se va a enseñarte su solar, a la izquierda de tu casa.

Levanta la carpintería si no lo habías hecho y entra con madera en la bolsa.
Si es la primera vez que entras, Urko te habla de su banco y luego de la pila
de troncos. Acércate a la pila de la izquierda: se ilumina, y Urko no. Pulsa
**E**: se vuelve hacia la pila, tiende los brazos, los troncos vuelan hasta ella,
y el contador de la bolsa baja a cero mientras el de la fila del almacén sube
lo mismo. Esa fila apareció arriba, debajo de la bolsa, en cuanto acabaste la
carpintería, sólo con la madera; con la cantería acabada gana la piedra. Sal y entrega madera
a cualquier obra con **E** a su lado: sale de la bolsa primero y luego de la
pila. Haz lo
mismo con piedra en la cantería cuando esté terminada.

Con la cantería acabada, Tarsa sale por la mañana al pedregal, al norte, pica
una roca entre esquirlas y vuelve a casa con una piedra en los brazos.
