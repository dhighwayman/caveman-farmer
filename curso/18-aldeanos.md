# 18. Aldeanos

Hasta ahora el cavernícola estaba solo. Al terminar esta lección hay alguien más
en el mundo: Ameka, la pescadora, que vive en el pueblo junto al claro, pasea,
se sienta junto al fuego al atardecer y se va a dormir a casa al anochecer. Lo
que hace a cada hora no está en el código sino en un fichero de texto en español
que puedes editar a mano. Choca con ella como con un árbol, y los dos dejáis huellas en el suelo que
se borran solas.

Son cinco piezas, y cada una tiene un trabajo:

| Pieza | Qué hace |
| --- | --- |
| `Folk` | la tabla de la gente: quién es cada uno y dónde vive |
| `Routine` | lee los ficheros de `data/` y dice dónde debe estar cada uno a cada hora |
| `Villager` | un cuerpo que anda casilla a casilla |
| `Tracks` | las huellas |
| `Village` | trae a la gente cuando te acercas, se la lleva cuando te alejas y la manda a su sitio cuando cambia la hora |

## La tabla de la gente

Crea `scripts/folk.gd`. Es otra tabla de las del juego: una persona es una fila,
no una rama del código. Y como con las herramientas o los cultivos, el número de
una persona es también su dibujo: la persona 0 se dibuja con
`assets/villager_00.png`. `sheet_of` construye la ruta a partir del número en
vez de guardarla en una columna, porque una columna que siempre es el número con
un prefijo es una columna que puede acabar diciendo otra cosa.

La cabecera ya describe la tabla del juego terminado, con seis maestros y
dieciocho personas más esperando su dibujo. De momento tiene una fila:

- `home` es su casa, una casilla. Las casas no se buscan al cargar: se buscaron
  una vez, a mano, hasta dar con una casilla donde `World` dice que se puede
  estar de pie, donde no crece nada y donde no vive nadie más, y se escribieron.
  La de Ameka es el sitio de su choza en el pueblo (`World.VILLAGE`) más
  `DOORSTEP`, tres casillas por delante.
- `roam` es cuánto se aleja de casa al pasear. Es una columna y no una constante
  porque de verdad cambia de una persona a otra: un niño no sale del pueblo, un
  cazador recorre mucho terreno.
- `focus` es a qué se dedica. Todavía no lo lee nadie.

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
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4},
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

## Las rutinas, en texto

Todas las demás tablas del juego son constantes de un script, porque quien las
cambia es quien escribe el código. Las rutinas no: son la vida del pueblo, y las
escribe y reescribe alguien que está pensando en Ameka bajando al río a mediodía,
no en GDScript. Por eso son dos ficheros de texto en español.

Crea la carpeta `data/` en la raíz del proyecto y dentro `lugares.txt`, que da
nombre a casillas del mundo. De momento hay dos: `hoguera`, dos pasos al sur del
fuego del claro para no pisarlo, y `fuego`, el fuego mismo, para sentarse en corro
a su alrededor:

<!-- código: data/lugares.txt -->
**`data/lugares.txt`**

```text
# Lugares con nombre para las rutinas de los aldeanos.
#
# Una línea por lugar: un nombre sin espacios y una casilla x,y del mundo.
# Lo que va detrás de # no cuenta.
#
# Las rutinas entienden además «casa», que es la casa de cada aldeano, y una
# casilla escrita tal cual, como 96,126. Donde despiertas es 89,178, y la
# hoguera del claro está en 90,178.

hoguera      90,180     # dos pasos al sur del fuego, para no pisarlo
fuego        90,178     # el fuego mismo: para un corro a su alrededor
```
<!-- /código -->

Y dentro de `data/rutinas/`, un fichero por persona con su nombre en minúsculas
y sin tildes. Cada línea es un momento del reloj (`Clock.PHASES`), un lugar y qué
hace allí. Un momento que no aparece sigue haciendo lo del anterior, dando la
vuelta al reloj, así que la rutina sólo dice cuándo cambia algo. El lugar puede
ser `casa`, un nombre de `lugares.txt` o una casilla escrita como `x,y`, y una
**ronda** nombra varios seguidos con `>`: `casa>hoguera` es ir a la hoguera,
pararse un rato, volver a casa, pararse, y otra vez. La cabecera de `ameka.txt`
explica también `trabajar`, que de momento es una ronda entre su casa y el sitio
y que cobrará sentido cuando los maestros tengan casa y oficio (lección 21). Y dos
verbos para el final del día: `corro`, sentarse alrededor de un sitio mirando al
centro, y `dormir`, irse a casa y desaparecer dentro hasta el siguiente momento.
Ameka pasea por su casa desde el amanecer, al atardecer se sienta en corro
alrededor del fuego y al anochecer se va a dormir.

<!-- código: data/rutinas/ameka.txt -->
**`data/rutinas/ameka.txt`**

```text
# La rutina de Ameka: adónde va en cada momento del día y qué hace allí.
#
#     Momento:   lugar   qué-hace
#
# Los momentos son los del reloj: Amanecer, Mediodía, Tarde, Atardecer,
# Anochecer, Noche, Medianoche, Madrugada (da igual mayúsculas o tildes).
# Un momento que no aparece sigue con lo del anterior.
#
# El lugar es «casa», un nombre de data/lugares.txt o una casilla x,y. Una
# ronda nombra varios, uno detrás de otro: casa>hoguera>laguna.
#
# Qué hace:
#   pasear     da vueltas por allí, tan lejos como su «roam» en scripts/folk.gd
#   quieto     se queda en el sitio
#   ronda      va de un lugar al siguiente, se para un rato, y vuelta a empezar
#   trabajar   va al lugar, hace su oficio («works» en scripts/folk.gd) y lleva
#              lo que saca a su casa, una y otra vez; mientras no tiene casa,
#              solo va y vuelve
#   corro      se sienta en corro alrededor del lugar, cada uno en su sitio
#              (SEATS en scripts/routine.gd), mirando al centro
#   dormir     va a su casa y entra: no se le ve hasta el siguiente momento
#
# Si no pones qué hace, pasea. Un aldeano sin fichero pasea por su casa todo
# el día.

Amanecer:   casa       pasear
Atardecer:  fuego      corro
Anochecer:  casa       dormir
```
<!-- /código -->

