# 47. Roble, obsidiana y sus montones

Dos materiales nuevos que comparten hueco en la bolsa, y almacenes que guardan varias cosas, cada una en su montón.

## Roble y obsidiana

Dos materiales nuevos. **El roble** sale de los robles: hasta ahora eran uno de
los tres dibujos del mismo árbol y daban madera como los otros; ahora lo que sale
de ellos (y de su tocón) es roble. Por ahora no lo pide nada: se cuenta y se
guarda, para lo que venga. **La obsidiana** ya estaba en el mundo, pero como
hallazgo de un encargo; pasa a ser un material, como la piedra.

Y los dos tienen una particularidad: **van en el mismo hueco de la bolsa que el
suyo**. Diez troncos son una brazada, sean del árbol que sean: madera y roble
caben diez entre los dos, y piedra y obsidiana, otros diez.

### El dibujo

El roble es un pictograma nuevo, pedido a PixelLab con los de la madera y la
piedra como referencia de estilo (ver el apéndice de arte), elegido más oscuro
que la madera para que se distingan de un vistazo. La obsidiana ya tenía su
dibujo, el icono de su encargo, y se usa ese: un material, un dibujo. Los dos
entran al final de `Bubble.GLYPHS`, y `share_icons.gd` saca de ellos
`icon_oak.png` e `icon_obsidian.png` para el marcador.

<!-- código: scripts/bubble.gd -->
**`scripts/bubble.gd`** (cambios)

```gdscript
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire", &"sleep", &"energy", &"full", &"tired",
	&"spear", &"meat", &"hello", &"bag", &"store", &"fist", &"oak", &"obsidian"]
```
<!-- /código -->

### Huecos compartidos

`Bag.SHARES` dice qué material va en el hueco de cuál. `room` es lo que cabe
todavía: `CARRY` menos todo lo que llevas de ese hueco (`load_of`), y `full` y
`add` preguntan a `room` en vez de mirar solo su material. `sharing` da todos
los del mismo hueco, en orden, para el marcador.

Una partida guardada antes de esta lección no lleva roble ni obsidiana en la
bolsa: `restore` pone lo guardado encima de los ceros en vez de sustituirlos, y
la obsidiana que llevaras como hallazgo pasa a ser material.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana"}

## Materials that go in the same part of the bag as another, and share its
## `carry`: oak with the wood, obsidian with the stone. Ten logs is an armful
## whatever tree they came off, and the bag is not a set of ten pockets.
const SHARES := {&"oak": &"wood", &"obsidian": &"stone"}


## Material -> how many on your back. Always all of them, even at nought,
## because the HUD shows all of them.
var carried := {&"wood": 0, &"oak": 0, &"stone": 0, &"obsidian": 0, &"herb": 0,
	&"fish": 0, &"meat": 0}


## Whether there is no room on your back for any more of this. Nothing (`&""`)
## always fits.
func full(resource: StringName) -> bool:
	return resource != &"" and room(resource) <= 0


## How many more of a material fit on your back: `carry` less everything
## carried that shares its part of the bag (`SHARES`).
func room(resource: StringName) -> int:
	return CARRY - load_of(resource)


## How much is carried in the part of the bag a material goes in: it and every
## material that shares it.
func load_of(resource: StringName) -> int:
	var total := 0
	for other: StringName in sharing(resource):
		total += carried[other]
	return total


## Every material in the same part of the bag as this one, itself included, in
## `carried`'s order: the HUD says the part's load after the last of them.
func sharing(resource: StringName) -> Array[StringName]:
	var part: StringName = SHARES.get(resource, resource)
	var out: Array[StringName] = []
	for other: StringName in carried:
		if SHARES.get(other, other) == part:
			out.append(other)
	return out


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] += clampi(amount, 0, room(resource))


## And back.
func restore(data: Dictionary) -> void:
	# Games saved before oak and obsidian were materials have none of them: the
	# saved bag goes over the noughts, not in place of them.
	for resource: StringName in data["carried"]:
		carried[resource] = data["carried"][resource]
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
	# Games saved before the masters' tools have none of them.
	masters = data.get("masters", {})
	# And obsidian carried as a find is the material now, as much as fits.
	if finds.has(Errand.OBSIDIAN):
		add(&"obsidian", finds[Errand.OBSIDIAN])
		finds.erase(Errand.OBSIDIAN)
```
<!-- /código -->

### Lo que da un árbol

Un roble se tala como cualquier árbol (es el mismo `TREE`), así que lo que
cambia no es el tipo sino el dibujo: una columna `gives` en las filas de `LOOKS`
del roble y de su tocón. `Harvestable.gives()` es la de su fila, o la del tipo.
La roca de obsidiana deja de dar un hallazgo y da `&"obsidian"`.

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`** (cambios)

