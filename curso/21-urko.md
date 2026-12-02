# 21. Urko y la carpintería

En la lección anterior Urko te enseñó el hacha y se fue. Al terminar esta, cuando
te la enseña ves cómo los materiales vuelan de tus manos a las suyas y el hacha
vuelve volando a las tuyas. En ese momento marca dónde quiere su carpintería, la
cámara va a enseñártela y vuelve, y la levantas tú con la tecla de acción como
levantaste tu casa, viendo cómo los materiales que le das se van metiendo en la
obra. Cuando está terminada, Urko vive y trabaja dentro, y en su banco te hace
hachas cuando quieras: la que se te gasta ya no es la última.

Los maestros siguientes reutilizarán casi todo lo de esta lección: su obra, su
habitación, su banco y el intercambio.

## La obra de Urko, en la tabla

`scripts/folk.gd` gana dos columnas más para los maestros que tienen edificio:

- `builds`: el edificio que te pedirá ayudar a levantar, un tipo de `House`.
- `site`: dónde, la casilla central del solar. Para Urko,
  `World.VILLAGE[&"carpintería"]`: el mismo solar a cuya puerta ha estado viviendo
  a la intemperie desde la lección anterior.

Y dos fases más tras `TAUGHT`: `BUILDING` (su casa se está levantando) y
`HOUSED` (ya vive en ella). Siguen en orden, así que «ya me ha enseñado» sigue
siendo `>= TAUGHT`.

<!-- código: scripts/folk.gd -->
**`scripts/folk.gd`**

```gdscript
class_name Folk
extends RefCounted

## The people who live here, one row each.
##
## The tenth table, and it follows the same rule as the other nine: a person is
## a row, not a branch. A villager's *number* is also its sheet - villager 7 is
## `assets/villager_07.png` - which is the same correspondence a tool's number
## has with its place in the quick bar, so there is nothing to keep in sync
## between this table and a directory listing.
##
## There are six rows, every one of them a teacher, and that is on purpose:
## the sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. Eighteen more
## are written out below, waiting, because the one column that had to be
## *measured* is already right in them.
##
## `home` is that column. A cell picked off the map by eye is a cell that turns
## out to be in the river, or inside a tree, or on top of a neighbour: each of
## the cells below was searched outwards from where the person was wanted until
## `World` agreed it was somewhere a person can stand, nothing is growing on it,
## and no one else is already there. They are written down rather than searched
## for at load because the answer cannot change while the world's numbers do not
## - which is the same bargain `World.FORDS` makes.
##
## `roam` is how far from home they will wander, and it is a column because it
## is genuinely different per person rather than a constant somebody would have
## to remember to special-case: a child does not leave the village, a hunter
## covers ground.
##
## `focus` is what they are for, and it is the one column nothing reads yet
## beyond the colour of the band they wear. The roles come later; this is where
## they will hang, and it is already what decided who lives where.
##
## Waiting on their art, with the cells already measured. Ten of them live
## within half a minute's walk of where you wake up and ten are out where their
## trade is - the quarry, the deep forest, the marsh - which is the split to
## keep as they come back: a village you can see all of at once is a village
## with nothing behind it.
##
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
##	3: {"name": "Dorn", "home": Vector2i(72, 84), "focus": &"madera", "roam": 4},
##	4: {"name": "Enna", "home": Vector2i(104, 164), "focus": &"campo", "roam": 5},
##	5: {"name": "Fesk", "home": Vector2i(98, 170), "focus": &"", "roam": 3},
##	6: {"name": "Gala", "home": Vector2i(101, 167), "focus": &"fuego", "roam": 2},
##	7: {"name": "Hurn", "home": Vector2i(112, 132), "focus": &"caza", "roam": 8},
##	8: {"name": "Ika", "home": Vector2i(96, 166), "focus": &"cuero", "roam": 4},
##	9: {"name": "Juno", "home": Vector2i(60, 72), "focus": &"madera", "roam": 5},
##	10: {"name": "Kesh", "home": Vector2i(103, 172), "focus": &"", "roam": 3},
##	11: {"name": "Lira", "home": Vector2i(175, 75), "focus": &"piedra", "roam": 5},
##	12: {"name": "Mok", "home": Vector2i(94, 170), "focus": &"cuero", "roam": 2},
##	13: {"name": "Nara", "home": Vector2i(106, 169), "focus": &"campo", "roam": 5},
##	14: {"name": "Odro", "home": Vector2i(99, 163), "focus": &"fuego", "roam": 3},
##	15: {"name": "Pila", "home": Vector2i(212, 159), "focus": &"hierbas", "roam": 6},
##	16: {"name": "Quel", "home": Vector2i(120, 150), "focus": &"caza", "roam": 8},
##	17: {"name": "Rhea", "home": Vector2i(93, 165), "focus": &"hierbas", "roam": 3},
##	18: {"name": "Suna", "home": Vector2i(100, 174), "focus": &"", "roam": 3},
##	19: {"name": "Turok", "home": Vector2i(207, 149), "focus": &"pesca", "roam": 4},
##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`), because nobody has words yet -
## what they are about, more or less.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` says when a teacher sets off to find you: `&"cama"`, the morning
## after your first night in your own bed.
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"]},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"cama"},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who lives by the pond.
const FISHER := 0

