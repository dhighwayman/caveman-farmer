# 21. Urko y la carpintería

En la lección anterior Urko te enseñó el hacha y se fue. Al terminar esta, cuando
te la enseña ves cómo los materiales vuelan de tus manos a las suyas y el hacha
vuelve volando a las tuyas. En ese momento marca dónde quiere su carpintería, la
cámara va a enseñártela y vuelve, y la levantas tú con la tecla de acción como
levantaste tu casa, viendo cómo los materiales que le das se van metiendo en la
obra. Cuando está terminada, Urko vive y trabaja dentro, y en su banco te hace
hachas cuando quieras: la que se te gasta ya no es la última. Al terminarla viene
a darte las gracias, y la primera vez que entras te enseña su taller. Y como ya
hay más de una obra a medias, el inventario gana una pestaña de misiones, y la
que sigues se ve en el HUD.

Los maestros siguientes reutilizarán casi todo lo de esta lección: su obra, su
habitación, su banco y el intercambio.

## La obra de Urko, en la tabla

`scripts/folk.gd` gana dos columnas más para los maestros que tienen edificio:

- `builds`: el edificio que te pedirá ayudar a levantar, un tipo de `House`.
- `site`: dónde, la casilla central del solar. Para Urko,
  `World.VILLAGE[&"carpintería"]`: el mismo solar a cuya puerta ha estado viviendo
  a la intemperie desde la lección anterior.

Y una más para cuando ya la tiene: `works`, su oficio. Cuando su casa está
levantada, el `trabajar` de su rutina deja de ser ir y volver: va a lo suyo, lo
trabaja un rato y vuelve a casa con lo que ha sacado en los brazos. `props` es
en qué trabaja (para Urko, árboles: `Harvestable.TREE`), `chips` lo que salta en
cada golpe (una fila de `Puff`) y `carries` lo que se lleva a casa. Nada de lo
que saca es tuyo: es un pueblo que vive su vida.

Tres frases para él: `thanks`, lo que dice al terminar su casa; `bench`, lo que
dice de su banco la primera vez que entras; y su `tells` ya no dice «ven a
verme» sino «ven a mi carpintería».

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
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words. `meets` is how they introduce
## themselves the first time, over the tool they have come to teach.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` says when a teacher sets off to find you: `&"casa"`, a little
## while after your house is finished.
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
##
## `works` is their trade, plied once that building is up (or, for one who
## builds nothing, once they have taught you): what their routine's `trabajar`
## goes out to do. `props` is what they work at - `Harvestable` kinds, the
## nearest few to the routine's place - or `water` for somewhere to fish, and
## neither for a hunter, who works the open ground; `chips` is what flies off
## each blow (a `Puff` row), `carries` the material they take home (hugged on
## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## Nothing they make is yours: it is a village going about its life.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"],
		"tells": "Vivo junto a la laguna. Algún día te enseñaré lo que sé del agua."},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"meets": "Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.",
		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera.",
		"bench": "Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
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


## What a teacher says when you first talk to them: who they are over the tool,
## and then what it is made of making it. The bill is the tool's own row, so
## the words, the pictures and the price cannot disagree.
static func asking(who: int) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	return [[KINDS[who]["meets"], tool],
		[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)] + Speech.signs(costs) + [&"arrow", tool]]


## What they are about, in words and pictures.
static func telling(who: int) -> Array:
	return [KeyPad.keyed(KINDS[who]["tells"])] + KINDS[who]["says"]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)


## The same walk with what they take home from work in their arms, for the way
## back (`Villager._carry`): a PixelLab state of the same person, walked with the
## same template, in the same rows.
static func laden_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_carry.png" % who)
```
<!-- /código -->

## La carpintería

En `scripts/house.gd`, la carpintería es una fila más de `House.KINDS`:
`WORKSHOP`. Tres fases (`WORKSHOP_STAGES`: armazón, techo y taller), dos dibujos
por fase en `assets/workshop.png`, siete con el solar. Es un cobertizo: tiene
espalda y costados (`SHED_WALLS`, las mismas paredes que la casa menos la de
delante) y no tiene puerta. `SHED_DOOR` es todo el frente abierto, entre los
costados: meterse bajo el techo por cualquier parte es entrar en su habitación. Como PixelLab la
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
## The way into a shed: the whole front of its floor, between the side walls.
## It was only the middle, and a shed you could walk into anywhere under its
## roof without being in its room was a shed with an invisible front wall.
const SHED_DOOR := Rect2(-60.0, 44.0, 120.0, 30.0)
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
## The workshop has no front wall, so its `door` is not a gap in one: it is its
## whole open front, under the roof, and walking in anywhere is going in.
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
```
<!-- /código -->

Los aldeanos sólo tienen dibujado el paseo. En `scripts/villager.gd`,
`reach_out` es el cuerpo que acompaña al brazo: unos pocos píxeles enteros hacia
ti y de vuelta. Lo demás lo dice lo que vuela.