> Estos ficheros no son recursos de Godot y el editor no los muestra en
> *FileSystem* salvo que los busques. Créalos desde fuera, con tu editor de
> texto. Cuando exportes el juego tendrás que añadir `data/*.txt` al filtro de
> ficheros incluidos de la exportación, o el juego exportado no los encontrará.

`scripts/routine.gd` los lee. No mueve a nadie: sólo contesta «qué plan tiene
esta persona para este momento del día». Un plan es un diccionario: `at`, adónde
va primero; `reach`, cuánto se aleja de allí; `does`, el verbo, y `stops`, todos
los lugares de la línea en orden (uno, salvo en una ronda). `at` da el plan de la
rutina, o un paseo alrededor de casa (`plan`) si esa persona no tiene fichero.
Cada rutina se lee una vez y se guarda en `_routines`; `reload` lo olvida todo,
para poder editar los ficheros con el juego en marcha.

`DOES` es la tabla de verbos: `pasear` se aleja su `roam`; `quieto`, `ronda`,
`trabajar`, `corro` y `dormir` no se apartan del sitio. Un verbo nuevo es una
línea más; lo que significa cada uno sobre el terreno es cosa de `Villager`. Una
ronda de un solo lugar se convierte en la ida y vuelta desde casa. Un `corro` no
lleva a todos a la misma casilla: cada persona tiene su asiento en `SEATS`, dos
casillas alrededor del sitio, por su orden en `Folk.KINDS`, y el plan apunta en
`face` el centro hacia el que mirar.

Las rondas están ahí porque el paseo solo no bastaba: veinte personas dando
vueltas al azar por unas pocas casillas parecían veinte personas que habían
perdido algo. Una ronda es ir a un sitio, luego a otro, cada día igual, y eso se
lee como una vida. `_phase` compara los momentos sin
fijarse en mayúsculas ni tildes (`_plain`), para que `mediodia` y `Mediodía` sean
lo mismo.

Lo importante de `_read` es cómo trata los errores. Una línea que no se entiende
no rompe nada: avisa con `push_warning`, diciendo el fichero y la línea, y se
salta. Quien edita estos ficheros no es un programador mirando el depurador, y
un error suyo no debe dejar el pueblo vacío. Al final, `_read` rellena los
momentos sin línea propia empezando por el último que sí la tiene, para que dar
la vuelta al reloj funcione.

<!-- código: scripts/routine.gd -->
**`scripts/routine.gd`**