## The old man who lives at the edge of the clearing. Twenty, past the numbers
## kept for those waiting on their art, so his sheet (`villager_20.png`) takes
## nobody's.
const ELDER := 20

## How far a lesson has got, per teacher. Nothing at all is "not yet": they have
## not come. `COMING` is on the way to you, `ASKING` has told you what they want,
## `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered, so "has taught" is `>= TAUGHT`.
const COMING := 0
const ASKING := 1
const TAUGHT := 2
const BUILDING := 3
const HOUSED := 4


## What a teacher draws when you first talk to them: the tool, and then what it
## is made of making it. The bill is the tool's own row, so the pictures and the
## price cannot disagree.
static func asking(kind: int) -> Array:
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	return [[tool], Speech.signs(Toolkit.KINDS[kind]["costs"]) + [&"arrow", tool]]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```
<!-- /código -->

## La carpintería

En `scripts/house.gd`, la carpintería es una fila más de `House.KINDS`:
`WORKSHOP`. Tres fases (`WORKSHOP_STAGES`: armazón, techo y taller), dos dibujos
por fase en `assets/workshop.png`, siete con el solar. Es un cobertizo: tiene
espalda y costados (`SHED_WALLS`, las mismas paredes que la casa menos la de
delante) y no tiene puerta. `SHED_DOOR` es el centro de la parte delantera
abierta, bajo el techo: entrar ahí es entrar en su habitación. Como PixelLab la
dibujó en el mismo lienzo que la casa, se rodea y se construye exactamente igual.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
const SMOKE := Color(0.86, 0.85, 0.82)

## The workshop: three stages, two pictures each, so seven pictures with its plot
## (`workshop.png`). The frame first - posts, beams and the low back and side
## walls, which is when it starts to stop you - then the roof, then what makes
## it a carpenter's. No front wall and no door in one: the front is open, and
## walking in under the roof is going into its room (`Interior`), where Urko
## works. It stands on the same floor and is walked round the same
## way as the house, because PixelLab drew it on the house's own canvas.
const WORKSHOP_STAGES := [
	{"name": "Armazón", "costs": {&"wood": 12}, "energy": 12,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
	{"name": "Taller", "costs": {&"wood": 8, &"stone": 4}, "energy": 8,
		"acts": Player.PLANT, "chips": Puff.WOOD},
]

## A shed's walls: the house's back and sides (`WALLED_IN`), and no front.
const SHED_WALLS := [WALLED_IN[0], WALLED_IN[1], WALLED_IN[2]]
## The way into a shed: the front middle of its floor.
const SHED_DOOR := Rect2(-24.0, 44.0, 48.0, 30.0)
```

**`scripts/house.gd`** (cambios)

```gdscript
const HOME := 0
const WORKSHOP := 1
```

**`scripts/house.gd`** (cambios)

```gdscript
## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere.
##
## The workshop has no front wall, so its `door` is not a gap in one: it is the
## middle of the open front, under the roof, where walking in is going in.
## `OUTSIDE` is where he comes out of both.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null},
}
```
<!-- /código -->

Su habitación es otra fila de `Interior.ROOMS`, con su dibujo
(`assets/interior/carpentry.png`) y los pies de sus muebles: el banco, el
caballete, el tocón de partir y la pila de troncos. La columna nueva es
`master`, el sitio donde está quien trabaja ahí; la choza no tiene (`ZERO`) y la
carpintería no tiene hogar (`INF`). `master_spot` lo da en coordenadas del
mundo.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"master": Vector2(128, 96), "hearth": Vector2.INF},
}


func leaving(at: Vector2) -> bool:
	...


## Where whoever works here stands, in the world.
func master_spot() -> Vector2:
	return position + ROOMS[kind]["master"]
```
<!-- /código -->

## Dar y recibir

Pagar a un maestro, como en la lección anterior, son números que bajan en una
esquina y una herramienta que aparece en la barra: cierto, e invisible. Ahora el
intercambio se ve donde ocurre.

En `scripts/player.gd`, `GIVE` es la acción de los dos brazos extendidos con las
palmas hacia arriba: lo que hace al dar materiales y al recibir una herramienta,
porque a este tamaño las dos cosas son el mismo dibujo. Ocupa el número 10, el
hueco que dejamos en la lección 17. `still` le quita las teclas un momento,
mientras el juego le enseña algo: se queda quieto respirando.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
## The eleven actions: three bare-handed, five with a tool in his hands, and
## three that are not blows at all. Tilling came late and so is near the end:
## breaking ground used to borrow the crouch from sowing, which is a man pushing
## in a seed with his thumb, and the hoe is a tool you swing. Straining is him
## bent double with a full load, wiping his brow: what reaching for one more
## log does when he cannot carry another. Giving is both arms held out, palms
## up: what he does handing materials over and taking a tool back, because at
## this size the two are the same picture. Waking is last, and is the sleeping
## played backwards, so it is the one with no rows of its own.
const SWING := 0


const STRAIN := 9
const GIVE := 10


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
	GIVE: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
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


func _unhandled_input(event: InputEvent) -> void:
	if walking_to() or still:
		return
	if event.is_action_pressed("gather"):
		gather_requested.emit()
```
<!-- /código -->