```gdscript
## The four finds that grow in the world as well as turning up on an errand:
## a yew felled for its wood, a pine bled of its resin (and the pine it is
## until the resin is back), flax pulled up (and the stubble it leaves, which
## grows back), and an outcrop of obsidian worn away. The first three hand over
## their find (`find`) instead of a material, a little at a time; obsidian is a
## material, like the stone it shares the bag with (`Bag.SHARES`).
const YEW := 7


## Everything they differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what every hit hands over (bare-handed: the
## right tool multiplies it, `Toolkit.YIELD`), `becomes` what
## it leaves behind, `after` how long that takes to happen on its own - in the
## clock's seconds, and counted by `main.gd`, see `_regrow` - and `solid` whether
## you can walk through it.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And every one of
## them needs only one of two animations: you swing at what is standing and stoop
## for what is lying about.
##
## **A felled tree pays twice**, and that is where most of the wood in the game
## comes from: every blow hands over a log (two with the axe), and the stump it
## leaves is worth one more. Putting the bulk of it on the *tree* rather than on
## what lies about is what keeps a stray log in the grass worth picking up
## without making it the best source of timber in the world.
##
## A row with `find` hands over one of the errands' finds instead of `gives`
## (`found`), and `like` is the kind a tool takes it for - the axe fells a yew
## as it fells any tree.
##
## `looks` is which rows of `LOOKS` it can be drawn as, and the cell picks one, so
## a wood is three kinds of tree without being three kinds of thing. A felled tree
## is a stump, and its `looks` are in the same order as the tree's - broadleaf,
## pine, oak - so the same `look` that chose the tree chooses its stump: the roots
## you were looking at a moment ago, sawn off. They are not drawn apart from the
## trees but cut out of them: each tree's first frame with everything above the
## trunk cleared, and only the sawn top asked of PixelLab, so every root is the
## tree's own pixel for pixel. A pile of logs lying about is `WOOD`.
##
## `chips` is what flies off each blow - a `Puff` row - and is wood off a trunk and
## grit off a rock, because a blow you can only hear is half a blow.
##
## `solid` is only true for the two things that take several blows, and that is
## not arbitrary either: those are the two that are **drawn standing up**. You can
## see that a tree occupies space, so being stopped by it is what you expect;
## being stopped by a stone lying flat on the ground is not.
##
## `verb` is what the action button says while it is the thing the key would
## work: the word for the job, which is why a tree is felled and a log only
## picked up.
##
## `girth` is how much of it stops you, as a radius in pixels round its base: the
## trunk, not the canopy, and the foot of the rock. It used to be the whole cell
## and a margin, which made a wood a wall - two trees side by side were one long
## box you could not slip between, when what the picture shows is two trunks with
## room for a man between them. Zero for everything you walk over.
const KINDS := {
	TREE: {"verb": "Talar", "hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"wood", "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [0, 1, 2], "chips": Puff.WOOD},
	WOOD: {"verb": "Recoger", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [4], "chips": Puff.NONE},
	ORE: {"verb": "Picar", "hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"stone", "amount": 1, "becomes": STONE, "after": 0.0,
		"solid": true, "girth": 11.0, "looks": [5], "chips": Puff.STONE},
	STONE: {"verb": "Recoger", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"stone", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [6], "chips": Puff.NONE},
	BUSH: {"verb": "Recolectar", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [7], "chips": Puff.NONE},
	PICKED_BUSH: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	STUMP: {"verb": "Arrancar", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [3, 9, 10], "chips": Puff.NONE},
	YEW: {"verb": "Talar tejo", "like": TREE, "hits": 3, "energy": 5, "action": Player.SWING,
		"gives": &"", "find": Errand.YEW, "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [11], "chips": Puff.WOOD},
	RESIN: {"verb": "Sacar resina", "hits": 3, "energy": 2, "action": Player.PICK,
		"gives": &"", "find": Errand.RESIN, "amount": 1, "becomes": BLED, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [12], "chips": Puff.NONE},
	BLED: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": RESIN, "after": Clock.DAY,
		"solid": true, "girth": 7.0, "looks": [1], "chips": Puff.NONE},
	FLAX: {"verb": "Arrancar lino", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"", "find": Errand.FLAX, "amount": 2, "becomes": PICKED_FLAX, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [13], "chips": Puff.NONE},
	PICKED_FLAX: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": FLAX, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	OBSIDIAN: {"verb": "Picar obsidiana", "like": ORE, "hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"obsidian", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": true, "girth": 9.0, "looks": [14], "chips": Puff.STONE},
}


## The rows of `props.png`, from PixelLab through `pixellab.py objects`, and what
## is in each, left to right. `idle` loops for as long as it stands there, `hit`
## plays once each time it is worked, and `fall` plays once when the last blow
## lands - on top of whatever it leaves behind, so the tree goes down over its own
## stump rather than vanishing and leaving one. A row with one idle frame is a
## picture that does not move. The numbers are the ones the script prints.
##
## `gives`, on a row, is what it hands over instead of its kind's `gives`: the
## oak is a broadleaf to fell, but it is oak that comes off it, and off its stump.
##
## `worn` is how many pictures of it being worn down follow those, each a still:
## the boulder cracks, splits and crumbles a blow at a time instead of shaking
## four times and turning into stones on the fifth. They are PixelLab *states* of
## the boulder, each asked of the one before, so they stay the same rock. The
## stages are spread evenly over its `hits`, and the last blow still leaves the
## kind's remains.
##
## The stripped grass is a picture of its own, a low ring of stubble, and it does
## not move: there is nothing left on it for the wind to catch. PixelLab was
## asked for it twice - the first time it drew the whole clump again in green -
## and also for the stubble growing back, which came out as stubble shuffling in
## place and is not used: the clump springing back a day later says it well
## enough.
const LOOKS := [
	{"idle": 9, "hit": 9, "fall": 9},  # broadleaf
	{"idle": 9, "hit": 9, "fall": 9},  # pine
	{"idle": 9, "hit": 9, "fall": 9, "gives": &"oak"},  # oak
	{"idle": 1, "hit": 0, "fall": 0},  # broadleaf stump
	{"idle": 1, "hit": 0, "fall": 0},  # logs
	{"idle": 1, "hit": 9, "fall": 0, "worn": 3},  # boulder, cracked, split, crumbled
	{"idle": 1, "hit": 0, "fall": 0},  # stones
	{"idle": 9, "hit": 0, "fall": 0},  # grass in seed
	{"idle": 1, "hit": 0, "fall": 0},  # stubble
	{"idle": 1, "hit": 0, "fall": 0},  # pine stump
	{"idle": 1, "hit": 0, "fall": 0, "gives": &"oak"},  # oak stump
	{"idle": 9, "hit": 9, "fall": 9},  # yew
	{"idle": 9, "hit": 9, "fall": 0},  # pine weeping resin
	{"idle": 9, "hit": 0, "fall": 0},  # flax in flower
	{"idle": 1, "hit": 9, "fall": 0, "worn": 3},  # obsidian, cracked, split, rubble
]


## Works this prop once, and hands over this blow's share: its `amount`, times
## `times` - `Toolkit.YIELD` with the right tool in hand. Every blow pays, so a
## tree you walk away from half-felled has still given you something. False if
## there is nothing left to do here.
func hit(times := 1) -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_burst(KINDS[kind]["chips"])
	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0 and recipe.has("find"):
		found.emit(recipe["find"], recipe["amount"] * times)
	elif recipe["amount"] > 0:
		gathered.emit(gives(), recipe["amount"] * times)
	if _hits_left > 0:
		_flinch()
		return true

	var was := _row
	_become(recipe["becomes"])
	_fall(was, recipe["chips"])
	return true


## The material a blow here hands over: its look's, or else its kind's.
func gives() -> StringName:
	return LOOKS[_row].get("gives", KINDS[kind]["gives"])
```
<!-- /código -->

