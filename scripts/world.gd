class_name World
extends RefCounted

## The map: sixteen zones over 280 by 280 cells, and not one cell of it a node.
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

## That strip holds four straight edges and four corners, each drawn this many
## ways so a long edge does not repeat every 32 pixels.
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
const ARROYO := 15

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
## `music` is which of the four beds plays there. Four for sixteen zones, because
## sixteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline, the badland and the crags
## are all the same kind of empty.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba", "music": &"llanura",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2, Harvestable.YEW: 1, Harvestable.RESIN: 1},
		"step": &"paso_hierba", "music": &"bosque",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6, Harvestable.OBSIDIAN: 1},
		"step": &"paso_piedra", "music": &"piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3, Harvestable.RESIN: 2},
		"step": &"paso_piedra", "music": &"piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1, Harvestable.OBSIDIAN: 2},
		"step": &"paso_piedra", "music": &"piedra",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2, Harvestable.FLAX: 2},
		"step": &"paso_hierba", "music": &"llanura",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6, Harvestable.FLAX: 3},
		"step": &"paso_hierba", "music": &"bosque",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 88, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 1},
		"step": &"paso_arena", "music": &"agua",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba", "music": &"bosque",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 8, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall, and `quiet` so that stepping over one does not change the
	# music - the place is still the place on both sides.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true, "sow": false,
		"fish": 3, "finds": {}, "step": &"paso_arena", "music": &"llanura",
		"quiet": true,
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 70}, "step": &"paso_piedra", "music": &"piedra",
	},
}

## The whole world, in cells. Fifty times the old field's 40x40, near enough:
## 78400 against 1600.
const SIZE := Vector2i(280, 280)

## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is open sea to the east and, everywhere else, deep forest or crags,
## whichever the land beside it is (`ROCKBOUND`).
const BORDER := 8
const ROCKBOUND := [CUMBRES, CANTERA, PARAMO, PLAYA, RISCOS]

## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`, and in and
## out by `COAST_JAGS` over a few cells, or it was a ruled line; the beach is
## the last `BEACH` cells of land before it - wide enough to be seen, since a
## frontier draws a cell with its neighbour's ground up to `BLEND` cells off,
## and four cells of sand were drawn as the meadow behind them. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248
const COAST_SWING := 9
const COAST_JAGS := 2
const BEACH := 10
const BEACH_SWING := 4
const RIVER_Y := 118
const RIVER_SWING := 13
const RIVER_HALF := 2
const MOUTH_HALF := 6
const SNOW_Y := 24
const SNOW_SWING := 6
const PARAMO_Y := 238
const PARAMO_SWING := 9
const BOSQUE_X := 140

## How the land's frontiers are bent. Every frontier above is a line that wanders
## along one axis, and seen from above that is a coastline drawn with a ruler
## that wobbles: the snowline is a horizontal band, the wood ends at a vertical
## one, the marsh is a box. So the land zones are decided at a point shoved
## about in two dimensions - `WARP` cells over `WARP_SIZE`, and a finer
## `RAGGED` over `RAGGED_SIZE` on top - which turns each straight frontier into
## a coast with headlands and bays. Only the land: the river, the sea, the beach
## and the fords stay where they were, because the paths and the fords were laid
## out on them.
const WARP := 18.0
const WARP_SIZE := 22.0
const RAGGED := 5.0
const RAGGED_SIZE := 6.0

## And how they blur. Walking out of the plain into the wood should not be one
## step from grass to forest floor, so near a frontier the two lands interleave:
## a cell is *drawn* with the ground of a cell up to `BLEND` cells away
## (`ground_zone`), in patches, and what grows on it is rolled from the finds of
## somewhere up to `MINGLE` cells away (`prop_at`), so the first trees come
## before the forest does and thin out after it. `BLENDS` are the lands that
## take part: open ground you can walk on. Water, crags, the deep border forest
## and the paths keep their own edges.
const BLEND := 6.0
const BLEND_SIZE := 2.5
const MINGLE := 6
const BLENDS := [LLANADA, BOSQUE, CANTERA, CUMBRES, PARAMO, MARISMA, CIENAGA, PLAYA]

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

