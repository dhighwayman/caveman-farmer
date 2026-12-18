# 28. El mapa

El mundo mide 280×280 casillas y la pantalla enseña unas treinta de ancho. En esta
lección la tecla `map` (M) abre un mapa: de cerca, con cada árbol y cada piedra,
desplazable con las teclas de andar; con `Z` y `X` o la rueda del ratón se acerca y
se aleja, desde el mundo entero hasta casi casilla a casilla.
Encima van tus edificios, tus hogueras, tus puentes, la gente del pueblo, la misión
que sigues y tú mismo, y lo que aún no has visto queda bajo una niebla. Y en una
esquina de la pantalla, siempre a la vista, un trozo pequeño del mismo mapa
alrededor de ti.

## Un mapa dibujado desde el mundo

Pintar el mapa con un color plano por zona sería siempre correcto, pero saldrían
bloques de color con bordes en escalera; pintarlo aparte, a mano, sería otro juego
distinto del que pisas. Así que el mapa es el propio mundo, dibujado en pequeño. El
script `tools/draw_map.gd` le pide a
`World.ground_of` la baldosa de cada una de las 78.400 casillas, la reduce a unos
pocos píxeles, pone encima los árboles del bosque y las rocas de la cantera con sus
propios dibujos encogidos y escribe `assets/ui/map.png` (420×420, el mundo entero)
y `assets/ui/map_detail.png` (cuatro píxeles por casilla, con cada prop). También
se inventa un relieve que el mundo no tiene: una altura por casilla a partir del
ruido del propio mundo y de lo alta que es cada clase de tierra (`RISE`), iluminada
desde el noroeste (`LIGHT`), y el agua más oscura cuanto más lejos de la orilla.

No forma parte del código del curso: es una herramienta que se ejecuta aparte, y
los dos PNG ya están en `assets/` desde la lección 0. Es un script y no algo que
haga el mapa al abrirse porque es el único bucle sobre el mundo entero, y tarda unos
segundos. Si algún día cambias la geografía, vuelve a dibujarlo:

```
godot --headless --script res://tools/draw_map.gd
```

## Chart: el mapa y lo que va encima

`Chart` es un `Control` que dibuja el mapa en `_draw`. Nada de lo que va encima
está en el dibujo: tú, la casa, las hogueras y los puentes se colocan desde sus
coordenadas en el mundo, así que siempre están en su sitio se dibuje como se dibuje
el mapa.

El mapa se ve por una ventana (`WINDOW`, 560×420) y a uno de cinco niveles de zoom,
`LEVELS`: cuántos píxeles de mapa mide una casilla, 1,5, 3, 4, 8 y 12. Se abre en
el nivel `OPENS` (4 píxeles por casilla). `_view` es la casilla que queda en el
centro de la ventana: empieza en ti, se desplaza con `move_left`, `move_right`,
`move_up` y `move_down` (en `_process`, a `PAN` píxeles de ventana por segundo sea
cual sea el zoom) y `zoom(by)` sube o baja un nivel sin moverla.

Lo importante es que **ningún nivel reescala un píxel a medias**. Cada uno es un
múltiplo entero de uno de los dos dibujos: `_source` elige `map.png` por debajo de
`DETAIL` y `map_detail.png` desde ahí, y `_native` dice cuántos píxeles mide una
casilla en ese dibujo (`ZOOM / STEP`, 1,5, en el entero; `DETAIL`, 4, en el de
cerca). Así 1,5 es `map.png` tal cual y 3 es al doble; 4 es `map_detail.png` tal
cual, y 8 y 12 al doble y al triple. `_span` es cuánto de la ventana ocupa el
mapa (toda, salvo que el mundo entero quepa con sitio de sobra, como a 1,5), y
`_corner` qué píxel ampliado queda en la esquina: el centro de la vista, sin
salirse del mundo y redondeado a un píxel entero del dibujo. `_place` convierte
una casilla en un punto de la ventana a partir de esos dos.

Los edificios no son marcas: cada uno sale con su propio dibujo, en la fase en que
está, encogido a la escala del mapa. `draw_building` recibe una «foto» del edificio
(un diccionario con la hoja, la región del dibujo y el rectángulo que ocupa en el
mundo, que `House` sabrá dar enseguida), la coloca con `to_map` (dónde cae un punto
del mundo en un mapa de `scale` píxeles por casilla), la recorta a la ventana y la
encoge con interpolación Lanczos, guardando cada miniatura en `_thumbs` para no
hacerlo en cada fotograma: un dibujo de 200 píxeles reducido a veinte cogiendo
píxeles sueltos es ruido, y suavizado sigue siendo el edificio. Las hogueras usan la
misma función con su fotograma ardiendo (`fire_shot`) y un ancho mínimo,
`FIRE_LEAST`, porque a escala real serían una mota naranja. Las tres son `static`:
el mapa de la esquina las va a usar también.

Los puentes sí son marcas: cuadrados con un contorno oscuro (`MARK`, `EDGE`). Un
cuadradito marrón sin contorno desaparecería sobre la hierba con textura, que es del
mismo marrón. El contorno hace que una marca sea una marca y no una mota del
terreno.

Arriba, una línea (`HEADER`) nombra la misión que estás siguiendo y el paso en que
vas, o dice «Sin misiones». Si la misión tiene un sitio (`at`), `draw_goal` lo
marca con un anillo dorado que respira (`GOAL`, el dorado con que el inventario y
el HUD nombran las misiones) o, si queda fuera de la ventana, con una flecha en el
borde que señala hacia allí.

