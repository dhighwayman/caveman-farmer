# 53. Un mundo que se mueve

Las flores se mecen con el viento y algunas tienen abejas. Hay conejos y ardillas
que huyen cuando te acercas, y sitios a los que no se puede ir: lagos y riscos.

## Flores que se mecen

Cada una de las diez flores tiene ahora una animación de PixelLab
(`animate_object`, *"flowers swaying gently in the breeze"*, una generación cada
una), y `decor.png` pasa a tener **una fila por flor y una columna por
fotograma**. Así, el número que da `World.adorn_at` es la fila, y `ADORNS` dice
desde qué fila empieza la llanada (`from`).

```bash
P=plain_small_purple_wildflowers@noddin
python3 tools/pixellab.py objects art_src/pixellab/objects decor.png \
    plain_cluster_of_small_white_daisies@swaying plain_cluster_of_small_white_daisies_2@swaying \
    plain_cluster_of_small_white_daisies_3@swaying plain_cluster_of_small_white_daisies_4@swaying \
    plain_yellow_dandelions@swaying plain_yellow_dandelions_2@swaying plain_yellow_dandelions_3@swaying \
    "$P#0!+$P#1!+$P#2!+$P#3!+$P#3!+$P#5!+$P#6!+$P#7!+$P#8!" \
    plain_small_purple_wildflowers_2@swaying plain_small_purple_wildflowers_3@swaying
```

Una de las animaciones dejaba una mota flotando sobre la mata. El `!` nuevo de
`pixellab.py` limpia las motas de una sola pieza, y el fotograma 4, que tenía una
pegada a la punta de una brizna, se cambia por el 3 repetido.

Si cada flor se meciera a su propio ritmo, el prado tiritaría. `ground.gd` las
mueve todas con un solo reloj (`_breeze`): cada `GUST` pasos llega una racha
desde el oeste, `LAG` pasos más tarde en cada casilla hacia el este, así que el
viento cruza el prado como una ola, y entre racha y racha las flores están
quietas. Los `Sprite2D` de las flores usan `hframes` y `vframes`, y moverlas es
cambiar `frame_coords.x`.

## Abejas

`Bees` (`scripts/bees.gd`) se dibuja, como todo lo pequeño del juego: cuatro
píxeles por tres de ámbar con dos bandas oscuras, y un borrón de alas. Es hija de
su flor, así que nace y muere con ella. Solo la tiene una de cada diez flores
(`SHARE`), y solo durante parte de cada visita (`STAY` de cada `VISIT`): llegan
volando desde un lado, rondan por encima de las cabezas de las flores y se van.
De noche no salen: `main.gd` escribe `Bees.out` cuando cambia la fase del día.

## Conejos y ardillas

`Critter` (`scripts/critter.gd`) tiene su tabla, `KINDS`, como todo lo demás:
dónde vive cada animal, cuántos hay por cada diez mil casillas, a qué velocidad
corre y si trepa. `World.critter_at` dice qué animal vive en una casilla, igual
que `prop_at` dice qué crece en ella, y `main.gd` los crea y los olvida con el
cuadrado vivo (`_stream_critters`). Lo único que el mundo no sabe, que uno ya ha
huido, lo guarda `_fled`, y no se guarda en la partida.

Cuando te acercas a menos de `SCARE` píxeles, el conejo sale corriendo en
dirección contraria (si da con el agua, gira) y desaparece. La ardilla vive junto
a un árbol (`World.refuge`) y corre a su tronco y se pierde en la copa. No tienen
cuerpo: no se pueden atrapar ni te cortan el paso.

El arte: un dibujo de frente sentado (`create_1_direction_object`, 32 píxeles),
girado a ocho direcciones como personaje de cuatro patas (`create_character`,
v3 con imagen de referencia, plantilla `cat`) y con la carrera de plantilla
`running-8-frames`. `pixellab.py` admite ahora `rotations` como si fuera una
animación de un fotograma, para poner al animal quieto y corriendo en la misma
hoja:

```bash
python3 tools/pixellab.py art_src/pixellab/rabbit32 rotations,running critter_rabbit.png \
    east south-east south south-west west north-west north north-east
```

## Lagos y riscos

`World.LAKES` y `World.CRAGS` son manchas con el borde ondulado, como la ciénaga:
un centro y un tamaño cada una. `_zone_of` las mira justo después de la playa.
Dos zonas nuevas:

- **`LAGO`**: agua con peces y la misma orilla de arena que el río, porque está
  en `_water_ring`.
- **`RISCOS`**: no se anda. Su suelo es un tileset de PixelLab de cascajo y peñas
  (`tileset_crag.png`), pero solo parecía un empedrado; lo que lo convierte en un
  macizo son los peñascos apiñados encima (`finds`).

Ninguna toca el claro ni un camino: compruébalo recorriendo `World.ROADS` y
preguntando la zona de cada casilla. Vuelve a dibujar el mapa:

```bash
godot --headless --script res://tools/draw_map.gd
```

## Compruébalo

Pulsa F5 y espera en un prado: las flores se mecen a rachas, y de vez en cuando
llega una abeja. Acércate a un conejo: sale corriendo y desaparece. En el bosque,
una ardilla corre a su árbol. En el mapa (M) hay tres lagos y tres riscos; ve a
uno y rodéalo.

## Los ficheros

**`scripts/bees.gd`**

```gdscript
class_name Bees
extends Node2D

## A bee or two round a flower, now and then.
##
## Drawn, not imported, like the rest of the small things: a bee on this screen
## is a few pixels of body and a flicker of wing, and a PixelLab sprite of that
## would be a picture of a dozen pixels. It is a child of the flower it visits, so
## it is made and freed with the flower (`ground.gd`'s `_show_flowers`) and costs
## nothing anywhere you are not looking.
##
## Only some flowers ever get one (`SHARE`), and those only for part of a visit
## (`STAY` of every `VISIT`): the bees fly in from off to one side, wander round
## the flower head and fly off again. Each flower is at its own point in that
## cycle (`salt`), so a meadow has a bee here and a bee there and never all at
## once.

## How many flowers in a hundred have bees at all.
const SHARE := 10
## Seconds from one visit to the next, and the part of it they are there for.
const VISIT := 16.0
const STAY := 0.4
## How long, as a share of the stay, coming in and going off take.
const FLIGHT := 0.18
## How far round the flower a bee wanders, and how high over its base it
## hovers: over the flower heads rather than on them, because an amber bee on a
## dandelion is a bee nobody sees.
const ORBIT := Vector2(10.0, 4.0)
const HOVER := 33.0
## How far away it comes in from.
const AWAY := Vector2(70.0, -40.0)

const BODY := Color(0.86, 0.55, 0.10)
const STRIPE := Color(0.10, 0.07, 0.05)
const WING := Color(0.96, 0.98, 1.0, 0.95)

## No bees at night. Written by `main.gd` when the phase changes, because it is
## the clock's to know and there may be hundreds of these.
static var out := true

## Where this flower's visit is in the cycle, 0 to 1, and how many come.
var salt := 0.0
var count := 1

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not out:
		return
	var cycle := fmod(_time / VISIT + salt, 1.0)
	if cycle > STAY:
		return
	# 0 while flying in or off, 1 once there: the swirl round the flower is the
	# same throughout and the distance is laid on top of it.
	var there := clampf(minf(cycle, STAY - cycle) / (STAY * FLIGHT), 0.0, 1.0)
	var coming := cycle < STAY * 0.5
	for i in count:
		var turn := _time * (2.6 + i * 0.9) + i * 2.4 + salt * 40.0
		var at := Vector2(cos(turn), sin(turn * 1.7)) * ORBIT + Vector2(0.0, -HOVER)
		var off := AWAY * Vector2(-1.0 if coming else 1.0, 1.0)
		at += off * (1.0 - there) * (1.0 - there)
		at = at.round()
		# Four pixels by three, head to one side: amber with two dark bands, and
		# the head the way it is going, roughly.
		var left := sin(turn) > 0.0
		draw_rect(Rect2(at, Vector2(4.0, 3.0)), BODY)
		draw_rect(Rect2(at + Vector2(1.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(3.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(0.0 if left else 3.0, 1.0), Vector2(1.0, 1.0)),
			STRIPE)
		# The wings beat too fast to see, so they are drawn as a blur that is up
		# one frame and spread the next.
		if int(_time * 24.0 + i) % 2 == 0:
			draw_rect(Rect2(at + Vector2(0.0, -2.0), Vector2(2.0, 2.0)), WING)
			draw_rect(Rect2(at + Vector2(2.0, -2.0), Vector2(2.0, 2.0)), WING)
		else:
			draw_rect(Rect2(at + Vector2(1.0, -1.0), Vector2(2.0, 1.0)), WING)
```

**`scripts/critter.gd`**

