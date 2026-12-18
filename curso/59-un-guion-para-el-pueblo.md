# 59. Un guion para el pueblo

En la lección 38 pasamos a Yarn las palabras de Urko, y solo las suyas: «lo
que se aprende con uno vale para todos». Ha llegado el momento de pasar a los
demás. Y ya que cada uno va a tener su guion, vamos a aprovecharlo para que
digan algo más que instrucciones. Hasta ahora cada maestro se presentaba con
una frase y te pedía materiales. Ahora el pueblo tiene una historia, y cada uno
cuenta su parte.

## La historia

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

## Un guion por persona

Cada maestro tiene su fichero en `data/dialogos/`, con los mismos cinco nodos
que el de Urko: `Conoce`, `Cuenta`, `Gracias`, `Banco` y `Monton`. Ruma no
tiene `Monton`, porque su taller no guarda nada. El `.yarnproject` ya recoge
todos los `.yarn` de la carpeta, así que no hay que tocarlo.

Lo que más cambia es la longitud. Una columna de `Folk.KINDS` era una sola
página; un nodo de Yarn tiene tantas como líneas. Ahora la presentación de un
maestro son tres o cuatro bocadillos, que se escriben letra a letra (lección
56) y pasan con cualquier tecla, como las escenas de una película. Al final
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

## Fuera las columnas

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

## El fuego que nadie cuida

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

## Pruébalo

Empieza una partida nueva y escucha la primera mañana: son tres pensamientos
antes de que aparezca el solar. Termina la casa y espera a Urko. Su
presentación ocupa cuatro bocadillos antes de pedirte el precio del hacha.
Cada maestro que llega después cuenta su parte de la historia.
