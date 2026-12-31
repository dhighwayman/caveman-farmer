# 51. El cartel de obra

Tres cosas que cambian cómo habla el juego. Los bocadillos ya no aparecen de
golpe: las palabras se escriben letra a letra, los dibujos llegan cuando están
todas, y un segundo después cualquier tecla quita la frase; mientras alguien te
habla, te quedas quieto escuchando. La primera mañana
ya no empieza con una lista de materiales, sino con por qué quiere una casa y
dónde. Y lo que le falta a un edificio deja de ser un bocadillo como el de
cualquiera: es un **cartel** de madera clavado delante, con una fila por
material.

## Letra a letra

`Speech.say` enseñaba cada línea el tiempo que tarda en leerse y pasaba a la
siguiente. Ahora `_type_in` escribe las palabras con un `tween_method` que va
subiendo `_letters` (una letra cada `TYPE` segundos), y `_draw` pinta de cada
fila solo las que caben en esa cuenta. Las filas se colocan donde estarán
enteras, así que nada se mueve mientras se escribe; el globo tiene desde el
principio el tamaño de la frase entera. Los dibujos esperan a que estén todas
las letras.

Cuando han pasado `SKIP_AFTER` segundos desde la última, `_skippable` se
enciende y `_unhandled_input` acepta cualquier tecla o clic: emite `_turn`, que
es lo que el bucle de `say` espera, igual que el temporizador de siempre, que
sigue ahí por si nadie pulsa nada. La tecla se consume, para que la `E` que
quita la frase de Urko no le vuelva a hablar. Dos excepciones: `Esc`, que sigue
siendo de `Thought`, y la tecla de la que trata una frase con foco
(`lets_through`, que pone `Thought._say`): si la frase dice «golpéalo con E»,
la `E` tiene que golpear.

`hold`, `release` y `hush` cortan la escritura (`_stop_typing`): lo que se
sostiene (un fuego pidiendo leña) se ve entero desde el principio.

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
const PAD := Vector2(6.0, 5.0)
const TAIL := 5.0

## Like a thought: a little to notice it, a second a picture to read it.
const LINGER := 1.4
const PER_SIGN := 0.8
const FADE := 0.25

