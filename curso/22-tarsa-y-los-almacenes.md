# 22. Tarsa y los almacenes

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
quedan: cada uno «después» del anterior.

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
		"focus": &"pesca", "roam": 4, "says": [&"rod"]},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"cama"},
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER},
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

Su rutina:

<!-- código: data/rutinas/tarsa.txt -->
**`data/rutinas/tarsa.txt`**

```text
# La rutina de Tarsa, la cantera, que enseña a hacer picos y vive al oeste del
# claro. No aparece hasta que Urko te ha enseñado el hacha (ver scripts/folk.gd).
#
#     Momento:   lugar   qué-hace
#
# Mira data/rutinas/ameka.txt para lo que significa cada cosa.

Amanecer:   casa       pasear
Mediodía:   casa       quieto
Tarde:      hoguera    pasear
Noche:      casa       quieto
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
	person.say([[Toolkit.KINDS[kind]["sign"]]])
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
carpintería, con las mismas paredes y la misma entrada. Su `base` es otra porque
el dibujo es de otra altura.

La columna nueva es `stores`: el material que guarda su habitación. La casa no
guarda nada (`&""`), la carpintería madera y la cantería piedra. Recuerda que en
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
## `chimney` where smoke comes out, or nowhere; `stores` the material its
## room keeps (`Interior.ROOMS`' `store`), or nothing.
##
## Every building but the house is a shed with no front wall, so their `door`
## is not a gap in one: it is the middle of the open front, under the roof,
## where walking in is going in. `OUTSIDE` is where he comes out of every one.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY,
		"stores": &""},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": &"wood"},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": &"stone"},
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

## Dejarlo en el montón

En `main.gd`, `_storable` contesta qué material se llevaría el almacén si
pulsaras la tecla de acción ahora mismo: el que guarda, si estás junto al montón
y llevas algo de él. Si no, nada. `_act_indoors` lo pregunta primero, y dejar
algo en el montón se ve como cualquier otra entrega: se vuelve hacia el montón,
tiende los brazos (`Player.GIVE`, el gesto de pagar a un maestro) y lo que lleva
vuela hasta él con `Handover.pay`, como los materiales que le das a Urko. `pay`
lanza desde la altura de las manos (`Handover.HANDS`) en las dos puntas; aquí el
destino es el propio montón, en el suelo, y por eso se le resta `HANDS` a
`store_spot()`. Al llegar el golpe de la animación vacía en el montón lo que
llevas de eso y actualiza los contadores. Si no hay montón, lo demás sigue como
estaba: el maestro, y si no el hogar, que se enciende o, en tu casa, te acuesta.

<!-- código: scripts/main.gd _storable _act_indoors -->
**`scripts/main.gd`** (cambios)

```gdscript
func _light_hearth() -> void:
	...


## What the store here would take off you if you pressed the action key now -
## its material, with you beside its heap and some of it in the bag - or
## nothing.
func _storable() -> StringName:
	var keeps: StringName = _inside_of.row()["stores"]
	if keeps == &"" or not _bag.has_for(keeps) or not _room.at_store(_player.position):
		return &""
	return keeps


## The action key in a room: the store, if you are at it with something for it -
## what you carry of what it keeps goes onto the heap - or else whoever works
## here, if you are facing them, or the hearth.
func _act_indoors() -> void:
	var keeps := _storable()
	if keeps != &"":
		# Handed over like anything else: hands out to the heap, and what goes
		# on it flies there.
		var heap := _room.store_spot()
		_player.face(heap - _player.position)
		if not _player.act(Player.GIVE):
			return
		Handover.pay(_entities, {keeps: _bag.carried[keeps]}, _player.position,
			heap - Handover.HANDS)
		await _player.action_hit
		_bag.put_away(keeps)
		_sound.play(&"recoger")
		_show_stock(keeps)
		return
	var person := _village.ahead(true)
	if person:
		_talk(person)
		return
	# At the hearth: cold, the key lights it; burning, in your own room, you
	# lie down beside it - the same rule as outside, a fire to sleep by.
	if _room.at_hearth(_player.position):
		if not _room.lit:
			_light_hearth()
		elif _room.kind == House.HOME:
			_sleep()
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
```
<!-- /código -->

`_pay` no cambia de código, sólo de comentario: ya pagaba con `Bag.take`, y
`take` es ahora quien sabe de almacenes.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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
Acércate a la pila de troncos de la izquierda: se ilumina, y Urko no. Pulsa
**E**: se vuelve hacia la pila, tiende los brazos, los troncos vuelan hasta ella,
y el contador de la bolsa baja a cero mientras el total de arriba sigue igual. Sal y entrega madera
a cualquier obra con **E** a su lado: sale de la bolsa primero y luego de la
pila. Haz lo
mismo con piedra en la cantería cuando esté terminada.