Con eso mismo trabajan. Un viaje de trabajo son tramos (`_job`): de camino
(`GOING`), trabajando (`WORKING`), de vuelta con la carga (`HOMING`) y un
respiro en la puerta (`RESTING`) antes de salir otra vez. `_next`, cuando el
verbo es `trabajar`, llama a `_work`, que avanza un tramo cada vez que se queda
sin camino:

- **`_to_work`** pregunta dónde trabajar (`find_work`, que le da la aldea: una
  casilla al lado de algo de su oficio cerca del sitio de la rutina, y la casilla
  de eso, a la que mirará) y va allí.
- Allí da `BEATS` golpes, uno cada `BEAT` segundos: **`_blow`** se inclina hacia
  lo que trabaja con `reach_out` y hace saltar su `chips`.
- Con el último, **`_carry`** le pone en los brazos lo que lleva, y vuelve a
  casa abrazado a ello. No es un icono flotando delante del pecho (lo fue, y
  parecía exactamente eso), sino otra hoja: `Folk.laden_of` da
  `villager_20_carry.png`, el mismo Urko con un tronco en brazos, que es un
  *estado* de su personaje de PixelLab con su propio paseo. Como PixelLab recorta
  cada hoja a lo que ocupa, `_carry` vuelve a medir los pies como hace `_ready`.
- En casa lanza el icono de lo que traía (`Handover.ICONS`, el del HUD) hacia
  su edificio (`drop_at`), vuelve a su hoja de siempre y descansa `DOOR_PAUSE`
  segundos.

El paseo cargado no es la plantilla `walking-8-frames` de los demás: con ella el
tronco desaparecía de sus brazos en la mitad de las direcciones, igual que al
cavernícola se le caía la herramienta del lado de allá, y por eso su paseo
tampoco es la plantilla. Es una animación `v3` («keeps
hugging the log against his chest... the log never leaves his arms») de nueve
fotogramas, de los que `pixellab.py` se queda con los ocho primeros
(`--frames 8`), porque la hoja de un aldeano tiene ocho columnas:

```bash
python3 tools/pixellab.py art_src/pixellab/urko48_carry carry_v3 villager_20_carry.png --frames 8 \
    east south-east south south-west west north-west north north-east
```

Los demás tendrán la suya cuando tengan oficio: Tarsa una piedra, Ameka dos
peces, Bruk un haz de hierbas, Ruma leña y Dako una pierna de carne.

`follow` sabe ahora si ya tiene oficio (`working`): sin él, o sin `trade`, un
`trabajar` sigue siendo la ronda de dos de la lección 18.

Y `voice` da su bocadillo a quien quiera saber si está hablando (`busy`): el
paseo por el taller lo necesitará.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const BLOCKED := 1.5

## How far, in pixels, and how quickly they lean in to hand something over.
const LEAN := 4.0
const LEAN_TIME := 0.18


const STOP_PAUSE := Vector2(2.0, 5.0)

## Their trade (`Folk.KINDS`' `works`), and the three things about it only the
## village can answer: where to work, given the routine's place - `[stand,
## face]`, or empty for anywhere there - whether a cell is still something of
## their trade, and where what they bring home goes.
var trade := {}
var find_work := Callable()
var works_at := Callable()
var drop_at := Vector2.ZERO

## How far a trip to work has got, how many blows it has left, the cell they
## work at, and the fisherwoman's rod.
var _job := IDLE
var _beats := 0
var _facing_cell := Vector2i.ZERO
## Where they meant to stand to work, and how many spots they have set out for
## and found no work at since they last did any.
var _work_from := Vector2i.ZERO
var _tries := 0
## How many of those before they give up on work until the next part of the day.
const TRIES := 3
## How far they stroll round the place instead.
const STROLL := 2

## The legs of a trip to work: not on one, on the way out, at it, on the way
## home with a load, and the breather at the door before setting out again.
const IDLE := 0
const GOING := 1
const WORKING := 2
const HOMING := 3
const RESTING := 4

## How many blows a load takes and how long each is, and how long they stop at
## the door between trips.
const BEATS := 5
const BEAT := 0.9
const DOOR_PAUSE := 2.5
## The rows facing away from the camera, where what they hold is behind them.
const AWAY := [Player.NORTH_WEST, Player.NORTH, Player.NORTH_EAST]


## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. `working` is whether they have a trade to ply yet - until then a trip
## to work is a walk there and back, a round of two.
func follow(plan: Dictionary, working: bool) -> void:
	_carry(false)
	_job = IDLE
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_tries = 0
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar" and not (working and not trade.is_empty()):
		_does = "ronda"
		_stops.assign([home, plan["at"]])
	match _does:
		"ronda":
			_head_to(_stops[0])
		"trabajar":
			_to_work()
		_:
			go(plan["at"], plan["reach"])
			_does = plan["does"]


## What to do next, standing where the last thing left them.
func _next() -> void:
	match _does:
		"pasear":
			_pick()
		"ronda":
			_round()
		"trabajar":
			_work()
		"corro":
			look_at_cell(_looks_at)
		"dormir":
			_indoors(true)
		_:
			_rest = rest_max


func _round() -> void:
	...


