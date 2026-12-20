# 49. Lino, resina y tejo

Tres hallazgos más pasan a ser materiales, como hizo la obsidiana en la lección
47. **La resina** se saca de los pinos que lloran y va en el hueco de la piedra:
piedra, obsidiana y resina caben diez entre las tres. **El lino** se arranca en
la marisma y va en el hueco de la hierba: diez entre los dos. **El tejo** era el
último de los que crecen que seguía siendo un hallazgo: lo talabas, iba a la
estantería de hallazgos y se quedaba allí hasta que alguien lo pedía. Pero un
tejo talado es madera, como un roble, así que va en el hueco de la madera:
madera, roble y tejo caben diez entre los tres. Los tres se ven en el marcador y
en la mochila junto a sus compañeros, y se gastan como cualquier material.

Siguen siendo los encargos de Ruma, Bruk y Urko: el encargo cuenta lo que
llevas (y lo que tienes guardado) y, al entregarlo, lo paga de ahí. Y las
herramientas de maestro que pedían un manojo de lino o un trozo de tejo
entregado (la caña de lino, el hacha de obsidiana, el pico de asta y el arado)
los piden ahora como material.

## El dibujo

Como con la obsidiana: el dibujo de cada uno es el icono de su encargo, copiado
a la carpeta de pictogramas (ver el apéndice de arte). Entran al final de
`Bubble.GLYPHS`, y `share_icons.gd`, que ahora los lista con los demás que salen
de los pictogramas, saca de ellos `icon_flax.png`, `icon_resin.png` e
`icon_yew.png`.

<!-- código: scripts/bubble.gd -->
**`scripts/bubble.gd`** (cambios)

```gdscript
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire", &"sleep", &"energy", &"full", &"tired",
	&"spear", &"meat", &"hello", &"bag", &"store", &"fist", &"oak", &"obsidian", &"flax", &"resin",
	&"yew"]
```
<!-- /código -->

## La bolsa

Tres materiales más en `NAMES`, en `carried` (cada uno junto al suyo, para que
el marcador los muestre juntos) y en `SHARES`. Nada más: `room`, `load_of` y
`sharing` ya sabían de partes de la bolsa con más de un material, así que la
piedra con dos compañeros funciona igual que con uno. Una partida guardada con
lino, resina o tejo como hallazgos los pasa a la bolsa al cargarla, como ya se
hacía con la obsidiana.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana",
	&"resin": "resina", &"flax": "lino", &"yew": "tejo"}


## Materials that go in the same part of the bag as another, and share its
## `carry`: oak and yew with the wood, obsidian and resin with the stone, flax
## with the herb. Ten logs is an armful whatever tree they came off, and the bag
## is not a set of ten pockets.
const SHARES := {&"oak": &"wood", &"yew": &"wood", &"obsidian": &"stone", &"resin": &"stone",
	&"flax": &"herb"}


## Material -> how many on your back. Always all of them, even at nought,
## because the HUD shows all of them.
var carried := {&"wood": 0, &"oak": 0, &"yew": 0, &"stone": 0, &"obsidian": 0,
	&"resin": 0, &"herb": 0, &"flax": 0, &"fish": 0, &"meat": 0}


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
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)
```
<!-- /código -->

## De dónde salen

El pino que llora, el lino en flor y el tejo dan ahora `gives` en vez de `find`:

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`** (cambios)

```gdscript
## The four finds that grow in the world as well as turning up on an errand:
## a yew felled for its wood, a pine bled of its resin (and the pine it is
## until the resin is back), flax pulled up (and the stubble it leaves, which
## grows back), and an outcrop of obsidian worn away. All four are materials,
## sharing the bag with the wood, the stone or the herb (`Bag.SHARES`).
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
		"gives": &"yew", "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [11], "chips": Puff.WOOD},
	RESIN: {"verb": "Sacar resina", "hits": 3, "energy": 2, "action": Player.PICK,
		"gives": &"resin", "amount": 1, "becomes": BLED, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [12], "chips": Puff.NONE},
	BLED: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": RESIN, "after": Clock.DAY,
		"solid": true, "girth": 7.0, "looks": [1], "chips": Puff.NONE},
	FLAX: {"verb": "Arrancar lino", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"flax", "amount": 2, "becomes": PICKED_FLAX, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [13], "chips": Puff.NONE},
	PICKED_FLAX: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": FLAX, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	OBSIDIAN: {"verb": "Picar obsidiana", "like": ORE, "hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"obsidian", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": true, "girth": 9.0, "looks": [14], "chips": Puff.STONE},
}
```
<!-- /código -->