Los aldeanos sólo tienen dibujado el paseo. En `scripts/villager.gd`,
`reach_out` es el cuerpo que acompaña al brazo: unos pocos píxeles enteros hacia
ti y de vuelta. Lo demás lo dice lo que vuela.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const BLOCKED := 1.5

## How far, in pixels, and how quickly they lean in to hand something over.
const LEAN := 4.0
const LEAN_TIME := 0.18


func highlight(on: bool) -> void:
	...


## Leans towards a point and back: handing something over. Villagers have only
## their walk drawn, so the giving is the body going with the arm, a few whole
## pixels there and back, and the thing itself (`Handover`) says the rest.
func reach_out(toward: Vector2) -> void:
	var lean := ((toward - position).normalized() * LEAN).round()
	var tween := create_tween()
	tween.tween_property(_sprite, "position", lean, LEAN_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_sprite, "position", Vector2.ZERO, LEAN_TIME).set_trans(Tween.TRANS_SINE)
```
<!-- /código -->

Crea `scripts/handover.gd`. Un `Handover` es una cosa que cambia de manos: un
tronco, una piedra, una herramienta, volando en un arco corto de unas manos a
otras, con el mismo icono que el HUD o la barra, para que lo que vuela sea lo
que verás contado. `pay` lanza un precio entero pieza a pieza (como mucho
`MOST` de cada material: pasado un puñado, más no es más) y devuelve la última,
para que quien espera sepa cuándo ha llegado todo.

Lo importante: **no cambia nada**. Cuando algo sale volando, `main.gd` ya ha
hecho las cuentas; esto sólo dice cuándo aterriza. Se dibuja por encima de todo
(`z_index` 90, no relativo), porque está en el aire entre dos personas y no de
pie en ningún sitio.

<!-- código: scripts/handover.gd -->
**`scripts/handover.gd`**

```gdscript
class_name Handover
extends Node2D

## Something changing hands: a log, a stone, a tool, flying in a short arc from
## one pair of hands to another.
##
## Paying a teacher used to be numbers going down in a corner and a tool
## appearing in the quick bar - true, and invisible. This is the same exchange
## played out where it happens: what you pay leaves your hands one piece at a
## time and lands in theirs, and what they made comes back the same way. It
## carries the thing itself - the HUD's own icon for a material, the quick bar's
## for a tool - so what flies is what you will see counted.
##
## It changes nothing: `main.gd` has already done the sums by the time anything
## is thrown, so a game saved mid-flight is whole. It only says when it lands.

signal landed

## The materials as the HUD draws them, so a log in the air is the log in the
## corner.
const ICONS := {
	&"wood": preload("res://assets/ui/icon_wood.png"),
	&"stone": preload("res://assets/ui/icon_stone.png"),
	&"herb": preload("res://assets/ui/icon_herb.png"),
	&"fish": preload("res://assets/ui/icon_fish.png"),
}

## Where the hands are, from the feet: chest height on a 48-pixel figure, where
## `Player.GIVE` holds them out.
const HANDS := Vector2(0.0, -22.0)
## How high it rises over the straight line between the two, at the middle.
const ARC := 16.0
## How long a throw takes, how far apart the pieces of one payment set off, and
## the most pieces of one material that fly - past a handful, more is not more.
const FLIGHT := 0.45
const STAGGER := 0.1
const MOST := 4
## How long after `GIVE` begins his arms are out: the first piece leaves then.
const REACH := 0.3

var texture: Texture2D


## Throws `texture` from one person's feet to another's, `delay` seconds from now.
static func throw(parent: Node, picture: Texture2D, from: Vector2, to: Vector2,
		delay := 0.0) -> Handover:
	var item := Handover.new()
	item.texture = picture
	item.position = from + HANDS
	item.visible = false
	parent.add_child(item)
	item._fly(from + HANDS, to + HANDS, delay)
	return item


## Everything a price is made of, thrown a piece at a time, and the last piece,
## so whoever is waiting knows when it has all arrived (null for nothing).
static func pay(parent: Node, costs: Dictionary, from: Vector2, to: Vector2,
		delay := REACH) -> Handover:
	var last: Handover = null
	for resource: StringName in costs:
		for i in mini(costs[resource], MOST):
			last = throw(parent, ICONS[resource], from, to, delay)
			delay += STAGGER
	return last


func _ready() -> void:
	# Over everything, like a balloon: it is in the air between two people, not
	# standing anywhere for the Y sort to put it behind.
	z_as_relative = false
	z_index = 90


