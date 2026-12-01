# 19. Hablar con dibujos

Ameka ya pasea, pero no se le puede decir nada. Al terminar esta lección, si te
pones delante de ella se ilumina, igual que se ilumina un árbol que puedes
talar, y al pulsar la tecla de acción (`gather`, E) se vuelve hacia ti y te
contesta con un bocadillo de pictogramas sobre la cabeza.

Nadie en este juego tiene palabras todavía. Lo que la gente dice se dibuja con
los mismos pictogramas en que él piensa (`Bubble.GLYPHS`), en el bocadillo de
`Speech` con el que la casa y las hogueras ya piden lo que les falta. La
diferencia con un pensamiento es dónde está: el pensamiento es suyo y va arriba
de la pantalla; esto es de otro, y cuelga sobre la cabeza de quien habla y anda
con él.

## Qué dice cada uno

Una columna más en la tabla de la gente: `says`, una fila de pictogramas. Ameka
enseña una caña (`rod`): más o menos, de lo que va su vida. `folk.gd` es corto y
sale entero; sustitúyelo.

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
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"]},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who lives by the pond.
const FISHER := 0

## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```
<!-- /código -->

## Quién tienes delante

En `scripts/village.gd`, `ahead` contesta a quién le hablaría la tecla de
acción: el más cercano de los que están a menos de `TALK` píxeles (de pies a
pies) y más o menos delante del jugador. «Más o menos delante» es lo mismo que
usa `_target` para los objetos: el producto escalar con la dirección en que
mira contra `Player.AHEAD`. Alguien pegado a ti, a menos de una casilla, cuenta
aunque esté a tu lado, porque a esa distancia la dirección apenas significa
nada. `TALK` es un poco más que el alcance de un objeto, porque a una persona no
te subes encima.

Dentro de una habitación no hay nadie todavía (en tu choza sólo vives tú), y por
eso `ahead(true)` devuelve siempre `null` por ahora.

Recuerda que en un bloque de cambios lo nuevo va justo después de lo que tiene
encima en el bloque.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
const VillagerScene := preload("res://scenes/villager.tscn")

## How close you have to be to somebody to talk to them with the action key, in
## pixels from feet to feet: arm's reach and a bit, a little more than a prop's,
## because a person is not something you stand on.
const TALK := 64.0


func send(phase: int) -> void:
	...


## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that is nobody yet: nobody lives in his hut but him.
func ahead(indoors: bool) -> Villager:
	var facing := player.facing()
	var best: Villager = null
	var nearest := INF
	var people: Array = [] if indoors else folk.values()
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

## Que el aldeano pueda hablar

`scripts/villager.gd` gana un `Speech` hijo, creado en `_ready`, y dos
funciones:

- `highlight` aclara el dibujo mientras la tecla de acción le hablaría. Se llama
  igual que la de los objetos a propósito: `main.gd` guarda en `_lit` lo que está
  iluminado y le llama `highlight` sin preguntar qué es.
- `say` le pasa al bocadillo varias filas de pictogramas; `Speech` las enseña una
  tras otra, cada una el tiempo que se tarda en leerla.

La señal `finished_speaking` reenvía la de `Speech` para que quien escucha sepa
cuándo ha terminado. Todavía no la usa nadie; la usará el primer maestro.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const FOOTFALLS := [2, 6]

## They have finished saying what they were saying (`say`).
signal finished_speaking


@onready var _sprite: Sprite2D = $Walk
var _speech: Speech


func _ready() -> void:
	_sprite.texture = Folk.sheet_of(who)
	# Feet on the node. Measured from the sheet rather than written in the scene,
	# because PixelLab cuts each person's cell to what they reach - a broad man is
	# a taller cell than a slight woman - and the cell's bottom edge is the floor.
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_cell = Grid.world_to_cell(position)
	if reach == 0 and anchor == Vector2i.ZERO:
		anchor = home
		reach = Folk.KINDS[who]["roam"]
	_rest = randf_range(rest_min, rest_max)
	# Staggered on purpose: without it every villager in a village starts its
	# first step on the same frame and the place looks mechanical for as long as
	# it takes them to drift apart.
	_walk_time = randf() * _sprite.hframes
	_face(Player.SOUTH)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)


func _pick() -> void:
	...


## Brightens them while the action key would talk to them, the way a prop is lit
## when it would work it.
func highlight(on: bool) -> void:
	_sprite.modulate = Color(1.3, 1.3, 1.25) if on else Color.WHITE


## Says these rows of pictures over their head, one after another.
func say(lines: Array) -> void:
	_speech.say(lines)
```
<!-- /código -->

## Iluminar y hablar en main.gd

`_aim` es la función que ilumina lo que tienes delante. Ahora pregunta primero a
la aldea: si hay alguien delante, se ilumina esa persona y no el objeto.

<!-- código: scripts/main.gd _aim -->
**`scripts/main.gd`** (cambios)

```gdscript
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
	var prop: Harvestable = _streamer.props.get(_target(cell))
	var person := _village.ahead(false)
	if person:
		aim = person
	elif prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)
```
<!-- /código -->

`_talk` es la conversación entera, por ahora: él se vuelve hacia la persona, la
persona se vuelve hacia su casilla (`look_at_cell`, que además la deja quieta un
rato para que no se vaya andando en mitad de la frase) y dice su fila de
`says`.

En `_on_gather_requested`, la persona gana a todo lo que hay en el suelo: no te
agachas a coger una piedra mientras alguien te habla. Y dentro de una habitación,
`_act_indoors` también pregunta primero por la persona, antes que por el hogar.
Hoy no hay nadie dentro, pero dentro de dos lecciones lo habrá.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _live() -> Rect2i:
	...


# --------------------------------------------------------------------------
# People
# --------------------------------------------------------------------------

## The action key on a person: they turn to you and say their piece, in
## pictures.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	person.say([Folk.KINDS[person.who]["says"]])


func _on_gather_requested() -> void:
	if _indoors:
		_act_indoors()
		return
	# Somebody in front of you: the key is for them. Before anything on the
	# ground, because you would not pick a pebble up while somebody is talking
	# to you.
	var person := _village.ahead(false)
	if person:
		_talk(person)
		return
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it.
	if _build():
		return
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot: beside a burning fire, the key lies you
		# down to sleep - which is why sleeping needed no key of its own.
		if _fire_near(cell):
			_sleep()
		return

	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != cell:
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full(recipe["gives"]):
		return
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _streamer.props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))


## The action key in a room: whoever works here, if you are facing them, or
## the hearth.
func _act_indoors() -> void:
	var person := _village.ahead(true)
	if person:
		_talk(person)
		return
	# At the hearth: cold, the key lights it; burning, in your own room, you
	# lie down beside it - the same rule as outside, a fire to sleep by.
	if _room.at_hearth(_player.position):
		if not _room.lit:
			_light_hearth()
		elif _room.kind == House.HOME:
			_sleep()
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y ve a buscar a Ameka (cerca de su casa por la mañana, junto a la
hoguera por la tarde). Al ponerte delante de ella, a un par de pasos, se
ilumina; si te das la vuelta, se apaga. Pulsa **E**: se gira hacia ti y sobre su
cabeza aparece un bocadillo de piedra con una caña. Ponte delante de ella con un
árbol al lado: la tecla le habla a ella y no tala el árbol.
