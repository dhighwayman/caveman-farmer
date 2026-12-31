# 23. El campo

El juego se llama como se llama y todavía no se ha sembrado nada. En esta lección
llega Bruk, el labrador, después de Ameka: te enseña la azada y te pide un granero.
Con la azada se abren surcos en la llanada y la marisma, las semillas salen de los
arbustos, se elige cuál sembrar en el inventario y se cogen con una sola tecla de
la barra rápida, como una herramienta más, y lo sembrado
madura en días del reloj del juego, no en segundos tuyos. Al cosechar, cada planta
devuelve varios granos de sí misma.

## Dónde se puede sembrar

El mundo es cincuenta veces más grande que el campo del principio, pero la granja
sigue siendo la granja: la semilla sólo prende en la llanada y la marisma. Es una
columna más de `World.ZONES`, `sow`, y una función, `sowable`, que la pregunta y
además excluye los caminos.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## Everything the zones differ in.
##
## `ground` is what it is made of: a tileset of two faces, or one plain tile for
## the places you never stand in. `lush` is how much of a tileset's ground wears
## its rich face - thick grass rather than bare earth, snow rather than stone, moss
## rather than leaf litter - and it is a column because it is most of what makes
## the snowfield a snowfield and the badland bare. It is not quite a percentage:
## 50 is half and half, but three waves added together bunch up in the middle, so
## the ends come fast - 42 is under a third rich, 58 is seven tenths, 62 four
## fifths. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
## The forest's trees were halved when they were redrawn at PixelLab's size: at 24
## in a hundred, trees three cells across closed over the path, and over you.
## Then everything was halved again, every zone, keeping the proportions between
## them: a screen with something on every other step is a screen you pick your way
## through rather than look across, and what you find is worth more for being
## found. The deep forest is the exception, because its trees are not finds - you
## cannot walk in there - but the wall that says where the map ends.
##
## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2},
		"step": &"paso_hierba",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6},
		"step": &"paso_piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3},
		"step": &"paso_piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2},
		"step": &"paso_hierba",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6},
		"step": &"paso_hierba",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 1},
		"step": &"paso_arena",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 8, "finds": {}, "step": &"paso_arena",
	},
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true, "sow": false,
		"fish": 3, "finds": {}, "step": &"paso_arena",
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 70}, "step": &"paso_piedra",
	},
}


static func walkable(cell: Vector2i) -> bool:
	...


## Whether seed takes there. The plain and the marsh, and nowhere else.
static func sowable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["sow"] and not on_road(cell)
```
<!-- /código -->

## Los cultivos

Son los cuatro cultivos fundadores, los primeros que alguien sembró a propósito:
trigo, cebada, lentejas y guisantes. Se diferencian en tres números, así que
`Crop.KINDS` es otra tabla como `Harvestable.KINDS` con otras columnas: `days`,
cuántos días de juego tardan en madurar; `gives`, cuántos granos devuelve la planta
madura; y `tint`, el color del grano en la barra rápida. Rápido y escaso contra
lento y abundante, que es la única decisión que ofrece una semilla: la cebada está
en dos días, las lentejas tardan el doble y dan casi el doble.

El número de un cultivo es su fila en `crop.png`, y cada fila es el brote, el tallo
y la planta madura meciéndose (`SWAY` fotogramas), así que el fotograma de una
planta es su fila más lo que ha crecido.

**El grano es la semilla.** No hay «semilla de trigo» distinta del trigo: siembras
un grano y la cosecha te devuelve varios. Eso ahorra un segundo juego de contadores
y es además toda la economía del campo.

Un cultivo no cuenta su edad sumando tiempo: guarda el reloj (`clock`) y cuándo se
sembró (`sown`), y en cada fotograma calcula su etapa con `clock.now()`. Así no se
desvía, y la noche que salta `Clock.skip_to_dawn` cuenta como crecida. Cuando llega
a la última etapa emite `ripened`.

`draw_seeds` dibuja un montoncito de tres granos del color del cultivo, para la
barra rápida. A 22 píxeles las cuatro plantas son cuatro manchas verdes; cuatro
granos de cuatro colores sí se distinguen.

Crea `scripts/crop.gd`:

<!-- código: scripts/crop.gd -->
**`scripts/crop.gd`**

```gdscript
class_name Crop
extends Node2D

## What grows in a furrow: four crops, one scene and one table.
##
## They are the founder crops - wheat, barley, lentils and peas, the first four
## anybody sowed on purpose - and they differ in three numbers, so this is
## `Harvestable.KINDS` again with different columns. A kind's number is its *row*
## in crop.png, and a row is the sprout, the stalk and the ripe plant swaying, so
## a plant's frame is its kind's row plus how grown it is and there is nothing to
## keep in sync.
##
## **The grain is the seed.** You sow one and a ripe plant hands several back,
## which is how a field actually worked before anybody sold anything, and which
## saves the game a second set of counters: there is no "wheat seed" that is a
## different thing from "wheat". It is also the whole economy - a crop that gave
## back one would be a way to pass the time, and one that gives back four is a
## reason to clear ground.

## Emitted when the last stage is reached, so the field can say so without being
## asked every frame.
signal ripened

const TRIGO := 0
const CEBADA := 1
const LENTEJA := 2
const GUISANTE := 3

## No seed chosen. What `_sowing` holds before you have ever found one.
const NONE := -1

## How many stages of growth each crop is drawn in.
const STAGES := 3

## The ripe stage is not one picture but a sway, PixelLab's, of this many frames
## at this rate - which is what tells a field that is ready from one that is
## nearly ready at a glance, without a sparkle on top. Slower than the trees,
## because ears of grain are heavier than leaves, and it reads that way.
const SWAY := 9
const SWAY_FPS := 5.0

## Everything the four differ in: how many days it takes from sowing to ripe,
## and how many grains the ripe plant gives back for the one that went in.
##
## Fast and thin against slow and fat, which is the only decision a seed has to
## offer: barley is ready in two days, lentils take twice that and pay nearly
## double. Days of the game's clock (`Clock.DAY`), not seconds of yours: a field
## is something you come back to, and a night slept through is a night it grew.
## `name` is what the workshop calls it.
##
## `tint` is the colour of its grain in the quick bar, and it is a column here so
## that a crop you add is a row, and a crop with no colour is a slot you cannot tell from the one beside it.
## Four grains drawn in four colours rather than four tiny pictures, because at 22
## pixels the four plants are four green smudges - which is the same finding that
## put a word in the HUD instead of an icon.
const KINDS := {
	TRIGO: {"name": "Trigo", "days": 3.0, "gives": 3,
		"tint": Color(0.90, 0.74, 0.34)},
	CEBADA: {"name": "Cebada", "days": 2.0, "gives": 3,
		"tint": Color(0.82, 0.80, 0.56)},
	LENTEJA: {"name": "Lentejas", "days": 4.0, "gives": 5,
		"tint": Color(0.76, 0.45, 0.28)},
	GUISANTE: {"name": "Guisantes", "days": 3.5, "gives": 4,
		"tint": Color(0.54, 0.70, 0.36)},
}

## How many grains a slot draws, and where each sits in the box as a fraction of
## it. Three rather than one, because one grain reads as a bug and a little heap
## reads as a handful of seed - and they are placed by hand rather than on a line,
## for the same reason the campfire's stones are.
const GRAINS := [
	{"at": Vector2(0.32, 0.36), "size": 1.00},
	{"at": Vector2(0.64, 0.46), "size": 0.92},
	{"at": Vector2(0.44, 0.68), "size": 1.06},
]

## How big one grain is, in pixels, and how much darker its crease is.
const GRAIN := Vector2(5.0, 7.0)
const CREASE := 0.62


## Which of the four this is. Set it before adding the node to the tree.
@export var kind := TRIGO

@onready var _sprite: Sprite2D = $Sprite2D

## The clock it grows by, handed in by `main.gd`, and when on it this was sown.
## Its age is the difference, worked out each frame rather than counted up, so
## it cannot drift and the night `Clock.skip_to_dawn` jumps over counts.
var clock: Clock
var sown := 0.0

