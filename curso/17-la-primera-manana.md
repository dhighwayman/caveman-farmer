# 17. La primera mañana

Una partida nueva empezaba con el cavernícola ya de pie junto a la hoguera,
mirándola. Al terminar esta lección empieza con un cuadro: un cielo de noche, dos
líneas de texto, la cámara que baja por delante de las montañas hasta el páramo y
se acerca a una hoguera. Esa hoguera se funde con la del juego, a la misma
anchura y en el mismo punto de la pantalla, y la cámara se aleja mientras él se
levanta del suelo. Luego la cámara se va sola hasta el solar vacío de su casa y,
al volver, él piensa lo primero que hay que hacer: una casa. Y la primera vez que
se queda sin fuerzas, la cámara le enseña la hoguera del pueblo, la que nunca se
apaga.

## Un cuadro, no el mundo

El mundo se ve desde arriba y el cuadro se ve de lado. Lo único que comparten es
la hoguera, y toda la cinemática está construida alrededor de eso: el
acercamiento termina en ella, y el juego arranca en ella, con el mismo ancho y en
el mismo sitio de la pantalla. Así el fundido no va de un lugar a otro, sino de
una forma de ver un sitio a otra forma de ver el mismo sitio.

Todo se dibuja a 320×180, que es la pantalla de 960×540 dividida entre tres, y se
escala entero. De ese modo el cuadro tiene el mismo píxel que el mundo. Las
montañas y el páramo son dos imágenes de PixelLab, `assets/intro/mountains.png`
y `assets/intro/plain.png`; el cielo, las estrellas, las nubes y el humo se
dibujan en código, porque son degradados y movimiento, y eso el código lo hace
mejor que un dibujo.

## La cinemática

Crea `scripts/intro.gd` y pega el bloque. Es una `CanvasLayer` construida entera
en código, sin escena: un fondo, un `Node2D` (`_canvas`) que pinta el cuadro, una
`Label` por línea de texto y un velo negro encima para el fundido de entrada.

Lo que conviene entender:

- **La línea de tiempo son constantes.** `FADE_IN`, `DESCENT_AT`, `DESCENT`,
  `PUSH` y `REVEAL` dicen cuánto dura cada parte. `_process` avanza `_time`,
  funde el velo y las líneas y, al acabar el acercamiento, llama a `_reveal`;
  `_draw_shot` traduce ese tiempo a posiciones.
- **La profundidad es cuánto viaja cada capa.** `SKY_TRAVEL`, `MOUNTAINS_TRAVEL`
  y `MOOR_TRAVEL` son el borde superior de cada capa al principio y al final de
  la bajada. Todas tardan lo mismo y recorren distancias distintas: el cielo es
  el que menos se mueve y el páramo sube desde muy abajo. No hay más paralaje
  que eso.
- **El acercamiento es una sola transformación.** `draw_set_transform` sobre todo
  el lienzo, centrada en la hoguera, en vez de mover capa por capa: así todas
  las capas están de acuerdo en dónde está el fuego.
- **El cielo se pinta una vez.** `_paint_sky` corta el degradado en `SKY_BANDS`
  franjas planas y las mezcla con un tramado ordenado de 4×4 (`BAYER`), como lo
  habría hecho una paleta antigua. La imagen tiene cuatro píxeles de ancho y se
  repite (`texture_repeat`): estirada se emborronaría. Las nubes también son
  imágenes hechas una vez, en `_paint_cloud`, iluminadas desde arriba por su
  propio contorno.
- **Nada del juego se mueve mientras tanto.** `main.gd` pausa el árbol, y por eso
  la cinemática se pone `PROCESS_MODE_ALWAYS` en `_init`.
- **Cualquier tecla la salta.** `_unhandled_input` se traga todas las pulsaciones
  (que no lleguen al juego) y llama a `_reveal`, que es lo mismo que pasa cuando
  termina sola. Como pueden pedirlo los dos, `_shown` lo protege.

