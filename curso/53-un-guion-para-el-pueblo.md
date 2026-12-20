# 53. Un guion para el pueblo, sobre piedra

Todos los maestros hablan desde Yarn con una historia común, y los bocadillos se dibujan sobre una losa de piedra.

## Un guion para el pueblo

En la lección 37 pasamos a Yarn las palabras de Urko, y solo las suyas: «lo
que se aprende con uno vale para todos». Ha llegado el momento de pasar a los
demás. Y ya que cada uno va a tener su guion, vamos a aprovecharlo para que
digan algo más que instrucciones. Hasta ahora cada maestro se presentaba con
una frase y te pedía materiales. Ahora el pueblo tiene una historia, y cada uno
cuenta su parte.

### La historia

Hace años, en este claro vivía un clan. Un invierno largo los dejó sin caza, y
un oso enorme bajó al claro. Todos huyeron menos Urko, el más viejo, que se
quedó a cuidar el fuego. Por eso el fuego del pueblo no se apaga nunca.

Tú llegas huyendo de una crecida que se llevó tu campamento. Encuentras un
fuego ardiendo y a nadie a su lado. Cuando levantas tu casa, el humo nuevo se
ve desde lejos, y los que se fueron empiezan a volver, de uno en uno:

- **Urko** cuenta por qué se quedó.
- **Tarsa** tallaba las piedras del pueblo, y también la del mamut de la plaza.
- **Ameka** bajó al mar.
- **Bruk** guardó las semillas del clan sin atreverse a sembrarlas.
- **Ruma** era el guardián del fuego y se siente en deuda con Urko.
- **Dako** lleva todos estos años siguiendo al oso.
- **Brak** no es del clan: llega siguiendo el olor de tu primera cosecha.

Las misiones que ya existían encajan en esa historia. El oso de Dako es el oso
que echó al clan. El mamut de Tarsa era el orgullo del pueblo, y sus huesos se
perdieron cuando todos huyeron.

### Un guion por persona

Cada maestro tiene su fichero en `data/dialogos/`, con los mismos cinco nodos
que el de Urko: `Conoce`, `Cuenta`, `Gracias`, `Banco` y `Monton`. Ruma no
tiene `Monton`, porque su taller no guarda nada. El `.yarnproject` ya recoge
todos los `.yarn` de la carpeta, así que no hay que tocarlo.

Lo que más cambia es la longitud. Una columna de `Folk.KINDS` era una sola
página; un nodo de Yarn tiene tantas como líneas. Ahora la presentación de un
maestro son tres o cuatro bocadillos, que se escriben letra a letra (lección
51) y pasan con cualquier tecla, como las escenas de una película. Al final
sigue apareciendo la página con el precio, que pone el juego (`Folk.asking`).
Lo que dicen cada vez que les hablas (`Cuenta`) es una sola línea, porque esa
se repite. `Banco` y `Monton` también, porque van con la tecla iluminada.

<!-- código: data/dialogos/urko.yarn -->
**`data/dialogos/urko.yarn`**

```text
// Urko, el carpintero: enseña el hacha y quiere una carpintería.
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
```
<!-- /código -->

<!-- código: data/dialogos/tarsa.yarn -->
**`data/dialogos/tarsa.yarn`**

```text
// Tarsa, la cantera: enseña el pico y quiere una cantería. Talló las piedras
// del viejo pueblo, y la del mamut de la plaza.

title: Tarsa_Conoce
---
Tarsa: Vi el humo desde los riscos y pensé: o Urko se ha vuelto loco, o el claro vuelve a vivir.
Tarsa: Soy Tarsa. Antes del invierno largo, yo tallaba la piedra de este pueblo. Las del hogar las puse yo.
Tarsa: Urko dice que trabajas como un buey. Con un pico sacarías piedra de las rocas sin dejarte las manos.
===

title: Tarsa_Cuenta
---
Tarsa: La piedra tiene vetas, como la madera: golpéala por donde quiere romperse. Si se te rompe el pico, búscame en la cantería. #signos:stone,arrow,pick
===

title: Tarsa_Gracias
---
Tarsa: Mi cantería... Huele a polvo de piedra, como antes. No sabes cuánto lo echaba de menos.
Tarsa: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra. #signos:stone,arrow,pick
Tarsa: Algún día te contaré lo del mamut que había en la plaza. Pero hoy no: hoy toca celebrarlo.
===

title: Tarsa_Banco
---
Tarsa: Aquí labro los picos. Háblame {tecla("gather")} cuando necesites uno y elige qué fabricar.
===

title: Tarsa_Monton
---
Tarsa: Y ese montón es para tu piedra. Déjala {tecla("gather")} aquí: la guardada la puedes gastar en cualquier sitio.
===
```
<!-- /código -->