var _stage := 0
var _swaying := 0.0
var _pulse: Tween


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	if ripe():
		_swaying += delta
		_show()
		return
	if not clock:
		return
	var grown: float = (clock.now() - sown) / (KINDS[kind]["days"] * Clock.DAY)
	var stage := mini(int(grown * (STAGES - 1)), STAGES - 1)
	if stage == _stage:
		return
	_stage = stage
	_show()
	if ripe():
		ripened.emit()


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## The same warm pulse a prop gets (`Harvestable.glow`): one look for "this one".
func highlight(on: bool) -> void:
	_pulse = Harvestable.glow(_sprite, _pulse, on)


## Whether there is anything to pull up. The field asks this before it charges
## for the effort, the same way a stripped bush is free to poke at.
func ripe() -> bool:
	return _stage >= STAGES - 1


## What a saved game needs to know about it: when it was sown.
func growth() -> Array:
	return [sown]


## What pulling it up hands over, in grains of itself.
func harvest() -> int:
	return KINDS[kind]["gives"]


func _show() -> void:
	var sway := int(_swaying * SWAY_FPS) % SWAY if ripe() else 0
	_sprite.frame = kind * _sprite.hframes + _stage + sway


## Draws a little heap of one crop's grain into `box`, for whoever is drawing a
## slot. The mirror of `Toolkit.draw_icon`, and here rather than in the slot for
## the same reason: what a crop looks like is the crop's business.
##
## `faint` is how solid to draw it, so a slot for a crop you have no grain of can
## still show what belongs there.
static func draw_seeds(canvas: CanvasItem, crop: int, box: Rect2,
		faint := 1.0) -> void:
	var tint: Color = KINDS[crop]["tint"]
	tint.a *= faint
	var dark := Color(tint.r * CREASE, tint.g * CREASE, tint.b * CREASE, tint.a)
	for grain: Dictionary in GRAINS:
		var span: Vector2 = GRAIN * grain["size"]
		# Rounded, because a grain drawn on a half pixel is a grain with a soft
		# edge, and nothing else on this screen has one.
		var at: Vector2 = (box.position + box.size * grain["at"] - span * 0.5).round()
		# An oval built out of three courses rather than a polygon: at five pixels
		# across, a circle and a rounded rectangle are the same shape, and this one
		# lands on whole pixels by construction.
		canvas.draw_rect(Rect2(at + Vector2(1.0, 0.0),
			Vector2(span.x - 2.0, span.y)), tint)
		canvas.draw_rect(Rect2(at + Vector2(0.0, 1.0),
			Vector2(span.x, span.y - 2.0)), tint)
		# The crease down the middle, which is what makes it a seed and not a bead.
		canvas.draw_rect(Rect2(at + Vector2(roundf(span.x * 0.5) - 1.0, 2.0),
			Vector2(1.0, span.y - 4.0)), dark)
```
<!-- /código -->

Y la escena `scenes/crop.tscn`: un `Node2D` llamado **`Crop`** con `crop.gd`, y
dentro un `Sprite2D` con `assets/crop.png`, **Hframes** `11`, **Vframes** `4` y
**Offset** `(0, -15)`:

<!-- código: scenes/crop.tscn -->
**`scenes/crop.tscn`**

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/crop.gd" id="1_crop"]
[ext_resource type="Texture2D" path="res://assets/crop.png" id="2_crop_tex"]

[node name="Crop" type="Node2D"]
script = ExtResource("1_crop")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture = ExtResource("2_crop_tex")
hframes = 11
vframes = 4
offset = Vector2(0, -15)
```
<!-- /código -->

## Las semillas en la bolsa

Las semillas van en la bolsa como un material más, con el mismo tope: como mucho
`Bag.CARRY` (diez) granos de cada cultivo. `seeds` es lo que llevas encima,
`seed_store` lo que hay en las tinajas del granero y `sowing` el cultivo que la
azada va a poner. Sembrar gasta primero de la bolsa y después del granero
(`take_seed`), igual que construir gasta primero de la bolsa y después del almacén.
`give_seed` mete lo que cabe, y la primera semilla que encuentras queda elegida,
para que encontrarla y sembrarla sean dos acciones y no tres.

El granero guarda semillas y no un material, así que `has_for` y `put_away`
aprenden un caso más: `SEEDS`, que vacía todos los granos de la bolsa en las
tinajas de una vez.

Y la semilla se puede llevar en la mano: `held` puede ser ahora también `GRAIN`
(-2, por debajo de `Toolkit.NONE` para que nunca sea el número de una
herramienta), un puñado del cultivo de `sowing`. Cuando `take_seed` gasta el
último grano de todo, la mano se queda vacía.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	...

## What a building's store keeps when it keeps seed rather than a material
## (`House.KINDS`' `stores`): every crop's grain at once, in `seed_store`.
const SEEDS := &"seeds"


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


## Whether there is anything in the bag a store of `keeps` would take.
func has_for(keeps: StringName) -> bool:
	if keeps == SEEDS:
		return not seeds.is_empty()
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
	var amount: int = carried[keeps]
	carried[keeps] = 0
	if amount > 0:
		stored[keeps] = stored.get(keeps, 0) + amount
	return amount


func wear(kind: int) -> void:
	...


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
```
<!-- /código -->

## La semilla en la barra rápida

Coger semilla para sembrar tenía que parecerse a coger una herramienta, así que la
semilla tiene su hueco en la barra rápida, a la derecha de las herramientas, en la
tecla `6` (`SEED_KEY`, la acción `slot_6` del Input Map). Un solo hueco, no uno
por cultivo: **qué** cultivo es un ajuste, que se elige en el inventario, y lo
que haces mientras trabajas es coger semilla, igual que coges la azada. Cuatro
huecos de grano junto a las herramientas serían cuatro teclas para un solo
trabajo.

No es un widget nuevo: `ToolSlot` aprende un `holds` más, `SEED`, y su `kind` es
el cultivo elegido, que cambia (sin semilla, `Crop.NONE`, una caja vacía). Una
herramienta muestra debajo una barra de desgaste; la semilla, un número, porque
un puñado de grano no tiene un máximo del que ser fracción.

Los dos ficheros van enteros:

<!-- código: scripts/tool_slot.gd -->
**`scripts/tool_slot.gd`**

```gdscript
class_name ToolSlot
extends Control

## One thing you can reach for, drawn: the key that reaches for it, its picture,
## and a strip underneath saying how much of it you have.
##
## The slot always knows what it is for, whether or not you own any, and draws a
## ghost of it when you do not — so the quick bar tells you what `3` will hold
## before you have a pick to put there.
##
## It holds a **tool**, the **seed** or the empty **hands**, which is one widget
## with a branch in it rather than three widgets, and that is deliberate: the
## whole point of putting seed and bare hands in the quick bar is that taking
## them up should look exactly like taking up an axe. Three widgets would drift
## apart, and the first thing to drift would be the thing that matters.
##
## There is one seed slot, not one per crop: which crop is a setting, chosen in
## the inventory, and having seed in your hands is the choice you make while
## working. Four boxes of grain beside the tools were four keys for one job.

## Emitted when the slot is clicked with something in it.
signal picked(kind: int)

const FRAME := Color(0.42, 0.35, 0.25)
const FRAME_HELD := Color(1.00, 0.87, 0.55)
const BACK := Color(0.09, 0.08, 0.06, 0.88)
const BACK_HELD := Color(0.24, 0.20, 0.14, 0.92)
const KEY := Color(0.95, 0.92, 0.84, 0.45)
const WEAR_BACK := Color(0.16, 0.13, 0.10)
const WEAR_FULL := Color(0.44, 0.76, 0.36)
const WEAR_LOW := Color(0.82, 0.28, 0.24)

## How faint the picture of a tool you have not made yet is.
const GHOST := 0.22

## Below this fraction of its life a tool's bar turns red, so it warns you before
## it breaks rather than after.
const WARN := 0.35

## The slot read from the top down: the key number, the box the thing sits in, and
## the band underneath that says how much of it you have.
##
## `FOOT_HEIGHT` is tall enough for a digit rather than for the wear bar it mostly
## holds, so that a slot of seed and a slot of tool come out exactly the same
## height. Nine slots in a row that did not agree on that would step up and down
## along the bottom of the screen.
const WIDTH := 28.0
const KEY_HEIGHT := 10.0
const BOX_HEIGHT := 26.0
const FOOT_HEIGHT := 10.0
const BAR_HEIGHT := 3.0
const PADDING := 3.0