`_reveal` emite `revealing`: es el momento en que el cuadro empieza a
desvanecerse y el juego tiene que empezar a moverse. Las dos funciones que
`main.gd` le pide son las que hacen que el fundido sea una sola hoguera:
`handover_zoom` es el zoom de cámara al que la hoguera del juego
(`Campfire.WIDTH`) mide en pantalla lo mismo que la pintada al final del
acercamiento, y `landing` es dónde está la pintada, medida desde el centro de la
pantalla.

Las dos líneas de texto (`LINES`) están en español y con la fuente de píxeles;
comprueba con `assets/ui/font.fnt` cualquier letra que cambies.

<!-- código: scripts/intro.gd -->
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
## of the depth: the sky moves least, the moor comes up from far below.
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
<!-- /código -->

## Levantarse

Para que se levante del suelo no hace falta dibujo nuevo: levantarse es tumbarse
a dormir al revés. `scripts/player.gd` gana la acción `WAKE`, que no tiene filas
propias en `player_actions.png`, y tres columnas opcionales en `ACTIONS` que sólo
usa ella:

- `plays`: las filas de otra acción que toma prestadas (las de `REST`).
- `backwards`: las recorre del último fotograma al primero.
- `lead`: cuántos fotogramas se queda en el primero antes de moverse, para que
  durante el fundido se le vea dormido.

Son opcionales, y por eso el código las lee con `get(..., valor_por_defecto)`:
ninguna otra fila de la tabla tiene que cambiar. `_row_of` busca la fila en
`plays` si la hay, `_frame_of` da la vuelta al índice si va hacia atrás,
`_animate_action` resta el `lead` al fotograma, y `length_of` lo suma a la
duración. `WAKE` vale 12 y no 10 porque los números 10 y 11 son de dos acciones
que llegan más adelante en el curso; el comentario de las acciones ya habla de
ellas.

Y una cosa más, que usarán los paseos de cámara de abajo: `still`. Mientras
vale `true`, el jugador no hace caso de las teclas de andar (la entrada se queda
en cero) ni de la de acción. Es lo que le deja quieto mientras la cámara está en
otra parte, enseñando algo.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
## The eleven actions: three bare-handed, five with a tool in his hands, and
## three that are not blows at all. Tilling came late and so is near the end:
## breaking ground used to borrow the crouch from sowing, which is a man pushing
## in a seed with his thumb, and the hoe is a tool you swing. Straining is him
## bent double with a full load, wiping his brow: what reaching for one more
## log does when he cannot carry another. Waking is last, and is the sleeping
## played backwards, so it is the one with no rows of its own.
const SWING := 0


const STRAIN := 9
## Getting up off the ground on the first morning. It has no rows of its own:
## see `plays`.
const WAKE := 12


## Everything an action differs in.
##
## `fps` is how fast it plays, `from` the first frame of its row that is played,
## `loops` how many times those frames repeat, `holds` how long the last frame
## stays up after that, `lands` which frame is the one that counts, and `then`
## what it runs into when it is over.
##
## `lands` was the same for every blow when every row was four frames - the
## third. PixelLab's are nine and each one is paced its own way: the fists are
## up by the third frame and come down on the sixth, the axe is lifted for five and
## bites on the seventh, the pick on the fifth. So it is a column, read off the frames, and it is
## the frame the hands or the blade **arrive** rather than the one they start
## down on, because that is the frame the chip should fly off.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is him standing with the rod out, so it repeats - from the
## fourth frame, because the first three are him lifting the rod into place, and
## repeating those would have him put it down and pick it up again. Lying down to
## sleep is nine frames of *going* to sleep, played once, and then the last one,
## a man asleep, held.
##
## A `lands` of `FRAMES`, one past the last, is "when it is over": the three slow
## ones count at the end, not in the middle.
##
## `then` is what turns a cast into a cast followed by a wait - one action as far
## as everything else is concerned, because exactly one `action_hit` still comes
## out of it.
##
## Three columns only the waking needs, and so optional: `plays` is another
## action's rows to borrow, `backwards` runs them from the last frame to the first,
## and `lead` holds that first frame before anything moves. Waking up is lying
## down to sleep in reverse, from a man asleep to a man standing, and the
## sleeping lasts a moment first, so you see him lying there before he stirs.
const ACTIONS := {
	SWING: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PICK: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PLANT: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	CHOP: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},
	MINE: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	CAST: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": WAIT},
	REST: {"fps": 6.0, "from": 0, "loops": 1, "holds": 6,
		"lands": FRAMES, "then": -1},
	WAIT: {"fps": 6.0, "from": 3, "loops": 2, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	TILL: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	STRAIN: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	WAKE: {"fps": 6.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1, "plays": REST, "backwards": true, "lead": 9},
}