```gdscript
class_name Routine
extends RefCounted

## Where each villager goes at each moment of the day, and what they do there,
## read from text files rather than written into the code.
##
## Every other table in the game is a `const` in a script, because the person who
## changes it is the person who writes the code. Routines are not like that: they
## are a village's life, written and rewritten as people are added to it, and
## they want to be edited by someone thinking about Ameka going down to the river
## at noon, not about GDScript. So they are two plain files in Spanish:
##
##     data/lugares.txt          a name for a cell:   hoguera   90,178
##     data/rutinas/ameka.txt    a moment, a place and what to do there:
##                               Mediodía:   laguna   trabajar
##                               Tarde:      casa>hoguera>laguna   ronda
##
## A moment that has no line keeps the one before it, round the clock, so a
## routine says only when something changes. A person with no file at all does
## what everybody did before routines: wanders round home.
##
## `ronda` and `trabajar` are what replaced most of the wandering. A walk round
## a few cells at random looked like twenty people who had lost something: a
## round (`a>b>c`) is somewhere to go, then somewhere else, the same every day,
## and work is the trip a trade makes - out to where it is done, at it for a
## while, and home with what it got. Until they have somewhere to take it home
## to, `trabajar` is only the walk there and back.
##
## Nothing here moves anybody. It answers "where should this person be in this
## phase", and `Villager` walks there; `main.gd` asks when the phase changes and
## when somebody comes into view.

const PLACES := "res://data/lugares.txt"
const FOLDER := "res://data/rutinas/"

## What a person can be doing once they are there, and how far they stray from
## the spot while doing it: a number of cells, or `ROAM` for their own `roam`
## from `Folk.KINDS`. A row per verb, so a new one is a line here; what each
## means on the ground is `Villager`'s.
const ROAM := -1
const DOES := {
	"pasear": ROAM,
	"quieto": 0,
	"ronda": 0,
	"trabajar": 0,
	"corro": 0,
	"dormir": 0,
}

## Where each person sits in a `corro`, round the place named: a seat each, two
## cells out, so the village gathered round the fire is a ring of people and
## not six of them stood on one cell. In `Folk.KINDS` order; a seventh villager
## would need an eighth seat here.
const SEATS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(-2, 1), Vector2i(2, 1),
	Vector2i(-2, -1), Vector2i(2, -1), Vector2i(0, -2), Vector2i(-1, 2), Vector2i(1, -2)]

## Every place the routines can name besides `casa`, which is each person's own
## home and so is not a cell anyone can write down once for everybody.
static var _places := {}
static var _routines := {}


## The routine of one person: one plan per phase of `Clock.PHASES` (see `at`),
## or an empty array if they have no file.
static func of(who: int) -> Array:
	if not _routines.has(who):
		_routines[who] = _read(who)
	return _routines[who]


## What someone is about in a phase, as a plan: `at`, where they go first,
## `reach`, how far they wander there, `does`, the verb, and `stops`, every place
## the line named in order - one, unless it is a round. Their routine's answer,
## or a wander round home if they have none.
static func at(who: int, phase: int) -> Dictionary:
	var day := of(who)
	if day.is_empty():
		return plan(Folk.KINDS[who]["home"], Folk.KINDS[who]["roam"])
	return day[phase]


## A plan of one place, for those with nowhere particular to be.
static func plan(cell: Vector2i, reach: int, does := "pasear") -> Dictionary:
	return {"at": cell, "reach": reach, "does": does, "stops": [cell]}


static func _read(who: int) -> Array:
	var name: String = Folk.KINDS[who]["name"]
	var path := FOLDER + _plain(name) + ".txt"
	if not FileAccess.file_exists(path):
		return []
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var said := {}
	for n in lines.size():
		var line := lines[n].get_slice("#", 0).strip_edges()
		if line.is_empty():
			continue
		var where := "%s:%d" % [path, n + 1]
		var phase := _phase(line.get_slice(":", 0).strip_edges())
		if phase < 0 or line.get_slice_count(":") < 2:
			push_warning("%s: no sé qué momento del día es «%s»" % [where, line])
			continue
		var words := line.get_slice(":", 1).strip_edges().split(" ", false)
		if words.is_empty():
			push_warning("%s: falta el lugar" % where)
			continue
		# A round names its stops one after another: `casa>hoguera>laguna`.
		var stops: Array[Vector2i] = []
		for word in words[0].split(">", false):
			var cell: Variant = _place(word, who)
			if cell == null:
				push_warning("%s: no conozco el lugar «%s»" % [where, word])
				continue
			stops.append(cell)
		if stops.is_empty():
			continue
		var does := words[1] if words.size() > 1 else "pasear"
		if not DOES.has(does):
			push_warning("%s: no sé «%s», así que pasea" % [where, does])
			does = "pasear"
		# A round of one place is the way there from home and back.
		if does == "ronda" and stops.size() == 1:
			stops.push_front(Folk.KINDS[who]["home"])
		var reach: int = DOES[does]
		said[phase] = plan(stops[0], Folk.KINDS[who]["roam"] if reach == ROAM else reach, does)
		said[phase]["stops"] = stops
		# A ring round the place: their own seat, looking in at the middle.
		if does == "corro":
			var seat := SEATS[Folk.KINDS.keys().find(who) % SEATS.size()]
			said[phase]["at"] = stops[0] + seat
			said[phase]["stops"] = [stops[0] + seat]
			said[phase]["face"] = stops[0]
	if said.is_empty():
		return []
	# Each moment without a line of its own keeps the last one that had one,
	# going round the clock: start from the last phase written and walk forward.
	var day := []
	var last: Dictionary = said[said.keys().max()]
	for phase in Clock.PHASES.size():
		if said.has(phase):
			last = said[phase]
		day.append(last)
	return day


## A place by name, `casa`, or a cell written out as `x,y`.
static func _place(word: String, who: int) -> Variant:
	if word == "casa":
		return Folk.KINDS[who]["home"]
	if word.contains(","):
		var parts := word.split(",")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			return Vector2i(parts[0].to_int(), parts[1].to_int())
		return null
	if _places.is_empty():
		_places = _read_places()
	return _places.get(word)


static func _read_places() -> Dictionary:
	var places := {}
	if not FileAccess.file_exists(PLACES):
		return places
	for line in FileAccess.get_file_as_string(PLACES).split("\n"):
		var words := line.get_slice("#", 0).strip_edges().split(" ", false)
		if words.size() != 2:
			continue
		var parts := words[1].split(",")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			places[words[0]] = Vector2i(parts[0].to_int(), parts[1].to_int())
		else:
			push_warning("%s: «%s» no es una casilla x,y" % [PLACES, words[1]])
	return places


## Which phase a word names, matched without caring about capitals or accents,
## so `mediodia` and `Mediodía` are the same moment.
static func _phase(word: String) -> int:
	for phase in Clock.PHASES.size():
		if _plain(Clock.PHASES[phase]["name"]) == _plain(word):
			return phase
	return -1


static func _plain(word: String) -> String:
	var out := word.to_lower()
	for pair in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"], ["ñ", "n"]]:
		out = out.replace(pair[0], pair[1])
	return out
```
<!-- /código -->

## Un cuerpo que anda

Ahora la escena del aldeano. Crea una escena nueva con un `Node2D` llamado
**`Villager`**, con **Y Sort Enabled** activado, y guárdala como
`scenes/villager.tscn`. Dentro:

- Un `Sprite2D` llamado **`Walk`**, con **Hframes** `8`, **Vframes** `8` y
  **Frame** `16`. Sin textura: la pone el script según quién sea.
- Un `StaticBody2D` llamado **`Body`**, y dentro un `CollisionShape2D` con un
  `CircleShape2D` de radio `5`. Es un disco en los pies, como el del jugador,
  para que lo rodees en vez de atravesarlo.

<!-- código: scenes/villager.tscn -->
**`scenes/villager.tscn`**

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/villager.gd" id="1_villager"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 5.0

[node name="Villager" type="Node2D"]
y_sort_enabled = true
script = ExtResource("1_villager")

[node name="Walk" type="Sprite2D" parent="."]
hframes = 8
vframes = 8
frame = 16

[node name="Body" type="StaticBody2D" parent="."]

