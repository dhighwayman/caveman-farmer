# 80. Caras en el minimapa

En el minimapa eras un punto blanco, y los vecinos puntos ocres. Ahora cada uno
es una ficha: un disco con su cara.

Escalar el dibujo de un personaje lo emborronaría. Por eso `_head` recorta la
cara del propio dibujo, a su tamaño:
- toma el fotograma de pie mirando hacia nosotros;
- busca la primera fila con algo pintado (la coronilla);
- baja `FACE_DOWN` píxeles y corta `HEAD` píxeles centrados en lo que haya
  pintado a esa altura.

Luego borra las esquinas que quedan fuera de un círculo, para que la cara
llene su disco. El resultado, una textura nueva, se guarda en `_heads`, así
que cada hoja se recorta una sola vez.

`_token` pinta el disco con su borde oscuro y la cara encima. El disco apenas
es mayor que la cara: un píxel de color alrededor y otro de borde.
- **Tú:** el disco es dorado (`YOU`).
- **Los vecinos:** el disco es ocre (`FOLK`), y la admiración sigue saliendo
  encima de quien tiene algo para ti.

Tu hoja (`Chart.YOU_SHEET`) tiene `Player.WALK_FRAMES` columnas. La de un
vecino tiene `Villager.FRAMES`, y por eso cada ficha recibe la cuadrícula de su
hoja.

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
## The villagers are on it too, as tokens with their heads (`_token`), with the mark of
## one who has something for you over them, as on the map screen; nobody under
## the mist, which would give away where people live.

## Map pixels a cell: `Chart.DETAIL_MAP`'s own.
const SCALE := float(Chart.DETAIL)
## The window, in screen pixels.
const SIDE := Vector2(150.0, 100.0)

## Everybody is a token: their own head, cut from the front row of their
## sheet standing and drawn at its own size (`HEAD` pixels, never scaled, which
## would smear it), cut round and set in a disc hardly bigger than it, ringed
## dark so it reads on grass and sand alike - a pale gold one for you (`YOU`),
## an ochre one for them (`FOLK`), so you are never one of them. They were
## dots, a white one and ochre ones; then square faces in discs wide enough to
## hold their corners, which were mostly disc.
const HEAD := Vector2(10.0, 10.0)
## How far below the crown the cut starts, so it is a face with a little hair.
const FACE_DOWN := 4
const YOU := 6.0
const YOU_TONE := Color(0.95, 0.80, 0.42)
const FOLK := 5.5
const FOLK_TONE := Color(0.62, 0.42, 0.24)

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
## Sheet -> its head cut round (`_head`), made once.
var _heads := {}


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
	_token((origin + here).round(), Chart.YOU_SHEET,
		Vector2(Player.WALK_FRAMES, Player.HEADINGS * Player.WALKS), YOU, YOU_TONE)


## A head on a disc, centred on `at`.
func _token(at: Vector2, sheet: Texture2D, grid: Vector2, radius: float, tone: Color) -> void:
	draw_circle(at, radius + 1.0, Chart.OUTLINE)
	draw_circle(at, radius, tone)
	draw_texture(_head(sheet, grid), (at - HEAD * 0.5).round())


## The head on a sheet of `grid` frames: the frame standing, facing us, from
## its first row with anything in it, `HEAD` wide about the middle of that
## row's pixels - the hair's crown is roughly over the face - with the corners
## outside a circle cleared, so it fills its disc.
func _head(sheet: Texture2D, grid: Vector2) -> Texture2D:
	if _heads.has(sheet):
		return _heads[sheet]
	var cell := (sheet.get_size() / grid).floor()
	var image := sheet.get_image()
	var origin := Vector2(Player.STANDING, Player.SOUTH) * cell
	var top := 0
	var left := cell.x
	var right := 0.0
	for y in int(cell.y):
		for x in int(cell.x):
			if image.get_pixel(int(origin.x) + x, int(origin.y) + y).a > 0.5:
				left = minf(left, x)
				right = maxf(right, x)
		if right > 0.0:
			top = y
			break
	# The widest row a little further down is the face, not the crown's tip.
	left = cell.x
	right = 0.0
	for y in range(top + FACE_DOWN, mini(top + FACE_DOWN + int(HEAD.y), int(cell.y))):
		for x in int(cell.x):
			if image.get_pixel(int(origin.x) + x, int(origin.y) + y).a > 0.5:
				left = minf(left, x)
				right = maxf(right, x)
	var middle := (left + right) * 0.5
	var rect := Rect2(origin + Vector2(roundf(middle - HEAD.x * 0.5), top + FACE_DOWN), HEAD)
	var face := image.get_region(Rect2i(rect))
	var centre := (HEAD - Vector2.ONE) * 0.5
	for y in int(HEAD.y):
		for x in int(HEAD.x):
			if Vector2(x, y).distance_to(centre) > HEAD.x * 0.5:
				face.set_pixel(x, y, Color.TRANSPARENT)
	var cut := ImageTexture.create_from_image(face)
	_heads[sheet] = cut
	return cut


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
		_token(dot, Folk.sheet_of(who), Vector2(Villager.FRAMES, Player.HEADINGS), FOLK, FOLK_TONE)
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
