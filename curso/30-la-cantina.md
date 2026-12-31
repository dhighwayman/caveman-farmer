# 30. La cantina

El campo da semillas, y las semillas sólo sirven para sembrar más. En esta
lección la cosecha sirve para algo más: el día que arrancas tu primera planta
madura llega Brak, el cocinero. No enseña ninguna
herramienta; quiere una cantina, y cuando la tiene te cocina lo que siembras.
Cada plato se guarda en el inventario y, al comértelo, devuelve energía en el
acto: la única manera de recuperar fuerzas sin dormir.

Lo que hace falta es casi todo cosas que ya existen con una fila más: un
aldeano en `Folk.KINDS`, un edificio en `House.KINDS`, una habitación en
`Interior.ROOMS`, un almacén con lo que guarda, y una tabla nueva, la de los
platos.

## Brak

`scripts/folk.gd` gana a Brak (`COOK`, número 24, así que su hoja es
`villager_24.png`) y dos columnas:

- `cooks`: en lugar de `teaches`. Lo que hace en su banco no es una herramienta
  sino platos (`Dish.KINDS`).
- `comes: &"cosecha"`: sale a buscarte después de tu primera cosecha, como Urko
  sale cuando terminas la casa.

Su `meets` se presenta y te pide la cantina directamente, porque no tiene nada
que enseñarte primero. `thanks`, `bench` y `heap` son las frases de siempre:
al acabar su casa, en su banco y junto a su almacén. Su `site` es la cantina,
un solar nuevo de la aldea.

El fichero cambia lo bastante para ir entero; sustitúyelo.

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
## There are seven rows, six of them teachers and the seventh a cook, and that is on purpose:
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
## little while after your house is finished, `&"cosecha"` after your first
## harvest, or `after` another teacher has taught you their tool, a little
## while after.
##
## `cooks` is the cook's instead of `teaches`: what he does at his bench is
## turn crops into dishes (`Dish.KINDS`).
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
	HUNTER: {"name": "Dako", "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"meets": "Soy Dako, cazador. Con una lanza puedes cazar conejos y ardillas, y tener carne.",
		"tells": "Acércate despacio: un animal quieto es más fácil de cazar {gather} que uno que huye.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi ahumadero. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne.",
		"bench": "Aquí te hago una lanza cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ahí cuelga la carne. Acércate con la tuya y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true}},
	COOK: {"name": "Brak", "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2, "says": [&"plot", &"arrow", &"full"],
		"cooks": true, "comes": &"cosecha",
		"meets": "Soy Brak, cocinero. ¡Has sacado tu primera cosecha! Si me ayudas a levantar una cantina, te cocino lo que siembres.",
		"tells": "Tráeme lo que coseches: con trigo, cebada, lentejas y guisantes te hago platos que te devuelven las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantina. Entra siempre que quieras: allí te cocino, y puedes guardar tu cosecha.",
		"bench": "Aquí, junto al fuego, te cocino lo que traigas. Háblame {gather} y elige un plato: comértelo te devuelve las fuerzas al momento.",
		"heap": "Y en esas vasijas puedes guardar tu cosecha. Acércate con ella y déjala {gather}: la guardada también me sirve para cocinar.",
		"builds": House.CANTINA, "site": World.VILLAGE[&"cantina"]},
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
## The hunter, who comes last of all and teaches the spear.
const HUNTER := 23
## The cook, who comes after your first harvest, teaches nothing and wants a
## cantina, where he cooks what you grow (`cooks`, `Dish.KINDS`).
const COOK := 24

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

Su rutina es la de todos, pero sin oficio: pasea por su casa, se sienta en el
corro del fuego al atardecer y se va a dormir al anochecer. Crea
`data/rutinas/brak.txt`:

<!-- código: data/rutinas/brak.txt -->
**`data/rutinas/brak.txt`**

```text
# La rutina de Brak, el cocinero. Mira data/rutinas/ameka.txt para lo que
# significa cada cosa.

Amanecer:   casa       pasear
Atardecer:  fuego      corro
Anochecer:  casa       dormir
```
<!-- /código -->

## Quién está ya en el mundo

Hasta ahora, «alguien que todavía no ha venido» era lo mismo que «un maestro
que todavía no te ha hablado»: `stream` y `whereabouts` lo preguntaban así.
Brak no es maestro, pero tampoco está en el mundo hasta que viene. Así que la
pregunta pasa a tener nombre, `about(who)` en `scripts/village.gd`: quien viene
a buscarte (tiene `comes` o `after`) no está en ninguna parte hasta que te ha
hablado (`ASKING`). Los dos sitios la usan. Y `taught` se salta a quien no
enseña nada: Brak también llega a `TAUGHT`, al terminar su cantina, y no tiene
herramienta que apuntar.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
## The people whose homes are in the live square, and nobody else.
##
## The one streamer that does not sweep the square looking for what belongs in
## it: the table says where every person in the world lives, so "who is near?"
## is one comparison per person rather than two and a half thousand cell
## lookups. They are let go the way the props are, and they come back where
## their routine has them rather than where they had wandered to - a pop nobody
## sees, because the live square reaches well past the edge of the screen.
func stream(live: Rect2i) -> void:
	for who: int in folk.keys():
		if not live.has_point(Grid.world_to_cell(folk[who].position)):
			tracks.forget(folk[who])
			folk[who].queue_free()
			folk.erase(who)
	# Where they are is where their routine has them for this part of the day,
	# not where they live: somebody who spends the afternoon at the hearth is
	# met at the hearth, already there, however long ago the afternoon began.
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if not about(who):
			continue
		var plan: Dictionary = _spot_of(who, phase)
		if folk.has(who) or not live.has_point(plan["at"]):
			continue
		var person := _spawn(who, Grid.cell_to_world(plan["at"]), room_for)
		folk[who] = person
		person.follow(plan, works(who))


func send(phase: int) -> void:
	...


## Whether somebody is anywhere yet. Whoever comes to you - every teacher, and
## the cook - is nowhere until they have, and has come once they have spoken.
func about(who: int) -> bool:
	var row: Dictionary = Folk.KINDS[who]
	return not (row.has("comes") or row.has("after")) or state(who) >= Folk.ASKING


## Where everybody about is, for the map: whoever is streamed in where they
## stand, everybody else where their routine has them now. A teacher who has
## not come yet is nowhere, as in `stream`.
func whereabouts() -> Dictionary:
	var out := {}
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if folk.has(who):
			out[who] = Grid.world_to_cell(folk[who].position)
		elif about(who):
			out[who] = _spot_of(who, phase)["at"]
	return out


## The tools somebody has shown him how to make, as a set.
func taught() -> Dictionary:
	var out := {}
	for who: int in lessons:
		if lessons[who] >= Folk.TAUGHT and Folk.KINDS[who].has("teaches"):
			out[Folk.KINDS[who]["teaches"]] = true
	return out
```
<!-- /código -->

## El solar de la cantina

En `scripts/world.gd`, `VILLAGE` gana un solar, `&"cantina"`, en el extremo este
de la fila sur: la única casa de una cuarta columna. Queda fuera del círculo del
claro, y el claro es lo que mantiene la aldea libre de árboles y rocas. Así que
`in_clearing` mira también alrededor de cada solar de la aldea
(`PLOT_CLEAR` más una casilla): un árbol no tiene nada que hacer bajo los aleros
de un edificio.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## The village: two rows of three plots either side of the square the hearth is
## in, every building facing south as PixelLab drew them. The north row looks
## onto the square - the stoneyard, your house, the carpentry - and the south
## row onto the way to the pond - the fishing hut, the smokehouse, the granary,
## and the cantina at its east end, the one building of a fourth column.
## Each teacher's `site` in `Folk.KINDS` is one of these; written out here so
## the rows are seen as rows, and the paths and the pond are laid round them.
const VILLAGE := {
	&"cantería": Vector2i(81, 171), &"casa": PLOT, &"carpintería": Vector2i(97, 171),
	&"pesquero": Vector2i(81, 186), &"ahumadero": Vector2i(89, 186),
	&"granero": Vector2i(97, 186), &"cantina": Vector2i(105, 186),
}


## Whether a cell is in the clearing round `START`.
static func in_clearing(cell: Vector2i) -> bool:
	if Vector2(cell - START).length() <= CLEARING - roll(cell, 92821) % 3:
		return true
	# And round every plot of the village, wherever the circle ends: the
	# cantina's is past it, and a tree has no business in a building's eaves.
	for plot: Vector2i in VILLAGE.values():
		var off := (cell - plot).abs()
		if maxi(off.x, off.y) <= PLOT_CLEAR + 1:
			return true
	return false
```
<!-- /código -->

El mapa (`assets/ui/map.png` y `map_detail.png`) ya está dibujado con ese
claro; si cambias los solares, vuelve a dibujarlo con `tools/draw_map.gd`
(lección 27).

## La cantina

Otra fila en `scripts/house.gd`: `CANTINA`, con sus tres etapas
(`CANTINA_STAGES`: suelo, paredes y tejado, de piedra, madera y hierba). Se
levanta sobre el mismo suelo que tu casa y tiene sus mismas paredes y su
puerta (`WALLED_IN`, `DOOR`, `INSIDE`), porque PixelLab la dibujó como un
estado de la casa acabada, pero de piedra y con una chimenea de piedra que
atraviesa el techo (`CANTINA_CHIMNEY`, por donde sale el humo). Es un dibujo
por etapa, como el granero: `assets/cantina.png` tiene el solar, el suelo de
la casa, los muros sin techo y la cantina acabada (el apéndice de arte dice
cómo se pidió). Lo que guarda es `[Bag.HARVEST]`, la cosecha.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
const CHIMNEY := Vector2(104.0, 5.0)
## The cantina's: the top of its stone stack.
const CANTINA_CHIMNEY := Vector2(92.0, 2.0)


const SMOKEHOUSE_STAGES := [
	...

## The cantina: the cook's kitchen and the pots for what you grow. It stands on
## the house's floor and has the house's walls and door - PixelLab drew it as a
## state of the finished house - but they are of stone, and a stone chimney
## goes up through its thatch: a picture a stage (`cantina.png`), the floor
## being the house's own.
const CANTINA_STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 4}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 12, &"stone": 2}, "energy": 12,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]