func _fly(from: Vector2, to: Vector2, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	visible = true
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		position = (from.lerp(to, t) + Vector2(0.0, -ARC * 4.0 * t * (1.0 - t))).round(),
		0.0, 1.0, FLIGHT).set_trans(Tween.TRANS_SINE)
	await tween.finished
	landed.emit()
	queue_free()


func _draw() -> void:
	draw_texture(texture, (-texture.get_size() * 0.5).round())
```
<!-- /código -->

## El banco del maestro

Una vez que Urko te ha enseñado, hablarle en su taller abre **su** banco: su
cara, su nombre y una fila por cada cosa que hace, con el precio y lo que te
falta. No es tu inventario con su herramienta en una esquina; tu inventario es
tuyo (`I`) y esto es suyo.

Crea `scripts/bench.gd`. Como el inventario, pausa el árbol y se cierra solo, con
su tecla, `Esc` o la de acción. `open` saca el retrato del propio dibujo del
maestro (el fotograma 0 de la fila sur) y construye las filas por código con
`_build_row`: un `ToolSlot` con `in_bar` a falso (el mismo dibujo que la barra),
el nombre, el precio y un botón «Crear». `show_state` apaga el botón si te falta
algo, o si la que llevas está nueva: renovar una herramienta nueva no es una
elección que merezca la pena.

<!-- código: scripts/bench.gd -->
**`scripts/bench.gd`**

```gdscript
class_name Bench
extends CanvasLayer

## Somebody's bench: what this one person can do for you, and nothing else.
##
## Talking to a teacher who has taught you used to open the workshop screen -
## your portrait, your bag, your seeds - with their tool somewhere in a corner
## of it. That is your inventory, and the teacher was a reason to open it rather
## than the thing on screen. So the two are apart: the inventory is yours (`I`),
## and this is theirs - their face, their name, and a row for each thing they
## make, with its price and what of it you are short.
##
## It stops the world while it is open, like the inventory, and closes itself on
## its own key or `Esc` for the same reason the inventory does: a paused node
## hears nothing, so `main.gd` can open it but not close it.

signal craft_requested(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _portrait: TextureRect = $Center/Panel/Box/Head/Portrait
@onready var _name: Label = $Center/Panel/Box/Head/Name
@onready var _rows_box: VBoxContainer = $Center/Panel/Box/Rows
@onready var _close: Button = $Center/Panel/Box/Footer/Close

## Toolkit kind -> [row, price label, button], for whoever is at the bench now.
var _rows := {}
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("gather") or event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("craft")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


## Opens on `who`'s bench, with what you have (`stock`) and the tools you carry.
func open(who: int, stock: Dictionary, tools: Dictionary) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_name.text = row["name"]
	# Their own drawing, standing and facing you: frame 0 of the south row, on
	# a sheet of eight frames by eight headings.
	var sheet := Folk.sheet_of(who)
	var cell := sheet.get_size() / float(Player.HEADINGS)
	var face := AtlasTexture.new()
	face.atlas = sheet
	face.region = Rect2(Vector2(0.0, Player.SOUTH * cell.y), cell)
	_portrait.texture = face
	for kind: int in _rows:
		_rows[kind][0].queue_free()
	_rows.clear()
	for kind: int in [row["teaches"]]:
		_rows[kind] = _build_row(kind)
	show_state(stock, tools)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	for kind: int in _rows:
		if not _rows[kind][2].disabled:
			_rows[kind][2].grab_focus()
			return
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## What each row costs against what you have. Greyed either because you are
## short, or because the one you carry is already as good as new: making one you
## own renews it, and renewing a new one is not a choice worth having.
func show_state(stock: Dictionary, tools: Dictionary) -> void:
	for kind: int in _rows:
		var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
		var missing := Bag.missing(stock, costs)
		_rows[kind][1].text = Bag.bill(costs) if missing.is_empty() \
			else "%s (%s)" % [Bag.bill(costs), Bag.lacking(missing).to_lower()]
		_rows[kind][2].disabled = not missing.is_empty() \
			or tools.get(kind, 0) >= Toolkit.KINDS[kind]["uses"]


func _build_row(kind: int) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := ToolSlot.new()
	icon.kind = kind
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	title.text = Toolkit.KINDS[kind]["name"]
	var price := Label.new()
	price.modulate = COST_TONE
	text.add_child(title)
	text.add_child(price)
	row.add_child(text)
	var button := Button.new()
	button.text = "Crear"
	button.custom_minimum_size.x = 52.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(craft_requested.emit.bind(kind))
	row.add_child(button)
	_rows_box.add_child(row)
	return [row, price, button]
```
<!-- /código -->

La escena `scenes/bench.tscn`: una `CanvasLayer` **`Bench`** con **Layer** `9`,
**Process → Mode** `Always` y el script, y dentro, como en el inventario, `Dim`
(un `ColorRect` negro al 60%) y `Center` → `Panel` (mínimo 240 de ancho) → `Box`,
con `Head` (un `TextureRect` `Portrait` y una `Label` `Name`), `Rows` (vacío, se
llena por código) y `Footer` con el botón `Close`.

<!-- código: scenes/bench.tscn -->
**`scenes/bench.tscn`**

```ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/bench.gd" id="1_bench"]

[node name="Bench" type="CanvasLayer"]
layer = 9
process_mode = 3
script = ExtResource("1_bench")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Center" type="CenterContainer" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Panel" type="PanelContainer" parent="Center"]
custom_minimum_size = Vector2(240, 0)
layout_mode = 2