## A trip to work, one leg at a time.
func _work() -> void:
	match _job:
		GOING:
			if not _at_work():
				_to_work()
				return
			_tries = 0
			_face(Player.heading_of(Vector2(_facing_cell - _cell)))
			_job = WORKING
			_beats = BEATS
			_rest = BEAT
		WORKING:
			if _beats > 0 and not _at_work():
				# Gone from under them: off to the next, as if they had not set out.
				_job = IDLE
				_rest = BEAT
				return
			if _beats > 0:
				_beats -= 1
				_blow(_beats == 0)
				_rest = BEAT
				return
			_carry(true)
			_job = HOMING
			_head_to(home)
		HOMING:
			_face(Player.NORTH)
			if visible and is_inside_tree():
				Handover.throw(get_parent(), Handover.ICONS[trade["carries"]], position,
					drop_at - Handover.HANDS)
			_carry(false)
			_job = RESTING
			_rest = DOOR_PAUSE
		_:
			_to_work()


## Out to work: to a spot beside something of their trade near the routine's
## place, or to the place itself if there is nothing there.
func _to_work() -> void:
	var place: Vector2i = _stops[0] if not _stops.is_empty() else anchor
	var spot: Array = find_work.call(place) if find_work.is_valid() else []
	if (spot.is_empty() and _aims()) or _tries >= TRIES:
		# Nothing of their trade left near, or none they can get to: no blows
		# at thin air, a stroll round the place instead.
		go(place, STROLL)
		return
	_tries += 1
	if spot.is_empty():
		spot = [place, place + Vector2i(randi_range(-1, 1), 1)]
	_work_from = spot[0]
	_facing_cell = spot[1]
	_job = GOING
	_head_to(spot[0])


## Whether their work is at a thing - a rock, a tree, water - rather than
## anywhere, like the hunter's.
func _aims() -> bool:
	return trade.has("props") or trade.has("water")


## Whether they are where they set out to stand and what they came for is still
## there in front of them. A path can end short (`DETOUR`), and you may have
## picked the rock clean on their way.
func _at_work() -> bool:
	return not _aims() or not works_at.is_valid() \
		or (_cell == _work_from and works_at.call(_facing_cell))


## One blow at the work: they lean into it and something flies off it.
func _blow(last: bool) -> void:
	var at := Grid.cell_to_world(_facing_cell)
	reach_out(at)
	var chips: int = trade.get("chips", Puff.NONE)
	if chips != Puff.NONE and (last or chips != Puff.SPLASH):
		var puff := Puff.of(chips)
		puff.position = at + Vector2(0.0, Puff.BASE * 0.5 if chips == Puff.SPLASH else 0.0)
		get_parent().add_child(puff)


## Picks up what the work gave, or puts it down: home they walk hugging it, on a
## sheet of their own (`Folk.laden_of`) - a log in Urko's arms, not a picture of
## one floating at his chest, which is what it was and what it looked like. The
## feet are measured again as in `_ready`, because PixelLab cut the laden walk
## to its own box.
func _carry(on: bool) -> void:
	if not _sprite:
		return
	_sprite.texture = Folk.laden_of(who) if on and trade.has("carries") else Folk.sheet_of(who)
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0


## Sends them somewhere for the next part of the day, to wander `stray` cells
## round it once they get there. Walked, cell by cell, along a path found now; if
## there is none they stay where they are, which is better than walking into the
## river.
func go(to: Vector2i, stray: int) -> void:
	_indoors(false)
	_carry(false)
	_job = IDLE
	_does = "pasear" if stray > 0 else "quieto"
	anchor = to
	reach = stray
	_path = _find(_cell, to)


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


## Their balloon, for a spotlight to leave lit with them under it.
func voice() -> Speech:
	return _speech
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
theme_type_variation = &"CloseButton"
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
		if person.asleep():
			continue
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

Y el oficio. `works(who)` dice si alguien trabaja ya: quien construye, cuando su
casa está levantada (`HOUSED`); quien no, cuando te ha enseñado. `stream`, `send`
y `send_home` se lo pasan a `follow`. `_spawn` le da a cada uno su `trade`, su
`find_work` (que es `_work_spot` con su número atado) y su `drop_at`, el centro
de su obra. `_work_spot` mira las casillas hasta `WORK_LOOKS` alrededor del
sitio de la rutina buscando lo de su oficio, con `kind_at` (lo que hay ahora en
una casilla, que le da `main.gd`: un árbol que has talado no es un árbol), junto
a una casilla libre donde ponerse; de las cuatro más cercanas elige una al azar,
para que no sea siempre el mismo árbol.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
const FETCH_NEAR := 24.0
## How far round the routine's place someone looks for something of their trade
## to work at, in cells.
const WORK_LOOKS := 5


var open: Callable
## What stands on a cell now (`main.gd`'s `_prop_kind`), for finding a tree that
## has not been felled to work at.
var kind_at: Callable