```gdscript
class_name Critter
extends Node2D

## A small animal that lives somewhere and runs off when you come near.
##
## Where they live is the world's to say, like everything else growing on it:
## `World.critter_at` answers which animal has its home on a cell, from a roll
## and the zone, without being asked first. `main.gd` brings them into being
## with the live square and lets them go with it, the way it does the props, and
## keeps the one thing the world cannot know - that this one has already run off
## today - in `_fled`.
##
## They are a row each in `KINDS`, the same as every other variant here. A rabbit
## sits in the open, nibbling and looking about, and when you get within `SCARE`
## it bolts straight away from you and is gone. A squirrel lives beside a tree
## (`World.refuge`), and bolts *up* it: it runs to the trunk and vanishes into the
## canopy, which is where squirrels go. If the tree has been felled since, it
## runs off like a rabbit.
##
## Neither has a body. You cannot catch one, and an animal that stopped you was
## an animal you would walk round, which is the opposite of what it is for.

signal fled

const NONE := -1
const RABBIT := 0
const SQUIRREL := 1

## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second; `climbs` whether it heads for its tree. `sheet` is a PixelLab
## character at 32 pixels, `pixellab.py <export> rotations,running ...`: eight
## rows of it standing, one per heading in `Player`'s order, then eight rows of
## the run.
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 150.0, "climbs": false,
		"sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true,
		"sheet": preload("res://assets/critter_squirrel.png")},
}

## How long the run is: the sheets' width, in frames.
const FRAMES := 8
const RUN_FPS := 14.0
## How close you can get before it goes, in pixels.
const SCARE := 104.0
## How long it runs before it is out of sight, and how long it takes to vanish.
const BOLT := 1.4
const FADE := 0.25
## How long, in game seconds, before one that ran off is back at home.
const HIDES := Clock.DAY * 0.5
## How long between looking round, sitting still.
const FIDGET := Vector2(1.5, 4.0)

var kind := RABBIT
## Where it lives, and the trunk it runs up, if it has one (`Vector2.INF` if not).
var home := Vector2i.ZERO
var refuge := Vector2.INF
## What it is afraid of. Read, never touched.
var watch: Node2D

var _sprite: Sprite2D
var _heading := Player.SOUTH
var _running := false
var _away := Vector2.ZERO
var _run_time := 0.0
var _fidget := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = KINDS[kind]["sheet"]
	_sprite.hframes = FRAMES
	_sprite.vframes = Player.HEADINGS * 2
	# Standing on its feet, which are at the bottom of the cell.
	_sprite.offset.y = -_sprite.texture.get_height() / (Player.HEADINGS * 2.0) * 0.5
	add_child(_sprite)
	_heading = World.roll(home, 4001) % Player.HEADINGS
	_fidget = randf_range(FIDGET.x, FIDGET.y)
	_show()


func _process(delta: float) -> void:
	if _running:
		_run(delta)
		return
	if watch and watch.position.distance_to(position) < SCARE:
		_bolt()
		return
	# Sitting: now and then it turns to look somewhere else.
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(FIDGET.x, FIDGET.y)
		_heading = posmod(_heading + (1 if randf() < 0.5 else -1), Player.HEADINGS)
		_show()


## Off it goes: up its tree if it has one still standing, or else straight away
## from you, turned a little either way so two rabbits do not leave in step.
func _bolt() -> void:
	_running = true
	if refuge != Vector2.INF:
		_away = (refuge - position).normalized()
	else:
		_away = (position - watch.position).normalized().rotated(randf_range(-0.5, 0.5))
	_heading = wrapi(roundi(_away.angle() / (TAU / Player.HEADINGS)), 0, Player.HEADINGS)
	_show()


func _run(delta: float) -> void:
	_run_time += delta
	var next: Vector2 = position + _away * KINDS[kind]["speed"] * delta
	# Into the water is the one way it will not go: it turns along the bank, and
	# the clock keeps running, so one cornered on a spit of sand still goes.
	if refuge == Vector2.INF and not World.walkable(Grid.world_to_cell(next)):
		_away = _away.rotated(PI * 0.5 * (1.0 if randf() < 0.5 else -1.0))
		_heading = wrapi(roundi(_away.angle() / (TAU / Player.HEADINGS)), 0, Player.HEADINGS)
	else:
		position = next
	_show()
	var there := refuge != Vector2.INF and position.distance_to(refuge) < 6.0
	if there or _run_time >= BOLT:
		set_process(false)
		var fade := create_tween()
		if there:
			# Up the trunk: it rises as it goes.
			fade.parallel().tween_property(_sprite, "position:y", -22.0, FADE)
		fade.parallel().tween_property(self, "modulate:a", 0.0, FADE)
		await fade.finished
		fled.emit()
		queue_free()


func _show() -> void:
	if _running:
		_sprite.frame_coords = Vector2i(int(_run_time * RUN_FPS) % FRAMES,
			Player.HEADINGS + _heading)
	else:
		_sprite.frame_coords = Vector2i(0, _heading)
```

**`scripts/world.gd`**

```gdscript
class_name World
extends RefCounted

## The map: thirteen zones over 280 by 280 cells, and not one cell of it a node.
##
## The old field was 40x40 and was built in `_ready()`: a `Sprite2D` per tile and
## a node per prop. Fifty times the area is 78400 tiles and some eleven thousand
## props, which is not a bigger loop - it is a different design. So the world
## stopped being *built* and became something you can *ask*:
##
## - `ZONES` is the table. What a zone is called, what it is made of, whether you
##   can stand on it, sow it or fish it, and what grows there. Adding a zone is a
##   row, exactly like a prop, a tool or a moment of the day.
## - The geography is a **function**. `zone_at` works the answer out from a
##   handful of numbers - where the coast is, where the river runs, where the snow
##   starts - so nothing is generated up front, nothing is stored and nothing has
##   to be saved. Walking east for ten minutes costs no more memory than standing
##   still.
##
## Everything else follows from that. The ground is drawn from what the camera can
## see (`ground.gd`), the props and the walls exist only around you (`main.gd`),
## and both of them are free to forget, because asking again gives the same answer
## for ever. The one thing that is remembered is what *you* changed, which is a
## dictionary of the handful of cells you have actually touched.

## The grounds you walk on, one tileset each, from PixelLab (`pixellab.py
## tileset`). Each holds two faces of the same place - sparse grass and thick, leaf
## litter and moss, wet sand and dry - and every way one can sit against the other,
## which is what lets a zone be patchy rather than one tile repeated: see `BLOB`.
const PLAIN := preload("res://assets/tileset_plain.png")
const FOREST := preload("res://assets/tileset_forest.png")
const QUARRY := preload("res://assets/tileset_quarry.png")
const SNOWS := preload("res://assets/tileset_snow.png")
const BADLAND := preload("res://assets/tileset_badland.png")
const MARSHES := preload("res://assets/tileset_marsh.png")
const BOGS := preload("res://assets/tileset_bog.png")
const BEACH_SAND := preload("res://assets/tileset_beach.png")

## Water against sand, the one tileset that is not a zone's two faces but two
## zones' worth of edge. The water is its poor face, so a zone of water is simply
## a zone whose `lush` is nothing; the sand is the bank, see `_bank`.
const SHORE := preload("res://assets/tileset_shore.png")
## The crags: scree for the poor face and piled boulders for the rich one.
const CRAG := preload("res://assets/tileset_crag.png")

## The deep forest is still one tile: nobody walks on it, so nobody looks at it
## long enough to see it repeat. Its fringe is the last of the old transition
## strips, eight edges by three wanderings, built by `import_art.py edges`.
const CANOPY := preload("res://assets/tile_forest.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")

## How many frames that strip holds: four straight edges and four corners, each
## drawn three ways so a long edge does not repeat every 32 pixels.
const EDGE_FRAMES := 24
const EDGE_VARIANTS := 3

const LLANADA := 0
const BOSQUE := 1
const CANTERA := 2
const CUMBRES := 3
const PARAMO := 4
const MARISMA := 5
const CIENAGA := 6
const PLAYA := 7
const VADO := 8
const RIO := 9
const MAR := 10
const POZA := 11
const FRONDA := 12
const LAGO := 13
const RISCOS := 14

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
##
## `music` is which of the five beds plays there. Five for thirteen zones, because
## thirteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline and the badland are all
## the same kind of empty.
##
## `chart` is the one pixel it gets on the map, and it is a column rather than a
## palette somewhere in `chart.gd` for the reason every other column is here: a
## zone you add is a row, and a zone that exists but has no colour on the map is a
## hole in it.
##
## `note` is the line the notice shows the first time you stand in it, and it does
## *not* begin with the zone's name: the notice draws `name` above it as a
## heading, so a line that named the place again would say it twice. Empty for
## water and for the deep forest, because you never stand in those, and for the
## plain, because you wake in it and the first place is never announced.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.47, 0.63, 0.31),
		"note": "",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.21, 0.38, 0.21),
		"note": "Aquí hay más madera que en toda la llanada.",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"note": "Piedra a la vista por todas partes.",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.89, 0.91, 0.95),
		"note": "Hace frío, y la roca asoma entre la nieve.",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.60, 0.46, 0.31),
		"note": "Aquí no crece nada, pero la tierra está partida.",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.44, 0.50, 0.38),
		"note": "Barro blando, matas por todas partes y pozas.",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.24, 0.26, 0.20),
		"note": "Turba negra y agua quieta. Aquí no me quedo.",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 1},
		"step": &"paso_arena", "music": &"agua", "chart": Color(0.83, 0.75, 0.53),
		"note": "El mar abierto empieza aquí.",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura", "chart": Color(0.71, 0.66, 0.51),
		"note": "Piedras que asoman: por aquí se cruza el río sin mojarse.",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.29, 0.49, 0.63), "note": "",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.12, 0.27, 0.45), "note": "",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.31, 0.46, 0.56), "note": "",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba", "music": &"bosque", "chart": Color(0.12, 0.22, 0.14), "note": "",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 8, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.27, 0.47, 0.62), "note": "",
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 70}, "step": &"paso_piedra", "music": &"llanura", "chart": Color(0.45, 0.44, 0.42), "note": "",
	},
}

## The whole world, in cells. Fifty times the old field's 40x40, near enough:
## 78400 against 1600.
const SIZE := Vector2i(280, 280)

## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is deep forest to the north, west and south, and open sea to the east.
const BORDER := 8

## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`; the beach is
## the last `BEACH` cells of land before it. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248
const COAST_SWING := 9
const BEACH := 4
const BEACH_SWING := 3
const RIVER_Y := 118
const RIVER_SWING := 13
const RIVER_HALF := 2
const MOUTH_HALF := 6
const SNOW_Y := 24
const SNOW_SWING := 6
const PARAMO_Y := 238
const PARAMO_SWING := 9
const BOSQUE_X := 140

## Where the river is shallow enough to walk. Each entry is a stretch of `x`, and
## there are two of them: one within sight of where you start, because a river
## that separates the plain from the forest has to be crossable before you own
## anything, and one far east for when you are coming back from the quarry.
##
## The rest of the river is a wall with two doors in it - until you learn to lay a
## bridge, which is `bridge.gd`.
const FORDS := [Vector2i(86, 92), Vector2i(188, 194)]

## The marsh: the delta the river leaves where it meets the sea, and how many of
## its cells are standing water rather than mud.
const MARISMA_X := 196
const MARISMA_DEPTH := 46
const POZA_CHANCE := 12

## The peat bog, which is simply somewhere rather than something the coast and the
## river imply - so unlike everything else here it is a shape rather than a rule.
##
## An ellipse with a wobbling edge and not a rectangle, and that is a lesson the
## map taught rather than the ground. On the ground the boundary dither hides a
## straight edge well enough that nobody notices; seen from above at one pixel per
## two cells, a perfect box is the one thing in the whole world that looks drawn
## by a machine.
const CIENAGA_AT := Vector2i(34, 48)
const CIENAGA_SIZE := Vector2(26.0, 18.0)
const CIENAGA_WOBBLE := 0.22