const SMOKEHOUSE := 5
const CANTINA := 6
```

**`scripts/house.gd`** (cambios)

```gdscript
## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): its materials - the carpentry every wood, the
## granary its farmer's herbs with the seed - or nothing.
##
## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`); the granary, a hut on stilts with a
## real doorway, has the house's walls and door. `OUTSIDE` is where he comes out
## of every one.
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
	GRANARY: {"name": "granero", "stages": GRANARY_STAGES,
		"sheet": preload("res://assets/granary.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb"]},
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
		"sheet": preload("res://assets/fishery.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"fish"]},
	SMOKEHOUSE: {"name": "ahumadero", "stages": SMOKEHOUSE_STAGES,
		"sheet": preload("res://assets/smokehouse.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"meat"]},
	CANTINA: {"name": "cantina", "stages": CANTINA_STAGES,
		"sheet": preload("res://assets/cantina.png"), "pictures": 4, "blows": 1,
		"base": 174.0, "walled": 2, "solid_after": WALLS, "walls": WALLED_IN,
		"door": DOOR, "inside": INSIDE, "chimney": CANTINA_CHIMNEY,
		"stores": [Bag.HARVEST]},
}
```
<!-- /código -->

Su habitación, en `scripts/interior.gd`, también es la de la choza por ahora:
las vasijas del fondo son el almacén (`store`), Brak espera junto a ellas
(`master`) y el hogar es donde cocina.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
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
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), baskets, a big pot and a
## quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets. The cantina is the hut's picture again, for
## now: the clay pots at the back are its store, and the hearth is where the
## cook cooks, always burning.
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
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(96, 144), "hearth": Vector2.INF},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(176, 104), "hearth": Vector2(128, 145)},
}
```
<!-- /código -->

## Los platos

`scripts/dish.gd` es la tabla nueva, `Dish.KINDS`: cuatro platos, cada uno con
su nombre, lo que cuesta en cosecha (`costs`, tipo de cultivo → cuántos) y la
energía que devuelve. El guiso de lentejas pide dos cultivos, uno de ellos el
más lento, y es el que más da: un plato se paga en días de campo.

`CROP_ICONS` e `ICONS` son los dibujos de cada cultivo cosechado (no de su
semilla, que es `Crop.draw_seeds`) y de cada plato. Son
`assets/ui/icon_crop_0.png` a `icon_crop_3.png` e `icon_dish_0.png` a
`icon_dish_3.png`, y los dibuja `tools/make_icons.py` con tres rejillas
nuevas, `SHEAF` (una gavilla, para el trigo y la cebada), `PODS` (vainas, para
las lentejas y los guisantes) y `BOWL` (un cuenco), con una paleta por cultivo
o plato. Ya los copiaste en la lección 0.

`bill`, `listed` y `signs` son las de `Bag` y `Speech` para precios en
cosecha: una línea para el banco, una frase y los dibujos de un bocadillo.

Crea `scripts/dish.gd`:

<!-- código: scripts/dish.gd -->
**`scripts/dish.gd`**

```gdscript
class_name Dish
extends RefCounted

## What the cook makes out of what you grow: a row per dish, like every other
## table. `costs` is in crops (`Crop` kind -> how many, out of `Bag.crops` and
## the cantina's pots), `energy` what eating it gives back at once, and its
## picture is `icon_dish_<kind>.png` (`tools/make_icons.py`), the number being
## the file the way a villager's is its sheet.
##
## Eating is the one way to get energy back that is not sleeping, so a dish is
## priced in days of growing: the stew wants two crops, one of them the slowest,
## and gives the most. And it gives back a part of a day, not a day: a plain
## dish an eighth of `main.gd`'s `MAX_ENERGY`, the stew a third. A furrow costs
## about 5 to till, sow and reap and its crop cooks into some 35, which is worth
## the days it took to grow - more, and a morning in the field would be a week's
## work for free, and sleeping would stop mattering.

const GACHAS := 0
const TORTA := 1
const PURE := 2
const GUISO := 3

const KINDS := {
	GACHAS: {"name": "Gachas de trigo", "costs": {Crop.TRIGO: 2}, "energy": 25},
	TORTA: {"name": "Torta de cebada", "costs": {Crop.CEBADA: 2}, "energy": 25},
	PURE: {"name": "Puré de guisantes", "costs": {Crop.GUISANTE: 2}, "energy": 35},
	GUISO: {"name": "Guiso de lentejas", "costs": {Crop.LENTEJA: 2, Crop.GUISANTE: 1},
		"energy": 70},
}

## The pictures of what you harvest (not the seed: `Crop.draw_seeds` is that),
## and of each dish, both drawn in `make_icons.py`.
const CROP_ICONS := [preload("res://assets/ui/icon_crop_0.png"),
	preload("res://assets/ui/icon_crop_1.png"), preload("res://assets/ui/icon_crop_2.png"),
	preload("res://assets/ui/icon_crop_3.png")]
const ICONS := [preload("res://assets/ui/icon_dish_0.png"),
	preload("res://assets/ui/icon_dish_1.png"), preload("res://assets/ui/icon_dish_2.png"),
	preload("res://assets/ui/icon_dish_3.png")]


## A price in crops as one line: "2 trigo + 1 guisantes".
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for crop: int in costs:
		parts.append("%d %s" % [costs[crop], Crop.KINDS[crop]["name"].to_lower()])
	return " + ".join(parts)


## Crops as they would be said: "2 trigo y 1 guisantes".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for crop: int in amounts:
		parts.append("%d %s" % [amounts[crop], Crop.KINDS[crop]["name"].to_lower()])
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]


## What a price in crops is drawn as in a balloon: a count and the crop's
## picture, the way `Speech.signs` draws materials.
static func signs(costs: Dictionary) -> Array:
	var out := []
	for crop: int in costs:
		if not out.is_empty():
			out.append(&"plus")
		if costs[crop] > 1:
			out.append(costs[crop])
		out.append(CROP_ICONS[crop])
	return out
```
<!-- /código -->

## Una casilla con un dibujo

El inventario y el banco enseñan cultivos y platos en las mismas casillas que
las herramientas. `ToolSlot` gana una forma más de llenarse, `PICTURE`: un
dibujo cualquiera (`picture`), centrado, con el número debajo como el de las
semillas.

<!-- código: scripts/tool_slot.gd -->
**`scripts/tool_slot.gd`** (cambios)

```gdscript
const SEED := 2
## Or just a picture with a count under it, set in `picture`: what you harvested
## and what you have to eat, on the inventory's shelves.
const PICTURE := 3


var holds := TOOL
var picture: Texture2D = null


func _draw() -> void:
	var top := 0.0
	if in_bar and keyed:
		top = KEY_HEIGHT
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, font.get_ascent(font_size)),
			str(key() % 10), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	var faint := 1.0 if _uses > 0 or not in_bar else GHOST
	match holds:
		HANDS:
			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			var inner := box.grow(-1.0)
			draw_texture(picture, (inner.position + (inner.size - picture.get_size()) * 0.5).round(),
				Color(1.0, 1.0, 1.0, faint))
		SEED:
			# No seed yet: an empty box, the key still over it.
			if kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
		_:
			Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint)

	if not in_bar or _uses <= 0 or holds == HANDS:
		return

	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED or holds == PICTURE:
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return

	# The wear bar, the same shape as the energy bar and for the same reason:
	# a number would make you read, where a bar you take in while walking.
	var most: int = Toolkit.KINDS[kind]["uses"]
	var left := float(_uses) / most
	var bar := Rect2(1.0, box.end.y + 1.0, WIDTH - 2.0, BAR_HEIGHT)
	draw_rect(bar, WEAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)
```
<!-- /código -->

Y `Handover.pay`, que lanza las piezas de un precio, aprende a dibujar algo que
no son materiales: `icons` dice con qué dibujo va cada clase del precio, los
materiales si no se dice otra cosa, o `Dish.CROP_ICONS` para un precio en
cosecha.

<!-- código: scripts/handover.gd -->
**`scripts/handover.gd`** (cambios)

```gdscript
## Everything a price is made of, thrown a piece at a time, and the last piece,
## so whoever is waiting knows when it has all arrived (null for nothing).
## `icons` is what each kind of the price is drawn as: the materials, unless it
## is a price in crops (`Dish.CROP_ICONS`).
static func pay(parent: Node, costs: Dictionary, from: Vector2, to: Vector2,
		delay := REACH, icons: Variant = ICONS) -> Handover:
	var last: Handover = null
	for resource: Variant in costs:
		for i in mini(costs[resource], MOST):
			last = throw(parent, icons[resource], from, to, delay)
			delay += STAGGER
	return last
```
<!-- /código -->

## La cosecha en la bolsa

`Bag` guarda tres cosas nuevas: `harvest`, la cosecha que llevas (como las
semillas, como mucho `CARRY` de cada cultivo); `harvest_store`, la que está en
las vasijas de la cantina, y `dishes`, los platos cocinados que aún no te has
comido.

- `HARVEST` es lo que guarda un almacén de cosecha, como `SEEDS` el de
  semillas, y `has_for` y `put_away` aprenden el caso: todo lo cosechado pasa
  de la bolsa a las vasijas de una vez.
- `give_harvest` mete en la bolsa lo que quepa; `all_harvest` suma bolsa y
  vasijas, que es con lo que se comprueba un plato, y `take_harvest` lo cobra,
  de la bolsa primero y de las vasijas después.
- `cook` y `eat` suman y restan un plato; al quedarse en cero se borra, como
  todo en estos diccionarios.
- `save` y `restore` los guardan. `restore` los lee con `.get`, porque una
  partida guardada antes de la cantina no los tiene.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`**

```gdscript
class_name Bag
extends RefCounted

## What you have: what is on your back, what is in the stores, the tools you have
## made, the seeds you carry, what you harvested and what you have to eat.
##
## Only the arithmetic. `main.gd` owns one and is the only thing that calls it -
## it is still the one place that spends materials, it just does the sums here -
## and it says on screen what changed, because the HUD is its to talk to. Every
## dictionary holds only what exists: an exhausted entry is erased, so `has()` is
## the question.

## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling.
const CARRY := 10

## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne"}

## What a building's store keeps when it keeps seed rather than a material
## (`House.KINDS`' `stores`): every crop's grain at once, in `seed_store`.
const SEEDS := &"seeds"
## And when it keeps what the field gives besides its seed - the cantina's pots:
## every crop at once, in `harvest_store`.
const HARVEST := &"harvest"

## Material -> how many on your back. Always all five, even at nought, because
## the HUD shows all five.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0, &"meat": 0}
## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks, the fish on the racks and the meat in the smokehouse.
var stored := {}
## Toolkit kind -> uses left, and what is in your hands: a tool, nothing
## (`Toolkit.NONE`, `0` in the quick bar), or a handful of grain (`GRAIN`).
var tools := {}
var held := Toolkit.NONE
## Seed in the hand, of whichever crop `sowing` says: the one thing held that is
## not a tool. Below `Toolkit.NONE` so it can never be a tool's number.
const GRAIN := -2
## Crop kind -> grains of it in the bag, at most `carry` of each like a
## material, and which crop the hoe is set to put in the ground. The grain *is*
## the seed: sowing spends one and harvesting hands several back. What does not
## fit goes in the granary's jars, `seed_store`, which sowing takes from too.
var seeds := {}
var seed_store := {}
var sowing := Crop.NONE
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. At most `carry` of each in the bag, like seed;
## the rest goes in the cantina's pots, `harvest_store`, which cooking takes from too.
var harvest := {}
var harvest_store := {}
## Dish kind -> how many cooked and not yet eaten.
var dishes := {}


## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out


func can_pay(costs: Dictionary) -> bool:
	return enough(stock(), costs)


func shortfall(costs: Dictionary) -> Dictionary:
	return missing(stock(), costs)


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


## Whether there is no room on your back for any more of this. Nothing (`&""`)
## always fits.
func full(resource: StringName) -> bool:
	return resource != &"" and carried.get(resource, 0) >= CARRY


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] = mini(carried[resource] + amount, CARRY)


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
	if keeps == SEEDS:
		return not seeds.is_empty()
	if keeps == HARVEST:
		return not harvest.is_empty()
	return carried.get(keeps, 0) > 0


## Empties what the bag holds of `keeps` into its store - a material, or every
## grain for the granary - and says how much went.
func put_away(keeps: StringName) -> int:
	if keeps == SEEDS:
		var grains := 0
		for kind: int in seeds:
			seed_store[kind] = seed_store.get(kind, 0) + seeds[kind]
			grains += seeds[kind]
		seeds.clear()
		return grains
	if keeps == HARVEST:
		var gathered := 0
		for kind: int in harvest:
			harvest_store[kind] = harvest_store.get(kind, 0) + harvest[kind]
			gathered += harvest[kind]
		harvest.clear()
		return gathered
	var amount: int = carried[keeps]
	carried[keeps] = 0
	if amount > 0:
		stored[keeps] = stored.get(keeps, 0) + amount
	return amount


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func helping(prop_kind: int) -> int:
	if tools.get(held, 0) <= 0:
		return Toolkit.NONE
	return held if Toolkit.KINDS[held]["helps"] == prop_kind else Toolkit.NONE


## A new one, or one as good as new: making one you already carry renews it,
## because two axes of different wear in the same hands is not a choice worth
## having. Straight into empty hands.
func make(kind: int) -> void:
	tools[kind] = Toolkit.KINDS[kind]["uses"]
	if held == Toolkit.NONE:
		held = kind


## Uses a tool up by one job, and drops it when there is nothing left of it.
func wear(kind: int) -> void:
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE


## Every grain you have of a crop, in the bag and the granary together: what
## sowing can spend.
func seeds_of(kind: int) -> int:
	return seeds.get(kind, 0) + seed_store.get(kind, 0)


## Crop -> every grain of it you have, only the crops you have any of.
func all_seeds() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			out[kind] = seeds_of(kind)
	return out


## Takes one grain, out of the bag first and the granary after, and forgets the
## crop entirely when that was the last one.
func take_seed(kind: int) -> void:
	var from := seeds if seeds.has(kind) else seed_store
	from[kind] -= 1
	if from[kind] <= 0:
		from.erase(kind)
	if seeds_of(kind) <= 0:
		sowing = first_seed()
	# The last grain of everything sown: the hand is empty.
	if sowing == Crop.NONE and held == GRAIN:
		held = Toolkit.NONE


## Into the bag, as much as fits. The first seed you ever see is the one the hoe
## is set to, so that finding one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room: int = CARRY - seeds.get(kind, 0)
	if room > 0:
		seeds[kind] = seeds.get(kind, 0) + mini(amount, room)
	if sowing == Crop.NONE:
		sowing = kind


## Whether there is no room on your back for any more of this crop's grain.
func seeds_full(kind: int) -> bool:
	return seeds.get(kind, 0) >= CARRY


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func first_seed() -> int:
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			return kind
	return Crop.NONE


## Into the bag, as much of a harvest as fits.
func give_harvest(kind: int, amount: int) -> void:
	var room: int = CARRY - harvest.get(kind, 0)
	if room > 0:
		harvest[kind] = harvest.get(kind, 0) + mini(amount, room)


## Every crop you have, the bag and the cantina's pots together: what the cook
## checks a dish against.
func all_harvest() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		var have: int = harvest.get(kind, 0) + harvest_store.get(kind, 0)
		if have > 0:
			out[kind] = have
	return out


## Pays a dish's price in crops, out of the bag first and the pots after.
## Check `enough(all_harvest(), costs)` first.
func take_harvest(costs: Dictionary) -> void:
	for kind: int in costs:
		var rest: int = costs[kind]
		for from: Dictionary in [harvest, harvest_store]:
			var taken := mini(rest, from.get(kind, 0))
			rest -= taken
			if taken > 0:
				from[kind] -= taken
				if from[kind] <= 0:
					from.erase(kind)


## One more of a dish, cooked.
func cook(kind: int) -> void:
	dishes[kind] = dishes.get(kind, 0) + 1


## One fewer, eaten.
func eat(kind: int) -> void:
	dishes[kind] -= 1
	if dishes[kind] <= 0:
		dishes.erase(kind)


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes}


