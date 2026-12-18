# 60. El bocadillo de piedra

Desde la lección 13 los bocadillos se dibujan con código: un rectángulo del
color de la roca, un marco de una línea y un triángulo debajo. Se leen bien,
pero al lado de los personajes y los edificios de PixelLab parecen de otro
juego. Ahora que los diálogos son más largos (lección 59), el bocadillo se ve
mucho más, así que vamos a dibujarlo como el resto del arte.

## Una losa que se estira

El dibujo es una hoja de PixelLab (`create_ui_asset`): una losa de arenisca
con el borde cincelado y un pico abajo, pedida con el panel de los menús como
referencia de estilo. Los comandos están en el apéndice de arte.

Un bocadillo cambia de tamaño con cada frase, así que la losa no se puede
pintar tal cual. Se estira como los paneles de la lección 51: las esquinas se
quedan como están y los lados y el centro se estiran hasta el tamaño que piden
las palabras. Godot lo llama *nine patch* (nueve trozos), y
`RenderingServer.canvas_item_add_nine_patch` lo dibuja desde `_draw`, con un
tinte si hace falta.

El pico es lo único delicado. Si fuera parte de la losa, al estirarla se
estiraría también, y un bocadillo ancho tendría un pico enorme. Por eso
`pixellab.py balloon` corta el dibujo en dos piezas:

- **La losa**, con el trozo de borde que rompía el pico arreglado.
- **El pico**, con su trozo de borde, que se dibuja encima justo en el centro
  de la parte de abajo, mida lo que mida la losa.

Todo eso vive en `Speech`, que es el dueño del bocadillo. La función estática
`Speech.stone` estira la losa sobre cualquier rectángulo.

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`**

```gdscript
class_name Speech
extends Node2D

## What somebody says, over their own head - him included.
##
## People talk in pictures and, now, in a few words as well: the same pictograms
## he thinks in (`Bubble.GLYPHS`, on the same slab of rock), in a balloon over the
## one saying them with a tail pointing down at them, and any words over the
## pictures they are about. A word is a `String` in the row, a picture a glyph's
## name: `["Me dará madera", &"fist", &"arrow", &"wood"]` is one line said, the
## words wrapped to `WRAP` on top and the pictures in a row under them. A
## texture is a picture too, for what has no pictogram - the map's own icon. A thought (`bubble.gd`) is
## his, so it sits at the top of the screen trailing dots down to him in the
## middle; this is somebody else's, so it hangs over *them*, wherever they are
## standing, and walks with them, being their child.
##
## A row can hold numbers as well as pictures: an int is drawn as "3x", the count
## of the picture after it (`Speech.signs`), painted like the pictures are.
##
## It is read, not lit: the world's tint (`Clock.tint`) is undone over it, so a
## building asking at dusk asks in the same pale rock as the thought at the top
## of the screen.
##
## `say` takes several lines - each a row of pictures - and shows them one after
## the other, each for as long as a row of pictures takes to read, which is how
## something longer than one idea stays a balloon and not a page.
##
## The words are written in a letter at a time (`TYPE`), the pictures arriving
## once they are all there, and from `SKIP_AFTER` later any key or click puts
## the line away - the next one, or the balloon - rather than waiting out its
## reading time, which is still how long it stays if nobody presses anything.

signal finished
## A line said has had its time, or been put away by a key.
signal _turn

## How far over the feet the tail ends: just above a 48-pixel head. A building
## sets its own `above`, over its roof.
const ABOVE := 50.0
const PAD := Vector2(8.0, 6.0)
const TAIL := 9.0

