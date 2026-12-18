# 38. Diálogos en Yarn
<!-- {% raw %} -->

Hasta ahora todo lo que dice un aldeano es una columna de `Folk.KINDS`: `meets`
cuando te conoce, `tells` cuando le hablas, `thanks` cuando le terminas su casa,
`bench` y `heap` cuando te enseña su taller. Funciona, pero un diálogo escrito
dentro de una tabla de GDScript es incómodo de leer, y más incómodo todavía de
escribir para alguien que no programa. Además, en cuanto una conversación tenga
que cambiar según lo que hayas hecho (si ya tienes hacha, si es de noche...),
una columna se queda corta.

[Yarn Spinner](https://yarnspinner.dev) es una herramienta hecha justo para eso:
los diálogos se escriben en ficheros `.yarn`, casi como un guion de teatro, y
el juego los lee. En esta lección pasamos a Yarn las palabras de **Urko**, y
solo las suyas. El resto de los aldeanos sigue con sus columnas. Lo que se
aprende con uno vale para todos, y se pueden ir pasando de uno en uno.

## Instalar Yarn Spinner

Yarn Spinner tiene una versión para Godot escrita en GDScript, así que no hace
falta el Godot con .NET. Es un *addon*: código de otros que se copia dentro del
proyecto, igual que copiaste el arte en la lección 0.

1. Descarga el repositorio
   [YarnSpinner-Godot-GDScript](https://github.com/YarnSpinnerTool/YarnSpinner-Godot-GDScript)
   y copia su carpeta `addons/yarn_spinner/` dentro de una carpeta `addons/` en
   la raíz del proyecto. Este juego usa la versión 3.3.2.
2. En Godot, **Proyecto → Configuración del proyecto → Plugins**, activa
   **Yarn Spinner**.
3. Yarn Spinner traduce los `.yarn` cuando Godot los importa, con un programa
   aparte, `ysc`, que se instala con .NET. En macOS:

   ```bash
   brew install --cask dotnet-sdk
   dotnet tool install -g YarnSpinner.Console
   ```

   En Windows o Linux, instala el SDK de .NET de su página y ejecuta la misma
   segunda línea. El addon busca `ysc` solo en `~/.dotnet/tools`. Si en el
   inspector de un `.yarnproject` ves «No compiler available», es que no lo ha
   encontrado.

La licencia de Yarn Spinner permite usarlo gratis en un juego y en un curso.
Lo que pide a cambio es que aparezca en los créditos, junto al motor y las
demás herramientas.

## El guion de Urko

Un fichero `.yarn` está hecho de **nodos**: un título, `---`, las líneas, y `===`
para cerrar. Cada línea puede empezar por quién habla (`Urko:`) y acabar en
**etiquetas** (`#algo`), que Yarn no enseña pero el juego puede leer. Haremos un
nodo por cada momento en que Urko habla, con el nombre de la persona y el
momento: `Urko_Conoce`, `Urko_Cuenta`, `Urko_Gracias`, `Urko_Banco` y
`Urko_Monton`.

Dos cosas hay que pasarlas a la forma de Yarn:

- **Los dibujos.** La columna `says` de Urko, los pictogramas que acompañan a sus
  palabras, pasa a ser una etiqueta `#signos:` en las líneas que los llevaban:
  `#signos:wood,arrow,axe`.
- **Las teclas.** Para Yarn, `{...}` dentro de una línea es una expresión, así
  que `{gather}` daría error: buscaría una variable que no existe. En su lugar
  escribimos `{tecla("gather")}`, que llama a una función del juego que devuelve
  «(E)».

Crea la carpeta `data/dialogos/` y dentro `urko.yarn`:

<!-- código: data/dialogos/urko.yarn -->
**`data/dialogos/urko.yarn`**

```text
// Urko, el carpintero: enseña el hacha y quiere una carpintería.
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
```
<!-- /código -->

Yarn no lee los `.yarn` sueltos: los reúne un **proyecto**, un `.yarnproject`
que dice qué ficheros entran (`sourceFiles`) y en qué idioma están escritos.
Es lo que Godot importa, y el que pasará cualquier `.yarn` nuevo que pongas en
la carpeta. Escríbelo con las tres primeras claves. La cuarta, `definitions`,
la añade el plugin la primera vez que lo importa: apunta a `aldea.ysls.json`,
un fichero que genera él mismo con las funciones que encuentra en tu código
(como `tecla`), para que `ysc` sepa qué devuelve cada una. Ese fichero se
rehace en cada importación, así que no hace falta guardarlo.

<!-- código: data/dialogos/aldea.yarnproject -->
**`data/dialogos/aldea.yarnproject`**

```json
{
    "projectFileVersion": 5,
    "sourceFiles": [
        "*.yarn"
    ],
    "baseLanguage": "es",
    "definitions": [
        "${workspaceRoot}/data/dialogos/aldea.ysls.json"
    ]
}
```
<!-- /código -->

## El presentador

Yarn Spinner trae su propia caja de diálogo, pero nosotros ya tenemos una: el
`Speech` de la lección 19, con su fuente de píxeles y sus pictogramas. Así que
no usamos la suya. Lo que lee el guion es un **`YarnDialogueRunner`**, y le
entrega cada línea a un **presentador**, un nodo que hereda de
`YarnDialoguePresenter` y decide qué hacer con ella en `run_line`.

El nuestro, `Dialogue`, no enseña nada. Junta las líneas de un nodo en las
mismas páginas que `Speech.say` ya sabía mostrar: las palabras primero (sin el
`Urko:` del principio) y después los dibujos de su etiqueta. Como `run_line`
vuelve enseguida, el runner pasa solo a la línea siguiente, y `lines` devuelve
todas las páginas cuando el nodo termina. `has` dice si un nodo existe: así el
juego sabe quién tiene guion y quién sigue con sus columnas. La función
`tecla` se registra con `add_function`, y Yarn la puede llamar desde cualquier
línea.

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
## Anybody without a node keeps their words in `Folk.KINDS` (`has`).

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

Añádelo a `scenes/main.tscn` como un `Node` hijo de `Main`, justo después de
`Sound`, con `dialogue.gd` de script:

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="PackedScene" path="res://scenes/map_screen.tscn" id="11_map"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="12_jukebox"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]
[ext_resource type="Script" path="res://scripts/plot.gd" id="14_plot"]
[ext_resource type="PackedScene" path="res://scenes/bench.tscn" id="15_bench"]
[ext_resource type="PackedScene" path="res://scenes/slots.tscn" id="16_slots"]
[ext_resource type="Script" path="res://scripts/dialogue.gd" id="17_dialogue"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("12_jukebox")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Dialogue" type="Node" parent="."]
script = ExtResource("17_dialogue")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Plot" type="Node2D" parent="."]
script = ExtResource("14_plot")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="Slots" parent="." instance=ExtResource("16_slots")]

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Urko sin columnas

En la fila de Urko desaparecen `says`, `meets`, `tells`, `thanks`, `bench` y
`heap`: todo eso está ahora en su guion. `Folk.telling` se va, y en su lugar
`column` da las palabras de un momento a quien aún no tiene guion, en el mismo
formato de páginas que `Dialogue.lines`. `asking` ya no busca `meets` en la
tabla: recibe las páginas de la presentación y les añade el dibujo de la
herramienta y la página del precio.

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
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words. `meets` is how they introduce
## themselves the first time, over the tool they have come to teach. Somebody
## whose words are written in Yarn (`Dialogue`, `data/dialogos/`) has none of
## these columns: Urko, so far.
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
		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"meets": "Soy Ameka. En el agua hay peces, y con una caña puedes sacarlos. Yo sé hacerlas.",
		"tells": "Los peces se mueven: si dejan de picar, prueba más allá en la orilla.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi pesquero. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado.",
		"bench": "Aquí te hago una caña cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas rejillas puedes dejar tu pescado. Acércate con él y déjalo {gather}: lo guardado lo puedes gastar en cualquier sitio.",
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},
	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"meets": "Soy Bruk. Con una azada abres surcos en la tierra y puedes sembrar.",
		"tells": "Ara {gather} con la azada, siembra {gather} y espera unos días: la cosecha te da más semillas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi granero. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba.",
		"bench": "Aquí te hago una azada cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas tinajas puedes guardar tus semillas y tu hierba. Acércate y déjalas {gather}: lo guardado lo puedes sembrar o gastar en cualquier sitio.",
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"}},
	ELDER: {"name": "Urko", "errand": Errand.YEW, "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3,
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
	MASON: {"name": "Tarsa", "errand": Errand.OBSIDIAN, "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"meets": "Soy Tarsa. Urko me ha hablado de ti. Con un pico sacarás piedra de las rocas sin dejarte las manos.",
		"tells": "Trabajo la piedra. Si necesitas otro pico, búscame en la cantería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantería. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra.",
		"bench": "Aquí te hago un pico cuando lo necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ese montón es para tu piedra. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego e invento cosas. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi taller. Entra cuando quieras: allí te hago hogueras, y te enseño a hacer vallas, carteles y bancos.",
		"bench": "En este banco invento cosas. Háblame {gather} y elige qué hacer: lo que hagas lo llevas en el inventario, y desde allí lo pones donde quieras.",
		"builds": House.INVENTOR, "site": World.VILLAGE[&"taller"], "invents": true,
		"works": {"props": [Harvestable.TREE, Harvestable.STUMP, Harvestable.WOOD],
			"chips": Puff.WOOD, "carries": &"wood"}},
	HUNTER: {"name": "Dako", "errand": Errand.ANTLERS, "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"meets": "Soy Dako, cazador. Con una lanza puedes cazar conejos y ardillas, y tener carne.",
		"tells": "Acércate despacio: un animal quieto es más fácil de cazar {gather} que uno que huye.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi ahumadero. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne.",
		"bench": "Aquí te hago una lanza cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ahí cuelga la carne. Acércate con la tuya y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true}},
	COOK: {"name": "Brak", "errand": Errand.HONEY, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2, "says": [&"plot", &"arrow", &"full"],
		"cooks": true, "comes": &"cosecha",
		"meets": "Soy Brak, cocinero. ¡Has sacado tu primera cosecha! Si me ayudas a levantar una cantina, te cocino lo que siembres.",
		"tells": "Tráeme lo que coseches: con trigo, cebada, lentejas y guisantes te hago platos que te devuelven las fuerzas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantina. Entra siempre que quieras: allí te cocino, y puedes guardar tu cosecha.",
		"bench": "Aquí, junto al fuego, te cocino lo que traigas. Háblame {gather} y elige un plato: comértelo te devuelve las fuerzas al momento.",
		"heap": "Y en esas vasijas puedes guardar tu cosecha. Acércate con ella y déjala {gather}: la guardada también me sirve para cocinar.",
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


## What they say at `moment` (`meets`, `tells`, `thanks`, `bench`, `heap`), for
## somebody whose words are still columns: one page, keys written in, and what
## they are about in pictures when they tell you about it or thank you.
static func column(who: int, moment: StringName) -> Array:
	var page: Array = [KeyPad.keyed(KINDS[who][moment])]
	if moment in [&"tells", &"thanks"]:
		page += KINDS[who]["says"]
	return page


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

En `main.gd`, todo lo que decía una columna pasa por `_words`: si la persona
tiene nodo, sus páginas salen de Yarn, y si no, de la columna. Los dibujos que
sabe el juego y no el guion (el precio, la herramienta, lo que guarda un
almacén) se añaden a la última página. Leer el guion lleva un instante, así que
`_words` se espera con `await`, y `_speak` comprueba después que la persona
sigue ahí antes de hacerla hablar. Ten en cuenta que en ese instante el
aldeano ha podido desaparecer de la zona cargada.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _map: CanvasLayer = $MapScreen
## What people say, out of their Yarn scripts.
@onready var _dialogue: Dialogue = $Dialogue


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
	# Back from an errand with what they wanted: that first. Then, out of doors,
	# a settled villager with nothing asked of you lately sends you on one.
	if _errands.has(who) and _errands[who]["found"]:
		_deliver(who, person)
		return
	# Dako and his bear: the one in the trap first, then the hunt itself.
	if who == Folk.HUNTER and person != _village.host:
		if _bear.get("stage", -1) == Bear.CAUGHT:
			_bear_home(person)
			return
		if _bear_due() and _ask_bear(person):
			return
	# Tarsa and her mammoth, once she has her stoneyard.
	if who == Folk.MASON and person != _village.host and _statue_due() \
			and _propose_statue(person):
		return
	if _errand_due(who, person):
		_send_on_errand(who, person)
		return
	# Taught you before he had a building to ask for - a game from before Ruma
	# had his workshop: the building now.
	if row.has("teaches") and row.has("builds") and state == Folk.TAUGHT and not site:
		_found_site(who)
		_refresh_craft()
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
		return
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([["Mi %s aún está a medias. Acércate al sitio: el cartel de la obra te dice lo que le falta." % site.row()["name"],
			&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if (row.has("teaches") or row.has("cooks")) and state >= Folk.TAUGHT \
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
	# Somebody who comes to you for a building and has nothing to teach first:
	# who they are, and straight on to the building.
	if not row.has("teaches") and row.has("builds") and state < Folk.BUILDING:
		_commission(who, person)
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		_speak(person, &"tells")
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		var meets := await _words(who, &"meets")
		if is_instance_valid(person):
			person.say(Folk.asking(who, meets))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)


## What `who` says at `moment` (a column of `Folk.KINDS`), page by page: their
## Yarn node if they have one, else the column. `signs` go on the last page:
## what the game knows and the words do not, like a price or a tool.
func _words(who: int, moment: StringName, signs: Array = []) -> Array:
	var node := Dialogue.node_of(who, moment)
	var pages: Array = await _dialogue.lines(node) if _dialogue.has(node) \
		else [Folk.column(who, moment)]
	pages[-1] = pages[-1] + signs
	return pages


## Has somebody say it, if they are still about once it has been read.
func _speak(person: Villager, moment: StringName, signs: Array = []) -> void:
	var pages := await _words(person.who, moment, signs)
	if is_instance_valid(person):
		person.say(pages)


## The cook's first words: who he is and what he wants, and the cantina is
## staked out there and then - before the words, like a teacher's building
## (`_learn`), so a game saved while he talks has somewhere to build.
func _commission(who: int, person: Villager) -> void:
	_found_site(who)
	_refresh_craft()
	await _speak(person, &"meets", [&"house", &"arrow", &"plot"])
	if not is_instance_valid(person):
		return
	await person.finished_speaking
	if not is_instance_valid(person):
		return
	await _show_site(_sites[who])
	if is_instance_valid(person):
		_ask_for_a_house(who, person)


## Sends you off for their find: somewhere new each time, out in its zones,
## standing there from now on and followed on the map and the HUD.
func _send_on_errand(who: int, person: Villager) -> void:
	var kind: int = Folk.KINDS[who]["errand"]
	var cell := Errand.spot(kind, _rng)
	if cell == Errand.NOWHERE:
		_speak(person, &"tells")
		return
	_errands[who] = {"find": kind, "cell": cell, "found": false}
	_place_find(who)
	_tracking = Errand.MISSION + who
	_refresh_craft()
	person.say([[KeyPad.keyed(Errand.KINDS[kind]["asks"] + " Te marco en el mapa {map} dónde está."),
		Errand.icon(kind), &"arrow", preload("res://assets/ui/icon_map.png")]])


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
	await _speak(person, &"thanks")
	if not is_instance_valid(person):
		return
	await person.finished_speaking
	_village.send_home(who)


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
	if not row.has("heap") and not _dialogue.has(Dialogue.node_of(who, &"heap")):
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

## Pruébalo

Pulsa **F5** y juega hasta que llegue Urko. Sus frases tienen que ser las de
siempre, pero ahora salen de `urko.yarn`. Cambia una en el fichero, guarda, y
la próxima vez que hables con él dirá la nueva. Si no la dice, selecciona
`aldea.yarnproject` y pulsa **Reimportar** en el panel Importar. Tarsa y los
demás siguen hablando por su columna.

Para pasar a otro aldeano, escribe su `.yarn` con los mismos nodos y quita sus
columnas de `Folk.KINDS`. No hay que tocar más código.

## Fin

Eso es todo. Has construido, desde un proyecto vacío, un mundo de 280×280 casillas
que no se guarda en ningún sitio porque se calcula, un cavernícola que anda, tala,
pica, pesca, siembra, caza, come, explora y duerme junto al fuego, un pueblo de maestros que
llegan de uno en uno, un cocinero, un oso al que seguirle el rastro, un mamut que
reconstruir hueso a hueso, herramientas de maestro, y la casa, los talleres y los almacenes que les
levantas.

Si vas a seguir por tu cuenta, el patrón que más te va a servir es el que se ha
repetido en casi todas las lecciones: las variantes son filas de una tabla, no
ramas del código. Un cultivo, un maestro, un plato, una zona o una herramienta
nueva deberían ser una fila más. Y las palabras, un nodo más en un guion de Yarn.
`main.gd` sigue siendo el único sitio que gasta, cobra y apunta lo que has
cambiado; todo lo demás avisa hacia arriba con señales.

Para exportar el juego, recuerda añadir `data/*.txt` al filtro de inclusión de la
exportación: las rutinas y los lugares no son recursos y Godot no los incluye solo.

<!-- {% endraw %} -->