[node name="CollisionShape2D" type="CollisionShape2D" parent="Body"]
shape = SubResource("CircleShape2D_1")
```
<!-- /código -->

Crea `scripts/villager.gd` y asígnaselo al nodo raíz. El dibujo se monta como
el del jugador (una fila por dirección en el mismo orden, los pies en el nodo),
porque sale del mismo lienzo de 48 píxeles de PixelLab: son de su misma especie,
y miden lo mismo. Sólo cambian las columnas: los aldeanos andan con la plantilla
de ocho fotogramas de PixelLab, y el jugador con un paso de nueve. Lo que
no comparte es la forma de moverse. Un aldeano anda **una casilla entera cada
vez** y sólo hacia una casilla por la que ha preguntado antes, así que no
necesita física propia. Su cuerpo es un `StaticBody2D` que el nodo arrastra
consigo; basta para que el jugador choque con él.

Lo que impide que te empuje es la pregunta que hace antes de cada paso:
`can_stand`, que le da `main.gd` y que es falsa en la casilla donde estás tú.
Se le pasa desde fuera porque saber si una casilla se puede pisar depende de lo
que tú has hecho en el mundo (el árbol que talaste, la casa que levantaste), y
eso es cosa de `main.gd`.

Las piezas del script:

- **`_ready`** mide el desplazamiento del dibujo a partir de la textura y no lo
  escribe en la escena: PixelLab recorta cada celda a lo que ocupa la persona, y
  el borde de abajo es el suelo. También desfasa el primer paso con `randf`,
  para que todo un pueblo no eche a andar en el mismo fotograma.
- **`_process`** mueve hacia el centro de su casilla a `pace` píxeles por
  segundo, bastante más despacio que el jugador: no van a ninguna parte, y a su
  paso parecerían veinte personas con un recado. Al pisar con los fotogramas
  `FOOTFALLS` emite `stepped`.
- **`_stand`** respira (un píxel entero o ninguno, como el jugador) y, si tiene
  un camino pendiente, da el siguiente paso. Si alguien le tapa el paso espera
  `BLOCKED` segundos y busca otra ruta, salvo en el último paso, donde no hay
  otra: ahí espera a que te apartes.
- **`_pick`** es el paseo: una de las cuatro casillas vecinas (`World.SIDES`,
  sin diagonales, que cortarían esquinas por encima de una charca), barajadas
  para no tirar siempre hacia el mismo lado, dentro de `reach` de su sitio. Casi
  la mitad de las veces (`SETTLES`) se queda quieto en vez de andar.
- **`follow`** toma el plan de un momento del día. Una ronda (o un `trabajar`,
  que de momento es la ronda de casa al sitio) va a su primera parada; lo demás
  va al sitio con `go`. **`_next`** es lo que hace cuando se ha quedado sin
  camino: pasear (`_pick`), seguir la ronda (`_round`: se para entre
  `STOP_PAUSE` segundos mirando a un lado, y luego a la siguiente parada),
  mirar al centro del corro (`_looks_at`), meterse en casa (`dormir`) o,
  quieto, nada.
- **`_indoors`** es meterse en casa o salir: lo esconde y apaga su cuerpo, que si
  no se quedaría plantado en su puerta toda la noche. `follow` lo saca siempre al
  empezar un plan nuevo, y **`asleep`** dice si está dentro durmiendo.
- **`go`**, **`_head_to`** y **`_find`** son el viaje a otro sitio: una
  búsqueda en anchura de pasos de cuatro direcciones, limitada a una caja
  alrededor de los dos extremos agrandada `DETOUR` casillas. Así la búsqueda
  nunca recorre el mundo, y un sitio al otro lado del río sin vado dentro de
  esa caja es un sitio al que no va.

El paseo es lo único del juego que **no** se deduce de la casilla: es azar
(`randf`, `shuffle`). Todo lo que sabe `World` se puede olvidar y volver a
preguntar; un paseo, una vez olvidado, no se puede repetir. No importa, porque nada tiene que estar de acuerdo después con
dónde estaba alguien. A cambio, los aldeanos no andan al paso unos de otros.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`**