## The balloon is a PixelLab slab of sandstone (`assets/ui/balloon.png`, cut by
## `pixellab.py balloon`): its corners kept as drawn and the rest stretched to
## the words, `SLAB_CORNER` from the top left and `SLAB_CORNER_END` from the
## bottom right, `SLAB_OUT` outside the box the words need because its edge is
## thicker than a line. Its tail is a piece apart, laid back over the middle of
## the bottom edge `TAIL_INTO` pixels up: stretching the slab never stretches
## the tail.
const SLAB := preload("res://assets/ui/balloon.png")
const SLAB_TAIL := preload("res://assets/ui/balloon_tail.png")
const SLAB_CORNER := Vector2(16.0, 8.0)
const SLAB_CORNER_END := Vector2(16.0, 9.0)
const SLAB_OUT := 2.0
const TAIL_INTO := 4.0
## Its stone and its outline, for whatever has to match it (a thought's dots).
const STONE := Color8(226, 201, 161)
const OUTLINE := Color8(67, 56, 49)

## Like a thought: a little to notice it, a second a picture to read it.
const LINGER := 1.4
const PER_SIGN := 0.8
const FADE := 0.25

## Words: the interface's pixel font at its own size, in charcoal on the rock,
## wrapped at `WRAP` pixels so a sentence is a block over the pictures rather
## than a banner across the screen, and read at `PER_LETTER` seconds a letter.
const FONT := preload("res://assets/ui/font.fnt")
const FONT_SIZE := 9
const INK := Color(0.16, 0.11, 0.07)
const WRAP := 180.0
const LINE := 11.0
const UNDER := 5.0
const PER_LETTER := 0.06
## Writing the words in, a letter every `TYPE` seconds; a key puts the line away
## only `SKIP_AFTER` after the last one, so a key pressed for something else as
## it arrives does not throw away a line nobody has read.
const TYPE := 0.03
const SKIP_AFTER := 1.0

## The counts, painted the way the plus and the arrow are (colours read off
## `glyphs.png`) rather than written in the interface's font: "3x [wood]" is one
## row of cave painting, not a label beside a picture. Red ochre (`PAINT`), a
## duller rim just inside its top and left (`RIM`), a shadow just inside its
## bottom and right (`SHADE`), and a charcoal outline round it all (`EDGE`).
## Digits are three dabs by five. The "x" is seven by seven in finer dabs
## (`X_DAB`), because a diagonal of big square dabs is a row of dots: so it is
## nearly as tall as a digit and lighter, a sign between the number and the thing
## rather than one more digit, with `APART` more room before it.
const PAINT := Color("8c2c1d")
const RIM := Color("842d21")
const SHADE := Color("441c16")
const EDGE := Color("0b0302")
const DAB := 3.0
const X_DAB := 2.0
const KERN := 2.0
const APART := 4.0
const DIGITS := {
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", ".##", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
	"x": ["##...##", "###.###", ".#####.", "..###..", ".#####.", "###.###", "##...##"],
}

## Character -> its painted picture, made the first time it is needed.
static var _painted := {}

var above := ABOVE
var _fade: Tween
var _signs: Array = []
var _run := 0
## Letters of the words written in so far (`INF` for all: a held line is not
## written in), and whether a key may put the line away yet.
var _letters := INF
var _typing: Tween
var _skippable := false
## The action key a spotlit line is about passes through to do it: pressing it
## is the point of the line, not a way to put it away.
var lets_through := &""
## Where the balloon was last drawn, in its own coordinates; see `on_screen`.
var _box := Rect2()


func _ready() -> void:
	# Over everything in the world, whatever the Y sort makes of the speaker.
	z_as_relative = false
	z_index = 100
	# Already undoing the night's tint; a fire's light on top would burn it white.
	light_mask = 0
	modulate.a = 0.0


func _process(_delta: float) -> void:
	var tint := Clock.tint
	self_modulate = Color(1.0 / maxf(tint.r, 0.01), 1.0 / maxf(tint.g, 0.01),
		1.0 / maxf(tint.b, 0.01))


## Materials as pictures: each kind once, with how many in front of it as a
## number and a multiplier (drawn as "12x", painted like the pictures), and `plus` between
## kinds. It used to be one picture per piece, so that nobody had to have
## invented numbers - which was true to the age and unreadable at twelve logs.
static func signs(amounts: Dictionary) -> Array:
	var row := []
	for resource: StringName in amounts:
		if not row.is_empty():
			row.append(&"plus")
		if amounts[resource] > 1:
			row.append(amounts[resource])
		row.append(resource)
	return row