var _hurry := 1.0
## Whether the keys are off for a moment while the game shows him something -
## a tool changing hands, a new building site. He stands, breathing.
var still := false


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()
	if still:
		input = Vector2.ZERO

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	if _goal != NOWHERE:
		pace *= _hurry
		# Straight there, through whatever is in the way: the way round a house
		# is clear by the time there is a house, and a walk the game takes for
		# you must not be able to get stuck on a tree.
		var way := _goal - position
		if way.length() <= pace * delta:
			position = _goal
			_goal = NOWHERE
			input = Vector2.ZERO
			got_there = true
		else:
			input = way.normalized()
			position += input * pace * delta
	else:
		velocity = input * pace
		move_and_slide()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite, and the screen is scaled by any
		# fraction, so nothing downstream would round it back.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		_walk.frame = _walk_row() * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step
	# Last, so that whoever was waiting can start an action straight away without
	# this frame's walking drawing over it.
	if got_there:
		arrived.emit()


## How long an action will take, in seconds, chain and all. `main.gd` asks so that
## the screen can start fading at the moment he actually falls asleep instead of
## at the moment he sits down.
static func length_of(action: int) -> float:
	var total := 0.0
	while action != NONE:
		var step: Dictionary = ACTIONS[action]
		total += ((FRAMES - step["from"]) * step["loops"] + step["holds"]
			+ step.get("lead", 0)) / step["fps"]
		action = step["then"]
	return total


## Where an action starts on the sheet: its block of eight - or the block of the
## action it borrows - then the heading.
func _row_of(action: int) -> int:
	return int(ACTIONS[action].get("plays", action)) * HEADINGS + _heading


## The sheet frame for the `index`th frame of an action's row, the other way
## round for one played backwards.
func _frame_of(action: int, index: int) -> int:
	if ACTIONS[action].get("backwards", false):
		index = FRAMES - 1 - index
	return _row_of(action) * FRAMES + index


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := maxi(0, int(_action_time) - int(step.get("lead", 0)))
	var first: int = step["from"]
	var length: int = FRAMES - first
	var playing: int = length * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - length + int(step["lands"]) - first:
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_act.visible = false
		_walk.visible = true
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		return

	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_act.frame = _frame_of(_action, first + mini(frame, playing - 1) % length)


func _unhandled_input(event: InputEvent) -> void:
	if walking_to() or still:
		return
	if event.is_action_pressed("gather"):
		gather_requested.emit()