Sus encargos ganan la columna `material`, que es todo lo que `main.gd` necesitaba
para contarlos en la bolsa y pagarlos de ella:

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
## master's tool is paid for out of it and then out of the bag. Four of them
## are a `material` besides: obsidian and resin go into the bag like stone, flax
## like herb and yew like wood, so their errands count and hand over the
## material, not a find.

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
		"material": &"yew",
		"asks": "En el bosque quedan tejos viejos, de madera roja y dura: con ella el clan hacía sus mejores arcos. Tala uno y tráeme tres trozos.",
		"thanks": "¡Tejo! Hacía años que no tenía uno en las manos. Dura como la piedra: con ella haré cosas que ni te imaginas."},
	OBSIDIAN: {"name": "obsidiana", "zones": [World.PARAMO, World.CANTERA], "far": 30,
		"acts": Player.PICK, "verb": "Coger obsidiana", "grows": Harvestable.OBSIDIAN, "wants": 3,
		"material": &"obsidian",
		"asks": "Lejos hay rocas negras que brillan como el agua de noche: obsidiana. Corta más que cualquier piedra. Pícala y tráeme tres trozos.",
		"thanks": "¡Obsidiana! Mira cómo brilla. Mi maestra decía que es fuego del fondo de la tierra, enfriado."},
	FLAX: {"name": "lino", "zones": [World.MARISMA, World.CIENAGA], "far": 30,
		"acts": Player.PICK, "verb": "Arrancar lino", "grows": Harvestable.FLAX, "wants": 4,
		"material": &"flax",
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
		"material": &"resin",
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

Las herramientas de maestro que los pedían los llevan en `costs`. Al hacha y al
arado ya no les queda ningún hallazgo que pedir: su `finds` está vacío.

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
## rod, `MASTER_AIM` more to hit for the spear, and a furrow `MASTER_FURROW`
## wide for the plough.
const MASTERS := {
	AXE: {"name": "Hacha de obsidiana",
		"costs": {&"wood": 4, &"stone": 4, &"obsidian": 1, &"yew": 1}, "finds": {},
		"does": "No se rompe nunca y saca tres troncos por golpe.",
		"icon": preload("res://assets/ui/icon_axe_master.png")},
	PICK: {"name": "Pico de asta", "costs": {&"wood": 3, &"stone": 5, &"yew": 1},
		"finds": {Errand.ANTLERS: 1},
		"does": "No se rompe nunca y saca tres piedras por golpe.",
		"icon": preload("res://assets/ui/icon_pick_master.png")},
	ROD: {"name": "Caña de lino", "costs": {&"wood": 3, &"herb": 3, &"flax": 1},
		"finds": {Errand.SHELL: 1},
		"does": "No se rompe nunca y saca dos peces de cada vez.",
		"icon": preload("res://assets/ui/icon_rod_master.png")},
	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4, &"flax": 1, &"yew": 1},
		"finds": {},
		"does": "No se rompe nunca y abre tres surcos de una pasada.",
		"icon": preload("res://assets/ui/icon_hoe_master.png")},
	SPEAR: {"name": "Lanza de obsidiana", "costs": {&"wood": 3, &"stone": 2, &"obsidian": 1},
		"finds": {Errand.ANTLERS: 1},
		"does": "No se rompe nunca y acierta mucho más.",
		"icon": preload("res://assets/ui/icon_spear_master.png")},
}
```
<!-- /código -->

Y el banco, que escribía el precio de un maestro como "materiales + hallazgos",
ya no pone el "+" cuando no hay hallazgos:

<!-- código: scripts/bench.gd -->
**`scripts/bench.gd`** (cambios)

```gdscript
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
		if kind >= Toolkit.MASTER_ROW:
			var master: Dictionary = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]
			# Some are all materials now: no finds, and no " + " after them.
			var bill := Bag.bill(master["costs"])
			if not master["finds"].is_empty():
				bill += " + " + Toolkit.finds_bill(master["finds"])
			var short := Bag.missing(stock, master["costs"])
			var far := Bag.missing(_finds, master["finds"])
			var lacking := PackedStringArray()
			if not short.is_empty():
				lacking.append(Bag.lacking(short).to_lower())
			if not far.is_empty():
				# Finds are not bought: they come from errands, so say so.
				lacking.append("y " + Toolkit.finds_bill(far) + " de un encargo" if lacking.size()
					else "falta " + Toolkit.finds_bill(far) + " de un encargo")
			_rows[kind][1].text = bill if lacking.is_empty() \
				else "%s (%s)" % [bill, " ".join(lacking)]
			_rows[kind][2].disabled = not (short.is_empty() and far.is_empty())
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
```
<!-- /código -->

## Dónde se ven

Un contador más de cada uno en el marcador (en la fila de la bolsa y en la de
los almacenes) y en la mochila, junto a su compañero:

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=20 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="15_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="16_obsidian"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_resin.png" id="17_resin"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_flax.png" id="18_flax"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_yew.png" id="19_yew"]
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

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Yew"]
layout_mode = 2
texture = ExtResource("19_yew")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Yew"]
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

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Resin"]
layout_mode = 2
texture = ExtResource("17_resin")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Resin"]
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

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Flax"]
layout_mode = 2
texture = ExtResource("18_flax")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Flax"]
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

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Yew"]
layout_mode = 2
texture = ExtResource("19_yew")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Yew"]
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

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Resin"]
layout_mode = 2
texture = ExtResource("17_resin")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Resin"]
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

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Flax"]
layout_mode = 2
texture = ExtResource("18_flax")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Flax"]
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
custom_minimum_size = Vector2(120, 30)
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
	&"yew": $Panel/Box/Bag/Yew/Count,
	&"stone": $Panel/Box/Bag/Stone/Count,
	&"obsidian": $Panel/Box/Bag/Obsidian/Count,
	&"resin": $Panel/Box/Bag/Resin/Count,
	&"herb": $Panel/Box/Bag/Herb/Count,
	&"flax": $Panel/Box/Bag/Flax/Count,
	&"fish": $Panel/Box/Bag/Fish/Count,
	&"meat": $Panel/Box/Bag/Meat/Count,
}


@onready var _stored := {
	&"wood": $Panel/Box/Store/Wood/Count,
	&"oak": $Panel/Box/Store/Oak/Count,
	&"yew": $Panel/Box/Store/Yew/Count,
	&"stone": $Panel/Box/Store/Stone/Count,
	&"obsidian": $Panel/Box/Store/Obsidian/Count,
	&"resin": $Panel/Box/Store/Resin/Count,
	&"herb": $Panel/Box/Store/Herb/Count,
	&"flax": $Panel/Box/Store/Flax/Count,
	&"fish": $Panel/Box/Store/Fish/Count,
	&"meat": $Panel/Box/Store/Meat/Count,
}
```
<!-- /código -->