## Says these rows of pictures, one after the other. Saying something new cuts
## off whatever was being said: the latest is the one that matters.
func say(lines: Array) -> void:
	_run += 1
	var run := _run
	for line: Array in lines:
		_signs = line
		_type_in(line)
		create_tween().tween_property(self, "modulate:a", 1.0, FADE)
		get_tree().create_timer(maxf(_reading(line), _typing_time(line) + SKIP_AFTER)) \
			.timeout.connect(func() -> void:
				if run == _run and _signs == line:
					_turn.emit())
		await _turn
		if run != _run:
			return
	lets_through = &""
	_skippable = false
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, FADE)
	await out.finished
	if run == _run:
		_signs = []
		finished.emit()


## Keeps one row up until `release`, for something that goes on asking for as
## long as you are there - a building wanting its materials. A new row replaces
## the last one at once, with no fade, because it is the same request getting
## smaller.
func hold(line: Array) -> void:
	_run += 1
	_stop_typing()
	_signs = line
	queue_redraw()
	if modulate.a < 1.0:
		_fade_to(1.0)


func release() -> void:
	if _signs.is_empty():
		return
	_run += 1
	_stop_typing()
	var run := _run
	await _fade_to(0.0).finished
	if run == _run:
		_signs = []
		queue_redraw()


## Stops what is being said and fades it out now, as if it had run its
## course: Esc on a line already read.
func hush() -> void:
	if _signs.is_empty():
		return
	_run += 1
	_stop_typing()
	var run := _run
	await _fade_to(0.0).finished
	if run == _run:
		_signs = []
		queue_redraw()
		finished.emit()


## Any key or click, once the line is written and has been up `SKIP_AFTER`,
## puts it away and is used up doing so - except Esc, which `Thought` answers,
## and the key a spotlit line is about. Unhandled, so a screen over the game or
## a button pressed hears it first.
func _unhandled_input(event: InputEvent) -> void:
	if not _skippable or _signs.is_empty() or event.is_echo() or not event.is_pressed():
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if event.is_action("ui_cancel"):
		return
	if lets_through != &"" and event.is_action(lets_through):
		return
	_skippable = false
	get_viewport().set_input_as_handled()
	_turn.emit()


## Writes a line's words in from nothing, and once they are all there and have
## been up a moment, lets a key put it away.
func _type_in(line: Array) -> void:
	_stop_typing()
	var letters := _letter_count(line)
	_letters = 0.0
	queue_redraw()
	_typing = create_tween()
	_typing.tween_method(func(shown: float) -> void:
		_letters = shown
		queue_redraw(), 0.0, float(letters), letters * TYPE)
	_typing.tween_interval(SKIP_AFTER)
	_typing.tween_callback(func() -> void: _skippable = true)


func _stop_typing() -> void:
	if _typing:
		_typing.kill()
	_letters = INF
	_skippable = false


static func _letter_count(line: Array) -> int:
	var count := 0
	for row in _words(line):
		count += row.length()
	return count


static func _typing_time(line: Array) -> float:
	return _letter_count(line) * TYPE


## One fade at a time: a new one stops the last, so asking again while the
## balloon is still going stops it going.
func _fade_to(alpha: float) -> Tween:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", alpha, FADE)
	return _fade


## Whether anything is being said right now.
func busy() -> bool:
	return not _signs.is_empty()


## The balloon and whoever is under it, in the screen's coordinates: what a
## spotlight has to leave lit (`Hud.spotlight`) for what is said to be read.
func on_screen() -> Rect2:
	var speaker := Rect2(-20.0, -above, 40.0, above + 8.0)
	if not _signs.is_empty():
		speaker = speaker.merge(_box)
	return get_global_transform_with_canvas() * speaker