```gdscript
class_name Villager
extends Node2D

## One of the twenty, going about their day where they live.
##
## Mounted exactly like the player - eight frames across, one row per heading
## down in `Player`'s clockwise order, feet on the node - because the sheets come
## out of the same PixelLab export, at the same 48-pixel canvas, as his. They are
## the same people as him, so they are the same size as him. What it does *not*
## share is the player's way of moving: a villager walks one whole cell at a time
## and only ever into a cell it has asked about, so it needs no physics of its
## own. It does have a body - `Body`, a disc at the feet like his - so that you
## walk round people rather than through them; it is a `StaticBody2D` carried
## along by the node, which is all it takes for him to bump into it. What stops
## it shoving you is the question it asks before each step: `can_stand` is false
## on the cell you are in.
##
## What they do with a part of the day is their routine's (`Routine.at`): stand
## somewhere, wander round it, walk a round of places, or ply their trade - out
## to where it is done, at it a while, and home with what it got, carried where
## you can see it (`follow`). The wander is the one thing in this game that is
## *not* derived from the cell it happens in. Everything `World` knows is a function so it can be forgotten
## and asked again; this is forgotten and not asked again, and that is fine,
## because nothing later has to agree with where somebody was standing. What it
## buys is that twenty villagers do not step in time with each other, which they
## would if their wander came out of the same seeded roll their homes do.

## Which frame of each row they stand on: the first, as for the player, because
## they walk on the same PixelLab template and it starts every direction at rest.
const STANDING := Player.STANDING

## A foot has come down: frames 2 and 6 of PixelLab's eight-frame walking
## template, which every villager is drawn with - the widest stride, half a
## cycle apart.
signal stepped
const FOOTFALLS := [2, 6]

## A step goes to one of the four cells beside them, `World.SIDES`. Diagonals
## are left out on purpose: a villager that can move diagonally cuts corners round
## a pond, and the whole reason this never needs a path is that every step is one
## cell it has checked.

## Slower than the player, and not by a little. They are not going anywhere, and
## anything close to his pace reads as twenty people with an errand.
@export var pace := 20.0
@export var walk_fps := 7.0
@export var breath := 1.7

## How long they stand about, once they have stopped.
@export var rest_min := 0.8
@export var rest_max := 3.5

## How often a step ends in standing still rather than another step, as a
## percentage. Low enough that they do get somewhere, high enough that they are
## not pacing.
const SETTLES := 45

var who := 0
var home := Vector2i.ZERO
## `main.gd`'s `_walkable`. Handed in rather than reached for, because whether a
## cell can be stood in depends on what the player has done to it - the planks
## over the river, the tree he felled - and that is `main.gd`'s to know.
var can_stand := Callable()

## Where they are spending this part of the day and how far they stray from it,
## from their `Routine`. Set before adding the node; home and their own `roam`
## if nobody says otherwise.
var anchor := Vector2i.ZERO
var reach := 0

## How far round a straight line a path may look before giving up, in cells: the
## search is a box round the two ends grown by this much, so it is bounded, and a
## place across the river with no ford inside that box is a place they do not go.
const DETOUR := 12

## How long they wait for whoever is standing in their way before looking for
## another way round, in seconds.
const BLOCKED := 1.5

## The cells still to walk to get to `anchor`, nearest first.
var _path: Array[Vector2i] = []

## What they are doing with this part of the day: a verb of `Routine.DOES`, the
## stops of a round, which one they are making for, and whether they have
## stopped at it yet.
var _does := "pasear"
var _stops: Array[Vector2i] = []
var _stop := 0
var _paused := false
## Where a `corro` looks: the middle of the ring.
var _looks_at := Vector2i.ZERO

## How long they stop at each place of a round, in seconds, at least and at most.
const STOP_PAUSE := Vector2(2.0, 5.0)

@onready var _sprite: Sprite2D = $Walk

var _cell := Vector2i.ZERO
var _row := Player.SOUTH
var _rest := 0.0
var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1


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


func _process(delta: float) -> void:
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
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


## Standing still: breathe, and after a while decide where to go next.
func _stand(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	_sprite.frame = _row * _sprite.hframes + STANDING
	_breath_time += delta
	# A whole pixel or none, for the same reason the player's breath is: at this
	# scale half a pixel is not a smaller movement, it is a blurred sprite.
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	if not _path.is_empty():
		# Someone in the way - you, usually. Wait for the cell to clear, and if
		# it does not, look for another way round - unless it is the last step,
		# where there is no way round: then they wait for you to move. They used
		# to walk into you there, because the goal is exempt from `_find`'s check.
		if can_stand.is_valid() and not can_stand.call(_path[0]):
			_rest -= delta
			if _rest <= -BLOCKED and _path.size() > 1:
				_rest = 0.0
				_path = _find(_cell, anchor)
			return
		_step_to(_path.pop_front())
		return
	_rest -= delta
	if _rest <= 0.0:
		_next()


## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. Nobody has a trade to ply yet, so a trip to work is a walk there and
## back, a round of two.
func follow(plan: Dictionary) -> void:
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar":
		_does = "ronda"
		_stops.assign([home, plan["at"]])
	match _does:
		"ronda":
			_head_to(_stops[0])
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
		"corro":
			look_at_cell(_looks_at)
		"dormir":
			_indoors(true)
		_:
			_rest = rest_max


## In for the night, or out again: home and out of sight, and out of the way -
## their body would otherwise stand on their own doorstep all night.
func _indoors(on: bool) -> void:
	visible = not on
	$Body/CollisionShape2D.set_deferred("disabled", on)


## Whether they are in bed, out of sight: nobody to talk to.
func asleep() -> bool:
	return not visible


## A round: at each stop a pause, looking about, then on to the next.
func _round() -> void:
	if not _paused:
		_paused = true
		_rest = randf_range(STOP_PAUSE.x, STOP_PAUSE.y)
		_face(posmod(_row + (2 if randf() < 0.5 else -2), Player.HEADINGS))
		return
	_paused = false
	_stop = (_stop + 1) % _stops.size()
	_head_to(_stops[_stop])


func _head_to(cell: Vector2i) -> void:
	anchor = cell
	reach = 0
	_path = _find(_cell, cell)


## Sends them somewhere for the next part of the day, to wander `stray` cells
## round it once they get there. Walked, cell by cell, along a path found now; if
## there is none they stay where they are, which is better than walking into the
## river.
func go(to: Vector2i, stray: int) -> void:
	_indoors(false)
	_does = "pasear" if stray > 0 else "quieto"
	anchor = to
	reach = stray
	_path = _find(_cell, to)


## A shortest path of four-way steps through cells they can stand on, inside the
## box `DETOUR` allows, without the start; empty if there is none or they are
## there already.
func _find(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if from == to:
		return found
	var box := Rect2i(from, Vector2i.ZERO).expand(to).grow(DETOUR)
	box.size += Vector2i.ONE
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if at == to:
			while at != from:
				found.push_front(at)
				at = came[at]
			return found
		for step: Vector2i in World.SIDES:
			var next: Vector2i = at + step
			if came.has(next) or not box.has_point(next):
				continue
			if can_stand.is_valid() and not can_stand.call(next) and next != to:
				continue
			came[next] = at
			queue.append(next)
	return found


func _step_to(next: Vector2i) -> void:
	var step := next - _cell
	_cell = next
	_rest = 0.0
	_breath_time = 0.0
	_face(Player.heading_of(Vector2(step)))


## Where to put a foot next, or nowhere.
##
## One cell, one of four, and only if it is somewhere a person can stand and
## still within `reach` of where they are spending the day. Shuffled rather than scanned in order, or every
## villager blocked on its east side would walk south for ever.
func _pick() -> void:
	_rest = randf_range(rest_min, rest_max)
	if randi() % 100 < SETTLES:
		return
	var ways := World.SIDES.duplicate()
	ways.shuffle()
	for step: Vector2i in ways:
		var next: Vector2i = _cell + step
		if maxi(absi(next.x - anchor.x), absi(next.y - anchor.y)) > reach:
			continue
		if can_stand.is_valid() and not can_stand.call(next):
			continue
		# The heading is the angle of the step, exactly as it is for the player:
		# east, south, west and north are rows 0, 2, 4 and 6. Every direction is
		# drawn, so nothing is mirrored.
		_step_to(next)
		return
	# Boxed in on all four sides. Stand still and try again in a moment rather
	# than shoving at whatever it is: this is the case where a felled tree has
	# not grown back yet and the way out will open on its own.


## Whether they have got where they were going and are standing there.
func settled() -> bool:
	return _path.is_empty() and position.is_equal_approx(Grid.cell_to_world(_cell))


## Turns to face a cell, as you do to somebody you are talking to.
func look_at_cell(cell: Vector2i) -> void:
	if cell == _cell:
		return
	_face(Player.heading_of(Vector2(cell - _cell)))
	_rest = maxf(_rest, rest_max)


func _face(row: int) -> void:
	_row = row
	_sprite.frame = _row * _sprite.hframes + STANDING
```
<!-- /código -->

