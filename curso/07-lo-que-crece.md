# 7. Lo que crece

Al terminar esta lección el mundo estará poblado: árboles de tres clases en el
bosque, rocas en la cantera, matas de hierba en la marisma, troncos caídos y
piedras sueltas por todas partes, cada cosa donde su zona dice. Sólo existen en el
cuadrado de cincuenta casillas que rodea al cavernícola, igual que los muros del
agua; los troncos de los árboles y las rocas le cortan el paso, y lo que se
interpone entre él y la cámara se vuelve transparente para que se le vea detrás.

Todavía no se puede talar ni recoger nada: eso llega con las acciones, en la
lección 10. Pero el script de estas cosas se escribe ya entero.

## Las ráfagas

Primero una pieza pequeña de la que depende la tabla de accesorios. Un `Puff` es
una ráfaga que se reproduce una vez y desaparece: astillas de un tronco, polvo de
una roca, hojas de un árbol que cae, la salpicadura de un sedal. Son dibujos de
PixelLab, nueve fotogramas por fila de `assets/fx.png`, y un sistema de partículas
se inventaría los suyos; por eso es un nodo que se dibuja a sí mismo y se libera al
acabar, sin que nadie tenga que limpiarlo.

Crea `scripts/puff.gd`:

<!-- código: scripts/puff.gd -->
**`scripts/puff.gd`**

```gdscript
class_name Puff
extends Node2D

## A burst that plays once and goes: chips off a trunk, grit off a rock, leaves
## off a falling tree, the splash where a line goes in.
##
## One small node rather than a particle system, because these are PixelLab's
## drawings - nine frames each of a particular burst of chips - and a particle
## system would be inventing its own. It draws its row of `fx.png` and frees
## itself at the end, so whoever made it never has to clean up.

const SHEET := preload("res://assets/fx.png")

## The rows of `fx.png`, from `pixellab.py objects`, and how far down the cell
## their base is. The last row is the shoals' bubbles, which `shoals.gd` loops
## rather than playing once.
const WOOD := 0
const STONE := 1
const LEAVES := 2
const SPLASH := 3
const BUBBLES := 4
const ROWS := 5
const FRAMES := 9
const BASE := 30.0

## A burst is over in about half a second: long enough to see, short enough to be
## finished before the next blow lands.
const FPS := 16.0

## Nothing to play. What a kind with no burst of its own says.
const NONE := -1

var row := WOOD
var _time := 0.0


## A burst of `row`, ready to be added wherever it should happen.
static func of(what: int) -> Puff:
	var puff := Puff.new()
	puff.row = what
	return puff


func _process(delta: float) -> void:
	_time += delta
	if int(_time * FPS) >= FRAMES:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	draw_frame(self, row, int(_time * FPS), Vector2.ZERO)


## One frame of one row, standing on `at`. Static so the shoals can draw their
## bubbles with it without being puffs themselves.
static func draw_frame(canvas: CanvasItem, what: int, frame: int, at: Vector2) -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, ROWS)
	canvas.draw_texture_rect_region(SHEET,
		Rect2(at + Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, what) * size, size))
```
<!-- /código -->

## Accesorios

En el juego, todo lo que se puede trabajar en el campo es un *harvestable*: los
árboles y las rocas que piden varios golpes, la leña y las piedras sueltas que se
cogen sin más, y las matas de las que se arrancan hierbas. Se comportan igual
—reciben un golpe, a lo mejor dan algo, a lo mejor se convierten en otra cosa— así
que un script y una tabla los cubren a todos.

Crea `scripts/harvestable.gd`. Es largo y la mayor parte no se usará hasta que el
cavernícola pueda trabajar; léelo por encima ahora y volveremos a él:

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`**

```gdscript
class_name Harvestable
extends Node2D

## Anything in the field you can work on: trees and ore that take several hits,
## loose wood and stones you just pick up, and bushes you strip of herbs.
##
## All of them behave the same way - take a hit, maybe hand something over,
## maybe turn into something else - so one script and one table covers them all.
## What each looks like is `LOOKS`: a row of props.png each, several to a kind,
## and most of them moving.