## What this slot reads: `Toolkit.KINDS`, nothing at all, or `Crop.KINDS`.
const TOOL := 0
const HANDS := 1
const SEED := 2

## The hands' key: the tenth, written `0` the way the keyboard has it, at the
## start of the row - putting everything down is where you begin.
const HANDS_KEY := 10
## The seed's, after the tools: five tools take `1` to `5`, so it is `6`.
const SEED_KEY := 6

## What this slot is for, and which table that means. Set both before adding the
## node to the tree; the seed slot's `kind` changes with the crop chosen.
var kind := Toolkit.NONE
var holds := TOOL

## Whether this is a place in the quick bar — which is what puts a key number
## over it and a wear bar under it — or just the picture beside a recipe.
var in_bar := true
## Whether the key goes over it. Not on the inventory's seed shelf: a box per
## crop with one key between them, so a `7` over each would be wrong for three.
var keyed := true

## How many jobs the tool has left, or how many grains of the crop are in the bag
## (and one for the hands, which never run out). One number either way, which is
## what lets one slot draw them all.
var _uses := 0
var _held := false


func _ready() -> void:
	var height := BOX_HEIGHT
	if in_bar:
		height += FOOT_HEIGHT + 1.0
		if keyed:
			height += KEY_HEIGHT
	custom_minimum_size = Vector2(WIDTH, height)


## `uses` is how many jobs the tool has left, zero for one you have not made.
func show_tool(uses: int, held: bool) -> void:
	_uses = uses
	_held = held
	queue_redraw()


## The key this slot answers to: a tool's number counted from one, or the hands'
## or the seed's own.
func key() -> int:
	if holds == HANDS:
		return HANDS_KEY
	if holds == SEED:
		return SEED_KEY
	return kind + 1


func _gui_input(event: InputEvent) -> void:
	if _uses > 0 and event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		picked.emit(kind)
		accept_event()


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
	if holds == SEED:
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

`ToolRow` exporta `holds`, así que el hueco de la semilla es la misma fila con
otro valor en el inspector, no un segundo script; tiene un solo hueco, como la de
las manos, y `show_seed` le dice qué cultivo, cuántos granos y si está en la mano:

<!-- código: scripts/tool_row.gd -->
**`scripts/tool_row.gd`**

```gdscript
class_name ToolRow
extends HBoxContainer

## A row of slots, built in table order so a slot's position *is* its key.
##
## Used four times: the empty hands, the tools and the seed of the quick bar, and
## the tools in the inventory. Placements of one row rather than separate
## widgets, so what you reach for while working and what you look at in the
## inventory can never show different things.
##
## `holds` picks what the row is of, and that is the whole difference: the
## tools, a slot each in table order, or a single slot - the hands, or the seed,
## which is whichever crop the inventory is set to.

signal tool_picked(kind: int)

## What this row is for: `ToolSlot.TOOL`, `HANDS` or `SEED`. Exported so the
## other two are a setting in the scene rather than a second script.
@export var holds := ToolSlot.TOOL

var _slots := {}  # kind -> ToolSlot


func _ready() -> void:
	for kind in _kinds():
		var slot := ToolSlot.new()
		slot.kind = kind
		slot.holds = holds
		slot.picked.connect(tool_picked.emit)
		add_child(slot)
		_slots[kind] = slot


func _kinds() -> Array:
	if holds == ToolSlot.HANDS:
		return [Toolkit.NONE]
	if holds == ToolSlot.SEED:
		return [Crop.NONE]
	return Toolkit.KINDS.keys()


## `tools` is kind -> uses left, holding only what you actually have; `held` is
## what is in your hands. The hands' row is the same call with `{NONE: 1}`.
func show_tools(tools: Dictionary, held: int) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held)


## The seed row's one slot: which crop, how many grains of it, and whether it is
## in your hands.
func show_seed(kind: int, grains: int, held: bool) -> void:
	var slot: ToolSlot = _slots.values()[0]
	slot.kind = kind
	slot.show_tool(grains, held)
```
<!-- /código -->

En `scenes/hud.tscn` añade dos nodos:

- Un `Label` llamado **`Seed`** dentro de `Panel/Box`, debajo de los contadores,
  con el texto `Sin semillas`: el nombre del cultivo elegido.
- Un `HBoxContainer` llamado **`Seeds`** dentro de `Hotbar/Rows/Bar`, después de
  `Slots`, con `scripts/tool_row.gd`, **Holds** a `2` y separación `4`.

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

El HUD dice lo mismo dos veces a propósito: el hueco responde «qué tecla» y la
línea `Seed` responde «cuál es ése», porque un montoncito de color se ve pero no
se puede nombrar. Un clic en el hueco se reenvía como `tool_picked(Bag.GRAIN)`:
para `main.gd` coger semilla es coger algo más. Hay también un rechazo nuevo:
`deny_seed` hace destellar la semilla cuando vas a cogerla o a sembrar y no
tienes del cultivo elegido. Un rechazo señala lo que falta.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, `Toolkit.NONE` for the
## hands, `Bag.GRAIN` for the seed.
signal tool_picked(kind: int)


@onready var _stores: Control = $Panel/Box/Store
@onready var _seed: Label = $Panel/Box/Seed


@onready var _hands: ToolRow = $Hotbar/Rows/Bar/Hands
@onready var _seedbar: ToolRow = $Hotbar/Rows/Bar/Seeds


func _ready() -> void:
	_mission = VBoxContainer.new()
	_mission.add_theme_constant_override("separation", 2)
	_mission.hide()
	_box.add_child(_mission)
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: tool_picked.emit(Bag.GRAIN))


func deny_catch() -> void:
	...


## Which seed you would sow and how much of it you have, said twice on purpose:
## the seed slot in the quick bar, lit when it is in your hands, and its name in
## the corner.
##
## Two places for one fact, which is usually the thing this codebase avoids - and
## here it is right, because they answer different questions. The slot answers
## "which key", and a crop shrunk into a 22 pixel box is a coloured heap you can
## see but cannot *name*. The line answers "which one is that".
func show_seeds(seeds: Dictionary, sowing: int, in_hand: bool) -> void:
	_seedbar.show_seed(sowing, seeds.get(sowing, 0), in_hand)
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]


## Nothing in the bag to put in the furrow. The slot flashes as well as the line,
## because the slot is where you would go to fix it.
func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_seed, SHORT)
	var tween := create_tween()
	tween.tween_property(_seedbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))
```
<!-- /código -->

El inventario también enseña las semillas: bajo la mochila, una estantería con un
cuadro por cultivo, el mismo `ToolSlot` que el hueco de la semilla de la barra,
con el grano dibujado y cuántos tienes debajo. Sin botones: pinchar en uno es
elegirlo, y el elegido se enmarca en dorado y da su nombre al título
(«Semillas - Lentejas»). Es el único sitio donde se elige qué sembrar, y elegir
uno te lo pone en la mano. Sobre esos cuadros no va la tecla, porque los cuatro
comparten el `7`: `ToolSlot` gana `keyed` para no pintarla. Se
construye en código desde `Crop.KINDS`, igual que las recetas del banco, para que
un quinto cultivo sea sólo una fila más en la tabla. `show_state` recibe dos
argumentos más, las semillas y el cultivo elegido, con valores por defecto.

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
signal tool_picked(kind: int)
## Which crop to sow next: the seed slot of the quick bar holds it from then on.
signal seed_picked(kind: int)
```

**`scripts/craft_menu.gd`** (cambios)

```gdscript
var _seed_slots := {}  # Crop kind -> ToolSlot
var _seed_title: Label
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	_build_seeds()
	_build_missions()
	_build_tabs()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := []) -> void:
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


func _label(text: String, colour: Color) -> Label:
	...


## The seed shelf: a box per crop, the grain drawn in it and how much you have
## under it, the same slot the quick bar's seed is. Clicking one is choosing it:
## it goes into the bar's seed slot and into your hands, with no button to say
## so, because picking the grain up is what saying so would mean.
##
## Built here rather than laid out in the scene - `Crop.KINDS` decides how many
## boxes there are, so a fifth crop is a row in a table and nothing else. And it
## lives in the bag column rather than on the bench because a seed is something
## you carry, not something you make.
func _build_seeds() -> void:
	_seed_title = Label.new()
	_bag.add_child(_seed_title)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	for kind in Crop.KINDS:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.SEED
		slot.kind = kind
		slot.keyed = false
		slot.tooltip_text = Crop.KINDS[kind]["name"]
		slot.picked.connect(seed_picked.emit)
		shelf.add_child(slot)
		_seed_slots[kind] = slot
	_bag.add_child(shelf)
```
<!-- /código -->