## And back.
func restore(data: Dictionary) -> void:
	carried = data["carried"]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	seed_store = data["seed_store"]
	sowing = data["sowing"]
	# Games saved before the cantina have no harvest in them: nothing yet.
	harvest = data.get("harvest", {})
	harvest_store = data.get("harvest_store", {})
	dishes = data.get("dishes", {})


# --------------------------------------------------------------------------
# Prices, for anything that has one
# --------------------------------------------------------------------------

## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], NAMES[resource]])
	return " + ".join(parts)


## Whether some amounts are enough for a bill. Lives here rather than in each of
## the places that ask, so a greyed-out button and the refusal behind it can
## never disagree.
static func enough(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## What some amounts are short of a bill: resource -> how many more, only the
## ones that are short. Empty is "you can pay", which is `enough` said the other
## way round, and the two are written next to each other so they cannot come
## apart.
static func missing(carried: Dictionary, costs: Dictionary) -> Dictionary:
	var missing := {}
	for resource in costs:
		var short: int = costs[resource] - carried.get(resource, 0)
		if short > 0:
			missing[resource] = short
	return missing


## A shortfall as one line of Spanish: "Falta 1 madera", "Faltan 2 madera y 1
## piedra". Plural on the verb when more than one thing is missing in all, which
## is how anybody would say it.
static func lacking(missing: Dictionary) -> String:
	var total := 0
	for resource in missing:
		total += missing[resource]
	return ("Faltan " if total > 1 else "Falta ") + listed(missing)


## Amounts as they would be said: "1 madera", "1 madera y 2 piedra", "2 madera,
## 1 piedra y 1 hierba".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], NAMES[resource]])
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]
```
<!-- /código -->

## El banco del cocinero

El banco de Brak es la misma pantalla que la de los maestros, con platos en vez
de una herramienta. En `scripts/bench.gd`, `open` recibe además la cosecha
(`harvest`) y apunta si quien está en el banco cocina (`_cooks`); entonces hay
una fila por plato de `Dish.KINDS`, con su dibujo (`ToolSlot.PICTURE`), su
nombre y la energía que da, su precio en cosecha y el botón «Cocinar».
`show_state` pone en gris lo que no puedes pagar y dice lo que falta. Un plato
no se gasta, así que no hay nada que renovar.

<!-- código: scripts/bench.gd -->
**`scripts/bench.gd`**

```gdscript
class_name Bench
extends CanvasLayer