## The places you cannot go, which are what make the map somewhere to find
## your way round rather than an open field: lakes, and crags of piled rock.
## Each is a blob like the bog - a centre in cells and a half-size - with the same
## wobbling edge, and none of them is anywhere near the clearing or across a path.
## A lake is water with a sand bank, like the river, and has fish; a crag is rock
## you walk round.
const LAKES := [
	[Vector2i(28, 200), Vector2(9.0, 6.0)], [Vector2i(30, 90), Vector2(7.0, 5.0)],
	[Vector2i(185, 258), Vector2(8.0, 5.0)],
]
const CRAGS := [
	[Vector2i(152, 200), Vector2(8.0, 6.0)], [Vector2i(225, 45), Vector2(10.0, 7.0)],
	[Vector2i(58, 252), Vector2(8.0, 6.0)],
]
const BLOB_WOBBLE := 0.22

## Where you wake up on the first morning: in the plain, a few steps south of the
## first ford, so the river and the way across it are both the first things you
## see.
const START := Vector2i(89, 178)

## The clearing you wake up in: open plain round `START` with nothing standing on
## it, because it is where the village is going to go, a hut at a time. A radius
## in cells and not a zone, because it is the plain - same grass, same seed - with
## the trees and boulders taken off it; and its edge is ragged a cell or two
## either way, so the woods round it do not stop on a circle.
const CLEARING := 14.0

## The hearth in the middle of it, the one fire that was there before you were:
## you wake up beside it. One cell east of where you lie, so the first thing you
## see is you and it side by side.
const HEARTH := START + Vector2i(1, 0)

## Where the house goes: the middle of a five-cell square a few steps north of
## where you wake, in the clearing and in sight from the first moment. It is
## marked out - a square of trodden earth, a stake at each corner - from the
## start, because the first thing he wants is a roof and the first thing the
## player needs is to know where it will stand.
const PLOT := START + Vector2i(0, -6)

## The paths: trodden earth from the village out to everywhere worth going, so
## the world has a way through it and a reason to go one way rather than another.
## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of
## one - measured from a point shoved about by value noise (`ROAD_WANDER`, over
## `ROAD_BEND` cells), so a path bends round nothing in particular the way a path
## does. Where they meet the river they meet it at a ford.
##
## A path is not a zone. It is drawn over whatever zone it crosses and asks
## nothing of it: walking along one does not change the music or put up a
## notice, the woods are still the woods. What it does change is what grows on it
## - nothing, no tree, no flower, no crop - and what the ground looks like:
## `ROAD`, trodden earth of its own, with its edges reaching ragged into the grass
## the way every frontier does (`ROADED`).
const ROADS := [
	# North, through the village street, over the western ford and into the wood.
	[Vector2i(97, 178), Vector2i(98, 168), Vector2i(95, 155), Vector2i(91, 140),
		Vector2i(89, 128), Vector2i(89, 108), Vector2i(86, 98), Vector2i(78, 90),
		Vector2i(70, 82), Vector2i(60, 72)],
	# East, along the plain, over the eastern ford and up to the quarry.
	[Vector2i(98, 168), Vector2i(110, 160), Vector2i(122, 151), Vector2i(150, 146),
		Vector2i(178, 139), Vector2i(190, 130), Vector2i(191, 108), Vector2i(182, 97),
		Vector2i(168, 91), Vector2i(172, 80), Vector2i(175, 75)],
	# South, across the moor to the beach.
	[Vector2i(97, 178), Vector2i(98, 194), Vector2i(115, 212), Vector2i(145, 227),
		Vector2i(180, 236), Vector2i(215, 239), Vector2i(238, 237)],
	# A branch off the east road into the marsh.
	[Vector2i(178, 139), Vector2i(196, 141), Vector2i(206, 149), Vector2i(212, 158)],
]
const ROAD_HALF := 0.9
const ROAD_WANDER := 1.6
const ROAD_BEND := 9.0
## The zones a path is drawn on: the dry land. Not the fords - it is the water
## that says where to cross - nor the beach, where the sand is path enough.
const ROAD_ON := [LLANADA, BOSQUE, CANTERA, CUMBRES, PARAMO, MARISMA, CIENAGA]

## Added to a cell before it is hashed. Every scatter in the game is a hash of the
## coordinates, and a negative times an odd multiplier does not spread the same
## way a positive one does - the old border came out with a quarter as many shoals
## on its north bank as on its south for exactly this reason. The world now has
## cells outside itself, so every hash shifts first.
const SHIFT := 1024

## Which frame of a transition strip faces which way, for all sixteen ways water
## can surround a cell. The strips hold four straight edges and four corners, so a
## spit of land with water on three sides borrows the corner that turns its back
## on the open side. Index is the mask below; the frame is the group, and the
## wandering within it is picked per cell.
const TOP := 1
const RIGHT := 2
const BOTTOM := 4
const LEFT := 8
## The four orthogonal steps. `AROUND` is the eight, and the two are not
## interchangeable: a mask of which sides have a bank wants all eight, and a
## distance to a frontier wants only the four that are actually one cell away.
const SIDES := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## The small things that grow on the ground and are only there to be walked over:
## flowers on the plain, for now, and in time a few for every zone.
##
## They are not props. A prop is a node you can work and the streamer keeps fifty
## cells of them alive round you; these are drawn by `ground.gd` in the same pass as
## the ground, under everything, and cost a lookup and a picture. That is also why
## they have to be low - anything tall enough to cover his feet would be drawn
## under them.
##
## `ADORNS` is by zone: the first picture of `decor.png` it draws from (`from`),
## and how the pictures after it split into species (`kinds`, a count of pictures
## per species, in order). A picture is a row of the sheet, and its columns are
## `DECOR_FRAMES` frames of it swaying in the breeze, frame 0 at rest - PixelLab
## `animate_object`s of each flower, the same as the grass. The cell is
## `DECOR_CELL`, and every picture stands on its base `DECOR_BASE` pixels down it,
## as `pixellab.py objects` prints them. A zone that is not here has none.
##
## Flowers do not grow evenly, and a roll per cell spread them as if they did: a
## plain sprinkled the same everywhere reads as wallpaper. So how thick they grow
## is a smooth field over the world, the same value noise that lays the rich
## ground (`MEADOWS`, two octaves): where it is over `meadow` they grow at up to
## `thick` percent, thinning to nothing across `edge`, and everywhere else only
## `stray` percent - the odd flower in the open. Each meadow is one species, because
## a field of daisies is a field of daisies: see `_species`. And none grow on
## bare earth - the poor face of the zone's ground, where the grass has worn
## through - which is also where you would least expect one.
const DECOR := preload("res://assets/decor.png")
const DECOR_CELL := Vector2(30.0, 30.0)
const DECOR_BASE := 30.0
const DECOR_FRAMES := 9
const ADORNS := {
	LLANADA: {"from": 0, "kinds": [4, 3, 3], "thick": 55, "stray": 1,
		"meadow": 0.58, "edge": 0.08},
}

## The density field: size in cells, weight, salt - as `LUMPS`, but over cells,
## and coarse enough that a meadow is a place and not a smudge.
const MEADOWS := [Vector3(11.0, 0.7, 7919.0), Vector3(4.0, 0.3, 6007.0)]
## How often a flower is not of its meadow's species, as a percentage: the odd
## one that seeded in from the next field, and no more.
const MIXED := 4


## Whether a cell is path. Remembered, like the zones, because the streamed
## square asks it of every cell each time it moves.
static var _roads := {}


static func on_road(cell: Vector2i) -> bool:
	var known: int = _roads.get(cell, -1)
	if known >= 0:
		return known == 1
	var found := zone_at(cell) in ROAD_ON and _water_ring(cell) == 0 \
		and _near_road(cell)
	_roads[cell] = 1 if found else 0
	return found


static func _near_road(cell: Vector2i) -> bool:
	var at := Vector2(cell) + Vector2(
		_smooth(cell, ROAD_BEND, 5501) - 0.5, _smooth(cell, ROAD_BEND, 7703) - 0.5) \
		* ROAD_WANDER * 2.0
	var reach := ROAD_HALF + ROAD_WANDER
	for road: Array in ROADS:
		for i in road.size() - 1:
			var a := Vector2(road[i])
			var b := Vector2(road[i + 1])
			# The box round the segment first: almost every segment is nowhere
			# near, and this is four comparisons.
			if at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \
					or at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:
				continue
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= ROAD_HALF:
				return true
	return false


## The picture growing on a cell, as a row of `decor.png`, or -1 for none.
##
## Never where something else stands - a prop, or the sand of a bank, which is
## the one place in the plain no flower grows - and the same every time, like
## everything else here: a clump of daisies you noticed is still there tomorrow.
##
## The roll comes before the zone and the field, because it is the cheap question
## and it says no to more than half the cells before anything is eased.
static func adorn_at(cell: Vector2i) -> int:
	var dice := roll(cell, 86028121)
	if dice >= _likeliest():
		return -1
	var zone := zone_at(cell)
	if not ADORNS.has(zone):
		return -1
	var adorn: Dictionary = ADORNS[zone]
	if dice >= _chance(cell, adorn):
		return -1
	if prop_at(cell) != Harvestable.GONE or _water_ring(cell) != 0 or on_road(cell):
		return -1
	if _on_earth(cell, ZONES[zone]["lush"]):
		return -1
	var kinds: Array = adorn["kinds"]
	var species := _species(cell, kinds.size())
	if roll(cell, 50331653) < MIXED:
		species = roll(cell, 25165843) % kinds.size()
	var first := 0
	for i in species:
		first += kinds[i]
	return int(adorn["from"]) + first + roll(cell, 104729) % int(kinds[species])


## The percentage of cells that flower here: `thick` inside a meadow, `stray`
## out in the open, and a ramp between so a meadow thins out rather than stops.
static func _chance(cell: Vector2i, adorn: Dictionary) -> float:
	var field := 0.0
	for octave: Vector3 in MEADOWS:
		field += _smooth(cell, octave.x, int(octave.z)) * octave.y
	var inside := clampf((field - adorn["meadow"]) / adorn["edge"], 0.0, 1.0)
	return lerpf(adorn["stray"], adorn["thick"], inside)


## Which species a meadow is, for a cell of it.
##
## A meadow is a bump in the density field round one of its lattice points - one
## whose roll came out high - so the meadow's species is that point's: of the four
## corners round the cell, the one that weighs most in the field here, its roll
## times how near it is. A field of its own for the species, as there was, drew
## its frontiers wherever its own noise crossed a third, which was straight
## through the middle of meadows; this draws them where one meadow gives way to
## the next, which is where a field of daisies stops.
static func _species(cell: Vector2i, count: int) -> int:
	var lattice: Vector3 = MEADOWS[0]
	var at := Vector2(cell) / lattice.x
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	var best := low
	var most := -1.0
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var near := (t.x if corner.x == 1 else 1.0 - t.x) * (t.y if corner.y == 1 else 1.0 - t.y)
		var weight := roll(low + corner, int(lattice.z)) * near
		if weight > most:
			most = weight
			best = low + corner
	return roll(best, 3011) % count