<!-- código: data/dialogos/ameka.yarn -->
**`data/dialogos/ameka.yarn`**

```text
// Ameka, la pescadora: enseña la caña y quiere un pesquero. Cuando el clan
// se deshizo bajó al mar.

title: Ameka_Conoce
---
Ameka: ¡Eh, tú! ¿Eres el que ha despertado el claro? Desde la playa se veía un humo, luego dos, luego tres.
Ameka: Soy Ameka. Cuando el clan se deshizo, yo bajé al mar. Viví de caracolas y de lo que el agua quiso darme.
Ameka: Pero el mar es traicionero, y estos ríos están llenos de truchas. Con una caña podrías sacarlas. Yo sé hacerlas.
===

title: Ameka_Cuenta
---
Ameka: Los peces no son tontos: si dejan de picar, cambia de orilla. Y fíjate en dónde saltan, que ahí hay banco. #signos:rod
===

title: Ameka_Gracias
---
Ameka: ¡Un pesquero de verdad, con sus rejillas! Mi abuela tenía uno igual, junto a este mismo río.
Ameka: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado. #signos:rod
===

title: Ameka_Banco
---
Ameka: Aquí remiendo sedales y hago cañas. Háblame {tecla("gather")} cuando necesites una y elige qué fabricar.
===

title: Ameka_Monton
---
Ameka: Y en esas rejillas puedes dejar tu pescado. Déjalo {tecla("gather")}: el guardado lo puedes gastar en cualquier sitio.
===
```
<!-- /código -->

<!-- código: data/dialogos/bruk.yarn -->
**`data/dialogos/bruk.yarn`**

```text
// Bruk, el labrador: enseña la azada y quiere un granero. Se llevó las
// semillas de los campos del clan y no se atrevió a sembrarlas.

title: Bruk_Conoce
---
Bruk: Huele a pescado y a humo. Igual que antes. Por fin.
Bruk: Soy Bruk. Me fui con el invierno largo, pero me llevé esto: una bolsa de semillas de los campos del clan.
Bruk: Las he guardado todos estos años sin atreverme a sembrarlas. Con una azada abrirías surcos, y la tierra haría el resto.
===

title: Bruk_Cuenta
---
Bruk: Ara {tecla("gather")} con la azada, siembra {tecla("gather")} y ten paciencia: en unos días la tierra devuelve más de lo que le das. #signos:hoe,plot
===

title: Bruk_Gracias
---
Bruk: Un granero. ¿Sabes lo que significa? Que este invierno nadie en el claro pasará hambre.
Bruk: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba. #signos:hoe,plot
===

title: Bruk_Banco
---
Bruk: Aquí te hago una azada cuando la necesites. Háblame {tecla("gather")} y elige qué fabricar.
===

title: Bruk_Monton
---
Bruk: Y en esas tinajas guardo semillas y hierba. Déjalas {tecla("gather")}: lo guardado lo puedes sembrar o gastar en cualquier sitio.
===
```
<!-- /código -->

<!-- código: data/dialogos/ruma.yarn -->
**`data/dialogos/ruma.yarn`**