## The brooks: the water coming down off the moor and the snow to the river,
## so the river is the bottom of a valley that drains into it rather than a
## line drawn across the map. Each is a line of cells from its spring to where it
## runs into the river, bent like the paths (`ROAD_WANDER`, `ROAD_BEND`) but
## narrower (`STREAM_HALF`), and you can wade them (`ARROYO`): a stream you had
## to bridge every few minutes would be a fence. Where one crosses a path, the
## path stops at the water on either side, which is what a ford looks like.
const STREAMS := [
	# Off the moor, west of the village, down to the river.
	[Vector2i(62, 252), Vector2i(63, 232), Vector2i(56, 212), Vector2i(60, 194),
		Vector2i(52, 172), Vector2i(55, 150), Vector2i(49, 132), Vector2i(47, 116)],
	# Off the snow, down through the wood.
	[Vector2i(112, 30), Vector2i(114, 50), Vector2i(106, 70), Vector2i(111, 90),
		Vector2i(110, 112)],
	# Off the moor to the east, past the crag, across both roads.
	[Vector2i(172, 242), Vector2i(166, 222), Vector2i(170, 204), Vector2i(162, 184),
		Vector2i(166, 162), Vector2i(160, 142), Vector2i(158, 120)],
]
const STREAM_HALF := 0.95