## Whether a cell's ground is bare earth, or touches it at its own corner: the
## patch it is a quarter of, and the three patches that corner looks onto, any of
## them on the poor face. Those are the patches its tile is drawn from, so a
## flower on a cell that passes this is on grass and not on the edge of a bald
## spot.
static func _on_earth(cell: Vector2i, lush: int) -> bool:
	var cut := lush / 100.0
	var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
	var out := (cell - patch * 2) * 2 - Vector2i.ONE
	for step: Vector2i in [Vector2i.ZERO, Vector2i(out.x, 0), Vector2i(0, out.y), out]:
		if _bareness(patch + step) >= cut:
			return true
	return false


## The highest `thick` in `ADORNS`, worked out once.
static var _most := -1


static func _likeliest() -> int:
	if _most < 0:
		for adorn: Dictionary in ADORNS.values():
			_most = maxi(_most, adorn["thick"])
	return _most


## Which tile of a tileset goes where, by which of its eight neighbours wear the
## same rich face.
##
## The mask is one bit per neighbour, clockwise from the north: N 1, NE 2, E 4,
## SE 8, S 16, SW 32, W 64, NW 128. A corner only counts when both of the sides
## beside it do, because a diagonal neighbour you do not share a side with changes
## nothing you can see - that is what brings 256 masks down to the 47 a "blob"
## tileset draws. The value is the tile's place in PixelLab's Godot layout, twelve
## to a row, and it was read off the art rather than off a template: each tile
## sampled at its centre, its four sides and its four corners.
##
## Two are missing. PixelLab's layout spends three places on solid rich ground and
## none on 119 and 221, the two with notches in opposite corners, and they are
## rare enough - a crossroads of four patches - that they are built out of
## quarters of other tiles instead. See `_tile_for`.
const BLOB := {
	0: 36, 1: 24, 4: 37, 5: 25, 7: 44, 16: 0, 17: 12, 20: 1, 21: 13, 23: 28,
	28: 8, 29: 16, 31: 20, 64: 39, 65: 27, 68: 38, 69: 26, 71: 41, 80: 3,
	81: 15, 84: 2, 85: 14, 87: 7, 92: 5, 93: 43, 95: 32, 112: 11, 113: 19,
	116: 6, 117: 40, 124: 10, 125: 9, 127: 17, 193: 47, 197: 42, 199: 45,
	209: 31, 213: 4, 215: 46, 223: 29, 241: 35, 245: 23, 247: 30, 253: 18,
}
## The three places that are all rich face, picked between per patch so a field
## of thick grass is not one tile; and the one that is all poor face.
const SOLID := [21, 33, 34]
const BARE := 22
const BLOB_TILE := 64
const BLOB_ROW := 12

## The eight neighbours in mask order, and which three of them a quarter of a tile
## depends on: the quarter's own corner and the two sides beside it.
const RING := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
const QUARTER_BITS := {
	Vector2i(0, 0): 1 | 64 | 128, Vector2i(1, 0): 1 | 2 | 4,
	Vector2i(0, 1): 16 | 32 | 64, Vector2i(1, 1): 4 | 8 | 16,
}

## How a tileset's two faces are laid out over the ground, in patches.
##
## A patch is two cells by two, because PixelLab draws its tiles at 64 pixels and a
## cell is 32: each cell is one quarter of its patch's tile, which is also why
## nothing here is ever scaled. Which face a patch wears is three waves of
## smoothed noise laid over each other, and they are three for different reasons.
## The widest is what makes one end of the plain lush and the other worn, so two
## stretches of the same zone do not look alike; the middle one is the size of a
## clearing; the finest roughens the edges so that a clearing is not a circle.
const LUMPS := [Vector3(14.0, 0.5, 3571.0), Vector3(5.0, 0.32, 1543.0),
	Vector3(2.0, 0.18, 7919.0)]


## Which zone a cell belongs to.
##
## The one function the whole map comes out of, and it reads top to bottom like a
## description of the place: the sea first, because it is the one thing that
## carries on past the edge of the world, then everything outside, then the river,
## which cuts the land in two before the land is asked what it is.
##
## Remembered once worked out, for the reason `_bare` is: everything streamed and
## everything drawn asks this first, three sweeps of two and a half thousand cells
## each time you cross a chunk, and every answer is half a dozen waves. A memo of a
## pure function, bounded by the cells you have been near.
static var _zones := {}


static func zone_at(cell: Vector2i) -> int:
	var known: int = _zones.get(cell, -1)
	if known >= 0:
		return known
	var zone := _zone_of(cell)
	_zones[cell] = zone
	return zone