## Somebody's bench: what this one person can do for you, and nothing else.
##
## Talking to a teacher who has taught you used to open the workshop screen -
## your portrait, your bag, your seeds - with their tool somewhere in a corner
## of it. That is your inventory, and the teacher was a reason to open it rather
## than the thing on screen. So the two are apart: the inventory is yours (`I`),
## and this is theirs - their face, their name, and a row for each thing they
## make, with its price and what of it you are short.
##
## The cook's bench is the same screen with dishes on it instead of a tool
## (`Folk.KINDS`' `cooks`, `Dish.KINDS`): priced in crops, and nothing to renew.
##
## It stops the world while it is open, like the inventory, and closes itself on
## its own key or `Esc` for the same reason the inventory does: a paused node
## hears nothing, so `main.gd` can open it but not close it.

signal craft_requested(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _portrait: TextureRect = $Center/Panel/Box/Head/Portrait
@onready var _name: Label = $Center/Panel/Box/Head/Name
@onready var _rows_box: VBoxContainer = $Center/Panel/Box/Rows
@onready var _close: Button = $Center/Panel/Box/Footer/Close

## Toolkit (or Dish) kind -> [row, price label, button], for whoever is at the
## bench now, and whether it is the cook's.
var _rows := {}
var _cooks := false
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("gather") or event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("craft")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


## Opens on `who`'s bench, with what you have (`stock`), the tools you carry
## and the crops you have (`harvest`), which are what the cook's prices are in.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {}) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_name.text = row["name"]
	# Their own drawing, standing and facing you: frame 0 of the south row, on
	# a sheet of eight frames by eight headings.
	var sheet := Folk.sheet_of(who)
	var cell := sheet.get_size() / float(Player.HEADINGS)
	var face := AtlasTexture.new()
	face.atlas = sheet
	face.region = Rect2(Vector2(0.0, Player.SOUTH * cell.y), cell)
	_portrait.texture = face
	for kind: int in _rows:
		_rows[kind][0].queue_free()
	_rows.clear()
	_cooks = row.has("cooks")
	for kind: int in Dish.KINDS if _cooks else [row["teaches"]]:
		_rows[kind] = _build_row(kind)
	show_state(stock, tools, harvest)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	for kind: int in _rows:
		if not _rows[kind][2].disabled:
			_rows[kind][2].grab_focus()
			return
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## What each row costs against what you have. Greyed either because you are
## short, or because the one you carry is already as good as new: making one you
## own renews it, and renewing a new one is not a choice worth having.
func show_state(stock: Dictionary, tools: Dictionary, harvest := {}) -> void:
	for kind: int in _rows:
		if _cooks:
			var price: Dictionary = Dish.KINDS[kind]["costs"]
			var short := Bag.missing(harvest, price)
			_rows[kind][1].text = Dish.bill(price) if short.is_empty() \
				else "%s (faltan %s)" % [Dish.bill(price), Dish.listed(short)]
			_rows[kind][2].disabled = not short.is_empty()
			continue
		var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
		var missing := Bag.missing(stock, costs)
		_rows[kind][1].text = Bag.bill(costs) if missing.is_empty() \
			else "%s (%s)" % [Bag.bill(costs), Bag.lacking(missing).to_lower()]
		_rows[kind][2].disabled = not missing.is_empty() \
			or tools.get(kind, 0) >= Toolkit.KINDS[kind]["uses"]


func _build_row(kind: int) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := ToolSlot.new()
	icon.kind = kind
	if _cooks:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Dish.ICONS[kind]
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]] \
		if _cooks else Toolkit.KINDS[kind]["name"]
	var price := Label.new()
	price.modulate = COST_TONE
	text.add_child(title)
	text.add_child(price)
	row.add_child(text)
	var button := Button.new()
	button.text = "Cocinar" if _cooks else "Crear"
	button.custom_minimum_size.x = 52.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(craft_requested.emit.bind(kind))
	row.add_child(button)
	_rows_box.add_child(row)
	return [row, price, button]
