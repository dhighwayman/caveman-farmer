# 58. El lino al granero, y la azada

Arreglos del campo: el lino se guarda con la hierba, la azada ara donde quedaba
el rastrojo y allana un surco que no querías.

## El lino al granero

El lino va en la bolsa en el mismo hueco que la hierba (lección 49), pero no
había ningún sitio donde guardarlo: la hierba iba al granero de Bruk y el lino
se quedaba en la espalda. Ahora el granero guarda los tres, las semillas, la
hierba y el lino, y al dejar lo que llevas se guardan todos de una vez.

### El granero guarda lino

Una palabra en `House.KINDS`:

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
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"wood", &"oak", &"yew"]},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone", &"obsidian", &"resin"]},
	GRANARY: {"name": "granero", "stages": GRANARY_STAGES,
		"sheet": preload("res://assets/granary.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb", &"flax"]},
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

### Su montón

Como la hierba, el lino tiene su montón en el suelo del granero (`piles`), a la
izquierda del de la hierba, debajo de los sacos. Su dibujo, con un poco y con
mucho, son dos `inpaint_image_pro_flash` de ese trozo de suelo (ver el apéndice
de arte), y el sitio que ocupa va en `blocks`, como cualquier mueble.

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
## jars and sacks of seed by the left wall (the store), the herbs and the flax on
## the floor below them, baskets, a big pot and a quern. The fishing hut: the baskets of fish (the store), the drying racks, the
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
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(70, 130, 46, 28),
			Rect2(148, 144, 40, 28)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)},
			&"yew": {"art": preload("res://assets/interior/carpentry_yew.png"),
			"at": Vector2(140, 128)}}},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28), Rect2(54, 188, 32, 28)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)},
			&"resin": {"art": preload("res://assets/interior/stoneyard_resin.png"),
			"at": Vector2(48, 176)}}},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30), Rect2(26, 188, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)},
			&"flax": {"art": preload("res://assets/interior/granary_flax.png"),
			"at": Vector2(20, 176)}}},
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

### Pruébalo

Con el granero de Bruk terminado, entra con lino en la bolsa y pulsa la tecla
de acción junto al almacén: el lino se guarda con la hierba y aparece su
montón. Las recetas que piden lino lo cogen de ahí como de la bolsa.

## La azada: el rastrojo y los surcos de más

Cuando recoges la hierba queda un rastrojo, un corro bajo de tallos cortados
que vuelve a ser hierba al día siguiente. Hasta ahora la azada no podía con él:
`_sowable` decía que no a cualquier casilla con algo encima, y el rastrojo es
algo. En medio de un prado lleno de hierba eso dejaba el campo lleno de huecos
que no se podían arar.

Ahora la azada abre surco también sobre el rastrojo, el de la hierba y el del
lino, y lo entierra: esa casilla ya no vuelve a dar hierba. Y al revés: con la
azada encima de un surco vacío, el botón dice «Allanar», y el mismo golpe lo
deja como estaba. Un surco abierto en mal sitio ya no es para siempre.

### Qué se puede enterrar

No hace falta una columna nueva en `Harvestable.KINDS`: el rastrojo es lo que
no tiene golpes que dar (`hits` 0) y no corta el paso. El pino al que ya le has
sacado la resina tampoco tiene golpes, pero es sólido, así que no cuenta.
`plough` lo hace desaparecer igual que cuando recoges algo, y la señal
`emptied` hace que `main.gd` lo apunte como desaparecido:

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`** (cambios)

```gdscript
## Whether the hoe turns a kind under: what is left of a plant once it has been
## picked - the bush's and the flax's stubble - which has nothing on it to work
## and nothing that stands in the way. Read off the table, as `reachable` is:
## no hits and not solid. A furrow dug through it takes it for good.
static func ploughed(kind: int) -> bool:
	return KINDS.has(kind) and KINDS[kind]["hits"] == 0 and not blocks(kind)


## Dug under by the hoe: gone, as if it had been picked up, and `emptied` has
## `main.gd` write it down so nothing grows back.
func plough() -> void:
	_become(GONE)