## How long a line takes to read: a little to notice it, a second a picture,
## and the words letter by letter.
static func _reading(line: Array) -> float:
	var seconds := LINGER
	for item: Variant in line:
		seconds += (item as String).length() * PER_LETTER if item is String else PER_SIGN
	return seconds


## The words of a line, wrapped into rows no wider than `WRAP`.
static func _words(line: Array) -> PackedStringArray:
	var rows := PackedStringArray()
	for item: Variant in line:
		if not item is String:
			continue
		var row := ""
		for word: String in (item as String).split(" ", false):
			var longer: String = word if row == "" else row + " " + word
			if row != "" and _text_width(longer) > WRAP:
				rows.append(row)
				row = word
			else:
				row = longer
		if row != "":
			rows.append(row)
	return rows


static func _text_width(text: String) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _draw() -> void:
	if _signs.is_empty():
		return
	var glyph := Bubble.GLYPH
	var pictures := _signs.filter(func(item: Variant) -> bool: return not item is String)
	var row := Vector2(-Bubble.GLYPH_GAP, glyph.y if not pictures.is_empty() else 0.0)
	for item: Variant in pictures:
		row.x += _width(item) + Bubble.GLYPH_GAP
	row.x = maxf(row.x, 0.0)
	var words := _words(_signs)
	var text := Vector2.ZERO
	for line in words:
		text.x = maxf(text.x, ceilf(_text_width(line)))
	text.y = words.size() * LINE
	var inner := Vector2(maxf(row.x, text.x), text.y + row.y
		+ (UNDER if text.y > 0.0 and row.y > 0.0 else 0.0))
	var box := Rect2(Vector2(-roundf(inner.x * 0.5) - PAD.x,
		-above - TAIL - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	var slab := box.grow(SLAB_OUT)
	_box = slab
	Speech.stone(get_canvas_item(), slab)
	# The tail, under the middle, pointing at the speaker.
	draw_texture(SLAB_TAIL, Vector2(-floorf(SLAB_TAIL.get_width() * 0.5),
		slab.end.y - TAIL_INTO))
	var top := box.position.y + PAD.y
	# Each row stays where it will be once whole, so the words write in from
	# the left of their own row and nothing moves.
	var left := _letters
	for line in words:
		var x := roundf(-_text_width(line) * 0.5)
		if left > 0.0:
			draw_string(FONT, Vector2(x, top + FONT.get_ascent(FONT_SIZE)),
				line.left(int(minf(left, line.length()))),
				HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)
		left -= line.length()
		top += LINE
	if text.y > 0.0:
		top += UNDER
	# The pictures come once the words are all written.
	if left < 0.0:
		return
	var at := Vector2(-roundf(row.x * 0.5), top)
	for item: Variant in pictures:
		if item is int:
			_paint(_count(item), at)
		elif item is Texture2D:
			draw_texture(item, at + ((glyph - (item as Texture2D).get_size()) * 0.5).round())
		else:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(Bubble.GLYPHS.find(item) * glyph.x, 0.0), glyph))
		at.x += _width(item) + Bubble.GLYPH_GAP


func _count(amount: int) -> String:
	return "%dx" % amount


## Paints a count from `at`, each character on the glyphs' middle line.
func _paint(text: String, at: Vector2) -> void:
	var x := at.x
	for letter in text:
		if letter == "x":
			x += APART
		var picture := _picture(letter)
		var top := at.y + roundf((Bubble.GLYPH.y - picture.get_height()) * 0.5)
		# The picture carries its one-pixel outline on every side.
		draw_texture(picture, Vector2(x - 1.0, top))
		x += _wide(letter) + KERN