## Huellas

Una huella depende del suelo que la recibe: la hierba se levanta enseguida, un
camino guarda la marca, la arena y la nieve guardan un hueco con el borde claro
mucho rato, y la roca casi nada. Quien sabe qué suelo hay en una casilla es
`World`, así que la pregunta va allí: `print_of` dice qué deja un pie en una
casilla, leído de cómo se dibuja esa casilla. Tierra en los caminos, arena en
las orillas y en las playas, nieve o piedra en las cumbres (según la casilla sea
de la cara rica o de la pobre de su suelo), piedra en la roca, y en el resto
hierba o tierra, otra vez según la cara. Va justo antes de `ground_zone`:

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
static var _grounds := {}


## What a foot leaves on a cell, for `Tracks`: read off what the cell is drawn
## as, so a print is the ground's own - a dent in a path, a hollow in sand or
## snow, a flattened patch of grass, next to nothing on rock.
static func print_of(cell: Vector2i) -> StringName:
	if on_road(cell):
		return &"earth"
	var zone := ground_zone(cell)
	if _water_ring(cell) != 0 or ZONES[zone]["step"] == &"paso_arena":
		return &"sand"
	var rich := _rich(Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0)), zone)
	if zone == CUMBRES:
		return &"snow" if rich else &"stone"
	if ZONES[zone]["step"] == &"paso_piedra":
		return &"stone"
	return &"grass" if rich else &"earth"
```
<!-- /código -->

Crea `scripts/tracks.gd`. Cada huella es un talón pequeño y una planta más
ancha, con el arco como un hueco entre los dos, a lo largo de la dirección en
que iba quien la dejó y a un lado de ella, izquierda y derecha por turnos. A
este tamaño eso es todo lo que es una huella. Se dibujan alineadas a píxeles
enteros: rotadas quedarían como una mancha borrosa fuera de la rejilla.

`KINDS` es la tabla de suelos, una fila por cada respuesta de `print_of`: el
color del hundimiento (`ink`), el del reborde de tierra apartada (`rim`) y
cuántos segundos dura (`life`). El reborde se dibuja primero, un píxel abajo y a
la derecha, y el hundimiento encima: lo que queda a la vista del reborde es el
filo claro donde da la luz.

`press(walker, kind)` recuerda por cada caminante dónde dejó la última huella y
con qué pie, para saber la dirección y alternar el lado, y guarda con la huella
su clase de suelo. Como la arena dura más que la hierba, las huellas ya no
mueren en el orden en que se hicieron: `_process` las barre todas en vez de
quitar sólo las primeras. Nunca hay más de `MOST`: en un paseo largo se olvida
primero el principio. No se guardan ni son parte del mundo; son lo que acaba de
pasar. `forget` olvida a un caminante que se va, para que el siguiente no
empiece a andar desde sus huellas.

<!-- código: scripts/tracks.gd -->
**`scripts/tracks.gd`**

```gdscript
class_name Tracks
extends Node2D

## Footprints: where anyone has walked, pressed into the ground and fading.
##
## A child of the ground, so it is drawn over the grass and under everything
## standing on it. Each print is a heel and a forefoot with the arch between,
## laid along the way its walker was going and to one side of it, left and right
## in turn - which is all a footprint is at this size. They are not saved and not
## part of the world: they are what just happened, and a few seconds later they
## are gone. `MOST` caps them, so a long walk forgets its far end first.

## What each ground keeps of a foot (`World.print_of`): the dent (`ink`), the
## lip of what was pushed aside, a pixel down and to the right of it where the
## light catches (`rim`), and how many seconds it lasts. Grass springs back, a
## path keeps a dent, sand and snow keep a hollow with a bright edge for a long
## while, and rock keeps next to nothing.
const KINDS := {
	&"grass": {"ink": Color(0.11, 0.20, 0.05, 0.40), "rim": Color(0.72, 0.86, 0.45, 0.18),
		"life": 14.0},
	&"earth": {"ink": Color(0.24, 0.13, 0.05, 0.50), "rim": Color(0.95, 0.76, 0.50, 0.30),
		"life": 30.0},
	&"sand": {"ink": Color(0.50, 0.35, 0.17, 0.55), "rim": Color(1.00, 0.95, 0.80, 0.55),
		"life": 45.0},
	&"snow": {"ink": Color(0.42, 0.52, 0.72, 0.60), "rim": Color(1.00, 1.00, 1.00, 0.70),
		"life": 60.0},
	&"stone": {"ink": Color(0.20, 0.18, 0.15, 0.20), "rim": Color(0.0, 0.0, 0.0, 0.0),
		"life": 6.0},
}
const MOST := 400
## How far each foot is from the line walked, in pixels, and where the heel and
## the forefoot are along it.
const STANCE := 3.0
const HEEL := -2.5
const BALL := 1.5

