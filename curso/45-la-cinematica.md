# 45. Hace 12.000 años: la cinemática del principio

Una partida nueva ya no empieza con él tumbado junto al fuego. Antes hay un plano
de cine, del mismo estilo pixelado que el juego:

1. Un cielo de noche, con estrellas, y dos líneas de texto: *«Hace 12.000 años,
   en unas tierras muy lejanas...»*.
2. La cámara baja: pasan las nubes, salen las montañas nevadas y luego el páramo,
   con una hoguera humeando en medio.
3. La cámara se acerca a la hoguera.
4. El cuadro se funde con el juego, visto desde arriba: la hoguera del juego
   aparece en el mismo sitio de la pantalla y del mismo tamaño que la pintada, con
   él tumbado al lado. Después la cámara se aleja hasta el zoom normal y se
   centra en él mientras se despierta.

Cualquier tecla salta directamente al paso 4.

## Un cuadro, no el mundo

El juego se ve desde arriba, y la cinemática de lado: no se puede hacer bajando
la cámara del juego. Es un cuadro aparte, `Intro`, un `CanvasLayer` que se pinta
encima de todo. Lo único que comparten el cuadro y el mundo es la hoguera, y por
eso el fundido va de la hoguera pintada a la hoguera de verdad, del mismo ancho
y en el mismo punto de la pantalla: son dos vistas del mismo sitio, no dos
sitios.

Todo se dibuja a 320×180 (`Intro.SIZE`), que es la pantalla en píxeles del juego
dividida entre tres, y se escala entero. Así el píxel del cuadro es igual de
grande que el del mundo.

## Qué es dibujo y qué es código

- **Las montañas y el páramo** son dos imágenes de PixelLab
  (`assets/intro/mountains.png` y `assets/intro/plain.png`), de 344×192 y con el
  fondo transparente. Se pidieron con `create_image_pro`, usando como referencia
  de estilo un recorte de una captura del juego, para que salieran con la misma
  paleta, el mismo contorno y el mismo sombreado. Los originales están en
  `art_src/pixellab/intro/`.
- **El cielo** es un degradado de noche a amanecer (`Intro.SKY`), cortado en
  bandas planas (`SKY_BANDS`) y fundido entre ellas con un tramado de 4×4
  (`BAYER`), como haría una paleta antigua. Se pinta una vez en una imagen de
  cuatro píxeles de ancho y se repite a lo ancho (`texture_repeat`).
- **Las nubes** se pintan también una vez cada una: una elipse larga y baja con
  bultos redondos encima. La luz y la sombra salen de su propia silueta: borde
  claro donde arriba hay cielo, sombra donde lo hay abajo.
- **Las estrellas, el humo y el brillo del fuego** se dibujan en cada fotograma.
  El humo son bolitas escalonadas, como el de la chimenea de la casa.

## La profundidad: cada capa baja a su ritmo

La bajada dura `DESCENT` segundos, y en ese tiempo cada capa recorre una
distancia distinta (`SKY_TRAVEL`, `MOUNTAINS_TRAVEL`, `MOOR_TRAVEL`): el cielo
casi no se mueve, las montañas bastante y el páramo sube desde muy abajo. Esa
diferencia es toda la sensación de profundidad. Las nubes van en dos grupos, unas
detrás de las montañas y otras delante (`CLOUDS`), y las de delante suben más
deprisa.

El acercamiento final no mueve cada capa: cambia la transformación de todo el
dibujo (`draw_set_transform`) para hacer zoom alrededor de la hoguera. Así todas
las capas están de acuerdo sobre dónde está el fuego. `Intro.FIRE` es el centro
del anillo de piedras en la imagen del páramo y `FIRE_WIDTH` su ancho, medidos
ampliando la imagen.

El fuego no se mueve durante el acercamiento: se queda abajo, donde lo deja la
bajada. Si se subiera al centro de la pantalla, por debajo del páramo asomaría
lo que no está pintado.

## El relevo al juego