## One character as a picture, pixel by pixel, because the rim and the shadow
## depend on which neighbours are paint - which is what makes a stroke read as
## daubed rather than stamped.
static func _picture(letter: String) -> Texture2D:
	if _painted.has(letter):
		return _painted[letter]
	var rows: Array = DIGITS[letter]
	var dab := int(X_DAB if letter == "x" else DAB)
	var inner := Vector2i(rows[0].length() * dab, rows.size() * dab)
	var image := Image.create_empty(inner.x + 2, inner.y + 2, false, Image.FORMAT_RGBA8)
	var paint := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < inner.x and y < inner.y \
			and rows[y / dab][x / dab] == "#"
	for y in range(-1, inner.y + 1):
		for x in range(-1, inner.x + 1):
			var colour := Color.TRANSPARENT
			if paint.call(x, y):
				if not paint.call(x + 1, y) or not paint.call(x, y + 1):
					colour = SHADE
				elif not paint.call(x - 1, y) or not paint.call(x, y - 1):
					colour = RIM
				else:
					colour = PAINT
			else:
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if paint.call(x + dx, y + dy):
							colour = EDGE
			image.set_pixel(x + 1, y + 1, colour)
	_painted[letter] = ImageTexture.create_from_image(image)
	return _painted[letter]


## How wide an item of a row is: a glyph's cell, or the painted count.
func _width(item: Variant) -> float:
	if not item is int:
		return Bubble.GLYPH.x
	var width := -KERN
	for letter in _count(item):
		width += _wide(letter) + KERN + (APART if letter == "x" else 0.0)
	return width


static func _wide(letter: String) -> float:
	return DIGITS[letter][0].length() * (X_DAB if letter == "x" else DAB)


## The slab, stretched over `rect` on a canvas item and tinted `tint`: a
## balloon's, and a thought's (`Bubble`), which flares it on the way in.
static func stone(item: RID, rect: Rect2, tint := Color.WHITE) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, rect, Rect2(Vector2.ZERO, SLAB.get_size()),
		SLAB.get_rid(), SLAB_CORNER, SLAB_CORNER_END, RenderingServer.NINE_PATCH_STRETCH,
		RenderingServer.NINE_PATCH_STRETCH, true, tint)
```
<!-- /código -->

## Los pensamientos, en la misma piedra

Los pensamientos de `Bubble` (los que son solo dibujos, con los tres puntos)
usan la misma losa: llaman a `Speech.stone`. Antes, al aparecer, su marco
destellaba; ahora destella la losa entera, con un tinte algo más claro que
ella misma (`FLARE`) que se apaga mientras sube. Los puntos son del color de
la piedra y del contorno de la losa (`Speech.STONE` y `Speech.OUTLINE`).

<!-- código: scripts/bubble.gd -->
**`scripts/bubble.gd`**

```gdscript
class_name Bubble
extends Control

## The thought bubble: a slab of rock with a row of pictures on it and three
## dots trailing down towards whoever is thinking it.
##
## Drawn, like the rest of the small interface: the slab has to be exactly as
## wide as the row it holds, and a panel that measures its own contents cannot be
## a stretched nine-patch without lying about one or the other.
##
## The control itself covers the whole screen and does its own centring inside
## `_draw`, which is why there is no layout here at all - a bubble that changes
## size every time it speaks would otherwise spend its life fighting a container.
##
## It arrives rather than appearing. `pop` runs from 0 to 1 while it does, and
## everything about the arrival is read off that one number: the box floats up
## the last few pixels from the caveman's side of the screen, the three dots come
## in one after the other from the bottom, and the frame flares pale and settles.
## Nothing here scales - the pop is whole pixels and colour only, because pixel
## art tweened through fractional scales goes to mush.

## How far below the top of the screen the box sits: clear of the top edge,
## and above the caveman, who is in the middle.
const FROM_TOP := 62.0

## The box around the pictures - the balloon's slab of stone (`Speech.stone`) -
## and the dots under it, of the same stone.
const PAD := Vector2(9.0, 7.0)
const DOTS := 3
const DOT_STEP := 7.0

## What the slab flares to on the way in, brighter than itself, and how far
## below its place the box starts. Five pixels is enough to read as movement.
const FLARE := Color(1.30, 1.25, 1.10)
const RISE := 5.0