static func _zone_of(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		return FRONDA

	# The river, taken before the beach so that it runs through it and out.
	var centre := RIVER_Y + roundi(_wave(cell.x, 7, 38) * RIVER_SWING)
	var half := RIVER_HALF + roundi((MOUTH_HALF - RIVER_HALF)
		* float(cell.x) / float(coast))
	if absi(cell.y - centre) <= half:
		for ford in FORDS:
			if cell.x >= ford.x and cell.x < ford.y:
				return VADO
		return RIO

	if cell.x >= coast - BEACH - roundi(_wave(cell.y, 29, 21) * BEACH_SWING):
		return PLAYA

	for crag: Array in CRAGS:
		if _in_blob(cell, crag[0], crag[1]):
			return RISCOS
	for lake: Array in LAKES:
		if _in_blob(cell, lake[0], lake[1]):
			return LAGO

	if cell.y < centre:
		if cell.y < SNOW_Y + roundi(_wave(cell.x, 23, 30) * SNOW_SWING):
			return CUMBRES
		if _in_cienaga(cell):
			return CIENAGA
		return BOSQUE if cell.x < BOSQUE_X + roundi(_wave(cell.y, 31, 26) * 8) \
			else CANTERA

	if cell.x >= MARISMA_X and cell.y < centre + MARISMA_DEPTH:
		# A pond is a cell of the marsh that happens to be under water, which is
		# why it is decided here with the rest of the geography rather than being
		# a column in the table: the marsh has ponds the way the north has snow.
		# Rolled per pair of cells rather than per cell, so a pond is a pool of
		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Whether a cell is inside the bog. Two waves rather than an angle, because an
## `atan2` per cell is a real cost on a map that asks nineteen thousand of them and
## the wobble does not care where it comes from.
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge


## The same, for any of the lakes and crags. The box first, because almost
## every cell is nowhere near any of them.
static func _in_blob(cell: Vector2i, at: Vector2i, size: Vector2) -> bool:
	var away := Vector2(cell - at) / size
	if absf(away.x) > 1.5 or absf(away.y) > 1.5:
		return false
	var edge := 1.0 + (_wave(cell.x, 61, 9) + _wave(cell.y, 71, 7)) * BLOB_WOBBLE
	return away.length_squared() < edge * edge


## Whether a cell is part of the world proper, as opposed to the scenery around
## it. Nothing outside is ever reachable, so this is only asked by `zone_at`.
static func inside(cell: Vector2i) -> bool:
	return Grid.in_bounds(cell, SIZE)


## Whether your feet can be there.
static func walkable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["walk"]


## Whether seed takes there. The plain and the marsh, and nowhere else.
static func sowable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["sow"] and not on_road(cell)


## Whether there are fish under it, shoal or no shoal.
static func watery(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["fish"] > 0


## Whether this particular cell of water has a shoal in it.
##
## Fixed per cell rather than rolled, so a stretch of bank you learn is a good
## spot stays a good spot - and worked out on the spot rather than listed, which
## is what lets the sea be as big as it is.
static func has_shoal(cell: Vector2i) -> bool:
	var chance: int = ZONES[zone_at(cell)]["fish"]
	return chance > 0 and roll(cell, 45589) < chance


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	if in_clearing(cell) or on_road(cell):
		return Harvestable.GONE
	var finds: Dictionary = ZONES[zone_at(cell)]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


## Which animal has its home on a cell, or `Critter.NONE`: a roll in ten
## thousand against each kind's `share`, where it lives, and only on open
## walkable ground - not on a prop, a bank, a path or in the clearing, where
## people are. A squirrel's home also has to have a tree beside it to run up.
static func critter_at(cell: Vector2i) -> int:
	var dice := roll(cell, 40009) * 100 + roll(cell, 52183)
	for kind: int in Critter.KINDS:
		var row: Dictionary = Critter.KINDS[kind]
		if dice >= row["share"] or not zone_at(cell) in row["zones"]:
			continue
		if not walkable(cell) or prop_at(cell) != Harvestable.GONE \
				or _water_ring(cell) != 0 or on_road(cell) or in_clearing(cell):
			return Critter.NONE
		if row["climbs"] and refuge(cell) == cell:
			return Critter.NONE
		return kind
	return Critter.NONE


## The tree beside a cell, for a squirrel to run up - or the cell itself, which
## means there is none.
static func refuge(cell: Vector2i) -> Vector2i:
	for step: Vector2i in RING:
		if prop_at(cell + step) == Harvestable.TREE:
			return cell + step
	return cell


## Whether a cell is in the clearing round `START`.
static func in_clearing(cell: Vector2i) -> bool:
	return Vector2(cell - START).length() <= CLEARING - roll(cell, 92821) % 3


## How far off its cell centre a prop is shoved, so a stand of trees does not
## line up on the grid and read as an orchard. Half a tile at most: any more and
## a trunk ends up in the cell next door, where nobody would think to stand.
static func prop_offset(cell: Vector2i) -> Vector2:
	var noise := roll(cell, 68111)
	return Vector2(noise % 17 - 8, (noise * 7) % 13 - 6)


## What a cell is drawn with, as `[texture, region]`: the 32 pixels of which
## picture go there.
##
## Two things happen here. A cell with water against it is drawn as a piece of
## sand bank cut to face the water, which is what gives the river its shore and
## the sea its beach for free. Everywhere else, the cell is its quarter of its
## patch's tile. Where two zones meet the cell is still all its own zone: the
## ragged line between them is drawn on top, by `ground.gd`, from `look_of` and
## `ground_as`.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var frame: int = EDGE_FRAME[mask] * EDGE_VARIANTS \
				+ roll(cell, 15485863) % EDGE_VARIANTS
			return [FOREST_EDGE, Rect2(Vector2(frame, 0) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	if ZONES[zone]["walk"]:
		var wet := _water_ring(cell)
		if wet != 0:
			return _bank(cell, wet)
	if on_road(cell):
		var quarter := Vector2i(posmod(cell.x, 2), posmod(cell.y, 2))
		return [ROAD, Rect2(Vector2(BARE % BLOB_ROW, BARE / BLOB_ROW) * BLOB_TILE
			+ Vector2(quarter) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	return ground_as(cell, zone)


## What a cell would be drawn with if it were in `zone`: the zone's own ground,
## with none of the bank. This is what lets one zone's ground reach a few pixels
## into the cell next door and meet its own ground there without a seam - the
## patch and its noise are the cell's, so the borrowed piece is the piece that
## would have been there.
static func ground_as(cell: Vector2i, zone: int) -> Array:
	var ground: Texture2D = ZONES[zone]["ground"]
	if ground.get_size() == Grid.TILE_SIZE:
		return [ground, Rect2(Vector2.ZERO, Grid.TILE_SIZE)]
	var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
	var quarter := cell - patch * 2
	var slot := _tile_for(patch, quarter, ZONES[zone]["lush"])
	var at := Vector2(slot % BLOB_ROW, slot / BLOB_ROW) * BLOB_TILE \
		+ Vector2(quarter) * Grid.TILE_SIZE
	return [ground, Rect2(at, Grid.TILE_SIZE)]


## What a cell looks like, for the purpose of deciding where a frontier is
## drawn: its zone, or `BANKED` for a cell of sand bank, which looks like none of
## them.
const BANKED := -1
## And `ROADED` for a cell of path, which looks like none of them either and
## reaches into all of them.
const ROADED := -2
## What a path is drawn with: the bare face of a tileset of its own - packed
## pale earth and pebbles - because it used to be the plain's bare face, and a
## path through the plain was then only a patch of the plain with no grass on it.
const ROAD := preload("res://assets/tileset_road.png")


static func look_of(cell: Vector2i) -> int:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] and _water_ring(cell) != 0:
		return BANKED
	if on_road(cell):
		return ROADED
	return zone


## Which tile of the tileset a patch wears, for the quarter of it being drawn.
##
## How rich a patch has to be is the zone of the cell asking, not of the patch, so
## two cells of one patch on either side of a frontier may disagree about it. They
## are on either side of a frontier: the ground changes there anyway.
static func _tile_for(patch: Vector2i, quarter: Vector2i, lush: int) -> int:
	var cut := lush / 100.0
	if _bareness(patch) >= cut:
		return BARE
	var mask := 0
	for i in RING.size():
		if _bareness(patch + RING[i]) < cut:
			mask |= 1 << i
	mask = _blob(mask)
	if mask == 255:
		return SOLID[roll(patch, 2750159) % SOLID.size()]
	if not BLOB.has(mask):
		# One of the two missing tiles. This quarter only shows its own corner and
		# the two sides beside it, so any tile that agrees on those three draws it
		# the same: keep them and fill the rest in rich, which always exists.
		mask = _blob(mask | (255 & ~QUARTER_BITS[quarter]))
		if mask == 255:
			return SOLID[0]
	return BLOB[mask]


## Each corner bit, and the two side bits it needs.
const CORNERS := {2: 1 | 4, 8: 4 | 16, 32: 16 | 64, 128: 64 | 1}


## A mask with every corner cleared that does not have both of its sides.
static func _blob(mask: int) -> int:
	for corner: int in CORNERS:
		if mask & CORNERS[corner] != CORNERS[corner]:
			mask &= ~corner
	return mask


## Every patch's bareness worked out so far. Each cell asks after nine patches,
## its own and the eight round it, and each of those is twelve rolls: asking
## afresh took a screen of ground from 22 ms to 41, paid every time you cross a
## cell. With this it is 24. It is a
## memo and not state: a pure function's answers, which could be thrown away at
## any moment and worked out again the same. It is bounded by the world, a
## hundred and fifty patches square.
static var _bare := {}


## How bare a patch's ground is, from 0 to 1: the three lumps added up. A patch
## wears the rich face when this is under the zone's `lush`.
static func _bareness(patch: Vector2i) -> float:
	if _bare.has(patch):
		return _bare[patch]
	var sum := 0.0
	for lump: Vector3 in LUMPS:
		sum += _smooth(patch, lump.x, int(lump.z)) * lump.y
	_bare[patch] = sum
	return sum


## Value noise: a roll at every `size` patches, eased between in both directions.
static func _smooth(patch: Vector2i, size: float, salt: int) -> float:
	var at := Vector2(patch) / size
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	t = t * t * (Vector2(3.0, 3.0) - 2.0 * t)
	var top := lerpf(roll(low, salt), roll(low + Vector2i(1, 0), salt), t.x)
	var bottom := lerpf(roll(low + Vector2i(0, 1), salt),
		roll(low + Vector2i(1, 1), salt), t.x)
	return lerpf(top, bottom, t.y) / 100.0


## A cell of bank: one quarter of a shore tile, chosen so that its corner faces
## the water.
##
## The shore tileset is drawn at 64 pixels like the others, but the river is
## decided cell by cell, so a bank cannot wait for a patch: it is one cell wide
## and it has to face the water that is actually there. A quarter of a tile only
## shows its own corner and the two sides beside it, so the quarter picked is the
## one that covers the most of the water round this cell, and the tile is the one
## with exactly that water against that corner and sand everywhere else. A strip
## of land with water on two opposite sides is the one thing a quarter cannot
## draw; it shows the side it can, and the other meets the water with no edge.
static func _bank(cell: Vector2i, wet: int) -> Array:
	var best: Array[Vector2i] = []
	var most := 0
	for quarter: Vector2i in QUARTER_BITS:
		var covers := _bits(wet & QUARTER_BITS[quarter])
		if covers > most:
			most = covers
			best = [quarter]
		elif covers == most:
			best.append(quarter)
	var quarter: Vector2i = best[roll(cell, 15485863) % best.size()]
	var mask := _blob(255 & ~(wet & QUARTER_BITS[quarter]))
	var slot: int = BLOB[mask]
	var at := Vector2(slot % BLOB_ROW, slot / BLOB_ROW) * BLOB_TILE \
		+ Vector2(quarter) * Grid.TILE_SIZE
	return [SHORE, Rect2(at, Grid.TILE_SIZE)]


static func _bits(mask: int) -> int:
	var count := 0
	while mask:
		count += mask & 1
		mask >>= 1
	return count


## Which of a cell's eight neighbours are river or sea, in `RING`'s order.
##
## The river and the sea only. The marsh's ponds are water you can fish too, but
## they are puddles in mud, and a bank is a strip of sand - laid round a one-cell
## pond in the middle of a marsh, that draws a little beach. A bank belongs to
## something with two sides.
static func _water_ring(cell: Vector2i) -> int:
	var mask := 0
	for i in RING.size():
		var zone := zone_at(cell + RING[i])
		if zone == RIO or zone == MAR or zone == LAGO:
			mask |= 1 << i
	return mask


## Which sides of a deep-forest cell have water against them, for the canopy
## fringe.
static func _water_around(cell: Vector2i) -> int:
	var mask := 0
	for i in AROUND.size():
		var step: Vector2i = AROUND[i]
		var zone := zone_at(cell + step)
		if zone == RIO or zone == MAR or zone == LAGO:
			mask |= 1 << i
	return mask


## A cell's own number from 0 to 99, for whichever scatter `salt` stands for.
## Every "roughly this fraction of the world" in the game comes through here.
static func roll(cell: Vector2i, salt: int) -> int:
	return absi(((cell.x + SHIFT) * salt) ^ ((cell.y + SHIFT) * 196613)) % 100


## A smooth wander between -1 and 1 along one axis: a hashed value every `period`
## cells, eased between them. This is what keeps the river and the coast from
## being straight lines without storing a single point of either.
static func _wave(along: int, seed: int, period: int) -> float:
	var step := floori(float(along) / period)
	var at := float(along - step * period) / period
	at = at * at * (3.0 - 2.0 * at)
	return lerpf(_hash(step, seed), _hash(step + 1, seed), at) * 2.0 - 1.0


static func _hash(i: int, seed: int) -> float:
	return float(absi(((i + SHIFT) * 73856093) ^ (seed * 19349663)) % 1024) / 1024.0
```

**`scripts/ground.gd`**

```gdscript
extends Node2D

## The ground, drawn one screenful at a time.
##
## There used to be a `Sprite2D` for every cell, built in `_ready()`. At 40x40
## that is 3136 nodes and nobody notices; at 280x280 it is ninety-six thousand,
## and the game never gets as far as the first frame.
##
## So the ground is not nodes any more, it is a `_draw`. `World.ground_of` can
## answer what any cell looks like without being asked first, so there is nothing
## to build and nothing to keep: this walks the cells the camera can actually see
## - about six hundred of them - and draws those. Which is the same reasoning the
## highlight, the energy bar and the hut were already drawn under, applied to the
## one thing in the game there is far too much of.
##
## It redraws when the visible rectangle changes and not otherwise, so standing
## still costs nothing and walking costs one redraw every 32 pixels. A redraw used
## to ask `World` about every cell on screen again, which is 25 milliseconds of
## patches and noise - a dropped frame every time you crossed a cell, and with the
## camera easing after you, the whole screen jumped. So each cell's answer is kept
## the first time it is asked (`_tiles`, `_adorns`), and a redraw is only drawing:
## walking a row along asks about the one new row. That is not storing the world -
## it is remembering what you have looked at, and the world is a function, so the
## answer kept is the answer it would give again.

## The one tile that is not geography: what you leave behind when you sow.
## Everything else comes from `World`, which is a function of the cell and cannot
## know about it - so the cells you have *changed* are kept here, and there are
## only ever a handful. The hut used to lay a floor tile here too; its PixelLab
## drawing brings its own stone floor, and a square of tiles behind it was a
## second floor sticking out round the first.
const TILLED := preload("res://assets/tile_tilled.png")

## How many cells beyond the view to draw. One would do; two means a redraw can
## land a frame late without a bare stripe appearing at the edge of the screen.
const MARGIN := 2

var _changed := {}  # Vector2i -> Texture2D
## Cells something has been built over, where nothing may grow any more.
var _covered := {}  # Vector2i -> true
var _shown := Rect2i()
## Cell -> `World.ground_of(cell)`, for every cell that has been on screen.
var _tiles := {}
## Cell -> `World.adorn_at(cell)`, the same way.
var _adorns := {}

## Where the flowers go, handed in by `main.gd`: a Y-sorted node among the
## entities. A flower is not ground. Drawn here, under everything, it was a
## picture of a flower printed on the grass, and he walked over its head; as a
## sprite sorted by its base, it stands in front of his feet when he is behind
## it, the way a tree does. It has no body - you walk through flowers - and only
## the ones in view exist, the same cells this draws, so a meadow is a few
## hundred sprites at most and they come and go as the view moves.
var flowers: Node2D

## How fast a flower sways, in frames a second; how often a gust comes, in those
## frames; and how many frames later it reaches the next cell to the east.
const BREEZE_FPS := 9.0
const GUST := 54
const LAG := 2
var _wind := 0.0
var _beat := -1
## Cell -> the flower's `Sprite2D`, for the cells in view that have one.
var _blooms := {}
## Cell -> the pieces of neighbouring ground drawn over its edges, the same way.
var _edges := {}

## How far a neighbour's ground reaches into a cell, in pixels: at least `REACH.x`,
## at most `REACH.y`, wandering between along the edge. Into a strip of sand bank
## it reaches half as far, because the sand is only a few pixels wide before the
## water starts and grass on the water is worse than a straight line.
const REACH := Vector2(3.0, 13.0)
## How often the edge changes its mind about how far it reaches, in pixels. A
## point every `STEP` pixels and a straight line between, so the edge is a line
## drawn in pixels rather than a curve smoothed by the GPU.
const STEP := 2
const WOBBLE := 6


func _process(delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		_show_flowers()
	_breeze(delta)


## The breeze through the flowers: a gust every `GUST` beats, blowing from the
## west, so it reaches each flower `LAG` beats per cell later than the one to its
## left and crosses a meadow as a wave. A flower sways through its frames as the
## gust passes and stands still at rest the rest of the time - a meadow that
## swayed all the time, every flower on its own beat, was a meadow shivering.
## Only on a new beat, and only the flowers in view.
func _breeze(delta: float) -> void:
	_wind += delta * BREEZE_FPS
	var beat := int(_wind)
	if beat == _beat:
		return
	_beat = beat
	for cell: Vector2i in _blooms:
		var through := posmod(beat - cell.x * LAG - World.roll(cell, 3571) % 3, GUST)
		var bloom: Sprite2D = _blooms[cell]
		bloom.frame_coords.x = through if through < World.DECOR_FRAMES else 0


## Lays soil over a cell, for good. Takes the texture rather than a name because
## the two callers already know which one they mean.
func change(cell: Vector2i, tile: Texture2D) -> void:
	_changed[cell] = tile
	_pick(cell)
	queue_redraw()


## Keeps the flowers off cells something now stands on: the house, which is
## drawn from its front edge up and would have them poking out round its walls,
## and a fire, which would have one standing in its flames.
func cover(cells: Array) -> void:
	for cell in cells:
		_covered[cell] = true
		_pick(cell)
	queue_redraw()


func till(cell: Vector2i) -> void:
	change(cell, TILLED)


## Which cells the camera can see, in cells. The canvas transform is what the
## camera does to the world, so undoing it turns the screen back into a rectangle
## of world - and this node sits at the world origin, so that is the whole sum.
func _in_view() -> Rect2i:
	var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() \
		* get_viewport_rect()
	var from := Grid.world_to_cell(seen.position) - Vector2i.ONE * MARGIN
	var to := Grid.world_to_cell(seen.end) + Vector2i.ONE * MARGIN
	return Rect2i(from, to - from)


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


## Takes away the flower on a cell, if there is one: it has just been dug up or
## built over.
func _pick(cell: Vector2i) -> void:
	if _blooms.has(cell):
		_blooms[cell].queue_free()
		_blooms.erase(cell)


## The pieces of neighbouring ground that reach into a cell, each as
## `[texture, points, uvs]`, ready to draw.
##
## A frontier used to be a dither: cells near the line swapped their whole tile
## for the neighbour's, and a field of 32-pixel squares is a frontier drawn in
## squares. Now each zone stays inside its own cells and the line is drawn: where
## a cell meets a different ground on one of its four sides, that ground reaches
## a few pixels into it along a ragged edge. Which one reaches into which is the
## zone with the higher number into the lower - any order would do, so long as
## it is always the same - and land always into water and into sand bank, which
## rounds the ponds and roughens the line where the grass meets the beach. A
## path reaches into everything it runs through.
func _frontier(cell: Vector2i) -> Array:
	var mine := World.look_of(cell)
	var out := []
	for side: Vector2i in World.SIDES:
		var theirs := World.look_of(cell + side)
		if not _reaches(theirs, mine):
			continue
		var reach := REACH * (0.5 if mine == World.BANKED else 1.0)
		var points := _ragged(cell, side, reach)
		# The neighbour's own tile, folded back over the edge the two cells
		# share: the pixel just inside this cell is the one just inside that
		# one. Asking what this cell would be as that zone was the first try,
		# and the tile that comes back can be one with the tileset's dark
		# rim on it, which drew a black line round every pond.
		var tile: Array = World.ground_of(cell + side)
		var texture: Texture2D = tile[0]
		var region: Rect2 = tile[1]
		var corner := Grid.cell_to_world(cell + side) - Grid.TILE_SIZE * 0.5
		var uvs := PackedVector2Array()
		for point in points:
			var at := point - corner
			uvs.append((region.position + Vector2(_fold(at.x), _fold(at.y))) \
				/ texture.get_size())
		out.append([texture, points, uvs])
	return out


## Whether ground that looks like `theirs` reaches into a cell that looks like
## `mine`. Only land reaches, and never a bank: sand is drawn against the water
## it faces and has nothing to say to the cell beside it.
func _reaches(theirs: int, mine: int) -> bool:
	if theirs == mine or theirs == World.BANKED or mine == World.ROADED:
		return false
	# A path is trodden into whatever it runs through, and nothing grows back
	# over its edge: it reaches into the land beside it and nothing reaches into
	# it.
	if theirs == World.ROADED:
		return mine != World.BANKED and World.ZONES[mine]["walk"]
	if not World.ZONES[theirs]["walk"]:
		return false
	if mine == World.BANKED or not World.ZONES[mine]["walk"]:
		return true
	return theirs > mine


## The outline of the piece that reaches in from `side`: the shared edge, then
## back along it at a depth that wanders.
##
## The depth is a function of where on the map the point is, not of the cell, so
## the next cell along the same frontier picks up the edge exactly where this one
## leaves it. Where the frontier turns a corner and stops, the depth runs down to
## nothing over the last few pixels, so a point of one ground sticking into
## another comes to a point rather than ending in a square.
func _ragged(cell: Vector2i, side: Vector2i, reach: Vector2) -> PackedVector2Array:
	var size := Grid.TILE_SIZE.x
	var corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
	var along := Vector2(absi(side.y), absi(side.x))
	var inward := -Vector2(side)
	var start := corner + (Vector2(side).clamp(Vector2.ZERO, Vector2.ONE) * size)
	var mine := World.look_of(cell)
	var theirs := World.look_of(cell + side)
	var step := Vector2i(along)
	# Whether the frontier carries on past each end of this edge. It does if the
	# cell along is the same and so is its neighbour across, or if the cell along
	# is already the other ground, which is a corner going the other way.
	var goes_back := _continues(cell - step, side, mine, theirs)
	var goes_on := _continues(cell + step, side, mine, theirs)
	var points := PackedVector2Array([start])
	for t in range(0, int(size) + 1, STEP):
		var at := start + along * t
		var depth := _depth(at.dot(along), at.dot(Vector2(absi(side.x), absi(side.y))),
			reach)
		if not goes_back:
			depth *= clampf(t / (size * 0.5), 0.0, 1.0)
		if not goes_on:
			depth *= clampf((size - t) / (size * 0.5), 0.0, 1.0)
		var point := at + inward * roundf(depth)
		# A tapered end puts a point on the corner it starts from, and a polygon
		# with the same point twice is one Godot cannot cut into triangles - it
		# draws nothing at all, without a word.
		if point != points[points.size() - 1]:
			points.append(point)
	if points[points.size() - 1] != start + along * size:
		points.append(start + along * size)
	return points


## A coordinate outside a 32-pixel tile, mirrored back into it. Uvs are in
## pixels of the texture: this is a polygon drawn with `draw_polygon`, which
## does not normalise them.
func _fold(v: float) -> float:
	var size := Grid.TILE_SIZE.x
	if v < 0.0:
		return -v
	if v > size:
		return size * 2.0 - v
	return v


func _continues(next: Vector2i, side: Vector2i, mine: int, theirs: int) -> bool:
	var there := World.look_of(next)
	return there == theirs or (there == mine and World.look_of(next + side) == theirs)


## How far in the edge is at a point `u` along a frontier line at `line`: value
## noise, a roll every `WOBBLE` pixels eased between, scaled into `reach`.
func _depth(u: float, line: float, reach: Vector2) -> float:
	var k := floori(u / WOBBLE)
	var t := u / WOBBLE - k
	t = t * t * (3.0 - 2.0 * t)
	var row := int(line)
	var a := World.roll(Vector2i(k, row), 2654435) / 100.0
	var b := World.roll(Vector2i(k + 1, row), 2654435) / 100.0
	return lerpf(reach.x, reach.y, lerpf(a, b, t))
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
## The room behind the house's door, and whether he is in it. While he is, he is
## not anywhere in the world: `_process` stops asking it where he is, and the
## keys that act on the world have nothing to act on.
var _interior: Interior
var _indoors := false
## Going in or out takes a blink, and the doorway must not fire again during it.
var _crossing := false
var _fires := {}  # Vector2i -> Campfire
## The animals whose homes are in the live square, by home; and when the one
## living on a cell last ran off, so it is not back the moment you turn round.
## Neither is saved: which rabbit has bolted is a thing of the afternoon.
var _critters := {}  # Vector2i -> Critter
var _fled := {}  # Vector2i -> Clock.now()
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
	# Under the entities, so he is drawn over the floor.
	_interior = Interior.new()
	_interior.position = Interior.AT
	add_child(_interior)
	move_child(_interior, _entities.get_index())
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_send_folk)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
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
	if _crossing:
		return
	if _indoors:
		if _interior.leaving(_player.position):
			_go_out()
		return
	if not _building and _house.at_door(_player.position):
		_go_in()
		return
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
		if not _indoors:
			_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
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


## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	_player.position = _interior.arrival()
	_player.face(Vector2.UP)
	_frame_camera(_interior.view())
	_crossing = false


## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
	_ground.visible = true
	_ground.process_mode = Node.PROCESS_MODE_INHERIT
	_player.position = _house.position + House.OUTSIDE
	_player.face(Vector2.DOWN)
	_limit_camera()
	_player.get_node("Camera2D").reset_smoothing()
	_crossing = false


## Holds the camera still on a room smaller than the screen: limits a screen
## wide, centred on it, so there is nowhere for the camera to go.
func _frame_camera(room: Rect2) -> void:
	var camera: Camera2D = _player.get_node("Camera2D")
	var half := get_viewport().get_visible_rect().size * 0.5
	var middle := room.get_center()
	camera.limit_left = int(middle.x - half.x)
	camera.limit_right = int(middle.x + half.x)
	camera.limit_top = int(middle.y - half.y)
	camera.limit_bottom = int(middle.y + half.y)
	camera.reset_smoothing()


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
	if _indoors:
		_sound.play(&"paso_piedra")
		return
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
	_stream_critters(live)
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


## The animals of the live square, at home: the world says which cell has one
## (`World.critter_at`), and this leaves out the ones that ran off less than
## `Critter.HIDES` ago and any whose home you have since built on, dug or lit a
## fire in.
func _stream_critters(live: Rect2i) -> void:
	for home: Vector2i in _critters.keys():
		if not live.has_point(home):
			_critters[home].queue_free()
			_critters.erase(home)
	var now := _clock.now()
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _critters.has(cell):
				continue
			var kind := World.critter_at(cell)
			if kind == Critter.NONE or now - _fled.get(cell, -Critter.HIDES) < Critter.HIDES:
				continue
			if _worked.has(cell) or _tilled.has(cell) or _crops.has(cell) \
					or _fires.has(cell) or _house.covers(cell):
				continue
			_add_critter(cell, kind)
	_stand_in_front()


func _add_critter(home: Vector2i, kind: int) -> void:
	var critter := Critter.new()
	critter.kind = kind
	critter.home = home
	critter.watch = _player
	critter.position = Grid.cell_to_world(home) + (World.prop_offset(home) * 0.5).round()
	# Its tree, if it climbs and the tree is still a tree.
	if Critter.KINDS[kind]["climbs"]:
		var tree: Harvestable = _props.get(World.refuge(home))
		if tree and tree.kind == Harvestable.TREE:
			critter.refuge = tree.position
	critter.fled.connect(func() -> void:
		_fled[home] = _clock.now()
		_critters.erase(home))
	_entities.add_child(critter)
	_critters[home] = critter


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
	# Where you wake is not somewhere you have arrived: a banner over the opening
	# was a caption on the one place you have not walked into.
	if _seen.is_empty():
		_seen[zone] = true
		return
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
		elif zone == World.RIO or zone == World.POZA or zone == World.LAGO:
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
	if _indoors:
		return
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
	if _indoors:
		return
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
	if _tired() and _knows(Toolkit.FIRE):
		_thought.think(&"cansado")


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
	# Indoors needs no fire: it is the room with the roof over it, and the
	# whole of a night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _indoors or (_house.finished() and _house.inside(_player.position))

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	if fire:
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
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _house.position + House.OUTSIDE if _indoors else _player.position,
		"heading": _player.heading(),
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

**`tools/pixellab.py`**

```python
#!/usr/bin/env python3
"""Turns a PixelLab character export into something the game or the importer reads.

    python3 tools/pixellab.py <export dir>                                 # what is in it
    python3 tools/pixellab.py <export dir> <animation> <out.png> <dir> ... # a sheet, as drawn
    python3 tools/pixellab.py <export dir> <animation> <dir> ...           # strips to import
    python3 tools/pixellab.py tileset <godot png> <out.png>                # a ground tileset
    python3 tools/pixellab.py objects <dir> <out.png> <row> ...            # objects, one row each
    python3 tools/pixellab.py actions <export dir> <out.png> <word,...> <dir> ... # actions, a row per direction

    python3 tools/pixellab.py art_src/pixellab/caveman Walking player_walk.png \\
        east south-east south south-west west north-west north north-east

PixelLab hands out a zip of single frames, one PNG per frame per direction, and
a `metadata.json` that says which file is which. There are two things to do
with them, and which one depends on whether the drawing is already the size the
game wants.

**A sheet** is for when it is. The frames go into `assets/` exactly as PixelLab
drew them - no resampling, no new palette, no redrawn outline - one row per
direction in the order given. This is what the caveman uses: he is drawn at
PixelLab's own size, about sixty pixels, because every step `import_art.py`
takes to make a big painting into small pixel art is a step that throws detail
away, and this art is pixel art already. It is also why nothing here scales at
draw time: a sprite shrunk on screen shimmers as it moves.

**Strips** are for when it is not - something that has to stand in a cell this
export was not drawn for. One horizontal strip per direction, which is the shape
`import_art.py` reads, and it does the rest: scale per source, one palette
across the batch, anchoring on the head.

It is a script of its own rather than a mode of the importer because the
importer is copied whole into the course, and a lesson should not have to change
because one more website exists.

The frames are read through the metadata rather than by globbing the folders,
because the metadata is what holds the order: `frame_000` sorts before
`frame_010`, but only by luck of the zero padding, and the animation names on
disk are cut to fifty characters while the metadata's keys are not.

**A tileset** is the third thing, and it is not a zip: PixelLab's tileset tool
hands out one PNG per pair of grounds, and its Godot export is laid out as
Godot's "blob" template - twelve by four tiles of 64 pixels, every way the upper
ground can sit against the lower. `World.BLOB` is the table of which tile is
which, and it is the layout rather than the drawing, so this only has to check
the size: a tileset that is not twelve by four is not that layout, and the table
would put every edge on the wrong side.

**Objects** are the fourth, and they come out of PixelLab one per folder with no
directions: a picture, and the animations made from it. `objects` lays them out
one row per look, and a row is pieces joined with `+`:

    tree_pine@swaying+tree_pine@shaking+tree_pine@tips   # three animations, end to end
    grass_cut@grows#0                                    # one frame of one
    stump                                                # the picture itself
    boulder&boulder_worn_1                               # a state, on its source's canvas
    plain_small_purple_wildflowers@noddin!               # specks cleared, see below

`@` picks an animation by any word of its name - PixelLab cuts the folder names
at fifty characters and once spelled "leaves" as "leves", so a word is what
survives - and `#` one frame of it. What the frames *are* is the game's to say,
in `Harvestable.LOOKS`; this prints how many each piece gave, to copy there.
A `!` at the end clears that piece's specks (`despeck`), for the one animation
that set a stray pixel floating over a clump of grass: never the whole sheet,
because an object's sparks and smoke are made of exactly such specks.

Every piece is lined up on its **base**, the lowest drawn row of its own first
frame, rather than on its canvas: a stump on a 48 canvas and a tree on a 96 one
have to stand on the same line, and that line is what the node's origin is. Per
piece and not per row, because a row can be three separate pictures - a sprout,
a stalk, a ripe ear - that PixelLab stood at three different heights, while the
frames of one animation must keep the offsets it drew them at or the sway would
bounce. A piece joined with `&` instead keeps the base of the one before it: a
PixelLab *state* is the same object redrawn on the same canvas, so its canvas is
already the registration, and the boulder cracked open drops chips lower than
the boulder whole stood - lined up on its own lowest pixel, the rock would jump
up the moment you hit it.

Unzip the export into `art_src/pixellab/<name>/` first. `art_src/` is not in git;
strips are written next to the export they came from, sheets into `assets/`.
"""

import json
import os
import sys

from import_art import ALPHA_CUT, ASSETS, decode_png, write_png

## The flat grey PixelLab sometimes draws under the feet, and only sometimes: of
## the caveman's walk it put one under the front view and none under the side or
## the back. Left in, it is a shadow that appears when he walks down the screen
## and vanishes when he turns, flickering, because it is not in every frame
## either. It is one exact colour that nothing else in a character uses, so it
## is removed by colour - and counted, so a new export whose shadow is some other
## grey says so instead of quietly keeping it.
SHADOW = (127, 126, 127)

## Empty space around every frame of a strip, above and below as well as
## between. Between, because `find_frames` splits on empty columns, and a frame
## whose arm reaches the edge of its 64-pixel canvas would touch the next one and
## come back as a single, very wide caveman. Above and below, because PixelLab
## draws the figure right up to the edge - the top of the hair in the front walk
## is on row 0 - and `load_keyed` floods inwards from the image border through
## anything dark and neutral, which is exactly what an outline is. It ate the top
## of his head.
GAP = 8


def load(folder):
    with open(os.path.join(folder, "metadata.json")) as f:
        return json.load(f)


def animations(meta):
    """Every animation in the export, by name: {name: {direction: [paths]}}.

    Plus `rotations`, the character standing, as an animation of one frame per
    direction: a template run has no standing frame of its own, and stacked as
    `rotations,running` the still and the run come out on one sheet, cut with
    one box."""
    found = {}
    for state in meta["states"]:
        found.update(state["frames"].get("animations", {}))
        still = state["frames"].get("rotations", {})
        if still and "rotations" not in found:
            found["rotations"] = {d: [p] for d, p in still.items()}
    return found


def describe(folder):
    meta = load(folder)
    for state in meta["states"]:
        c = state["character"]
        print("%s: %dx%d, vista %s, %d direcciones" % (c["name"],
            c["size"]["width"], c["size"]["height"], c["view"], c["directions"]))
    for name, dirs in sorted(animations(meta).items()):
        counts = sorted({len(v) for v in dirs.values()})
        print("  %-52s %d direcciones, %s fotogramas" % (name, len(dirs),
            "/".join(str(n) for n in counts)))


def frames_of(folder, paths):
    """The frames as drawn, shadow removed, and how many pixels of it there were."""
    frames, dropped = [], 0
    for rel in paths:
        _, _, rows = decode_png(os.path.join(folder, rel))
        for line in rows:
            for x, px in enumerate(line):
                if px[3] >= ALPHA_CUT and px[:3] == SHADOW:
                    line[x] = (0, 0, 0, 0)
                    dropped += 1
        frames.append(rows)
    return frames, dropped


## Below this many pixels, a patch of a frame that touches nothing else is a
## speck rather than part of him. PixelLab's `v3` walks leave the odd one - a
## dash of outline a few pixels off his shoulder - and on a walk cycle a speck
## blinks. Only the character sheets are cleaned: an object's sparks and smoke
## are made of exactly such patches.
SPECK = 12


def despeck(frame):
    """Clears every patch of fewer than SPECK pixels that touches no other, and
    says how many pixels went. Eight-way neighbours, so a diagonal line is one
    patch, and a rod's thin shaft stays joined to the hand that holds it."""
    h, w = len(frame), len(frame[0])
    seen = [[False] * w for _ in range(h)]
    cleared = 0
    for y0 in range(h):
        for x0 in range(w):
            if seen[y0][x0] or frame[y0][x0][3] < ALPHA_CUT:
                continue
            patch, todo = [], [(x0, y0)]
            seen[y0][x0] = True
            while todo:
                x, y = todo.pop()
                patch.append((x, y))
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] \
                                and frame[ny][nx][3] >= ALPHA_CUT:
                            seen[ny][nx] = True
                            todo.append((nx, ny))
            if len(patch) < SPECK:
                for x, y in patch:
                    frame[y][x] = (0, 0, 0, 0)
                cleared += len(patch)
    return cleared


def strip(frames):
    """The frames side by side on one transparent row, with room round each."""
    height = max(len(f) for f in frames) + GAP * 2
    width = sum(len(f[0]) for f in frames) + GAP * (len(frames) + 1)
    out = [[(0, 0, 0, 0)] * width for _ in range(height)]
    x = GAP
    for f in frames:
        for y, line in enumerate(f):
            out[GAP + y][x:x + len(line)] = line
        x += len(f[0]) + GAP
    return out


def sheet(rows_of_frames):
    """One row per direction, every frame cut with the same box.

    The same box for all of them, not one per frame, and that is the whole trick:
    PixelLab puts every direction on the same canvas with the figure already
    registered on it, feet on one line and body on one centre, so cutting each
    frame to its own bounds would throw that registration away and the importer
    would have to guess it back. The box is the smallest that holds every opaque
    pixel of every frame, widened to be symmetric about the canvas centre - so
    the figure's centre is the cell's - and made even both ways so that the
    sprite's offset lands on whole pixels.
    """
    canvas_w = len(rows_of_frames[0][0][0])
    x0, y0, x1, y1 = canvas_w, None, 0, 0
    for frames in rows_of_frames:
        for f in frames:
            for y, line in enumerate(f):
                for x, px in enumerate(line):
                    if px[3] >= ALPHA_CUT:
                        x0, x1 = min(x0, x), max(x1, x + 1)
                        y0 = y if y0 is None else min(y0, y)
                        y1 = max(y1, y + 1)
    half = max(canvas_w // 2 - x0, x1 - canvas_w // 2)
    left = canvas_w // 2 - half
    cell_w = half * 2
    cell_h = (y1 - y0) + (y1 - y0) % 2
    top = y1 - cell_h               # an odd height grows upwards: feet stay down
    columns = max(len(frames) for frames in rows_of_frames)
    out = [[(0, 0, 0, 0)] * (cell_w * columns)
           for _ in range(cell_h * len(rows_of_frames))]
    for r, frames in enumerate(rows_of_frames):
        for c, f in enumerate(frames):
            for y in range(cell_h):
                sy = top + y
                if 0 <= sy < len(f):
                    out[r * cell_h + y][c * cell_w:(c + 1) * cell_w] = \
                        f[sy][left:left + cell_w]
    return out, cell_w, cell_h, columns


## The Godot blob layout: twelve tiles by four, each this many pixels square.
BLOB_TILE = 64
BLOB_GRID = (12, 4)


def tileset(source, target):
    width, height, rows = decode_png(source)
    want = (BLOB_GRID[0] * BLOB_TILE, BLOB_GRID[1] * BLOB_TILE)
    if (width, height) != want:
        raise SystemExit("%s mide %dx%d, y un tileset de Godot de PixelLab mide %dx%d"
                         % (source, width, height, want[0], want[1]))
    write_png(os.path.join(ASSETS, target), rows)


def piece(folder, spec):
    """The frames one piece of a row names: `name`, `name@word` or `name@word#k`,
    any of them with a `!` to clear its specks."""
    clean = spec.endswith("!")
    name, _, rest = spec.rstrip("!").partition("@")
    word, _, pick = rest.partition("#")
    where = os.path.join(folder, name)
    if not word:
        shots = sorted(os.listdir(os.path.join(where, "rotations")))
        paths = [os.path.join("rotations", shots[0])]
    else:
        found = [a for a in sorted(os.listdir(os.path.join(where, "animations")))
                 if word in a]
        if len(found) != 1:
            raise SystemExit("%s: %r casa con %d animaciones" % (name, word, len(found)))
        frames = os.path.join("animations", found[0], "unknown")
        paths = [os.path.join(frames, f)
                 for f in sorted(os.listdir(os.path.join(where, frames)))]
        if pick:
            paths = [paths[int(pick)]]
    got, dropped = frames_of(where, paths)
    if clean:
        specks = sum(despeck(f) for f in got)
        print("  %s: %d px de motas quitados" % (name, specks))
    return got, dropped


def opaque_rows(frame):
    return [y for y, line in enumerate(frame) if any(p[3] >= ALPHA_CUT for p in line)]


def objects(folder, target, specs):
    rows = []
    for spec in specs:
        frames, counts = [], []
        for group in spec.split("+"):
            for n, part in enumerate(group.split("&")):
                got, dropped = piece(folder, part)
                if n == 0:
                    base = opaque_rows(got[0])[-1] + 1
                frames += [(f, base) for f in got]
                counts.append(len(got))
                if dropped:
                    print("  %s: %d px de sombra quitados" % (part, dropped))
        rows.append((spec, frames, counts))
    lay_out(rows, target)


def actions(folder, target, words, directions):
    """A character's animations, a row per direction each, laid out like objects.

    `words` is a comma-separated list, one per animation, in the order the game
    numbers its actions: the sheet is every direction of the first, then every
    direction of the second, so an action's rows start at its number times the
    number of directions. One sheet for all of them, so they share one cell and
    one offset and the sprite never has to be told which it is showing.

    The same layout and for the same reason: each row stands on the base of its
    own first frame, which for every action PixelLab drew is the caveman standing
    with his feet on the ground before he moves. That is what lines the action up
    with the walk - not the canvas, which is 84 here and 64 there, and on which
    the feet are two pixels lower than the centring would put them.
    """
    anims = animations(load(folder))
    rows = []
    for word in words.split(","):
        found = [a for a in anims if word in a]
        if len(found) != 1:
            raise SystemExit("%r casa con %d animaciones: %s" % (word, len(found), found))
        for d in directions:
            got, dropped = frames_of(folder, anims[found[0]][d])
            base = opaque_rows(got[0])[-1] + 1
            rows.append(("%s %s" % (word, d), [(f, base) for f in got], [len(got)]))
    lay_out(rows, target)


def lay_out(rows, target):

    # Above and below each piece's own base, and how far either side of its
    # canvas centre, across every frame - the cell is the largest of each.
    above = below = half = 0
    for _, frames, _ in rows:
        for f, base in frames:
            centre = len(f[0]) // 2
            drawn = opaque_rows(f)
            if not drawn:
                continue
            above = max(above, base - drawn[0])
            below = max(below, drawn[-1] + 1 - base)
            for line in f:
                xs = [x for x, p in enumerate(line) if p[3] >= ALPHA_CUT]
                if xs:
                    half = max(half, centre - xs[0], xs[-1] + 1 - centre)
    cell_w, cell_h = half * 2, above + below + (above + below) % 2
    columns = max(len(frames) for _, frames, _ in rows)
    out = [[(0, 0, 0, 0)] * (cell_w * columns) for _ in range(cell_h * len(rows))]
    for r, (spec, frames, counts) in enumerate(rows):
        for c, (f, base) in enumerate(frames):
            centre = len(f[0]) // 2
            for y in range(cell_h):
                sy = base - above + y
                if not 0 <= sy < len(f):
                    continue
                for x in range(cell_w):
                    sx = centre - half + x
                    if 0 <= sx < len(f[0]):
                        out[r * cell_h + y][c * cell_w + x] = f[sy][sx]
        print("fila %d: %s -> %s" % (r, spec, "+".join(str(n) for n in counts)))
    write_png(os.path.join(ASSETS, target), out)
    print("celda %dx%d, %d columnas, %d filas -> offset = (0, %d), base a %d px de arriba"
          % (cell_w, cell_h, columns, len(rows), cell_h // 2 - above, above))


def main(argv):
    if not argv:
        raise SystemExit(__doc__)
    if argv[0] == "tileset":
        tileset(argv[1], argv[2])
        return
    if argv[0] == "objects":
        objects(argv[1], argv[2], argv[3:])
        return
    if argv[0] == "actions":
        actions(argv[1], argv[2], argv[3], argv[4:])
        return
    folder = argv[0]
    if len(argv) == 1:
        describe(folder)
        return
    # Several animations, comma-separated, are stacked: every direction of the
    # first, then every direction of the next. That is how the walk carries
    # each tool in his hands - six walks on one sheet, cut with one box.
    names = argv[1].split(",")
    target = next((a for a in argv[2:] if a.lower().endswith(".png")), None)
    directions = [a for a in argv[2:] if a != target]
    anims = animations(load(folder))
    for name in names:
        if name not in anims:
            raise SystemExit("no hay animacion %r; hay: %s" % (name, ", ".join(sorted(anims))))
        for d in directions:
            if d not in anims[name]:
                raise SystemExit("%s no tiene la direccion %r; tiene: %s"
                                 % (name, d, ", ".join(sorted(anims[name]))))

    rows, written = [], []
    for name, d in [(n, d) for n in names for d in directions]:
        frames, dropped = frames_of(folder, anims[name][d])
        specks = sum(despeck(f) for f in frames)
        print("%s %s: %d fotogramas, %d px de sombra y %d de motas quitados"
              % (name, d, len(frames), dropped, specks))
        if target:
            rows.append(frames)
        else:
            out = os.path.join(folder, "%s_%s.png" % (name, d))
            write_png(out, strip(frames))
            written.append(out)

    if target:
        pixels, cell_w, cell_h, columns = sheet(rows)
        write_png(os.path.join(ASSETS, target), pixels)
        print("celda %dx%d, %d columnas, %d filas -> offset = (0, %d)"
              % (cell_w, cell_h, columns, len(rows), -cell_h // 2))
    else:
        print("\nlas tiras van en este orden a import_art.py, por ejemplo:")
        print("  python3 tools/import_art.py character " + " ".join(written))


if __name__ == "__main__":
    main(sys.argv[1:])
```
