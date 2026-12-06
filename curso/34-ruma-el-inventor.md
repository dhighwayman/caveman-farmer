# 34. Ruma, el inventor

Ruma enseña a hacer hogueras donde le encuentres, y es el único maestro que no
tiene casa. En esta lección se la ganamos: después de enseñarte la hoguera te
pide un taller, y en su banco, además de hogueras, hace **obras**: vallas,
carteles y bancos. No son herramientas. Se llevan en el inventario y se ponen
en el mundo donde quieras.

## El taller

Es una fila más en cada tabla de siempre:

- `House.INVENTOR`, con sus tres etapas (`INVENTOR_STAGES`) y la hoja
  `inventor.png`: el solar y tres dibujos, uno por etapa, como el granero.
  Son estados de PixelLab del granero (el mismo lienzo y la misma cabaña
  sobre pilotes), con una rueda, un cartel y un trozo de valla delante.
- Un solar nuevo en `World.VILLAGE`, `&"taller"`, al oeste de la cantería.
  El hueco del este de esa fila es por donde sale el camino del norte.
- Una habitación en `Interior.ROOMS`: el banco con la rueda, los palos, los
  troncos, las cuerdas y los cestos. No guarda nada (`store` vacío) y Ruma
  está en su banco.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
const CANTINA_STAGES := [
	...

## Ruma's workshop, where the inventor makes what is not a tool: a hut on
## stilts like the granary, a picture a stage.
const INVENTOR_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 4}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 8, &"herb": 6}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]