Tú no eres una cruz: eres el cavernícola, sacado de la fila de frente de
`player_walk.png`, sin arte nuevo. El tamaño de cada fotograma se mide de la hoja
(`_you_cell`) en vez de escribirse a mano, para que siga valiendo si la hoja se
redibuja con otro tamaño. Se dibuja a tres cuartos (`YOU`): entero era más alto que
las casas, y así sigue siendo un poco más grande que los aldeanos. Debajo de los pies lleva
una sombra, que es lo único que está exactamente en tu casilla, y sube y baja un
píxel (`BOB`): con tanto detalle detrás, lo único que se encuentra solo es lo que se
mueve.

Los demás también salen, más pequeños. `_mark_person` dibuja a cada aldeano con la
fila de frente de su propia hoja, quieto, a la mitad de tamaño (`PERSON`) y sin
subir y bajar, sobre una sombra también a la mitad: así se ve quién anda por ahí
sin que nadie se confunda contigo. Cada hoja se carga una vez, la primera vez que
abres el mapa con esa persona en él (`_sheets`, con `Folk.sheet_of`), y el tamaño de
un fotograma vuelve a medirse de la hoja: `Villager.FRAMES` columnas por
`Player.HEADINGS` filas.

La niebla es lo que no has visto. El mundo se divide en bloques de `FOG` casillas,
y `main.gd` guarda un byte por bloque. `_mist` hace con ellos una imagen de un píxel
por bloque y la escala al tamaño del mapa con interpolación bilineal, así que lo que
conoces se funde con lo que no en vez de acabar en cuadros.

Crea `scripts/chart.gd`:

<!-- código: scripts/chart.gd -->
**`scripts/chart.gd`**

```gdscript
class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's own colour, which was always correct and rather ugly - flat blocks
## of colour with stepped edges. Then it was a painting, which was pretty and was
## a picture of some other game: you walked about in PixelLab's tiles and opened
## a map in watercolour.
##
## Now it is the world again, drawn rather than sampled: `tools/draw_map.gd`
## asks `World.ground_of` for every cell, shrinks each tile to a few pixels and
## puts the woods' trees and the quarry's boulders on top as their own sprites,
## shrunk the same way, and writes `assets/ui/map.png`. So the map has the
## ground's own colours, and the day the geography changes, running it again
## brings the map along.
##
## Nothing on top of the map is in the picture. You, the house, the fires and the
## bridges are placed from world coordinates, so they stay exactly right however
## the map is drawn - which is also why the picture fills its square edge to
## edge, with no margin of its own: the frame round it is drawn by `_draw`.

## The picture, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` decide where a cell lands on the map: two and three means a
## cell is 1.5 pixels of map, so the whole 280 cell world is the 420 pixel square
## `draw_map.gd` writes. It is drawn at exactly its own size and never scaled.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## And the close-up: `draw_map.gd`'s `DETAIL` pixels a cell, every tree and stone
## on it. The map is seen through a `WINDOW` that starts on you and pans (`PAN`
## window pixels a second) with the walking keys, at one of `LEVELS` - map
## pixels a cell, from the whole world to close up, opening on `OPENS`. Each
## level is a whole multiple of one of the two pictures, the whole map below
## `DETAIL` and the close-up from it, so zooming never resamples a pixel.
const DETAIL_MAP := preload("res://assets/ui/map_detail.png")
const DETAIL := 4
const WINDOW := Vector2(560.0, 420.0)
const PAN := 260.0
const LEVELS := [1.5, 3.0, 4.0, 8.0, 12.0]
const OPENS := 2

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## stopped being flat colour. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into textured grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## You, drawn from the walk sheet rather than as a shape.
##
## It was a cross, and a cross is the honest answer while the map is flat blocks
## of colour: it is the one shape nothing in the world draws. On the ground it is
## a pen mark on a landscape, and it says where you are without saying that the
## thing there is *you*. The caveman himself says both, and there is no new art in
## it: the front row of the sheet he is already drawn with, standing still.
##
## The frame is taken from `Player` rather than written down again, because the
## pass pose was *measured* out of the sheet and a copy of that number here is a
## copy that goes stale the day the sheet is redrawn.
##
## Drawn at three quarters of its size: whole, he stood a head taller than the
## houses round him and twice the height of the villagers beside him, and the
## map is about where he is, not how big. Still a step bigger than everybody
## else (`PERSON`), so the one you look for is the one you find first.
const YOU_SHEET := preload("res://assets/player_walk.png")
const YOU := 0.75

## Measured off the sheet rather than written down: eight frames of walk across,
## one row per heading down. It was written down once, as 26x36, and the map cut
## a sliver of the next frame into him the day the sheet was redrawn wider.
var _you_cell := YOU_SHEET.get_size() / Vector2(Player.WALK_FRAMES, Player.HEADINGS * Player.WALKS)

## The shadow he stands on, and it is not decoration. The sprite is drawn *above*
## the point, because that is where a standing figure goes, so the only thing on
## the map that is actually at your cell is this: a dark smudge under his feet.
const SOLE := Vector2(9.0, 3.0)
## How big somebody else is on the map, next to you. The one thing on the map
## drawn at half its picture, on purpose: a village of full-size people
## would hide the village.
const PERSON := 0.5
const SHADOW := Color(0.07, 0.06, 0.05, 0.55)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
## A fire on the map is the fire's own picture, burning, never narrower than
## this: at the map's true scale it would be a few pixels of orange.
const FIRE_LEAST := 12.0
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0
## The line over the map that names the mission you are following.
const HEADER := 18.0

