# 32. Los encargos

El pueblo está levantado y cada vecino tiene su oficio. En esta lección, cuando
hablas con uno que ya trabaja en lo suyo, te pide algo nuevo para su oficio que
hay que ir a buscar lejos: madera de tejo para Urko, obsidiana para Tarsa, lino
para Bruk, una caracola para Ameka, astas de ciervo para Dako, miel para Brak y
resina para Ruma. El sitio cambia cada vez, sale marcado en el mapa y en la
esquina como una misión más, y al volver se lo das. Es la excusa para recorrer
el mundo de 280×280 casillas que llevas treinta lecciones construyendo.

## Lo que se busca

`scripts/errand.gd` es otra tabla, `Errand.KINDS`: una fila por cosa que
encontrar. Cada fila tiene su nombre, las zonas donde puede aparecer (`zones`),
lo lejos que tiene que estar de donde despertaste (`far`, en casillas), el gesto
con que se coge (`acts`, una acción de `Player`), la palabra del botón (`verb`)
y lo que dice quien la quiere al pedirla (`asks`) y al recibirla (`thanks`).

Los dibujos son de PixelLab: `assets/finds.png`, una fila por hallazgo tal como
está en el mundo (casillas de 74×86, de pie sobre la misma base, `OFFSET`), y
`assets/ui/finds_icons.png`, una fila por icono (20×22). El número de un
hallazgo es su fila en las dos hojas, como el de un cultivo en `crop.png`. Ya
los copiaste en la lección 0; los dos salen de `tools/pixellab.py objects`.

- `icon` recorta el icono de un hallazgo con un `AtlasTexture`, e `icons` los
  da todos en el orden de la tabla.
- `make` crea el `Sprite2D` de un hallazgo en una casilla, desplazado como los
  props (`World.prop_offset`).
- `spot` busca dónde ponerlo: una casilla al azar de una de sus zonas, a más de
  `far` de `START`, que se pueda pisar, sin nada creciendo encima ni camino, y
  con las cuatro vecinas pisables para poder acercarse. Lo intenta `TRIES`
  veces y, si nada encaja, devuelve `NOWHERE`. Es azar a propósito: cada
  encargo está en un sitio nuevo.
- `REACH` es lo cerca que hay que estar para cogerlo, y `MISSION` (100) se suma
  al número del aldeano para dar a cada encargo un identificador de misión que
  no choque con los de los edificios, que son sus tipos de `House`.

Crea `scripts/errand.gd`:

<!-- código: scripts/errand.gd -->
**`scripts/errand.gd`**