## La tierra labrada

La tierra labrada es lo único del suelo que no es geografía: `World` es una función
de la casilla y no puede saber que la has cavado. Así que `ground.gd` guarda las
casillas cambiadas en `_changed` (siempre son unas pocas) y las dibuja con
`tile_tilled.png` en vez del suelo que diría el mundo, sin bordes ni flores
encima.

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
## The one tile that is not geography: what you leave behind when you sow.
## Everything else comes from `World`, which is a function of the cell and cannot
## know about it - so the cells you have *changed* are kept here, and there are
## only ever a handful. The hut used to lay a floor tile here too; its PixelLab
## drawing brings its own stone floor, and a square of tiles behind it was a
## second floor sticking out round the first.
const TILLED := preload("res://assets/tile_tilled.png")

const MARGIN := 2
```

**`scripts/ground.gd`** (cambios)

```gdscript
var _changed := {}  # Vector2i -> Texture2D
var _covered := {}  # Vector2i -> true


func _breeze(delta: float) -> void:
	...


## Lays soil over a cell, for good. Takes the texture rather than a name because
## the two callers already know which one they mean.
func change(cell: Vector2i, tile: Texture2D) -> void:
	_changed[cell] = tile
	_pick(cell)
	queue_redraw()


func cover(cells: Array) -> void:
	...


func till(cell: Vector2i) -> void:
	change(cell, TILLED)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var at := Grid.cell_to_world(cell) - half
			var tile: Texture2D = _changed.get(cell)
			if tile:
				draw_texture(tile, at)
				continue
			var ground: Array = _tiles.get(cell, [])
			if ground.is_empty():
				ground = World.ground_of(cell)
				_tiles[cell] = ground
			draw_texture_rect_region(ground[0],
				Rect2(at, Grid.TILE_SIZE), ground[1])

	# The frontiers, in a pass of their own for the same reason as the flowers:
	# a neighbour's ground reaching into this cell would be drawn over by the
	# cell's own tile if it came first.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _changed.has(cell):
				continue
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])
				if edge[3].a > 0.0 and edge[4].size() > 1:
					draw_polyline(edge[4], edge[3], LIP)


## Brings the flowers in view into being and lets the ones out of view go.
func _show_flowers() -> void:
	if not flowers:
		return
	for cell: Vector2i in _blooms.keys():
		if not _shown.has_point(cell):
			_blooms[cell].queue_free()
			_blooms.erase(cell)
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _blooms.has(cell) or _changed.has(cell) or _covered.has(cell):
				continue
			var frame: int = _adorns.get(cell, -2)
			if frame == -2:
				frame = World.adorn_at(cell)
				_adorns[cell] = frame
			if frame < 0:
				continue
			var bloom := Sprite2D.new()
			bloom.texture = World.DECOR
			bloom.hframes = World.DECOR_FRAMES
			bloom.vframes = int(World.DECOR.get_height() / World.DECOR_CELL.y)
			bloom.frame_coords = Vector2i(0, frame)
			# The node on its base, which is what it is sorted by: in the lower
			# half of the cell, and shoved about a little like the props, so a
			# meadow is not planted in rows.
			bloom.position = Grid.cell_to_world(cell) \
				+ (World.prop_offset(cell) * 0.5).round() + Vector2(0.0, 8.0)
			bloom.offset.y = World.DECOR_CELL.y * 0.5 - World.DECOR_BASE
			if World.roll(cell, 7727) < Bees.SHARE:
				var bees := Bees.new()
				bees.salt = World.roll(cell, 9091) / 100.0
				bees.count = 1 + World.roll(cell, 6133) % 2
				bloom.add_child(bees)
			flowers.add_child(bloom)
			_blooms[cell] = bloom
```
<!-- /código -->

## La marca de la azada

El surco va donde tienes los pies, y tus pies están debajo del cavernícola: es la
única casilla de la pantalla que no ves. Así que con la azada en la mano esa casilla
lleva un recuadro que respira, verde donde la semilla prendería y rojo donde no.
Con la semilla en la mano sale el mismo recuadro: verde sobre un surco vacío, si
te queda grano, y rojo en cualquier otro sitio. Se
dibuja, como el resto de la interfaz pequeña, porque el color es la respuesta y un
recuadro dibujado no se desincroniza de la regla.

Crea `scripts/plot.gd`:

<!-- código: scripts/plot.gd -->
**`scripts/plot.gd`**

```gdscript
class_name Plot
extends Node2D

## The cell the hoe would break, marked on the ground: green where it would take,
## red where it would not.
##
## The furrow goes where your feet are, and your feet are under him - the one cell
## on screen you cannot see. So with the hoe in your hands that cell gets a box,
## and the box says the answer before you press anything: green is open ground
## the seed would take in (or a furrow already open, waiting for one), red is
## anywhere it would not - the beach, the forest, a bush in the way. Without the
## hoe there is nothing to say, so there is no box.
##
## Drawn rather than imported for the reason every small piece of UI here is: the
## colour is the answer, and a drawn box cannot fall out of step with the rule.
## Under the entities, so he stands on it rather than behind it.

const GO := Color(0.55, 0.95, 0.45)
const NO := Color(1.00, 0.36, 0.30)
## How strongly the inside is tinted, and how strongly the edge is drawn, at the
## top of its breath. The edge is what reads; the fill only says which cell.
const FILL := 0.22
const EDGE := 0.85
## Seconds for one breath. Slower than the highlight on a prop, because this is
## a standing answer rather than a "this one".
const BREATH := 1.6

var _cell := Vector2i.ZERO
var _ok := false
var _time := 0.0


func _ready() -> void:
	visible = false


## Marks a cell, or moves the mark. Cheap to call every frame with the same
## answer, which is how `main.gd` calls it.
func show_at(cell: Vector2i, ok: bool) -> void:
	if visible and cell == _cell and ok == _ok:
		return
	_cell = cell
	_ok = ok
	visible = true
	queue_redraw()


func clear() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var tone := GO if _ok else NO
	var breath := 0.75 + 0.25 * sin(_time * TAU / BREATH)
	var box := Rect2(Grid.cell_to_world(_cell) - Vector2(Grid.TILE_SIZE) * 0.5,
		Vector2(Grid.TILE_SIZE))
	draw_rect(box, Color(tone, FILL * breath))
	# Inset half a pixel so a one-pixel line lands on whole pixels.
	draw_rect(box.grow(-0.5), Color(tone, EDGE * breath), false, 1.0)
```
<!-- /código -->

En `scenes/main.tscn` añade un `Node2D` llamado **`Plot`** con ese script, debajo
de `Shoals` y antes de `Walls` y `Entities`, para que el cavernícola se ponga
encima de la marca y no detrás:

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]
[ext_resource type="Script" path="res://scripts/plot.gd" id="14_plot"]
[ext_resource type="PackedScene" path="res://scenes/bench.tscn" id="15_bench"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Plot" type="Node2D" parent="."]
script = ExtResource("14_plot")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Labrar, sembrar y cosechar

Todo esto vive en `main.gd`, que es quien gasta energía. Hay cuatro bloques de
cambios; como siempre, cada función que aparece se sustituye entera.

Primero, el estado y la marca. `TILL_ENERGY`, `PLANT_ENERGY` y `HARVEST_ENERGY`
son lo que cuesta cada paso. Casi todo el precio está en labrar, que es donde
está el trabajo, y el surco sobrevive a la cosecha, así que un campo cuesta cavar
una vez.
`_crops` guarda los cultivos por casilla y `_tilled` las casillas labradas: aquí
vive la regla, y en `ground.gd` sólo el aspecto. `SEED_CHANCE` es la probabilidad
de que un arbusto dé una semilla además de hierba, que es de donde salen todas al
principio.

En `_ready` se conectan las señales `seed_picked` del HUD y del inventario a
`_sow_with`, se le dice al `Streamer` que no ponga props donde hay un cultivo ni donde has labrado, y se
pinta la fila de semillas. `_process` llama a `_mark_plot`, que pregunta lo mismo
que preguntarán labrar y sembrar (`_sowable`), para que el color no prometa lo que
la tecla niega. Con el grano en la mano (`Bag.GRAIN`) pregunta lo de sembrar: surco
abierto, sin cultivo y con semilla. Y `_walkable` deja pasar por encima de un cultivo.

<!-- código: scripts/main.gd CropScene TILL_ENERGY PLANT_ENERGY HARVEST_ENERGY SEED_CHANCE _plot _crops _tilled _ready _process _mark_plot _walkable -->
**`scripts/main.gd`** (cambios)

```gdscript
const CropScene := preload("res://scenes/crop.tscn")