const CANTINA := 6
const INVENTOR := 7
```

**`scripts/house.gd`** (cambios)

```gdscript
## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): a material or two - the granary takes its
## farmer's herbs with the seed - or nothing.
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
	CANTINA: {"name": "cantina", "stages": CANTINA_STAGES, "sheet": SHEET,
		"pictures": PICTURES, "blows": BLOWS, "base": BASE, "walled": WALLED,
		"solid_after": WALLS, "walls": WALLED_IN, "door": DOOR, "inside": INSIDE,
		"chimney": CHIMNEY, "stores": [Bag.HARVEST]},
	INVENTOR: {"name": "taller", "stages": INVENTOR_STAGES,
		"sheet": preload("res://assets/inventor.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": []},
}
```
<!-- /código -->

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## The village: two rows of three plots either side of the square the hearth is
## in, every building facing south as PixelLab drew them. The north row looks
## onto the square - the stoneyard, your house, the carpentry - and the south
## row onto the way to the pond - the fishing hut, the smokehouse, the granary,
## and the cantina at its east end, the one building of a fourth column. Ruma's
## workshop is the north row's fourth, at its west end: the east one is where
## the north road leaves.
## Each teacher's `site` in `Folk.KINDS` is one of these; written out here so
## the rows are seen as rows, and the paths and the pond are laid round them.
const VILLAGE := {
	&"cantería": Vector2i(81, 171), &"casa": PLOT, &"carpintería": Vector2i(97, 171),
	&"pesquero": Vector2i(81, 186), &"ahumadero": Vector2i(89, 186),
	&"granero": Vector2i(97, 186), &"cantina": Vector2i(105, 186),
	&"taller": Vector2i(73, 171),
}
```
<!-- /código -->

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
## cook cooks, always burning. Ruma's workshop: the workbench with a wheel on
## it, the pile of poles, the logs and a stool, the coils of rope and the
## baskets of pegs; it keeps nothing, and he stands at his bench.
##
## A store's heap is drawn as full as it is: `heap` is that corner of the
## picture at each of `HEAP_LEVELS` - bare, a little, piled up - side by side
## (`pixellab.py stores`), laid over the picture at `heap_at`. The bare and
## the little are PixelLab inpaintings of the corner, because the room was
## painted with its store full (the cantina's with its pots bare).
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76)},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36)},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36)},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/fishery_store.png"), "heap_at": Vector2(8, 92)},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(96, 144), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/smokehouse_store.png"), "heap_at": Vector2(56, 32)},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(176, 104), "hearth": Vector2(128, 145),
		"heap": preload("res://assets/interior/cantina_store.png"), "heap_at": Vector2(128, 28)},
	House.INVENTOR: {"picture": preload("res://assets/interior/inventor.png"),
		"blocks": [Rect2(88, 52, 64, 22), Rect2(20, 60, 52, 38), Rect2(198, 56, 42, 22),
			Rect2(218, 84, 20, 12), Rect2(22, 124, 24, 46), Rect2(218, 118, 22, 40)],
		"store": Rect2(), "master": Vector2(120, 96), "hearth": Vector2.INF},
}
```
<!-- /código -->

En `Folk.KINDS`, Ruma vive ahora en el umbral de su solar y gana las columnas
de los que construyen (`builds`, `site`, `thanks`, `bench`) y una nueva,
`invents`, que dice que en su banco también hay obras. No tiene frase `heap`,
porque no tiene almacén.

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
## `errand` is what they send you out for once they are settled (`Errand.KINDS`):
## something new for their trade, somewhere out in the world.
##
## `cooks` is the cook's instead of `teaches`: what he does at his bench is
## turn crops into dishes (`Dish.KINDS`).

## `invents` is the inventor's, besides his tool: at his bench he also makes
## the things you set down yourself (`Work.KINDS`).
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
	FISHER: {"name": "Ameka", "errand": Errand.SHELL, "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"meets": "Soy Ameka. En el agua hay peces, y con una caña puedes sacarlos. Yo sé hacerlas.",
		"tells": "Los peces se mueven: si dejan de picar, prueba más allá en la orilla.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi pesquero. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado.",
		"bench": "Aquí te hago una caña cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas rejillas puedes dejar tu pescado. Acércate con él y déjalo {gather}: lo guardado lo puedes gastar en cualquier sitio.",
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},
	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"meets": "Soy Bruk. Con una azada abres surcos en la tierra y puedes sembrar.",
		"tells": "Ara {gather} con la azada, siembra {gather} y espera unos días: la cosecha te da más semillas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi granero. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba.",
		"bench": "Aquí te hago una azada cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas tinajas puedes guardar tus semillas y tu hierba. Acércate y déjalas {gather}: lo guardado lo puedes sembrar o gastar en cualquier sitio.",
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"}},
	ELDER: {"name": "Urko", "errand": Errand.YEW, "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"meets": "Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.",
		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera.",
		"bench": "Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y esa pila es para tu madera. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
	MASON: {"name": "Tarsa", "errand": Errand.OBSIDIAN, "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"meets": "Soy Tarsa. Urko me ha hablado de ti. Con un pico sacarás piedra de las rocas sin dejarte las manos.",
		"tells": "Trabajo la piedra. Si necesitas otro pico, búscame en la cantería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantería. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra.",
		"bench": "Aquí te hago un pico cuando lo necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ese montón es para tu piedra. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego e invento cosas. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi taller. Entra cuando quieras: allí te hago hogueras, y te enseño a hacer vallas, carteles y bancos.",
		"bench": "En este banco invento cosas. Háblame {gather} y elige qué hacer: lo que hagas lo llevas en el inventario, y desde allí lo pones donde quieras.",
		"builds": House.INVENTOR, "site": World.VILLAGE[&"taller"], "invents": true,
		"works": {"props": [Harvestable.TREE, Harvestable.STUMP, Harvestable.WOOD],
			"chips": Puff.WOOD, "carries": &"wood"}},
	HUNTER: {"name": "Dako", "errand": Errand.ANTLERS, "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"meets": "Soy Dako, cazador. Con una lanza puedes cazar conejos y ardillas, y tener carne.",
		"tells": "Acércate despacio: un animal quieto es más fácil de cazar {gather} que uno que huye.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi ahumadero. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne.",
		"bench": "Aquí te hago una lanza cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ahí cuelga la carne. Acércate con la tuya y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true}},
	COOK: {"name": "Brak", "errand": Errand.HONEY, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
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
## wants a granary; and the fire-keeper, who teaches the fire you can carry,
## invents things and wants a workshop to make them in.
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

## Las obras

`scripts/work.gd` es la tabla y el nodo a la vez, como `Harvestable`. Cada
fila tiene su precio, si estorba (`solid`), qué dice el botón de acción a su
lado (`verb`) y su fila en `works.png`. La valla tiene dos dibujos: de lado a
lado y hacia arriba. `across` elige uno según las vallas vecinas, y así una
fila de vallas se ve como una valla.

Las obras de PixelLab son `create_map_object` de 48 píxeles, y sus iconos,
`create_image_pixen` de 24. `pixellab.py objects` los pone en fila igual que
los hallazgos.

<!-- código: scripts/work.gd -->
**`scripts/work.gd`**

```gdscript
class_name Work
extends Node2D