## The people whose homes are in the live square, and nobody else.
##
## The one streamer that does not sweep the square looking for what belongs in
## it: the table says where every person in the world lives, so "who is near?"
## is one comparison per person rather than two and a half thousand cell
## lookups. They are let go the way the props are, and they come back where
## their routine has them rather than where they had wandered to - a pop nobody
## sees, because the live square reaches well past the edge of the screen.
func stream(live: Rect2i) -> void:
	for who: int in folk.keys():
		if not live.has_point(Grid.world_to_cell(folk[who].position)):
			tracks.forget(folk[who])
			folk[who].queue_free()
			folk.erase(who)
	# Where they are is where their routine has them for this part of the day,
	# not where they live: somebody who spends the afternoon at the hearth is
	# met at the hearth, already there, however long ago the afternoon began.
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		# A teacher is nowhere until they have come to you.
		if Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING:
			continue
		var plan: Dictionary = _spot_of(who, phase)
		if folk.has(who) or not live.has_point(plan["at"]):
			continue
		var person := _spawn(who, Grid.cell_to_world(plan["at"]), room_for)
		folk[who] = person
		person.follow(plan, works(who))


## A new part of the day: everybody in sight sets off for where their routine
## says they spend it. The ones out of sight are not moved at all - they are
## simply met at the new place when they next come into view.
func send(phase: int) -> void:
	for who: int in folk:
		if state(who) == Folk.COMING:
			continue
		folk[who].follow(_spot_of(who, phase), works(who))


## Sends somebody home to their routine, wherever they are.
func send_home(who: int) -> void:
	var person: Villager = folk.get(who)
	if person:
		person.follow(Routine.at(who, clock.moment()[1]), works(who))


## Whether somebody plies their trade yet: once their building is up, or, for
## one who builds nothing, once they have taught you.
func works(who: int) -> bool:
	if Folk.KINDS[who].has("builds"):
		return state(who) >= Folk.HOUSED
	return not Folk.KINDS[who].has("teaches") or state(who) >= Folk.TAUGHT


func _spot_of(who: int, phase: int) -> Dictionary:
	...


## Where to stand to work, near `place`: beside one of the nearest few things
## of their trade, picked at random so it is not always the same tree - `[stand,
## face]` - or empty if there is nothing of it there.
func _work_spot(place: Vector2i, who: int) -> Array:
	var found := []
	for y in range(-WORK_LOOKS, WORK_LOOKS + 1):
		for x in range(-WORK_LOOKS, WORK_LOOKS + 1):
			var cell := place + Vector2i(x, y)
			if not _works_at(cell, who):
				continue
			for side: Vector2i in World.SIDES:
				if open.call(cell + side):
					found.append([cell + side, cell])
					break
	if found.is_empty():
		return []
	found.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0].distance_squared_to(place) < b[0].distance_squared_to(place))
	return found[randi() % mini(found.size(), 4)]


## Whether `cell` is something of `who`'s trade to work at: water for a fisher,
## one of their `props` for the rest - still, since a rock you picked clean is
## gone from under the blows of someone who set out for it.
func _works_at(cell: Vector2i, who: int) -> bool:
	var trade: Dictionary = Folk.KINDS[who]["works"]
	return kind_at.call(cell) in trade.get("props", [])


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
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person
```
<!-- /código -->

## main.gd: el estado y las conexiones

Ahora `main.gd`, por partes.

`_bench` es el banco; `_sites` el edificio de cada maestro (maestro → `House`);
`_maker` quién tiene el banco abierto. En `_ready` el banco se conecta a
`_on_craft_requested`, la aldea recibe `kind_at` (`_prop_kind`), y el inventario
avisa de qué misión quieres seguir (lo verás más abajo).

<!-- código: scripts/main.gd _bench _sites _maker _ready -->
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


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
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
	_player.add_child(_says)
	# What he says out loud the first time.
	_thought.use_voice(_says)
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
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_refresh_craft()
	_wake()
```
<!-- /código -->

En `_process`, dentro de una habitación se ilumina al anfitrión cuando lo tienes
delante.

