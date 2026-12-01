# 50. La casa primero

Al empezar no sabe hacer ninguna herramienta. Lo primero que quiere es un techo,
y levantarlo es como va aprendiendo.

## La parcela

La casa ya no se funda donde pulses `B`. Su sitio está marcado desde el
principio, seis casillas al norte de donde despiertas (`World.PLOT`): un cuadro
de tierra con una estaca en cada esquina y una cuerda. `main.gd` crea la casa en
`_ready`, justo después de la hoguera del claro, así que `_house` ya no es nunca
nulo; una casa sin nada construido **es** la parcela. `B` solo construye si estás
dentro de ella.

## Lo que piensa, en dibujos

No sabe hablar, así que lo que piensa sobre su vida lo piensa en dibujos de su
época. Una fila de `Thought.HINTS` con columna `draws` se muestra como una hilera
de pictogramas sobre una losa de piedra (`Bubble.show_signs`), y su `text` solo
dice qué significan, para quien lea la tabla.

Los pictogramas son de PixelLab: un `create_1_direction_object` de 32 píxeles con
una descripción por objeto (*"prehistoric cave painting pictogram, red ochre..."*:
una choza, troncos, una piedra, hierba, la parcela, una flecha, un más, el hacha,
el pico, la azada, la caña y la hoguera). Una llamada da 64 candidatos por 10
generaciones; los doce primeros son los pedidos y el resto se guarda en
`art_src/pixellab/glyphs/_all` por si hacen falta. La hoja:

```bash
python3 tools/pixellab.py objects art_src/pixellab/glyphs ui/glyphs.png \
    "house&wood&stone&herb&plot&arrow&plus&axe&pick&hoe&rod&fire"
```

Con `&`, porque cada dibujo tiene que quedarse donde PixelLab lo puso en su
lienzo: la flecha flota en medio, no se apoya en el suelo.

- Al despertar: madera, piedra y hierba → casa (`casa`).
- Con lo del suelo en la bolsa: piedra, madera → parcela (`cimientos`), y la
  parcela late, como un prop al que apuntas (`House.beckon`).
- Al terminar cada fase, cada herramienta que enseña: piedra + palo → hacha.

## Aprender las herramientas

`Toolkit.KINDS` tiene dos columnas nuevas: `learnt`, la fase de la casa tras la
cual sabe hacerla, e `idea`, el pensamiento con que se le ocurre. El suelo enseña
el hacha y el pico; las paredes, la hoguera y la caña; el tejado, la azada.

Lo que sabe **no se guarda**: `Toolkit.known(kind, built)` lo deduce de cuántas
fases hay levantadas. El taller oculta lo que no sabe (y dice *Aún no sé hacer
nada* al principio), `_on_craft_requested` lo rechaza, y los pensamientos que
hablan de fabricar algo (`hacha`, `pico`, `azada`, `rio`, `taller`) esperan a
`_knows`. Cansado sin saber hacer una hoguera, piensa en el fuego del claro
(`cansado_fuego`).

## La casa, dibujada otra vez

La casa de cinco casillas estaba dibujada en diagonal en un juego que se ve de
frente: llenaba la parte de abajo de su cuadro y dejaba vacías las dos filas de
atrás, así que parecía más pequeña que el sitio que ocupaba. Se pidió otra vez
con `create_image_pro` a 160x176, de frente y tan alta como ancha, y ahora llena
su cuadro.

Y se levanta **un dibujo por golpe**, en lugar del dibujo final cortado a una
altura. Son trece (`House.PICTURES`), en una fila de `house.png`: la parcela, y
cuatro por fase (`BLOWS`), uno por cada lado de la casa al que se acerca a
trabajar. `House.picture()` dice cuál toca.

Se hicieron como **estados** de PixelLab de la casa terminada, pedidos hacia
atrás, quitando algo cada vez: el tejado a dos tercios, a un tercio, solo los
cabrios, sin tejado, paredes a dos tercios, a un tercio, postes, el suelo. Así
son la misma casa sobre el mismo lienzo. El suelo fue la excepción: PixelLab lo
dibujaba cada vez más hondo que el suelo terminado. Así que el zócalo es el suelo
terminado con el interior repintado de tierra (`inpaint_image`, que no toca nada
fuera de la máscara), las estacas son eso otra vez, y el suelo a un tercio y a
dos tercios son el suelo terminado delante de una línea irregular y el zócalo
detrás. Se guardan como `home_00` a `home_12`:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects house.png \
    "home_00&home_01&home_02&home_03&home_04&home_05&home_06&home_07&home_08&home_09&home_10&home_11&home_12"
```

`BASE` pasa a 175, que es lo que imprime el script, y la chimenea a la mitad de
la cumbrera.

## Dónde está la casa de verdad

Vista de frente y desde arriba, la casa se apoya en la parte de **delante** de
su cuadro de 5x5: el suelo ocupa las tres filas de abajo y el tejado tapa las
dos de atrás. El cuadro sigue siendo lo que cubre (nada crece ni se coloca ahí),
pero lo que pisa es `House.PLAN`, el rectángulo del suelo leído en los dibujos.
Dos cosas salen de ahí:

- **La vuelta de la obra.** `ROUND` ya no está en casillas alrededor del cuadro,
  sino en píxeles alrededor de `PLAN`, a medio paso de su borde. Antes, el lado
  de atrás del suelo lo trabajaba desde dos casillas más atrás. Acaba en la
  puerta y no donde empezó, porque donde empezó puede haber ahora una pared.
  Por eso `B` también vale a un paso de la casa (`at_hand`).
- **Las paredes paran.** Con las paredes levantadas, un `StaticBody2D` con cinco
  rectángulos (`WALLED_IN`: la de atrás, las dos de los lados y la de delante a
  cada lado de la puerta) te impide atravesarlas. Mientras construye se abre
  (`hold_open`). Los aldeanos dan por ocupadas las casillas del suelo
  (`blocks`), y una noche cuenta como bajo techo solo dentro de `INSIDE`.

## Los ficheros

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
## And it goes up a picture at a time. It used to be the finished drawing cut
## off at a height, which put the top half of a door frame on bare earth; now
## every blow of the building puts up the next of `PICTURES`, each a PixelLab
## *state* of the finished house - asked for backwards, a piece taken away at a
## time, so they are all the same house on the same canvas.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself. Five,
## where it was three: a house for a family in the middle of a clearing for a
## village, and big enough that walking round it to build it is a walk.
const SIZE := 5

const FLOOR := 0
const WALLS := 1
const ROOF := 2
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
	Rect2(60.0, -14.0, 18.0, 95.0), Rect2(-77.0, 64.0, 64.0, 17.0),
	Rect2(13.0, 64.0, 65.0, 17.0),
]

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
const BASE := 175.0
## The first picture with walls high enough to hide him behind them, and so the
## first that fades while he is inside.
const WALLED := 6

## Where the smoke comes out, from the top left of the picture: the middle of
## the ridge, read off the sheet by eye.
const CHIMNEY := Vector2(104.0, 12.0)
## How many puffs are in the air at once, how long each one lasts, how high it
## gets and how far the wind takes it.
const PUFFS := 4
const PUFF_LIFE := 3.2
const PUFF_RISE := 30.0
const PUFF_DRIFT := 9.0
const SMOKE := Color(0.86, 0.85, 0.82)

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on. Set it before adding the node to the tree.
var origin := Vector2i.ZERO

var _built := 0
## How much of the next stage is up, while he is building it: 0 is none of it,
## and a quarter more with every blow.
var _rising := 0.0
## Whether the plot is asking to be built on: it pulses, the way a prop does
## when `E` is aimed at it, once you are carrying a floor's worth.
var _beckon: Tween
var _glow := Color.WHITE
## The walls' body, and whether it is held open while he builds: the walk round
## the house starts wherever he pressed the key, which may well be indoors.
var _body: StaticBody2D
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
	for wall: Rect2 in WALLED_IN:
		var shape := RectangleShape2D.new()
		shape.size = wall.size
		var hold := CollisionShape2D.new()
		hold.shape = shape
		hold.position = wall.get_center()
		_body.add_child(hold)
	add_child(_body)
	_solidify()


## Whether the walls stop you: once they are up, and not while he is building.
func solid() -> bool:
	return _built > WALLS and not _open


## Holds the walls open while he walks round building, or shuts them again.
func hold_open(open: bool) -> void:
	_open = open
	_solidify()


func _solidify() -> void:
	if not _body:
		return
	for hold: CollisionShape2D in _body.get_children():
		hold.set_deferred("disabled", not solid())


## Whether a point of the world is indoors.
func inside(at: Vector2) -> bool:
	return INSIDE.has_point(at - position)


## Whether he is at the house, for building it: on its square, or within a step
## of where it stands - which is where every walk round it ends.
func at_hand(cell: Vector2i, at: Vector2) -> bool:
	return covers(cell) or PLAN.grow(Grid.TILE_SIZE.x).has_point(at - position)


## Whether a cell is taken up by the house for someone walking round it: the
## cells whose middle is on its floor, once the walls are up.
func blocks(cell: Vector2i) -> bool:
	return solid() and PLAN.has_point(Grid.cell_to_world(cell) - position)


## Only for the smoke, so only once there is a roof for it to come out of.
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < STAGES.size() else DONE


func finished() -> bool:
	return _built >= STAGES.size()


## How many stages are up, for a saved game.
func built() -> int:
	return _built


func advance() -> void:
	_built += 1
	_rising = 0.0
	_solidify()
	set_process(finished())
	queue_redraw()


## Raises the stage being built to `part` of the way up, while he works on it.
func rise(part: float) -> void:
	_rising = part
	queue_redraw()


## Which picture is up: the plot, or how far the building has got, a picture a
## blow.
func picture() -> int:
	return mini(_built * BLOWS + roundi(_rising * BLOWS), PICTURES - 1)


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
	var size := SHEET.get_size() / Vector2(PICTURES, 1)
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	var at := Vector2(-size.x * 0.5, front - BASE)
	var shown := picture()
	var tone := Color(_glow, _roof if shown >= WALLED else 1.0)
	draw_texture_rect_region(SHEET, Rect2(at, size),
		Rect2(Vector2(shown, 0) * size, size), tone)
	if finished():
		_smoke(at + CHIMNEY)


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

**`scripts/toolkit.gd`**

```gdscript
class_name Toolkit
extends RefCounted