const CHUNK := 10
```

**`scripts/main.gd`** (cambios)

```gdscript
## What breaking the ground takes out of you, what dropping a seed into the open
## furrow does, what pulling a ripe plant up does, and what banking a fire up and
## getting it lit does.
##
## Tilling and sowing used to be one action costing one price, and splitting them
## put nearly all of that price on the tilling - which is where it belongs. The
## work in a field is the digging; the seed is a flick of the wrist. And the
## furrow survives the harvest, so a field costs the three once and the one every
## time after that.
const TILL_ENERGY := 3
const PLANT_ENERGY := 1
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3


const FIRE_ASKS := 80.0

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50


@onready var _ground: Node2D = $Ground
@onready var _plot: Plot = $Plot
```

**`scripts/main.gd`** (cambios)

```gdscript
var _crops := {}  # Vector2i -> Node2D
var _streamer := Streamer.new()


var _bag := Bag.new()
## The cells you have broken the ground on. A seed only takes in one of these, and
## a harvest leaves the cell in it - the furrow outlasts what grew in it, which is
## what makes a field a field rather than a thing you dig again every morning.
##
## Only the rule lives here. What tilled soil *looks* like is `ground.gd`'s own
## record, because the ground is drawn from the camera out and this dictionary is
## read by the player's feet.
var _tilled := {}


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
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
	# What he says out loud the first time.
	_thought.use_voice(_says)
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
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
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
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_wake()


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


func _aim(cell: Vector2i) -> void:
	...


## With the hoe in your hands, says on the ground whether the cell under you would
## take a furrow - or, already broken, a seed. Asks `_sowable`, the same question
## `_till` and the seed key ask, so the colour cannot promise what the key refuses.
## With seed in your hands, the same mark says whether it would go in here: an
## open furrow, nothing growing in it, and a grain left to sow (`_intent`'s and
## `_sow`'s questions).
func _mark_plot(cell: Vector2i) -> void:
	if _bag.held == Bag.GRAIN:
		_plot.show_at(cell, _tilled.has(cell) and not _crops.has(cell)
			and _bag.seeds_of(_bag.sowing) > 0)
		return
	if _bag.held != Toolkit.HOE or _bag.tools.get(Toolkit.HOE, 0) <= 0:
		_plot.clear()
		return
	_plot.show_at(cell, _sowable(cell))


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## what you put on it.
func _walkable(cell: Vector2i) -> bool:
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
	if _fires.has(cell):
		return false
	if _covered(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_streamer.props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	return not Harvestable.blocks(_prop_kind(cell))
```
<!-- /código -->

Ahora, labrar y sembrar. `_sowable` es la pregunta común: que la zona lo admita y
que no haya nada encima, ni un prop, ni un fuego, ni el suelo de una casa.
Ninguna de las dos tiene tecla propia: las dos son `gather` (E) cuando no hay
nada que trabajar bajo los pies, la misma regla que ya sigue la caña. En
`_intent`, lo que llevas en las manos y lo que pisas deciden qué significa la
tecla: junto a un fuego encendido, primero que nada, duermes; con la caña junto
al agua, pescas; con la semilla en la mano sobre un surco abierto sin nada
plantado, «Sembrar» (`_sow`); con la azada en la mano, «Arar» (`_till`). Sembrar
pide la semilla en la mano como labrar pide la azada: abres el surco con la
azada, pulsas `6` y siembras.

`_sow` pide semilla del cultivo elegido (si no, destellan las semillas) y
energía, y después de la acción `_place_crop` pone la planta con la hora del
reloj.

<!-- código: scripts/main.gd _sowable _till _sow _place_crop _intent -->
**`scripts/main.gd`** (cambios)

```gdscript
## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it.
func _sowable(cell: Vector2i) -> bool:
	if not World.sowable(cell) or _crops.has(cell) or _streamer.props.has(cell) \
			or _fires.has(cell):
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
	if not _has_energy(TILL_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(TILL_ENERGY)
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)
	_tilled[cell] = true


## Drops a seed into the open furrow underfoot. Everything it needs has
## somewhere to say so.
func _sow(cell: Vector2i) -> void:
	# The seed is the one in your hands (`SEED_KEY`), of the crop chosen in the
	# inventory: which crop is a setting, but taking seed up to sow is a choice
	# you make while working, the same as taking up the hoe.
	if _bag.seeds_of(_bag.sowing) <= 0:
		_hud.deny_seed()
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	var sown := _bag.sowing
	_bag.take_seed(sown)
	# The last grain may have emptied the hand as well as the slot.
	_show_tools()

	await _player.action_hit

	_sound.play(&"sembrar")
	_place_crop(cell, sown, _clock.now())


## A crop of `kind`, sown at `sown` on the clock, growing on a cell.
func _place_crop(cell: Vector2i, kind: int, sown: float) -> void:
	var crop := CropScene.instantiate()
	crop.kind = kind
	crop.clock = _clock
	crop.sown = sown
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	...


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
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
	# An open furrow takes the seed in your hands, and the hoe breaks new ground.
	if _bag.held == Bag.GRAIN and _tilled.has(cell) and not _crops.has(cell):
		return ["Sembrar", _sow.bind(cell)]
	if held == Toolkit.HOE and not _tilled.has(cell) and _sowable(cell):
		return [Toolkit.KINDS[held]["verb"], _till.bind(cell)]
	return []
```
<!-- /código -->

En `_intent`, el cultivo maduro va antes que los objetos, con la palabra
«Cosechar»: está en una casilla en la que no puede haber nada más, así que no hay
ambigüedad. `_harvest` lo arranca y
devuelve sus granos a la bolsa; si ya llevas diez de ese cultivo, se niega antes
de gastar nada, con el mismo gesto de esfuerzo que la bolsa llena de la lección 11.
El surco se queda, así que el siguiente grano entra directamente.

`_on_gathered` reparte la semilla de los arbustos, `_sow_with` cambia el cultivo
elegido desde el inventario y te pone un puñado en la mano, y se niega en voz alta
si no tienes de ése, porque un botón que no hace nada parece roto. En
`_unhandled_input`, la tecla `SEED_KEY` entra en el diccionario de teclas con
`Bag.GRAIN`; `_hold` la acepta, o se niega con `deny_seed` si no hay semilla.
`_show_tools` llama también a `_show_seeds`, porque el hueco de la semilla se
ilumina cuando la tienes en la mano, y al jugador le dice que con grano en la
mano se anda con las manos vacías (`maxi(_bag.held, Toolkit.NONE)`).
`_aim` ilumina un cultivo maduro como ilumina un árbol, y `_refresh_craft` le pasa
las semillas al inventario.

<!-- código: scripts/main.gd _harvest _give_seed _on_gathered _sow_with _show_seeds _unhandled_input _hold _show_tools _aim _refresh_craft -->
**`scripts/main.gd`** (cambios)

```gdscript
## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building or _handing:
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	# A key for each thing the hands can hold: `0` for nothing, a tool's number
	# plus one for the tool, and `SEED_KEY` for the seed - whichever crop the
	# inventory is set to, so one key however many crops there are.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE,
		"slot_%d" % ToolSlot.SEED_KEY: Bag.GRAIN}
	for kind in Toolkit.KINDS:
		keys["slot_%d" % (kind + 1)] = kind
	for key: String in keys:
		if event.is_action_pressed(key):
			_hold(keys[key])
			get_viewport().set_input_as_handled()
			return