<!-- código: scripts/main.gd _process -->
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
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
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
```
<!-- /código -->

Al entrar en un edificio, si es de un maestro que ya vive en él (`HOUSED`), se
le recibe en su sitio de la habitación, y al salir se le despide. Y la primera
vez, te enseña el sitio (`_show_round`, más abajo).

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
		_thought.think(&"dentro")
	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
		_show_round(building, who)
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

`_talk` usa `_handing` también para el saludo, para que mientras la mano está
arriba no se pueda hacer nada más. Y gana dos casos, antes de los de la lección
anterior:

1. Si su edificio se está levantando: dice que aún le falta y señala hacia allí
   (una casa, una flecha y un solar). Lo que le falta lo pide el propio edificio.
2. Si ya te ha enseñado y estás en su taller (es tu `host`), o no tiene taller:
   abre su banco.

<!-- código: scripts/main.gd _talk -->
**`scripts/main.gd`** (cambios)

```gdscript
## The action key on a person: they turn to you, wave, and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		_handing = true
		await get_tree().create_timer(Villager.GREETING).timeout
		_handing = false
		if not is_instance_valid(person):
			return
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([["Mi %s aún está a medias. Acércate al sitio: el cartel de la obra te dice lo que le falta." % site.row()["name"],
			&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if row.has("teaches") and state >= Folk.TAUGHT \
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([Folk.telling(who)])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(who))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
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
	person.say([["Toma, es para ti. Desde hoy el oficio también es tuyo. Si un día se te rompe, vuelve a verme.",
		Toolkit.KINDS[kind]["sign"]]])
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
actualizan al aterrizar, no antes. `_handing` y `still`, de la lección 17, le
dejan quieto mientras tanto. Luego Urko dice «Toma, para ti» con el hacha, y
`_show_site`, el paseo de cámara de la lección 17, va al solar nuevo, que late y
pide: un solar recién marcado es un sitio que todavía no has mirado. Por último
`_ask_for_a_house` le pide en palabras que le ayudes a levantar su carpintería,
con una casa, una flecha y un solar, y Urko se va a esperar junto a él. Un maestro sin edificio vuelve a su rutina como antes.

Entre cada `await` se comprueba `is_instance_valid(person)`: si te alejas
mientras habla, la aldea puede haberlo soltado.

<!-- código: scripts/main.gd _exchange _found_site _ask_for_a_house -->
**`scripts/main.gd`** (cambios)

```gdscript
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


func _show_hearth() -> void:
	...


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
	person.say([["Y ahora, un favor: ayúdame a levantar mi %s, allí. Sin un techo, un oficio no aguanta un invierno."
		% House.KINDS[Folk.KINDS[who]["builds"]]["name"], &"house", &"arrow", &"plot"]])
	person.go(Folk.KINDS[who]["home"], 1)
```
<!-- /código -->

Cuando el último golpe de `_raise` termina un edificio de un maestro, `_housed`
lo deja en `HOUSED`, y viene a darte las gracias. Esté donde esté, la aldea lo
trae (`Village.come_to`, de la lección anterior) a `THANK_FROM` de ti: andando si
está cerca, o entrando por el borde de la pantalla si no. Mientras viene, cada
`COME_CHECK` segundos mira si sigues donde estabas; si te has ido, va adonde
estés ahora, durante `COME_FOR` segundos como mucho. Cuando llega, te mira, dice
su `thanks` con su `says` debajo y vuelve a su rutina (`send_home`). Si entras en
una casa mientras tanto, lo deja.

La primera vez que entras en el taller de un maestro, `_show_round` te lo
enseña: espera `ROUND_LEAD` segundos (a que pase el parpadeo de la puerta), y el
maestro se vuelve hacia ti y dice su `bench` con la herramienta debajo: aquí te
la hace cuando la necesites. Cada paso comprueba que sigues dentro, porque puedes
salir a medias. «La primera vez» no es una fila de `Thought.HINTS`, pero se
cuenta igual: `Thought.first(id)` apunta un nombre (aquí `dentro_` más el tipo de
edificio) como ya pasado, devuelve si era la primera vez y se guarda con los
pensamientos.

`_raise` cambia también en otra cosa: los materiales que le diste a la obra se
ven entrar en ella. Antes de echar a andar, `_pieces` convierte el precio de la
fase en una lista con una entrada por pieza (tres troncos son tres entradas), y
en cada golpe `_use`, que va más abajo con el resto, lanza su parte de esa lista
desde sus manos al centro del suelo con `Handover`. El reparto es por cuentas
enteras (`done * pieces.size() / works`), así que entre todos los golpes salen
todas las piezas, ni una más.

<!-- código: scripts/main.gd THANK_FROM COME_FOR COME_CHECK ROUND_LEAD _housed _show_round _raise -->
**`scripts/main.gd`** (cambios)

```gdscript
const HEARTH_LEAD := 1.5
## Where somebody whose building you just finished comes to stand to thank
## you, from your cell; how long they keep trying to reach you, and how often
## they look up to see where you went.
const THANK_FROM := Vector2i(2, 1)
const COME_FOR := 30.0
const COME_CHECK := 0.5
## How long after you walk into a teacher's room they start showing you round:
## the blink has to have cleared first.
const ROUND_LEAD := 0.6


func _ask_for_a_house(who: int, person: Villager) -> void:
	...


## Their house is up: they move in, and say what they are about now that they
## have somewhere to be it.
func _housed(who: int) -> void:
	_village.lessons[who] = Folk.HOUSED
	# They come over to say thank you, wherever they were: following him if he
	# walks off meanwhile, for as long as `COME_FOR` lasts.
	# Stood as near as they could get to where he was is near enough; only if
	# he has gone somewhere else since do they set off again.
	var toward := _player_cell() + THANK_FROM
	var person := _village.come_to(who, toward)
	var waited := 0.0
	while waited < COME_FOR:
		await get_tree().create_timer(COME_CHECK).timeout
		waited += COME_CHECK
		if not is_instance_valid(person) or _indoors:
			return
		if not person.settled():
			continue
		if _player_cell() + THANK_FROM == toward:
			break
		toward = _player_cell() + THANK_FROM
		person.go(toward, 0)
	if not is_instance_valid(person) or _indoors:
		return
	person.look_at_cell(_player_cell())
	person.say([[Folk.KINDS[who]["thanks"]] + Folk.KINDS[who]["says"]])
	await person.finished_speaking
	_village.send_home(who)


## The first time in a teacher's finished building, they show you round it:
## what talking to them at their bench is for. It checks he is still in the
## room first, because he can walk out before they start.
func _show_round(building: House, who: int) -> void:
	if not _thought.first(StringName("dentro_%d" % building.kind)):
		return
	var row: Dictionary = Folk.KINDS[who]
	await get_tree().create_timer(ROUND_LEAD).timeout
	var host := _village.host
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	host.look_at_cell(_player_cell())
	host.say([[KeyPad.keyed(row["bench"]), Toolkit.KINDS[row["teaches"]]["sign"]]])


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
	if site == _house and site.finished():
		_thought.think(&"casa_hecha")
		_send_for_neighbours()
```
<!-- /código -->

`first` va en `scripts/thought.gd`, junto a `think`:

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
func learn(id: StringName) -> Array:
	...


## Whether this is the first time for something that is not a line of the
## table - a room shown round, say - and marks it, so it is saved with the
## thoughts and happens once ever like them.
func first(id: StringName) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true
```
<!-- /código -->

## Misiones

Con dos obras a medias, tu casa y la carpintería, lo que pide cada una lo dice
ella misma, pero sólo cuando estás cerca. Hace falta una lista que llevar
encima.

`_missions` en `main.gd` la calcula cada vez, sin guardar nada: un edificio
marcado y sin terminar es una misión, la tuya primero. Cada una es un
diccionario: `title` («Mi casa», o «Carpintería de Urko»), `step` (la fase en que
va), `needs` (por cada material que le falta a esa fase, su icono, su nombre,
cuánto tienes contando bolsa y almacenes, y cuánto pide), `at` (dónde está, para
los mapas de la lección 28), `id` (el tipo de edificio) y `tracked` (si es la que
sigues). La que sigues es la que elegiste (`_tracking`) mientras exista; si no,
la última marcada, que es la que te acaban de pedir. `_tracked_mission` la saca de
la lista.

`_refresh_craft` le pasa la lista al inventario y la que sigues al HUD, y
`_show_stock` vuelve a enseñarla en el HUD cada vez que cambia lo que llevas,
porque lo que llevas es lo que una misión cuenta. `_tracking` no se guarda: una
partida cargada sigue la de siempre.

<!-- código: scripts/main.gd _tracking _refresh_craft _tracked_mission _missions _show_stock -->
**`scripts/main.gd`** (cambios)

```gdscript
var _hearth_due := false
## The mission followed on the maps: a building's kind, or -1 for the default
## (`_tracked_mission`). Not saved: a loaded game follows the default again.
var _tracking := -1


## The corner's count of a material, from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.carried[resource], Bag.CARRY)
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		missions)
	_hud.show_mission(_tracked_mission(missions))


## The mission on the maps: the one chosen, while it lasts, or else the newest -
## the building most lately staked out, which is the one just asked for.
func _tracked_mission(missions: Array) -> Dictionary:
	for mission: Dictionary in missions:
		if mission["tracked"]:
			return mission
	return {}


## What he is in the middle of, for the inventory: every building staked out
## and not finished, yours first - what it is, the stage it is on, and what that
## stage still wants against what you have of it, bag and stores. `id` is the
## building's kind, and `tracked` whether it is the one on the maps.
func _missions() -> Array:
	var out := []
	var stock := _bag.stock()
	var open := _all.filter(func(building: House) -> bool: return not building.finished())
	var follow := -1
	for building: House in open:
		if building.kind == _tracking:
			follow = _tracking
	if follow < 0 and not open.is_empty():
		follow = open[-1].kind
	for building: House in open:
		var who := _owner_of(building)
		var title := "Mi casa" if who < 0 else "%s de %s" % [
			building.row()["name"].capitalize(), Folk.KINDS[who]["name"]]
		var stages := building.stages()
		var step := "Fase %d de %d: %s" % [building.next_stage() + 1, stages.size(),
			stages[building.next_stage()]["name"].to_lower()]
		var needs := []
		var wanted := building.needs()
		for resource: StringName in wanted:
			needs.append({"icon": Handover.ICONS[resource], "name": Bag.NAMES[resource],
				"have": stock.get(resource, 0), "want": wanted[resource]})
		if needs.is_empty():
			step += " - lista para construir"
		out.append({"id": building.kind, "title": title, "step": step, "needs": needs,
			"tracked": building.kind == follow,
			"at": building.position + House.PLAN.get_center()})
	return out
```
<!-- /código -->

El inventario (`scripts/craft_menu.gd`) gana dos pestañas, **Mochila** y
**Misiones**, que se cambian con el ratón o con `Tab`. Las dos se hacen por
código: `_build_missions` mete en un `ScrollContainer` una columna vacía
(`_missions`) y la coloca justo después de las columnas de siempre, y
`_build_tabs` pone encima dos botones de un mismo `ButtonGroup`, sin foco, para
que «Cerrar» se quede con el teclado. `_turn_to` enseña una página y esconde la
otra; la de misiones toma el tamaño que tenía la mochila, para que la ventana no
salte, y la pestaña abierta se pinta en el dorado de los títulos, porque el tema
apenas distingue un botón pulsado. `Tab` se atiende en `_input`, antes que la
interfaz, porque `Tab` es también lo que mueve el foco. Y `open` vuelve siempre a la mochila
(`_turn_to(0)`), se cerrara en la página que se cerrara: el inventario se abre
para mirar lo que tienes.

`_show_missions` las vuelve a montar desde cero en cada `show_state`: son pocas y
cambian de fase en fase. Por cada una, el título en dorado, «Seguir» (o «En el
HUD», si es la que sigues), la fase, y una línea por material con su icono y
«tengo/pide», en verde cuando ya basta. «Seguir» emite `mission_tracked` con su
`id`.

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The inventory: who you are, what you carry, and what you are in the middle
## of - two tabs, `Mochila` and `Misiones`, switched with the mouse or `Tab`.
## What a building still wants it says itself, in a balloon over it, but only
## while you are near it; the missions tab is the list you take with you, and
## the one you follow (`mission_tracked`) is marked on the maps.
##
## One screen rather than two, because a character sheet and an inventory answer
## the same question — what have I got. Making things is not here: tools are made
## by the people who know how, on their own bench (`Bench`). It stops the world
## while it is open, like the quit dialog, and for the same reason: reading a
## list is not something to do while the day turns.

signal tool_picked(kind: int)
## Which mission to follow on the maps: its `id`.
signal mission_tracked(id: int)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
}
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close
@onready var _columns: Control = $Center/Panel/Box/Columns

## A mission: a title, the step it is on, and a line per thing it still wants - its icon, how many of it you have and how many it wants, green
## once you have enough. A mission is `main.gd`'s to work out (`_missions`);
## this only lays it out, so a mission wanting something other than materials
## is a line with a different icon and nothing new here.
const DONE := Color(0.62, 0.86, 0.45)
const STEP := Color(0.72, 0.66, 0.55)
const TITLE := Color(1.00, 0.86, 0.55)
var _missions: VBoxContainer
## The two pages and their tabs.
var _pages: Array[Control] = []
var _tabs: Array[Button] = []
var _page := 0

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	_build_missions()
	_build_tabs()


## `Tab` turns the page. In `_input`, before the GUI, because `Tab` is also
## what moves keyboard focus, and here it should not.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_TAB:
		_turn_to((_page + 1) % _pages.size())
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Always on the bag, whichever page it was closed on: the inventory is
	# opened to look at what you have.
	_turn_to(0)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, missions := []) -> void:
	_show_missions(missions)
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)


func _build_missions() -> void:
	_missions = VBoxContainer.new()
	_missions.add_theme_constant_override("separation", 4)
	_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The scroll clips at its edge, and a button flush against it loses the
	# right side of its frame.
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", 6)
	inset.add_child(_missions)
	scroll.add_child(inset)
	scroll.visible = false
	_columns.get_parent().add_child(scroll)
	_columns.get_parent().move_child(scroll, _columns.get_index() + 1)
	_pages = [_columns, scroll]


## The tabs, under the title: one button a page, one of them pressed. They
## never take the keyboard, so `Cerrar` keeps it.
func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for name in ["Mochila", "Misiones"]:
		var tab := Button.new()
		tab.text = name
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size.x = 90.0
		tab.pressed.connect(_turn_to.bind(_tabs.size()))
		row.add_child(tab)
		_tabs.append(tab)
	_columns.get_parent().add_child(row)
	_columns.get_parent().move_child(row, _columns.get_index())
	_turn_to(0)


## Shows a page. The missions page takes the bag page's size, measured while
## it was up, so the window does not jump from one to the other.
func _turn_to(page: int) -> void:
	if _pages[0].visible and _columns.size != Vector2.ZERO:
		_pages[1].custom_minimum_size = _columns.size
	_page = page
	for i in _pages.size():
		_pages[i].visible = i == page
		# The theme draws a pressed button barely apart from the others, so the
		# open tab says so in the titles' gold.
		if i == page:
			_tabs[i].add_theme_color_override("font_color", TITLE)
			_tabs[i].add_theme_color_override("font_pressed_color", TITLE)
		else:
			_tabs[i].remove_theme_color_override("font_color")
			_tabs[i].remove_theme_color_override("font_pressed_color")
	_tabs[page].button_pressed = true


## Lays the missions out again from scratch: there are a handful, and they
## change a stage at a time.
func _show_missions(missions: Array) -> void:
	for child in _missions.get_children():
		child.queue_free()
	if missions.is_empty():
		_missions.add_child(_label("Nada pendiente.", STEP))
	for mission: Dictionary in missions:
		if mission != missions[0]:
			var gap := Control.new()
			gap.custom_minimum_size.y = 6.0
			_missions.add_child(gap)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var title := _label(mission["title"], TITLE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		if mission["tracked"]:
			head.add_child(_label("En el HUD", DONE))
		else:
			var follow := Button.new()
			follow.text = "Seguir"
			follow.pressed.connect(mission_tracked.emit.bind(mission["id"]))
			head.add_child(follow)
		_missions.add_child(head)
		_missions.add_child(_label(mission["step"], STEP))
		for need: Dictionary in mission["needs"]:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 4)
			var icon := TextureRect.new()
			icon.texture = need["icon"]
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			line.add_child(icon)
			var enough: bool = need["have"] >= need["want"]
			var count := _label("%d/%d %s" % [mini(need["have"], need["want"]), need["want"],
				need["name"]], DONE if enough else Color.WHITE)
			count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(count)
			_missions.add_child(line)


func _label(text: String, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", colour)
	return label
```
<!-- /código -->

El HUD (`scripts/hud.gd`) enseña la que sigues debajo de la barra de energía:
`_mission` es una columna hecha en `_ready` y metida en `Panel/Box` (`_box`), y
`show_mission` la rehace sólo si la misión ha cambiado: el título y, en una
fila, cada material con su icono y su cuenta, verde cuando basta, o «Lista para
construir» si ya no falta nada.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _fade: ColorRect = $Fade
@onready var _box: VBoxContainer = $Panel/Box


var _short_tween: Tween

## The mission followed, under the energy bar: its title, and what it still
## wants in a row, icon and count. Built in code, because how many there are is
## the mission's to say.
var _mission: VBoxContainer
var _shown_mission := {}
```

**`scripts/hud.gd`** (cambios)

```gdscript
func _ready() -> void:
	_mission = VBoxContainer.new()
	_mission.add_theme_constant_override("separation", 2)
	_mission.hide()
	_box.add_child(_mission)
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)