### La obsidiana sigue siendo un encargo

Tarsa sigue pidiéndote tres trozos de obsidiana. La columna `material` de
`Errand.KINDS` dice que ese hallazgo es un material: el encargo cuenta lo que
tienes de él (bolsa y almacenes, `_have_of`) y al entregarlo se paga como
cualquier precio. Y las herramientas de maestro de obsidiana la piden como
material, en `costs`, en vez de como hallazgo.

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
## Four of them also grow out in the world (`grows`, a `Harvestable` kind:
## the yew, the resin pine, flax and obsidian), worked like any prop for a
## few at a time; their errand places nothing, asks for `wants` of them and
## points at one of them growing. The rest are only ever the one an errand
## puts down. What is handed over is kept, in `Bag.finds_given`, and a
## master's tool is paid for out of it and then out of the bag. One of them is
## a `material` besides: obsidian is mined into the bag like stone, so its
## errand counts and hands over the material, not a find.

const YEW := 0
const OBSIDIAN := 1
const FLAX := 2
const SHELL := 3
const ANTLERS := 4
const HONEY := 5
const RESIN := 6

const KINDS := {
	YEW: {"name": "madera de tejo", "zones": [World.BOSQUE], "far": 30,
		"acts": Player.SWING, "verb": "Arrancar tejo", "grows": Harvestable.YEW, "wants": 3,
		"asks": "En el bosque quedan tejos viejos, de madera roja y dura: con ella el clan hacía sus mejores arcos. Tala uno y tráeme tres trozos.",
		"thanks": "¡Tejo! Hacía años que no tenía uno en las manos. Dura como la piedra: con ella haré cosas que ni te imaginas."},
	OBSIDIAN: {"name": "obsidiana", "zones": [World.PARAMO, World.CANTERA], "far": 30,
		"acts": Player.PICK, "verb": "Coger obsidiana", "grows": Harvestable.OBSIDIAN, "wants": 3,
		"material": &"obsidian",
		"asks": "Lejos hay rocas negras que brillan como el agua de noche: obsidiana. Corta más que cualquier piedra. Pícala y tráeme tres trozos.",
		"thanks": "¡Obsidiana! Mira cómo brilla. Mi maestra decía que es fuego del fondo de la tierra, enfriado."},
	FLAX: {"name": "lino", "zones": [World.MARISMA, World.CIENAGA], "far": 30,
		"acts": Player.PICK, "verb": "Arrancar lino", "grows": Harvestable.FLAX, "wants": 4,
		"asks": "En la marisma crece el lino, de flor azul. El clan vestía con sus fibras y trenzaba cuerdas con sus tallos. Tráeme cuatro manojos.",
		"thanks": "¡Lino! Con estas fibras tejeremos como antes. El próximo invierno nadie tiritará."},
	SHELL: {"name": "caracola", "zones": [World.PLAYA], "far": 30,
		"acts": Player.PICK, "verb": "Coger caracola",
		"asks": "En la playa, el mar deja caracolas grandes. Mi madre llamaba al clan soplando en una. ¿Me traes una?",
		"thanks": "¡Una caracola! Escucha... todavía suena a mar. Con ella llamaremos al pueblo a cenar."},
	ANTLERS: {"name": "astas de ciervo", "zones": [World.BOSQUE, World.LLANADA], "far": 40,
		"acts": Player.PICK, "verb": "Coger astas",
		"asks": "Los ciervos mudan las astas lejos de aquí, en sitios que solo ellos conocen. Encuéntrame unas: son duras y se trabajan bien.",
		"thanks": "¡Astas de ciervo! Con ellas haré puntas que no se doblan. El oso tendrá que andarse con cuidado."},
	HONEY: {"name": "miel", "zones": [World.BOSQUE, World.LLANADA], "far": 30,
		"acts": Player.SWING, "verb": "Sacar miel",
		"asks": "Hay un árbol hueco con un panal de abejas salvajes. Tráeme su miel y cenarás algo dulce como nunca has probado.",
		"thanks": "¡Miel! Huele a todas las flores del valle. Prepárate, que voy a cocinar algo que se recordará."},
	RESIN: {"name": "resina", "zones": [World.CUMBRES, World.BOSQUE], "far": 30,
		"acts": Player.PICK, "verb": "Coger resina", "grows": Harvestable.RESIN, "wants": 3,
		"asks": "Algunos pinos lloran resina dorada. Arde despacio y lo pega todo: es el secreto de una buena antorcha. Tráeme tres pellas.",
		"thanks": "¡Resina! Con esto el fuego dura más, y las cosas se quedan donde las pongo."},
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
const GROWN_TRIES := 4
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
## you woke to be a walk, with open ground round it to stand on - or, for a
## find that `grows`, one of them growing there. Random, so every errand is
## somewhere new; `NOWHERE` if nothing fits.
static func spot(kind: int, rng: RandomNumberGenerator) -> Vector2i:
	var row: Dictionary = KINDS[kind]
	# One growing is rarer than open ground, so it is given more tries.
	for i in TRIES * (GROWN_TRIES if row.has("grows") else 1):
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() < row["far"]:
			continue
		if not World.zone_at(cell) in row["zones"] \
				or not (row.has("grows") or World.walkable(cell)):
			continue
		if row.has("grows"):
			# One of them growing, with ground beside it to work it from.
			if World.prop_at(cell) == row["grows"] and World.SIDES.any(
					func(side: Vector2i) -> bool: return World.walkable(cell + side)):
				return cell
			continue
		if World.prop_at(cell) != Harvestable.GONE or World.on_road(cell):
			continue
		if World.SIDES.all(func(side: Vector2i) -> bool: return World.walkable(cell + side)):
			return cell
	return NOWHERE


const NOWHERE := Vector2i(-1, -1)
```
<!-- /código -->

<!-- código: scripts/toolkit.gd -->
**`scripts/toolkit.gd`** (cambios)

```gdscript
## The masters' tools: one better version of each teacher's tool, made at their
## bench once they have taught you the plain one. What makes them hard is the
## price: besides materials, `finds` - what the villagers' errands bring back
## from the far ends of the map (`Errand.KINDS`), counted out of what you have
## handed over (`Bag.finds_given`) - so each is several errands' worth of
## walking. A master tool replaces the plain one in its slot and never wears out
## (`Bag.masters`); what it does better is in the code that uses it, a line
## each: `MASTER_YIELD` for the axe and the pick, `MASTER_CATCH` fish for the
## rod, `MASTER_AIM` more to hit for the spear, and the plough's swing tiring you
## `MASTER_EASE` times less.
const MASTERS := {
	AXE: {"name": "Hacha de obsidiana", "costs": {&"wood": 4, &"stone": 4, &"obsidian": 1},
		"finds": {Errand.YEW: 1},
		"does": "No se rompe nunca y saca tres troncos por golpe.",
		"icon": preload("res://assets/ui/icon_axe_master.png")},
	PICK: {"name": "Pico de asta", "costs": {&"wood": 3, &"stone": 5},
		"finds": {Errand.ANTLERS: 1, Errand.YEW: 1},
		"does": "No se rompe nunca y saca tres piedras por golpe.",
		"icon": preload("res://assets/ui/icon_pick_master.png")},
	ROD: {"name": "Caña de lino", "costs": {&"wood": 3, &"herb": 3},
		"finds": {Errand.FLAX: 1, Errand.SHELL: 1},
		"does": "No se rompe nunca y saca dos peces de cada vez.",
		"icon": preload("res://assets/ui/icon_rod_master.png")},
	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4},
		"finds": {Errand.YEW: 1, Errand.FLAX: 1},
		"does": "No se rompe nunca y cansa menos al arar.",
		"icon": preload("res://assets/ui/icon_hoe_master.png")},
	SPEAR: {"name": "Lanza de obsidiana", "costs": {&"wood": 3, &"stone": 2, &"obsidian": 1},
		"finds": {Errand.ANTLERS: 1},
		"does": "No se rompe nunca y acierta mucho más.",
		"icon": preload("res://assets/ui/icon_spear_master.png")},
}
```
<!-- /código -->

### El marcador

Cada material sigue teniendo su número, pero los de un mismo hueco dicen cuánto
llevas de cada uno y, tras el último, cómo de lleno está el hueco: `7` de
madera y `3 = 10/10` de roble. Por eso `Hud.show_amount` recibe ya el texto.
Y la bolsa llena de madera hace parpadear el número del hueco, el del roble.
La obsidiana sale de la estantería de hallazgos del inventario: está con los
materiales.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=17 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="15_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="16_obsidian"]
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

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Oak"]
layout_mode = 2
texture = ExtResource("15_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Oak"]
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

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Obsidian"]
layout_mode = 2
texture = ExtResource("16_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Obsidian"]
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

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Meat"]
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

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Oak"]
layout_mode = 2
texture = ExtResource("15_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Oak"]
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

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Obsidian"]
layout_mode = 2
texture = ExtResource("16_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Obsidian"]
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

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Meat"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Seed" type="Label" parent="Panel/Box"]
layout_mode = 2
text = "Sin semillas"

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

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")
holds = 2

[node name="Do" type="PanelContainer" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -4.0
offset_top = -4.0
offset_right = -4.0
offset_bottom = -4.0
grow_horizontal = 0
grow_vertical = 0

[node name="Keys" type="BoxContainer" parent="Do"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"do"

[node name="Mini" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Map" type="Control" parent="Mini"]
layout_mode = 2
mouse_filter = 2
script = ExtResource("14_mini")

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

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _bag := {
	&"wood": $Panel/Box/Bag/Wood/Count,
	&"oak": $Panel/Box/Bag/Oak/Count,
	&"stone": $Panel/Box/Bag/Stone/Count,
	&"obsidian": $Panel/Box/Bag/Obsidian/Count,
	&"herb": $Panel/Box/Bag/Herb/Count,
	&"fish": $Panel/Box/Bag/Fish/Count,
	&"meat": $Panel/Box/Bag/Meat/Count,
}


@onready var _stored := {
	&"wood": $Panel/Box/Store/Wood/Count,
	&"oak": $Panel/Box/Store/Oak/Count,
	&"stone": $Panel/Box/Store/Stone/Count,
	&"obsidian": $Panel/Box/Store/Obsidian/Count,
	&"herb": $Panel/Box/Store/Herb/Count,
	&"fish": $Panel/Box/Store/Fish/Count,
	&"meat": $Panel/Box/Store/Meat/Count,
}


## How much of something is in the bag, as `main.gd` words it, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
func show_amount(resource: StringName, bag: String, stored: int) -> void:
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag
	if _stored[resource].text != str(stored):
		_flash(_stored[resource], GAIN)
	_stored[resource].text = str(stored)
```
<!-- /código -->