## Lights up whatever the action key would act on, and nothing at all when the
## answer is nothing.
##
## The order is the same order `_on_gather_requested` resolves in, and that is not
## a coincidence: if the two disagreed, the highlight would be lying about what the
## key does.
##
## `_lit` is remembered because something that was brightened has to be put back,
## and the thing that brightened it is the only one who knows.
##
## There used to be a box round the cell under your feet as well, kept for the one
## case where the cell *was* the target: bare ground about to be sown. It is gone.
## The box was on screen the whole time you were walking, which made it furniture
## rather than information - and what it said, you already knew, because it was
## drawn around your own feet. Silence when there is nothing to act on is the
## louder signal.
func _aim(cell: Vector2i) -> void:
	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop: Harvestable = _streamer.props.get(_target(cell))
	var person := _village.ahead(false)
	if person:
		aim = person
	elif crop and crop.ripe():
		aim = crop
	elif prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)


func _work(at: Vector2i) -> void:
	...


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
	_give_seed(still.kind, still.harvest())
	still.queue_free()


## Grain into the bag, from a harvest or a bush.
func _give_seed(kind: int, amount: int) -> void:
	_bag.give_seed(kind, amount)
	_show_seeds()


## Chooses, in the inventory, which crop the next seed comes from, and puts a
## handful of it in your hands: choosing what to sow is about to sow it.
##
## Refuses out loud rather than silently, because a button that does nothing is
## indistinguishable from one that is broken: picking barley with none in the
## bag has to say *no barley*.
func _sow_with(kind: int) -> void:
	if _bag.seeds_of(kind) <= 0:
		_hud.deny_seed()
		return
	_bag.sowing = kind
	_bag.held = Bag.GRAIN
	_show_tools()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_bag.all_seeds(), _bag.sowing, _bag.held == Bag.GRAIN)


## Puts something in your hands: a tool, the seed, or nothing (`Toolkit.NONE`,
## the `0` key) - which is what bare-handed work is done with, so it is a
## choice of its own rather than pressing a tool's key again to put it down.
## Reaching for a tool you have not made does nothing at all; for seed you have
## none of, it says so, like every refusal about seed.
func _hold(kind: int) -> void:
	if kind == Bag.GRAIN and _bag.sowing == Crop.NONE:
		_hud.deny_seed()
		return
	if kind >= 0 and not _bag.tools.has(kind):
		return
	_bag.held = kind
	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_bag.tools, _bag.held)
	# The seed slot lights with the seed in hand, so it hears too.
	_show_seeds()
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with. A handful of grain is walked
	# with bare hands.
	_player.holding = maxi(_bag.held, Toolkit.NONE)


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions)
	_hud.show_mission(_tracked_mission(missions))


## Into the bag, as much as fits: what does not is left where it fell. The
## refusal is asked before any work starts (`_full`), so this only clips the last
## armful - three logs off a tree with two places left in the bag.
func _on_gathered(resource: StringName, amount: int) -> void:
	_bag.add(resource, amount)
	_show_stock(resource)
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
```
<!-- /código -->

Por último, el granero como almacén: dentro, junto a las tinajas, `E` vacía en ellas
todos los granos de la bolsa (`Bag.SEEDS`) y la hierba que lleves, de una vez. Se
entrega como en los otros almacenes, con los brazos tendidos hacia el montón
(`Player.GIVE`), pero las semillas no tienen dibujo propio, así que de ellas no
vuela nada: sólo la hierba, si la hay. `_storable` y `_store` aprenden la semilla
(y `_show_seeds` en vez de `_show_stock` para ella), y `_show_round` la dibuja con
la bolsa; lo demás de `_intent_indoors` (el maestro, el hogar) sigue igual.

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
		return &"bag" if keeps == Bag.SEEDS else Handover.ICONS[keeps])
	host.say([[KeyPad.keyed(row["heap"])] + signs + [&"arrow", &"store"]])


## What the store here would take off you if you pressed the action key now -
## every one of its materials (seed, in the granary, and herbs) that you have
## some of in the bag, with you beside its heap - or nothing.
func _storable() -> Array:
	if not _room.at_store(_player.position):
		return []
	return (_inside_of.row()["stores"] as Array).filter(func(keeps: StringName) -> bool:
		return _bag.has_for(keeps))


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
		if material != Bag.SEEDS:
			flying[material] = _bag.carried[material]
	if not flying.is_empty():
		Handover.pay(_entities, flying, _player.position, heap - Handover.HANDS)
	await _player.action_hit
	_sound.play(&"recoger")
	for material: StringName in keeps:
		_bag.put_away(material)
		if material == Bag.SEEDS:
			_show_seeds()
		else:
			_show_stock(material)
```
<!-- /código -->

El `Streamer` sólo cambia de comentario: lo que no puede compartir casilla con un
prop ahora incluye un cultivo.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
## Whether a cell has something of yours on it that no prop can share: a crop, a
## fire, a building.
var taken: Callable
```
<!-- /código -->

## Bruk y el granero

Bruk es una fila nueva en `Folk.KINDS`, `FARMER`, con las mismas columnas que los
otros maestros: enseña la azada, quiere el granero en `World.VILLAGE[&"granero"]`
y viene después de Ameka (`after: FISHER`). Su dibujo es `villager_01.png`, porque
su número es su hoja. Su oficio es recolectar hierba de las matas (`BUSH`, y
también las peladas, `PICKED_BUSH`, que vuelven a crecer), con hojas en cada
golpe.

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
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond, and the farmer, who teaches the hoe after her and
## wants a granary.
const FISHER := 0
const FARMER := 1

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

Trabaja en el matorral, al este del granero: otra línea en `data/lugares.txt`.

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
```
<!-- /código -->

Su rutina es la de todos: a trabajar al matorral desde el amanecer, al corro del
fuego al atardecer y a dormir al anochecer. Crea `data/rutinas/bruk.txt`:

<!-- código: data/rutinas/bruk.txt -->
**`data/rutinas/bruk.txt`**

```text
# La rutina de Bruk, el labrador. Mira data/rutinas/ameka.txt para lo que
# significa cada cosa.

Amanecer:   matorral   trabajar
Atardecer:  fuego      corro
Anochecer:  casa       dormir
```
<!-- /código -->

El granero es otra fila de `House.KINDS`, sobre pilotes, con tres etapas
(plataforma, paredes y techo), un dibujo por etapa (`granary.png`) y `stores`
`[Bag.SEEDS, &"herb"]`: las semillas de Bruk y la hierba que él mismo recoge. No es un cobertizo abierto: es una choza con una puerta de verdad,
así que lleva las paredes y la puerta de la casa (`WALLED_IN`, `DOOR`) y sólo se
entra por ella. El fichero va entero porque cambia mucho:

<!-- código: scripts/house.gd -->
**`scripts/house.gd`**