## The five things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all five and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`5` work without a
## lookup table of its own - a fifth tool is a row here and one more line in the
## input map, and nothing else anywhere.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3
const HOE := 4

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the four differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two that help
## with no harvestable at all — and `acts` how the caveman moves while using it.
##
## The hoguera is the odd one and says something about the shape: it survives one
## "job", because its job is being put down. Carrying it and pressing the gather
## key plants it in the ground and it is gone from your hands, which is the same
## trick the rod pulled - what is in your hands decides what that key means - and
## it is why lighting a fire needed no key of its own either.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
##
## `learnt` is the `House` stage after which he knows how to make it, and `idea`
## the thought in which he works it out. He starts knowing none of them: the
## first thing he wants is a roof, and building it is how he learns - splitting
## stone for the floor gives him the axe and the pick, putting up walls the fire
## he can carry and the rod, and a roof over his head the time to till. Which
## tools he knows is not kept anywhere; it is read off how far the house has got,
## so there is nothing to save and nothing to fall out of step with it.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png"),
		"learnt": House.WALLS, "idea": &"idea_hoguera"},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png"),
		"learnt": House.FLOOR, "idea": &"idea_hacha"},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png"),
		"learnt": House.FLOOR, "idea": &"idea_pico"},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png"),
		"learnt": House.WALLS, "idea": &"idea_cana"},
	HOE: {"name": "Azada", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.TILL,
		"icon": preload("res://assets/ui/icon_hoe.png"),
		"learnt": House.ROOF, "idea": &"idea_azada"},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}


## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], RESOURCES[resource]])
	return " + ".join(parts)