## The places you cannot go, which are what make the map somewhere to find
## your way round rather than an open field: lakes, and crags of piled rock.
## Each is a blob like the bog - a centre in cells and a half-size - with the same
## wobbling edge, and none of them is across a path. A lake is water with a sand
## bank, like the river, and has fish; a crag is rock you walk round.
##
## The first lake is the village's pond, a short walk south-west of the hearth:
## the river is a long way to go to learn to fish, and the fisherwoman's hut
## stands at the end of the village nearest it.
const LAKES := [
	[Vector2i(73, 196), Vector2(5.0, 3.5)],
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
const CLEARING := 16.0

## The hearth in the middle of it, the one fire that was there before you were:
## you wake up beside it. One cell east of where you lie, so the first thing you
## see is you and it side by side.
const HEARTH := START + Vector2i(1, 0)

## Where the house goes: the middle of a five-cell square a few steps north of
## where you wake, in the clearing and in sight from the first moment - the
## middle of the village's north row (`VILLAGE`). It is
## marked out - a square of trodden earth, a stake at each corner - from the
## start, because the first thing he wants is a roof and the first thing the
## player needs is to know where it will stand.
const PLOT := START + Vector2i(0, -7)
## How many cells either side of a plot's middle are kept clear of flowers: its
## five-cell square and one more.
const PLOT_CLEAR := 3
## How many cells past the clearing the ground takes to go from all grass to as
## bare as the plain is anywhere else.
const KEPT := 8.0

## The market (`Market`): a fire in a clearing of its own by the south-east
## shore, at the end of the south path, a long walk from the village. Nothing
## grows within `MARKET_CLEAR` cells of it, the way nothing grows on a plot.
const MARKET := Vector2i(224, 230)
const MARKET_CLEAR := 8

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

## The paths: trodden earth from the village out to everywhere worth going, so
## the world has a way through it and a reason to go one way rather than another.
## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of
## one, the line itself pushed sideways by value noise along it (`ROAD_WANDER`,
## over `ROAD_BEND` cells), so a path bends round nothing in particular the way a
## path does, and keeps its width while it does (`_near_road`). Where they meet
## the river they meet it at a ford.
##
## A path is not a zone. It is drawn over whatever zone it crosses and asks
## nothing of it: walking along one does not change the music, the woods are
## still the woods. What it does change is what grows on it
## - nothing, no tree, no flower, no crop - and what the ground looks like:
## `ROAD`, trodden earth of its own, with its edges reaching ragged into the grass
## the way every frontier does (`ROADED`).
const ROADS := [
	# North, out of the east end of the square, over the western ford and into
	# the wood.
	[Vector2i(102, 178), Vector2i(104, 168), Vector2i(95, 155), Vector2i(91, 140),
		Vector2i(89, 128), Vector2i(89, 108), Vector2i(86, 98), Vector2i(78, 90),
		Vector2i(70, 82), Vector2i(60, 72)],
	# East, along the plain, over the eastern ford and up to the quarry.
	[Vector2i(104, 168), Vector2i(110, 160), Vector2i(122, 151), Vector2i(150, 146),
		Vector2i(178, 139), Vector2i(190, 130), Vector2i(191, 108), Vector2i(182, 97),
		Vector2i(168, 91), Vector2i(172, 80), Vector2i(175, 75)],
	# South, across the moor to the beach.
	[Vector2i(102, 178), Vector2i(103, 194), Vector2i(115, 212), Vector2i(145, 227),
		Vector2i(180, 236), Vector2i(215, 239), Vector2i(238, 237)],
	# Up from it to the market.
	[Vector2i(215, 239), Vector2i(220, 236), Vector2i(224, 233)],
	# A branch off the east road into the marsh.
	[Vector2i(178, 139), Vector2i(196, 141), Vector2i(206, 149), Vector2i(212, 158)],
	# The main street: from where the paths leave, west along the square between
	# the hearth and the south row, and down to the pond.
	[Vector2i(102, 178), Vector2i(99, 181), Vector2i(76, 181), Vector2i(74, 190)],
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

## The four orthogonal steps. `AROUND` is the eight, and the two are not
## interchangeable: a mask of which sides have a bank wants all eight, and a
## distance to a frontier wants only the four that are actually one cell away.
const SIDES := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## Which frame of a transition strip faces which way, for all sixteen ways water
## can surround a cell. The strips hold four straight edges and four corners, so a
## spit of land with water on three sides borrows the corner that turns its back
## on the open side. Index is the mask - 1 top, 2 right, 4 bottom, 8 left, which
## is `AROUND`'s order; the frame is the group, and the wandering within it is
## picked per cell.
const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## The small things that grow on the ground and are only there to be walked over:
## flowers on the plain, for now, and in time a few for every zone.
##
## They are not props. A prop is a node you can work and the streamer keeps fifty
## cells of them alive round you; these are a bare `Sprite2D` each, which `ground.gd`
## makes and frees for exactly the cells it draws, with no body and nothing to
## work. They are Y-sorted in `Entities/Flowers` with everyone else, so a flower
## below his feet stands in front of them, as a real one would.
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
##
## Grass grows among them (`blades`, lesson 75): tufts that are only walked
## through like the flowers, sway in the same breeze and are parted by the same
## feet, but evenly over the zone and not in meadows - the pictures after the
## flowers' (`blades_from`, `blades_kinds`), and never visited by bees.
const DECOR := preload("res://assets/decor.png")
const DECOR_CELL := Vector2(30.0, 30.0)
const DECOR_BASE := 30.0
const DECOR_FRAMES := 9
const ADORNS := {
	LLANADA: {"from": 0, "kinds": [4, 3, 3], "thick": 55, "stray": 1,
		"meadow": 0.58, "edge": 0.08, "blades": 10, "blades_from": 10, "blades_kinds": 4},
}
## The highest `blades` in `ADORNS`: the cheap roll that says no first.
const BLADES_MOST := 10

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


## The bend is a shift of the whole line, across it, by noise read where the
## cell's nearest point on the line is - so the cells either side of one point
## are shifted alike, and the path is as wide everywhere. Shoving each cell
## about on its own, as the brooks do (`_near_line`), stretched a path in one
## place and pinched it in the next, which a trodden way does not do.
static func _near_road(cell: Vector2i) -> bool:
	return _road_through(cell) != Vector2.ZERO


## Which way the path runs through a cell - its segment's direction - or zero
## if no path does: `_near_road`, and the way the stones lie across a brook.
static func _road_through(cell: Vector2i, half := ROAD_HALF) -> Vector2:
	var near: Array = _road_off(cell)
	return near[0] if near[1] <= half else Vector2.ZERO


## The path nearest a cell: its direction there and how far the cell is from
## its middle, in cells (`INF` with no path near). The bend is a shift of the
## whole line across itself by noise read at the nearest point.
static func _road_off(cell: Vector2i) -> Array:
	var at := Vector2(cell)
	var reach := ROAD_HALF + ROAD_WANDER
	var best := [Vector2.ZERO, INF]
	for road: Array in ROADS:
		for i in road.size() - 1:
			var a := Vector2(road[i])
			var b := Vector2(road[i + 1])
			if at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \
					or at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:
				continue
			var near := Geometry2D.get_closest_point_to_segment(at, a, b)
			var across := (b - a).normalized().orthogonal()
			var shift := (_smooth(Vector2i(near.round()), ROAD_BEND, 5501) - 0.5) \
				* ROAD_WANDER * 2.0
			var off := at - near
			# Off the end of a segment its nearest point is the end: round it,
			# about the end shifted as the rest is, so two segments meeting at an
			# angle are joined rather than notched.
			var apart := (off - across * shift).length() \
				if absf(off.dot((b - a).normalized())) > 0.01 \
				else absf(off.dot(across) - shift)
			if apart < best[1]:
				best = [(b - a).normalized(), apart]
	return best


## Where a path crosses a brook it carries on over stepping stones, so the
## water does not cut it in two: the row of `FORDS` laid on this cell - the
## stones in a row across the screen or up it, whichever the path runs nearer
## - or -1 for none. Memoised like `on_road`.
const FORDS_SHEET := preload("res://assets/fords.png")
const FORD_CELL := Vector2(30.0, 30.0)
static var _stones := {}
static func stones_at(cell: Vector2i) -> int:
	var known: int = _stones.get(cell, -2)
	if known != -2:
		return known
	var row := -1
	if zone_at(cell) == ARROYO and not in_clearing(cell):
		# The middle of the path only, a row of stones and not a paving: the
		# cell nearer its middle than the cells either side of it across it.
		var near: Array = _road_off(cell)
		var way: Vector2 = near[0]
		if near[1] <= ROAD_HALF:
			var step := Vector2i(0, 1) if absf(way.x) >= absf(way.y) else Vector2i(1, 0)
			if _road_off(cell + step)[1] > near[1] and _road_off(cell - step)[1] >= near[1]:
				row = 0 if step == Vector2i(0, 1) else 1
	_stones[cell] = row
	return row


## Whether a cell or one of its four sides is path, as far as the line goes
## (`_near_road`, without asking the zone, which is what is being decided).
static func _by_road(cell: Vector2i) -> bool:
	if _near_road(cell):
		return true
	for side: Vector2i in SIDES:
		if _near_road(cell + side):
			return true
	return false


## Whether a cell is within `half` of any of `lines` (each a list of cells),
## measured from a point shoved about by smooth noise so the line bends.
static func _near_line(cell: Vector2i, lines: Array, half: float) -> bool:
	var at := Vector2(cell) + Vector2(
		_smooth(cell, ROAD_BEND, 5501) - 0.5, _smooth(cell, ROAD_BEND, 7703) - 0.5) \
		* ROAD_WANDER * 2.0
	var reach := half + ROAD_WANDER
	for road: Array in lines:
		for i in road.size() - 1:
			var a := Vector2(road[i])
			var b := Vector2(road[i + 1])
			# The box round the segment first: almost every segment is nowhere
			# near, and this is four comparisons.
			if at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \
					or at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:
				continue
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= half:
				return true
	return false


## The picture growing on a cell, as a row of `decor.png`, or -1 for none.
##
## Never where something else stands - a prop, or the sand of a bank, which is
## the one place in the plain no flower grows - and the same every time, like
## everything else here: a clump of daisies you noticed is still there tomorrow.
## A flower if one grows there, else perhaps a tuft of grass (`_blades_at`).
static func adorn_at(cell: Vector2i) -> int:
	var flower := _flower_at(cell)
	return flower if flower >= 0 else _blades_at(cell)


## Whether a picture of `decor.png` is a flower, and not grass: bees visit the
## one and not the other.
static func flowers(picture: int) -> bool:
	for adorn: Dictionary in ADORNS.values():
		if adorn.has("blades_from") and picture >= adorn["blades_from"] \
				and picture < adorn["blades_from"] + adorn["blades_kinds"]:
			return false
	return true


## A tuft of grass blades where no flower grows: `blades` percent of the cells
## of a zone that has them, scattered evenly - grass is everywhere, not in
## meadows - one of `blades_kinds` pictures from `blades_from`. The same places
## as flowers refuse them refuse it, and the village's plots.
static func _blades_at(cell: Vector2i) -> int:
	var dice := roll(cell, 39916801)
	if dice >= BLADES_MOST:
		return -1
	var zone := zone_at(cell)
	if not ADORNS.has(zone) or not ADORNS[zone].has("blades"):
		return -1
	var adorn: Dictionary = ADORNS[zone]
	if dice >= adorn["blades"] or (in_clearing(cell) and _on_plot(cell)):
		return -1
	if prop_at(cell) != Harvestable.GONE or _water_ring(cell) != 0 or on_road(cell):
		return -1
	if _on_earth(cell, ZONES[zone]["lush"]):
		return -1
	return int(adorn["blades_from"]) + roll(cell, 15485867) % int(adorn["blades_kinds"])


## The roll comes before the zone and the field, because it is the cheap question
## and it says no to nearly half the cells before anything is eased.
static func _flower_at(cell: Vector2i) -> int:
	var dice := roll(cell, 86028121)
	if dice >= _likeliest():
		return -1
	var zone := zone_at(cell)
	if not ADORNS.has(zone):
		return -1
	var adorn: Dictionary = ADORNS[zone]
	# The village is not a meadow: the odd flower, and none where a building is
	# to go.
	if in_clearing(cell):
		if dice >= adorn["stray"] or _on_plot(cell):
			return -1
	elif dice >= _chance(cell, adorn):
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


## Whether a cell is on one of the village's plots, or a cell round it.
static func _on_plot(cell: Vector2i) -> bool:
	for plot: Vector2i in VILLAGE.values():
		var off := (cell - plot).abs()
		if maxi(off.x, off.y) <= PLOT_CLEAR:
			return true
	return false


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
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING
		+ _wave(cell.y, 41, 7) * COAST_JAGS)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		# Past the edge, what the land beside it would grow into: crags above
		# snow, quarry, moor and beach - deep forest behind them read as a
		# hedge round the map - and deep forest everywhere else.
		var edge := _zone_of(cell.clamp(Vector2i.ZERO, SIZE - Vector2i.ONE))
		return RISCOS if edge in ROCKBOUND else FRONDA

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

	if not in_clearing(cell) and _near_line(cell, STREAMS, STREAM_HALF):
		return ARROYO

	for crag: Array in CRAGS:
		if _in_blob(cell, crag[0], crag[1]):
			return RISCOS
	for lake: Array in LAKES:
		if _in_blob(cell, lake[0], lake[1]):
			return LAGO

	# Which side of the river is decided on the cell itself, or the wood would
	# spill over the water; where on that side, on the bent point.
	var north := cell.y < centre
	var bent := _bent(cell)
	var here := cell
	cell = Vector2i(bent.round())
	if north:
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
		# two or four and not a single tile of water in the mud. Never on a path
		# or the cell beside it: a pool cut square across the way, the path
		# stopping at its straight edge, looked like a hole in the map.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE and not _by_road(here) \
			else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Where a cell is taken to be for deciding which land it is: itself, shoved by
## two layers of smooth noise (`WARP`, `RAGGED`).
static func _bent(cell: Vector2i) -> Vector2:
	return Vector2(cell) \
		+ Vector2(_smooth(cell, WARP_SIZE, 1301) - 0.5,
			_smooth(cell, WARP_SIZE, 2203) - 0.5) * WARP * 2.0 \
		+ Vector2(_smooth(cell, RAGGED_SIZE, 3307) - 0.5,
			_smooth(cell, RAGGED_SIZE, 4409) - 0.5) * RAGGED * 2.0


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
	return ZONES[zone_at(cell)]["walk"] and not falls_at(cell)


## Whether seed takes there. The plain and the marsh, and nowhere else.
static func sowable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["sow"] and not on_road(cell)


## Whether there are fish under it, shoal or no shoal.
static func watery(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["fish"] > 0


## Whether this particular cell of water has a shoal in it, given where fish
## have `moved` lately: cell -> `[here, when]`, true for where a fished-out shoal
## went and false for where it was.
##
## Fixed per cell rather than rolled, so a stretch of bank you learn is a good
## spot stays a good spot - and worked out on the spot rather than listed, which
## is what lets the sea be as big as it is.
##
## A cell of water is in the running `SHOAL_THICK` times as often as its zone's
## `fish`, and only out on the line where shoals sit (`on_shoal_line`); it has
## the shoal only if no cell in the running within `SHOAL_APART` outranks it
## (`_shoal_rank`). So no two shoals are ever nearer than that: from anywhere on
## the bank there is one to cast at, never a choice of three, and the rod goes
## to the one the ring is round - always about as far out, so the cast PixelLab
## drew is the cast that reaches it. Fish one out and it drops out of
## the running, and the place it moved to jumps the queue - which is all it
## takes for fish to move rather than run out.
static func has_shoal(cell: Vector2i, moved := {}) -> bool:
	if not _in_the_running(cell, moved):
		return false
	var rank := _shoal_rank(cell, moved)
	for dy in range(-SHOAL_APART, SHOAL_APART + 1):
		for dx in range(-SHOAL_APART, SHOAL_APART + 1):
			var other := cell + Vector2i(dx, dy)
			if other != cell and _in_the_running(other, moved) \
					and _shoal_rank(other, moved) < rank:
				return false
	return true


## How much likelier than its `fish` a cell is to be in the running for a shoal,
## and how far apart, in cells either way, two shoals always are: past twice
## `main.gd`'s `SHOAL_REACH`, so a cast never has two to choose from.
const SHOAL_THICK := 10
const SHOAL_APART := 4


static func _in_the_running(cell: Vector2i, moved: Dictionary) -> bool:
	if moved.has(cell):
		return moved[cell][0]
	var chance: int = ZONES[zone_at(cell)]["fish"]
	return chance > 0 and roll(cell, 45589) < chance * SHOAL_THICK and on_shoal_line(cell)


## How far out from the bank a shoal sits, in cells: two, the far row of a
## narrow river and a cast's length off any other shore, so every shoal is
## fished with the same throw.
const SHOAL_OUT := 2

## Cell -> how far it is from the nearest cell without fish, up to one past
## `SHOAL_OUT`; asked many times over for the same few cells by `has_shoal`.
static var _offshore := {}


## Whether a cell of water is where shoals sit: `SHOAL_OUT` cells from the bank,
## or, in water too narrow to have such a cell - a brook - its middle, where
## nothing beside it is further out. Never in the shallows of a wide water,
## where the float would land at your feet.
static func on_shoal_line(cell: Vector2i) -> bool:
	if not watery(cell):
		return false
	var out := _out(cell)
	if out != SHOAL_OUT:
		if out > SHOAL_OUT:
			return false
		for side: Vector2i in SIDES:
			if _out(cell + side) > out:
				return false
	return true


static func _out(cell: Vector2i) -> int:
	if _offshore.has(cell):
		return _offshore[cell]
	var out := SHOAL_OUT + 1
	if not watery(cell):
		out = 0
	else:
		for ring in range(1, SHOAL_OUT + 1):
			for dy in range(-ring, ring + 1):
				for dx in range(-ring, ring + 1):
					if maxi(absi(dx), absi(dy)) == ring and out > ring \
							and not watery(cell + Vector2i(dx, dy)):
						out = ring
			if out <= ring:
				break
	_offshore[cell] = out
	return out


## A cell's place in the queue for a shoal: a hash, with the cell itself to
## break ties, so two neighbours never both win - and first of all for where
## fish have just moved to.
static func _shoal_rank(cell: Vector2i, moved: Dictionary) -> int:
	if moved.has(cell):
		return -1
	return roll(cell, 7919) * 1000000 + (cell.x + SHIFT) % 1000 * 1000 + (cell.y + SHIFT) % 1000


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	if in_clearing(cell) or on_road(cell) or Cave.by_mouth(cell):
		return Harvestable.GONE
	var zone := zone_at(cell)
	# Near a frontier, rolled against a neighbour's scatter as often as not:
	# the cell `MINGLE` cells or less away that this one's dice point at. The
	# further from the frontier, the fewer of those land across it, which is
	# what makes the trees thin out rather than stop.
	if zone in BLENDS:
		var other := zone_at(cell + Vector2i(roll(cell, 6067) % (MINGLE * 2 + 1) - MINGLE,
			roll(cell, 8111) % (MINGLE * 2 + 1) - MINGLE))
		if other in BLENDS:
			zone = other
	var finds: Dictionary = ZONES[zone]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			# Nothing on a bank: a tree or a rock on the cell beside the water
			# stood out over it, its foot past the turf's ragged edge.
			return Harvestable.GONE if _by_water(cell) else kind
	return Harvestable.GONE


## Whether any of a cell's eight neighbours is water - river, sea, lake or a
## brook - which is where no prop stands.
static func _by_water(cell: Vector2i) -> bool:
	for step: Vector2i in RING:
		var zone := zone_at(cell + step)
		if deep(zone) or zone == ARROYO:
			return true
	return false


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


## Which birds have a flock on a cell, or `Bird.NONE`: a roll against
## `Bird.KINDS`' `share` on open ground where no animal lives, or against its
## `trees` on a cell a tree grows on, where one sits up in it (`Bird` knows
## which from the tree being there). In the forest only up trees.
static func bird_at(cell: Vector2i) -> int:
	var dice := roll(cell, 70001) * 100 + roll(cell, 81013)
	var tree := prop_at(cell) == Harvestable.TREE
	var zone := zone_at(cell)
	for kind: int in Bird.KINDS:
		var row: Dictionary = Bird.KINDS[kind]
		if dice >= (row["trees"] if tree else row["share"]):
			continue
		if not zone in row["zones"] and not (tree and zone == BOSQUE):
			continue
		if not tree and (not walkable(cell) or prop_at(cell) != Harvestable.GONE \
				or _water_ring(cell) != 0 or on_road(cell) or in_clearing(cell) \
				or critter_at(cell) != Critter.NONE):
			return Bird.NONE
		return kind
	return Bird.NONE


## The tree beside a cell, for a squirrel to run up - or the cell itself, which
## means there is none.
static func refuge(cell: Vector2i) -> Vector2i:
	for step: Vector2i in RING:
		if prop_at(cell + step) == Harvestable.TREE:
			return cell + step
	return cell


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
	var off := (cell - MARKET).abs()
	return maxi(off.x, off.y) <= MARKET_CLEAR


## How many steps up the land stands, from 0 (the clearing's level) to
## `TIERS`: value noise every `HILLS` cells cut into steps `STEP` apart from
## `STEP_FROM`, held down near the village (`LOWLAND` cells past the clearing)
## and the market (past `MARKET_CLEAR`), so the hills start out in the country
## and the squares are flat. Only drawn:
## a step is a cliff's face (`ground.gd`'s `_cliffs`), and every land cell is
## exactly as walkable as before, since every path, errand and villager's walk
## was laid out over this map. Where a brook steps down it falls (`falls_at`),
## and that water is a wall. Two steps, broad hills: three on a 13-cell noise
## put a cliff across every other walk.
const TIERS := 2
const HILLS := 20.0
const STEP_FROM := 0.5
const STEP := 0.16
const LOWLAND := 22.0
## And a finer octave, so a step wanders like a hillside instead of running
## as straight as a wall.
const CRUMPLE := 2.5
const CRUMPLE_BY := 0.10
static var _heights := {}


static func height(cell: Vector2i) -> int:
	if _heights.has(cell):
		return _heights[cell]
	var steps := tier_at(Vector2(cell))
	_heights[cell] = steps
	return steps


## A brook's level on a row: the highest step under the cells of its run
## across that row (`cell` is any of them), and the run itself, west to east. A
## brook runs across the steps at a slant, so its own cells straddle one; the
## water on a row is one level, and it falls where that level drops.
static func brook_row(cell: Vector2i) -> Array:
	while zone_at(cell + Vector2i.LEFT) == ARROYO:
		cell += Vector2i.LEFT
	var run: Array[Vector2i] = []
	var level := 0
	while zone_at(cell) == ARROYO and run.size() < 5:
		run.append(cell)
		level = maxi(level, height(cell))
		cell += Vector2i.RIGHT
	return [run, level]


## Whether a cell is brook falling from the row above: its row's run is a step
## below the run it touches above. The whole run of a fall is a wall (`walkable`):
## you cannot wade up or down a waterfall, you go round it on the bank.
static func falls_at(cell: Vector2i) -> bool:
	if _falling.has(cell):
		return _falling[cell]
	var falls := false
	if zone_at(cell) == ARROYO:
		var row := brook_row(cell)
		for under: Vector2i in row[0]:
			if zone_at(under + Vector2i.UP) == ARROYO:
				falls = brook_row(under + Vector2i.UP)[1] > row[1]
				break
		for at: Vector2i in row[0]:
			_falling[at] = falls
	_falling[cell] = falls
	return falls
static var _falling := {}


## The step the land is on at any point, in cells (a cell's centre is the cell
## itself): what draws a step as a line that curves across cells instead of
## round them, since a cell's height alone made every slope a staircase.
static func tier_at(at: Vector2) -> int:
	var rise := _smooth_at(at / HILLS, 40127) \
		+ (_smooth_at(at / CRUMPLE, 52361) - 0.5) * CRUMPLE_BY
	var away := minf((at - Vector2(START)).length() - CLEARING,
		(at - Vector2(MARKET)).length() - MARKET_CLEAR)
	rise -= (1.0 - clampf(away / LOWLAND, 0.0, 1.0)) * 0.5
	return clampi(floori((rise - STEP_FROM) / STEP) + 1, 0, TIERS)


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
		return [ROCK_ROAD if zone_at(cell) in ROCKY else ROAD,
			Rect2(Vector2(BARE % BLOB_ROW, BARE / BLOB_ROW) * BLOB_TILE
			+ Vector2(quarter) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	return ground_as(cell, ground_zone(cell))


static var _grounds := {}


## What a foot leaves on a cell, for `Tracks`: read off what the cell is drawn
## as, so a print is the ground's own - a dent in a path, a hollow in sand or
## snow, a flattened patch of grass, next to nothing on rock.
static func print_of(cell: Vector2i) -> StringName:
	if on_road(cell):
		return &"earth"
	var zone := ground_zone(cell)
	if _water_ring(cell) != 0 or ZONES[zone]["step"] == &"paso_arena":
		return &"sand"
	var rich := _rich(Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0)), zone)
	if zone == CUMBRES:
		return &"snow" if rich else &"stone"
	if ZONES[zone]["step"] == &"paso_piedra":
		return &"stone"
	return &"grass" if rich else &"earth"


## Which land's ground a cell is drawn with: near a frontier, often the one
## across it. The point looked at is shoved by up to `BLEND` cells of noise at
## the scale of a patch or two, so the two grounds meet as islands and inlets of
## each other over a band several cells wide - each still with the ragged edge
## every frontier gets (`look_of`) - rather than along one line. Memoised like
## the zones.
static func ground_zone(cell: Vector2i) -> int:
	var known: int = _grounds.get(cell, -1)
	if known >= 0:
		return known
	var zone := zone_at(cell)
	if zone in BLENDS:
		var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
		var shove := Vector2(_smooth(patch, BLEND_SIZE, 5003) - 0.5,
			_smooth(patch, BLEND_SIZE, 6007) - 0.5) * BLEND * 2.0
		var other := zone_at(cell + Vector2i(shove.round()))
		if other in BLENDS:
			zone = other
	_grounds[cell] = zone
	return zone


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
	var slot := _tile_for(patch, quarter, zone)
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
## And through rock, a path of stones: the quarry's ground is grey and cracked,
## and a strip of the plain's pale earth across it was a path from somewhere
## else. Only the one face (`pixellab.py face`, a PixelLab Wang set's all-stone
## tile on every tile of the layout).
const ROCK_ROAD := preload("res://assets/tileset_road_rock.png")
const ROCKY := [CANTERA]


static func look_of(cell: Vector2i) -> int:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] and _water_ring(cell) != 0:
		return BANKED
	if on_road(cell):
		return ROADED
	return ground_zone(cell)


## How many of a patch's sixteen lookouts (`LOOKOUTS`) are in another land,
## memoised per patch and zone: 0 deep inside a zone, rising towards a half on
## the frontier.
static var _nearness := {}
const LOOKOUTS := [4, 8]


## A zone's `lush` where the patch is, which is its own `lush` deep inside it
## and moves towards its `edge` as another land gets near. This is the other
## half of a progressive frontier, and the half that does most of it: each
## ground's two faces are already a step towards the next land - the plain's
## bare face is earth, the moor's rich one is tufted dirt - so the plain going
## bald and the moor growing tufts as they meet is grass, then earth, then
## tufts, then cracked clay, with no one step between any two. A zone without an
## `edge` keeps its `lush` right up to its frontier.
static func _lush(patch: Vector2i, zone: int) -> int:
	var row: Dictionary = ZONES[zone]
	if not row.has("edge"):
		return row["lush"]
	var key := Vector3i(patch.x, patch.y, zone)
	var near: float = _nearness.get(key, -1.0)
	if near < 0.0:
		var centre := patch * 2 + Vector2i.ONE
		var other := 0
		for reach: int in LOOKOUTS:
			for step: Vector2i in RING:
				var there := zone_at(centre + step * reach)
				if there != zone and there in BLENDS:
					other += 1
		near = other / float(LOOKOUTS.size() * RING.size())
		_nearness[key] = near
	return roundi(lerpf(row["lush"], row["edge"], minf(1.0, near * 2.0)))


## Which tile of the tileset a patch wears, for the quarter of it being drawn.
##
## How rich a patch has to be is the zone of the cell asking, not of the patch, so
## two cells of one patch on either side of a frontier may disagree about it. They
## are on either side of a frontier: the ground changes there anyway.
static func _tile_for(patch: Vector2i, quarter: Vector2i, zone: int) -> int:
	if not _rich(patch, zone):
		return BARE
	var mask := 0
	for i in RING.size():
		if _rich(patch + RING[i], zone):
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


## Whether a patch wears the rich face, as `zone` would draw it. Each patch
## against its own `_lush`, the neighbours too, so two patches either side of a
## step in `_lush` agree about each other and the edge between them is drawn.
static func _rich(patch: Vector2i, zone: int) -> bool:
	return _bareness(patch) < _lush(patch, zone) / 100.0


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
	# The village and the market are all grass: a square people live round is
	# kept, not worn through to earth. Eased in over `KEPT` cells past the clearing rather than
	# cut at it, so the bare ground outside thins away instead of stopping in a
	# straight line.
	var middle := patch * 2 + Vector2i.ONE
	var away := minf(Vector2(middle - START).length() - CLEARING,
		Vector2(middle - MARKET).length() - MARKET_CLEAR)
	sum *= clampf(away / KEPT, 0.0, 1.0)
	_bare[patch] = sum
	return sum


## Value noise: a roll at every `size` patches, eased between in both directions.
static func _smooth(patch: Vector2i, size: float, salt: int) -> float:
	return _smooth_at(Vector2(patch) / size, salt)


## The same at any point, in rolls.
static func _smooth_at(at: Vector2, salt: int) -> float:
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
	return _water_mask(cell, RING)


## Which sides of a deep-forest cell have water against them, for the canopy
## fringe.
static func _water_around(cell: Vector2i) -> int:
	return _water_mask(cell, AROUND)


## A bit per step, in the steps' order, for each that lands in deep water.
static func _water_mask(cell: Vector2i, steps: Array) -> int:
	var mask := 0
	for i in steps.size():
		if deep(zone_at(cell + steps[i])):
			mask |= 1 << i
	return mask


## Whether a zone is water with two sides to it - river, sea or lake - and so
## something with a sandy bank; the marsh's ponds are not.
static func deep(zone: int) -> bool:
	return zone == RIO or zone == MAR or zone == LAGO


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