```
<!-- /código -->

## El despertar

En `scripts/main.gd`, `_wake` (que sólo se llama en una partida nueva) crea la
cinemática, pausa el árbol y espera a `revealing`. Entonces quita la pausa,
lanza `Player.WAKE` y coloca la cámara donde el cuadro la dejó: el zoom de
`handover_zoom`, y un `offset` que pone la hoguera del claro (`World.HEARTH`
más `Campfire.RING`, el centro de su anillo de piedras) en el punto `landing`.
`reset_smoothing` evita que la cámara llegue ahí deslizándose.

Luego un `Tween` en paralelo lleva el zoom a 1 y el `offset` a cero en
`OPENING_OUT` segundos, pero con un retraso de `Intro.REVEAL`: durante el
fundido no se mueve nada a ningún lado, y en ese instante es una sola hoguera
vista de dos maneras. Después la cámara se aleja y se vuelve a centrar en él.

## Llevar la cámara a otra parte

Cuando el `Tween` termina (`await tween.finished`), `_wake` hace lo primero que
hay que hacer en el juego: enseñarle el solar de su casa. Para eso hay una función
nueva, `_show_place`, que es un paseo de cámara a cualquier sitio:

1. Pone `_handing` a `true` y `_player.still` también: mientras la cámara está
   fuera no se puede hacer nada, ni con el teclado ni con los botones.
2. Un `Tween` lleva el `offset` de la cámara hasta el punto que se quiere
   enseñar, en `SHOW_GO` segundos, y el zoom hasta `zoom` a la vez (`parallel`).
3. Al llegar llama a `there`, si se le ha dado, para que lo enseñado hable.
4. Espera `SHOW_HOLD` segundos y, si se le ha dado una línea (`line`), le pide a
   `Thought` que la piense justo cuando la cámara emprende la vuelta.
5. Vuelve a `offset` cero y zoom 1 en `SHOW_BACK` segundos, y le devuelve el
   control.

`_show_site` es el mismo paseo hacia un edificio: apunta al centro de su suelo
(`House.PLAN`) y, mientras dura, lo apunta en `_showing`. En `_process`, el
edificio que se está enseñando pide (`ask`) y late (`beckon`) aunque no lleves
nada para él: si la cámara va hasta allí, que se vea por qué. `_wake` lo llama
con `PLOT_ZOOM`, un poco más cerca de lo normal, y con la línea `casa`, que es
la fila nueva de `Thought.HINTS`: madera más piedra, flecha, casa.

## La primera vez que se agota

En la lección 15, `_spend` pensaba `cansado` en cuanto se quedaba sin fuerzas.
Ahora eso pasa muchas veces en mitad de un golpe o de una vuelta a la obra, que
no es momento de llevarse la cámara. Así que `_spend` sólo apunta que toca
(`_hearth_due`), y `_process` lo atiende en cuanto él vuelve a ser suyo: ni
construyendo, ni enseñándose algo, ni durmiendo, ni andando solo hacia algún
sitio. Entonces piensa `cansado` y, si era la primera vez, `_show_hearth`
espera `HEARTH_LEAD` segundos (que se lea que va por él) y lleva la cámara a la
hoguera del pueblo, donde la propia hoguera dice sobre sí misma para qué sirve:
fuego más dormir, flecha, lleno. Esté donde esté, es el único fuego que siempre
puede volver a encontrar. `_hearth_due` no se guarda: lo que se guarda es
`cansado`, y eso ya dice que ha pasado.

La fila nueva va en `scripts/thought.gd`, la primera de la tabla:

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

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _building := false
## Whether something is being shown rather than played - a tool changing hands
## (`_exchange`), the camera off at a new site (`_show_site`) - and which site.
var _handing := false
var _showing: House = null
## Set the moment he is first spent, and acted on once he is free: the camera
## goes to the village's hearth to show him where a night's sleep is. Not
## saved - `cansado` is, and it is what says this has happened.
var _hearth_due := false


func _ready() -> void:
	...


## How long the camera takes to go over to a new building site, how long it
## stays there, and how long it takes to come back.
const SHOW_GO := 1.2
const SHOW_HOLD := 2.0
const SHOW_BACK := 0.9
## How long he has been saying he is spent before the camera sets off for the
## hearth: long enough to read that it is about him.
const HEARTH_LEAD := 1.5

## How long the camera takes to pull back from the opening shot's fire to where
## it stays, and how close it then goes in on the plot his house goes on.
const OPENING_OUT := 3.0
const PLOT_ZOOM := 1.6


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
	await tween.finished
	# Then the first thing there is to do: the camera goes in on the empty plot,
	# and on the way back he says what it wants.
	_show_site(_house, PLOT_ZOOM, &"casa")


func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		_room.ask(_room.near_hearth(_player.position), RELIGHT)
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
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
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


func _live() -> Rect2i:
	...


## A building just staked out is somewhere you have not looked yet: the camera
## goes over to it, lets it pulse and ask for a moment, and comes back. He stands
## and waits meanwhile, so you are looking at the plot and not at him. `zoom`
## goes in closer while it is there, and `line` is a `Thought.HINTS` row he says
## as the camera comes back to him.
func _show_site(site: House, zoom := 1.0, line := &"") -> void:
	_showing = site
	await _show_place(site.position + House.PLAN.get_center(), zoom, line)
	_showing = null


## The camera's trip, to anywhere: over to `at`, a hold, and back to him, with
## input off throughout. `line` is said as it turns back; `there` is called on
## arriving, for whatever is shown to speak up.
func _show_place(at: Vector2, zoom := 1.0, line := &"", there := Callable()) -> void:
	_handing = true
	_player.still = true
	var camera: Camera2D = _player.get_node("Camera2D")
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "offset", at - _player.position, SHOW_GO)
	tween.parallel().tween_property(camera, "zoom", Vector2.ONE * zoom, SHOW_GO)
	if there.is_valid():
		tween.tween_callback(there)
	tween.tween_interval(SHOW_HOLD)
	if line != &"":
		tween.tween_callback(Callable(_thought, &"think").bind(line))
	tween.tween_property(camera, "offset", Vector2.ZERO, SHOW_BACK)
	tween.parallel().tween_property(camera, "zoom", Vector2.ONE, SHOW_BACK)
	await tween.finished
	_player.still = false
	_handing = false


## The first time he is spent: he says so, and while he says it the camera goes
## to the village's hearth, which never goes out, and the fire says over itself
## what it is for. Wherever he is, it is the one fire he can always find again.
func _show_hearth() -> void:
	var hearth: Campfire = _fires.get(World.HEARTH)
	if not hearth or _indoors:
		return
	await get_tree().create_timer(HEARTH_LEAD).timeout
	# He may have walked in a door meanwhile; the hearth will keep.
	if _indoors or _building or _handing:
		return
	await _show_place(hearth.position, PLOT_ZOOM, &"",
		hearth.say.bind([&"fire", &"plus", &"sleep", &"arrow", &"full"]))


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	# The one place energy leaves is the one place that can notice you are spent.
	# Only noted here: tiredness lands mid-swing or mid-building, and the walk
	# to the hearth waits until he is his own again (`_process`).
	if _tired():
		_hearth_due = true
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Todavía no hay partidas guardadas, así que cada arranque es una
partida nueva y empieza con la cinemática. Aparece el cielo de noche, las dos líneas, la bajada por delante
de las montañas y el acercamiento a la hoguera del páramo. Al terminar, el cuadro
se desvanece sobre la hoguera del claro, del mismo tamaño y en el mismo sitio; él
sigue tumbado un momento, se levanta, y la cámara se aleja hasta el zoom normal.
Después se va sola hasta el solar de la casa, un poco más cerca, que late y pide;
al volver, él piensa madera, piedra y una casa. Mientras tanto las teclas no
hacen nada.

Golpea árboles hasta quedarte sin fuerzas: un momento después de pensarlo, la
cámara va hasta la hoguera del claro, que dice sobre sí misma que dormir a su
lado te devuelve las fuerzas, y vuelve contigo.
Vuelve a empezar y pulsa cualquier tecla en mitad de la cinemática: salta
directamente al fundido, y la tecla no hace nada en el juego. Cuando en la
lección 30 lleguen las partidas guardadas, una partida cargada no la verá nunca:
`_wake` sólo se llama al empezar de cero.