```text
// Ruma, el guardián del fuego: enseña la hoguera y quiere un taller, donde
// inventa. Huyó del oso como todos, y Urko cuidó su fuego por él.
// Su taller no guarda nada: no tiene nodo Ruma_Monton.

title: Ruma_Conoce
---
Ruma: Así que es verdad. El fuego del claro sigue vivo.
Ruma: Soy Ruma. Yo era el guardián de ese fuego. Cuando llegó el oso, huí como todos... y Urko lo mantuvo vivo por mí.
Ruma: No puedo devolverle esos años, pero a ti puedo enseñarte algo: a hacer una hoguera que puedas llevar contigo.
===

title: Ruma_Cuenta
---
Ruma: Una hoguera arde una noche entera. Dormir {tecla("gather")} junto a ella te devuelve las fuerzas, estés donde estés. #signos:fire
===

title: Ruma_Gracias
---
Ruma: Mi taller... Aquí dentro se me ocurren cosas. Llevaba años con la cabeza llena y las manos vacías.
Ruma: Gracias por tu esfuerzo. Entra cuando quieras: allí te hago hogueras, y te enseño a hacer vallas, carteles y bancos. #signos:fire
===

title: Ruma_Banco
---
Ruma: En este banco invento cosas. Háblame {tecla("gather")} y elige qué hacer: lo que hagas lo llevas en el inventario, y desde allí lo pones donde quieras.
===
```
<!-- /código -->

<!-- código: data/dialogos/dako.yarn -->
**`data/dialogos/dako.yarn`**

```text
// Dako, el cazador: enseña la lanza y quiere un ahumadero. Lleva desde el
// invierno largo siguiendo al oso que echó al clan del claro.

title: Dako_Conoce
---
Dako: Quieto. No te muevas... Vale, era una ardilla. Perdona: son muchos años durmiendo con un ojo abierto.
Dako: Soy Dako, el cazador del clan. Fue un oso, ¿sabes? Uno enorme bajó al claro aquel invierno, y todos huyeron.
Dako: Lo sigo desde entonces. Pero eso es para otro día. Con una lanza tendrías carne de conejo y de ardilla.
===

title: Dako_Cuenta
---
Dako: Acércate despacio y contra el viento: un animal quieto es más fácil de cazar {tecla("gather")} que uno que huye. #signos:spear
===

title: Dako_Gracias
---
Dako: Un ahumadero. La carne aguantará el invierno colgada ahí, y ya no tendré que comerla cruda en el monte.
Dako: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne. #signos:spear
Dako: Y cuando estés listo, ven a hablarme del oso. Tengo un plan, y Ruma tendrá que echarnos una mano.
===

title: Dako_Banco
---
Dako: Aquí te hago una lanza cuando la necesites. Háblame {tecla("gather")} y elige qué fabricar.
===

title: Dako_Monton
---
Dako: Y ahí cuelga la carne, al humo. Deja la tuya {tecla("gather")}: la guardada la puedes gastar en cualquier sitio.
===
```
<!-- /código -->

<!-- código: data/dialogos/brak.yarn -->
**`data/dialogos/brak.yarn`**

```text
// Brak, el cocinero: no es del clan. Llega oliendo tu primera cosecha y
// quiere una cantina, donde cocina lo que siembras.

title: Brak_Conoce
---
Brak: ¡Ese olor! Trigo recién cortado... Llevo tres valles siguiéndolo con la nariz.
Brak: Soy Brak, y cocino. No soy de vuestro clan, pero un pueblo que siembra es un pueblo que necesita un cocinero.
Brak: Ayúdame a levantar una cantina y te cocino todo lo que coseches. Te lo prometo por mi cucharón.
===

title: Brak_Cuenta
---
Brak: Tráeme lo que coseches: con trigo, cebada, lentejas y guisantes hago platos que levantan a un muerto. #signos:plot,arrow,full
===

title: Brak_Gracias
---
Brak: ¡Mi cantina! Con su fuego y sus vasijas. Esta noche cena todo el pueblo, y tú el primero.
Brak: Gracias por tu esfuerzo. Entra siempre que quieras: allí te cocino, y puedes guardar tu cosecha. #signos:plot,arrow,full
===

title: Brak_Banco
---
Brak: Aquí, junto al fuego, te cocino lo que traigas. Háblame {tecla("gather")} y elige un plato: comértelo te devuelve las fuerzas al momento.
===

title: Brak_Monton
---
Brak: Y en esas vasijas puedes guardar tu cosecha. Déjala {tecla("gather")}: la guardada también me sirve para cocinar.
===
```
<!-- /código -->