```
<!-- /código -->

## El inventario: la cosecha y los platos

`scripts/craft_menu.gd` añade dos estantes a la página de la mochila, debajo de
las semillas: «Cosecha», una casilla por cultivo, y «Platos», una por plato.
`_shelf` construye un estante de casillas `PICTURE` a partir de una tabla y sus
dibujos, con el nombre en la ayuda del ratón. Pulsar un plato es comérselo, y
sale por la señal `dish_eaten`; pulsar un cultivo no hace nada, porque la
cosecha es para el cocinero. `show_state` recibe la cosecha y los platos.

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
signal mission_tracked(id: int)
## A dish clicked on the shelf: eaten, there and then.
signal dish_eaten(kind: int)


var _seed_title: Label
var _harvest_slots := {}  # Crop kind -> ToolSlot
var _dish_slots := {}  # Dish kind -> ToolSlot


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	_build_seeds()
	_build_harvest()
	_build_missions()
	_build_tabs()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}) -> void:
	_show_missions(missions)
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	# Ghosted with none of it, framed in gold when it is the one you sow: the
	# shelf says both what you can choose and what you chose, and its title says
	# the name the pictures do not.
	for kind in _seed_slots:
		_seed_slots[kind].show_tool(seeds.get(kind, 0), kind == sowing)
	_seed_title.text = "Semillas" if sowing == Crop.NONE \
		else "Semillas - %s" % Crop.KINDS[sowing]["name"]
	for kind in _harvest_slots:
		_harvest_slots[kind].show_tool(harvest.get(kind, 0), false)
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), false)


func _build_seeds() -> void:
	...


## What the field gave besides its seed, and what the cook made of it: two more
## shelves of the same boxes, a picture each and how many under it. Clicking a
## dish is eating it - the one way to get your strength back without a night's
## sleep - and clicking a crop does nothing, because a crop is for the cook.
func _build_harvest() -> void:
	_harvest_slots = _shelf("Cosecha", Crop.KINDS, Dish.CROP_ICONS,
		func(kind: int) -> String: return Crop.KINDS[kind]["name"])
	_dish_slots = _shelf("Platos (clic para comer)", Dish.KINDS, Dish.ICONS,
		func(kind: int) -> String:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]])
	for kind: int in _dish_slots:
		_dish_slots[kind].picked.connect(dish_eaten.emit)


func _shelf(title: String, table: Dictionary, pictures: Array, tip: Callable) -> Dictionary:
	var label := Label.new()
	label.text = title
	_bag.add_child(label)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	var slots := {}
	for kind: int in table:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.PICTURE
		slot.picture = pictures[kind]
		slot.kind = kind
		slot.keyed = false
		slot.tooltip_text = tip.call(kind)
		shelf.add_child(slot)
		slots[kind] = slot
	_bag.add_child(shelf)
	return slots
```
<!-- /código -->