## The mission's mark: a ring that breathes round where it is, in the gold the
## inventory and the HUD name missions in, or an arrow at the window's edge
## pointing the way when it is off it. The arrow has a shaft and a barbed head:
## a bare triangle is the same shape as half the map's relief and read as a
## mark, not a way.
const GOAL := Color(0.98, 0.82, 0.36)
const GOAL_RING := 7.0
const GOAL_BREATH := 3.0
const GOAL_ARROW := 7.0

## How fast he breathes on the map, in radians a second. The marker used to blink
## for the same reason the player breathes: with this much detail drawn behind
## it, the only thing that finds itself is the thing that moves. A figure that
## comes and goes reads as a fault, and one that bobs a pixel reads as a man
## standing there, so it is the same trick `Player.breath` plays and the same one
## pixel.
const BOB := 2.1

## What you have not seen. The map is drawn whole, from the world, but you only
## know the parts you have been near: the world is cut into blocks of `FOG`
## cells and `main.gd` keeps one byte per block, set once you have had it on
## screen (`SIGHT` cells either way of you). The rest is under `MIST`, and its
## edge is soft - the blocks are smoothed up to the map's size - so what you
## know fades into what you do not rather than ending in squares.
const FOG := 4
const SIGHT := Vector2i(16, 10)
const MIST := Color(0.09, 0.08, 0.06, 0.93)

var _fog: ImageTexture = null
var _fog_detail: ImageTexture = null
var _level := OPENS
## The cell in the middle of the window.
var _view := Vector2.ZERO
var _you := Vector2i.ZERO
var _buildings := []
var _mission := {}
var _fires := []
var _decks := []
## Who -> the cell they are on (`Village.whereabouts`), and their sheets, loaded
## once, when the map is opened, rather than while it draws.
var _people := {}
var _sheets := {}
## What has been seen, a byte per `FOG` block (empty: everything): nobody is
## shown under the mist, or the map would give away where people live.
var _seen := PackedByteArray()
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, buildings: Array, fires: Array, decks: Array,
		people: Dictionary, seen := PackedByteArray(), mission := {}) -> void:
	_fog = _mist(seen, MAP.get_size()) if not seen.is_empty() else null
	_fog_detail = _mist(seen, DETAIL_MAP.get_size()) if not seen.is_empty() else null
	_you = you
	_level = OPENS
	_view = Vector2(you) + Vector2(0.5, 0.5)
	_buildings = buildings
	_mission = mission
	_fires = fires
	_decks = decks
	_people = people
	_seen = seen
	for who: int in people:
		if not _sheets.has(who):
			_sheets[who] = Folk.sheet_of(who)
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	# The same speed across the window whatever the zoom, so a key held pans a
	# screenful in the same time close up as far out.
	_view = (_view + Input.get_vector("move_left", "move_right", "move_up",
		"move_down") * PAN / _scale() * delta).clamp(Vector2.ZERO, Vector2(World.SIZE))
	queue_redraw()


## Closer (`by` 1) or further out (-1), keeping the middle of the window where it
## is.
func zoom(by: int) -> void:
	_level = clampi(_level + by, 0, LEVELS.size() - 1)
	queue_redraw()


## How many map pixels a cell is at this zoom.
func _scale() -> float:
	return LEVELS[_level]


## The picture this zoom is drawn from, and how many of its pixels a cell is.
func _source() -> Texture2D:
	return MAP if _scale() < DETAIL else DETAIL_MAP


func _native() -> float:
	return float(ZOOM) / STEP if _scale() < DETAIL else float(DETAIL)


## How much of the window the map fills: all of it, unless the whole world is
## smaller than that.
func _span() -> Vector2:
	return (Vector2(World.SIZE) * _scale()).min(WINDOW)


## Which zoomed pixel is at the window's corner: the view's middle, kept inside
## the world, and on a whole pixel of the picture so it is never resampled.
func _corner() -> Vector2:
	var most := Vector2(World.SIZE) * _scale() - _span()
	var corner := (_view * _scale() - _span() * 0.5).clamp(Vector2.ZERO, most)
	var times := _scale() / _native()
	return (corner / times).round() * times


## Where a cell's middle is, from the window's corner.
func _place(cell: Vector2i) -> Vector2:
	return Vector2(cell) * _scale() + Vector2.ONE * _scale() * 0.5 - _corner()


func _draw() -> void:
	var span := _span()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD + HEADER), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER + HEADER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD + HEADER)
	var times := _scale() / _native()
	var region := Rect2(_corner() / times, span / times)
	var detail := _source() == DETAIL_MAP
	draw_texture_rect_region(_source(), Rect2(at, span), region)
	var fog := _fog_detail if detail else _fog
	if fog:
		draw_texture_rect_region(fog, Rect2(at, span), region)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		draw_building(self, fire_shot(fire), at - _corner(), _scale(), Rect2(at, span),
			FIRE_LEAST)
	var window := Rect2(at, span)
	var origin := at - _corner()
	for shot: Dictionary in _buildings:
		draw_building(self, shot, origin, _scale(), window)
	for who: int in _people:
		_mark_person(at, who, _people[who])
	_mark_you(at)
	if _mission.has("at"):
		draw_goal(self, origin + to_map(_mission["at"], _scale()), window, _time)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var head := panel.position + Vector2(PAD, PAD + font.get_ascent(font_size))
	if _mission.is_empty():
		draw_string(font, head, "Sin misiones", HORIZONTAL_ALIGNMENT_LEFT, span.x,
			font_size, FADED)
	else:
		draw_string(font, head, "Misión: %s" % _mission["title"],
			HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, GOAL)
		draw_string(font, head, _mission["step"], HORIZONTAL_ALIGNMENT_RIGHT, span.x,
			font_size, FADED)
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "Flechas: mover  Z / X: acercar / alejar  M: cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