<!-- código: scenes/craft_menu.tscn -->
**`scenes/craft_menu.tscn`**

```ini
[gd_scene load_steps=13 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="13_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="14_obsidian"]

[sub_resource type="AtlasTexture" id="AtlasTexture_portrait"]
atlas = ExtResource("4_player")
region = Rect2(0, 104, 54, 52)

[node name="CraftMenu" type="CanvasLayer"]
layer = 9
process_mode = 3
script = ExtResource("1_craft")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Center" type="CenterContainer" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Panel" type="PanelContainer" parent="Center"]
layout_mode = 2

[node name="Box" type="VBoxContainer" parent="Center/Panel"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Title" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_font_sizes/font_size = 14
text = "Inventario"
horizontal_alignment = 1

[node name="Columns" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 16
alignment = 1

[node name="Who" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Cavernícola"

[node name="Portrait" type="TextureRect" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(54, 52)
layout_mode = 2
texture = SubResource("AtlasTexture_portrait")
expand_mode = 1
stretch_mode = 5

[node name="Day" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Día 1"

[node name="Energy" type="Control" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(104, 30)
layout_mode = 2
script = ExtResource("3_energy")

[node name="Bag" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Mochila"

[node name="Counters" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Wood" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
layout_mode = 2
texture = ExtResource("5_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
layout_mode = 2
text = "madera"
vertical_alignment = 1

[node name="Oak" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Oak"]
layout_mode = 2
texture = ExtResource("13_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Oak"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Oak"]
layout_mode = 2
text = "roble"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
layout_mode = 2
texture = ExtResource("6_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
layout_mode = 2
text = "piedra"
vertical_alignment = 1

[node name="Obsidian" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Obsidian"]
layout_mode = 2
texture = ExtResource("14_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Obsidian"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Obsidian"]
layout_mode = 2
text = "obsidiana"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
layout_mode = 2
texture = ExtResource("7_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
layout_mode = 2
text = "hierba"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
layout_mode = 2
text = "pescado"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Meat"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Meat"]
layout_mode = 2
text = "carne"
vertical_alignment = 1

[node name="ToolsHeading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Herramientas"

[node name="Tools" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("2_row")

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
alignment = 2

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
theme_type_variation = &"CloseButton"
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```
<!-- /código -->

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"oak": $Center/Panel/Box/Columns/Bag/Counters/Oak/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"obsidian": $Center/Panel/Box/Columns/Bag/Counters/Obsidian/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,
}