Y un pensamiento nuevo en `scripts/thought.gd`, `comer`, la primera vez que te
cocinan algo: que se lo come desde el inventario. Señala la tecla `craft`.

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"casa": {"says": "Necesito materiales para hacerme una casa.",
		"draws": [&"wood", &"plus", &"stone", &"arrow", &"house"]},
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"], "key": &"gather", "word": "Golpear"},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"], "key": &"gather", "word": "Golpear"},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"], "key": &"gather", "word": "Entregar"},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},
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
		"draws": [&"wood", &"arrow", &"fire"], "key": &"gather", "word": "Encender"},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, me lo como desde el inventario {craft}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
}
```
<!-- /código -->

## Lo que cambia en main.gd

Cosechar da ahora dos cosas: la semilla, como antes, y la propia cosecha
(`give_harvest`), tanto de una como de otra. Y la primera vez manda a buscar al
cocinero: `_send_for_neighbours` recibe cuándo (`when`, `&"casa"` si no se dice
nada) y busca a quien tenga ese `comes`, así que la misma función sirve para
Urko al terminar la casa y para Brak al cosechar.

<!-- código: scripts/main.gd _harvest _send_for_neighbours -->
**`scripts/main.gd`** (cambios)

```gdscript
## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	# Grain goes in the bag like anything else, ten of a crop at most: a full
	# bag of it is a walk to the granary first.
	if _bag.seeds_full(crop.kind):
		if _player.act(Player.STRAIN):
			_sweat()
		_hud.deny_seed()
		# Said, or the strain is a refusal with no reason: it is the grain that is
		# full, not the crop.
		if not _says.busy():
			_says.say([["No me caben más semillas de %s en la bolsa."
				% Crop.KINDS[crop.kind]["name"].to_lower(), &"bag"]])
		return
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_sound.play(&"recoger")
	# The crop itself and its seed, as much of each: the seed to sow again, the
	# crop for the cook - who sets off to find you after the first one.
	_give_seed(still.kind, still.harvest())
	_bag.give_harvest(still.kind, still.harvest())
	_send_for_neighbours(&"cosecha")
	_refresh_craft()
	still.queue_free()