## Something Ruma taught you to make and you set down yourself: a fence, a sign,
## a bench. The fourteenth table, and the same bargain: a work is a row, its
## picture a row of `works.png` and its icon a row of `ui/works_icons.png`.
##
## They are made at Ruma's bench once his workshop is up, carried (`Bag.works`)
## and put down from the inventory - picked off its shelf, they are in your
## hands, and the action key sets one on the cell you face. With the axe in your
## hands it takes one down again, back into the bag.
##
## `costs` is what making one takes, `solid` whether it stops you, `verb` what
## the action key says beside one (nothing for a fence, which only stands
## there), and `row` its picture. A fence has two: across, and running up the
## screen, chosen by its neighbours (`across`), so a line of them is a line.

const FENCE := 0
const SIGN := 1
const BENCH := 2

const KINDS := {
	FENCE: {"name": "Valla", "costs": {&"wood": 2}, "solid": true, "verb": "", "row": 0},
	SIGN: {"name": "Cartel", "costs": {&"wood": 2, &"stone": 1}, "solid": true,
		"verb": "Leer", "row": 2},
	BENCH: {"name": "Banco", "costs": {&"wood": 4, &"stone": 1}, "solid": true,
		"verb": "Descansar", "row": 3},
}

## A bench's rest: what sitting on one gives back, and the time it takes - a
## moment of the day, so it is a rest and not a night.
const REST := 25

## A work's row on a bench, past every tool's number, so the two never collide
## in the bench's rows.
const ROW := 100

## The pictures, every cell the same size and standing on the same base
## (`pixellab.py objects` prints the offset), and the icons.
const SHEET := preload("res://assets/works.png")
const CELL := Vector2(42.0, 42.0)
const OFFSET := Vector2(0.0, -21.0)
const ICONS := preload("res://assets/ui/works_icons.png")
const ICON_CELL := Vector2(18.0, 20.0)
## Where in its cell it stands - its foot, low in the cell, the way a prop's is -
## and how much of the cell a solid one stops: a low box along that foot.
const STANDS := Vector2(0.0, 12.0)
const FOOT := Rect2(-14.0, -8.0, 28.0, 10.0)

var kind := FENCE
var cell := Vector2i.ZERO
## For a fence: whether it runs across the screen (the default) or up it.
var across := true:
	set(value):
		across = value
		if _sprite:
			_sprite.region_rect = _region()

var _sprite: Sprite2D


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET
	_sprite.region_enabled = true
	_sprite.region_rect = _region()
	_sprite.offset = OFFSET
	add_child(_sprite)
	if KINDS[kind]["solid"]:
		var body := StaticBody2D.new()
		body.add_child(Grid.box(FOOT))
		add_child(body)


func _region() -> Rect2:
	var row: int = KINDS[kind]["row"] + (0 if across else 1)
	return Rect2(Vector2(0.0, row * CELL.y), CELL)


## A work's icon, cut from its row.
static func icon(of: int) -> AtlasTexture:
	var out := AtlasTexture.new()
	out.atlas = ICONS
	out.region = Rect2(Vector2(0.0, of * ICON_CELL.y), ICON_CELL)
	return out