## How many blocks the world is, a side.
static func blocks() -> Vector2i:
	return (World.SIZE + Vector2i(FOG - 1, FOG - 1)) / FOG


## The mist as a picture the map's size: a pixel per block, clear where seen,
## smoothed up.
static func _mist(seen: PackedByteArray, to: Vector2i) -> ImageTexture:
	var side := blocks()
	var image := Image.create(side.x, side.y, false, Image.FORMAT_RGBA8)
	for y in side.y:
		for x in side.x:
			image.set_pixel(x, y, Color(MIST, 0.0) if seen[y * side.x + x] else MIST)
	image.resize(to.x, to.y, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(image)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var middle := _place(cell)
	if not Rect2(Vector2.ZERO, _span()).has_point(middle):
		return
	var box := Rect2((at + middle - Vector2(MARK, MARK) * 0.5).round(), Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, standing on the map where you are standing in the world.
##
## The shadow goes down at the true point and the figure above it, which is what
## lets the body be clamped into the panel without lying: walk to the top edge of
## the world and he leans down into the map rather than climbing out over the
## frame, while the smudge under him stays on the cell he is really on.
func _mark_you(at: Vector2) -> void:
	var middle := (at + _place(_you)).round()
	if not Rect2(at, _span()).has_point(middle):
		return
	draw_rect(Rect2(middle - SOLE * YOU * 0.5, SOLE * YOU), SHADOW)

	var frame: int = Player.STANDING
	var cut := Rect2(Vector2(frame, Player.SOUTH) * _you_cell, _you_cell)
	var size := (_you_cell * YOU).round()
	# Whole pixels, always: half a pixel of offset resamples the sprite.
	var box := Vector2(middle.x - size.x * 0.5,
		middle.y - size.y + floor(sin(_time * BOB) + 1.0) - 1.0).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(YOU_SHEET, Rect2(box, size), cut)


## Somebody else, small: their own sheet's front row, standing, at half size
## with no bob, so the people of the place are on the map without anyone being
## mistaken for you.
func _mark_person(at: Vector2, who: int, cell: Vector2i) -> void:
	var block := cell / FOG
	if not _seen.is_empty() and not _seen[block.y * blocks().x + block.x]:
		return
	var middle := (at + _place(cell)).round()
	if not Rect2(at, _span()).has_point(middle):
		return
	var sheet: Texture2D = _sheets[who]
	var frame := sheet.get_size() / Vector2(Villager.FRAMES, Player.HEADINGS)
	var small := (frame * PERSON).round()
	draw_rect(Rect2(middle - SOLE * 0.25, SOLE * 0.5), SHADOW)
	var box := Vector2(middle.x - small.x * 0.5, middle.y - small.y).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(sheet, Rect2(box, small),
		Rect2(Vector2(Villager.STANDING, Player.SOUTH) * frame, frame))


## Where a point in the world lands on a map `scale` pixels a cell, from the
## world's own corner: a cell is centred on its world position, so half a cell
## in.
static func to_map(world: Vector2, scale: float) -> Vector2:
	return world / Grid.TILE_SIZE.x * scale + Vector2.ONE * scale * 0.5


## Small pictures of buildings, made once per picture and size: shrunk smoothly
## rather than sampled, because a 200-pixel drawing taken down to twenty by
## picking pixels is noise, and smoothed it is still the building.
static var _thumbs := {}


## A building drawn as it stands - its own picture, the stage it is at - at the
## map's scale, `origin` being where the world's corner is on `canvas`, and cut
## to `window`.
##
## `least` is the narrowest it may be, grown from its foot if it would be
## smaller: a fire at true size is a speck on the whole-world map.
static func draw_building(canvas: CanvasItem, shot: Dictionary, origin: Vector2,
		scale: float, window: Rect2, least := 0.0) -> void:
	var rect: Rect2 = shot["rect"]
	var shrink := scale / Grid.TILE_SIZE.x
	var to := Rect2((origin + to_map(rect.position, scale)).round(),
		(rect.size * shrink).round().max(Vector2.ONE))
	if to.size.x < least:
		var foot := Vector2(to.get_center().x, to.end.y)
		to.size = (to.size * least / to.size.x).round()
		to.position = (foot - Vector2(to.size.x * 0.5, to.size.y)).round()
	var shown := to.intersection(window)
	if not shown.has_area():
		return
	var region: Rect2 = shot["region"]
	var key := "%s:%s:%s" % [shot["sheet"].get_rid(), region.position, to.size]
	if not _thumbs.has(key):
		var image: Image = (shot["sheet"] as Texture2D).get_image().get_region(Rect2i(region))
		image.resize(int(to.size.x), int(to.size.y), Image.INTERPOLATE_LANCZOS)
		_thumbs[key] = ImageTexture.create_from_image(image)
	canvas.draw_texture_rect_region(_thumbs[key], shown,
		Rect2(shown.position - to.position, shown.size))


## Where the mission is: a breathing ring round `at` if it is inside `window`,
## otherwise an arrow on the window's edge pointing at it.
static func draw_goal(canvas: CanvasItem, at: Vector2, window: Rect2, time: float) -> void:
	var breath := GOAL_BREATH * (0.5 + 0.5 * sin(time * 4.0))
	if window.grow(-2.0).has_point(at):
		canvas.draw_arc(at.round(), GOAL_RING + breath, 0.0, TAU, 24, OUTLINE, 3.0)
		canvas.draw_arc(at.round(), GOAL_RING + breath, 0.0, TAU, 24, GOAL, 1.5)
		return
	var middle := window.get_center()
	var toward := (at - middle).normalized()
	var half := window.size * 0.5 - Vector2.ONE * (GOAL_ARROW + 3.0)
	var reach := minf(half.x / maxf(absf(toward.x), 0.001), half.y / maxf(absf(toward.y), 0.001))
	var tip := middle + toward * (reach + breath * 0.5)
	var across := toward.orthogonal() * GOAL_ARROW
	var at_back := func(back: float, wide: float) -> Vector2:
		return tip - toward * GOAL_ARROW * back + across * wide
	var arrow := PackedVector2Array([tip, at_back.call(1.4, 1.0), at_back.call(1.0, 0.35),
		at_back.call(2.6, 0.35), at_back.call(2.6, -0.35), at_back.call(1.0, -0.35),
		at_back.call(1.4, -1.0)])
	# The outline is the arrow grown a pixel, not a thick line round it: a line
	# spikes out at the barbs' sharp corners.
	for rim in Geometry2D.offset_polygon(arrow, 1.0, Geometry2D.JOIN_ROUND):
		canvas.draw_colored_polygon(rim, OUTLINE)
	canvas.draw_colored_polygon(arrow, GOAL)


## A fire as a picture for `draw_building`: its burning frame, standing where
## `Campfire` stands it on its cell.
static func fire_shot(cell: Vector2i) -> Dictionary:
	var size := Campfire.SHEET.get_size() / Vector2(Campfire.FRAMES, Campfire.ROWS)
	return {"sheet": Campfire.SHEET,
		"region": Rect2(Vector2(0, Campfire.BURNING) * size, size),
		"rect": Rect2(Grid.cell_to_world(cell) + Vector2(-size.x * 0.5, -Campfire.BASE), size)}
```
<!-- /código -->

## La pantalla del mapa

El mapa es una capa por encima de todo, como el taller: un `CanvasLayer`
autocontenido con `open()` y `close()`. Pausa el árbol mientras está abierto,
porque leer un mapa no es algo que se haga mientras corre el día. Por eso tiene que
cerrarse *él mismo*: un nodo en pausa no recibe teclado, así que lleva
`PROCESS_MODE_ALWAYS`, y la apertura vive en `main.gd` y el cierre aquí. Consume
la tecla que lo cierra (`set_input_as_handled`) y, al cerrar, devuelve el foco a
quien lo tenía.

El zoom también lo oye aquí: `Z` o la rueda hacia arriba acercan, `X` o la rueda
hacia abajo alejan, y las dos cosas llaman a `zoom` del `Chart`. Son teclas
físicas leídas directamente, no acciones del Input Map, porque sólo significan
algo con el mapa abierto. La cabecera ya habla de las otras capas y del diálogo
de salir, que llegan en la lección 30.

No guarda nada entre aperturas: todo lo que sale en el mapa es de `main.gd`, que se
lo pasa a `open` cada vez.

Crea `scripts/map_screen.gd`:

<!-- código: scripts/map_screen.gd -->
**`scripts/map_screen.gd`**

```gdscript
extends CanvasLayer

## The map screen: `M` opens it, `M` or `Esc` closes it.
##
## The fourth overlay, and it follows the same four rules the other three learned
## the hard way. It is a self-contained `CanvasLayer` that knows how to show and
## hide itself, so whoever opens it only has to say which. It pauses the tree
## while it is up, because reading a map is not something to do while the day
## turns - and therefore it has to close *itself*, since a paused node hears no
## keyboard, which is why `process_mode` is `ALWAYS` here and the opening lives in
## `main.gd` while the closing lives here. It consumes the key, because Godot
## hands `_unhandled_input` out bottom-up and an unconsumed `Esc` would carry on
## to the quit dialog. And it hands the keyboard back on the way out.
##
## It holds no state of its own at all: `main.gd` passes what is on the map when
## it opens it, because everything on the map belongs to `main.gd`.

@onready var _chart: Chart = $Chart

var _was_focused: Control = null

## How much turning is one level of zoom, and the least time between two.
## `PAN_SHARE`, `PINCH_SHARE`: a pan gesture's pixels and a pinch's stretch
## in the same units as a wheel's notch.
const WHEEL_STEP := 1.0
const WHEEL_REST := 150
const PAN_SHARE := 0.25
const PINCH_SHARE := 8.0
var _wheel := 0.0
var _turned_at := -WHEEL_REST


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


## The wheel is heard here, before the GUI: `Dim` stops the mouse so a click
## cannot reach the game under the map, and so it would swallow the wheel too
## before `_unhandled_input` ever saw it.
##
## A notch is not one event everywhere. A smooth wheel on a Mac sends a run of
## small ones, each with its share in `factor`, and a Magic Mouse or a trackpad
## sends pan gestures instead, or pinches: so what turns is added up in `_wheel`
## and every `WHEEL_STEP` of it is one level, at most one every `WHEEL_REST`
## milliseconds, or one flick of the wheel ran straight to the last level and
## looked like nothing at all.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var turned := 0.0
	if event is InputEventMouseButton and event.pressed:
		var way: int = {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_DOWN: -1}.get(event.button_index, 0)
		turned = way * (event.factor if event.factor > 0.0 else 1.0)
	elif event is InputEventPanGesture:
		turned = -event.delta.y * PAN_SHARE
	elif event is InputEventMagnifyGesture:
		turned = (event.factor - 1.0) * PINCH_SHARE
	if turned == 0.0:
		return
	get_viewport().set_input_as_handled()
	if signf(turned) != signf(_wheel):
		_wheel = 0.0
	_wheel += turned
	var now := Time.get_ticks_msec()
	if absf(_wheel) >= WHEEL_STEP and now - _turned_at >= WHEEL_REST:
		_chart.zoom(int(signf(_wheel)))
		_wheel = 0.0
		_turned_at = now


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# `Z` goes closer, `X` further out (and the wheel, in `_input`).
	var by := 0
	if event is InputEventKey and event.pressed and not event.echo:
		by = {KEY_Z: 1, KEY_X: -1}.get(event.physical_keycode, 0)
	if by != 0:
		_chart.zoom(by)
		get_viewport().set_input_as_handled()
		return
	if not (event.is_action_pressed("map") or event.is_action_pressed("ui_cancel")):
		return
	close()
	get_viewport().set_input_as_handled()


func open(you: Vector2i, buildings: Array, fires: Array, decks: Array, people: Dictionary,
		seen := PackedByteArray(), mission := {}) -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	_chart.show_world(you, buildings, fires, decks, people, seen, mission)
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	# Stop him bobbing behind a screen nobody is looking at.
	_chart.rest()
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()
```
<!-- /código -->

Y la escena `scenes/map_screen.tscn`: un `CanvasLayer` llamado **`MapScreen`** con
**Layer** `8` y `map_screen.gd`. Dentro, un `ColorRect` **`Dim`** que ocupa toda la
pantalla (preset *Full Rect*) en negro al 60%, y un `Control` **`Chart`**, también
a pantalla completa, con `chart.gd` y **Mouse → Filter** en `Ignore`:

<!-- código: scenes/map_screen.tscn -->
**`scenes/map_screen.tscn`**

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/map_screen.gd" id="1_map"]
[ext_resource type="Script" path="res://scripts/chart.gd" id="2_chart"]

[node name="MapScreen" type="CanvasLayer"]
layer = 8
script = ExtResource("1_map")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Chart" type="Control" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
script = ExtResource("2_chart")
```
<!-- /código -->

Instancia `map_screen.tscn` en `scenes/main.tscn` como último hijo de `Main`:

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
[ext_resource type="PackedScene" path="res://scenes/map_screen.tscn" id="11_map"]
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

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Lo que has visto

En `main.gd`, `_seen_map` es la niebla: un byte por bloque. `_look_around` marca
como vistos los bloques que caen dentro de `Chart.SIGHT` casillas a tu alrededor,
que es más o menos lo que cabe en pantalla. Se llama desde `_process` sólo cuando
cambias de casilla, no en cada fotograma. Como siempre, cada función de un bloque
de cambios se sustituye entera.

<!-- código: scripts/main.gd _map _seen_map _process _look_around -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _bench: Bench = $Bench
@onready var _map: CanvasLayer = $MapScreen


var _fires := {}  # Vector2i -> Campfire
## The blocks of the map you have seen, one byte each (`Chart.FOG`); saved.
var _seen_map := PackedByteArray()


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
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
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
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _live() -> Rect2i:
	...


## Marks what is on screen round `cell` as seen, for the map's mist.
func _look_around(cell: Vector2i) -> void:
	var side := Chart.blocks()
	if _seen_map.size() != side.x * side.y:
		_seen_map.resize(side.x * side.y)
	var low := (cell - Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	var high := (cell + Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	var changed := false
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			if not _seen_map[y * side.x + x]:
				_seen_map[y * side.x + x] = 1
				changed = true
	if changed:
		_hud.map_seen(_seen_map)
```
<!-- /código -->

## Dónde está cada uno

El mapa no sabe dónde está nadie; se lo dice `Village.whereabouts()`, un diccionario
de quién → casilla. Quien está cargado cerca de ti sale donde está de verdad; quien
no, donde su rutina dice que está a esta hora del día (`_spot_of` con la fase del
reloj), que es justo donde aparecería si fueras a buscarlo. Un maestro que todavía
no ha llegado al pueblo (por debajo de `Folk.ASKING`) no sale: no puedes saber dónde
está alguien a quien no conoces.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
func next_after(who: int) -> void:
	...


## Where everybody about is, for the map: whoever is streamed in where they
## stand, everybody else where their routine has them now. A teacher who has
## not come yet is nowhere, as in `stream`.
func whereabouts() -> Dictionary:
	var out := {}
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if folk.has(who):
			out[who] = Grid.world_to_cell(folk[who].position)
		elif not (Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING):
			out[who] = _spot_of(who, phase)["at"]
	return out
```
<!-- /código -->

Para cortar un fotograma de la hoja de un aldeano, el mapa necesita saber cuántas
columnas tiene. Es el `hframes` de `villager.tscn`, ocho, y se escribe como
constante en `Villager` para que el mapa la lea de ahí:

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const STANDING := Player.STANDING
## How many frames a row of their sheet has: the template's eight, as the
## scene's `hframes` says. The map reads it to cut one out.
const FRAMES := 8
```
<!-- /código -->

## La foto de un edificio

`Chart.draw_building` pide de cada edificio una foto, y quien sabe qué dibujo
enseña un edificio y dónde es el propio edificio. `snapshot` en
`scripts/house.gd` devuelve la hoja de su fila, la región del dibujo en que va
(`picture()`) y el rectángulo que ocupa en el mundo, con el pie del dibujo en el
borde delantero de su solar, igual que lo coloca `_draw`:

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
func _set_roof(value: float) -> void:
	...


## What it looks like now, for a map to draw it small: the sheet, the picture
## it is up to, and where that picture stands in the world - the same numbers
## `_draw` uses, so the map shows the plot, the half-built frame or the finished
## building exactly as it stands.
func snapshot() -> Dictionary:
	var sheet: Texture2D = row()["sheet"]
	var size := sheet.get_size() / Vector2(row()["pictures"], 1)
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	return {"sheet": sheet, "region": Rect2(Vector2(picture(), 0) * size, size),
		"rect": Rect2(position + Vector2(-size.x * 0.5, front - row()["base"]), size)}
```
<!-- /código -->

## El mapa de la esquina

Abrir el mapa para saber hacia dónde queda la obra es demasiado. Así que abajo a la
izquierda del HUD hay un trozo del mismo mapa, siempre a la vista: `Minimap`, un
`Control` de 150×100 que dibuja `Chart.MAP` a `SCALE` 3 píxeles por casilla (el
doble exacto de los 1,5 del dibujo, así que tampoco aquí se reescala un píxel a
medias), centrado en ti y sin salirse del mundo. Encima van los edificios y las
hogueras con `Chart.draw_building`, la misión con `Chart.draw_goal` y tú como un
punto claro con contorno oscuro (`YOU`, `YOU_TONE`): a este tamaño, el cavernícola
sería una mancha.

No guarda nada de lo que enseña. Lo pregunta mientras dibuja, por cuatro
`Callable` que le da `main.gd` (dónde estás, los edificios, las hogueras, la
misión), igual que los aldeanos preguntan si pueden pisar una casilla. Lo único que
se le entrega es la niebla, con `seen`, y sólo cuando cambia: convertirla en
imagen es lo caro.

Crea `scripts/minimap.gd`:

<!-- código: scripts/minimap.gd -->
**`scripts/minimap.gd`**

```gdscript
class_name Minimap
extends Control

## The corner of the screen with the map round him in it: where you are among
## the buildings you are putting up, and which way the mission is.
##
## It is the map screen's picture (`Chart.MAP`), at a whole multiple of its
## own size so no pixel is resampled, centred on him and kept inside the world.
## What is on it it asks for as it draws, through Callables `main.gd` hands the
## HUD - where he is, the buildings as they stand, the mission being followed -
## the same way the villagers ask whether they can stand somewhere, so there is
## nothing here to keep in step. The fog is the one thing handed over, when it
## changes: building it is the dear part.

## Map pixels a cell: `Chart.MAP` is 1.5, so this is it doubled.
const SCALE := 3.0
## The window, in screen pixels.
const SIDE := Vector2(150.0, 100.0)

## You: a dot, light, ringed dark, so it reads on grass and on sand alike.
const YOU := 2.5
const YOU_TONE := Color(0.98, 0.95, 0.86)

var you := Callable()
var buildings := Callable()
var fires := Callable()
var mission := Callable()
var _fog: ImageTexture = null
var _time := 0.0


func _ready() -> void:
	custom_minimum_size = SIDE
	clip_contents = true


## The blocks seen so far, as the map screen's mist, smoothed up to the
## picture's size.
func seen(blocks: PackedByteArray) -> void:
	_fog = Chart._mist(blocks, Chart.MAP.get_size()) if not blocks.is_empty() else null


func _process(delta: float) -> void:
	_time += delta
	if visible and you.is_valid():
		queue_redraw()


func _draw() -> void:
	if not you.is_valid():
		return
	var native := float(Chart.ZOOM) / Chart.STEP
	var times := SCALE / native
	var here: Vector2 = Chart.to_map(you.call(), SCALE)
	var most := Vector2(World.SIZE) * SCALE - SIDE
	var corner := ((here - SIDE * 0.5).clamp(Vector2.ZERO, most) / times).round() * times
	var window := Rect2(Vector2.ZERO, SIDE)
	var region := Rect2(corner / times, SIDE / times)
	draw_texture_rect_region(Chart.MAP, window, region)
	if _fog:
		draw_texture_rect_region(_fog, window, region)
	var origin := -corner
	for shot: Dictionary in buildings.call():
		Chart.draw_building(self, shot, origin, SCALE, window)
	for cell: Vector2i in fires.call():
		Chart.draw_building(self, Chart.fire_shot(cell), origin, SCALE, window, Chart.FIRE_LEAST)
	var goal: Dictionary = mission.call()
	if goal.has("at"):
		Chart.draw_goal(self, origin + Chart.to_map(goal["at"], SCALE), window, _time)
	var dot := (origin + here).round()
	draw_circle(dot, YOU + 1.0, Chart.OUTLINE)
	draw_circle(dot, YOU, YOU_TONE)
```
<!-- /código -->

En `scenes/hud.tscn`, añade un `PanelContainer` llamado **`Mini`** con el preset
*Bottom Left* y un margen de 4 píxeles, y dentro un `Control` **`Map`** con
`minimap.gd` y **Mouse → Filter** en `Ignore`:

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=14 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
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

`scripts/hud.gd` lo coge con `@onready` y se limita a pasarle lo que `main.gd` le
da: `watch_map` con las cuatro preguntas, `map_seen` con la niebla y
`show_minimap` para esconderlo dentro de casa, donde no hay mundo alrededor que
enseñar.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _fade: ColorRect = $Fade
@onready var _minimap: Minimap = $Mini/Map


func _flash(label: Label, tone: Color) -> void:
	...


## What the corner map shows, asked for as it draws: see `Minimap`.
func watch_map(you: Callable, buildings: Callable, fires: Callable,
		mission: Callable) -> void:
	_minimap.you = you
	_minimap.buildings = buildings
	_minimap.fires = fires
	_minimap.mission = mission


## The blocks of the world seen so far, for the corner map's fog.
func map_seen(blocks: PackedByteArray) -> void:
	_minimap.seen(blocks)


## Off indoors, where there is no world round him to show.
func show_minimap(on: bool) -> void:
	$Mini.visible = on
```
<!-- /código -->

## Cuándo pensar en el mapa

Un pensamiento más en `scripts/thought.gd`: `mapa`, la primera vez que se aleja
lo bastante para perderse. Dice qué tecla abre el mapa con `{map}`, como las demás
teclas de sus pensamientos.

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
		"draws": [&"fist", &"arrow", &"wood"]},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"]},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"]},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")]},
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
		"draws": [&"wood", &"arrow", &"fire"]},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"]},
}
```
<!-- /código -->

## La tecla, y todo lo demás en main.gd

Con `map` pulsada (y fuera de casa), `main.gd` abre la pantalla con todo
lo que va encima: tu casilla, la foto de cada edificio (`_snapshots`, que pide
`snapshot` a cada uno de `_all`), las hogueras, los tablones de los puentes, dónde
está la gente (`_village.whereabouts()`), la niebla y la misión que sigues.

En `_ready` le da al HUD las preguntas del mapa de la esquina; `_look_around` le
pasa la niebla cada vez que se despeja algo; `_go_in` lo esconde y `_go_out` lo
vuelve a enseñar. Y `_notice` piensa `mapa` en cuanto te alejas más de `FAR`
casillas (treinta) de donde despertaste: pasado el claro y los primeros árboles,
donde ya no se ve la hoguera.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
const HIT_RUNNING := 30

## How far from where he woke, in cells, is far enough to want the map: past the
## clearing and the first trees, out of sight of the hearth.
const FAR := 30.0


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
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(), _snapshots(), _fires.keys(), _decks.keys(),
			_village.whereabouts(), _seen_map, _tracked_mission(_missions()))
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


## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in(building: House) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_hud.show_minimap(false)
	_inside_of = building
	_room = _rooms[building.kind]
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	_player.position = _room.arrival()
	_player.face(Vector2.UP)
	_frame_camera(_room.view())
	if building == _house:
		_thought.think(&"dentro")
	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
		_show_round(building, who)
	_crossing = false


## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
	_hud.show_minimap(true)
	_village.dismiss()
	_ground.visible = true
	_ground.process_mode = Node.PROCESS_MODE_INHERIT
	_player.position = _inside_of.position + House.OUTSIDE
	_room = null
	_inside_of = null
	_player.face(Vector2.DOWN)
	_limit_camera()
	_player.get_node("Camera2D").reset_smoothing()
	_crossing = false


func _look_around(cell: Vector2i) -> void:
	...


## Every building as it stands, for the maps to draw.
func _snapshots() -> Array:
	return _all.map(func(building: House) -> Dictionary: return building.snapshot())


## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the thoughts need no state of their own.
func _notice(cell: Vector2i) -> void:
	# The first tree and the first rock he could beat at with his fists: he says
	# what is in them, and the key that does it lights up.
	var prop: Harvestable = _streamer.props.get(_target(cell))
	if prop and prop.workable() and Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
			and _bag.helping(prop.kind) == Toolkit.NONE:
		if _thought.think(StringName("golpear_%s" % Harvestable.KINDS[prop.kind]["gives"])):
			return
	# The first time he is at the plot with something it wants.
	if _site_at_hand() == _house and _house.given.is_empty() and _carries_any(_house.needs()):
		if _thought.think(&"empezar"):
			return
	# The first time he is a long way from home, the map.
	if Vector2(cell - World.START).length() > FAR and _thought.think(&"mapa"):
		return
	# A floor's worth in the bag is the moment to say where it goes. The plot
	# pulses as well (`_process`), so the picture has somewhere to point.
	if _house.next_stage() == House.FLOOR and _house.given.is_empty() \
			and Bag.enough(_bag.carried, _house.needs()):
		_thought.think(&"cimientos")
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y pulsa **M**. Se abre el mapa de cerca, centrado en ti: el
cavernícola respira de pie sobre su sombra, y alrededor sólo se ve lo que tenías en
pantalla; el resto está bajo la niebla. Muévete con las flechas o WASD. Pulsa **X**
(o baja la rueda) dos veces para ver el mundo entero, y **Z** (o sube la rueda)
para volver a acercarte, hasta ver cada árbol grande; el centro de la ventana se
queda donde estaba y el dibujo nunca se ve borroso. Abajo pone en qué zona estás.
Cierra con **M** o **Esc**: mientras estaba abierto, el reloj no ha avanzado.

Camina un rato y vuelve a abrirlo: la zona que has recorrido se ha despejado, con
los bordes suaves. Tu casa sale con su dibujo, en la fase en que esté, y las
hogueras ardiendo; un puente, como un cuadrado marrón. Los aldeanos que conoces
salen pequeños, de frente, donde están o donde les toca estar a esta hora. Arriba
pone la misión que sigues, y su sitio respira en dorado.

Fíjate en la esquina de abajo a la izquierda: el mismo mapa, pequeño, se mueve
contigo, con la niebla y la flecha dorada hacia la misión. Entra en casa y
desaparece. Aléjate unas treinta casillas de la hoguera y pensará en el mapa.