```gdscript
class_name Errand
extends RefCounted

## What the villagers send you out for, one row per thing to find: something
## new for their trade that grows, lies or stands somewhere out in the world,
## and that is only there while someone has asked you for it.
##
## The twelfth table, and the same bargain as the others: a find is a row, and
## a villager's `errand` in `Folk.KINDS` points at one. `zones` is where it can
## turn up (`World.ZONES`), `far` the fewest cells from where you woke it can
## be, `acts` the gesture it is taken with, and `asks`/`thanks` what the one
## who wants it says. Its picture is its row of `finds.png` and its icon its
## row of `ui/finds_icons.png`, both PixelLab's (`pixellab.py objects`), so a
## kind's number is both rows, the way a crop's is its row in `crop.png`.
##
## Nothing is done with a find yet beyond handing it over: it is kept, in
## `Bag.finds_given`, for what the villagers will make of it later.

const YEW := 0
const OBSIDIAN := 1
const FLAX := 2
const SHELL := 3
const ANTLERS := 4
const HONEY := 5
const RESIN := 6

const KINDS := {
	YEW: {"name": "madera de tejo", "zones": [World.BOSQUE], "far": 30,
		"acts": Player.SWING, "verb": "Arrancar tejo",
		"asks": "En el bosque hay tejos viejos, de madera dura y roja. Tráeme un trozo y veré qué puedo hacer con ella.",
		"thanks": "¡Madera de tejo! Dura como la piedra. Con ella podré hacer cosas nuevas."},
	OBSIDIAN: {"name": "obsidiana", "zones": [World.PARAMO, World.CANTERA], "far": 30,
		"acts": Player.PICK, "verb": "Coger obsidiana",
		"asks": "Lejos hay una piedra negra que brilla como el agua: obsidiana. Corta más que cualquier otra. Tráeme un trozo.",
		"thanks": "¡Obsidiana! Mira cómo brilla. Con esto podré tallar cosas nuevas."},
	FLAX: {"name": "lino", "zones": [World.MARISMA, World.CIENAGA], "far": 30,
		"acts": Player.PICK, "verb": "Arrancar lino",
		"asks": "En la marisma crece el lino, de flor azul. Con sus tallos se hacen cuerdas. Tráeme un manojo.",
		"thanks": "¡Lino! Con sus fibras haremos cuerdas y telas."},
	SHELL: {"name": "caracola", "zones": [World.PLAYA], "far": 30,
		"acts": Player.PICK, "verb": "Coger caracola",
		"asks": "Junto al mar, en la playa, el agua deja caracolas grandes. Tráeme una.",
		"thanks": "¡Una caracola! Soplando en ella se oye desde lejos."},
	ANTLERS: {"name": "astas de ciervo", "zones": [World.BOSQUE, World.LLANADA], "far": 40,
		"acts": Player.PICK, "verb": "Coger astas",
		"asks": "Los ciervos dejan caer sus astas lejos de aquí. Tráeme unas: son duras y se trabajan bien.",
		"thanks": "¡Astas de ciervo! Con ellas haré puntas y punzones."},
	HONEY: {"name": "miel", "zones": [World.BOSQUE, World.LLANADA], "far": 30,
		"acts": Player.SWING, "verb": "Sacar miel",
		"asks": "Hay un árbol hueco con un panal de abejas salvajes. Tráeme su miel y cocinaré algo dulce.",
		"thanks": "¡Miel! Huele a flores. Con esto cocinaré cosas nuevas."},
	RESIN: {"name": "resina", "zones": [World.CUMBRES, World.BOSQUE], "far": 30,
		"acts": Player.PICK, "verb": "Coger resina",
		"asks": "Algunos pinos lloran resina dorada. Arde despacio y pega. Tráeme un poco.",
		"thanks": "¡Resina! Con ella el fuego dura más y las cosas se pegan."},
}

## The finds as they stand in the world: one row of `finds.png` a kind, every
## cell the same size and standing on the same base (`pixellab.py objects`
## prints the offset).
const SHEET := preload("res://assets/finds.png")
const CELL := Vector2(74.0, 86.0)
const OFFSET := Vector2(0.0, -43.0)
const ICONS := preload("res://assets/ui/finds_icons.png")
const ICON_CELL := Vector2(20.0, 22.0)

## How many tries at a random cell before giving up on a spot, and how close
## to him a find is reached from.
const TRIES := 4000
const REACH := 40.0

## A mission's id for an errand: past every building's kind, so the two never
## collide in the inventory's list.
const MISSION := 100


## A find's icon, cut from its row.
static func icon(kind: int) -> AtlasTexture:
	var out := AtlasTexture.new()
	out.atlas = ICONS
	out.region = Rect2(Vector2(0.0, kind * ICON_CELL.y), ICON_CELL)
	return out


## Every find's icon, in table order: what the inventory's shelf is drawn from.
static func icons() -> Array:
	return KINDS.keys().map(func(kind: int) -> AtlasTexture: return icon(kind))


## The find standing in the world, at `cell`.
static func make(kind: int, cell: Vector2i) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = SHEET
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(0.0, kind * CELL.y), CELL)
	sprite.offset = OFFSET
	sprite.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	return sprite


## Somewhere out in the world for a find of `kind`: a cell of one of its zones,
## open ground with nothing growing on it and no path, far enough from where
## you woke to be a walk, with open ground round it to stand on. Random, so
## every errand is somewhere new; `NOWHERE` if nothing fits.
static func spot(kind: int, rng: RandomNumberGenerator) -> Vector2i:
	var row: Dictionary = KINDS[kind]
	for i in TRIES:
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() < row["far"]:
			continue
		if not World.zone_at(cell) in row["zones"] or not World.walkable(cell):
			continue
		if World.prop_at(cell) != Harvestable.GONE or World.on_road(cell):
			continue
		if World.SIDES.all(func(side: Vector2i) -> bool: return World.walkable(cell + side)):
			return cell
	return NOWHERE


const NOWHERE := Vector2i(-1, -1)
```
<!-- /código -->