`main.gd` pausa el árbol mientras dura el cuadro: el reloj, el HUD y él se quedan
quietos. Por eso `Intro` lleva `PROCESS_MODE_ALWAYS`. Cuando termina el
acercamiento, `Intro` emite `revealing` y se desvanece en `REVEAL` segundos. En
ese momento `_wake`:

- quita la pausa y le pone a despertarse (`Player.WAKE`, cuyo `lead` le deja
  tumbado durante el fundido);
- pone la cámara al zoom en el que la hoguera del juego mide en pantalla lo mismo
  que la pintada: `Intro.handover_zoom()`, que divide el ancho pintado por el de
  `Campfire.WIDTH`;
- desplaza la cámara con su `offset` para que la hoguera caiga donde estaba la
  pintada (`Intro.landing()`);
- y, cuando acaba el fundido, lleva a la vez el zoom a 1 y el `offset` a cero en
  `OPENING_OUT` segundos.

Durante el fundido no se mueve nada en ninguno de los dos lados. Por eso se ve una
sola hoguera que cambia de dibujo, no dos que se cruzan.

`Intro` es el último hijo de `main`, así que recibe las teclas antes que nadie
(Godot reparte `_unhandled_input` de abajo arriba) y se las queda todas: ni `Esc`
ni una tecla de herramienta llegan al juego mientras se ve el cuadro.

Una partida cargada no pasa por `_wake`, así que no ve la cinemática.

## Las hogueras cortan el paso

Hasta ahora podías atravesar una hoguera. Ahora `_stream_walls` le pone a cada
hoguera del cuadrado vivo una caja de colisión, `Campfire.FOOTPRINT`, medida desde
el nodo:

- Es más ancha que alta, como el anillo de piedras visto desde arriba.
- Es una caja y no un disco como el de las rocas, porque contra un disco que no
  tocas de frente resbalas y lo rodeas solo.
- Llega un poco más allá de las piedras de delante. Si no, los pies resbalan a lo
  largo del borde y el cuerpo atraviesa las llamas.

Una hoguera nueva añade su caja en el momento, porque `_place_fire` vuelve a
llamar a `_stream_walls`. Como la pones en la casilla donde estás, la física te
aparta un poco al aparecer.

Para los aldeanos, que andan casilla a casilla, `_walkable` dice ahora que una
hoguera no se pisa, y su camino la rodea. El centro y el ancho del anillo
(`Campfire.RING`, `Campfire.WIDTH`) viven en `Campfire`, y la cinemática los lee
de ahí: un número, un dueño.

Para cambiar el texto o el año, edita `Intro.LINES`; la fuente pixelada tiene `ñ`
y tildes, pero no comillas angulares ni guiones largos.

**`scripts/campfire.gd`**