## Emitted when a hit hands something over.
signal gathered(resource: StringName, amount: int)
## Emitted when it turns into something else - a tree into a log, a stripped bush
## back into a bush. The world is a function of the cell, so it can say what
## *should* be standing here but not what you have already done to it: this is how
## `main.gd` gets to write that down, and it is why walking away from a felled
## tree and coming back does not find it standing again.
signal became(kind: int)
## Emitted when there is nothing left and the node is about to go away.
signal emptied

const TREE := 0
const WOOD := 1
const ORE := 2
const STONE := 3
const BUSH := 4
const PICKED_BUSH := 5
## What a felled tree leaves: its own foot, cut flat. A kind of its own rather
## than a look of `WOOD`, because a loose log in the grass and the stump of the
## tree you just felled are not the same picture - the stump is that tree's
## roots, and which tree it was is the cell's `look`, which both share.
const STUMP := 6

## What a kind turns into when it has nothing left to turn into.
const GONE := -1

## Everything they differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `gives`/`amount` what every hit hands over (bare-handed: the
## right tool multiplies it, `Toolkit.YIELD`), `becomes` what
## it leaves behind, `after` how long that takes to happen on its own - in the
## clock's seconds, and counted by `main.gd`, see `_regrow` - and `solid` whether
## you can walk through it.
##
## **A felled tree pays twice**, and that is where most of the wood in the game
## comes from: every blow hands over a log (two with the axe), and the stump it
## leaves is worth one more. Putting the bulk of it on the *tree* rather than on
## what lies about is what keeps a stray log in the grass worth picking up
## without making it the best source of timber in the world.
##
## `looks` is which rows of `LOOKS` it can be drawn as, and the cell picks one, so
## a wood is three kinds of tree without being three kinds of thing. A felled tree
## is a stump, and its `looks` are in the same order as the tree's - broadleaf,
## pine, oak - so the same `look` that chose the tree chooses its stump: the roots
## you were looking at a moment ago, sawn off. They are not drawn apart from the
## trees but cut out of them: each tree's first frame with everything above the
## trunk cleared, and only the sawn top asked of PixelLab, so every root is the
## tree's own pixel for pixel. A pile of logs lying about is `WOOD`.
##
## `chips` is what flies off each blow - a `Puff` row - and is wood off a trunk and
## grit off a rock, because a blow you can only hear is half a blow.
##
## `solid` is only true for the two things that take several blows, and that is
## not arbitrary either: those are the two that are **drawn standing up**. You can
## see that a tree occupies space, so being stopped by it is what you expect;
## being stopped by a stone lying flat on the ground is not.
##
## `verb` is what the action button says while it is the thing the key would
## work: the word for the job, which is why a tree is felled and a log only
## picked up.
##
## `girth` is how much of it stops you, as a radius in pixels round its base: the
## trunk, not the canopy, and the foot of the rock. It used to be the whole cell
## and a margin, which made a wood a wall - two trees side by side were one long
## box you could not slip between, when what the picture shows is two trunks with
## room for a man between them. Zero for everything you walk over.
const KINDS := {
	TREE: {"verb": "Talar", "hits": 3, "energy": 4,
		"gives": &"wood", "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [0, 1, 2], "chips": Puff.WOOD},
	WOOD: {"verb": "Recoger", "hits": 1, "energy": 1,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [4], "chips": Puff.NONE},
	ORE: {"verb": "Picar", "hits": 4, "energy": 5,
		"gives": &"stone", "amount": 1, "becomes": STONE, "after": 0.0,
		"solid": true, "girth": 11.0, "looks": [5], "chips": Puff.STONE},
	STONE: {"verb": "Recoger", "hits": 1, "energy": 1,
		"gives": &"stone", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [6], "chips": Puff.NONE},
	BUSH: {"verb": "Recolectar", "hits": 1, "energy": 1,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [7], "chips": Puff.NONE},
	PICKED_BUSH: {"verb": "", "hits": 0, "energy": 0,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	STUMP: {"verb": "Arrancar", "hits": 1, "energy": 1,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [3, 9, 10], "chips": Puff.NONE},
}

## The rows of `props.png`, from PixelLab through `pixellab.py objects`, and what
## is in each, left to right. `idle` loops for as long as it stands there, `hit`
## plays once each time it is worked, and `fall` plays once when the last blow
## lands - on top of whatever it leaves behind, so the tree goes down over its own
## stump rather than vanishing and leaving one. A row with one idle frame is a
## picture that does not move. The numbers are the ones the script prints.
##
## `worn` is how many pictures of it being worn down follow those, each a still:
## the boulder cracks, splits and crumbles a blow at a time instead of shaking
## four times and turning into stones on the fifth. They are PixelLab *states* of
## the boulder, each asked of the one before, so they stay the same rock. The
## stages are spread evenly over its `hits`, and the last blow still leaves the
## kind's remains.
##
## The stripped grass is a picture of its own, a low ring of stubble, and it does
## not move: there is nothing left on it for the wind to catch. PixelLab was
## asked for it twice - the first time it drew the whole clump again in green -
## and also for the stubble growing back, which came out as stubble shuffling in
## place and is not used: the clump springing back a day later says it well
## enough.
const LOOKS := [
	{"idle": 9, "hit": 9, "fall": 9},  # broadleaf
	{"idle": 9, "hit": 9, "fall": 9},  # pine
	{"idle": 9, "hit": 9, "fall": 9},  # oak
	{"idle": 1, "hit": 0, "fall": 0},  # broadleaf stump
	{"idle": 1, "hit": 0, "fall": 0},  # logs
	{"idle": 1, "hit": 9, "fall": 0, "worn": 3},  # boulder, cracked, split, crumbled
	{"idle": 1, "hit": 0, "fall": 0},  # stones
	{"idle": 9, "hit": 0, "fall": 0},  # grass in seed
	{"idle": 1, "hit": 0, "fall": 0},  # stubble
	{"idle": 1, "hit": 0, "fall": 0},  # pine stump
	{"idle": 1, "hit": 0, "fall": 0},  # oak stump
]

## How fast each of the three plays. The idle is slow because it is wind, and a
## wood that sways at walking pace looks like it is in a gale; the blow is fast
## because it has to finish before the next one lands.
const IDLE_FPS := 7.0
const HIT_FPS := 20.0
const FALL_FPS := 12.0


## Whether a kind blocks the way. A free function because `main.gd` asks it about
## cells it has no node for - `_worked` remembers a kind, not a `Harvestable` -
## and `GONE` has to answer "no" without a row of its own.
static func blocks(kind: int) -> bool:
	return KINDS.get(kind, {}).get("solid", false)


## Whether a kind can be worked from the cell beside it rather than only from on
## top of it.
##
## Everything solid, because you cannot stand in it. And everything something
## solid leaves behind, because that is where you are standing when it appears:
## the last blow fells the tree or splits the boulder in the cell in front of you,
## and the logs or the stones it leaves were unreachable until you stepped onto
## them - there, highlighted for nobody, as if the work had not finished. Read off
## `becomes` rather than written down as a column of its own, so a new solid kind
## brings its remains along with it. Loose stones found lying about are the same
## kind, so they answer the same way, which is the point: what the boulder leaves
## is picked up like any stones you come across. Loose logs are not what a tree
## leaves - that is its stump - so they are picked up from on top, like a bush.
##
## Bushes are not, on purpose. They are everywhere, and anything reachable from
## beside you wins over what is in your hands - a hoe facing a bush would pick
## the bush instead of tilling where you stand.
static func reachable(kind: int) -> bool:
	if blocks(kind):
		return true
	for row: Dictionary in KINDS.values():
		if row["solid"] and row["becomes"] == kind:
			return true
	return false


## What a thing looks like when the action key is aimed at it, at the top and the
## bottom of its pulse.
##
## Warm rather than white: white washes the colour out of a sprite this small, and
## the point is to say "this one", not "this one, faded".
##
## And it pulses, because a steady tint on a tree in a wood full of trees is a
## tree that is slightly the wrong colour. The same reasoning the ripples on the
## water and the cross on the map were built on: at this size, movement is found
## before colour is.
const LIT := Color(1.55, 1.45, 1.10)
const LIT_LOW := Color(1.12, 1.08, 0.96)

## How long one breath of that pulse takes, one way.
const PULSE := 0.75

## Which of them this one is. Set it before adding the node to the tree.
@export var kind := TREE
## Which of its kind's looks, as a number from 0 to 99 that is the cell's own -
## `main.gd` rolls it from the cell, so a tree you walk away from is the same tree
## when you come back. It also sets where in its sway it starts, so a wood does
## not move in step.
@export var look := 0

@onready var _sprite: Sprite2D = $Sprite2D

var _hits_left := 0
var _shake: Tween
var _pulse: Tween
var _veil: Tween
var _veiled := false
## Whether the last blow is still being played out. What it left is already there
## as far as `main.gd` knows, but hidden and not yet workable until it lands.
var _falling := false

## How see-through something gets while it stands between you and the camera.
## Enough to make him out through it, not so much that the tree stops being a tree.
const VEILED := 0.45
## How long it takes to fade either way. Quick, but not a cut: a canopy that blinks
## out the instant you step under it reads as a bug.
const VEIL_TIME := 0.18

## The sheet as pixels, so `covers` can ask whether a point of the drawing is
## actually drawn. One copy for every prop, read from the GPU texture the first time
## anybody asks, because every prop is cut from the same sheet.
static var _pixels: Image = null
var _row := 0
var _time := 0.0
## When the blow being played started, on `_time`, or below zero for none.
var _struck := -1.0


func _ready() -> void:
	_time = look / 100.0 * 9.0 / IDLE_FPS
	_take_shape()


## Only the rows that move ask for this, and a still one only while a blow plays:
## a forest is six hundred trees, and a stone does not need a clock.
func _process(delta: float) -> void:
	_time += delta
	var shape: Dictionary = LOOKS[_row]
	var first := _row * _sprite.hframes
	if _struck >= 0.0:
		var into := int((_time - _struck) * HIT_FPS)
		if into < shape["hit"]:
			_sprite.frame = first + shape["idle"] + into
			return
		_struck = -1.0
	_sprite.frame = _still()
	set_process(shape["idle"] > 1)


## The frame it stands on between blows: where it is in its idle, or, once it has
## been worked and its row draws wear, how worn it is.
func _still() -> int:
	var shape: Dictionary = LOOKS[_row]
	var first := _row * _sprite.hframes
	var stage := _wear()
	if stage > 0:
		return first + shape["idle"] + shape["hit"] + shape["fall"] + stage - 1
	return first + int(_time * IDLE_FPS) % int(shape["idle"])


## How worn it is, from 0 to its row's `worn`, by how many of its hits it has
## taken. With four hits and three stages each blow but the last is one stage.
func _wear() -> int:
	var worn: int = LOOKS[_row].get("worn", 0)
	var hits: int = KINDS[kind]["hits"]
	if worn == 0 or hits == 0:
		return 0
	return mini((hits - _hits_left) * (worn + 1) / hits, worn)


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## A tint on the sprite rather than an outline behind it: `modulate` multiplies,
## so lightening is the one thing it can do well and flattening to a silhouette is
## the one thing it cannot.
func highlight(on: bool) -> void:
	_pulse = glow(_sprite, _pulse, on)


## Lights a sprite with the pulse, or puts it back, and returns the pulse to keep
## (null when off) - stopping `old`, the one it had. A crop is lit the same way,
## and calls this rather than keeping a copy of the colours.
static func glow(sprite: CanvasItem, old: Tween, on: bool) -> Tween:
	if old:
		old.kill()
	if not on:
		sprite.modulate = Color.WHITE
		return null
	sprite.modulate = LIT
	var pulse := sprite.create_tween().set_loops()
	pulse.tween_property(sprite, "modulate", LIT_LOW, PULSE)
	pulse.tween_property(sprite, "modulate", LIT, PULSE)
	return pulse


## Whether this drawing, as it is right now, has paint at a point in the world.
## The picture rather than its cell, because a cell 96 wide round a pine 40 wide
## would fade the tree for walking past it.
func covers(point: Vector2) -> bool:
	if _pixels == null:
		_pixels = _sprite.texture.get_image()
	var size := Vector2(_sprite.texture.get_size()) / Vector2(_sprite.hframes, _sprite.vframes)
	var at := point - global_position - _sprite.position - _sprite.offset + size * 0.5
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return false
	var corner := Vector2(_sprite.frame % _sprite.hframes, _sprite.frame / _sprite.hframes) * size
	return _pixels.get_pixelv(Vector2i(corner + at)).a > 0.5


## Fades it so you can be seen through it, or brings it back. On the node rather
## than the sprite, so it multiplies with the highlight instead of fighting it.
func veil(on: bool) -> void:
	if on == _veiled:
		return
	_veiled = on
	if _veil:
		_veil.kill()
	_veil = create_tween()
	_veil.tween_property(self, "modulate:a", VEILED if on else 1.0, VEIL_TIME)


## Whether there is anything left to do here. Asked before charging for the
## effort, so a stripped bush is free to walk over and poke at.
func workable() -> bool:
	return _hits_left > 0 and not _falling


## Works this prop once, and hands over this blow's share: its `amount`, times
## `times` - `Toolkit.YIELD` with the right tool in hand. Every blow pays, so a
## tree you walk away from half-felled has still given you something. False if
## there is nothing left to do here.
func hit(times := 1) -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_burst(KINDS[kind]["chips"])
	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"] * times)
	if _hits_left > 0:
		_flinch()
		return true

	var was := _row
	_become(recipe["becomes"])
	_fall(was, recipe["chips"])
	return true


func _take_shape() -> void:
	var looks: Array = KINDS[kind]["looks"]
	_row = looks[look % looks.size()]
	_sprite.frame = _row * _sprite.hframes
	_hits_left = KINDS[kind]["hits"]
	set_process(LOOKS[_row]["idle"] > 1)


## A blow that does not finish the job. Its own frames if it has any - the canopy
## jolts, chips fly off the rock - and a shove sideways if it has none, so a hit
## always reads as a hit. A worn rock plays its shudder only the first time:
## those frames are of the whole boulder, so after that it is the worn picture
## that takes the shove.
func _flinch() -> void:
	if LOOKS[_row]["hit"] == 0 or _wear() > 1:
		_sprite.frame = _still()
		_nudge()
		return
	_struck = _time
	set_process(true)


## The last blow, drawn as a copy of what was there going down. A copy, because
## the kind has already changed by now - `main.gd` needs to know what is there the
## moment the tree is felled, to take its wall down and write it into `_worked` -
## and the falling tree is something to watch, not something to hit.
##
## What it leaves stays hidden, and out of reach, until the copy has finished. The
## stump used to be there from the first frame with the tree still falling over
## it, which read as the remains arriving before the thing that left them had
## gone. A rock has no fall of its own: one that wears down has already crumbled
## by the last blow, so it goes straight to rubble in a second burst of grit; one
## that does not shakes a last time - its shudder stands in for a fall - and then
## it is rubble.
func _fall(row: int, chips: int) -> void:
	if LOOKS[row].get("worn", 0) > 0:
		_burst(chips)
		return
	var frames: int = LOOKS[row]["fall"]
	var from: int = LOOKS[row]["idle"] + LOOKS[row]["hit"]
	var fps := FALL_FPS
	if frames == 0:
		frames = LOOKS[row]["hit"]
		from = LOOKS[row]["idle"]
		fps = HIT_FPS
	if frames == 0 or not is_inside_tree():
		return
	if LOOKS[row]["fall"] > 0:
		_burst(Puff.LEAVES)
	var ghost := _sprite.duplicate() as Sprite2D
	ghost.modulate = Color.WHITE
	ghost.visible = true
	add_child(ghost)
	_sprite.visible = false
	_falling = true
	var first: int = row * _sprite.hframes + from
	var play := ghost.create_tween()
	play.tween_method(func(at: float) -> void: ghost.frame = first + int(at),
		0.0, frames - 0.01, frames / fps)
	play.tween_callback(func() -> void:
		ghost.queue_free()
		_sprite.visible = true
		_falling = false)


func _become(next: int) -> void:
	if next == GONE:
		emptied.emit()
		queue_free()
		return

	kind = next
	_take_shape()
	became.emit(kind)


## Turns into what this kind grows back as, on `main.gd`'s say-so. The prop does
## not keep the time itself: it is forgotten the moment you walk far enough away,
## and a wait kept on a node that is forgotten starts again every time you return.
func grow_back() -> void:
	_become(KINDS[kind]["becomes"])


## A burst at the foot of it, a little up so it comes off the thing and not the
## ground under it.
func _burst(what: int) -> void:
	if what == Puff.NONE or not is_inside_tree():
		return
	var puff := Puff.of(what)
	puff.position = Vector2(0.0, -6.0)
	add_child(puff)


func _nudge() -> void:
	# A shove sideways and back, so a hit that does not finish the job still
	# reads as a hit. Killing the previous one keeps fast taps from fighting
	# over the same property and leaving the sprite off-centre.
	if _shake:
		_shake.kill()
	_sprite.position.x = 0.0
	_shake = create_tween()
	_shake.tween_property(_sprite, "position:x", 2.0, 0.05)
	_shake.tween_property(_sprite, "position:x", 0.0, 0.10)
```
<!-- /código -->

Lo que importa hoy:

- **Dos tablas.** `KINDS` dice qué es cada clase de cosa: cuántos golpes pide,
  qué da, en qué se convierte (`becomes`), si corta el paso (`solid`) y cuánto
  (`girth`, el radio del tronco en píxeles, no de la copa). `LOOKS` dice cómo se
  dibuja: una fila de `assets/props.png` por dibujo, con cuántos fotogramas tiene
  de reposo (`idle`), de golpe (`hit`) y de caída (`fall`). Una clase puede tener
  varios dibujos: el árbol (`TREE`) se dibuja como frondoso, pino o roble. La
  primera columna, `verb`, es la palabra del trabajo («Talar», «Recoger»): la
  usará la tecla de acción (lección 10) y la dirá el botón de acción de la
  pantalla (lección 30).
- **El dibujo lo elige la casilla.** `look` es un número del 0 al 99 sacado de la
  casilla, y `_take_shape` escoge con él la fila. Así un árbol del que te alejas es
  el mismo árbol cuando vuelves. Ese número también decide en qué punto de su
  balanceo empieza (`_ready`), para que un bosque no se mueva al compás.
- **Sólo se procesa lo que se mueve.** `_process` avanza la animación de reposo
  y, al final, `set_process` lo apaga en los dibujos de un solo fotograma. Un
  bosque son seiscientos árboles, y una piedra no necesita reloj.
- **`solid` sólo para lo que está de pie.** Un árbol o una roca se ven ocupando
  sitio, y chocar con ellos es lo que esperas; chocar con una piedra tumbada en la
  hierba, no.
- **`veil` y `covers`** son los que hacen la transparencia. `covers` mira si el
  dibujo, tal como está ahora, tiene pintura en un punto del mundo, leyendo los
  píxeles de la textura; mirar la casilla no serviría, porque la casilla de un
  pino es mucho más ancha que el pino. `veil` lo funde al 45% con un tween corto:
  una copa que desaparece de golpe al pasar debajo parece un fallo.

Ahora la escena. **Escena → Nueva escena**:

1. Raíz: un `Node2D` llamado `Prop`, con `scripts/harvestable.gd`.
2. Hijo `Sprite2D` (con su nombre por defecto, `Sprite2D`). **Texture**
   `assets/props.png`, **Hframes** `27`, **Vframes** `11`, **Offset**
   `(0, -43)`: como el cavernícola, el origen queda en el pie del dibujo.

Guárdala como `scenes/prop.tscn`:

<!-- código: scenes/prop.tscn -->
**`scenes/prop.tscn`**

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/harvestable.gd" id="1_prop"]
[ext_resource type="Texture2D" path="res://assets/props.png" id="2_prop_tex"]

[node name="Prop" type="Node2D"]
script = ExtResource("1_prop")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture = ExtResource("2_prop_tex")
hframes = 27
vframes = 15
offset = Vector2(0, -43)
```
<!-- /código -->

## Lo que hay en cada zona

`ZONES` recibe una columna nueva, `finds`: qué se reparte por la zona, en
porcentaje de sus casillas. Una zona **es** un reparto, y por eso «el bosque es
donde están los árboles» no necesitó maquinaria nueva. Las cifras son bajas a
propósito: una pantalla con algo cada dos pasos es una pantalla por la que te
abres paso, no una que se mira. La fronda (55 árboles de cada 100) y los riscos
(70 rocas) son la excepción: no se pisan, y lo que tienen encima no son hallazgos
sino la pared que dice dónde acaba el mapa o el macizo de piedra que hay que
rodear.

`prop_at` es la función que responde qué hay en una casilla: nada en el claro ni en
los caminos; si no, una tirada (`roll`) contra el reparto de la zona. Cerca de una
frontera tira contra el reparto de una casilla vecina a hasta `MINGLE` casillas, la
constante que dejamos preparada en la lección 3: los primeros árboles aparecen
antes que el bosque y se van espaciando después, en vez de empezar todos en una
línea. `prop_offset` desplaza cada accesorio hasta media casilla de su centro para
que una arboleda no parezca un huerto plantado en cuadrícula.

En `scripts/world.gd`:

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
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
## you cannot fell.
## `finds` is what is scattered there, as percentages of its cells, in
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
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true,
		"finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true,
		"finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2},
		"step": &"paso_hierba",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true,
		"finds": {Harvestable.ORE: 10, Harvestable.STONE: 6},
		"step": &"paso_piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true,
		"finds": {Harvestable.ORE: 5, Harvestable.STONE: 3},
		"step": &"paso_piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true,
		"finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true,
		"finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2},
		"step": &"paso_hierba",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true,
		"finds": {Harvestable.BUSH: 6},
		"step": &"paso_hierba",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true,
		"finds": {Harvestable.STONE: 1},
		"step": &"paso_arena",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true,
		"finds": {},
		"step": &"paso_arena",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false,
		"finds": {}, "step": &"paso_arena",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false,
		"finds": {}, "step": &"paso_arena",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false,
		"finds": {}, "step": &"paso_arena",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false,
		"finds": {Harvestable.TREE: 55}, "step": &"paso_hierba",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false,
		"finds": {}, "step": &"paso_arena",
	},
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true,
		"finds": {}, "step": &"paso_arena",
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false,
		"finds": {Harvestable.ORE: 70}, "step": &"paso_piedra",
	},
}