## Each print: where, which way, when it was made, and which of `KINDS`.
var _prints: Array[Array] = []
## Walker -> `[where its last print was, which foot comes next]`.
var _walkers := {}
var _time := 0.0


## A foot has just come down under `walker`, on ground that keeps a print of
## `kind`.
func press(walker: Node2D, kind: StringName) -> void:
	var at := walker.position
	var last: Array = _walkers.get(walker, [at - Vector2(0.0, 1.0), 1.0])
	var way: Vector2 = at - last[0]
	if way.length() < 1.0:
		way = Vector2(0.0, 1.0)
	way = way.normalized()
	var side: float = last[1]
	_walkers[walker] = [at, -side]
	_prints.append([at + way.orthogonal() * STANCE * side, way, _time, kind])
	if _prints.size() > MOST:
		_prints.pop_front()


## Forgets a walker that has gone, so the next one is not walked from its prints.
func forget(walker: Node2D) -> void:
	_walkers.erase(walker)


func _process(delta: float) -> void:
	_time += delta
	# Not in order of dying any more - sand outlasts grass - so swept rather
	# than popped off the front.
	_prints = _prints.filter(func(print: Array) -> bool:
		return _time - print[2] < KINDS[print[3]]["life"])
	if not _prints.is_empty():
		queue_redraw()


func _draw() -> void:
	for print: Array in _prints:
		var kind: Dictionary = KINDS[print[3]]
		var fade: float = 1.0 - (_time - print[2]) / kind["life"]
		var at: Vector2 = print[0]
		var way: Vector2 = print[1]
		# The lip first, a pixel down and right, then the dent over it: what is
		# left showing of the lip is the bright edge on the far side.
		for layer in 2:
			var tone: Color = kind["rim"] if layer == 0 else kind["ink"]
			var shift := Vector2.ONE if layer == 0 else Vector2.ZERO
			tone.a *= fade
			# A small heel and a wider forefoot, pixel-aligned, with the arch
			# a gap between them.
			draw_rect(Rect2((at + way * HEEL + shift).round() - Vector2.ONE,
				Vector2(2, 2)), tone)
			draw_rect(Rect2((at + way * BALL + shift).round() - Vector2(1.5, 1.5).round(),
				Vector2(3, 3)), tone)
```
<!-- /código -->

## La aldea

Crea `scripts/village.gd`. Es un `Node` que `main.gd` crea y sólo `main.gd`
llama, y no decide nada que cueste: sólo dónde está la gente. La cabecera ya
habla de los maestros y de la habitación de cada uno, que llegan en las
lecciones siguientes.

`folk` guarda sólo a los que están cerca ahora, por número de persona y no por
casilla como todo lo demás que se carga alrededor, porque un aldeano es lo único
que se mueve.

`stream` es la versión para personas de lo que el `Streamer` hace con los
objetos. Pero no recorre las casillas del cuadrado vivo buscando quién vive ahí:
la tabla ya dice dónde vive cada uno, así que «¿quién está cerca?» es una
comparación por persona en vez de dos mil quinientas consultas. Al que sale del
cuadrado lo suelta; al que entra lo crea **donde su rutina dice que debe estar
ahora**, no en su casa. Si alguien pasa la tarde en la hoguera, te lo encuentras
en la hoguera, aunque la tarde empezara hace rato. Como el cuadrado vivo llega
mucho más allá del borde de la pantalla, nadie ve aparecer a nadie.

`send` se llama al cambiar el momento del día y da a cada uno de los que hay
cerca su nuevo plan (`follow`). A los que están lejos no se les mueve: simplemente se
les encuentra en el sitio nuevo la próxima vez.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`**

```gdscript
class_name Village
extends Node

## Where everybody is: the villagers streamed in round you, the teachers on
## their way to you, and whoever is at home in the room you are in.
##
## `main.gd` owns it and is the only one that calls it, and it never spends or
## builds anything: what a person *does* to the game - taking your materials,
## founding a building - is still decided there, in `_talk`. This keeps the
## other half, which is people being somewhere. It used to be three hundred
## lines of `main.gd`, every one of them about where to put a `Villager`.
##
## It knows nothing about the world it does not ask for: whether a person may
## stand somewhere (`room_for`, which leaves out his cell), whether a cell is
## open at all (`open`), where his door is (`door`) and where a foot landing
## leaves a print (`footprint`) are all handed in.

const VillagerScene := preload("res://scenes/villager.tscn")

## Folk number -> Villager, only the ones near you now.
##
## Keyed on the person and not on the cell, unlike everything else streamed,
## because a villager is the one thing in the live square that moves.
var folk := {}

var entities: Node2D
var player: Player
var clock: Clock
var tracks: Tracks
var room_for: Callable
var footprint: Callable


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
		var plan: Dictionary = Routine.at(who, phase)
		if folk.has(who) or not live.has_point(plan["at"]):
			continue
		var person := _spawn(who, Grid.cell_to_world(plan["at"]), room_for)
		folk[who] = person
		person.follow(plan)


## A new part of the day: everybody in sight sets off for where their routine
## says they spend it. The ones out of sight are not moved at all - they are
## simply met at the new place when they next come into view.
func send(phase: int) -> void:
	for who: int in folk:
		folk[who].follow(Routine.at(who, phase))


## A person, standing at `at` among the entities, in front of whom he still is.
## `can_stand` is handed in rather than answered by them: whether a cell can be
## stood in depends on the planks you laid and the trees you felled.
func _spawn(who: int, at: Vector2, can_stand: Callable, walks := true) -> Villager:
	var person: Villager = VillagerScene.instantiate()
	person.who = who
	person.home = Folk.KINDS[who]["home"]
	person.position = at
	person.can_stand = can_stand
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person
```
<!-- /código -->