```gdscript
class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## It used to be drawn - log walls rising up the screen from their ground lines, a
## thatch roof in courses, a ridge pole - because a hut is a box and a pitched
## roof and drawing it meant it would fit whatever `SIZE` was. PixelLab drew all
## three stages of it in the same three-quarter view the rest of the game is seen
## in, with more in them than the drawing ever had, and `SIZE` had been three since
## the day it was written. So the stages are pictures now, one per row of
## `house.png`, and the finished house has smoke coming out of it, which is the
## one thing that says somebody lives there. The house grew to five cells, and
## PixelLab drew it again, bigger - but at an angle, a diagonal house in a game
## seen from the front, so it filled the bottom of its square and left the back
## two rows empty. It is drawn a third time now, square on, as wide as its five
## cells and as tall as them, and its smoke is drawn here: PixelLab's came out
## as white sticks, so it is a few puffs that rise, drift and thin out, the way
## the fire's glow is.
##
## Its roof was a long ridge with tall plank gables at either end, which looked
## like one house cut out of a terrace. From the walls up it is drawn a fourth
## time, with a hipped roof - thatch down all four sides - and four walls of the
## same low height, so it stands on its own. Its door was then made big enough
## for him - in the finished picture by PixelLab, with the thatch lifted in an
## arch over it, and in the others by copying that door into them, because asked
## for separately each stage drew a door of its own width.
##
## And it goes up a picture at a time. It used to be the finished drawing cut
## off at a height, which put the top half of a door frame on bare earth; now
## every blow of the building puts up the next of `PICTURES`, each a PixelLab
## *state* of the finished house - asked for backwards, a piece taken away at a
## time, so they are all the same house on the same canvas.

## And there is more than one now. Urko's workshop goes up the same way, on the
## same five cells, a picture a blow - but it is a different building: an open
## shed on posts, then its thatch, then a bench, a sawhorse and a woodpile
## inside. So what differs between them is a row of `KINDS`, like everything
## else here, and the constants below are the house's row, kept by name because
## the house is what most of the game means by a house.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself. Five,
## where it was three: a house for a family in the middle of a clearing for a
## village, and big enough that walking round it to build it is a walk.
const SIZE := 5

const FLOOR := 0
const WALLS := 1
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
##
## `acts` is the gesture he works it with and `chips` what flies off each time -
## stones are set down crouching, logs are knocked in with both fists, and thatch
## is bent over and tucked - so that walking round the plot raising a stage looks
## like the stage it is.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## Where the house actually stands, in pixels from its node: the floor and its
## stone footing, read off the pictures. Not the five-cell square. The house is
## drawn square on and seen from above at an angle, so its floor is the front
## three rows of the square and the roof rises over the two behind - the square
## is what it covers, this is what it stands on, and the walk round it and its
## walls are this.
const PLAN := Rect2(-77.0, -14.0, 155.0, 95.0)

## The room inside the walls, where a night counts as a night under a roof.
const INSIDE := Rect2(-60.0, 2.0, 120.0, 62.0)

## The bottoms of the walls, which is what stops you: the back, the two sides,
## and the front either side of the doorway. Only once the walls are up.
const WALLED_IN := [
	Rect2(-77.0, -14.0, 155.0, 16.0), Rect2(-77.0, -14.0, 17.0, 95.0),
	Rect2(60.0, -14.0, 18.0, 95.0), Rect2(-77.0, 64.0, 58.0, 17.0),
	Rect2(19.0, 64.0, 59.0, 17.0),
]

## The doorway, between those two front walls: once the house is finished,
## stepping into it takes you indoors (`Interior`). As wide as the door drawn in
## it, which was made big enough for him - it used to be a hatch he could not
## have got his head through.
const DOOR := Rect2(-17.0, 66.0, 34.0, 15.0)
## Where he comes out: in front of the door, facing away from it.
const OUTSIDE := Vector2(0.0, 98.0)

## Where he goes to work on it, in pixels from the node, in the order he goes:
## round `PLAN` clockwise from the front, half a step outside it, stopping to
## work at the middle of each side (`true`) and only passing the corners
## (`false`), so he walks round the house rather than through it. It used to be
## the five-cell square, a step outside, which had him working the back of the
## floor from two cells behind it.
const ROUND := [
	[Vector2(0, 99), true], [Vector2(-95, 99), false], [Vector2(-95, 33), true],
	[Vector2(-95, -32), false], [Vector2(0, -32), true], [Vector2(96, -32), false],
	[Vector2(96, 33), true], [Vector2(96, 99), false], [Vector2(0, 99), false],
]

## Every picture of it, left to right on one row of `house.png`, from PixelLab
## through `pixellab.py objects`, standing on their base `BASE` pixels down the
## cell. The base goes on the near edge of the plot, which is where the front of
## the house meets the ground.
##
## The first is the plot as it is before anything is paid for: earth marked out
## with a stake at each corner. Then four per stage, one for each blow of the
## walk round it (`ROUND`), the fourth being the stage done: the footing, a
## third of the floor, two thirds, the floor; posts, the walls a third up, two
## thirds, full height; the bare rafters, the eaves thatched, two thirds, the
## finished house.
const SHEET := preload("res://assets/house.png")
const PICTURES := 13
const BLOWS := 4
const BASE := 167.0
## The first picture with walls high enough to hide him behind them, and so the
## first that fades while he is inside.
const WALLED := 6

## Where the smoke comes out, from the top left of the picture: the middle of
## the ridge, read off the sheet by eye.
const CHIMNEY := Vector2(104.0, 5.0)
## How many puffs are in the air at once, how long each one lasts, how high it
## gets and how far the wind takes it.
const PUFFS := 4
const PUFF_LIFE := 3.2
const PUFF_RISE := 30.0
const PUFF_DRIFT := 9.0
const SMOKE := Color(0.86, 0.85, 0.82)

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

## The stores the later teachers want, a picture a stage (`blows` 1): the
## first teachers' buildings have two pictures a stage, and these - asked for
## when every picture was ten of PixelLab's generations - have the footing, the
## frame and the finished thing. Bruk's granary on its stilts, where the seed is
## kept, and Ameka's fishing hut with its drying racks.
const GRANARY_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 6, &"herb": 6}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]
const FISHERY_STAGES := [
	{"name": "Postes", "costs": {&"wood": 8}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Armazón", "costs": {&"wood": 8, &"herb": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## A shed's walls: the house's back and sides (`WALLED_IN`), and no front.
const SHED_WALLS := [WALLED_IN[0], WALLED_IN[1], WALLED_IN[2]]
## The way into a shed: the whole front of its floor, between the side walls.
## It was only the middle, and a shed you could walk into anywhere under its
## roof without being in its room was a shed with an invisible front wall.
const SHED_DOOR := Rect2(-60.0, 44.0, 120.0, 30.0)
## The stoneyard is drawn with a low stone wall across the left of its front and
## the cut blocks heaped across the right, so those stop you and the way in is
## the gap between them, read off the picture.
const STONEYARD_WALLS := [WALLED_IN[0], WALLED_IN[1], WALLED_IN[2],
	Rect2(-77.0, 64.0, 41.0, 17.0), Rect2(38.0, 64.0, 40.0, 17.0)]
const STONEYARD_DOOR := Rect2(-36.0, 44.0, 74.0, 30.0)

const HOME := 0
const WORKSHOP := 1
const STONEYARD := 2
const GRANARY := 3
const FISHERY := 4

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
}

## How far over the top of the picture its balloon's tail ends, in pixels.
const ASK_ABOVE := -6.0
## And over the back of the plot, before there is a picture to go over.
const ASK_OVER_PLOT := 14.0
## How far from its floor he can be for it to ask, in pixels.
const NEAR := 72.0

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on, and which of `KINDS` it is. Set both
## before adding the node to the tree.
var origin := Vector2i.ZERO
var kind := HOME

var _built := 0
## What has been handed over towards the next stage, by material. A building
## takes its materials as you bring them, a bagful at a time, so a stage can ask
## for more than a bag holds; it is built once nothing is missing.
var given := {}
## The balloon over it saying what it still wants, and what it said last.
var _asking: Speech
var _asked := {}
## How much of the next stage is up, while he is building it: 0 is none of it,
## and a quarter more with every blow.
var _rising := 0.0
## Whether the plot is asking to be built on: it pulses, the way a prop does
## when `E` is aimed at it, once you are carrying a floor's worth.
var _beckon: Tween
var _glow := Color.WHITE
## The walls' body, and whether it is held open while he builds: the walk round
## the house starts wherever he pressed the key, which may be on the plot.
##
## Its last shape is the whole floor (`PLAN`), and it is the only one that
## stops you until the building is finished: a building going up is somewhere
## you walk round, not into. Its walls came up round you a stage at a time, and
## between two stages there was nothing to stop you walking in through the gap
## left for the door and finding yourself walled in when the next one went up.
var _body: StaticBody2D
var _site_shape: CollisionShape2D
var _open := false
var _time := 0.0
var _roof := 1.0
var _roof_wanted := 1.0
var _fade: Tween


## Every cell a house centred here would cover. Static because the check for
## whether there is room has to happen *before* there is a house to ask.
static func footprint(centre: Vector2i) -> Array:
	var cells := []
	var reach := SIZE / 2
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(centre + Vector2i(x, y))
	return cells


func _ready() -> void:
	# A plot with nothing on it but its stakes: the floor is the first thing
	# that is built, and it is built the way the other two are.
	set_process(false)
	_body = StaticBody2D.new()
	for wall: Rect2 in row()["walls"]:
		_body.add_child(Grid.box(wall))
	_site_shape = Grid.box(PLAN)
	_body.add_child(_site_shape)
	add_child(_body)
	_solidify()
	_asking = Speech.new()
	add_child(_asking)
	_place_asking()


## Its row of `KINDS`.
func row() -> Dictionary:
	return KINDS[kind]


## What each stage costs and how it is built.
func stages() -> Array:
	return row()["stages"]


## Whether the walls stop you: once they are up, and not while he is building.
func solid() -> bool:
	return _built > row()["solid_after"] and not _open


## Whether it is going up: something built, not finished, and not being built
## right now - when the whole floor stops you (`_site_shape`).
func under_way() -> bool:
	return _built > 0 and not finished() and not _open


## Holds the walls open while he walks round building, or shuts them again.
func hold_open(open: bool) -> void:
	_open = open
	_solidify()


func _solidify() -> void:
	if not _body:
		return
	for hold: CollisionShape2D in _body.get_children():
		if hold == _site_shape:
			hold.set_deferred("disabled", not under_way())
		else:
			hold.set_deferred("disabled", not solid() or not finished())


## Whether his feet are in the doorway of a finished house, which is going in.
func at_door(at: Vector2) -> bool:
	return finished() and row()["door"].has_point(at - position)


## Whether a point of the world is indoors.
func inside(at: Vector2) -> bool:
	return row()["inside"].has_point(at - position)


## Whether he is close enough for the action key to give it what it wants - a
## few steps from where it stands. The balloon saying what that is is up from
## anywhere; this is how near you have to be to answer it.
func near(at: Vector2) -> bool:
	return PLAN.grow(NEAR).has_point(at - position)


## Whether a cell is taken up by the house for someone walking round it: the
## cells whose middle is on its floor, once the walls are up.
func blocks(cell: Vector2i) -> bool:
	return (solid() or under_way()) and PLAN.has_point(Grid.cell_to_world(cell) - position)


## Only for the smoke, so only once there is a roof for it to come out of.
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## What the next stage still wants: its costs, less what has been given. Empty
## when it has everything, and when there is no next stage.
func needs() -> Dictionary:
	if finished():
		return {}
	var out := {}
	var costs: Dictionary = stages()[next_stage()]["costs"]
	for resource: StringName in costs:
		var short: int = costs[resource] - given.get(resource, 0)
		if short > 0:
			out[resource] = short
	return out


## Takes `amount` of a material towards the next stage.
func give(resource: StringName, amount: int) -> void:
	if amount > 0:
		given[resource] = given.get(resource, 0) + amount


## Where the balloon hangs: over the stakes while it is a plot, whose picture
## is mostly empty sky, and over the roof once there is anything standing.
func _place_asking() -> void:
	if _built == 0:
		_asking.above = -PLAN.position.y + ASK_OVER_PLOT
	else:
		_asking.above = row()["base"] - SIZE * Grid.TILE_SIZE.y * 0.5 + ASK_ABOVE


## Says over itself what it still wants, or stops saying it. Pictures, like
## everybody: a count and a glyph a material, then the building it makes.
## Asked every frame, so it only speaks up when what it would say changes.
func ask(on: bool) -> void:
	var wanted := needs() if on else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_asking.release()
	else:
		_asking.hold(Speech.signs(wanted) + [&"arrow", &"house"])


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < stages().size() else DONE


func finished() -> bool:
	return _built >= stages().size()


## How many stages are up, for a saved game.
func built() -> int:
	return _built


func advance() -> void:
	_built += 1
	given = {}
	_place_asking()
	_rising = 0.0
	_solidify()
	set_process(finished() and row()["chimney"] != null)
	queue_redraw()


## Raises the stage being built to `part` of the way up, while he works on it.
func rise(part: float) -> void:
	_rising = part
	queue_redraw()


## Which picture is up: the plot, or how far the building has got, a picture a
## blow.
func picture() -> int:
	var blows: int = row()["blows"]
	return mini(_built * blows + roundi(_rising * blows), row()["pictures"] - 1)


## Makes the empty plot pulse, or stops it. Only ever the plot: once the floor
## is going in there is no doubt left about where the house is.
func beckon(on: bool) -> void:
	on = on and _built == 0 and _rising == 0.0
	if (_beckon != null) == on:
		return
	if _beckon:
		_beckon.kill()
		_beckon = null
		_set_glow(Color.WHITE)
		return
	_beckon = create_tween().set_loops()
	_beckon.tween_method(_set_glow, Color.WHITE, Harvestable.LIT, Harvestable.PULSE)
	_beckon.tween_method(_set_glow, Harvestable.LIT, Color.WHITE, Harvestable.PULSE)


func _set_glow(value: Color) -> void:
	_glow = value
	queue_redraw()


func covers(cell: Vector2i) -> bool:
	var away := cell - origin
	var reach := SIZE / 2
	return absi(away.x) <= reach and absi(away.y) <= reach


## Fades the roof while you are under it. Without this the house would be a place
## you can only be told you are inside of.
func show_inside(inside: bool) -> void:
	var wanted := ROOF_INSIDE if inside else 1.0
	if is_equal_approx(_roof_wanted, wanted):
		return
	_roof_wanted = wanted
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_roof, _roof, wanted, FADE)


func _set_roof(value: float) -> void:
	_roof = value
	queue_redraw()


## The picture it is up to, faded while you are inside it once it has walls to
## hide you - a floor has nothing to see through.
func _draw() -> void:
	var sheet: Texture2D = row()["sheet"]
	var size := sheet.get_size() / Vector2(row()["pictures"], 1)
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	var at := Vector2(-size.x * 0.5, front - row()["base"])
	var shown := picture()
	var tone := Color(_glow, _roof if shown >= row()["walled"] else 1.0)
	draw_texture_rect_region(sheet, Rect2(at, size),
		Rect2(Vector2(shown, 0) * size, size), tone)
	if finished() and row()["chimney"] != null:
		_smoke(at + row()["chimney"])


## Puffs on a staggered loop: each one is born small at the chimney, swells,
## leans with the wind and fades, and the next one is already on its way. Whole
## pixels, like everything else drawn over the art.
func _smoke(from: Vector2) -> void:
	var tone := Color(SMOKE, SMOKE.a * _roof)
	for i in PUFFS:
		var age := fmod(_time / PUFF_LIFE + float(i) / PUFFS, 1.0)
		var where := from + Vector2(sin(age * 4.0 + i) * 2.0 + age * PUFF_DRIFT,
			-age * PUFF_RISE)
		draw_circle(where.round(), roundf(2.0 + age * 3.5),
			Color(tone, tone.a * 0.8 * (1.0 - age)))
```
<!-- /código -->