```gdscript
class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## It was drawn - three tongues of flame each breathing on its own beat, a ring
## of stones split so the back half went down before the fire and the front half
## after - and the reason was that a fire is a movement rather than a shape: a
## four-frame sprite of a flame loops, and a loop you can see the period of stops
## looking like fire. PixelLab's is nine frames drawn as nine different moments,
## sparks and all, and at this rate the eye does not catch it coming round. What
## the drawing did that a sprite cannot is still drawn: the **light** it throws,
## which breathes on a beat of its own, so the two never come back into step.
##
## Four rows, each a moment of a fire's life: catching, burning, down to the
## embers on its last night - so a fire tells you it is nearly out without a
## number over it - and out: a ring of blackened stones round the ash.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn. Zero is not gone. A fire used to free itself on its last
## night, and the hearth you had built went with it; now it goes out and stays
## where you put it, a ring of stones that a little wood brings back.
##
## A fire is a place you made, and the stones are the part that took making. That
## is why lighting it again costs less than a new one: the ring is already there,
## and what has burned away is the wood.

## Emitted when the last night burns out and the fire goes cold.
signal went_out

## How many nights one fire lasts. Three, so a fire is a small camp rather than a
## permanent address: enough to work a corner of the map out and come back, not
## enough to forget you ever built one.
const NIGHTS := 3

## The fire, from PixelLab through `pixellab.py objects`: catching, burning and
## embers, nine frames each, and the cold hearth, one; all standing on their base
## `BASE` pixels down the cell.
const SHEET := preload("res://assets/campfire.png")
const CATCHING := 0
const BURNING := 1
const EMBERS := 2
const OUT := 3
const ROWS := 4
const FRAMES := 9
const FPS := 9.0
const BASE := 43.0

## The ring of stones, which is the part of the fire that is on the ground: its
## middle from the node, and its width, which is the whole frame. The opening
## shot reads both to land its painted fire on this one. `FOOTPRINT` is what
## blocks the way, from the node: the ring's back stones down to a little past its
## front ones, wider than it is deep like the ring seen from above. A box rather
## than a rock's disc, because a disc you meet off-centre slides you round it, and
## it has to reach past the front stones or your feet slip along them and your
## body walks through the flames.
const RING := Vector2(0.0, -13.0)
const WIDTH := 42.0
const FOOTPRINT := Rect2(-18.0, -22.0, 36.0, 26.0)

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

## The hearth in the clearing, `World.HEARTH`: it was burning before you woke
## and it never goes out, which is what makes it the middle of the place rather
## than one more camp. Set before adding the node to the tree.
var everlasting := false

var _nights := NIGHTS
var _time := 0.0


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Already roaring: nobody saw it catch.
	if everlasting:
		_time = float(FRAMES) / FPS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How many nights are left in it. Zero is a cold hearth.
func nights() -> int:
	return _nights


func lit() -> bool:
	return _nights > 0


## Sets how many nights are left, for a saved game. Zero is a cold hearth, drawn
## as one from the first frame.
func resume(nights: int) -> void:
	_nights = nights
	set_process(lit())
	queue_redraw()


## Burns one night. The fire is what makes sleeping possible, so it is also what
## makes sleeping cost something other than the night itself.
func burn() -> void:
	if everlasting:
		return
	_nights -= 1
	if _nights <= 0:
		went_out.emit()
		# Nothing moves on a cold hearth, so there is nothing to redraw.
		set_process(false)
		queue_redraw()


## Lights it again with a full stack of nights. From the first frame of catching,
## because a fire that comes back already roaring has skipped the part where you
## got it going.
func relight() -> void:
	_nights = NIGHTS
	_time = 0.0
	set_process(true)


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, ROWS)
	if not lit():
		draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
			Rect2(Vector2(0, OUT) * size, size))
		return
	_glow(1.0 + sin(_time * 2.7) * 0.05)
	var row := BURNING
	var frame := int(_time * FPS)
	if frame < FRAMES:
		row = CATCHING
	elif _nights <= 1:
		row = EMBERS
	draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, row) * size, size))


func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))
```

**`scripts/intro.gd`**