## The house is up: the old man has seen it go up, and comes round a little
## later - to the door, once he is outside.
func _send_for_neighbours(when := &"casa") -> void:
	for who: int in Folk.KINDS:
		if Folk.KINDS[who].get("comes", &"") == when and not _village.lessons.has(who):
			_village.send_for(who, NEIGHBOUR_COMES)
```
<!-- /código -->

En `_talk`, Brak no sigue el camino de los maestros. La primera vez que le
hablas, como no tiene nada que enseñar pero sí un edificio que pedir, va a
`_commission`: se funda su solar al momento (antes de las palabras, como en
`_learn`, para que una partida guardada mientras habla tenga dónde construir),
dice su `meets`, la cámara va a enseñarte el solar y te pide que le ayudes. Y
una vez acabada la cantina (`TAUGHT`, como un maestro), hablarle dentro abre su
banco, igual que a un maestro con `teaches`.

<!-- código: scripts/main.gd _talk _commission -->
**`scripts/main.gd`** (cambios)

```gdscript
## The action key on a person: they turn to you, wave, and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		_handing = true
		await get_tree().create_timer(Villager.GREETING).timeout
		_handing = false
		if not is_instance_valid(person):
			return
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([["Mi %s aún está a medias. Acércate al sitio: el cartel de la obra te dice lo que le falta." % site.row()["name"],
			&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if (row.has("teaches") or row.has("cooks")) and state >= Folk.TAUGHT \
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
	# Somebody who comes to you for a building and has nothing to teach first:
	# who they are, and straight on to the building.
	if not row.has("teaches") and row.has("builds") and state < Folk.BUILDING:
		_commission(who, person)
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([Folk.telling(who)])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(who))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)


## The cook's first words: who he is and what he wants, and the cantina is
## staked out there and then - before the words, like a teacher's building
## (`_learn`), so a game saved while he talks has somewhere to build.
func _commission(who: int, person: Villager) -> void:
	_found_site(who)
	_refresh_craft()
	person.say([[Folk.KINDS[who]["meets"], &"house", &"arrow", &"plot"]])
	await person.finished_speaking
	if not is_instance_valid(person):
		return
	await _show_site(_sites[who])
	if is_instance_valid(person):
		_ask_for_a_house(who, person)
```
<!-- /código -->

El resto:

- `_exchange` ya no recibe una herramienta sino el dibujo de lo que vuelve
  (`made`) y con qué dibujar el precio (`icons`), porque ahora también se
  intercambian cosecha por un plato. `_learn` y `_on_craft_requested` le pasan
  el dibujo de la herramienta.
- `_on_craft_requested` manda a `_cook` lo que se pide en el banco de quien
  cocina. `_cook` comprueba la cosecha con `all_harvest`, la cobra, apunta el
  plato, cierra el banco y lo enseña: la cosecha vuela a Brak y el cuenco
  vuelve. Luego piensa `comer`.
- `_eat`, conectado a `dish_eaten`, se come un plato y devuelve su energía, sin
  pasar del máximo. Si ya estás lleno no hace nada: sería tirarlo.
- `_show_round` dibuja un guiso cuando quien enseña el banco cocina, y un
  manojo de trigo para un almacén de cosecha.
- `_store` sólo lanza lo que tiene dibujo de material (`Handover.ICONS.has`), y
  al guardar cosecha refresca el inventario.
- `_refresh_craft` y `_open_bench` pasan la cosecha y los platos.
- En `_ready`, el hogar de la cantina está siempre encendido (`lit`): es donde
  cocina Brak.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	_says = Speech.new()
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says))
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
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.kind_at = _prop_kind
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_eaten.connect(_eat)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_slots.chosen.connect(_save)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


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
	await _exchange(person, costs, Toolkit.KINDS[kind]["icon"])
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


## The exchange, played out (`Handover`): he holds his hands out, what he pays
## flies to them a piece at a time, they lean in with what they made and it
## flies back into his hands. All of it has already happened in the bag; this is
## only the seeing of it, and nothing else starts until it is over. `made` is
## the picture of what comes back, and `icons` what the price is drawn as.
func _exchange(person: Villager, costs: Dictionary, made: Texture2D,
		icons: Variant = Handover.ICONS) -> void:
	_handing = true
	_player.still = true
	_player.face(person.position - _player.position)
	_player.act(Player.GIVE)
	var paid := Handover.pay(_entities, costs, _player.position, person.position,
		Handover.REACH, icons)
	if paid:
		await paid.landed
	if is_instance_valid(person):
		person.reach_out(_player.position)
		var back := Handover.throw(_entities, made, person.position, _player.position)
		# Hands out again to take it, unless they never went down.
		_player.act(Player.GIVE)
		await back.landed
	_sound.play(&"craftear")
	_show_tools()
	_player.still = false
	_handing = false


## The first time in a teacher's finished building, they show you round it:
## first themselves - what talking to them at their bench is for - and then
## the store, each lit with its key while the rest goes dark. Every step checks
## he is still in the room, because he can walk out halfway through.
func _show_round(building: House, who: int) -> void:
	if not _thought.first(StringName("dentro_%d" % building.kind)):
		return
	var row: Dictionary = Folk.KINDS[who]
	await get_tree().create_timer(ROUND_LEAD).timeout
	var host := _village.host
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	host.look_at_cell(_player_cell())
	var makes: Variant = Toolkit.KINDS[row["teaches"]]["sign"] if row.has("teaches") \
		else Dish.ICONS[Dish.GUISO]
	host.say([[KeyPad.keyed(row["bench"]), makes]])
	_hud.spotlight(&"gather", "", host.voice())
	await _hud.spot_ended
	# Talking opens the bench, which pauses everything: the store waits for it
	# to close, and for what they were saying to end.
	while get_tree().paused or (is_instance_valid(host) and host.voice().busy()):
		await get_tree().process_frame
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var signs := (building.row()["stores"] as Array).map(func(keeps: StringName) -> Variant:
		if keeps == Bag.SEEDS:
			return &"bag"
		return Dish.CROP_ICONS[Crop.TRIGO] if keeps == Bag.HARVEST else Handover.ICONS[keeps])
	host.say([[KeyPad.keyed(row["heap"])] + signs + [&"arrow", &"store"]])
	var room := _room
	_hud.spotlight(&"gather", "", host.voice(), func() -> Rect2:
		return get_viewport().get_canvas_transform() * room.store_rect())
	await _hud.spot_ended


## What you carry of what this room keeps, onto its heap - all of it at once,
## seed and herbs together in the granary. Handed over like anything else:
## hands out to the heap, and what goes on it flies there. Seed has no picture
## of its own, so only the hands.
func _store(keeps: Array) -> void:
	var heap := _room.store_spot()
	_player.face(heap - _player.position)
	if not _player.act(Player.GIVE):
		return
	var flying := {}
	for material: StringName in keeps:
		if Handover.ICONS.has(material):
			flying[material] = _bag.carried[material]
	if not flying.is_empty():
		Handover.pay(_entities, flying, _player.position, heap - Handover.HANDS)
	await _player.action_hit
	_sound.play(&"recoger")
	for material: StringName in keeps:
		_bag.put_away(material)
		if material == Bag.SEEDS:
			_show_seeds()
		elif material == Bag.HARVEST:
			_refresh_craft()
		else:
			_show_stock(material)


func _on_craft_requested(kind: int) -> void:
	if _maker >= 0 and Folk.KINDS[_maker].has("cooks"):
		_cook(kind)
		return
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if _maker < 0 or Folk.KINDS[_maker]["teaches"] != kind \
			or not _bag.can_pay(Toolkit.KINDS[kind]["costs"]):
		return
	_pay(Toolkit.KINDS[kind]["costs"])
	# One you already carry comes back as good as new, and a first one goes
	# straight into empty hands, ready to use (`Bag.make`).
	_bag.make(kind)
	_refresh_craft()
	# Made by somebody, so handed over by them: the screen closes on it and you
	# watch it change hands.
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		_exchange(maker, Toolkit.KINDS[kind]["costs"], Toolkit.KINDS[kind]["icon"])
	else:
		_sound.play(&"craftear")
		_show_tools()


## The cook makes a dish: the crops are paid out of the bag and the pots, and
## the bowl comes back across the room like a tool from a teacher.
func _cook(kind: int) -> void:
	var costs: Dictionary = Dish.KINDS[kind]["costs"]
	if not Bag.enough(_bag.all_harvest(), costs):
		return
	_bag.take_harvest(costs)
	_bag.cook(kind)
	_refresh_craft()
	var cook: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if cook:
		await _exchange(cook, costs, Dish.ICONS[kind], Dish.CROP_ICONS)
	_thought.think(&"comer")


## Eats a dish, from the inventory: its energy back at once, as far as full.
## Not when he is full already - that would be throwing it away.
func _eat(kind: int) -> void:
	if not _bag.dishes.has(kind) or _energy >= MAX_ENERGY:
		return
	_bag.eat(kind)
	_energy = mini(_energy + Dish.KINDS[kind]["energy"], MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_sound.play(&"recoger")
	_refresh_craft()


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.all_harvest(), _bag.dishes)
	_hud.show_mission(_tracked_mission(missions))


## Opens `who`'s bench: what they make, and nothing of yours but what it costs.
## A tool is made with the one who knows how - the axe at Urko's bench, the rod
## with Ameka - so there is no making anything from the inventory.
func _open_bench(who: int) -> void:
	_maker = who
	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest())
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y carga una partida en la que ya tengas la azada, o llega hasta
ella. Siembra, espera a que algo madure y cosecha: además de las semillas, en
el inventario (**I**) aparece el cultivo en el estante «Cosecha». Unos segundos
después, Brak aparece por un lado de la pantalla y viene a tu puerta. Háblale:
se presenta, la cámara va a enseñarte el solar de la cantina, al este del
granero, y te pide que le ayudes a levantarla.

Levántala como cualquier otro edificio. Al acabar, Brak viene a darte las
gracias. Entra: te habla de su banco y de sus vasijas, con la tecla señalada.
Junto a las vasijas, **E** guarda toda la cosecha que lleves. Háblale a Brak:
su banco tiene los cuatro platos, con lo que cuesta cada uno y lo que te falta.
Cocina uno: la cosecha vuela hacia él y el cuenco vuelve, y piensa que se lo
comerá desde el inventario. Cansa al cavernícola, abre el inventario y pulsa el
plato: la barra de energía sube al momento.

## Lo que queda

Una lección más: los aldeanos, ya asentados, te mandarán lejos a buscar cosas
nuevas para su oficio.