## Whether a bag holds enough. Lives here rather than in each of the places that
## ask, so a greyed-out button and the refusal behind it can never disagree.
static func can_pay(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


static func cost_text(kind: int) -> String:
	return bill(KINDS[kind]["costs"])


static func affordable(carried: Dictionary, kind: int) -> bool:
	return can_pay(carried, KINDS[kind]["costs"])


## Whether he knows how to make a tool, with `built` stages of the house up.
static func known(kind: int, built: int) -> bool:
	return built > KINDS[kind]["learnt"]


## Draws a tool inside `box`, faded by `alpha`.
##
## These four used to be drawn here out of lines and triangles, on the grounds that
## a shape built from the table cannot fall out of step with it. What changed is
## that the tools stopped being icons: the caveman now holds them, drawn, in
## `player_tool.png`, and a line-drawn axe with a blade next to a sprite swinging a
## blunt stone mallet is exactly the falling out of step that reasoning was meant
## to prevent. So the picture comes from the same generated art as the sprite, and
## the table holds it in a column like everything else.
##
## Centred rather than stretched, because the icons are imported at the size the
## slot shows them: 22x20 after padding, the same in the quick bar and in the
## workshop. `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
```

**`scripts/thought.gd`**

```gdscript
extends CanvasLayer

## What the caveman works out for himself, once each.
##
## The game had a table of keys on the menu, which is where a manual goes and not
## where anybody reads one. This is the same knowledge delivered where it is
## useful: the first time he stands under a tree he thinks about how to fell it,
## the first time he has felled one by hand he thinks about an axe, and the first
## time he cannot keep his eyes open he thinks about fire. Nothing is explained
## before it can be done.
##
## Three rules hold it together:
##
## - **A hint is a row.** `HINTS` is the whole script of the tutorial. Adding one
##   is a line here plus the one place in `main.gd` that knows the moment has
##   arrived, which is always a place that already knew.
## - **Once, ever.** `think` remembers what it has said, and returns whether it
##   actually said it - so the caller can try several in order of importance and
##   stop at the first that was news.
## - **He thinks, he does not instruct.** Every line is first person. "Pulsa E
##   para talar" is a tooltip; "si me pongo debajo y pulso E puedo tirarlo" is a
##   man working something out, and it teaches the same key.
##
## And one that was learned by getting it wrong. **Not all of these are the same
## kind of thing**, and for a long while they were all delivered as if they were.
##
## Telling you which key fells a tree is the game explaining itself, and a player
## who walks past that is a player who does not know how to play. Remarking that
## one grain came back as several is a man talking to himself. Saying that you
## have walked into the forest is a caption. All three used to drift in at the top
## of the screen and fade out after three seconds whether you had read them or not
## — which is too much ceremony for the caption and not nearly enough for the rule.
##
## So there are three deliveries now, and the table's `press` column picks between
## the two that live here:
##
## - A row **with** a key is a **lesson**. The world stops, a card comes up in the
##   middle of the screen with the key drawn on it, and it stays until you press
##   that key. There is no button to click past, so the only way out of being told
##   what `E` does is to do it.
## - A row **without** one is a **thought**, and drifts by in the bubble with its
##   beat of slow motion.
## - And where you are is neither, so it is not in this file at all. It goes
##   through `Notice`, which is a banner that fades itself out, and its words live
##   in `World.ZONES` next to everything else about a zone.
##
## That last move is also what fixed the opening. Thirteen zones, each stopping the
## world to announce itself, meant the first few minutes were mostly a slideshow.

## Whether a row that teaches a key is delivered at all.
##
## Off for now, and it is a decision about the game and not about the code, so it
## is one constant rather than twenty rows deleted. What it silences is the
## **lesson**: the card that stops the world and holds it until you press the key
## it is teaching. Nothing else goes with it. The bubble still drifts by when he
## works something out for himself - that a grain came back as several, that there
## is somebody over there - and the banner still says which zone you have walked
## into, because that one was never in this file: it is `Notice`, and its words
## live in `World.ZONES`.
##
## The rows stay where they are, keys and all, because the table *is* the script
## of the tutorial and it is the only written record of which key each moment is
## about. Turning this back on is turning this back on.
##
## A declined lesson is declined the way a too-soon one is - not said, not
## queued - so a caller that offers three things in order of importance still gets
## to try the next one, which is how the thoughts keep arriving with the lessons
## silent.
const TEACHING := false

## Every thought the game has, in roughly the order you meet them.
##
## A row with `draws` is thought in pictures - `Bubble.GLYPHS`, left to right -
## and its `text` is only what the pictures mean, for whoever reads this table.
## Those are the things he works out about his life rather than about a key: he
## has no words to think them in.
const HINTS := {
	&"casa": {"press": &"", "key": "", "draws": [&"wood", &"stone", &"herb", &"arrow", &"house"],
		"text": "Quiero un techo. Para levantarlo hace falta madera, piedra y hierba."},
	&"cimientos": {"press": &"", "key": "", "draws": [&"stone", &"wood", &"arrow", &"plot"],
		"text": "Ya llevo para el suelo. Allí, en el sitio marcado, lo pongo con la B."},
	&"idea_hacha": {"press": &"", "key": "", "draws": [&"stone", &"plus", &"wood", &"arrow", &"axe"],
		"text": "Una piedra atada a un palo corta. Un hacha, en el taller."},
	&"idea_pico": {"press": &"", "key": "", "draws": [&"stone", &"plus", &"wood", &"arrow", &"pick"],
		"text": "Y con la punta hacia abajo, rompe piedra. Un pico."},
	&"idea_hoguera": {"press": &"", "key": "", "draws": [&"wood", &"plus", &"herb", &"arrow", &"fire"],
		"text": "El fuego se puede llevar: madera y hierba, y donde la deje, arde."},
	&"idea_cana": {"press": &"", "key": "", "draws": [&"wood", &"plus", &"herb", &"arrow", &"rod"],
		"text": "Un palo y una hebra de hierba: una caña para sacar peces."},
	&"idea_azada": {"press": &"", "key": "", "draws": [&"stone", &"plus", &"wood", &"arrow", &"hoe"],
		"text": "Con techo puedo quedarme. Una piedra plana en un palo abre la tierra."},
	&"cansado_fuego": {"press": &"", "key": "",
		"text": "No me tengo en pie. Tengo que dormir junto al fuego del claro."},
	&"labrar": {"press": &"gather", "key": "E",
		"text": "Tierra blanda, y llevo grano encima. Con la azada en la mano y la E le abro un surco."},
	&"sembrar": {"press": &"plant", "key": "Espacio",
		"text": "El surco está abierto. Con Espacio meto dentro una semilla de las que llevo."},
	&"azada": {"press": &"craft", "key": "I",
		"text": "Tengo grano, pero la tierra no se abre con las manos: necesito una azada, y llevarla puesta. 2 madera y 2 piedra en el taller."},
	&"semillas": {"press": &"gather", "key": "E",
		"text": "Tengo la azada pero nada que meter en el surco. Las semillas salen de los arbustos, más o menos una de cada dos."},
	&"semilla_hallada": {"press": &"", "key": "",
		"text": "Entre las hojas había grano. Esto sí se puede sembrar: lo llevo en los huecos del 6 al 9."},
	&"gente": {"press": &"", "key": "",
		"text": "Hay alguien ahí. No estoy solo en toda esta tierra."},
	&"cosecha": {"press": &"", "key": "",
		"text": "De un grano han salido varios. Si sigo así, esto no se acaba nunca."},
	&"talar": {"press": &"gather", "key": "E",
		"text": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes."},
	&"recoger": {"press": &"gather", "key": "E",
		"text": "Eso está en el suelo. Con E lo recojo, y apenas cansa."},
	&"taller": {"press": &"craft", "key": "I",
		"text": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo."},
	&"hacha": {"press": &"craft", "key": "I",
		"text": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I."},
	&"con_hacha": {"press": &"gather", "key": "E",
		"text": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad."},
	&"mena": {"press": &"gather", "key": "E",
		"text": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo."},
	&"pico": {"press": &"craft", "key": "I",
		"text": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller."},
	&"con_pico": {"press": &"gather", "key": "E",
		"text": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella."},
	&"cansado": {"press": &"craft", "key": "I",
		"text": "No me tengo en pie. Tengo que dormir, y para dormir hace falta una hoguera: 3 madera y 1 hierba en el taller."},
	&"hoguera_mano": {"press": &"gather", "key": "E",
		"text": "La hoguera en la mano. Con E la dejo encendida donde esté."},
	&"hoguera_puesta": {"press": &"rest", "key": "R",
		"text": "Ya arde. Pulsando R a su lado duermo hasta el amanecer. Le quedan tres noches."},
	&"hoguera_apagada": {"press": &"", "key": "",
		"text": "Se ha apagado. Las piedras siguen ahí: con 2 de madera vuelve a prender."},
	&"sin_hoguera": {"press": &"craft", "key": "I",
		"text": "Aquí no pego ojo. Me hace falta una hoguera encendida al lado."},
	&"al_raso": {"press": &"build", "key": "B",
		"text": "Dormir al raso es dormir a medias. Con un techo sobre el fuego amanecería entero."},
	&"mar": {"press": &"", "key": "",
		"text": "El mar abierto. Aquí abajo los peces tienen que ser mucho más grandes que en el río."},
	&"rio": {"press": &"craft", "key": "I",
		"text": "El río. Debajo se mueve algo, pero con las manos no saco nada. Una caña: 1 madera y 1 hierba."},
	&"con_cana": {"press": &"gather", "key": "E",
		"text": "Con la caña. Desde la arena, donde el agua burbujea, pulso E y echo el sedal."},
	&"mapa": {"press": &"map", "key": "M",
		"text": "Esto es mucho más grande de lo que pensaba. Con la M puedo hacerme una idea de por dónde ando."},
	&"puente": {"press": &"build", "key": "B",
		"text": "Si junto madera puedo tender un puente desde la orilla con la B, y cruzar por donde me convenga."},
}

## The shortest gap between one lesson finishing and the next being allowed to
## start, in real seconds.
##
## Every lesson is already once-ever and already waits until you could act on it,
## and that was still not enough at the beginning, because at the beginning
## *everything* is new: you take four steps, and four different things you could
## do are all true for the first time at once. Each card is reasonable and the
## sequence is a wall.
##
## So a lesson that arrives too soon after the last one is not queued and not
## marked as said - it is simply **declined**, and offered again the next time the
## moment for it comes round. Declining rather than queueing is the whole trick: a
## queue would deliver the same wall a few seconds later, and there is no hurry.
## You are standing in the plain and the tree is not going anywhere.
##
## Real seconds, from `Time`, because a lesson pauses the tree and the gap has to
## keep running while the card is up - otherwise dismissing two cards in a row
## would cost no time at all.
const APART := 20.0

## How long a thought stays up: a little to read the words, and a little more per
## letter. A short line and a long one get the same time to be noticed and
## different time to be read.
const LINGER := 2.6
const PER_LETTER := 0.045
const FADE := 0.3

## The beat. For a third of a second the world runs at a sixth of its speed while
## the bubble arrives, and then it does not.
##
## Fading a panel in at the top of the screen is easy to walk straight past, and
## a hint you walked past is a hint that did not happen. Something *stopping* is
## not: the eye goes to it before you have decided to look. Short enough that it
## reads as a beat rather than as the game hanging, and not a full stop, because
## freezing solid looks like a crash and stopping short of it looks deliberate.
##
## `Engine.time_scale` rather than `get_tree().paused`, and that is the whole
## reason this is safe: the tree's pause has an owner - the workshop takes it and
## the workshop gives it back - and a second thing pausing and unpausing
## underneath it would hand the workshop a running game. Nothing else in the
## codebase touches the time scale, so there is nobody to disagree with.
const BEAT := 0.32
const BEAT_SCALE := 0.15

## How long the bubble takes to float up into place.
const POP := 0.26

@onready var _bubble: Bubble = $Bubble

## Handed over by `main.gd`, like the HUD's. A thought arriving is the one moment
## in the game that stops the world, and stopping the world silently is a lot to
## ask of two seconds of slow motion.
var _sound: Sound = null

@onready var _lesson: Lesson = $Lesson

var _said := {}
## When the last lesson was dismissed, in real seconds. Starts far enough back
## that the first one is never held up.
var _taught := -APART
var _queue: Array[Dictionary] = []
var _busy := false
## Whether *this* is what paused the tree. The workshop and the map pause it too,
## and handing one of them back a running game would be worse than any hint.
var _paused_it := false


func _ready() -> void:
	_bubble.modulate.a = 0.0
	_lesson.visible = false
	# A lesson stops the tree, and a stopped node hears no keyboard - the same
	# rule every overlay in this game learned the hard way.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	# A thought still inside its beat when the scene changes would leave the whole
	# engine running at a sixth speed, on the menu and for ever.
	Engine.time_scale = 1.0


func use_sound(sound: Sound) -> void:
	_sound = sound


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
##
## A row is queued whole rather than unpicked here, so `_speak` can decide between
## a card and a bubble by looking at the same `press` the table wrote.
func think(id: StringName) -> bool:
	if _said.has(id) or not HINTS.has(id):
		return false
	var hint: Dictionary = HINTS[id]
	var teaches := not String(hint["press"]).is_empty()
	if teaches and not TEACHING:
		return false
	# Too soon after the last card. Not said, not queued: it will be offered again
	# the next time this is true, and the caller hears "no" so it can try the next
	# thing on its list - which may well be a plain thought, and those are never
	# held back because they cost nothing to miss.
	if teaches and not ready():
		return false
	_said[id] = true
	_queue.append(hint)
	if not _busy:
		_speak()
	return true


## Everything thought so far, for a saved game to carry. Only the names: the lines
## themselves are the table's.
func said() -> Array:
	return _said.keys()


## Puts back what a saved game had already thought, so loading it does not tell
## you again what you worked out yesterday.
func remember(ids: Array) -> void:
	for id: StringName in ids:
		_said[id] = true


## Whether something has been thought already. Asked by the few triggers that
## want to wait until an earlier hint has landed before offering the next one.
func known(id: StringName) -> bool:
	return _said.has(id)


## Whether enough has gone by since the last lesson for another one to be
## welcome.
func ready() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _taught >= APART


## What is on the card right now, or empty. Also the flag that says a lesson is
## up: `_unhandled_input` has nothing else to test.
var _waiting_for := &""


## The key that gets you out of a lesson, and nothing else. `ui_cancel` is not
## accepted on purpose - being able to dismiss it without learning the key is
## exactly the hole this was built to close.
##
## `_input` and not `_unhandled_input`, which is the one place in this game that
## does not follow the overlay rules, and deliberately. A card holds the whole
## game still until its key is pressed, so a key that never arrives is not a
## missed hint, it is a frozen game - and `_unhandled_input` only ever sees what
## nothing else wanted. `Espacio` is `ui_accept`: any focused `Button` anywhere in
## the tree eats it to activate itself, and a lesson whose key is `Espacio` would
## then be undismissable. Listening first, and consuming only while a card is
## actually up, cannot be shadowed by anything.
func _input(event: InputEvent) -> void:
	if _waiting_for.is_empty() or not event.is_action_pressed(_waiting_for):
		return
	get_viewport().set_input_as_handled()
	_waiting_for = &""
	_taught = Time.get_ticks_msec() / 1000.0
	_lesson.visible = false
	if _paused_it:
		_paused_it = false
		get_tree().paused = false
	_speak()


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var next: Dictionary = _queue.pop_front()
	if not String(next["press"]).is_empty():
		_teach(next)
		return
	var words: String = next["text"]
	var signs: Array = next.get("draws", [])
	if signs.is_empty():
		_bubble.show_text(words)
	else:
		_bubble.show_signs(signs)
	_bubble.pop = 0.0

	if _sound:
		_sound.play(&"pensar")
	_hold_the_world()
	var up := create_tween()
	# Real seconds, not game seconds: the bubble has to arrive *during* the beat
	# rather than be slowed down by it, which would leave it still sliding into
	# place once the world was moving again.
	up.set_ignore_time_scale(true)
	up.tween_property(_bubble, "modulate:a", 1.0, FADE)
	up.parallel().tween_property(_bubble, "pop", 1.0, POP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# A picture is read at a glance, but a row of them is a sentence: a second a
	# glyph on top of the words' own time.
	var reading := words.length() * PER_LETTER if signs.is_empty() else signs.size() * 1.0
	await _real(LINGER + reading).timeout
	var down := create_tween()
	down.set_ignore_time_scale(true)
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()


## Puts a lesson up and stops everything until the key is pressed.
##
## Note what it does *not* do: no beat, no slow motion, no fade. Those exist to
## make something you might miss harder to miss, and this one cannot be missed -
## the game is not going anywhere until you press the key.
func _teach(hint: Dictionary) -> void:
	if _sound:
		_sound.play(&"pensar")
	_lesson.show_lesson(hint["text"], hint["key"])
	_lesson.visible = true
	_waiting_for = hint["press"]
	# Nothing else may hold the keyboard while the card is up. Belt and braces
	# next to listening in `_input`, and right on its own terms: the card is
	# modal, so a button left focused behind it is a button that should not be.
	get_viewport().gui_release_focus()
	if not get_tree().paused:
		_paused_it = true
		get_tree().paused = true


func _hold_the_world() -> void:
	Engine.time_scale = BEAT_SCALE
	# Two thoughts are always a whole `LINGER` apart, so this can never be undone
	# early by the next one.
	await _real(BEAT).timeout
	Engine.time_scale = 1.0


## A timer in real seconds that keeps counting through a pause. Reading takes as
## long as it takes whatever the world is doing, and the beat has to end even if
## the workshop was opened during it.
func _real(seconds: float) -> SceneTreeTimer:
	return get_tree().create_timer(seconds, true, false, true)
```

**`scripts/bubble.gd`**

```gdscript
class_name Bubble
extends Control

## The thought bubble: a panel with a line of thinking in it and three dots
## trailing down towards whoever is thinking it.
##
## Drawn, like the rest of the small interface, and here the reason is the text:
## the bubble has to be exactly as wide as the words it holds and exactly as tall
## as the lines they wrap onto, and a panel that measures its own contents cannot
## be made of a stretched nine-patch without one of the two lying. So the font is
## asked how big the sentence is and the box is drawn round the answer.
##
## The control itself covers the whole screen and does its own centring inside
## `_draw`, which is why there is no layout here at all - a bubble that changes
## size every time it speaks would otherwise spend its life fighting a container.
##
## It arrives rather than appearing. `pop` runs from 0 to 1 while it does, and
## everything about the arrival is read off that one number: the box floats up
## the last few pixels from the caveman's side of the screen, the three dots come
## in one after the other from the bottom, and the frame flares pale and settles.
## Nothing here scales - the pop is whole pixels and colour only, because a pixel
## font tweened through fractional scales goes to mush, and the whole game is set
## to integer scaling to stop exactly that.

## How wide the words are allowed to run before they wrap, and how far below the
## top of the screen the box sits. Three hundred is about fifty characters of this
## font, which is a thought rather than a paragraph.
##
## Far enough down to clear the place notice, which owns the top edge. Both are
## drifting messages at the top of the screen and both can be up at the same
## instant - you can walk into the forest and notice a fallen log on the same
## step - so they are stacked rather than left to collide.
const WRAP := 300.0
const FROM_TOP := 62.0

## The box around the words, and the dots under it.
const PAD := Vector2(9.0, 7.0)
const NOTCH := 3.0
const DOTS := 3
const DOT_STEP := 7.0

const BACK := Color(0.09, 0.08, 0.06, 0.90)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)

## What the frame flares to on the way in, and how far below its place the box
## starts. Five pixels is enough to read as movement and few enough that the
## words never leave the box behind.
const FLARE := Color(1.00, 0.93, 0.70)
const RISE := 5.0

## Pictures instead of words. He cannot write and has nobody to talk to, so the
## things he works out that are not keys - that he wants a roof, what it takes,
## where it goes, a stone tied to a stick - are thought in the drawings of his
## time: ochre and charcoal on a slab of rock, the way they were painted on cave
## walls. The drawings are PixelLab's (`assets/ui/glyphs.png`, through
## `pixellab.py objects`, one column each in `GLYPHS` order), drawn at their own
## size like every other picture in the game. `arrow` reads as "makes" and
## `plus` as "and".
const SIGNS := preload("res://assets/ui/glyphs.png")
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire"]
const GLYPH := Vector2(28.0, 30.0)
const GLYPH_GAP := 6.0
const ROCK := Color(0.80, 0.71, 0.55, 0.96)

var _text := ""
var _signs: Array = []

## How far into its arrival the bubble is: 0 the instant it is given something to
## say, 1 once it has settled. `thought.gd` tweens it.
var pop := 1.0:
	set(value):
		pop = value
		queue_redraw()


func show_text(text: String) -> void:
	_text = text
	_signs = []
	queue_redraw()


## Thinks in pictures instead: names from `GLYPHS`, left to right.
func show_signs(signs: Array) -> void:
	_signs = signs
	_text = ""
	queue_redraw()


func _draw() -> void:
	if not _signs.is_empty():
		_draw_signs()
		return
	if _text.is_empty():
		return

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var words := font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT,
		WRAP, font_size)
	# Whole pixels, always: the offset is rounded before it reaches the box, so a
	# bubble on its way in never lands the text on a half pixel.
	var box := Rect2(
		Vector2(roundf((size.x - words.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(words + PAD * 2.0).ceil())

	_panel(box)
	# `draw_multiline_string` puts the *baseline* of the first line at `y`, not
	# its top, so the ascent has to be added or the first line sits above the box.
	draw_multiline_string(font, box.position + PAD + Vector2(0.0,
		font.get_ascent(font_size)), _text, HORIZONTAL_ALIGNMENT_LEFT, WRAP,
		font_size, -1, INK)
	_dots(box)


## A row of glyphs on a slab of rock, with the same frame and dots as words.
func _draw_signs() -> void:
	var row := Vector2(_signs.size() * GLYPH.x + (_signs.size() - 1) * GLYPH_GAP, GLYPH.y)
	var box := Rect2(
		Vector2(roundf((size.x - row.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(row + PAD * 2.0).ceil())
	_panel(box, ROCK)
	var at := box.position + PAD
	for name: StringName in _signs:
		draw_texture_rect_region(SIGNS, Rect2(at, GLYPH),
			Rect2(Vector2(GLYPHS.find(name) * GLYPH.x, 0.0), GLYPH))
		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, ROCK)


## The panel: a rectangle with its four corner pixels taken off. Rounding a
## corner at this scale is not a curve, it is a missing pixel, and drawing three
## rectangles instead of one is the cheapest way to say so.
func _panel(box: Rect2, back := BACK) -> void:
	var frame := FRAME.lerp(FLARE, 1.0 - pop)
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), back)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), back)
	# The frame, as four lines rather than an outlined rect, so it follows the
	# notches instead of squaring them off again.
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), frame, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		frame, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), frame, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		frame, 1.0)


## The three dots, getting smaller as they go down, so the bubble reads as
## thinking rather than as speech. They hang from the middle of the box, pointing
## at the caveman, who is always in the middle of the screen.
##
## On the way in they arrive from him upwards, the furthest one first, which is
## the order that reads as a thought travelling rather than as a panel switching
## on. `DOTS + 1` steps rather than `DOTS`, so the last dot lands before the pop
## is over instead of exactly on it.
func _dots(box: Rect2, back := BACK) -> void:
	for i in DOTS:
		if pop * (DOTS + 1) < DOTS - i:
			continue
		var radius := 3.0 - i * 0.7
		var at := Vector2(box.get_center().x - 14.0,
			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, FRAME.lerp(FLARE, 1.0 - pop))
		draw_circle(at, radius, back)
```

**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The workshop: who you are, what you carry, and what you can make of it.
##
## One screen rather than three, because a character sheet, an inventory and a
## crafting bench all answer the same question — what have I got. It stops the
## world while it is open, like the quit dialog, and for the same reason: reading
## a list is not something to do while the day turns.
##
## The four recipe rows are built here rather than laid out in the scene, so
## `Toolkit.KINDS` decides how many there are.

signal craft_requested(kind: int)
signal tool_picked(kind: int)
## Which crop the hoe should be set to sow next.
signal seed_picked(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
}
@onready var _shelter: Label = $Center/Panel/Box/Columns/Bench/Shelter
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _recipes: VBoxContainer = $Center/Panel/Box/Columns/Bench/Recipes
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close

var _buttons := {}  # Toolkit kind -> Button
var _rows := {}  # Toolkit kind -> its recipe row
## What the bench says while he knows how to make nothing.
var _none: Label
var _seed_rows := {}  # Crop kind -> [Label, Button]
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	_none = Label.new()
	_none.text = "Aún no sé hacer nada."
	_none.modulate = COST_TONE
	_recipes.add_child(_none)
	for kind in Toolkit.KINDS:
		_rows[kind] = _build_recipe(kind)
		_recipes.add_child(_rows[kind])
	_build_seeds()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	# Focus the first thing you could actually make, so the keyboard works
	# without reaching for the mouse. Nothing to make: nothing to focus.
	for kind in _buttons:
		if _rows[kind].visible and not _buttons[kind].disabled:
			_buttons[kind].grab_focus()
			return
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, house: House,
		seeds := {}, sowing := Crop.NONE) -> void:
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	_shelter.text = _shelter_text(house)
	# Only what he knows how to make, which is read off how far the house has
	# got - a recipe he has not worked out is not greyed, it is not there.
	var built := house.built() if house else 0
	var any := false
	for kind in _rows:
		_rows[kind].visible = Toolkit.known(kind, built)
		any = any or _rows[kind].visible
	_none.visible = not any
	for kind in _buttons:
		# Greyed either because the bag is short, or because the one you carry is
		# already as good as new: a worn tool and a fresh one of the same kind is
		# not a choice worth having, so making one you own renews it instead.
		_buttons[kind].disabled = (not Toolkit.affordable(carried, kind)
			or tools.get(kind, 0) >= Toolkit.KINDS[kind]["uses"])
	for kind in _seed_rows:
		var count: int = seeds.get(kind, 0)
		_seed_rows[kind][0].text = "%s  %d" % [Crop.KINDS[kind]["name"], count]
		_seed_rows[kind][0].modulate = Color.WHITE if count > 0 else COST_TONE
		# Greyed with none of it, and pressed-looking with the hoe already set to
		# it: the button says both what you can choose and what you chose.
		_seed_rows[kind][1].disabled = count <= 0 or kind == sowing
		_seed_rows[kind][1].text = "Puesta" if kind == sowing else "Sembrar"


## What building the shelter would cost you next. The workshop is where you come
## to ask what you can afford, and a house you have to guess the price of is a
## house nobody builds.
static func _shelter_text(house: House) -> String:
	var stage := House.FLOOR if not house else house.next_stage()
	if stage == House.DONE:
		return "Terminado. Duerme dentro."
	return "%s: %s" % [House.STAGES[stage]["name"],
		Toolkit.bill(House.STAGES[stage]["costs"])]


## The seed shelf: one row per crop, with what you have of it and a button that
## points the hoe at it.
##
## Built here rather than laid out in the scene for the same reason the recipes
## are - `Crop.KINDS` decides how many rows there are, so a fifth crop is a row in
## a table and nothing else. And it lives in the bag column rather than on the
## bench because a seed is something you carry, not something you make.
func _build_seeds() -> void:
	var title := Label.new()
	title.text = "Semillas"
	_bag.add_child(title)
	for kind in Crop.KINDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var name_label := Label.new()
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_label)
		var button := Button.new()
		button.custom_minimum_size.x = 58.0
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(seed_picked.emit.bind(kind))
		row.add_child(button)
		_bag.add_child(row)
		_seed_rows[kind] = [name_label, button]


func _build_recipe(kind: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var icon := ToolSlot.new()
	icon.kind = kind
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	title.text = Toolkit.KINDS[kind]["name"]
	var cost := Label.new()
	cost.text = Toolkit.cost_text(kind)
	cost.modulate = COST_TONE
	text.add_child(title)
	text.add_child(cost)
	row.add_child(text)

	var button := Button.new()
	button.text = "Crear"
	button.custom_minimum_size.x = 52.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# `bind` is what lets four identical buttons share one handler: each carries
	# the kind it is for, so nothing has to work out which row was pressed.
	button.pressed.connect(craft_requested.emit.bind(kind))
	row.add_child(button)
	_buttons[kind] = button

	return row
```

**`scripts/instructions.gd`**

```gdscript
extends CanvasLayer

## The keys, from the menu. A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.
##
## It is no longer where you learn them, though - that is `thought.gd`, which
## tells you about a key at the moment it would be useful. This is the reference
## you come back to, which is why it can afford to list the same key three times:
## `E` means something different with empty hands, with a rod and with a fire.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["E / F", "Talar, romper, recoger o cosechar lo que pisas"],
	["1 - 5", "Coger o dejar una herramienta de la barra"],
	["6 - 9", "Elegir de qué grano sale la próxima semilla"],
	["E / F", "Con la azada, abrir un surco en la tierra"],
	["Espacio / Intro", "Sembrar en el surco, del grano que tengas elegido"],
	["E / F", "Con la caña, pescar donde el agua burbujea"],
	["E / F", "Con la hoguera, dejarla encendida en el suelo"],
	["B", "Levantar la casa en su sitio, o tender un puente desde la orilla"],
	["R", "Dormir hasta el amanecer, al lado de una hoguera"],
	["M", "Mirar el mapa del mundo y dónde estás"],
	["I / C", "Abrir el taller: personaje, mochila y crafteo"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
]

const KEY_TONE := Color(1.00, 0.87, 0.55)

@onready var _table: GridContainer = $Center/Panel/Box/Table
@onready var _back: Button = $Center/Panel/Box/Back

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_back.pressed.connect(close)
	for row in KEYS:
		var key := Label.new()
		key.text = row[0]
		key.modulate = KEY_TONE
		_table.add_child(key)
		var what := Label.new()
		what.text = row[1]
		_table.add_child(what)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Remember what had the keyboard, so closing this hands it back rather than
	# leaving the menu with nothing selected.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_back.grab_focus()


func close() -> void:
	visible = false
	if _was_focused:
		_was_focused.grab_focus()
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")
const VillagerScene := preload("res://scenes/villager.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## How far a wall reaches out past its own cell, in pixels.
##
## It exists because of where the bank is *drawn*. A cell of dry land with the
## river beside it wears a bank tile, and that tile has water lapping into the
## outer few pixels of the cell - so standing right up against the boundary put
## him ankle deep in painted river, which looked like a bug and was really the art
## and the collision disagreeing about where the water starts.
##
## Growing the wall is the cheap half of that argument and it is also the right
## half: the water in the picture is where the water is. Kept small enough that a
## one-cell gap is still a gap - 32 less twice this is 20 pixels, and he is 8
## across - because the fords are one and two cells wide and they have to stay
## crossable.
const BANK := 6.0

## How much faster than his own pace he walks round a house he is building: it
## is a busy man's walk, and at a stroll each stage took a quarter of a minute.
const BUILD_HURRY := 1.7

## Which noise each gesture makes. A table rather than an `if` on the tool,
## because the sound belongs to the *gesture*: chopping with an axe and hitting a
## trunk with your fists are the same job and two different noises, and it is
## `Player.ACTIONS` that already tells the two apart.
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	Player.PICK: &"recoger",
	Player.PLANT: &"sembrar",
	Player.TILL: &"sembrar",
}

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about sixteen of them. It was 100, and
## tiredness came on in half a morning; doubling it here rather than halving every
## price leaves every price where it is next to the others, which is the part that
## was right.
const MAX_ENERGY := 200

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

## What lighting a cold hearth again takes: the wood a fire burns, without the herb
## or the stones a new one is built from. Cheaper than a new fire, which is what
## makes a hearth worth coming back to rather than leaving behind.
const RELIGHT := {&"wood": 2}

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

## How close somebody has to be before he notices them. Wider than arm's reach,
## because you see a person across a clearing and it would be strange to walk
## past one and think nothing until you trod on them.
const FOLK_REACH := 3

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _plot: Plot = $Plot
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox
@onready var _sound: Sound = $Sound
@onready var _quit: CanvasLayer = $QuitDialog

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## Folk number -> Villager, only the ones whose routine has them near you now.
##
## Keyed on the person and not on the cell, unlike everything else streamed
## here, because a villager is the one thing in the live square that moves: a
## dictionary keyed on where they are would need rewriting every time one took
## a step, and would be wrong for the fraction of a second they spend between
## two cells.
var _folk := {}
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
## Cell -> the clock time (`Clock.now`) at which what is there grows back: a
## stripped bush, for now. Beside `_worked` rather than in it because it is the
## other half of the same fact - what is there, and until when - and the prop
## cannot keep it, since it is forgotten when you walk away. One entry per bush you
## have actually stripped, so walking it is never a walk over the world.
var _regrows := {}
## The props faded right now because he is behind them. Kept so the ones he steps
## out from behind can be brought back, which nothing else would notice.
var _veiled := {}
## Where the shoal rings were last worked out for, and whether the rod was in hand.
var _reach_key := []
## Every bridge laid, for a saved game to carry. `_decks` says where the planks
## are; this says how they were laid, which is what drawing them again needs.
var _bridges: Array[Bridge] = []
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
## Crop kind -> grains of it in the bag, and which of them the hoe is set to put
## in the ground. Two dictionaries rather than four more entries in `_carried`,
## because the grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var _seeds := {}
var _sowing := Crop.NONE
## The cells you have broken the ground on. A seed only takes in one of these, and
## a harvest leaves the cell in it - the furrow outlasts what grew in it, which is
## what makes a field a field rather than a thing you dig again every morning.
##
## Only the rule lives here. What tilled soil *looks* like is `ground.gd`'s own
## record, because the ground is drawn from the camera out and this dictionary is
## read by the player's feet.
var _tilled := {}
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fires := {}  # Vector2i -> Campfire
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Whether he is walking round the house building it, which nothing else may
## interrupt.
var _building := false
## Where everybody has walked lately; see `Tracks`.
var _tracks: Tracks
## What is currently lit up, so it can be put back when you step off it.
var _lit: Node2D = null
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE
## Which way he was looking when the hints last ran.
var _look := Vector2i.ZERO
## Which zone you are in, and which ones you have ever been in. `-1` is no zone at
## all, so waking up counts as arriving in the plain.
var _zone := -1
var _seen := {}


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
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
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_send_folk)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.seed_picked.connect(_sow_with)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()
	_quit.save_requested.connect(_save)
	if SaveGame.resume:
		SaveGame.resume = false
		_load(SaveGame.read())
	else:
		_wake()


## How long the camera takes to pull back from the opening shot's fire to where
## it stays.
const OPENING_OUT := 3.0


## The first morning: the opening shot, then he is asleep beside the hearth and
## gets up. Waking is the same nine frames as lying down to sleep, played
## backwards, so it costs no art and he gets up the way he lies down; its `lead`
## keeps him lying there through the dissolve.
##
## The game is paused while the painting plays - the clock, the HUD, him - and
## starts again the moment it begins to dissolve. The camera starts where the
## painting left off, its fire the same size (`Intro.handover_zoom`) in the same
## spot (`Intro.landing`, reached with the camera's `offset`), holds still for the
## dissolve and then pulls back and re-centres on him.
func _wake() -> void:
	_player.face(Vector2.RIGHT)
	var intro := Intro.new()
	add_child(intro)
	get_tree().paused = true
	await intro.revealing
	get_tree().paused = false
	_player.act(Player.WAKE)
	var camera: Camera2D = _player.get_node("Camera2D")
	var zoom := intro.handover_zoom()
	var fire := Grid.cell_to_world(World.HEARTH) + Campfire.RING - _player.position
	camera.zoom = Vector2.ONE * zoom
	camera.offset = fire - intro.landing() / zoom
	camera.reset_smoothing()
	var tween := create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "zoom", Vector2.ONE, OPENING_OUT).set_delay(Intro.REVEAL)
	tween.tween_property(camera, "offset", Vector2.ZERO, OPENING_OUT).set_delay(Intro.REVEAL)
	# On his feet, what he wants first: a roof, and what it takes.
	await _player.action_hit
	_thought.think(&"casa")


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	_house.show_inside(_house.covers(cell))
	_house.beckon(_house.next_stage() == House.FLOOR and not _building
		and Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	if zone != _zone:
		_zone = zone
		_arrive(zone)
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building:
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map"):
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			House.footprint(_house.origin) if _house else [],
			_fires.keys(), _decks.keys())
		get_viewport().set_input_as_handled()
		return
	# Nine slots and nine keys, out of two tables. A kind's number is still its
	# key; the crops are simply shifted past the tools, which is what `SEED_KEY`
	# says and what the slots draw.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
	for crop in Crop.KINDS:
		if event.is_action_pressed("slot_%d" % (crop + ToolSlot.SEED_KEY)):
			_sow_with(crop)
			get_viewport().set_input_as_handled()
			return


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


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
	var prop: Harvestable = _props.get(_target(cell))
	if crop and crop.ripe():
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


## With the hoe in your hands, says on the ground whether the cell under you would
## take a furrow - or, already broken, a seed. Asks `_sowable`, the same question
## `_till` and the seed key ask, so the colour cannot promise what the key refuses.
func _mark_plot(cell: Vector2i) -> void:
	if _held != Toolkit.HOE or _tools.get(Toolkit.HOE, 0) <= 0:
		_plot.clear()
		return
	_plot.show_at(cell, _sowable(cell))


## With the rod in your hands, rings every shoal a cast from here would reach -
## the same `SHOAL_REACH` square `_cast` searches, so a ring is a promise the key
## keeps. Asked again only when the cell or what you hold changes: it is two dozen
## questions to the world, and the answer does not move while you stand still.
func _mark_reach(cell: Vector2i) -> void:
	var rod: bool = _held == Toolkit.ROD and _tools.get(Toolkit.ROD, 0) > 0
	var key := [cell, rod]
	if key == _reach_key:
		return
	_reach_key = key
	var spots := []
	if rod:
		for step: Vector2i in _around(SHOAL_REACH):
			if not _decks.has(cell + step) and World.has_shoal(cell + step):
				spots.append(Grid.cell_to_world(cell + step))
	_shoals.show_reach(spots)


## Fades whatever is drawn over him, and brings back what no longer is.
##
## Only what stands in front - a bigger `y` than his, which is exactly what the Y
## sort draws on top - and only where its paint lands on him: his feet, his middle
## or his head. The cells looked at are the ones a tree three cells tall planted
## below him could reach up from, so it is a dozen lookups a frame, never a sweep.
func _see_through(cell: Vector2i) -> void:
	var body := _player.global_position
	var points := [body + Vector2(0, -4), body + Vector2(0, -20), body + Vector2(0, -36)]
	var veiled := {}
	for dy in range(0, 3):
		for dx in range(-1, 2):
			var prop: Harvestable = _props.get(cell + Vector2i(dx, dy))
			if not prop or prop.global_position.y <= body.y:
				continue
			for point: Vector2 in points:
				if prop.covers(point):
					veiled[prop] = true
					break
	# Untyped: a prop that was streamed out while faded is a freed object here,
	# and a typed loop variable refuses to hold one.
	for prop in _veiled:
		if is_instance_valid(prop) and not veiled.has(prop):
			prop.veil(false)
	for prop: Harvestable in veiled:
		prop.veil(true)
	_veiled = veiled


## The cell the action key acts on.
##
## Two answers, and which one you get depends on what is there, because the two
## kinds of work happen from different places. You stand **on** the field you are
## tilling and **in front of** the tree you are felling - so a prop one step ahead
## is the target if it is `reachable` (solid, or what something solid left behind),
## and everything else is still underfoot.
##
## That is a real change to the oldest rule in this file, and it is what solid
## trees cost. It was "the active cell is the one under your feet", which was only
## ever true because you could stand in everything.
func _target(cell: Vector2i) -> Vector2i:
	# Underfoot first, which keeps the old rule intact wherever it still applies:
	# you are standing on it, so there is nothing to be ambiguous about.
	var here: Harvestable = _props.get(cell)
	if here and here.workable():
		return cell
	var ahead := cell + _player.facing_step()
	var prop: Harvestable = _props.get(ahead)
	if prop and Harvestable.reachable(prop.kind) and prop.workable():
		return ahead
	return cell


func _on_stepped() -> void:
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])
	_footprint(_player)


## A footprint where someone has just put a foot down, unless it is on planks.
func _footprint(walker: Node2D) -> void:
	if not _decks.has(Grid.world_to_cell(walker.position)):
		_tracks.press(walker)


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Four things live in that square: the props you could reach, the walls that
## make water water, the ripples that say where the fish are, and the people who
## live nearby. None of them is saved, because `World` can always say what
## belongs there, `_worked` says what you did to it, and `Folk` says who lives
## where.
func _stream() -> void:
	var live := _live()
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)
	_stream_folk(live)


## The square of the world that is real right now.
func _live() -> Rect2i:
	var span := (CHUNKS * 2 + 1) * CHUNK
	return Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK, Vector2i(span, span))


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
				continue
			if _house and _house.covers(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
	_stand_in_front()


## The people whose homes are in the live square, and nobody else.
##
## This is the one streamer that does not sweep the square looking for what
## belongs in it. The table says where every person in the world lives, so the
## question "who is near?" is one comparison per person rather than two and a
## half thousand cell lookups - and it stays that when the world gets bigger. Which is the same reason `_stream_props` is keyed on
## the chunk: the cheap question is the one worth asking often.
##
## They are let go the same way the props are, and they come back standing at
## home rather than where they had wandered to. That is a pop nobody can see:
## the live square reaches twenty-five cells past the edge of the screen, so by
## the time a villager is forgotten they have been out of sight for a while.
func _stream_folk(live: Rect2i) -> void:
	for who in _folk.keys():
		if not live.has_point(Grid.world_to_cell(_folk[who].position)):
			_tracks.forget(_folk[who])
			_folk[who].queue_free()
			_folk.erase(who)

	# Where they are is where their routine has them for this part of the day,
	# not where they live: somebody who spends the afternoon at the hearth is
	# met at the hearth, already there, however long ago the afternoon began.
	var phase: int = _clock.moment()[1]
	for who: int in Folk.KINDS:
		var spot: Array = Routine.at(who, phase)
		if _folk.has(who) or not live.has_point(spot[0]):
			continue
		var person := VillagerScene.instantiate()
		person.who = who
		person.home = Folk.KINDS[who]["home"]
		person.anchor = spot[0]
		person.reach = spot[1]
		person.position = Grid.cell_to_world(spot[0])
		# Handed the question rather than left to answer it: whether a cell can
		# be stood in depends on the planks you laid and the trees you felled,
		# and that is this script's to know, not theirs.
		person.can_stand = _room_for_folk
		person.stepped.connect(_footprint.bind(person))
		_entities.add_child(person)
		_folk[who] = person
	_stand_in_front()


## A new part of the day: everybody in sight sets off for where their routine
## says they spend it. The ones out of sight are not moved at all - they are
## simply met at the new place when they next come into view.
func _send_folk(phase: int) -> void:
	for who: int in _folk:
		var spot: Array = Routine.at(who, phase)
		_folk[who].go(spot[0], spot[1])


## The walls, as one static body rebuilt from whatever water is nearby.
##
## There used to be four of them, ringing a square field. Water is not a ring any
## more - it is a river that wanders, a sea with a coast, and ponds in a marsh -
## so the walls are worked out from the ground instead of drawn round it. Not one
## body per cell, though: each row of unwalkable cells is merged into runs first,
## which turns the river into a handful of long rectangles rather than a thousand
## little ones.
##
## What stands on the ground is not swept into those runs. A tree used to be its
## whole cell, grown by `BANK`, so a wood was one long box; now each solid prop in
## the square gets a disc the size of its base (`girth`), centred where it is
## drawn, and you slip between two trunks the way the picture says you can. The
## props streamed in are exactly the ones in this square, so the loop over them
## is as bounded as the sweep.
func _stream_walls(live: Rect2i) -> void:
	for old in _walls.get_children():
		_walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var cell := Vector2i(x, y)
			var solid := x < live.end.x and not _decks.has(cell) \
				and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)

	for prop: Harvestable in _props.values():
		var girth: float = Harvestable.KINDS[prop.kind]["girth"]
		if girth > 0.0:
			var shape := CircleShape2D.new()
			shape.radius = girth
			var collider := CollisionShape2D.new()
			collider.shape = shape
			collider.position = prop.position
			_walls.add_child(collider)

	# Fires too, lit or cold: a ring of stones is something you walk round. All of
	# them rather than the ones in the square, because there are a handful and
	# they are kept whether you are near them or not.
	for fire: Campfire in _fires.values():
		if live.has_point(fire.cell):
			var shape := RectangleShape2D.new()
			shape.size = Campfire.FOOTPRINT.size
			var collider := CollisionShape2D.new()
			collider.shape = shape
			collider.position = fire.position + Campfire.FOOTPRINT.get_center()
			_walls.add_child(collider)


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	rect = rect.grow(BANK)
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	_walls.add_child(collider)


func _stream_shoals(live: Rect2i) -> void:
	var spots := []
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if not _decks.has(cell) and World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.look = World.roll(cell, 6151)
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void:
		# What it was, read before it is overwritten: by the time `became` arrives
		# the prop has already changed, so asking the prop would compare the new
		# kind with itself and the walls would never come down.
		var was: int = _worked.get(cell, World.prop_at(cell))
		_worked[cell] = next
		var wait: float = Harvestable.KINDS[next]["after"]
		if wait > 0.0:
			_regrows[cell] = _clock.now() + wait
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(was) != Harvestable.blocks(next):
			_stream_walls(_live()))
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


## Grows back whatever has waited long enough. Through the prop when it is
## standing near you, so it is seen to change and `became` writes it down; straight
## into `_worked` when it is not, and the stream finds it grown when you return.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _regrows.keys():
		if _regrows[cell] > now:
			continue
		_regrows.erase(cell)
		var prop: Harvestable = _props.get(cell)
		if prop:
			prop.grow_back()
		else:
			_worked[cell] = Harvestable.KINDS[_worked[cell]]["becomes"]


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Where a villager may put a foot: anywhere a person can stand, except where you
## are. They are bodies now, and one stepping into your cell would shove you.
func _room_for_folk(cell: Vector2i) -> bool:
	return _walkable(cell) and cell != _player_cell() and not _house.blocks(cell)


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
	# exclusions `_stream_props` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell):
		return true
	# A fire is in the way, for the people who walk cell by cell as much as for
	# him; a routine that says "the hearth" means beside it.
	if _fires.has(cell):
		return false
	if _house and _house.covers(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	var kind: int = _worked.get(cell, World.prop_at(cell))
	return not Harvestable.blocks(kind)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Says where you have just got to, and starts the music of the place.
##
## The name goes up every time you cross a boundary and the line under it only
## the first time, which is the difference between a caption and a lecture: after
## one visit you know what the forest is for.
func _arrive(zone: int) -> void:
	# Asked rather than remembered, because the jukebox already ignores being
	# asked for what it is playing.
	_jukebox.play(World.ZONES[zone]["music"])
	var line := ""
	if not _seen.has(zone):
		_seen[zone] = true
		line = World.ZONES[zone]["note"]
	var place: String = World.ZONES[zone]["name"]
	# The table's names are lowercase because `chart.gd` uses them in the middle
	# of a sentence. Here one starts one.
	_hud.show_place(place.substr(0, 1).to_upper() + place.substr(1), line)
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if _seen.size() > 1:
		_thought.think(&"mapa")


## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
##
## Every trigger here asks the same question, and it is worth saying out loud
## because the opening minutes depend on it: **can he act on this right now?**
## Not "is it nearby", not "does it exist". A lesson stops the game, so a lesson
## about something you are walking past is an interruption, and three of them in
## the first minute is how a tutorial becomes the thing you are trying to get
## through. So the prop hint looks at the cell **under his feet** rather than at
## the nine around them - which is also simply more correct, since the cell under
## his feet is the only one `E` can reach - and the field hints wait until there
## is grain in the bag to put in the ground.
func _notice(cell: Vector2i) -> void:
	var prop: Harvestable = _props.get(_target(cell))
	if prop and prop.workable() and _notice_prop(prop.kind):
		return
	if _notice_water(cell):
		return
	if _notice_folk(cell):
		return
	if _notice_field(cell):
		return
	# A floor's worth in the bag is the moment to say where it goes. The plot
	# pulses as well (`_process`), so the picture has somewhere to point.
	if _house.next_stage() == House.FLOOR \
			and Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"cimientos"):
		return


## That there is somebody there, the first time one is close enough to talk to.
##
## It asks the villagers that are already streamed in rather than the table,
## which is the difference between noticing a person and knowing one lives
## nearby: a hut over the hill with somebody in it is not a meeting.
func _notice_folk(cell: Vector2i) -> bool:
	for person: Villager in _folk.values():
		if Grid.world_to_cell(person.position).distance_to(cell) <= FOLK_REACH:
			return _thought.think(&"gente")
	return false


## What to think about the ground he is standing on, in the order the work
## happens: break it, then sow it.
##
## The gate is the grain, and it is the whole of the pacing fix. "This can be
## tilled" used to fire the moment he set foot in the plain - which is the first
## few seconds of the game, before there is a seed in the world, about a job he
## cannot begin and would have to be told about again later. Now the bushes hand
## over a seed first, and the seed is what makes the ground worth mentioning.
func _notice_field(cell: Vector2i) -> bool:
	if _seeds.is_empty() or not _sowable(cell):
		return false
	if _tilled.has(cell):
		return _thought.think(&"sembrar")
	if not _tools.has(Toolkit.HOE):
		return _knows(Toolkit.HOE) and _thought.think(&"azada")
	return _thought.think(&"labrar")


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA:
			fresh = true
	if not sea and not fresh:
		return false
	if _tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _knows(Toolkit.ROD) and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it.
func _sowable(cell: Vector2i) -> bool:
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return false
	return not (_house and _house.covers(cell))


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
	# The furrow is open and empty, which is the first moment the seed key means
	# anything at all.
	_thought.think(&"sembrar")


## Drops a seed into an open furrow. Everything it needs has somewhere to say so.
func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not _sowable(cell):
		return
	# Unbroken ground. The quick bar is what flashes either way, because the quick
	# bar is where the answer is: the hoe you have not made, or the hoe you have
	# not picked up.
	if not _tilled.has(cell):
		_hud.deny_tool()
		if not _tools.has(Toolkit.HOE):
			if _knows(Toolkit.HOE):
				_thought.think(&"azada")
		else:
			_thought.think(&"labrar")
		return
	# And the seed has to be in a slot you have chosen, which is what the four
	# boxes at the end of the quick bar are for. It used to be a setting in the
	# workshop and a line of text in a corner, and a choice you make while working
	# does not belong three keys deep in a menu.
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	var sown := _sowing
	_take_seed(sown)

	await _player.action_hit

	_sound.play(&"sembrar")

	var crop := CropScene.instantiate()
	crop.kind = sown
	crop.clock = _clock
	crop.sown = _clock.now()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		_relight(cold)
		return

	var at := _target(cell)
	var prop: Harvestable = _props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _held == Toolkit.HOE:
			_till(cell)
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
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
	var helping := _helping_tool(prop.kind)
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
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a stump now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(at)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE and _knows(Toolkit.AXE):
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE and _knows(Toolkit.PICK):
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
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
	_thought.think(&"cosecha")


## Takes one grain out of the bag, and forgets the crop entirely when that was the
## last one - `_seeds` holds only what you have, like every other dictionary here.
func _take_seed(kind: int) -> void:
	_seeds[kind] -= 1
	if _seeds[kind] <= 0:
		_seeds.erase(kind)
		_sowing = _first_seed()
	_show_seeds()


func _give_seed(kind: int, amount: int) -> void:
	_seeds[kind] = _seeds.get(kind, 0) + amount
	# The first seed you ever see is the one the hoe is set to, so that finding
	# one and sowing it is two actions rather than three.
	if _sowing == Crop.NONE:
		_sowing = kind
	_show_seeds()


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func _first_seed() -> int:
	for kind in Crop.KINDS:
		if _seeds.has(kind):
			return kind
	return Crop.NONE


## Chooses which crop the next seed comes from.
##
## Refuses out loud rather than silently, because a key that does nothing is
## indistinguishable from a key that is not bound: pressing `7` with no barley in
## the bag has to say *no barley* and not *no such key*.
func _sow_with(kind: int) -> void:
	if not _seeds.has(kind):
		_hud.deny_seed()
		return
	_sowing = kind
	_show_seeds()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_seeds, _sowing)


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired():
		_thought.think(&"cansado" if _knows(Toolkit.FIRE) else &"cansado_fuego")


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Whether any shoal is within casting distance. Asks the world cell by cell
## rather than keeping a list, which is what lets the sea be the size it is.
func _shoal_near(cell: Vector2i) -> bool:
	return _shoal_by(cell) != NO_SHOAL


## Which shoal a cast from here would land on, or `NO_SHOAL`. The same search as
## the question above, kept as a place so the splash goes where the fish are.
const NO_SHOAL := Vector2i(-1048576, -1048576)


func _shoal_by(cell: Vector2i) -> Vector2i:
	# The nearest, so the line goes to the bubbles right in front of you rather
	# than to whichever the scan happened to reach first.
	var best := NO_SHOAL
	var near := 1 << 30
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step) \
				and step.length_squared() < near:
			best = cell + step
			near = step.length_squared()
	return best


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	# Towards the fish before anything else: a cast thrown over your shoulder at
	# water behind you is a cast nobody would make.
	_player.face(Vector2(_shoal_by(cell) - cell))
	_player.fish_at(Grid.cell_to_world(_shoal_by(cell)))
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")

	await _player.action_hit

	var shoal := _shoal_by(cell)
	if shoal != NO_SHOAL:
		var splash := Puff.of(Puff.SPLASH)
		splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
		_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \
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
	_thought.think(&"hoguera_puesta")


## A fire on the ground at a cell, burning. Shared by lighting one and by loading
## a game that had one.
func _place_fire(cell: Vector2i) -> Campfire:
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.everlasting = cell == World.HEARTH
	fire.went_out.connect(func() -> void: _thought.think(&"hoguera_apagada"))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_ground.cover([cell])
	# Its stones block the way from now, not from the next time the square is
	# streamed. Before the first stream there are no walls to add it to.
	if _chunk != NOWHERE:
		_stream_walls(_live())
	return fire


## The fire you could lie down beside, or null. A cold hearth is not one.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire and fire.lit():
			return fire
	return null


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
	if not Toolkit.can_pay(_carried, RELIGHT):
		_hud.deny_materials()
		_thought.think(&"hoguera_apagada")
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	for resource in RELIGHT:
		_carried[resource] -= RELIGHT[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(FIRE_ENERGY)

	await _player.action_hit

	_sound.play(&"hoguera")
	fire.relight()


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house.finished() and _house.inside(_player.position)

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	# Never less than you lay down with. A rough night tops you up to what bare
	# ground allows; it does not take away what an early night had left you.
	_energy = maxi(_energy, MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP))
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not _house.at_hand(cell, _player.position) and _lay_bridge(cell):
		return

	var stage: int = _house.next_stage()
	# You have to be at it, in it or a step from it. A house you can finish from across the field
	# is a menu entry, not a place.
	if stage == House.DONE or not _house.at_hand(cell, _player.position):
		_hud.deny_materials()
		return
	if not _pay_for(House.STAGES[stage]):
		return
	_refresh_craft()
	_raise()


## Builds the stage that has just been paid for, by walking round the house and
## working at each side of it: the stage rises a quarter at a time, with every
## blow, and goes up for good when he is back at the door. At the door and not
## where he started, because where he started may be where a wall now stands.
##
## Paid first and built after, like every other job here, so a stage can never
## be half-paid; saving in the middle of it saves it as built (`_save`), because
## the price is already out of your bag.
func _raise() -> void:
	_building = true
	var stage: Dictionary = House.STAGES[_house.next_stage()]
	var middle := _house.position + House.PLAN.get_center()
	var works := House.ROUND.filter(func(spot: Array) -> bool: return spot[1]).size()
	var done := 0
	_house.hold_open(true)
	for spot: Array in House.ROUND:
		var at: Vector2 = _house.position + spot[0]
		_player.walk_to(at, BUILD_HURRY)
		await _player.arrived
		if not spot[1]:
			continue
		_player.face(middle - at)
		_player.act(stage["acts"])
		await _player.action_hit
		_sound.play(ACTION_SOUNDS.get(stage["acts"], &"golpe"))
		var chips := Puff.of(stage["chips"])
		chips.position = at.lerp(middle, 0.35)
		_entities.add_child(chips)
		done += 1
		_house.rise(float(done) / works)
	_house.hold_open(false)
	var finished_stage := _house.next_stage()
	_house.advance()
	_building = false
	_refresh_craft()
	# What building it taught him, in pictures, one after the other.
	for kind in Toolkit.KINDS:
		if Toolkit.KINDS[kind]["learnt"] == finished_stage:
			_thought.think(Toolkit.KINDS[kind]["idea"])


## Whether he knows how to make a tool yet: read off the house, see
## `Toolkit.KINDS`' `learnt`.
func _knows(kind: int) -> bool:
	return Toolkit.known(kind, _house.built())


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		_place_bridge(span, step)
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


## Planks over a span. Shared by laying a bridge and by loading a game that had
## one; the caller rebuilds the walls, once, however many it laid.
func _place_bridge(span: Array, step: Vector2i) -> void:
	var bridge := Bridge.new()
	bridge.cells = span
	bridge.step = step
	# Under the entities and over the ground, which is exactly where a deck
	# belongs: you walk on it, and it never hides you.
	_ground.add_child(bridge)
	_bridges.append(bridge)
	for deck: Vector2i in span:
		_decks[deck] = true


func _found_house(centre: Vector2i) -> void:
	_house = House.new()
	_house.origin = centre
	_house.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(_house)
	_stand_in_front()
	_ground.cover(House.footprint(centre))


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not Toolkit.can_pay(_carried, costs):
		_hud.deny_materials()
		return false
	if not _has_energy(stage["energy"]):
		return false
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(stage["energy"])
	_sound.play(&"construir")
	return true


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func _helping_tool(prop_kind: int) -> int:
	if _tools.get(_held, 0) <= 0:
		return Toolkit.NONE
	return _held if Toolkit.KINDS[_held]["helps"] == prop_kind else Toolkit.NONE


## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _tools.has(kind):
		return
	_held = Toolkit.NONE if _held == kind else kind
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_tools[kind] -= 1
	if _tools[kind] <= 0:
		_tools.erase(kind)
		if _held == kind:
			_held = Toolkit.NONE
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not Toolkit.affordable(_carried, kind) or not _knows(kind):
		return

	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])

	# Making one you already carry leaves it as good as new instead of handing
	# you a second: two axes of different wear in the same pair of hands is not a
	# decision worth having.
	_sound.play(&"craftear")
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_hold(kind)

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with.
	_player.holding = _held


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house,
		_seeds, _sowing)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
		_thought.think(&"semilla_hallada")
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if _knows(kind) and Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return


# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------

## Writes the game down and says whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save() -> void:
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
	var data := {
		"at": _player.position, "heading": _player.heading(),
		"energy": _energy, "carried": _carried, "tools": _tools, "held": _held,
		"seeds": _seeds, "sowing": _sowing,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": [_house.origin, _house.built() + (1 if _building else 0)],
		"clock": _clock.moment(), "said": _thought.said(), "seen": _seen.keys(),
	}
	_quit.say("Partida guardada." if SaveGame.write(data) else "No se ha podido guardar.")


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	_carried = data["carried"]
	_tools = data["tools"]
	_held = data["held"]
	_seeds = data["seeds"]
	_sowing = data["sowing"]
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
		var crop := CropScene.instantiate()
		crop.kind = saved[0]
		crop.clock = _clock
		crop.sown = saved[1]
		# A game saved when crops still grew by the second kept the stage they had
		# reached instead: give them that much of their days.
		if saved.size() == 3:
			crop.sown = _clock.now() - saved[1] / float(Crop.STAGES - 1) \
				* Crop.KINDS[saved[0]]["days"] * Clock.DAY
		crop.position = Grid.cell_to_world(cell)
		_entities.add_child(crop)
		_crops[cell] = crop
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	if not data["house"].is_empty():
		# A game from before the plot could have its house anywhere.
		if data["house"][0] != _house.origin:
			_house.queue_free()
			_found_house(data["house"][0])
		for i in data["house"][1]:
			_house.advance()
	for zone: int in data["seen"]:
		_seen[zone] = true
	_thought.remember(data["said"])

	for resource in _carried:
		_hud.show_amount(resource, _carried[resource])
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