```gdscript
class_name Intro
extends CanvasLayer

## The opening shot of a new game: a night sky, the words, the camera coming down
## past the mountains to the moor, and in on a fire - which is where the game
## takes over, on the same fire at the same size, and pulls back while he wakes
## up beside it.
##
## It is a painting, not the world. The world is seen from above and the shot is
## seen from the side, and the one thing they share is the fire: the push-in ends
## on it, and the game opens on it - the same width on the screen, in the same
## spot - so the dissolve from one to the other is between two views of the same
## place rather than between two places. `handover_zoom` is the camera zoom that
## makes the widths agree, and `landing` is where on the screen the fire is.
##
## Everything is drawn at `SIZE`, the size of the screen in the game's own pixels,
## and scaled up whole, so the painting has the same pixel the world does. The
## mountains and the moor are PixelLab's (`assets/intro/`); the sky, its stars,
## the clouds and the smoke are drawn here, because they are gradients and
## motion, which is what code does better than a picture.
##
## Nothing in the game moves while this plays: `main.gd` pauses the tree, which is
## why this runs `PROCESS_MODE_ALWAYS`. `revealing` is the moment the painting
## starts to fade and the game should start to move; any key skips to it.

signal revealing

## The screen, in the painting's pixels. 960x540 over three.
const SIZE := Vector2(320.0, 180.0)

const MOUNTAINS := preload("res://assets/intro/mountains.png")
const MOOR := preload("res://assets/intro/plain.png")
## The middle of the fire's ring of stones in `MOOR`, in its pixels, and how wide
## the ring is: what the push-in closes on, and what has to match the game's.
const FIRE := Vector2(172.0, 156.0)
const FIRE_WIDTH := 22.0

## The words, a line each, and when each fades in. Spanish, in the pixel font.
const LINES := ["Hace 12.000 años,", "en unas tierras muy lejanas..."]
const LINE_AT := [1.2, 3.4]
const WORDS_OFF := 8.0

## The timeline, in seconds: fade in from black, the descent, the push-in on the
## fire, and the dissolve into the game. Nothing moves during the dissolve, on
## either side of it, so for that moment it is one fire seen two ways; the game
## pulls back once it is over.
const FADE_IN := 1.5
const DESCENT_AT := 2.6
const DESCENT := 9.0
const PUSH := 2.6
const PUSH_ZOOM := 1.6
const REVEAL := 1.2

## Each layer's top edge at the start of the descent and at the end of it. They
## travel different distances in the same time, and that difference is the whole
## of the depth: the sky barely moves, the moor comes up from far below.
const SKY_TRAVEL := Vector2(0.0, -280.0)
const MOUNTAINS_TRAVEL := Vector2(262.0, -42.0)
const MOOR_TRAVEL := Vector2(480.0, -12.0)

## The sky, top to bottom: night, then the blue before dawn, then the glow along
## the horizon. Drawn in `SKY_BANDS` flat bands, dithered into each other the way
## an old palette would have had to.
const SKY_HEIGHT := 400
const SKY := [
	[0.0, Color("0d1230")], [0.35, Color("223766")], [0.6, Color("4b74a6")],
	[0.8, Color("98b6cf")], [0.92, Color("e8bf8c")], [1.0, Color("f2d6a2")],
]
const SKY_BANDS := 14
const BAYER := [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
const STARS := 70

## Clouds: where each starts (x, and y at the start of the descent), how wide,
## how fast it drifts, and whether it is behind the mountains or in front.
const CLOUDS := [
	[20.0, 150.0, 70, 2.0, false], [190.0, 210.0, 90, 1.4, false],
	[250.0, 120.0, 50, 2.6, false], [-30.0, 330.0, 110, 3.5, true],
	[170.0, 420.0, 130, 3.0, true], [60.0, 560.0, 90, 4.0, true],
]
## How far the near and far clouds rise over the descent.
const FAR_RISE := 260.0
const NEAR_RISE := 680.0
const CLOUD_LIGHT := Color("f6e6cc")
const CLOUD_BODY := Color("dcd6d6")
const CLOUD_SHADE := Color("a9adca")

## The smoke over the fire, as `House` draws its chimney's: staggered puffs.
const PUFFS := 5
const PUFF_LIFE := 3.0
const PUFF_RISE := 26.0
const SMOKE := Color(0.86, 0.85, 0.82)

var _time := 0.0
var _shown := false
var _sky: ImageTexture
var _clouds: Array[ImageTexture] = []
var _stars: Array[Vector3] = []

var _scale := 3.0
var _veil: ColorRect
var _canvas: Node2D
var _words: Array[Label] = []


func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_sky = _paint_sky()
	for cloud: Array in CLOUDS:
		_clouds.append(_paint_cloud(cloud[2], _clouds.size()))
	for i in STARS:
		_stars.append(Vector3(_hash(i, 7) % int(SIZE.x), _hash(i, 13) % 170,
			_hash(i, 29) % 100 / 100.0))
	# Whatever is wider than 320 by 180 sees more sky, not a stretched one.
	var screen := get_viewport().get_visible_rect().size
	_scale = screen.y / SIZE.y
	var back := ColorRect.new()
	back.color = SKY[0][1]
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_canvas = Node2D.new()
	_canvas.scale = Vector2(_scale, _scale)
	_canvas.position = Vector2((screen.x - SIZE.x * _scale) / 2.0, 0.0)
	_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_canvas.draw.connect(_draw_shot)
	add_child(_canvas)
	for i in LINES.size():
		var line := Label.new()
		line.text = LINES[i]
		line.add_theme_font_size_override("font_size", 27)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.set_anchors_preset(Control.PRESET_TOP_WIDE)
		line.position.y = screen.y * 0.28 + i * 44.0
		line.modulate.a = 0.0
		add_child(line)
		_words.append(line)
	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)


func _process(delta: float) -> void:
	_time += delta
	_veil.color.a = 1.0 - clampf(_time / FADE_IN, 0.0, 1.0)
	for i in _words.size():
		var since: float = _time - LINE_AT[i]
		_words[i].modulate.a = clampf(since, 0.0, 1.0) \
			* clampf(WORDS_OFF - _time, 0.0, 1.0)
	if _time >= DESCENT_AT + DESCENT + PUSH:
		_reveal()
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_reveal()


## The painting lets go: the game starts moving under it and it fades out over
## `REVEAL`, then goes. Guarded, because a key and the timeline can both ask.
func _reveal() -> void:
	if _shown:
		return
	_shown = true
	revealing.emit()
	for word in _words:
		word.hide()
	var tween := create_tween()
	for child in [_canvas, get_child(0), _veil]:
		tween.parallel().tween_property(child, "modulate:a", 0.0, REVEAL)
	tween.tween_callback(queue_free)


## The camera zoom at which the game's fire is as wide on the screen as the
## painted one is at the end of the push-in.
func handover_zoom() -> float:
	return FIRE_WIDTH * PUSH_ZOOM * _scale / Campfire.WIDTH


## Where the fire is at the end of the push-in, from the middle of the screen, in
## screen pixels: where the game has to put its own.
func landing() -> Vector2:
	var fire := Vector2((SIZE.x - MOOR.get_width()) / 2.0, MOOR_TRAVEL.y) + FIRE
	return (fire - SIZE / 2.0) * _scale


## How far down the descent has come, 0 to 1, eased at both ends.
func _descent() -> float:
	return smoothstep(0.0, 1.0, (_time - DESCENT_AT) / DESCENT)


func _draw_shot() -> void:
	var down := _descent()
	var push := smoothstep(0.0, 1.0, (_time - DESCENT_AT - DESCENT) / PUSH)
	# The push-in is a zoom round the fire, done by moving the whole canvas rather
	# than each layer, so every layer agrees about where the fire is.
	var moor_top := lerpf(MOOR_TRAVEL.x, MOOR_TRAVEL.y, down)
	var left := (SIZE.x - MOOR.get_width()) / 2.0
	var fire := Vector2(left, moor_top) + FIRE
	var zoom := lerpf(1.0, PUSH_ZOOM, push)
	# Round the fire, which stays put: it is low on the screen, and closing on it
	# there keeps the moor under the whole frame, where pulling it up to the
	# middle would show what is below the picture.
	_canvas.draw_set_transform(fire - fire * zoom, 0.0, Vector2(zoom, zoom))

	var sky_top := lerpf(SKY_TRAVEL.x, SKY_TRAVEL.y, down)
	var wide := 400.0
	_canvas.draw_texture_rect(_sky, Rect2(-wide, sky_top, SIZE.x + wide * 2.0,
		SKY_HEIGHT), true)
	# The stars go out as the sky lightens: by the time the mountains are up
	# there are none.
	var night := 1.0 - clampf(down * 2.5, 0.0, 1.0)
	for star in _stars:
		var twinkle := 0.55 + 0.45 * sin(_time * 2.0 + star.z * TAU)
		_canvas.draw_rect(Rect2(star.x, sky_top + star.y, 1, 1),
			Color(1.0, 0.97, 0.88, night * twinkle))

	_draw_clouds(down, false)
	_canvas.draw_texture(MOUNTAINS, Vector2((SIZE.x - MOUNTAINS.get_width()) / 2.0,
		lerpf(MOUNTAINS_TRAVEL.x, MOUNTAINS_TRAVEL.y, down)))
	_draw_clouds(down, true)
	_canvas.draw_texture(MOOR, Vector2(left, moor_top))
	_draw_smoke(fire)


func _draw_clouds(down: float, near: bool) -> void:
	for i in CLOUDS.size():
		var cloud: Array = CLOUDS[i]
		if cloud[4] != near:
			continue
		var rise := NEAR_RISE if near else FAR_RISE
		var x: float = wrapf(cloud[0] + _time * cloud[3], -160.0, SIZE.x + 40.0)
		_canvas.draw_texture(_clouds[i], Vector2(roundf(x), roundf(cloud[1] - rise * down)))


func _draw_smoke(fire: Vector2) -> void:
	for i in PUFFS:
		var age := fmod(_time / PUFF_LIFE + float(i) / PUFFS, 1.0)
		var at := fire + Vector2(sin(age * 5.0 + i) * 2.0 + age * 6.0,
			-6.0 - age * PUFF_RISE)
		_canvas.draw_circle(at.round(), 1.0 + age * 2.5,
			Color(SMOKE, 0.7 * (1.0 - age)))
	# The fire breathes: a glow that is never quite the same size twice.
	var glow := 6.0 + sin(_time * 7.0) * 0.8 + sin(_time * 11.3) * 0.5
	_canvas.draw_circle(fire, glow, Color(1.0, 0.6, 0.2, 0.18))


## The sky as an image, once: the gradient cut into flat bands and the bands
## dithered into each other with a 4x4 ordered pattern.
func _paint_sky() -> ImageTexture:
	var image := Image.create(4, SKY_HEIGHT, false, Image.FORMAT_RGBA8)
	for y in SKY_HEIGHT:
		for x in 4:
			var t := float(y) / (SKY_HEIGHT - 1)
			var step: float = t * SKY_BANDS + (BAYER[y % 4][x] / 16.0 - 0.5)
			image.set_pixel(x, y, _sky_at(clampf(roundf(step) / SKY_BANDS, 0.0, 1.0)))
	# Four pixels wide and tiled across (`texture_repeat` on the canvas): the
	# pattern repeats every four pixels anyway, and stretched it would smear.
	return ImageTexture.create_from_image(image)


func _sky_at(t: float) -> Color:
	for i in range(1, SKY.size()):
		if t <= SKY[i][0]:
			var from: Array = SKY[i - 1]
			var to: Array = SKY[i]
			return from[1].lerp(to[1], (t - from[0]) / (to[0] - from[0]))
	return SKY[-1][1]


## A cloud as an image: a long low ellipse with round puffs heaped on it,
## biggest in the middle. Lit from above, by its own outline: a bright rim
## wherever there is sky just above, shadow wherever there is sky just below.
func _paint_cloud(width: int, salt: int) -> ImageTexture:
	var height := width * 2 / 5
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	var base := Vector4(width / 2.0, height * 0.72, width * 0.47, height * 0.24)
	var puffs: Array[Vector3] = []
	var count := 3 + width / 14
	for i in count:
		var along := 0.12 + 0.76 * (i + 0.5) / count
		var r: float = height * (0.14 + 0.24 * sin(along * PI)) \
			* (0.8 + _hash(salt * 31 + i, 5) % 40 / 100.0)
		puffs.append(Vector3(along * width + _hash(salt, i) % 7 - 3,
			height * 0.6 - r * 0.15, r))
	for y in height:
		for x in width:
			if not _in_cloud(base, puffs, x, y):
				continue
			var tone := CLOUD_BODY
			if not _in_cloud(base, puffs, x, y - 2):
				tone = CLOUD_LIGHT
			elif not _in_cloud(base, puffs, x, y + 3):
				tone = CLOUD_SHADE
			image.set_pixel(x, y, tone)
	return ImageTexture.create_from_image(image)


func _in_cloud(base: Vector4, puffs: Array[Vector3], x: int, y: int) -> bool:
	var dx := (x - base.x) / base.z
	var dy := (y - base.y) / base.w
	if dx * dx + dy * dy <= 1.0:
		return true
	for puff in puffs:
		if Vector2(x - puff.x, y - puff.y).length() <= puff.z:
			return true
	return false


## A small integer from two, the same every time: where the stars are.
func _hash(a: int, b: int) -> int:
	return absi((a * 73856093) ^ (b * 19349663)) % 1000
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
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made.
	_place_fire(World.HEARTH)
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


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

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
		person.can_stand = _walkable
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
	# And a roof only once the workshop is an idea he has had. Being able to
	# afford a floor comes early, and "you could build a hut" said before he has
	# made his first tool is a menu he has no reason to open.
	if _thought.known(&"taller") \
			and Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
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
		return _thought.think(&"azada")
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
	if fresh and _thought.think(&"rio"):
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
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(at)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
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

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())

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
	if not (_house and _house.covers(cell)) and _lay_bridge(cell):
		return

	if not _house:
		if not _room_for_house(cell):
			_hud.deny_materials()
			return
		if not _pay_for(House.STAGES[House.FLOOR]):
			return
		_found_house(cell)
		_refresh_craft()
		_raise()
		return

	var stage: int = _house.next_stage()
	# You have to be standing in it. A house you can finish from across the field
	# is a menu entry, not a place.
	if stage == House.DONE or not _house.covers(cell):
		_hud.deny_materials()
		return
	if not _pay_for(House.STAGES[stage]):
		return
	_refresh_craft()
	_raise()


## Builds the stage that has just been paid for, by walking round the plot and
## working at each side of it: the stage rises a quarter at a time, with every
## blow, and goes up for good when he is back where he started.
##
## Paid first and built after, like every other job here, so a stage can never
## be half-paid; saving in the middle of it saves it as built (`_save`), because
## the price is already out of your bag.
func _raise() -> void:
	_building = true
	var stage: Dictionary = House.STAGES[_house.next_stage()]
	var home := _player.position
	var middle := _house.position
	var works := House.ROUND.filter(func(spot: Array) -> bool: return spot[1]).size()
	var done := 0
	for spot: Array in House.ROUND:
		var at := middle + Vector2(spot[0]) * Grid.TILE_SIZE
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
	_player.walk_to(home, BUILD_HURRY)
	await _player.arrived
	_house.advance()
	_building = false
	_refresh_craft()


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


## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing, growing or burning on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell) \
				or _fires.has(cell):
			return false
	return true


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
	if not Toolkit.affordable(_carried, kind):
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
		if Toolkit.affordable(_carried, kind):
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
		"house": [_house.origin, _house.built() + (1 if _building else 0)]
			if _house else [],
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
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		var crop := CropScene.instantiate()
		crop.kind = saved[0]
		crop.position = Grid.cell_to_world(cell)
		_entities.add_child(crop)
		crop.resume(saved[1], saved[2])
		_crops[cell] = crop
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	if not data["house"].is_empty():
		_found_house(data["house"][0])
		for i in data["house"][1]:
			_house.advance()
	for zone: int in data["seen"]:
		_seen[zone] = true
	_thought.remember(data["said"])
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])

	for resource in _carried:
		_hud.show_amount(resource, _carried[resource])
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```

Comprueba que una partida nueva empieza con el cielo y el texto, que la cámara
baja hasta el fuego, que la hoguera del juego aparece donde estaba la pintada y
del mismo tamaño, y que la cámara se aleja mientras él se levanta. Camina contra
la hoguera: debes pararte delante de las piedras. Prueba también a pulsar una tecla a mitad: debe saltar al final sin que
esa tecla haga nada en el juego.
