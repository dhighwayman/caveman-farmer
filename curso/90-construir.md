# 90. Construir con gestos propios

Hasta ahora, levantar una casa usaba gestos prestados: el suelo era el de
sembrar, las paredes el golpe con los puños y el tejado el de agacharse a
recoger. Visto desde lejos, más que construir parecía que estaba quitando
malas hierbas alrededor del solar.

Ahora cada tipo de etapa tiene su propio gesto:

- **El suelo** (`LAY`): se agacha con una piedra plana en las manos, la pone
  en el suelo y la aprieta con las palmas.
- **Las paredes, armazones y postes** (`POUND`): agarra un mazo de piedra con
  las dos manos, se lo sube al hombro y golpea hacia abajo, como quien clava
  un poste.
- **El tejado** (`THATCH`): levanta un haz de paja por encima de la cabeza y
  lo empuja hacia arriba.

## Las animaciones

Son tres animaciones v3 del cavernícola en PixelLab (`build_floor`,
`build_wall` y `build_roof`), de nueve fotogramas en los ocho rumbos. Se
añaden a mano a la exportación local `caveman48`: hay que copiar sus carpetas
y sus entradas de `metadata.json`, sin descargarla de nuevo, porque esa
exportación tiene arreglos hechos a mano. Luego se rehace la hoja de
acciones con las tres al final:

```bash
python3 tools/pixellab.py actions art_src/pixellab/caveman48 player_actions.png \
    raises,bends,crouches,chop_tool,mine_tool,grip_cast,kneels,grip_wait,hoe_tool,strain,offer,throw,build_floor,build_wall,build_roof \
    east south-east south south-west west north-west north north-east
```

Al alzar los brazos, el mazo y la paja ocupan más espacio, así que la celda
pasa de 64x54 a 66x66. Lo demás no cambia: cada fila se apoya en su propia
base, así que el offset sigue siendo `(0, -21)`, y las 96 filas de antes
quedan exactamente igual, solo con más margen. En `player.tscn`, `Actions`
pasa a tener `vframes = 120`.

## Tres acciones más

