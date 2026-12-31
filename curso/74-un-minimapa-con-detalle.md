# 74. Un minimapa con detalle

El mapa de la esquina (lección 27) dibujaba `map.png`, el mapa lejano, a 1,5
píxeles por casilla, ampliado al doble. Se veía como un mosaico de bloques de
colores, sin un árbol ni una roca. El mapa grande ya tiene otra imagen,
`map_detail.png`, a 4 píxeles por casilla y con todo lo que hay dibujado. En
esta lección la esquina usa esa, **a su tamaño**: un píxel de la imagen es un
píxel de la pantalla, así que nada se reescala.

El cambio es pequeño, porque todo lo demás (edificios, hogueras, misión,
vecinos) ya se dibuja a `SCALE` píxeles por casilla, sea la que sea:

- `SCALE` pasa a ser `Chart.DETAIL`, los píxeles por casilla de `map_detail.png`.
- La niebla (`seen`) se suaviza al tamaño de `map_detail.png`, no al de `map.png`.
- `_draw` recorta su ventana de `Chart.DETAIL_MAP`.

La ventana sigue midiendo lo mismo en pantalla, así que abarca algo menos de
mundo (unas 37 casillas de ancho en vez de 50). A cambio, ves dónde están los
árboles y las rocas que te rodean.

<!-- código: scripts/minimap.gd -->
**`scripts/minimap.gd`**

```gdscript
class_name Minimap
extends Control

## The corner of the screen with the map round him in it: where you are among
## the buildings you are putting up, and which way the mission is.
##
## It is the map screen's close picture (`Chart.DETAIL_MAP`, every tree and rock
## drawn), at its own size so no pixel is resampled, centred on him and kept
## inside the world. It used to be the far one (`Chart.MAP`) doubled, which was
## a mosaic of blocks two pixels wide with nothing on it but colour.
## What is on it it asks for as it draws, through Callables `main.gd` hands the
## HUD - where he is, the buildings as they stand, the mission being followed -
## the same way the villagers ask whether they can stand somewhere, so there is
## nothing here to keep in step. The fog is the one thing handed over, when it
## changes: building it is the dear part.
##
## The villagers are on it too, as dots of their own colour, with the mark of
## one who has something for you over them, as on the map screen; nobody under
## the mist, which would give away where people live.

## Map pixels a cell: `Chart.DETAIL_MAP`'s own.
const SCALE := float(Chart.DETAIL)
## The window, in screen pixels.
const SIDE := Vector2(150.0, 100.0)

## You: a dot, light, ringed dark, so it reads on grass and on sand alike.
const YOU := 2.5
const YOU_TONE := Color(0.98, 0.95, 0.86)
## Them: smaller, ochre, ringed the same, so they are people and not you.
const FOLK := 1.5
const FOLK_TONE := Color(0.90, 0.58, 0.24)

var you := Callable()
var buildings := Callable()
var fires := Callable()
var mission := Callable()
## Who -> where in the world (`Village.about_now`), and who of them beckons.
var people := Callable()
var beckoning := Callable()
var _fog: ImageTexture = null
var _blocks := PackedByteArray()
var _time := 0.0


func _ready() -> void:
	custom_minimum_size = SIDE
	clip_contents = true


## The blocks seen so far, as the map screen's mist, smoothed up to the
## picture's size.
func seen(blocks: PackedByteArray) -> void:
	_fog = Chart._mist(blocks, Chart.DETAIL_MAP.get_size()) if not blocks.is_empty() else null
	_blocks = blocks


func _process(delta: float) -> void:
	_time += delta
	if visible and you.is_valid():
		queue_redraw()


func _draw() -> void:
	if not you.is_valid():
		return
	var times := SCALE / Chart.DETAIL
	var here: Vector2 = Chart.to_map(you.call(), SCALE)
	var most := Vector2(World.SIZE) * SCALE - SIDE
	var corner := ((here - SIDE * 0.5).clamp(Vector2.ZERO, most) / times).round() * times
	var window := Rect2(Vector2.ZERO, SIDE)
	var region := Rect2(corner / times, SIDE / times)
	draw_texture_rect_region(Chart.DETAIL_MAP, window, region)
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
	_draw_people(origin, window)
	var dot := (origin + here).round()
	draw_circle(dot, YOU + 1.0, Chart.OUTLINE)
	draw_circle(dot, YOU, YOU_TONE)


## Everybody about, under him so he is never lost among them.
func _draw_people(origin: Vector2, window: Rect2) -> void:
	if not people.is_valid():
		return
	var marked: Array = beckoning.call() if beckoning.is_valid() else []
	var everyone: Dictionary = people.call()
	for who: int in everyone:
		var at: Vector2 = everyone[who]
		if not _seen(Grid.world_to_cell(at)):
			continue
		var dot := (origin + Chart.to_map(at, SCALE)).round()
		if not window.has_point(dot):
			continue
		draw_circle(dot, FOLK + 1.0, Chart.OUTLINE)
		draw_circle(dot, FOLK, FOLK_TONE)
		if who in marked:
			var mark := Villager.BECKON.get_size()
			draw_texture(Villager.BECKON, (dot - Vector2(mark.x * 0.5, mark.y + FOLK + 2.0)).round())


## Whether a cell's block has been seen, as the map screen asks it.
func _seen(cell: Vector2i) -> bool:
	if _blocks.is_empty():
		return true
	var block := cell / Chart.FOG
	var index := block.y * Chart.blocks().x + block.x
	return index >= 0 and index < _blocks.size() and _blocks[index] != 0
```
<!-- /código -->

## Pruébalo

Pulsa F5: el mapa de la esquina enseña los árboles, las rocas y la orilla de
la laguna como en el mapa grande de cerca, y se mueve contigo igual que antes.