### Fuera las columnas

Con todos en Yarn, a `Folk.KINDS` le sobran `says`, `meets`, `tells`,
`thanks`, `bench` y `heap`, y `Folk.column`, que las leía, ya no tiene a quién
leer. El comentario de `Dialogue` cambia a la vez.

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
## There are seven rows, six of them teachers and the seventh a cook, and that is on purpose:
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
## What they say is not here: everybody's words are a Yarn script
## (`Dialogue`, `data/dialogos/`), a node for each moment - meeting you, telling
## you about their trade, thanking you, showing you their bench and their heap.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` and `after` say when a teacher sets off to find you: `&"casa"` a
## little while after your house is finished, `&"cosecha"` after your first
## harvest, or `after` another teacher has taught you their tool, a little
## while after.
##
## `errand` is what they send you out for once they are settled (`Errand.KINDS`):
## something new for their trade, somewhere out in the world.
##
## `cooks` is the cook's instead of `teaches`: what he does at his bench is
## turn crops into dishes (`Dish.KINDS`).

## `invents` is the inventor's, besides his tool: at his bench he also makes
## the things you set down yourself (`Work.KINDS`).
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
	FISHER: {"name": "Ameka", "errand": Errand.SHELL, "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},
	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"}},
	ELDER: {"name": "Urko", "errand": Errand.YEW, "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3,
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
	MASON: {"name": "Tarsa", "errand": Errand.OBSIDIAN, "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3,
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "teaches": Toolkit.FIRE, "after": FARMER,
		"builds": House.INVENTOR, "site": World.VILLAGE[&"taller"], "invents": true,
		"works": {"props": [Harvestable.TREE, Harvestable.STUMP, Harvestable.WOOD],
			"chips": Puff.WOOD, "carries": &"wood"}},
	HUNTER: {"name": "Dako", "errand": Errand.ANTLERS, "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "teaches": Toolkit.SPEAR,
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true}},
	COOK: {"name": "Brak", "errand": Errand.HONEY, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2,
		"cooks": true, "comes": &"cosecha",
		"builds": House.CANTINA, "site": World.VILLAGE[&"cantina"]},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond; the farmer, who teaches the hoe after her and
## wants a granary; and the fire-keeper, who teaches the fire you can carry,
## invents things and wants a workshop to make them in.
const FISHER := 0
const FARMER := 1
const FIREKEEPER := 22
## The hunter, who comes last of all and teaches the spear.
const HUNTER := 23
## The cook, who comes after your first harvest, teaches nothing and wants a
## cantina, where he cooks what you grow (`cooks`, `Dish.KINDS`).
const COOK := 24

## The old man who lives at the edge of the clearing. Twenty, past the numbers
## kept for those waiting on their art, so his sheet (`villager_20.png`) takes
## nobody's.
const ELDER := 20
## The stonemason, who comes once Urko has taught you the axe, teaches the pick
## and wants a stoneyard: a workshop and a store for cut stone.
const MASON := 21

## How far a lesson has got, per teacher. Nothing at all is "not yet": they have
## not come. `COMING` is on the way to you, `ASKING` has told you what they want,
## `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered, so "has taught" is `>= TAUGHT`.
const COMING := 0
const ASKING := 1
const TAUGHT := 2
const BUILDING := 3
const HOUSED := 4


## What a teacher says when you first talk to them: who they are (`meets`, its
## pages) over the tool, and then what it is made of making it. The bill is the
## tool's own row, so the words, the pictures and the price cannot disagree.
static func asking(who: int, meets: Array) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	var pages := meets.duplicate()
	pages[-1] = pages[-1] + [tool]
	return pages + [[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)]
		+ Speech.signs(costs) + [&"arrow", tool]]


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

<!-- código: scripts/dialogue.gd -->
**`scripts/dialogue.gd`**