## Every work's icon, in table order: the inventory's shelf.
static func icons() -> Array:
	return KINDS.keys().map(func(of: int) -> AtlasTexture: return icon(of))
```
<!-- /código -->

## El banco de Ruma

`Bench` enseña la herramienta de Ruma y, debajo, una fila por obra. Las filas
se guardan por número, y el número de una obra no puede chocar con el de una
herramienta, así que una obra va en `Work.ROW` más su número: la misma idea
que `Errand.MISSION` en la lista de misiones.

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
## The inventor's has his tool and, under it, the things you set down yourself
## (`invents`, `Work.KINDS`), each keyed past every tool (`Work.ROW`).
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
	var kinds: Array = Dish.KINDS.keys() if _cooks else [row["teaches"]]
	if row.has("invents"):
		kinds += Work.KINDS.keys().map(func(work: int) -> int: return Work.ROW + work)
	for kind: int in kinds:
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
		if kind >= Work.ROW:
			var price: Dictionary = Work.KINDS[kind - Work.ROW]["costs"]
			var lacking := Bag.missing(stock, price)
			_rows[kind][1].text = Bag.bill(price) if lacking.is_empty() \
				else "%s (%s)" % [Bag.bill(price), Bag.lacking(lacking).to_lower()]
			_rows[kind][2].disabled = not lacking.is_empty()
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
	elif kind >= Work.ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Work.icon(kind - Work.ROW)
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	if _cooks:
		title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
	elif kind >= Work.ROW:
		title.text = Work.KINDS[kind - Work.ROW]["name"]
	else:
		title.text = Toolkit.KINDS[kind]["name"]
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

Lo hecho va a la bolsa: `Bag.works` cuenta cuántas de cada una llevas, y
`placing` es la que tienes en la mano cuando `held` es `Bag.WORK` (por debajo
de `GRAIN`, para que nunca sea el número de una herramienta).

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
var finds_given := {}
## Work kind -> how many made and not yet set down (`Work.KINDS`), and which one
## is in your hands when `held` is `WORK`.
var works := {}
var placing := Work.FENCE
## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3


func eat(kind: int) -> void:
	...


## One more work made, into the bag.
func make_work(kind: int) -> void:
	works[kind] = works.get(kind, 0) + 1


## One work set down out of the bag; out of your hands too when it was the last.
func set_down(kind: int) -> void:
	works[kind] -= 1
	if works[kind] <= 0:
		works.erase(kind)
		if held == WORK and placing == kind:
			held = Toolkit.NONE


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing}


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
	finds = data.get("finds", {})
	finds_given = data.get("finds_given", {})
	# Games saved before Ruma's workshop have made nothing of his.
	works = data.get("works", {})
	placing = data.get("placing", Work.FENCE)
```
<!-- /código -->

El inventario gana una estantería, «Obras»: pulsar una te la pone en la mano
y cierra el inventario, para que lo siguiente que veas sea dónde va.

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
signal dish_eaten(kind: int)
## A work clicked on its shelf: taken in hand, to set down.
signal work_picked(kind: int)


var _dish_slots := {}  # Dish kind -> ToolSlot
var _work_slots := {}  # Work kind -> ToolSlot


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	_build_seeds()
	_build_harvest()
	_build_works()
	_build_missions()
	_build_tabs()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1) -> void:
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
	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)


func _build_harvest() -> void:
	...


## What Ruma taught you to make: a box each, framed in gold when it is the one
## in your hands. Clicking one takes it in hand and shuts the inventory, so the
## next thing you see is where it would go.
func _build_works() -> void:
	_work_slots = _shelf("Obras (clic para llevar)", Work.KINDS, Work.icons(),
		func(kind: int) -> String: return Work.KINDS[kind]["name"])
	for kind: int in _work_slots:
		_work_slots[kind].picked.connect(func(picked: int) -> void:
			work_picked.emit(picked)
			close())