func show_tools(tools: Dictionary, held: int) -> void:
	...


## The mission being followed (`main.gd`'s `_missions` row), or nothing. A
## count that is enough goes green, like on the missions page.
func show_mission(mission: Dictionary) -> void:
	if mission == _shown_mission:
		return
	_shown_mission = mission
	for child in _mission.get_children():
		child.queue_free()
	_mission.visible = not mission.is_empty()
	if mission.is_empty():
		return
	var title := Label.new()
	title.text = mission["title"]
	title.add_theme_color_override("font_color", Color(1.00, 0.86, 0.55))
	_mission.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if mission["needs"].is_empty():
		var ready := Label.new()
		ready.text = "Lista para construir"
		ready.add_theme_color_override("font_color", Color(0.62, 0.86, 0.45))
		row.add_child(ready)
	for need: Dictionary in mission["needs"]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 3)
		var icon := TextureRect.new()
		icon.texture = need["icon"]
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pair.add_child(icon)
		var count := Label.new()
		count.text = "%d/%d" % [mini(need["have"], need["want"]), need["want"]]
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if need["have"] >= need["want"]:
			count.add_theme_color_override("font_color", Color(0.62, 0.86, 0.45))
		pair.add_child(count)
		row.add_child(pair)
	_mission.add_child(row)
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
func _build(site: House) -> void:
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
		return
	# Everything is there: the work itself, if there is the strength for it.
	var stage: Dictionary = site.stages()[site.next_stage()]
	if not _has_energy(stage["energy"]):
		return
	_spend(stage["energy"])
	_sound.play(&"construir")
	site.ask(false)
	_refresh_craft()
	_raise(site)