```gdscript
class_name Dialogue
extends YarnDialoguePresenter

## What people say, read out of Yarn Spinner scripts (`data/dialogos/`).
##
## Words are the one kind of content that is better written as a script than
## as a column: a line wants to be read beside the line before it, by somebody
## who is not reading GDScript. So a villager's moments - meeting you, telling
## you about their trade, thanking you, showing you their bench and their heap -
## are Yarn nodes, `<Name>_<Moment>`, and this node is the presenter that hears
## them. It shows nothing itself: it gathers every line of a node into the
## pages `Speech` already knows how to show (`lines`), so the balloon, the font
## and the pictograms are the game's, and Yarn only decides the words.
##
## A line's pictograms are its `#signos:` tag, `Bubble.GLYPHS` names with
## commas; a key is `{tecla("gather")}`, Yarn's own interpolation calling
## `KeyPad.keyed`, because `{gather}` on its own would be read as a variable.
## Everybody's words are here; `has` is for a moment not everybody has, like
## a heap to show in a room that keeps nothing.

## The Yarn project: every `.yarn` beside it.
const PROJECT := "res://data/dialogos/aldea.yarnproject"

## A `Folk.KINDS` column, as the moment a node is named after.
const MOMENTS := {&"meets": "Conoce", &"tells": "Cuenta", &"thanks": "Gracias",
	&"bench": "Banco", &"heap": "Monton"}

## The tag a line's pictograms are written in.
const SIGNS := "signos:"

var _runner := YarnDialogueRunner.new()
## The pages of the node being read.
var _pages: Array = []


func _ready() -> void:
	_runner.yarn_project = load(PROJECT)
	_runner.presenters = [self]
	add_child(_runner)
	_runner.add_function("tecla", _key)


## The node for what `who` says at `moment`.
static func node_of(who: int, moment: StringName) -> String:
	return "%s_%s" % [Folk.KINDS[who]["name"], MOMENTS[moment]]


## Whether a node is written.
func has(node: String) -> bool:
	return _runner.has_yarn_node(node)


## Every line of a node, a page each: its words first, then its pictograms.
## One reading at a time: a second waits for the first to finish.
func lines(node: String) -> Array:
	while _runner.is_running():
		await get_tree().process_frame
	_pages = []
	await _runner.run_dialogue(node)
	return _pages


func run_line(line: YarnLine, _token: YarnCancellationToken = null) -> void:
	var page: Array = [line.text_without_character_name]
	for tag in line.metadata:
		if tag.begins_with(SIGNS):
			page += Array(tag.trim_prefix(SIGNS).split(",")).map(
				func(sign: String) -> StringName: return StringName(sign))
	_pages.append(page)


## `{tecla("gather")}`: the key the action is on, as `KeyPad` writes it.
static func _key(action: String) -> String:
	return KeyPad.keyed("{%s}" % action)
```
<!-- /código -->

En `main.gd`, `_words` ya no tiene que elegir entre un nodo y una columna: lee
el nodo. `_show_round` pregunta solo a Yarn si hay montón que enseñar.

<!-- código: scripts/main.gd _words _show_round -->
**`scripts/main.gd`** (cambios)

```gdscript
## What `who` says at `moment` (`Dialogue.MOMENTS`), page by page: their Yarn
## node. `signs` go on the last page: what the game knows and the words do
## not, like a price or a tool.
func _words(who: int, moment: StringName, signs: Array = []) -> Array:
	var pages: Array = await _dialogue.lines(Dialogue.node_of(who, moment))
	pages[-1] = pages[-1] + signs
	return pages


