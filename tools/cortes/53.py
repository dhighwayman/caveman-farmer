# 53 - Un guion para el pueblo: todos los maestros hablan desde Yarn, como
# Urko, con guiones de varias páginas y una historia común (el invierno largo,
# el oso, el fuego que nunca se apagó), y él piensa en el fuego al despertar.

# 53 - El bocadillo de piedra: los bocadillos y los pensamientos se dibujan
# sobre una losa de PixelLab (`assets/ui/balloon.png`, y su pico aparte)
# estirada a lo que dicen, en vez de un rectángulo con su triángulo.

CUTS = {
    "data/dialogos/tarsa.yarn": [
        gone(),
    ],
    "data/dialogos/ameka.yarn": [
        gone(),
    ],
    "data/dialogos/bruk.yarn": [
        gone(),
    ],
    "data/dialogos/ruma.yarn": [
        gone(),
    ],
    "data/dialogos/dako.yarn": [
        gone(),
    ],
    "data/dialogos/brak.yarn": [
        gone(),
    ],
    "data/dialogos/urko.yarn": [
        cut('''// Urko, el carpintero: enseña el hacha y quiere una carpintería.
// Un nodo por momento (Dialogue.MOMENTS). Los dibujos de cada frase van en
// su etiqueta #signos:, separados por comas; una tecla, {tecla("gather")}.
//
// La historia del pueblo: hace años, el invierno largo y un oso enorme
// echaron al clan de este claro. Urko, el más viejo, se quedó a cuidar el
// fuego, que no se ha apagado nunca. Los demás se desperdigaron, y vuelven
// uno a uno al ver humo nuevo.

title: Urko_Conoce
---
Urko: Así que eras tú. Llevo días viendo humo nuevo desde mi rincón, y no me lo creía.
Urko: Soy Urko. Cuando el invierno largo vació este claro, yo me quedé. Alguien tenía que cuidar el fuego.
Urko: Tantas lunas avivándolo para nadie... y llegas tú y levantas una casa. El clan diría que es una señal.
Urko: Pero con esas manos no llegarás lejos. Con un hacha talarías un árbol en cuatro golpes, y yo sé hacerlas.
===

title: Urko_Cuenta
---
Urko: El hacha no se cansa, pero el brazo sí. Si se te rompe, ven a mi carpintería: con madera y piedra te hago otra. #signos:wood,arrow,axe
===

title: Urko_Gracias
---
Urko: ¡Mírala! Mi carpintería, con su techo y su banco. Hacía años que no dormía bajo algo que no goteara.
Urko: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera. #signos:wood,arrow,axe
Urko: Y ahora que hay dos casas, el humo se verá desde más lejos. Quién sabe quién más volverá.
===

title: Urko_Banco
---
Urko: Este es mi banco. Aquí te hago un hacha cuando la necesites: háblame {tecla("gather")} y elige qué fabricar.
===

title: Urko_Monton
---
Urko: Y esa pila es para tu madera. Déjala {tecla("gather")} al pasar: la guardada la puedes gastar en cualquier sitio.
===
''', '''// Urko, el carpintero: enseña el hacha y quiere una carpintería.
// Un nodo por momento (Dialogue.MOMENTS). Los dibujos de cada frase van en
// su etiqueta #signos:, separados por comas; una tecla, {tecla("gather")}.

title: Urko_Conoce
---
Urko: Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.
===

title: Urko_Cuenta
---
Urko: Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería. #signos:wood,arrow,axe
===

title: Urko_Gracias
---
Urko: ¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera. #signos:wood,arrow,axe
===

title: Urko_Banco
---
Urko: Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {tecla("gather")} y elige qué fabricar.
===

title: Urko_Monton
---
Urko: Y esa pila es para tu madera. Acércate con ella y déjala {tecla("gather")}: la guardada la puedes gastar en cualquier sitio.
===
'''),
    ],
    "scripts/folk.gd": [
        cut('''"focus": &"pesca", "roam": 4, "teaches": Toolkit.ROD,
''', '''"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"meets": "Soy Ameka. En el agua hay peces, y con una caña puedes sacarlos. Yo sé hacerlas.",
		"tells": "Los peces se mueven: si dejan de picar, prueba más allá en la orilla.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi pesquero. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado.",
		"bench": "Aquí te hago una caña cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas rejillas puedes dejar tu pescado. Acércate con él y déjalo {gather}: lo guardado lo puedes gastar en cualquier sitio.",
'''),
        cut('''"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE,
''', '''"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"meets": "Soy Bruk. Con una azada abres surcos en la tierra y puedes sembrar.",
		"tells": "Ara {gather} con la azada, siembra {gather} y espera unos días: la cosecha te da más semillas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi granero. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba.",
		"bench": "Aquí te hago una azada cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas tinajas puedes guardar tus semillas y tu hierba. Acércate y déjalas {gather}: lo guardado lo puedes sembrar o gastar en cualquier sitio.",
'''),
        cut('''"focus": &"piedra", "roam": 3,
''', '''"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"meets": "Soy Tarsa. Urko me ha hablado de ti. Con un pico sacarás piedra de las rocas sin dejarte las manos.",
		"tells": "Trabajo la piedra. Si necesitas otro pico, búscame en la cantería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantería. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra.",
		"bench": "Aquí te hago un pico cuando lo necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ese montón es para tu piedra. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
'''),
        cut('''"focus": &"fuego", "roam": 3, "teaches": Toolkit.FIRE, "after": FARMER,
''', '''"focus": &"fuego", "roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego e invento cosas. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi taller. Entra cuando quieras: allí te hago hogueras, y te enseño a hacer vallas, carteles y bancos.",
		"bench": "En este banco invento cosas. Háblame {gather} y elige qué hacer: lo que hagas lo llevas en el inventario, y desde allí lo pones donde quieras.",
'''),
        cut('''"focus": &"caza", "roam": 4, "teaches": Toolkit.SPEAR,
''', '''"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"meets": "Soy Dako, cazador. Con una lanza puedes cazar conejos y ardillas, y tener carne.",
		"tells": "Acércate despacio: un animal quieto es más fácil de cazar {gather} que uno que huye.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi ahumadero. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne.",
		"bench": "Aquí te hago una lanza cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ahí cuelga la carne. Acércate con la tuya y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
'''),
        cut('''"focus": &"cocina", "roam": 2,
		"cooks": true, "comes": &"cosecha",
''', '''"focus": &"cocina", "roam": 2, "says": [&"plot", &"arrow", &"full"],
		"cooks": true, "comes": &"cosecha",
		"meets": "Soy Brak, cocinero. ¡Has sacado tu primera cosecha! Si me ayudas a levantar una cantina, te cocino lo que siembres.",
		"tells": "Tráeme lo que coseches: con trigo, cebada, lentejas y guisantes te hago platos que te devuelven las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantina. Entra siempre que quieras: allí te cocino, y puedes guardar tu cosecha.",
		"bench": "Aquí, junto al fuego, te cocino lo que traigas. Háblame {gather} y elige un plato: comértelo te devuelve las fuerzas al momento.",
		"heap": "Y en esas vasijas puedes guardar tu cosecha. Acércate con ella y déjala {gather}: la guardada también me sirve para cocinar.",
'''),
        cut('''## What they say is not here: everybody's words are a Yarn script
## (`Dialogue`, `data/dialogos/`), a node for each moment - meeting you, telling
## you about their trade, thanking you, showing you their bench and their heap.
''', '''## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words. `meets` is how they introduce
## themselves the first time, over the tool they have come to teach. Somebody
## whose words are written in Yarn (`Dialogue`, `data/dialogos/`) has none of
## these columns: Urko, so far.
'''),
        cut('''## The sheet a villager is drawn from. Built''', '''## What they say at `moment` (`meets`, `tells`, `thanks`, `bench`, `heap`), for
## somebody whose words are still columns: one page, keys written in, and what
## they are about in pictures when they tell you about it or thank you.
static func column(who: int, moment: StringName) -> Array:
	var page: Array = [KeyPad.keyed(KINDS[who][moment])]
	if moment in [&"tells", &"thanks"]:
		page += KINDS[who]["says"]
	return page


## The sheet a villager is drawn from. Built'''),
    ],
    "scripts/dialogue.gd": [
        cut('''## Everybody's words are here; `has` is for a moment not everybody has, like
## a heap to show in a room that keeps nothing.
''', '''## Anybody without a node keeps their words in `Folk.KINDS` (`has`).
'''),
    ],
    "scripts/thought.gd": [
        cut('''	&"fuego": {"says": "Este fuego arde y no hay nadie a su lado. Alguien lo aviva cada noche... pero ¿quién?",
		"draws": [&"fire"]},
'''),
    ],
    "scripts/main.gd": [
        cut('''	# Then why he wants a house and where: three things said, standing still -
	# the night, the fire nobody is tending, the place - and then the plot
	# appears where he means as the camera goes in on it, and its board says
	# what it wants. Nothing he says lists materials: that is the board's.''',
            '''	# Then why he wants a house and where: two things said, standing still, and
	# then the plot appears where he means as the camera goes in on it, and its
	# board says what it wants. Nothing he says lists materials: that is the
	# board's.'''),
        cut('''	await _muse(&"fuego")
'''),
        cut('''## What `who` says at `moment` (`Dialogue.MOMENTS`), page by page: their Yarn
## node. `signs` go on the last page: what the game knows and the words do
## not, like a price or a tool.
func _words(who: int, moment: StringName, signs: Array = []) -> Array:
	var pages: Array = await _dialogue.lines(Dialogue.node_of(who, moment))
''', '''## What `who` says at `moment` (a column of `Folk.KINDS`), page by page: their
## Yarn node if they have one, else the column. `signs` go on the last page:
## what the game knows and the words do not, like a price or a tool.
func _words(who: int, moment: StringName, signs: Array = []) -> Array:
	var node := Dialogue.node_of(who, moment)
	var pages: Array = await _dialogue.lines(node) if _dialogue.has(node) \\
		else [Folk.column(who, moment)]
'''),
        cut('''	if not _dialogue.has(Dialogue.node_of(who, &"heap")):''',
            '''	if not row.has("heap") and not _dialogue.has(Dialogue.node_of(who, &"heap")):'''),
    ],
    "scripts/speech.gd": [
        cut('''const ABOVE := 50.0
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
''', '''const ABOVE := 50.0
const PAD := Vector2(6.0, 5.0)
const TAIL := 5.0
'''),
        cut('''const FADE := 0.25
''', '''const FADE := 0.25

const FRAME := Color(0.20, 0.15, 0.10)
'''),
        cut('''		-above - TAIL - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	var slab := box.grow(SLAB_OUT)
	_box = slab
	Speech.stone(get_canvas_item(), slab)
	# The tail, under the middle, pointing at the speaker.
	draw_texture(SLAB_TAIL, Vector2(-floorf(SLAB_TAIL.get_width() * 0.5),
		slab.end.y - TAIL_INTO))
''', '''		-above - TAIL - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	_box = box.grow(1.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
'''),
        cut('''	return DIGITS[letter][0].length() * (X_DAB if letter == "x" else DAB)


## The slab, stretched over `rect` on a canvas item and tinted `tint`: a
## balloon's, and a thought's (`Bubble`), which flares it on the way in.
static func stone(item: RID, rect: Rect2, tint := Color.WHITE) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, rect, Rect2(Vector2.ZERO, SLAB.get_size()),
		SLAB.get_rid(), SLAB_CORNER, SLAB_CORNER_END, RenderingServer.NINE_PATCH_STRETCH,
		RenderingServer.NINE_PATCH_STRETCH, true, tint)
''', '''	return DIGITS[letter][0].length() * (X_DAB if letter == "x" else DAB)
'''),
    ],
    "scripts/bubble.gd": [
        cut('''
## The box around the pictures - the balloon's slab of stone (`Speech.stone`) -
## and the dots under it, of the same stone.
''', '''
## The box around the pictures, and the dots under it.
'''),
        cut('''const PAD := Vector2(9.0, 7.0)
''', '''const PAD := Vector2(9.0, 7.0)
const NOTCH := 3.0
'''),
        cut('''
## What the slab flares to on the way in, brighter than itself, and how far
## below its place the box starts. Five pixels is enough to read as movement.
const FLARE := Color(1.30, 1.25, 1.10)
''', '''
const BACK := Color(0.09, 0.08, 0.06, 0.90)
const FRAME := Color(0.72, 0.62, 0.44)

## What the frame flares to on the way in, and how far below its place the box
## starts. Five pixels is enough to read as movement.
const FLARE := Color(1.00, 0.93, 0.70)
'''),
        cut('''const GLYPH_GAP := 6.0
''', '''const GLYPH_GAP := 6.0
const ROCK := Color(0.80, 0.71, 0.55, 0.96)
'''),
        cut('''
## A row of glyphs on the slab of stone, with the dots under it.
''', '''
## A row of glyphs on a slab of rock, framed, with the dots under it.
'''),
        cut('''		(row + PAD * 2.0).ceil())
	Speech.stone(get_canvas_item(), box, Color.WHITE.lerp(FLARE, 1.0 - pop))
''', '''		(row + PAD * 2.0).ceil())
	_panel(box, ROCK)
'''),
        cut('''		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, Speech.STONE)
''', '''		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, ROCK)


## The panel: a rectangle with its four corner pixels taken off. Rounding a
## corner at this scale is not a curve, it is a missing pixel, and drawing three
## rectangles instead of one is the cheapest way to say so.
func _panel(box: Rect2, back := BACK) -> void:
	var frame := FRAME.lerp(FLARE, 1.0 - pop)
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), back)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), back)
	# The frame, as four lines rather than an outlined rect, so it follows the
	# notches instead of squaring them off again.
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), frame, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		frame, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), frame, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		frame, 1.0)
'''),
        cut('''## is over instead of exactly on it.
func _dots(box: Rect2, back: Color) -> void:
''', '''## is over instead of exactly on it.
func _dots(box: Rect2, back := BACK) -> void:
'''),
        cut('''			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, Speech.OUTLINE)
''', '''			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, FRAME.lerp(FLARE, 1.0 - pop))
'''),
    ],
}