## What you carry of the errands' finds - the yew, resin and flax you
## gather, and a shell or antlers on your way to whoever asked. Not obsidian,
## which is a material and counted with them. Under him, three to a row: the
## bag's column is already the height of the screen.
func _build_finds() -> void:
	var finds := {}
	for kind: int in Errand.KINDS:
		if not Errand.KINDS[kind].has("material"):
			finds[kind] = Errand.KINDS[kind]
	_find_slots = _shelf("Hallazgos", finds, Errand.icons(),
		func(kind: int) -> String: return Errand.KINDS[kind]["name"], _who, FIND_ROW)
```
<!-- /código -->

<!-- código: scripts/handover.gd -->
**`scripts/handover.gd`** (cambios)

```gdscript
## The materials as the HUD draws them, so a log in the air is the log in the
## corner.
const ICONS := {
	&"wood": preload("res://assets/ui/icon_wood.png"),
	&"stone": preload("res://assets/ui/icon_stone.png"),
	&"herb": preload("res://assets/ui/icon_herb.png"),
	&"fish": preload("res://assets/ui/icon_fish.png"),
	&"meat": preload("res://assets/ui/icon_meat.png"),
	&"oak": preload("res://assets/ui/icon_oak.png"),
	&"obsidian": preload("res://assets/ui/icon_obsidian.png"),
}
```
<!-- /código -->

### Dónde se guardan

La carpintería guarda madera y roble, y la cantería piedra y obsidiana: una
lista en `stores`, que ya admitía varios.

<!-- código: scripts/house.gd -->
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
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"wood", &"oak"]},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone", &"obsidian"]},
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
	INVENTOR: {"name": "taller", "stages": INVENTOR_STAGES,
		"sheet": preload("res://assets/inventor.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": []},
}
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Whether you have what somebody sent you for: the find picked up, or, for
## one that grows, as many as they want of it in the bag.
func _errand_ready(who: int) -> bool:
	var errand: Dictionary = _errands[who]
	if errand.has("wants"):
		return _have_of(errand["find"]) >= errand["wants"]
	return errand["found"]


## How much of a find you have: in `Bag.finds`, or, for one that is a material
## (obsidian), everything you have of the material, bag and stores.
func _have_of(find: int) -> int:
	var material: StringName = Errand.KINDS[find].get("material", &"")
	if material != &"":
		return _bag.stock()[material]
	return _bag.finds.get(find, 0)


## Hands the find over: it flies to them, and they say what it is good for.
## The bag is settled before anything is seen, as in `_exchange`.
func _deliver(who: int, person: Villager) -> void:
	var kind: int = _errands[who]["find"]
	var many: int = _errands[who].get("wants", 1)
	var material: StringName = Errand.KINDS[kind].get("material", &"")
	if material != &"":
		_pay({material: many})
	else:
		_bag.finds[kind] -= many
		if _bag.finds[kind] <= 0:
			_bag.finds.erase(kind)
	_bag.finds_given[kind] = _bag.finds_given.get(kind, 0) + many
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


## Works the prop at `at`: a blow, a pull, a stoop, whatever it takes.
func _work(at: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return
	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != _player_cell():
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full_of_find(recipe["find"]) if recipe.has("find") else _full(prop.gives()):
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
		var gives := 1
		if helping != Toolkit.NONE:
			gives = Toolkit.MASTER_YIELD if _bag.masters.has(helping) else Toolkit.YIELD
		still.hit(gives)
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))


## The corner's two counts of a material, the bag's and the stores', from the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
## and after the last of them, how full the part is: "6", then "2 = 8/10".
func _show_stock(resource: StringName) -> void:
	var sharing := _bag.sharing(resource)
	for other: StringName in sharing:
		var bag := "%d/%d" % [_bag.carried[other], Bag.CARRY]
		if sharing.size() > 1:
			bag = str(_bag.carried[other]) if other != sharing[-1] \
				else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
		_hud.show_amount(other, bag, _bag.stored.get(other, 0))
	_player.carrying = _bag.carried
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the bag's count flashes, and he says which -
## the bag, ten of it - over his head, because the strain only says that
## something is too much, and a full bag of logs is no reason not to pick up a
## stone.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", Bag.CARRY, resource]])
	# The count that says the part is full: the last of those sharing it.
	_hud.deny_bag(_bag.sharing(resource)[-1])
	return true


## What he is in the middle of, for the inventory: every building staked out
## and not finished, yours first - what it is, the stage it is on, and what that
## stage still wants against what you have of it, bag and stores. `id` is the
## building's kind, and `tracked` whether it is the one on the maps.
func _missions() -> Array:
	var out := []
	var stock := _bag.stock()
	var open := _all.filter(func(building: House) -> bool: return not building.finished())
	var ids: Array = open.map(func(building: House) -> int: return building.kind) \
		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who) \
		+ ([Bear.MISSION] if _hunting() else []) \
		+ ([Statue.MISSION] if _gathering_bones() else [])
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
		var found := _errand_ready(who)
		var wants: int = errand.get("wants", 1)
		var person: Villager = _village.folk.get(who)
		var at := Grid.cell_to_world(errand["cell"])
		if found:
			at = person.position if person \
				else Grid.cell_to_world(people.get(who, Folk.KINDS[who]["home"]))
		out.append({"id": Errand.MISSION + who, "title": "Encargo de %s" % name,
			"step": "Llévaselo a %s" % name if found else "Busca %s en %s" % [row["name"],
				World.ZONES[World.zone_at(errand["cell"])]["name"]],
			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": mini(_have_of(kind), wants) if errand.has("wants") \
					else (1 if found else 0), "want": wants}],
			"tracked": Errand.MISSION + who == follow, "at": at})
	if _hunting():
		out.append(_bear_mission(follow == Bear.MISSION))
	if _gathering_bones():
		out.append(_statue_mission(follow == Statue.MISSION))
	return out
```
<!-- /código -->