const LIT := Color(1.55, 1.45, 1.10)
```
<!-- /código -->

### La azada

`_sowable` deja pasar el rastrojo, y `_till` lo entierra al caer el golpe. Entre que
levantas la azada y que cae, puede amanecer y el rastrojo volver a ser hierba:
por eso, antes de abrir el surco, se pregunta otra vez si la casilla se puede
arar. `_plough_under` borra además la espera de `_regrows`, porque si no la
hierba volvería a salir en mitad del surco.

`_untill` es `_till` al revés: el mismo gesto y el mismo cansancio
(`_hoe_effort`), y `Ground.untill` devuelve a la casilla su dibujo de siempre.
Solo un surco vacío; uno con algo sembrado se vacía cosechándolo.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The pictogram the pointer wears over what a click there would act on: whose
## voice, or what in his hands, or his fist; `&""` for the arrowhead.
const POINTERS := {&"_talk": &"hello", &"_sleep": &"sleep", &"_relight": &"fire",
	&"_light_fire": &"fire", &"_light_hearth": &"fire", &"_cast": &"rod", &"_till": &"hoe",
	&"_untill": &"hoe", &"_hunt": &"spear", &"_build": &"house", &"_store": &"store"}


## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it. Stubble is not in the way: the hoe digs it under.
func _sowable(cell: Vector2i) -> bool:
	var prop: Harvestable = _streamer.props.get(cell)
	if not World.sowable(cell) or _crops.has(cell) or _fires.has(cell) \
			or (prop and not Harvestable.ploughed(prop.kind)):
		return false
	return not _covered(cell)


## Breaks the ground open, which is the half of farming that is work.
##
## Reached through `E` with the hoe in your hands rather than through a key of its
## own, and that is the same rule the rod and the campfire already follow: with
## nothing to work underfoot, **what you are holding decides what `E` means**. So
## the hoe needed no new key, no new gesture and no new line in the instructions
## beyond its own.
##
## This used to be the first half of sowing, and the two were one action. They are
## separate now because they are separate jobs: you break a field once and sow it
## every season, and an action that did both charged you for the digging every
## time you put a seed in ground you had already dug.
func _till(cell: Vector2i) -> void:
	if _tilled.has(cell) or not _sowable(cell):
		return
	if not _has_energy(_hoe_effort()) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(_hoe_effort())
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	# The stubble may have grown back into a bush while the hoe was up.
	if not _sowable(cell):
		return
	_sound.play(&"sembrar")
	_plough_under(cell)
	_ground.till(cell)
	_tilled[cell] = true


func _hoe_effort() -> int:
	...


## Smooths an empty furrow over again, with the same swing that broke it: a
## field dug in the wrong place is not there for good. One with a crop in it is
## left alone - that one is emptied by harvesting.
func _untill(cell: Vector2i) -> void:
	if not _tilled.has(cell) or _crops.has(cell):
		return
	if not _has_energy(_hoe_effort()) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(_hoe_effort())
	_wear(Toolkit.HOE)

	await _player.action_hit

	if not _tilled.has(cell) or _crops.has(cell):
		return
	_sound.play(&"sembrar")
	_ground.untill(cell)
	_tilled.erase(cell)


## The stubble on a cell the hoe has just opened goes under the furrow, and does
## not grow back: `plough` empties it, which writes it down as gone.
func _plough_under(cell: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(cell)
	if prop and Harvestable.ploughed(prop.kind):
		_regrows.erase(cell)
		prop.plough()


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
	var bone := _bone_at_hand()
	if bone != Errand.NOWHERE:
		return ["Recoger hueso", _pick_bone.bind(bone)]
	if _plinth and _statue["carried"] > 0 \
			and _plinth.position.distance_to(_player.position) < Statue.REACH:
		return ["Poner huesos", _give_bones]
	var body := _carcass_at_hand()
	if body:
		return ["Recoger carne", _pick_meat.bind(body)]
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
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0 \
				and work.kind != Work.TRAP:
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
	if _can_set(ahead):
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
	# ...and smooths over a furrow with nothing in it.
	if held == Toolkit.HOE and _tilled.has(cell) and not _crops.has(cell):
		return ["Allanar", _untill.bind(cell)]
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []
```
<!-- /código -->

Y el suelo sabe quitar un surco tanto como ponerlo:

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
func till(cell: Vector2i) -> void:
	...


## A furrow smoothed over: the ground's own tile again.
func untill(cell: Vector2i) -> void:
	_changed.erase(cell)
	queue_redraw()
```
<!-- /código -->

### Pruébalo

Recoge una mata de hierba con las manos, coge la azada de la barra y ponte encima del
rastrojo: el botón de acción dice «Arar». Ara, aléjate y vuelve otro día: el
surco sigue allí y no ha vuelto a crecer nada. Ponte encima y pulsa la acción
otra vez: «Allanar», y el surco desaparece.