## Quién pide qué

En `scripts/folk.gd`, cada fila gana la columna `errand`, justo detrás del
nombre: el hallazgo de `Errand.KINDS` que esa persona te pedirá. El fichero va
entero; sustitúyelo.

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
## turn crops into dishes (`Dish.KINDS`). `looks` is whose sheet somebody is
## drawn from when it is not their own number's - a twin.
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
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": Vector2i(93, 177), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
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
	COOK: {"name": "Brak", "errand": Errand.HONEY, "looks": FARMER, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2, "says": [&"plot", &"arrow", &"full"],
		"cooks": true, "comes": &"cosecha",
		"meets": "Soy Brak, el gemelo de Bruk. ¡Has sacado tu primera cosecha! Si me ayudas a levantar una cantina, te cocino lo que siembres.",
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
## The cook, Bruk's twin - he is drawn from Bruk's sheet (`looks`) - who comes
## after your first harvest, teaches nothing and wants a cantina, where he
## cooks what you grow (`cooks`, `Dish.KINDS`).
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
	return load("res://assets/villager_%02d.png" % KINDS[who].get("looks", who))


## The same walk with what they take home from work in their arms, for the way
## back (`Villager._carry`): a PixelLab state of the same person, walked with the
## same template, in the same rows.
static func laden_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_carry.png" % KINDS[who].get("looks", who))
```
<!-- /código -->

`Bag` apunta los hallazgos que llevas (`finds`) y los que has entregado
(`finds_given`): de momento no se hace nada con ellos, pero quedan guardados
para lo que los vecinos hagan con ellos más adelante. Se guardan con la
partida y se leen con `.get`, porque una partida anterior no los tiene.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
var dishes := {}
## Errand kind -> how many found and carried, and how many handed over: what the
## villagers keep of what you brought them, for what they will make of it.
var finds := {}
var finds_given := {}


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given}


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
```
<!-- /código -->

## Pedir, buscar y entregar

En `scripts/main.gd`, `_errands` apunta el encargo de cada aldeano: qué
hallazgo (`find`), en qué casilla (`cell`) y si ya lo tienes (`found`).
`_errand_done` guarda cuándo se terminó el último de cada uno, en tiempo del
reloj, que es lo que los espacia. `_finds` son los `Sprite2D` que están en el
mundo esperando a que los cojas, y `_rng` el generador con que `Errand.spot`
elige sitio.

`_talk` pregunta dos cosas antes que nada: si vuelves con lo que esa persona
quería (`_deliver`) y, si no, si tiene un encargo para ti (`_errand_due`). Toca
uno cuando la fila tiene `errand`, la persona ya trabaja en lo suyo
(`Village.works`), no hay ya un encargo suyo en marcha y ha pasado un día
(`Clock.DAY`) desde el último. Nunca dentro de su taller: allí te hace cosas, y
la primera vez te lo enseña.

- `_send_on_errand` busca sitio con `Errand.spot`; si no hay ninguno, la persona
  dice lo de siempre. Si lo hay, apunta el encargo, pone el hallazgo en el mundo
  (`_place_find`), lo sigue en el HUD (`_tracking`) y la persona dice su `asks`
  con el icono, una flecha y el mapa.
- `_place_find` crea el hallazgo en su casilla y lo mete en `Entities`, con el
  jugador delante (`_stand_in_front`).
- `_find_at_hand` dice de quién es el hallazgo que tienes al alcance
  (`Errand.REACH`), y `_pick_find` lo coge con su gesto: al llegar el golpe
  desaparece del mundo, entra en la bolsa y el encargo pasa a ser llevárselo a
  quien lo quería. Lo dice en voz alta.
- `_deliver` es la entrega: la bolsa queda arreglada antes de que se vea nada,
  como en `_exchange`; luego tiende los brazos, el icono vuela hasta la
  persona y ésta dice su `thanks`.

<!-- código: scripts/main.gd _errands _errand_done _finds _rng _talk _errand_due _send_on_errand _place_find _find_at_hand _pick_find _deliver -->
**`scripts/main.gd`** (cambios)

```gdscript
var _tracking := -1
## Villager -> the errand they sent you on (`Errand`): `find` its kind, `cell`
## where it is, `found` whether you have it. Saved, like when each was last
## done (`_errand_done`, clock time), which is what spaces them out.
var _errands := {}
var _errand_done := {}
## Villager -> the find standing in the world for their errand, until picked.
var _finds := {}
var _rng := RandomNumberGenerator.new()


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


func _commission(who: int, person: Villager) -> void:
	...


## Whether somebody has an errand for you: they have one in their row, they are
## settled (`Village.works`), you are not on one of theirs already, and a day
## has gone by since the last. Only out of doors: at their bench they make
## things, and the first time in, they show you round.
func _errand_due(who: int, person: Villager) -> bool:
	if not Folk.KINDS[who].has("errand") or person == _village.host:
		return false
	if not _village.works(who) or _errands.has(who):
		return false
	return not _errand_done.has(who) or _clock.now() - _errand_done[who] >= Clock.DAY


## Sends you off for their find: somewhere new each time, out in its zones,
## standing there from now on and followed on the map and the HUD.
func _send_on_errand(who: int, person: Villager) -> void:
	var kind: int = Folk.KINDS[who]["errand"]
	var cell := Errand.spot(kind, _rng)
	if cell == Errand.NOWHERE:
		person.say([Folk.telling(who)])
		return
	_errands[who] = {"find": kind, "cell": cell, "found": false}
	_place_find(who)
	_tracking = Errand.MISSION + who
	_refresh_craft()
	person.say([[KeyPad.keyed(Errand.KINDS[kind]["asks"] + " Te marco en el mapa {map} dónde está."),
		Errand.icon(kind), &"arrow", preload("res://assets/ui/icon_map.png")]])


## The find for somebody's errand, put where it is.
func _place_find(who: int) -> void:
	var errand: Dictionary = _errands[who]
	var find := Errand.make(errand["find"], errand["cell"])
	_entities.add_child(find)
	_finds[who] = find
	_stand_in_front()


## Whose find is within reach, or -1.
func _find_at_hand() -> int:
	for who: int in _finds:
		if _finds[who].position.distance_to(_player.position) < Errand.REACH:
			return who
	return -1


## Takes the find: it goes in the bag, and the errand turns into taking it home.
func _pick_find(who: int) -> void:
	var find: Sprite2D = _finds.get(who)
	var kind: int = _errands[who]["find"]
	_player.face(find.position - _player.position)
	if not _player.act(Errand.KINDS[kind]["acts"]):
		return
	await _player.action_hit
	if not _finds.has(who):
		return
	_finds[who].queue_free()
	_finds.erase(who)
	_bag.finds[kind] = _bag.finds.get(kind, 0) + 1
	_errands[who]["found"] = true
	_sound.play(&"recoger")
	_refresh_craft()
	_says.say([["¡Ya lo tengo! Se lo llevo a %s." % Folk.KINDS[who]["name"],
		Errand.icon(kind), &"arrow", &"hello"]])


## Hands the find over: it flies to them, and they say what it is good for.
## The bag is settled before anything is seen, as in `_exchange`.
func _deliver(who: int, person: Villager) -> void:
	var kind: int = _errands[who]["find"]
	_bag.finds[kind] -= 1
	if _bag.finds[kind] <= 0:
		_bag.finds.erase(kind)
	_bag.finds_given[kind] = _bag.finds_given.get(kind, 0) + 1
	_errands.erase(who)
	_errand_done[who] = _clock.now()
	_refresh_craft()
	_handing = true
	_player.still = true
	_player.face(person.position - _player.position)
	_player.act(Player.GIVE)
	var thrown := Handover.throw(_entities, Errand.icon(kind), _player.position,
		person.position, Handover.REACH)
	await thrown.landed
	_player.still = false
	_handing = false
	if is_instance_valid(person):
		person.say([[Errand.KINDS[kind]["thanks"], Errand.icon(kind)]])
```
<!-- /código -->

`_intent` ofrece coger un hallazgo que tengas al alcance justo después de
hablar con alguien, con la palabra de su fila: «Arrancar tejo», «Coger
caracola»...

<!-- código: scripts/main.gd _intent -->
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
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []
```
<!-- /código -->

Los encargos son misiones. `_missions` añade una por encargo: «Encargo de
Urko», con el paso («Busca madera de tejo en el bosque», o «Llévaselo a Urko»
cuando ya lo tienes), el icono del hallazgo y dónde ir: el hallazgo mientras no
lo tengas, y después la persona, esté cargada o donde diga su rutina
(`whereabouts`). La que se sigue se elige ahora sobre la lista de todos los
identificadores (`ids`, edificios y encargos): la que elegiste si sigue ahí; si
no, la última obra o, sin obras, el primer encargo. El mapa, la esquina y el
inventario no cambian: ya enseñaban cualquier misión con un sitio (`at`).

<!-- código: scripts/main.gd _missions -->
**`scripts/main.gd`** (cambios)

```gdscript
## What he is in the middle of, for the inventory: every building staked out
## and not finished, yours first - what it is, the stage it is on, and what that
## stage still wants against what you have of it, bag and stores. `id` is the
## building's kind, and `tracked` whether it is the one on the HUD.
func _missions() -> Array:
	var out := []
	var stock := _bag.stock()
	var open := _all.filter(func(building: House) -> bool: return not building.finished())
	var ids: Array = open.map(func(building: House) -> int: return building.kind) \
		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who)
	var follow := -1
	if _tracking in ids:
		follow = _tracking
	elif not ids.is_empty():
		follow = ids[open.size() - 1] if not open.is_empty() else ids[0]
	for building: House in open:
		var who := _owner_of(building)
		var title := "Mi casa" if who < 0 else "%s de %s" % [
			building.row()["name"].capitalize(), Folk.KINDS[who]["name"]]
		var stages := building.stages()
		var step := "Fase %d de %d: %s" % [building.next_stage() + 1, stages.size(),
			stages[building.next_stage()]["name"].to_lower()]
		var needs := []
		var wanted := building.needs()
		for resource: StringName in wanted:
			needs.append({"icon": Handover.ICONS[resource], "name": Bag.NAMES[resource],
				"have": stock.get(resource, 0), "want": wanted[resource]})
		if needs.is_empty():
			step += " - lista para construir"
		out.append({"id": building.kind, "title": title, "step": step, "needs": needs,
			"tracked": building.kind == follow,
			"at": building.position + House.PLAN.get_center()})
	# The errands: where the find is, until you have it, and then whoever wants it.
	var people := _village.whereabouts() if not _errands.is_empty() else {}
	for who: int in _errands:
		var errand: Dictionary = _errands[who]
		var kind: int = errand["find"]
		var row: Dictionary = Errand.KINDS[kind]
		var name: String = Folk.KINDS[who]["name"]
		var found: bool = errand["found"]
		var person: Villager = _village.folk.get(who)
		var at := Grid.cell_to_world(errand["cell"])
		if found:
			at = person.position if person \
				else Grid.cell_to_world(people.get(who, Folk.KINDS[who]["home"]))
		out.append({"id": Errand.MISSION + who, "title": "Encargo de %s" % name,
			"step": "Llévaselo a %s" % name if found else "Busca %s en %s" % [row["name"],
				World.ZONES[World.zone_at(errand["cell"])]["name"]],
			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": 1 if found else 0, "want": 1}],
			"tracked": Errand.MISSION + who == follow, "at": at})
	return out
```
<!-- /código -->

Y la partida guarda los encargos y cuándo se hizo el último de cada uno; al
cargarla, los hallazgos que no habías cogido vuelven a su sitio.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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

## Pruébalo

Pulsa **F5** y carga una partida en la que algún vecino tenga ya su taller, o
llega hasta ahí. Habla con él fuera: te pide su hallazgo, y en la esquina y en
el inventario aparece «Encargo de ...» con su icono. Abre el mapa (**M**): el
anillo dorado marca dónde está, o una flecha señala hacia allí. Ve, acércate:
el botón dice «Coger ...» o «Arrancar ...»; pulsa **E**, lo coge, y dice que se
lo lleva. La misión pasa a señalar a quien lo pidió. Háblale: el hallazgo vuela
hasta él y te da las gracias. Si vuelves a hablarle ese mismo día no te pide
nada; al día siguiente, otro encargo en otro sitio.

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