Tala un roble (el de copa oscura y redonda): sale roble. Llena la bolsa entre
madera y roble y verás que a los diez no cabe más de ninguno.

## Almacenes de varias cosas

Desde la lección anterior la carpintería guarda madera y roble, y la cantería
piedra y obsidiana; el granero ya guardaba semilla y hierba. Pero cada almacén
pintaba **un solo montón**, tan lleno como todo lo que guardaba junto. Ahora
cada cosa tiene el suyo: el roble se apila al lado de la leña, la obsidiana
junto a los bloques y los manojos de hierba junto a los sacos de semilla, cada
uno tan lleno como esté.

### Los dibujos

Cada montón nuevo es un trozo de suelo vacío de la habitación, al lado del
montón que ya había, repintado por PixelLab (`inpaint_image_pro_flash`) con un
poco y con mucho encima. El nivel vacío es la habitación tal cual, porque ahí no
había nada. `pixellab.py stores` los pone en fila igual que los otros (ver el
apéndice de arte).

### Un montón por cosa

En `Interior.ROOMS`, `heap` sigue siendo el montón de la primera cosa que guarda
el edificio, y `piles` añade los demás: material, su dibujo y dónde va. El trozo
de suelo de cada uno pasa a ser mueble (`blocks`), para no pisar la obsidiana.
`heaps()` los da todos juntos; `fill` recibe cuánto hay de cada cosa y deja caer
solo los que cambian; y al iluminarse el almacén se iluminan también los montones
nuevos.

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
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(70, 130, 46, 28)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)}}},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)}}},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)}}},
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