<!-- código: scenes/craft_menu.tscn -->
**`scenes/craft_menu.tscn`**

```ini
[gd_scene load_steps=16 format=3]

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
[ext_resource type="Texture2D" path="res://assets/ui/icon_resin.png" id="15_resin"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_flax.png" id="16_flax"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_yew.png" id="17_yew"]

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

[node name="Counters" type="GridContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/h_separation = 12
theme_override_constants/v_separation = 3
columns = 3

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

[node name="Yew" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Yew"]
layout_mode = 2
texture = ExtResource("17_yew")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Yew"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Yew"]
layout_mode = 2
text = "tejo"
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

[node name="Resin" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Resin"]
layout_mode = 2
texture = ExtResource("15_resin")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Resin"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Resin"]
layout_mode = 2
text = "resina"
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

[node name="Flax" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Flax"]
layout_mode = 2
texture = ExtResource("16_flax")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Flax"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Flax"]
layout_mode = 2
text = "lino"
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

La estantería de hallazgos ya dejaba fuera lo que es material, así que se queda
con la caracola, las astas y la miel; solo cambia lo que dice su comentario.

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"oak": $Center/Panel/Box/Columns/Bag/Counters/Oak/Count,
	&"yew": $Center/Panel/Box/Columns/Bag/Counters/Yew/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"obsidian": $Center/Panel/Box/Columns/Bag/Counters/Obsidian/Count,
	&"resin": $Center/Panel/Box/Columns/Bag/Counters/Resin/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"flax": $Center/Panel/Box/Columns/Bag/Counters/Flax/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,
}


## What you carry of the errands' finds - a shell or antlers on your way to
## whoever asked. Not yew, obsidian, resin or flax, which are materials and
## counted with them. Under him, three to a row: the bag's column is already
## the height of the screen.
func _build_finds() -> void:
	var finds := {}
	for kind: int in Errand.KINDS:
		if not Errand.KINDS[kind].has("material"):
			finds[kind] = Errand.KINDS[kind]
	_find_slots = _shelf("Hallazgos", finds, Errand.icons(),
		func(kind: int) -> String: return Errand.KINDS[kind]["name"], _who, FIND_ROW)
```
<!-- /código -->

Y su dibujo, para cuando vuelan hacia alguien:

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
	&"resin": preload("res://assets/ui/icon_resin.png"),
	&"yew": preload("res://assets/ui/icon_yew.png"),
	&"flax": preload("res://assets/ui/icon_flax.png"),
}
```
<!-- /código -->

## Pruébalo

Arranca lino en la marisma con algo de hierba en la bolsa: el marcador dice
cuánto llevas de cada uno y, tras el último, lo lleno que va el hueco
("2 = 6/10"). Con diez entre piedra, obsidiana y resina, el pino que llora ya no
te deja sacar más. Tala un tejo con algo de madera en la bolsa y pasa lo mismo
en el hueco de la madera; en el banco de Urko, el hacha de obsidiana pide ahora
el tejo entre sus materiales.