const FRAME := Color(0.20, 0.15, 0.10)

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
	_box = box.grow(1.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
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
```
<!-- /código -->

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"mala_noche": {"says": "Vaya noche he pasado... Tres días huyendo de la crecida que se llevó mi campamento, y otra noche al raso. Dormiría mejor en una casa.",
		"draws": [&"tired", &"arrow", &"house"]},
	&"casa": {"says": "Agua cerca, leña de sobra y un fuego que no se apaga. Creo que este es un buen lugar para asentarme y construir mi casa.",
		"draws": [&"plot", &"arrow", &"house"]},
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"], "key": &"gather", "word": "Golpear"},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"], "key": &"gather", "word": "Golpear"},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"], "key": &"gather", "word": "Entregar"},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},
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
		"draws": [&"wood", &"arrow", &"fire"], "key": &"gather", "word": "Encender"},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, me lo como desde el inventario {craft}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
}


## Says a line out loud, over his head, and lights its key if it has one. No
## beat, and no chime: he is talking, not stopping to think, and a chime at
## every line said was more nag than notice.
func _say(row: Dictionary) -> void:
	_voice.say([[KeyPad.keyed(row["says"])] + row["draws"]])
	_voice.lets_through = row.get("key", &"")
	if row.has("key") and _spot.is_valid():
		_spot.call(row["key"], row.get("word", ""))
```
<!-- /código -->

## Mientras te hablan, escuchas

Si una tecla quita la frase, lo que no puede pasar es que esa misma tecla, o
las de andar, sigan haciendo cosas mientras alguien te habla: te irías a mitad
de frase. `Village.speaking` dice si alguien de los que están (o el anfitrión
de la sala) tiene un bocadillo abierto, y `main.gd` lo copia cada fotograma en
`Player.listening`, que para al jugador como `still` pero sin pisarlo: `still`
lo ponen y lo quitan las escenas que el juego te enseña, y `listening` es solo
de esto. `_unhandled_input` de `main.gd` tampoco hace nada mientras escuchas.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
func next_after(who: int) -> void:
	...


## Whether anybody is saying something to him right now - out of doors or
## the host of the room he is in - which is when he stands and listens.
func speaking() -> bool:
	for person: Villager in folk.values():
		if person.voice().busy():
			return true
	return host != null and host.voice().busy()
```
<!-- /código -->

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
var still := false
## Whether somebody is talking to him: he stands and listens until they are
## done, or a key puts the line away (`Speech`). Set every frame by `main.gd`,
## so apart from `still`, which the game sets and clears around what it shows.
var listening := false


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
	if still or listening:
		input = Vector2.ZERO
		_route.clear()
	if input != Vector2.ZERO:
		_route.clear()

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	var routed := _goal == NOWHERE and _steer(pace * delta)
	if routed:
		input = (_route[0] - position).normalized()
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
		var was := position
		velocity = input * pace
		move_and_slide()
		if routed:
			_stuck = _stuck + delta if position.distance_to(was) < pace * delta * 0.25 else 0.0
			if _stuck > STUCK:
				_route.clear()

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


func _unhandled_input(event: InputEvent) -> void:
	if walking_to() or still or listening:
		return
	if event.is_action_pressed("gather"):
		gather_requested.emit()
```
<!-- /código -->

## Lo que le falta a un edificio

El bocadillo de un edificio era igual que el de una persona, y por eso
confundía: la parcela pidiendo piedra y Urko pidiendo piedra se veían igual.
`Needs` es otra cosa: una tabla clavada en dos estacas, dibujada en `_draw`
como el resto de la interfaz pequeña. Arriba el nombre del edificio y la etapa
(«Casa: Suelo»); debajo, cada material de la etapa con su pictograma, lo
entregado de lo que hace falta («3/8») y una marca verde cuando ese ya está.
Así se ve qué falta y qué no, y no solo la suma.

<!-- código: scripts/needs.gd -->
**`scripts/needs.gd`**

```gdscript
class_name Needs
extends Node2D

## What a building still wants, on a board staked in front of it.
##
## It used to be a balloon like anybody's (`Speech`), and that was the trouble:
## the plot asking for stone and Urko asking for stone looked the same, so a
## building's list read as somebody talking. This is a plank on two stakes,
## not rock with a tail: the building's name and the stage going up, then a row
## per material of the stage - its pictogram, what has been handed over of what
## it takes, and a tick once that one is done - so it shows what is missing and
## what is not, rather than only the sum of it.
##
## Like a balloon it is read, not lit: the world's tint is undone over it.

## How far over the building's origin the stakes end; the building sets it.
var above := 50.0

const FONT := preload("res://assets/ui/font.fnt")
const FONT_SIZE := 9
const PAD := Vector2(6.0, 4.0)
## A material's row: its pictogram at its own size, then the count.
const ROW := 30.0
const COUNT_GAP := 4.0
const TITLE := 12.0
const STAKE := 6.0
const STAKE_APART := 0.3
const FADE := 0.25

const PLANK := Color(0.50, 0.34, 0.20)
const GRAIN := Color(0.43, 0.29, 0.17)
const EDGE := Color(0.18, 0.11, 0.06)
const INK := Color(0.97, 0.91, 0.76)
## A material all handed over: its count dimmed and ticked, so the eye goes to
## the ones still missing.
const DONE_INK := Color(0.72, 0.66, 0.52)
const TICK := Color(0.60, 0.82, 0.38)

var _title := ""
## [material, given, takes] per row.
var _rows: Array = []
var _fade: Tween


func _ready() -> void:
	z_as_relative = false
	z_index = 100
	light_mask = 0
	modulate.a = 0.0


func _process(_delta: float) -> void:
	var tint := Clock.tint
	self_modulate = Color(1.0 / maxf(tint.r, 0.01), 1.0 / maxf(tint.g, 0.01),
		1.0 / maxf(tint.b, 0.01))


## Puts the board up, or changes what it says - at once, with no fade, because
## it is the same list getting shorter.
func show_needs(title: String, rows: Array) -> void:
	_title = title
	_rows = rows
	queue_redraw()
	if modulate.a < 1.0 or (_fade and _fade.is_running()):
		_fade_to(1.0)


func hide_needs() -> void:
	if _rows.is_empty():
		return
	await _fade_to(0.0).finished
	if modulate.a == 0.0:
		_rows = []
		queue_redraw()


func _fade_to(alpha: float) -> Tween:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", alpha, FADE)
	return _fade


func _count(row: Array) -> String:
	return "%d/%d" % [row[1], row[2]]


func _text_width(text: String) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _draw() -> void:
	if _rows.is_empty():
		return
	var glyph := Bubble.GLYPH
	var count := 0.0
	for row: Array in _rows:
		count = maxf(count, ceilf(_text_width(_count(row))))
	# The tick sits where a count's last digit would end, a dab's width on.
	var line := glyph.x + COUNT_GAP + count + COUNT_GAP + 7.0
	var inner := Vector2(maxf(line, ceilf(_text_width(_title))),
		TITLE + _rows.size() * ROW)
	var box := Rect2(Vector2(-roundf(inner.x * 0.5) - PAD.x,
		-above - STAKE - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	# Two stakes into the ground under it, then the plank with its grain.
	for side in [-1.0, 1.0]:
		var x := roundf(side * box.size.x * STAKE_APART)
		draw_rect(Rect2(x - 2.0, box.end.y, 4.0, STAKE), EDGE)
		draw_rect(Rect2(x - 1.0, box.end.y, 2.0, STAKE - 1.0), GRAIN)
	draw_rect(box.grow(1.0), EDGE)
	draw_rect(box, PLANK)
	var grain_y := box.position.y + 3.0
	while grain_y < box.end.y - 2.0:
		draw_line(Vector2(box.position.x + 2.0, grain_y), Vector2(box.end.x - 2.0, grain_y), GRAIN)
		grain_y += 7.0
	var top := box.position.y + PAD.y
	draw_string(FONT, Vector2(roundf(-_text_width(_title) * 0.5), top + FONT.get_ascent(FONT_SIZE)),
		_title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)
	top += TITLE
	var left := roundf(-line * 0.5)
	for row: Array in _rows:
		var at := Vector2(left, top)
		var index := Bubble.GLYPHS.find(row[0])
		if index >= 0:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(index * glyph.x, 0.0), glyph))
		var done: bool = row[1] >= row[2]
		var base := top + roundf((ROW + FONT.get_ascent(FONT_SIZE)) * 0.5) - 1.0
		draw_string(FONT, Vector2(at.x + glyph.x + COUNT_GAP, base), _count(row),
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, DONE_INK if done else INK)
		if done:
			var tick := Vector2(at.x + glyph.x + COUNT_GAP * 2.0 + count, base - 4.0)
			draw_polyline(PackedVector2Array([tick, tick + Vector2(2.0, 2.0),
				tick + Vector2(6.0, -3.0)]), TICK, 2.0)
		top += ROW
```
<!-- /código -->

`House` cambia su `Speech` por un `Needs`, y `ask` le pasa las filas de la etapa
en vez de una fila de dibujos. Sigue llamándose cada fotograma y solo cambia
algo cuando cambia lo que falta.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
## The board in front of it saying what it still wants, and what it said last.
var _asking: Needs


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
	_asking = Needs.new()
	add_child(_asking)
	_place_asking()


## Shows on its board what it still wants, or takes the board down: every
## material of the next stage, with what has been handed over of it (`Needs`).
## Asked every frame, so it only changes when what it would show changes.
func ask(on: bool) -> void:
	var wanted := needs() if on else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_asking.hide_needs()
		return
	var stage: Dictionary = stages()[next_stage()]
	var rows := []
	for resource: StringName in stage["costs"]:
		rows.append([resource, mini(given.get(resource, 0), stage["costs"][resource]),
			stage["costs"][resource]])
	_asking.show_needs("%s: %s" % [(row()["name"] as String).capitalize(), stage["name"]], rows)
```
<!-- /código -->

## La primera mañana

Antes, la cámara iba a la parcela vacía y, al volver, él decía que necesitaba
materiales. Ahora la parcela no está (`_house.modulate.a = 0` en `_wake`): él
dice dos cosas, quieto, «Vaya noche he pasado. Dormiría mejor en una casa.»
(`mala_noche`, con la cara cansada) y «Creo que este es un buen lugar para
asentarme y construir mi casa.» (`casa`), y entonces la parcela aparece donde
lo dice mientras la cámara va hacia ella, y su cartel dice lo que pide.
`_muse` dice una frase de `HINTS` y espera a que termine (`Speech.finished`, que
también llega si la quitas con una tecla).

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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
	# The plot is not there yet: it is staked out when he decides where to live.
	_house.modulate.a = 0.0
	var intro := Intro.new()
	add_child(intro)
	# The place's music starts under the painting, not after it: the jukebox
	# plays through a pause, and the zone check that would start it waits for
	# the game. Asking again then for the same piece changes nothing.
	_jukebox.play(World.ZONES[World.zone_at(_player_cell())]["music"])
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
	# Then why he wants a house and where: two things said, standing still, and
	# then the plot appears where he means as the camera goes in on it, and its
	# board says what it wants. Nothing he says lists materials: that is the
	# board's.
	_handing = true
	_player.still = true
	await _muse(&"mala_noche")
	await _muse(&"casa")
	_handing = false
	_player.still = false
	create_tween().tween_property(_house, "modulate:a", 1.0, SHOW_GO)
	_show_site(_house, PLOT_ZOOM)


## Says a line of `Thought.HINTS` and waits until it has been said (or put
## away); nothing to wait for if it had been said before.
func _muse(id: StringName) -> void:
	if _thought.think(id):
		await _says.finished


func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	if _crossing:
		return
	Cursor.point(_pointer())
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
		# And it is as full as it is: spending what is in it, anywhere, empties it.
		_room.fill(_heap_of(_inside_of))
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		_name_action()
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
	_tend_bear()
	var beckoning := _beckoning()
	for who: int in _village.folk:
		_village.folk[who].beckons = who in beckoning
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_name_action()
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
	if _plinth:
		_plinth.ask(not _building
			and _plinth.position.distance_to(_player.position) < Statue.ASKS)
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
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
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
	if _building or _handing or _player.listening:
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_click((make_input_local(event) as InputEventMouseButton).position,
			event.button_index == MOUSE_BUTTON_RIGHT)
		get_viewport().set_input_as_handled()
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
			_village.whereabouts(), _seen_map, _tracked_mission(_missions()), _beckoning())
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


## Whether he is his own to move: not walked by the game, not mid-blow, not
## being shown something.
func _free() -> bool:
	return not (_crossing or _building or _handing or _resting or _player.still
		or _player.listening or _player.walking_to() or _player.acting())
```
<!-- /código -->

## Pruébalo

Empieza una partida nueva. Las frases se escriben solas; espera un segundo
después de la última letra y pulsa cualquier tecla: pasa a la siguiente. Más adelante, habla con Urko e
intenta irte mientras habla: no te mueves hasta que acaba o lo quitas. Tras
la segunda aparece la parcela, la cámara va hacia ella y el cartel dice
«Casa: Suelo» con la piedra y la madera a 0. Entrega unas piedras: su fila sube,
y cuando llega a 8 se apaga y lleva la marca.
