# 57. Quien habla se para

Dos cosas pequeñas de las conversaciones. La primera: un vecino que te hablaba
seguía con lo suyo, andando a su sitio o paseando, y su bocadillo se iba con
él. Ahora, mientras tiene algo que decir, termina el paso que estaba dando y se
queda quieto, mirándote. La segunda: con las letras apareciendo una a una, una
tecla no hacía nada hasta que la frase estaba entera. Ahora una tecla la
escribe entera de golpe, la siguiente pasa a la frase de después, y `Esc`
disuelve el bocadillo.

## Mirar al que escucha

Cada vecino recibe al jugador como `listener` cuando se crea:

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
## A person, standing at `at` among the entities, in front of whom he still is.
## `can_stand` is handed in rather than answered by them: whether a cell can be
## stood in depends on the planks you laid and the trees you felled.
func _spawn(who: int, at: Vector2, can_stand: Callable, walks := true) -> Villager:
	var person: Villager = VillagerScene.instantiate()
	person.who = who
	person.home = Folk.KINDS[who]["home"]
	var row: Dictionary = Folk.KINDS[who]
	if walks and row.has("works"):
		person.trade = row["works"]
		person.find_work = _work_spot.bind(who)
		person.works_at = _works_at.bind(who)
		# What they bring home goes into their building, or onto the hearth for
		# one who has none.
		person.drop_at = Grid.cell_to_world(row["site"]) + House.PLAN.get_center() \
			if row.has("site") else Grid.cell_to_world(World.HEARTH)
	person.position = at
	person.can_stand = can_stand
	person.listener = player
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person
```
<!-- /código -->

Y en `_process`, cuando está en su casilla (no a mitad de paso) y su bocadillo
está ocupado, `_listen` lo deja quieto, girado hacia ti y respirando. No toca su
camino ni sus planes: al acabar de hablar sigue donde lo dejó.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
var can_stand := Callable()
## Whoever they talk to - you. While their balloon is up they stop where they
## are, once the step they are on is over, and stand facing you: somebody who
## talks to you while walking off reads as somebody who is not talking to you.
var listener: Node2D = null


func _process(delta: float) -> void:
	_show_beckon()
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		if listener and _speech.busy():
			_listen(delta)
			return
		_stand(delta)
		return
	position = position.move_toward(goal, pace * delta)
	_walk_time += delta * walk_fps
	var step := int(_walk_time) % _sprite.hframes
	_sprite.frame = _row * _sprite.hframes + step
	if step != _last_step and step in FOOTFALLS:
		stepped.emit()
	_last_step = step
	_sprite.position.y = 0.0


func _show_beckon() -> void:
	...


## Talking to you: standing where they are, turned to you, breathing - and
## their plans waiting until they have finished, wherever they were going.
func _listen(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	if listener.position.distance_to(position) > 1.0:
		_face(Player.heading_of(listener.position - position))
	_breath_time += delta
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
```
<!-- /código -->

## Las teclas del bocadillo

En `_unhandled_input`, si todavía se están escribiendo letras, la tecla las
escribe todas (`_stop_typing`) y deja el bocadillo listo para que la siguiente
tecla pase de frase.

`Esc` va aparte, en `_input`. Si fuera en `_unhandled_input`, el diálogo de
salir, que está más abajo en el árbol, lo oiría antes y se abriría. Solo
cuenta jugando (con el árbol en pausa hay una pantalla encima, y su `Esc` es
suyo), nunca en un bocadillo sostenido (`hold`, el de un edificio que te pide
materiales mientras estás cerca), y no en la voz de los pensamientos, porque
ese `Esc` lo atiende `Thought`, junto con el foco que ilumina una tecla:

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
## once they are all there; a key or click while they are being written writes
## them all at once, and once they are, any key or click puts the line away -
## the next one, or the balloon - rather than waiting out its reading time,
## which is still how long it stays if nobody presses anything. Esc dissolves
## the balloon there and then (`hush`).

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
## Writing the words in, a letter every `TYPE` seconds; left to itself, a key
## puts the line away only `SKIP_AFTER` after the last one, so a key pressed for
## something else as it arrives does not throw away a line nobody has read - it
## only writes it in whole.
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
## Whether Esc dissolves what is being said. Off for the thought's voice, whose
## Esc `Thought` answers, spotlight and all; and never for a held line, which
## is a building asking for as long as you stand there.
var hushed_by_escape := true
var _holding := false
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
	_holding = false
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
	_holding = true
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


## Esc dissolves what is being said. Heard before anything else, in `_input`:
## the quit dialog is further down the tree and would hear it first otherwise.
## Only in play - a paused tree has a screen over it, and its Esc is that
## screen's.
func _input(event: InputEvent) -> void:
	if not hushed_by_escape or _signs.is_empty() or _holding or get_tree().paused:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		hush()


## Any key or click while the words are being written writes them in whole;
## once they are written, and have been up `SKIP_AFTER` or were written in by a
## key, it puts the line away. Either way it is used up - except Esc (above, or
## `Thought`'s) and the key a spotlit line is about, which does its job.
## Unhandled, so a screen over the game or a button pressed hears it first.
func _unhandled_input(event: InputEvent) -> void:
	if _signs.is_empty() or _holding or event.is_echo() or not event.is_pressed():
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if event.is_action("ui_cancel"):
		return
	if lets_through != &"" and event.is_action(lets_through):
		return
	if _letters < _letter_count(_signs):
		get_viewport().set_input_as_handled()
		_stop_typing()
		_skippable = true
		queue_redraw()
		return
	if not _skippable:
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

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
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
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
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
	_craft.dish_eaten.connect(_eat)
	_craft.work_picked.connect(_take_up)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()
```
<!-- /código -->

## Pruébalo

Habla con alguien que va andando: se para y se vuelve hacia ti. Pulsa una
tecla mientras aparecen las letras y saldrá la frase entera; otra, y pasará a
la siguiente. Pulsa `Esc` y el bocadillo se desvanece.