## Conectarlo en main.gd

`main.gd` crea la aldea y las huellas. Las huellas son hijas del suelo, para
dibujarse encima de la hierba y debajo de todo lo que está de pie. A la aldea se
le da todo lo que no puede averiguar por sí misma (las entidades, el jugador, el
reloj, las huellas y dos `Callable`: dónde puede pisar la gente y qué hacer al
pisar), y se le conecta `phase_changed` del reloj a `send`.

<!-- código: scripts/main.gd _village _tracks _ready -->
**`scripts/main.gd`** (cambios)

```gdscript
var _streamer := Streamer.new()
## Where everybody is, and how far each teacher has got with you.
var _village := Village.new()


var _hearth_due := false
## Where everybody has walked lately; see `Tracks`.
var _tracks: Tracks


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
	_village.footprint = _footprint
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
	_wake()
```
<!-- /código -->

El jugador también deja huellas: `_on_stepped` llama a `_footprint` además de
sonar. Y `_stream` carga la gente a la vez que los objetos.

<!-- código: scripts/main.gd _on_stepped -->
**`scripts/main.gd`** (cambios)

```gdscript
func _on_stepped() -> void:
	if _indoors:
		_sound.play(&"paso_piedra")
		return
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])
	_footprint(_player)
```
<!-- /código -->

`_footprint` va justo debajo de `_on_stepped`; es una línea (pregunta a
`World.print_of` por la casilla bajo los pies y se lo pasa a `press`), pero la
aldea también la usa para las huellas de los aldeanos, así que tiene nombre
propio.

<!-- código: scripts/main.gd _footprint _stream -->
**`scripts/main.gd`** (cambios)

```gdscript
func _on_stepped() -> void:
	...


## A footprint where someone has just put a foot down.
func _footprint(walker: Node2D) -> void:
	_tracks.press(walker, World.print_of(Grid.world_to_cell(walker.position)))


## Brings the square of world around you into being, and lets the rest go: the
## props you could reach, the animals among them, the walls that make water
## water, the ripples that say where the fish are (`Streamer`), and the people
## who live nearby (`Village`). None of them is saved, because `World` can always
## say what belongs there, `_worked` says what you did to it, and `Folk` says who
## lives where.
func _stream() -> void:
	var live := _live()
	_streamer.stream(live)
	_village.stream(live)
```
<!-- /código -->

Por último, dónde puede pisar un aldeano. `_walkable` es `World.walkable` más
lo que el suelo no puede saber: las hogueras (una rutina que dice «la hoguera»
quiere decir al lado), los suelos de casa, y los árboles que siguen en pie o que
talaste, leídos de `_worked` y no de los nodos cargados, porque `_worked` cubre
también casillas que todavía no se han cargado. Tiene que excluir lo mismo que
el `taken` del `Streamer`, o habría un árbol invisible dentro de tu choza.

`_room_for_folk` añade dos cosas: la casilla donde estás tú, y las paredes de
cualquier edificio (`_blocked`).

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _player_cell() -> Vector2i:
	...


## Where a villager may put a foot: anywhere a person can stand, except where you
## are. They are bodies now, and one stepping into your cell would shove you.
func _room_for_folk(cell: Vector2i) -> bool:
	return _walkable(cell) and cell != _player_cell() and not _blocked(cell)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## what you put on it.
func _walkable(cell: Vector2i) -> bool:
	if not World.walkable(cell):
		return false
	# Whatever replaced the prop cleared the way: a floor is a floor. These are
	# the same exclusions the `Streamer`'s `taken` makes, and they have to agree
	# or there would be an invisible tree standing inside your hut.
	# A fire is in the way, for the people who walk cell by cell as much as for
	# him; a routine that says "the hearth" means beside it.
	if _fires.has(cell):
		return false
	if _covered(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_streamer.props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	return not Harvestable.blocks(_prop_kind(cell))


func _covered(cell: Vector2i) -> bool:
	...


## Whether a cell is taken up by the walls of any, for people walking round.
func _blocked(cell: Vector2i) -> bool:
	for building: House in _all:
		if building.blocks(cell):
			return true
	return false
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y camina hacia el suroeste de la hoguera, unas nueve casillas a la
izquierda y once hacia abajo: ahí está la casa de Ameka, y ella paseando
alrededor. Ponte en su camino: no te empuja, espera a que te apartes, y si
chocas con ella no la atraviesas. Mira detrás de los dos: las huellas aparecen
al andar y se borran poco a poco. Sigue el camino que sale del claro y luego
pisa hierba: en la tierra del camino las huellas son más oscuras y duran el
doble; en una orilla de arena, más todavía.

Espera al atardecer: Ameka va andando hasta el fuego del claro y se sienta a su
lado, en su asiento del corro, mirándolo. Al anochecer vuelve a casa y
desaparece dentro, y su cuerpo ya no te corta el paso en la puerta; por la mañana
sale otra vez. Cierra el juego, cambia
`ameka.txt` (por ejemplo `Tarde: casa>hoguera ronda`, y verás su ronda de la
puerta a la hoguera) y escribe mal alguna
línea a propósito: al volver a arrancar, en la salida de Godot aparece un aviso
con el fichero y el número de línea, y el resto de la rutina sigue funcionando.