func _send_for_neighbours() -> void:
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


func _missions() -> Array:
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

Pulsa **F5** y haz como en la lección anterior: termina tu casa, espera a que
venga Urko y habla con él. Con un tronco y dos piedras en la bolsa,
háblale otra vez: extiendes los brazos, los materiales vuelan hasta él, se
inclina y el hacha vuelve volando; sólo entonces aparece en el hueco `2`. Dibuja
el hacha, la cámara se va a un solar nuevo a la derecha de tu casa, que late y pide,
y vuelve. Urko dibuja una casa y se va a esperar allí.

Levanta la carpintería con **E** a su lado, fase a fase. Si le das parte de lo
que pide, extiendes los brazos y los troncos vuelan hasta el solar; cuando lo
tiene todo, al rodearla para levantar la fase, en cada golpe ves salir de tus
manos su parte de los materiales hacia el centro de la obra. Mientras tanto,
abre el inventario (`I`) y pasa a «Misiones» con `Tab`: tu casa no está, porque
ya la terminaste, y la carpintería dice en qué fase va y cuánto tienes de lo que
pide; debajo de la barra de energía se ve lo mismo. Al terminarla, Urko viene
hasta ti y te da las gracias. A partir de entonces, por la mañana, búscalo en
la arboleda al norte de su carpintería: va a un árbol, da unos golpes con
astillas, y vuelve a casa con un tronco en los brazos, que lanza a su obra antes
de salir otra vez. Entra por delante, bajo el techo: Urko está en su
banco, se vuelve y te dice que ahí te hace hachas. Háblale: se abre su banco con el hacha, su precio y «Crear», apagado si
te falta algo o si tu hacha está nueva. Con el hacha gastada y los materiales,
pulsa «Crear»: el banco se cierra y ves el intercambio otra vez.