## Pictures, because there are no words yet: what he works out - that he wants a
## roof, what it takes, where it goes - is thought in the drawings of his time: ochre and charcoal on a slab of rock, the way they were painted on cave
## walls. The drawings are PixelLab's (`assets/ui/glyphs.png`, through
## `pixellab.py objects`, one column each in `GLYPHS` order), drawn at their own
## size like every other picture in the game. `arrow` reads as "makes" and
## `plus` as "and".
const SIGNS := preload("res://assets/ui/glyphs.png")
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire", &"sleep", &"energy", &"full", &"tired",
	&"spear", &"meat", &"hello", &"bag", &"store", &"fist", &"oak", &"obsidian", &"flax", &"resin",
	&"yew"]
const GLYPH := Vector2(28.0, 30.0)
const GLYPH_GAP := 6.0

var _signs: Array = []

## How far into its arrival the bubble is: 0 the instant it is given something to
## say, 1 once it has settled. `thought.gd` tweens it.
var pop := 1.0:
	set(value):
		pop = value
		queue_redraw()


## One pictogram centred in `box`, cut down to it where its cell is bigger: the
## drawing sits in the middle of its canvas, so only empty canvas is lost. For
## the places that show one outside a balloon, like the hands' slot in the
## quick bar, at its own size like every other picture.
static func draw_glyph(canvas: CanvasItem, name: StringName, box: Rect2) -> void:
	var size := GLYPH.min(box.size)
	var cell := Rect2((Vector2(GLYPHS.find(name) * GLYPH.x, 0.0) + (GLYPH - size) * 0.5).round(), size)
	canvas.draw_texture_rect_region(SIGNS,
		Rect2((box.position + (box.size - size) * 0.5).round(), size), cell)


## Thinks a row of pictures: names from `GLYPHS`, left to right.
func show_signs(signs: Array) -> void:
	_signs = signs
	queue_redraw()


func _draw() -> void:
	if not _signs.is_empty():
		_draw_signs()


## A row of glyphs on the slab of stone, with the dots under it.
func _draw_signs() -> void:
	var row := Vector2(_signs.size() * GLYPH.x + (_signs.size() - 1) * GLYPH_GAP, GLYPH.y)
	var box := Rect2(
		Vector2(roundf((size.x - row.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(row + PAD * 2.0).ceil())
	Speech.stone(get_canvas_item(), box, Color.WHITE.lerp(FLARE, 1.0 - pop))
	var at := box.position + PAD
	for name: StringName in _signs:
		draw_texture_rect_region(SIGNS, Rect2(at, GLYPH),
			Rect2(Vector2(GLYPHS.find(name) * GLYPH.x, 0.0), GLYPH))
		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, Speech.STONE)


## The three dots, getting smaller as they go down, so the bubble reads as
## thinking rather than as speech. They hang from the middle of the box, pointing
## at the caveman, who is always in the middle of the screen.
##
## On the way in they arrive from him upwards, the furthest one first, which is
## the order that reads as a thought travelling rather than as a panel switching
## on. `DOTS + 1` steps rather than `DOTS`, so the last dot lands before the pop
## is over instead of exactly on it.
func _dots(box: Rect2, back: Color) -> void:
	for i in DOTS:
		if pop * (DOTS + 1) < DOTS - i:
			continue
		var radius := 3.0 - i * 0.7
		var at := Vector2(box.get_center().x - 14.0,
			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, Speech.OUTLINE)
		draw_circle(at, radius, back)
```
<!-- /código -->

## Una cara nueva

Ya puestos, el pictograma de cansado (`tired` en `glyphs.png`) es nuevo: una
cara ocre despeinada, con ojeras y una gota de sudor, que se lee mejor que la
de antes. Es solo arte: se cambia su dibujo en `art_src` y se vuelve a montar
la hoja con el comando de siempre.

## Pruébalo

Habla con cualquiera: el bocadillo es ahora una losa de piedra, y crece con el
texto sin que el pico cambie. Los pensamientos de la primera mañana están en la
misma piedra. Cánsate del todo y verás la cara nueva.