Y su habitación (`assets/interior/granary.png`): las tinajas y sacos de semilla
junto a la pared izquierda, que son el almacén, cestos, una olla grande y un
molino de mano.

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
## fire pit, a pot, the nets, a stump and a bucket.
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
}
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Recoge hierba de unos cuantos arbustos: más o menos la mitad dan
también una semilla, y aparece en el hueco de la derecha de la barra con su
número debajo. La línea del panel dice cuál está elegida.

Bruk llega cuando Ameka te ha enseñado la caña. Cuando tengas la azada, cógela
(**5**) y camina por la llanada: la casilla bajo tus pies se marca en verde, y en
el bosque o la playa en rojo. **E** labra la casilla. Pulsa **6** para coger
semilla y **E** encima del surco siembra en él el cultivo elegido. Sin semilla,
destella el hueco. Abre el inventario (**I**) y elige otro cultivo: el hueco
cambia, y ya lo tienes en la mano.

Duerme una noche y vuelve: las plantas habrán crecido. Las maduras se mecen y se
iluminan al acercarte; **E** las cosecha y devuelve varios granos. Con diez de un
cultivo en la bolsa ya no cabe más: llévalos al granero. Dentro, junto a las
tinajas, **E** tiende los brazos hacia ellas y los granos pasan de la bolsa al
almacén, y con ellos la hierba que llevaras.

Con el granero levantado, Bruk sale al matorral, recolecta entre hojas que
saltan y vuelve a casa con hierba en los brazos.