`Player` gana tres acciones con los números 12, 13 y 14, que son sus bloques
de la hoja. Despertarse pasa al 15: es la única acción que no tiene filas
propias (usa las de dormir, al revés), así que puede ir en cualquier número.
`lands` es el fotograma en que la piedra queda apretada, el mazo da contra el
poste o la paja llega arriba, que es cuando saltan las astillas.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
const THROW := 11
## Building, a gesture a kind of stage (`House.STAGES`' `acts`): kneeling to
## set a flat stone down for a floor, pounding a post in with a stone mallet
## for walls and frames, and pushing a bundle of straw up overhead for a roof.
## They used to borrow sowing, the bare-handed blow and the gathering bend,
## and a house going up looked like a man weeding round it.
const LAY := 12
const POUND := 13
const THATCH := 14
```

**`scripts/player.gd`** (cambios)

```gdscript
## Getting up off the ground on the first morning. It has no rows of its own:
## see `plays`.
const WAKE := 15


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
## repeating those would have him put it down and pick it up again; and it holds
## its last frame after the bite, while the fish comes up on the line. Lying down to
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
	WAIT: {"fps": 6.0, "from": 3, "loops": 3, "holds": 4,
		"lands": FRAMES, "then": -1},
	TILL: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	STRAIN: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	GIVE: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	THROW: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},
	LAY: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	POUND: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 7, "then": -1},
	THATCH: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	WAKE: {"fps": 6.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1, "plays": REST, "backwards": true, "lead": 9},
}
```
<!-- /código -->

## Cada etapa, su gesto

En `House`, cada etapa que se hacía agachado pasa a `LAY`, cada una de golpe
a `POUND` y cada una de recoger a `THATCH`. `_raise` no cambia: ya hacía lo
que la etapa dice en `acts`.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
##
## `acts` is the gesture he works it with and `chips` what flies off each time -
## stones are set down kneeling, logs are pounded in with a mallet, and thatch
## is pushed up overhead - so that walking round the plot raising a stage looks
## like the stage it is.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10,
		"acts": Player.LAY, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12,
		"acts": Player.THATCH, "chips": Puff.LEAVES},
]


## The workshop: three stages, two pictures each, so seven pictures with its plot
## (`workshop.png`). The frame first - posts, beams and the low back and side
## walls, which is when it starts to stop you - then the roof, then what makes
## it a carpenter's. No front wall and no door in one: the front is open, and
## walking in under the roof is going into its room (`Interior`), where Urko works
## and the wood is kept. It stands on the same floor and is walked round the same
## way as the house, because PixelLab drew it on the house's own canvas.
const WORKSHOP_STAGES := [
	{"name": "Armazón", "costs": {&"wood": 12}, "energy": 12,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 4}, "energy": 10,
		"acts": Player.THATCH, "chips": Puff.LEAVES},
	{"name": "Taller", "costs": {&"wood": 8, &"stone": 4}, "energy": 8,
		"acts": Player.LAY, "chips": Puff.WOOD},
]


## Tarsa's stoneyard: dry-stone walls first, then a roof of stone slabs on
## posts, then the stone worktable, the mallet and chisels, and a stack of cut
## blocks - a store as much as a workshop. Mostly stone, as it should be.
const STONEYARD_STAGES := [
	{"name": "Muros", "costs": {&"stone": 12, &"wood": 2}, "energy": 12,
		"acts": Player.LAY, "chips": Puff.STONE},
	{"name": "Techo", "costs": {&"stone": 6, &"wood": 6}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Taller", "costs": {&"stone": 10, &"wood": 2}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.STONE},
]


## The three stores the later teachers want, a picture a stage (`blows` 1): the
## first teachers' buildings have two pictures a stage, and these three - asked
## for when every picture was ten of PixelLab's generations - have the footing,
## the frame and the finished thing. Bruk's granary on its stilts, where the
## seed is kept; Ameka's fishing hut with its drying racks; the hunter's
## smokehouse, hung with meat. All three are built of what the land gives -
## wood, stone and thatch - and never of what you hunt or catch: that is what
## they are for, not what they are made of.
const GRANARY_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 2}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 6, &"herb": 6}, "energy": 10,
		"acts": Player.LAY, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.THATCH, "chips": Puff.LEAVES},
]


const FISHERY_STAGES := [
	{"name": "Postes", "costs": {&"wood": 8}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Armazón", "costs": {&"wood": 8, &"herb": 2}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.THATCH, "chips": Puff.LEAVES},
]


const SMOKEHOUSE_STAGES := [
	{"name": "Postes", "costs": {&"wood": 10}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Armazón", "costs": {&"wood": 8, &"stone": 2}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 2}, "energy": 10,
		"acts": Player.THATCH, "chips": Puff.LEAVES},
]


## The cantina: the cook's kitchen and the pots for what you grow. It stands on
## the house's floor and has the house's walls and door - PixelLab drew it as a
## state of the finished house - but they are of stone, and a stone chimney
## goes up through its thatch: a picture a stage (`cantina.png`), the floor
## being the house's own.
const CANTINA_STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 4}, "energy": 10,
		"acts": Player.LAY, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 12, &"stone": 2}, "energy": 12,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 10,
		"acts": Player.THATCH, "chips": Puff.LEAVES},
]


## Ruma's workshop, where the inventor makes what is not a tool: a hut on
## stilts like the granary, a picture a stage.
const INVENTOR_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 4}, "energy": 10,
		"acts": Player.POUND, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 8, &"herb": 6}, "energy": 10,
		"acts": Player.LAY, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 4}, "energy": 10,
		"acts": Player.THATCH, "chips": Puff.LEAVES},
]
```
<!-- /código -->

El tejado suena a recoger; el suelo y las paredes, a golpe.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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
	Player.THATCH: &"recoger",
}
```
<!-- /código -->

## Pruébalo

Junta lo que pide el suelo de tu casa y pulsa la E junto al solar: verás al
cavernícola rodear la parcela agachándose a poner cada piedra. Con las
paredes da mazazos, y con el tejado sube la paja.