## The first time in a teacher's finished building, they show you round it:
## first themselves - what talking to them at their bench is for - and then
## the store, each lit with its key while the rest goes dark. Every step checks
## he is still in the room, because he can walk out halfway through.
func _show_round(building: House, who: int) -> void:
	if not _thought.first(StringName("dentro_%d" % building.kind)):
		return
	var row: Dictionary = Folk.KINDS[who]
	await get_tree().create_timer(ROUND_LEAD).timeout
	var host := _village.host
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	host.look_at_cell(_player_cell())
	var makes: Variant = Toolkit.KINDS[row["teaches"]]["sign"] if row.has("teaches") \
		else Dish.ICONS[Dish.GUISO]
	await _speak(host, &"bench", [makes])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	_hud.spotlight(&"gather", "", host.voice())
	await _hud.spot_ended
	# A room that keeps nothing - Ruma's - has no heap to show.
	if not _dialogue.has(Dialogue.node_of(who, &"heap")):
		return
	# Talking opens the bench, which pauses everything: the store waits for it
	# to close, and for what they were saying to end.
	while get_tree().paused or (is_instance_valid(host) and host.voice().busy()):
		await get_tree().process_frame
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var signs := (building.row()["stores"] as Array).map(func(keeps: StringName) -> Variant:
		if keeps == Bag.SEEDS:
			return &"bag"
		return Dish.CROP_ICONS[Crop.TRIGO] if keeps == Bag.HARVEST else Handover.ICONS[keeps])
	await _speak(host, &"heap", signs + [&"arrow", &"store"])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var room := _room
	_hud.spotlight(&"gather", "", host.voice(), func() -> Rect2:
		return get_viewport().get_canvas_transform() * room.store_rect())
	await _hud.spot_ended
```
<!-- /código -->

### El fuego que nadie cuida

La historia empieza en la primera mañana. Entre «vaya noche he pasado» y «aquí
construiré mi casa», piensa en el fuego que tiene delante: arde, y no hay
nadie a su lado. Es una fila más de `Thought.HINTS` y una línea más en
`_wake`. La respuesta llega con Urko.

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
	&"fuego": {"says": "Este fuego arde y no hay nadie a su lado. Alguien lo aviva cada noche... pero ¿quién?",
		"draws": [&"fire"]},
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
```
<!-- /código -->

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
	# Then why he wants a house and where: three things said, standing still -
	# the night, the fire nobody is tending, the place - and then the plot
	# appears where he means as the camera goes in on it, and its board says
	# what it wants. Nothing he says lists materials: that is the board's.
	_handing = true
	_player.still = true
	await _muse(&"mala_noche")
	await _muse(&"fuego")
	await _muse(&"casa")
	_handing = false
	_player.still = false
	create_tween().tween_property(_house, "modulate:a", 1.0, SHOW_GO)
	_show_site(_house, PLOT_ZOOM)
```
<!-- /código -->

### Pruébalo

Empieza una partida nueva y escucha la primera mañana: son tres pensamientos
antes de que aparezca el solar. Termina la casa y espera a Urko. Su
presentación ocupa cuatro bocadillos antes de pedirte el precio del hacha.
Cada maestro que llega después cuenta su parte de la historia.

## El bocadillo de piedra

Desde la lección 12 los bocadillos se dibujan con código: un rectángulo del
color de la roca, un marco de una línea y un triángulo debajo. Se leen bien,
pero al lado de los personajes y los edificios de PixelLab parecen de otro
juego. Ahora que los diálogos son más largos (lección 53), el bocadillo se ve
mucho más, así que vamos a dibujarlo como el resto del arte.

### Una losa que se estira

El dibujo es una hoja de PixelLab (`create_ui_asset`): una losa de arenisca
con el borde cincelado y un pico abajo, pedida con el panel de los menús como
referencia de estilo. Los comandos están en el apéndice de arte.

Un bocadillo cambia de tamaño con cada frase, así que la losa no se puede
pintar tal cual. Se estira como los paneles de la lección 48: las esquinas se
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

### Los pensamientos, en la misma piedra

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

### Una cara nueva

Ya puestos, el pictograma de cansado (`tired` en `glyphs.png`) es nuevo: una
cara ocre despeinada, con ojeras y una gota de sudor, que se lee mejor que la
de antes. Es solo arte: se cambia su dibujo en `art_src` y se vuelve a montar
la hoja con el comando de siempre.

### Pruébalo

Habla con cualquiera: el bocadillo es ahora una losa de piedra, y crece con el
texto sin que el pico cambie. Los pensamientos de la primera mañana están en la
misma piedra. Cánsate del todo y verás la cara nueva.