## How full each heap looks, material -> an index into its picture's levels,
## and the ones they are turning from, faded out as `_settle` goes from 0 to 1.
var _level := {}


var _was := {}


## Shows each heap as full as `amounts` (material -> how many) says: bare at
## nothing, piled up from a bag's worth (`Bag.CARRY`), a little in between.
## `settle` drops what changed in, for something just put away; without it, as
## when you walk in, it is simply there.
func fill(amounts: Dictionary, settle := true) -> void:
	var was := {}
	for keeps: StringName in heaps():
		var amount: int = amounts.get(keeps, 0)
		var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.CARRY else 1)
		if level != _level.get(keeps, -1):
			was[keeps] = _level.get(keeps, -1) if settle else -1
			_level[keeps] = level
	if was.is_empty():
		return
	_was = was
	_settle = 0.0 if settle and was.values().any(func(level: int) -> bool: return level >= 0) \
		else 1.0
	if _settle < 1.0:
		create_tween().tween_property(self, "_settle", 1.0, SETTLE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queue_redraw()


## The heaps of this room, material -> its picture and where it goes: the main
## one, for the first thing its building stores, and its `piles`.
func heaps() -> Dictionary:
	if not ROOMS[kind].has("heap"):
		return {}
	var out := {(House.KINDS[kind]["stores"] as Array)[0]:
		{"art": ROOMS[kind]["heap"], "at": ROOMS[kind]["heap_at"]}}
	out.merge(ROOMS[kind].get("piles", {}))
	return out


func _draw() -> void:
	# Dark all round, so there is no world to see past the walls whatever size the
	# screen is.
	var picture: Texture2D = ROOMS[kind]["picture"]
	var room := picture.get_size()
	draw_rect(Rect2(-room * 4.0, room * 9.0), OUTSIDE)
	draw_texture(picture, Vector2.ZERO)
	var store: Rect2 = ROOMS[kind]["store"]
	var heaps := heaps()
	for keeps: StringName in heaps:
		if not _level.has(keeps):
			continue
		var heap: Texture2D = heaps[keeps]["art"]
		var at: Vector2 = heaps[keeps]["at"]
		var size := Vector2(heap.get_width() / float(HEAP_LEVELS), heap.get_height())
		var level: int = _level[keeps]
		var turning: bool = _settle < 1.0 and _was.get(keeps, -1) >= 0
		if turning:
			draw_texture_rect_region(heap, Rect2(at, size),
				Rect2(Vector2(size.x * _was[keeps], 0), size))
		var falls := DROP * (1.0 - _settle) if turning else 0.0
		draw_texture_rect_region(heap, Rect2(at + Vector2(0, -falls), size),
			Rect2(Vector2(size.x * level, 0), size), Color(1, 1, 1, _settle if turning else 1.0))
		if not store_lit:
			continue
		# Lit: the store's own corner of the main heap, and a pile whole.
		var lit := store if keeps == heaps.keys()[0] else Rect2(at, size)
		draw_texture_rect_region(heap, lit,
			Rect2(lit.position - at + Vector2(size.x * level, 0), lit.size), Harvestable.LIT)
	if heaps.is_empty() and store_lit:
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
	if lit:
		var at: Vector2 = ROOMS[kind]["hearth"] + Vector2(0, -8)
		for ring in GLOW_RINGS:
			draw_circle(at, GLOW_REACH * (1.0 - float(ring) / GLOW_RINGS), GLOW)
```
<!-- /código -->

`main.gd` le pasa lo guardado de cada cosa en vez de la suma.

<!-- código: scripts/main.gd _heap_of -->
**`scripts/main.gd`** (cambios)

```gdscript
## How much a building's store holds of each thing it keeps, for its heaps.
func _heap_of(building: House) -> Dictionary:
	var out := {}
	for keeps: StringName in building.row()["stores"]:
		out[keeps] = _bag.kept(keeps)
	return out
```
<!-- /código -->

Guarda roble en la carpintería: aparece su montón junto a la leña.