static func walkable(cell: Vector2i) -> bool:
	...


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	if in_clearing(cell) or on_road(cell):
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
			return kind
	return Harvestable.GONE


static func in_clearing(cell: Vector2i) -> bool:
	...


## How far off its cell centre a prop is shoved, so a stand of trees does not
## line up on the grid and read as an orchard. Half a tile at most: any more and
## a trunk ends up in the cell next door, where nobody would think to stand.
static func prop_offset(cell: Vector2i) -> Vector2:
	var noise := roll(cell, 68111)
	return Vector2(noise % 17 - 8, (noise * 7) % 13 - 6)
```
<!-- /código -->

## Traerlos y apartarlos

El `Streamer` ya recorre el cuadrado vivo fila a fila para los muros. En la misma
pasada trae ahora los accesorios:

- Primero suelta los que han quedado fuera del cuadrado (`queue_free`) y los quita
  de `props`.
- En cada casilla de dentro que no tenga ya uno, le pregunta a `kind_at` qué hay y,
  si hay algo, lo crea (`_add_prop`) dentro de `Entities`.
- Al final, a cada accesorio sólido le pone un disco de colisión en `walls`
  (`_add_trunk`), y los guarda en `trunks` por casilla para que talar un árbol
  pueda quitar sólo el suyo. Un disco por tronco y no una caja por casilla: dos
  árboles juntos son dos troncos con sitio para pasar entre ellos, no un muro.

`kind_at` y `taken` son `Callable`: funciones que `main.gd` le pasa en `_ready`. El
`Streamer` no sabe qué has cambiado tú del mapa ni dónde hay edificios, y en vez de
guardarse una copia lo pregunta a quien lo sabe. Por eso la cabecera insiste en que
no guarda nada.

`PropScene` va encima de `BANK` (que sale repetida sólo para marcar el sitio), y
`props` y `trunks` justo debajo.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
const PropScene := preload("res://scenes/prop.tscn")

const BANK := 6.0

## Cell -> Harvestable, only the ones standing in the square.
var props := {}
## Cell -> the disc of a solid prop, so felling it takes away just that one.
var trunks := {}


var walls: StaticBody2D
## What stands on a cell now (`main.gd`'s `_prop_kind`).
var kind_at: Callable
## Whether a cell has something of yours on it that no prop can share: a
## building.
var taken: Callable


## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop.
func stream(live: Rect2i) -> void:
	for cell: Vector2i in props.keys():
		if not live.has_point(cell):
			props[cell].queue_free()
			props.erase(cell)
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
	trunks.clear()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			var cell := Vector2i(x, y)
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var inside := x < live.end.x
			var solid: bool = inside and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)
			if not inside:
				continue
			if not props.has(cell) and not taken.call(cell):
				var kind: int = kind_at.call(cell)
				if kind != Harvestable.GONE:
					_add_prop(cell, kind)

	for cell: Vector2i in props:
		_add_trunk(cell)
	entities.move_child(player, -1)


## A disc the size of a solid prop's base (`girth`), centred where it is drawn,
## so you slip between two trunks the way the picture says you can.
func _add_trunk(cell: Vector2i) -> void:
	var prop: Harvestable = props[cell]
	var girth: float = Harvestable.KINDS[prop.kind]["girth"]
	if girth > 0.0:
		trunks[cell] = Grid.disc(prop.position, girth)
		walls.add_child(trunks[cell])


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	...


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop: Harvestable = PropScene.instantiate()
	prop.kind = kind
	prop.look = World.roll(cell, 6151)
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	entities.add_child(prop)
	props[cell] = prop
```
<!-- /código -->