[node name="Box" type="VBoxContainer" parent="Center/Panel"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Head" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Portrait" type="TextureRect" parent="Center/Panel/Box/Head"]
layout_mode = 2
stretch_mode = 3

[node name="Name" type="Label" parent="Center/Panel/Box/Head"]
layout_mode = 2
size_flags_vertical = 4

[node name="Rows" type="VBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
alignment = 2

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```
<!-- /código -->

Instancia `bench.tscn` en `scenes/main.tscn`, después de `CraftMenu`.

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]
[ext_resource type="PackedScene" path="res://scenes/bench.tscn" id="15_bench"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Alguien en casa

En `scripts/village.gd`, `host` es quien vive en la habitación en la que
entras. `welcome` lo crea de pie en su sitio, sin pasear y sin dejar huellas (en
una habitación no hay suelo del mundo que pisar), y `dismiss` lo libera al salir.
`ahead(true)`, que dentro de casa siempre devolvía a nadie, ya puede devolverlo.

<!-- código: scripts/village.gd host ahead -->
**`scripts/village.gd`** (cambios)

```gdscript
var folk := {}
## Whoever is at home in the room he is in, for as long as he is.
var host: Villager = null


## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that can only be the host.
func ahead(indoors: bool) -> Villager:
	var facing := player.facing()
	var best: Villager = null
	var nearest := INF
	var people: Array = ([host] if host else []) if indoors else folk.values()
	for person: Villager in people:
		var off := person.position - player.position
		if off.length() > TALK:
			continue
		if off.length() > Grid.TILE_SIZE.x and off.normalized().dot(facing) < Player.AHEAD:
			continue
		if off.length() < nearest:
			nearest = off.length()
			best = person
	return best
```
<!-- /código -->

`welcome` y `dismiss` van justo después de `ahead`.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
func ahead(indoors: bool) -> Villager:
	...


## Somebody at home: stood at `at`, in a room, with nowhere to wander - one
## cell, and nobody else's to share.
func welcome(who: int, at: Vector2) -> void:
	host = _spawn(who, at, func(_cell: Vector2i) -> bool: return true, false)
	host.home = Grid.world_to_cell(at)
	host.anchor = host.home
	host.reach = 0


func dismiss() -> void:
	if host:
		host.queue_free()
		host = null
```
<!-- /código -->

## main.gd: el estado y las conexiones

Ahora `main.gd`, por partes.

`_bench` es el banco; `_sites` el edificio de cada maestro (maestro → `House`);
`_maker` quién tiene el banco abierto. `_handing` y `_showing` dicen que el
juego está enseñando algo en vez de dejarte jugar: una herramienta cambiando de
manos, o la cámara en un solar nuevo. En `_ready` el banco se conecta a
`_on_craft_requested`.

<!-- código: scripts/main.gd _bench _sites _maker _handing _showing _ready -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _bench: Bench = $Bench


var _house: House = null
## The teachers' own buildings, once each has shown you where theirs goes:
## teacher (`Folk` number) -> `House`.
var _sites := {}


var _indoors := false
## Whose bench is open, or was last: who is making for you, or -1.
var _maker := -1


var _building := false
## Whether something is being shown rather than played - a tool changing hands
## (`_exchange`), the camera off at a new site (`_show_site`) - and which site.
var _handing := false
var _showing: House = null


func _ready() -> void:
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
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))
	_streamer.fires = func() -> Array: return _fires.values()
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
	_show_tools()
	_wake()
```
<!-- /código -->

En `_unhandled_input`, mientras se enseña algo no se atiende ninguna tecla. En
`_process`, dentro de una habitación se ilumina al anfitrión cuando lo tienes
delante; fuera, el solar que se está enseñando pide y late aunque estés lejos de
él.

<!-- código: scripts/main.gd _unhandled_input _process -->
**`scripts/main.gd`** (cambios)

```gdscript
func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		if host:
			host.highlight(_village.ahead(true) == host)
		_room.ask(_room.near_hearth(_player.position), RELIGHT)
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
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
		building.ask(shown or not _building and building.near(_player.position))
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
	# A slot and a key per tool: a kind's number is its key.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
```
<!-- /código -->

Al entrar en un edificio, si es de un maestro que ya vive en él (`HOUSED`), se
le recibe en su sitio de la habitación, y al salir se le despide.

<!-- código: scripts/main.gd _go_in _go_out -->
**`scripts/main.gd`** (cambios)

```gdscript
## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in(building: House) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_inside_of = building
	_room = _rooms[building.kind]
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	_player.position = _room.arrival()
	_player.face(Vector2.UP)
	_frame_camera(_room.view())
	if building == _house:
		_thought.think(&"bajo_techo")
	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
	_crossing = false


## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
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
```
<!-- /código -->

`_go_in` necesita saber de quién es un edificio: `_owner_of` lo busca en
`_sites`, o devuelve −1 si es tuyo. Va justo después de `_go_in`.

<!-- código: scripts/main.gd _owner_of -->
**`scripts/main.gd`** (cambios)

```gdscript
func _go_in(building: House) -> void:
	...


## The teacher whose building this is, or -1 for your own.
func _owner_of(building: House) -> int:
	for who: int in _sites:
		if _sites[who] == building:
			return who
	return -1
```
<!-- /código -->

## Hablar con un maestro que construye

`_talk` gana dos casos, antes de los de la lección anterior:

1. Si su edificio se está levantando: señala hacia allí (una casa, una flecha y
   un solar). Lo que le falta lo pide el propio edificio.
2. Si ya te ha enseñado y estás en su taller (es tu `host`), o no tiene taller:
   abre su banco.

<!-- código: scripts/main.gd _talk -->
**`scripts/main.gd`** (cambios)

```gdscript
## The action key on a person: they turn to you and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([[&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if row.has("teaches") and state >= Folk.TAUGHT \
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([row["says"]])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(kind))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)
```
<!-- /código -->

`_learn` sigue haciendo **todo lo que importa a la vez y al principio**, y ahora
eso incluye marcar su solar: si construye, `_found_site` lo deja en `BUILDING` y
pone el edificio en `_sites`. Sólo lo que se cuenta espera a que termine de
hablar. Si el solar se marcara después de las palabras, una partida guardada
mientras habla volvería enseñada pero sin sitio donde construir, y por tanto sin
banco, para siempre.

<!-- código: scripts/main.gd _learn -->
**`scripts/main.gd`** (cambios)

```gdscript
## The lesson itself: the materials change hands, he makes the tool in front of
## you, and it is yours - and so is knowing how.
##
## Everything that matters happens at once, here, before a word is said, and
## that includes staking out their building: only the telling and the walk to it
## wait for them to finish talking. It used to be founded after the words, and a
## game saved while they were still talking came back taught with nowhere to
## build - and so with no bench, ever.
func _learn(who: int, person: Villager, kind: int, costs: Dictionary) -> void:
	_pay(costs)
	_bag.make(kind)
	_village.lessons[who] = Folk.TAUGHT
	var builds: bool = Folk.KINDS[who].has("builds")
	if builds:
		_found_site(who)
	_refresh_craft()
	await _exchange(person, costs, kind)
	if not is_instance_valid(person):
		return
	# The price was the exchange itself; what is left to say is what it was for.
	person.say([[Toolkit.KINDS[kind]["sign"]]])
	await person.finished_speaking
	if not is_instance_valid(person):
		return
	if builds:
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
	else:
		_village.send_home(who)
```
<!-- /código -->

Después viene lo que se ve. `_exchange` le pone de cara, quieto, con los brazos
extendidos (`GIVE`); los materiales vuelan pieza a pieza; cuando llega el último,
Urko se inclina y el hacha vuelve volando a las tuyas. El sonido y la barra se
actualizan al aterrizar, no antes. Luego Urko dibuja el hacha, y `_show_site`
lleva el `offset` de la cámara hasta el solar nuevo en `SHOW_GO` segundos, lo
deja ahí `SHOW_HOLD` mientras late y pide, y vuelve en `SHOW_BACK`: un solar
recién marcado es un sitio que todavía no has mirado. Por último
`_ask_for_a_house` dibuja una casa, una flecha y un solar, y Urko se va a esperar
junto a él. Un maestro sin edificio vuelve a su rutina como antes.

Entre cada `await` se comprueba `is_instance_valid(person)`: si te alejas
mientras habla, la aldea puede haberlo soltado.

<!-- código: scripts/main.gd _exchange SHOW_GO SHOW_HOLD SHOW_BACK _show_site _found_site _ask_for_a_house -->
**`scripts/main.gd`** (cambios)

```gdscript
## How long the camera takes to go over to a new building site, how long it
## stays there, and how long it takes to come back.
const SHOW_GO := 1.2
const SHOW_HOLD := 2.0
const SHOW_BACK := 0.9

const OPENING_OUT := 3.0


func _learn(who: int, person: Villager, kind: int, costs: Dictionary) -> void:
	...


## The exchange, played out (`Handover`): he holds his hands out, what he pays
## flies to them a piece at a time, they lean in with what they made and it
## flies back into his hands. All of it has already happened in the bag; this is
## only the seeing of it, and nothing else starts until it is over.
func _exchange(person: Villager, costs: Dictionary, kind: int) -> void:
	_handing = true
	_player.still = true
	_player.face(person.position - _player.position)
	_player.act(Player.GIVE)
	var paid := Handover.pay(_entities, costs, _player.position, person.position)
	if paid:
		await paid.landed
	if is_instance_valid(person):
		person.reach_out(_player.position)
		var made := Handover.throw(_entities, Toolkit.KINDS[kind]["icon"],
			person.position, _player.position)
		# Hands out again to take it, unless they never went down.
		_player.act(Player.GIVE)
		await made.landed
	_sound.play(&"craftear")
	_show_tools()
	_player.still = false
	_handing = false