```
<!-- /código -->

## Ponerlas, usarlas y quitarlas

En `main.gd`, `_placed` guarda las obras puestas, casilla a casilla. Son
pocas y tuyas, así que, como las hogueras, son nodos que no se van con el
streaming. Una obra puesta cierra el paso: `_walkable` dice que no, y el
`Streamer` no pone nada encima (`taken`, `untouched`).

`_intent` pregunta dos cosas nuevas. Con una obra justo delante, el hacha la
desmonta (vuelve entera a la bolsa) y si no, hace lo suyo: un cartel se lee
(«Llanada. El pueblo queda al noroeste, a 40 pasos.») y en un banco se
descansa: pasa un momento del día (`Clock.pass_phase`) y recuperas
`Work.REST` de energía. Y con una obra en la mano, la tecla de acción la pone
en la casilla de delante, si está libre (`_open_ground`). `_join_fences`
vuelve a mirar la valla y sus cuatro vecinas cada vez que se pone o se quita
una.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _fires := {}  # Vector2i -> Campfire
## What you have set down from Ruma's bench - fences, signs, benches. Few, and
## yours, so every one stays a node, like the fires; saved.
var _placed := {}  # Vector2i -> Work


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
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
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
	_craft.work_picked.connect(_take_up)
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
	# Back from an errand with what they wanted: that first. Then, out of doors,
	# a settled villager with nothing asked of you lately sends you on one.
	if _errands.has(who) and _errands[who]["found"]:
		_deliver(who, person)
		return
	if _errand_due(who, person):
		_send_on_errand(who, person)
		return
	# Taught you before he had a building to ask for - a game from before Ruma
	# had his workshop: the building now.
	if row.has("teaches") and row.has("builds") and state == Folk.TAUGHT and not site:
		_found_site(who)
		_refresh_craft()
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
		return
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([["Aún falta para mi %s. Acércate al sitio y verás qué." % site.row()["name"],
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
	# A room that keeps nothing - Ruma's - has no heap to show.
	if not row.has("heap"):
		return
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


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	if _decks.has(cell):
		return true
	if not World.walkable(cell):
		return false
	# Whatever replaced the prop cleared the way: a crop grows in open ground and
	# a floor is a floor. These are the same
	# exclusions the `Streamer`'s `taken` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell):
		return true
	# A fire is in the way, for the people who walk cell by cell as much as for
	# him; a routine that says "the hearth" means beside it.
	if _fires.has(cell) or _placed.has(cell):
		return false
	if _covered(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_streamer.props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	return not Harvestable.blocks(_prop_kind(cell))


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
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0:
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
	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead):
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


func _place_fire(cell: Vector2i) -> Campfire:
	...


## Whether a work can go down on a cell: open ground with nothing on it -
## nothing growing, nothing built, nobody standing there, not a furrow or a
## bridge. Never his own cell, or he would be standing inside a fence.
func _open_ground(cell: Vector2i) -> bool:
	if not World.walkable(cell) or cell == _player_cell() or _decks.has(cell):
		return false
	if _placed.has(cell) or _fires.has(cell) or _crops.has(cell) or _tilled.has(cell):
		return false
	if _streamer.props.has(cell) or _covered(cell) or World.on_road(cell):
		return false
	return not _village.folk.values().any(func(person: Villager) -> bool:
		return Grid.world_to_cell(person.position) == cell)


## Sets the work in your hands down on `cell`: the same crouch as a seed or a
## fire, and it is out of the bag.
func _set_down(cell: Vector2i) -> void:
	var kind := _bag.placing
	_player.face(Grid.cell_to_world(cell) - _player.position)
	if not _player.act(Player.PLANT):
		return
	await _player.action_hit
	if not _bag.works.has(kind) or not _open_ground(cell):
		return
	_bag.set_down(kind)
	_place_work(kind, cell)
	_sound.play(&"craftear")
	_show_tools()
	_refresh_craft()


## A work standing on a cell. Shared by setting one down and by loading a game.
func _place_work(kind: int, cell: Vector2i) -> Work:
	var work := Work.new()
	work.kind = kind
	work.cell = cell
	work.position = Grid.cell_to_world(cell) + Work.STANDS
	_entities.add_child(work)
	_stand_in_front()
	_placed[cell] = work
	_ground.cover([cell])
	_join_fences(cell)
	return work


## Takes a work down with the axe: back into the bag, whole.
func _take_down(cell: Vector2i) -> void:
	var work: Work = _placed.get(cell)
	if not work or not _player.act(Toolkit.KINDS[Toolkit.AXE]["acts"]):
		return
	await _player.action_hit
	if not is_instance_valid(work):
		return
	_placed.erase(cell)
	_bag.make_work(work.kind)
	var chips := Puff.of(Puff.WOOD)
	chips.position = work.position
	_entities.add_child(chips)
	work.queue_free()
	_join_fences(cell)
	_sound.play(&"recoger")
	_refresh_craft()


## A fence runs up the screen when it has a fence above or below it and none
## either side; otherwise across. Asked of it and of its four neighbours,
## whenever one goes up or comes down.
func _join_fences(cell: Vector2i) -> void:
	for at: Vector2i in [cell] + World.SIDES.map(func(side: Vector2i) -> Vector2i: return cell + side):
		var fence: Work = _placed.get(at)
		if not fence or fence.kind != Work.FENCE:
			continue
		var fenced := func(side: Vector2i) -> bool:
			var other: Work = _placed.get(at + side)
			return other != null and other.kind == Work.FENCE
		fence.across = not ((fenced.call(Vector2i.UP) or fenced.call(Vector2i.DOWN))
			and not (fenced.call(Vector2i.LEFT) or fenced.call(Vector2i.RIGHT)))


## What a work does: a sign says where you are and which way home is; a bench
## is a rest - a moment of the day goes by, and some strength comes back.
func _use_work(work: Work) -> void:
	_player.face(work.position - _player.position)
	if work.kind == Work.SIGN:
		_read_sign(work)
	elif work.kind == Work.BENCH:
		_rest(work)


func _read_sign(work: Work) -> void:
	var cell := work.cell
	var zone: String = World.ZONES[World.zone_at(cell)]["name"]
	var home := Vector2(World.START - cell)
	var line := "%s." % zone
	if home.length() > 3.0:
		line += " El pueblo queda %s, a %d pasos." % [_heading_word(home), roundi(home.length())]
	else:
		line += " Estás en el pueblo."
	_says.say([[line, &"house", &"arrow"]])


## The way a vector points, as a Spanish phrase: "al norte", "al sureste".
static func _heading_word(towards: Vector2) -> String:
	const WORDS := ["al este", "al sureste", "al sur", "al suroeste", "al oeste",
		"al noroeste", "al norte", "al noreste"]
	return WORDS[posmod(roundi(towards.angle() / (TAU / 8.0)), 8)]


func _rest(work: Work) -> void:
	if _resting or _energy >= MAX_ENERGY:
		return
	if not _player.act(Player.REST):
		return
	_resting = true
	await _player.action_hit
	await _hud.blink()
	_clock.pass_phase()
	_energy = mini(_energy + Work.REST, MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if is_instance_valid(work):
		_player.face(work.position - _player.position)


func _on_craft_requested(kind: int) -> void:
	if _maker >= 0 and Folk.KINDS[_maker].has("cooks"):
		_cook(kind)
		return
	if kind >= Work.ROW:
		_make_work(kind - Work.ROW)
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


func _cook(kind: int) -> void:
	...


## Ruma makes one of his works: paid like a tool, handed over like one, and
## into the bag (`Bag.works`) to be set down from the inventory.
func _make_work(kind: int) -> void:
	var costs: Dictionary = Work.KINDS[kind]["costs"]
	if _maker < 0 or not Folk.KINDS[_maker].has("invents") or not _bag.can_pay(costs):
		return
	_pay(costs)
	_bag.make_work(kind)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, costs, Work.icon(kind))
	_thought.think(&"obras")


## A work picked off the inventory's shelf: in your hands, to set down.
func _take_up(kind: int) -> void:
	_bag.held = Bag.WORK
	_bag.placing = kind
	_show_tools()
	_refresh_craft()


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.all_harvest(), _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1)
	_hud.show_mission(_tracked_mission(missions))


## Writes the game into the slot picked, under the name given, and says
## whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save(slot: int, title: String) -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := _bag.save()
	data.merge({
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _inside_of.position + House.OUTSIDE if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
		"errands": _errands, "errand_done": _errand_done,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = _placed[cell].kind
			return out, {}),
	})
	if not SaveGame.write(slot, data, title):
		_quit.say("No se ha podido guardar.")
		return
	_slot = slot
	_title = title
	_quit.say("Guardada en el hueco %d." % (slot + 1))


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_title = data["title"]
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	_worked = data["worked"]
	_regrows = data["regrows"]
	# The clock before the crops, because a crop's age is the clock's time since
	# it was sown.
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		_place_crop(cell, saved[0], saved[1])
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	# Games saved before Ruma's workshop have nothing of his set down.
	var placed: Dictionary = data.get("placed", {})
	for cell: Vector2i in placed:
		_place_work(placed[cell], cell)
	_restore_building(_house, data["house"])
	_thought.remember(data["said"])
	_village.lessons = data["lessons"]
	# A game saved with the house up from before the old man came for the house
	# rather than the first night in it.
	if _house.finished():
		_send_for_neighbours()
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_hud.map_seen(_seen_map)
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)
	# Games saved before the errands have none.
	_errands = data.get("errands", {})
	_errand_done = data.get("errand_done", {})
	for who: int in _errands:
		if not _errands[who]["found"]:
			_place_find(who)

	for resource in _bag.carried:
		_show_stock(resource)
	_show_stores()
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

<!-- código: scripts/clock.gd -->
**`scripts/clock.gd`** (cambios)

```gdscript
func skip_to_dawn() -> void:
	...