## Delante, detrás, a través

En `scripts/main.gd`, `_ready` rellena las dos preguntas del `Streamer`. De
momento lo que hay en cada casilla es lo que dice el mundo (`World.prop_at`) y no
hay nada tuyo en ninguna (`taken` siempre responde `false`); las dos crecerán
cuando haya cosas que recordar.

<!-- código: scripts/main.gd _ready _stand_in_front -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_limit_camera()
	_stand_in_front()
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.walls = _walls
	_streamer.kind_at = World.prop_at
	_streamer.taken = func(_cell: Vector2i) -> bool:
		return false
	add_child(_streamer)
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()
```

**`scripts/main.gd`** (cambios)

```gdscript
## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because working something can mean standing *in* it - a crop, a
## bush, a fire - and both sprites then sit on the same `y`, where whoever was
## added last wins: a swing would happen behind a bush planted after you. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	...
```
<!-- /código -->

`_stand_in_front` pone al jugador el último de `Entities`. `Entities` ordena por
`y` lo que contiene, y cuando dos cosas tienen la misma `y` gana la que va
después. Para trabajar una mata (y más adelante un cultivo o una hoguera) te
pones encima, a la misma `y`, y sin esto la mata podría tapar el golpe. Ser el último es justo «estar delante», y no cuesta nada: lo que de
verdad está más abajo sigue teniendo mayor `y` y se dibuja encima. (El `Streamer`
hace lo mismo al terminar cada barrido.)

Y la transparencia. `_veiled` va debajo de `_streamer`, y `_process` llama a
`_see_through` en cada fotograma:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _streamer := Streamer.new()
## The props faded right now because he is behind them. Kept so the ones he steps
## out from behind can be brought back, which nothing else would notice.
var _veiled := {}


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_see_through(cell)

	if cell == _cell:
		return
	_cell = cell
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()


func _limit_camera() -> void:
	...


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
			var prop: Harvestable = _streamer.props.get(cell + Vector2i(dx, dy))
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
```
<!-- /código -->

`_see_through` sólo mira lo que está **delante** de él —mayor `y`, que es lo que
el orden en Y dibuja encima— y sólo si su pintura cae sobre sus pies, su cintura o
su cabeza (`covers`). Las casillas que mira son las que un árbol de tres casillas
de alto plantado debajo podría alcanzar: una docena de consultas por fotograma,
nunca un barrido. `_veiled` recuerda los que están fundidos para devolver la
opacidad a los que deja atrás.

## Pruébalo

Pulsa **F5**. El claro está vacío, pero en cuanto sales de él empiezan a aparecer
matas, troncos caídos y algún árbol suelto en la llanura. Cruza el vado hacia el
norte: el bosque se va espesando a medida que entras, con frondosos, pinos y robles
que se mecen cada uno a su ritmo. Los troncos te paran, pero cabes entre dos
árboles. Ponte detrás de uno: la copa se vuelve medio transparente y te ves
debajo; al salir recupera su color.

Al este, la cantera está llena de rocas. Y si vas lejos y vuelves, todo está donde
lo dejaste: no se guardó nada, el mundo lo volvió a calcular igual.