## A building just staked out is somewhere you have not looked yet: the camera
## goes over to it, lets it pulse and ask for a moment, and comes back. He stands
## and waits meanwhile, so you are looking at the plot and not at him.
func _show_site(site: House) -> void:
	_handing = true
	_player.still = true
	_showing = site
	var camera: Camera2D = _player.get_node("Camera2D")
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "offset",
		site.position + House.PLAN.get_center() - _player.position, SHOW_GO)
	tween.tween_interval(SHOW_HOLD)
	tween.tween_property(camera, "offset", Vector2.ZERO, SHOW_BACK)
	await tween.finished
	_showing = null
	_player.still = false
	_handing = false


## A teacher's building, staked out where they say - `site` in their row - and
## waiting for you to put it up: the action key beside it, a stage at a time,
## like yours.
func _found_site(who: int) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_village.lessons[who] = Folk.BUILDING
	if not _sites.has(who):
		_sites[who] = _found(row["builds"], row["site"])


## And then they say so: they draw it for you, and go and wait by it.
func _ask_for_a_house(who: int, person: Villager) -> void:
	person.say([[&"house", &"arrow", &"plot"]])
	person.go(Folk.KINDS[who]["home"], 1)
```
<!-- /código -->

Cuando el último golpe de `_raise` termina un edificio de un maestro, `_housed`
lo deja en `HOUSED`: se muda dentro y dice su `says`, ahora que tiene un sitio
donde serlo.

`_raise` cambia también en otra cosa: los materiales que le diste a la obra se
ven entrar en ella. Antes de echar a andar, `_pieces` convierte el precio de la
fase en una lista con una entrada por pieza (tres troncos son tres entradas), y
en cada golpe `_use`, que va más abajo con el resto, lanza su parte de esa lista
desde sus manos al centro del suelo con `Handover`. El reparto es por cuentas
enteras (`done * pieces.size() / works`), así que entre todos los golpes salen
todas las piezas, ni una más.

<!-- código: scripts/main.gd _housed _raise -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ask_for_a_house(who: int, person: Villager) -> void:
	...


## Their house is up: they move in, and say what they are about now that they
## have somewhere to be it.
func _housed(who: int) -> void:
	_village.lessons[who] = Folk.HOUSED
	var person: Villager = _village.folk.get(who)
	if person:
		person.say([Folk.KINDS[who]["says"]])


## Builds the stage that has just been given everything it wanted, by walking round the house and
## working at each side of it: the stage rises a quarter at a time, with every
## blow, and goes up for good when he is back at the door. At the door and not
## where he started, because where he started may be where a wall now stands.
##
## Paid first and built after, like every other job here, so a stage can never
## be half-paid; saving in the middle of it saves it as built (`_save`), because
## the price is already out of your bag.
func _raise(site: House) -> void:
	_building = true
	_site = site
	var stage: Dictionary = site.stages()[site.next_stage()]
	var middle := site.position + House.PLAN.get_center()
	var works := House.ROUND.filter(func(spot: Array) -> bool: return spot[1]).size()
	var done := 0
	var pieces := _pieces(stage["costs"])
	site.hold_open(true)
	for spot: Array in House.ROUND:
		var at: Vector2 = site.position + spot[0]
		_player.walk_to(at, BUILD_HURRY)
		await _player.arrived
		if not spot[1]:
			continue
		_player.face(middle - at)
		_use(pieces, done, works, at, middle)
		_player.act(stage["acts"])
		await _player.action_hit
		_sound.play(ACTION_SOUNDS.get(stage["acts"], &"golpe"))
		var chips := Puff.of(stage["chips"])
		chips.position = at.lerp(middle, 0.35)
		_entities.add_child(chips)
		done += 1
		site.rise(float(done) / works)
	site.hold_open(false)
	site.advance()
	_building = false
	_site = null
	_refresh_craft()
	var who := _owner_of(site)
	if who >= 0 and site.finished():
		_housed(who)
```
<!-- /código -->

## Lo que se le da a una obra, a la vista

En `_build`, darle a una obra parte de lo que pide, pero no todo, era agacharse
y ya está. Ahora es lo mismo que pagar a un maestro: se vuelve hacia el centro
del solar, extiende los brazos (`Player.GIVE`) y cada pieza vuela hasta la obra
(`Handover.pay`). Cuando no falta nada, no vuela nada aquí: las piezas se verán
entrar en la obra golpe a golpe, en `_raise`. `_pieces` y `_use` van justo
debajo de `_raise`.

## Hacer herramientas