## A rest that is not a night: on to the start of the next moment of the day,
## said the way `_advance` says it.
func pass_phase() -> void:
	_elapsed = 0.0
	_advance()
	color = PHASES[_phase]["tint"]
```
<!-- /código -->

Y la primera vez que Ruma te hace algo, piensas cómo se usa:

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
	&"casa_hecha": {"says": "¡Ya está construida! Ahora puedo entrar en ella.",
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
	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
}
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y sigue hasta que Ruma te enseñe la hoguera: ahora te pide un
taller al oeste de la cantería. Levántalo, entra y háblale: en su banco hay
hogueras, vallas, carteles y bancos. Haz unas vallas, abre el inventario
(**I**) y pulsa la valla en «Obras». Ponte de cara a la hierba y pulsa **E**
varias veces avanzando: una valla seguida. Pon un cartel y léelo, y un banco
y descansa en él. Con el hacha en la mano, desmonta una valla: vuelve a la
bolsa.
## Fin

Eso es todo. Has construido, desde un proyecto vacío, un mundo de 280×280 casillas
que no se guarda en ningún sitio porque se calcula, un cavernícola que anda, tala,
pica, pesca, siembra, caza, come, explora y duerme junto al fuego, un pueblo de maestros que
llegan de uno en uno, un cocinero, y la casa, los talleres y los almacenes que les
levantas.

Si vas a seguir por tu cuenta, el patrón que más te va a servir es el que se ha
repetido en casi todas las lecciones, y esta última lo ha vuelto a usar: las
variantes son filas de una tabla, no ramas del código. Un cultivo, un maestro, un
plato, una zona o una herramienta nueva deberían ser una fila más. Y `main.gd` sigue
siendo el único sitio que gasta, cobra y apunta lo que has cambiado; todo lo demás
avisa hacia arriba con señales.

Para exportar el juego, recuerda añadir `data/*.txt` al filtro de inclusión de la
exportación: las rutinas y los lugares no son recursos y Godot no los incluye solo.