Por último, el banco. `_open_bench` lo abre con lo que tienes. Al pulsar
«Crear», `_on_craft_requested` **vuelve a comprobar** que ese maestro enseña
esa herramienta y que te alcanza, en vez de fiarse del botón apagado: el banco
decide qué dibujar, esto decide qué pasa. Paga,
hace la herramienta (`Bag.make`: una que ya llevas vuelve como nueva), cierra el
banco y deja que lo veas cambiar de manos con el mismo `_exchange`.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The action key at a building that still has something to put up: it hands
## over what the next stage wants, and once nothing is missing, puts it up.
## Returns whether there was one at hand - close enough for it to be asking,
## because a house you can finish from across the field is a menu entry, not a
## place.
func _build() -> bool:
	# Yours, or a teacher's once they have shown you where.
	var site: House = null
	for building: House in _all:
		if not building.finished() and building.near(_player.position):
			site = building
			break
	if not site:
		return false
	# Whatever it still wants that you have goes onto it first - the bag, then
	# the stores - so a stage can want more than a bag holds, and a full store
	# is a stage built in one go.
	var handed := {}
	var wanted := site.needs()
	for resource: StringName in wanted:
		var amount := _bag.take_out(resource, wanted[resource])
		if amount > 0:
			site.give(resource, amount)
			_show_stock(resource)
			handed[resource] = amount
	var missing := site.needs()
	if not missing.is_empty():
		if not handed.is_empty():
			# Seen going over, the way paying a teacher is: hands out, and each
			# piece flies to the building that asked for it.
			var middle := site.position + House.PLAN.get_center()
			_player.face(middle - _player.position)
			_player.act(Player.GIVE)
			Handover.pay(_entities, handed, _player.position, middle)
			_sound.play(&"recoger")
			site.ask(true)
		else:
			_hud.deny_materials(missing)
		return true
	# Everything is there: the work itself, if there is the strength for it.
	var stage: Dictionary = site.stages()[site.next_stage()]
	if not _has_energy(stage["energy"]):
		return true
	_spend(stage["energy"])
	_sound.play(&"construir")
	site.ask(false)
	_refresh_craft()
	_raise(site)
	return true


func _raise(site: House) -> void:
	...


## What a stage was paid with, one entry per piece: what he works into it.
func _pieces(costs: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for resource: StringName in costs:
		for i in costs[resource]:
			out.append(resource)
	return out


## Blow `done` of `works` uses up its share of the pieces: each flies from his
## hands into the middle of the floor (`Handover`) as he swings, so the materials
## you handed the building are seen going into it rather than just gone.
func _use(pieces: Array[StringName], done: int, works: int, at: Vector2, spot: Vector2) -> void:
	var first := done * pieces.size() / works
	var last := (done + 1) * pieces.size() / works
	for n in range(first, last):
		Handover.throw(_entities, Handover.ICONS[pieces[n]], at, spot - Handover.HANDS,
			(n - first) * Handover.STAGGER)


func _wear(kind: int) -> void:
	...


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if _maker < 0 or Folk.KINDS[_maker]["teaches"] != kind \
			or not _bag.can_pay(Toolkit.KINDS[kind]["costs"]):
		return
	_pay(Toolkit.KINDS[kind]["costs"])
	# One you already carry comes back as good as new, and a first one goes
	# straight into empty hands, ready to use (`Bag.make`).
	_bag.make(kind)
	_refresh_craft()
	# Made by somebody, so handed over by them: the screen closes on it and you
	# watch it change hands.
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		_exchange(maker, Toolkit.KINDS[kind]["costs"], kind)
	else:
		_sound.play(&"craftear")
		_show_tools()


func _refresh_craft() -> void:
	...


## Opens `who`'s bench: what they make, and nothing of yours but what it costs.
## A tool is made with the one who knows how - the axe at Urko's bench, the rod
## with Ameka - so there is no making anything from the inventory.
func _open_bench(who: int) -> void:
	_maker = who
	_bench.open(who, _bag.stock(), _bag.tools)
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y haz como en la lección anterior: termina tu casa, duerme dentro,
sal por la mañana y habla con Urko. Con un tronco y dos piedras en la bolsa,
háblale otra vez: extiendes los brazos, los materiales vuelan hasta él, se
inclina y el hacha vuelve volando; sólo entonces aparece en el hueco `2`. Dibuja
el hacha, la cámara se va a un solar nuevo a la derecha de tu casa, que late y pide,
y vuelve. Urko dibuja una casa y se va a esperar allí.

Levanta la carpintería con **E** a su lado, fase a fase. Si le das parte de lo
que pide, extiendes los brazos y los troncos vuelan hasta el solar; cuando lo
tiene todo, al rodearla para levantar la fase, en cada golpe ves salir de tus
manos su parte de los materiales hacia el centro de la obra. Al
terminarla, Urko dice lo suyo. Entra por delante, bajo el techo: Urko está en su
banco. Háblale: se abre su banco con el hacha, su precio y «Crear», apagado si
te falta algo o si tu hacha está nueva. Con el hacha gastada y los materiales,
pulsa «Crear»: el banco se cierra y ves el intercambio otra vez.
