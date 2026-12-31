extends CanvasLayer

## The keys, from the menu, and the questions somebody stuck asks (`FAQ`). A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.
##
## It is no longer where you learn them, though - that is `thought.gd`, which
## tells you about a key at the moment it would be useful. This is the reference
## you come back to. `E` is one line: what it does depends on where you are and
## what you hold, and the action button always says it, so listing every case
## here was a second copy of that button that could only fall out of step.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["Mayús", "Correr, mientras la tengas pulsada (gasta aguante)"],
	["C", "Agacharse y andar a hurtadillas, o volver a andar"],
	["Clic izquierdo", "Ir hasta allí"],
	["Clic derecho", "Actuar, como la E, sobre lo que tengas al lado"],
	["E", "Actuar: lo que diga el botón de acción, abajo a la derecha"],
	["0 - 7", "Coger de la barra: manos vacías, una herramienta o el grano"],
	["M", "Mirar el mapa del mundo y dónde estás"],
	["I", "Abrir el inventario: personaje, mochila y semillas"],
	["R / rueda", "Girar la valla que llevas en las manos"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
]

## What the game does not say on its own, or says once and you missed: a
## question and its answer, a row each, under the second tab. It is the one
## place that explains how a thing works rather than which key does it, so it
## is written for somebody stuck, in the order they are likely to get stuck.
const FAQ := [
	["¿Cómo giro una valla?",
		"Coge la valla del inventario (I) para llevarla en las manos. Con la R o la rueda del ratón da la vuelta a los cuatro lados de la casilla; la sombra verde dice dónde irá, y la pones con la E o con el clic derecho. Con el hacha la vuelves a recoger."],
	["¿Cómo llegan los demás personajes?",
		"Urko llega cuando terminas tu casa. Cada vez que alguien te enseña su herramienta, al rato viene el siguiente: Tarsa, Ameka, Bruk, Ruma y Dako. Brak, el cocinero, llega después de tu primera cosecha. Siempre vienen a tu puerta: si no aparecen, vuelve a casa."],
	["¿Qué quiere decir la admiración sobre alguien?",
		"Que tiene algo para ti: un oficio que enseñarte, un encargo o una tarea. La admiración también sale en el mapa y en el minimapa."],
	["¿Cómo hago un encargo?",
		"Cuando un vecino tiene un encargo, te pide algo nuevo para su oficio, como tejo, obsidiana o lino, y te ofrece llevarte. Pulsa la E (Ir con...) y te acompaña hasta allí en ese momento; si te quedas atrás, te espera. Allí te espera también mientras lo coges, y se lo das sin volver al pueblo. Si te vas sin aceptar, te lo vuelve a pedir al día siguiente. Los encargos no salen en el mapa: el camino te lo enseña él."],
	["¿Para qué hablo con los vecinos?",
		"Para conocerlos. Cada día que hablas con alguien que ya vive en el pueblo te cuenta un poco más de su historia, y tú le contestas; cuando no le queda nada que contar, te dice lo que le pasa por la cabeza, según el tiempo o la hora. Al pasar a su lado te saludan, de uno en uno, cuando acaban su trabajo charlan entre ellos, y al atardecer, junto a la hoguera, cuentan historias si te sientas cerca."],
	["¿Cómo aprendo a hacer herramientas?",
		"Habla con quien la enseña: te dice qué materiales necesita. Vuelve con ellos y dáselos con la E. Después te pedirá ayuda con su casa, y en su banco te hará las herramientas que sabe."],
	["¿Cómo levanto un edificio?",
		"Acércate a su solar: el tablón dice lo que falta. Con la E le das lo que lleves (también lo que tengas en los almacenes) y, cuando no falte nada, otra E lo levanta."],
	["¿Cómo come el pueblo?",
		"Cada vecino con casa gasta algo de los almacenes, nunca de tu mochila: madera y piedra por cada casa en pie; pescado, carne y algo del campo por cada vecino. Se cobra al amanecer. El marcador junto al reloj dice lo que se come al día y, entre paréntesis, lo que hay guardado; haz clic en él para ver todos los almacenes. Si mañana va a faltar algo, el marcador lo pone en rojo con un aviso, y al atardecer te lo digo."],
	["¿Qué traen los vecinos al pueblo?",
		"Cada uno trae cinco cargas al día de lo suyo (menos, y más despacio, si el pueblo pasa hambre): Urko y Ruma madera, Tarsa piedra, Ameka pescado, Bruk hierba y Dako carne. Cada carga sale en el marcador del pueblo con un +1. Después pasean, van al estanque o charlan."],
	["¿Por qué hay una nube sobre los vecinos?",
		"El pueblo está enfadado: dos amaneceres seguidos faltó algo en los almacenes. El primero sólo se queda descontento y trabaja más despacio; enfadado trabaja aún menos, no da encargos ni te ayuda a construir. Llena lo que falta: el primer amanecer en que coman todo, se les pasa."],
	["¿Cómo guardo cosas en un almacén?",
		"Entra en el edificio terminado y pulsa la E junto al montón cuando se ilumine. Lo guardado se gasta igual que lo de la mochila, en cualquier sitio."],
	["¿Por qué no me cabe más en la mochila?",
		"La mochila tiene 8 huecos, y en cada uno cabe una pila de hasta 20 de una sola cosa: material, semilla, cosecha, plato, obra o hallazgo. En el pueblo, el botón Guardar todo del inventario lleva cada cosa a su almacén; lo guardado se gasta igual que lo de la mochila. Bruk te cose sacos con más: 16 y luego 24."],
	["Me he quedado sin fuerzas.",
		"Duerme con la E junto a una hoguera encendida (la del pueblo nunca se apaga) o en tu casa con el hogar encendido. Comer un plato de Brak o sentarte en un banco también te devuelve fuerzas."],
	["¿Cómo siembro?",
		"Con la azada ara una casilla de la llanura o de la marisma. Coge el grano (el 7, o desde el inventario) y pulsa la E sobre el surco. Los cultivos crecen con los días, también mientras duermes."],
	["¿Cómo cruzo el río?",
		"Por los vados, donde el agua cubre poco, o tendiendo un puente con la E desde la orilla: cada casilla cuesta madera."],
	["¿Dónde está cada vecino?",
		"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],
	["¿Cómo corro y para qué sirve ir agachado?",
		"Con Mayús pulsada corres casi el doble de rápido, pero gastas aguante (la barra azul del pie) y algo de energía. Se recupera solo poco después de parar; si la vacías, no puedes correr hasta que vuelva un poco, y andas más despacio. Cansado no se puede correr. Con la C te agachas y andas despacio: los animales, el oso y el homoterio no te ven hasta tenerte muy cerca."],
	["¿Qué son las barras de abajo?",
		"Cuatro: la energía (el rayo), el aguante para correr (el pie), el hambre (el cuenco) y el sueño (la luna). Se ponen rojas cuando queda poco."],
	["¿Cómo como?",
		"El hambre baja sola con el tiempo, y más durante la noche. Coge un pescado o un trozo de carne del inventario: junto a un fuego encendido la E lo asa, y lejos de un fuego te lo comes crudo, que llena poco. Lo asado y los platos del cocinero se comen con la E y llenan mucho más, y además dan energía. Con el hambre a cero, pierdes energía poco a poco."],
	["¿Y si no duermo?",
		"El sueño también baja solo. Dormir junto a un fuego lo llena del todo, y descansar en un banco un poco. Si llega a cero, te quedas dormido donde estés y despiertas al día siguiente con poca energía, porque en el suelo y sin fuego no se descansa."],
	["¿Qué es el homoterio?",
		"Un gran felino de colmillos de sable que cada día ronda un sitio distinto, lejos del pueblo. No se puede cazar: si te ve, te persigue, más rápido de lo que andas pero más despacio de lo que corres. Corre o pásale agachado. Si te alcanza, el zarpazo cuesta energía."],
	["¿Hay cuevas?",
		"Tres, al pie de los riscos grandes: entras andando por la boca. Dentro está oscuro y los pasillos son un laberinto; en los fondos sin salida hay rocas y obsidiana que picar (mejor con el pico). Lo que picas vuelve a estar a los tres días. Para salir, vuelve al pasillo por el que entraste, donde entra la luz del día."],
	["¿Llueve?",
		"Cada día hay una posibilidad entre diez de que llueva, hasta el amanecer siguiente. El reloj lo dice. Por ahora la lluvia no cambia nada más."],
	["¿Para qué sirven los fósiles?",
		"Son la moneda del mercado. Te los dan a veces al terminar un encargo, al cazar el oso, al acabar el mamut, y aparecen de vez en cuando en las rocas de las cuevas. Cuántos llevas lo dice el inventario (I), junto a la mochila."],
	["¿Dónde está el mercado y qué venden?",
		"En la costa del sureste, al final del camino del sur: tres puestos alrededor de un fuego que nunca se apaga. Habla con un mercader con la E. Venden cosas raras que se compran una vez y valen para siempre: un odre (recuperas antes el aliento), un amuleto de colmillo (las fieras te ven desde menos lejos), una piedra de fuego (enciendes hogueras sin madera) y unas sandalias (andas y corres más deprisa)."],
]

const KEY_TONE := Color(1.00, 0.87, 0.55)
## How wide an answer is wrapped, and how tall the list of questions may grow
## before it scrolls.
const FAQ_WIDTH := 520.0
const FAQ_TALL := 330.0
## The tabs' pictures, PixelLab's like the menu's: a handprint on a stone for
## the keys, a question mark cut in one for the questions.
const TAB_ICONS := [preload("res://assets/ui/icon_menu_keys.png"),
	preload("res://assets/ui/icon_menu_faq.png")]

@onready var _table: GridContainer = $Center/Panel/Box/Table
@onready var _back: Button = $Center/Panel/Box/Back

var _was_focused: Control = null
## The two tabs, the keys and the questions, and the list under the second.
var _tabs: HBoxContainer
var _faq: ScrollContainer


func _ready() -> void:
	visible = false
	_back.pressed.connect(close)
	for row in KEYS:
		var key := Label.new()
		key.text = row[0]
		key.modulate = KEY_TONE
		_table.add_child(key)
		var what := Label.new()
		what.text = row[1]
		_table.add_child(what)
	_build_faq()
	_show(false)


## The tabs over the table and the questions under it, built here rather than
## in the scene: they are a list of rows like the keys.
func _build_faq() -> void:
	var box := _table.get_parent()
	_tabs = HBoxContainer.new()
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 8)
	for tab: Array in [["Teclas", false], ["Preguntas", true]]:
		var button := Button.new()
		button.text = tab[0]
		button.icon = TAB_ICONS[int(tab[1])]
		button.toggle_mode = true
		button.pressed.connect(_show.bind(tab[1]))
		_tabs.add_child(button)
	box.add_child(_tabs)
	box.move_child(_tabs, _table.get_index())
	_faq = ScrollContainer.new()
	_faq.custom_minimum_size = Vector2(FAQ_WIDTH + 16.0, FAQ_TALL)
	_faq.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	for row: Array in FAQ:
		var question := Label.new()
		question.text = row[0]
		question.modulate = KEY_TONE
		list.add_child(question)
		var answer := Label.new()
		answer.text = row[1]
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		answer.custom_minimum_size.x = FAQ_WIDTH
		list.add_child(answer)
		list.add_child(Control.new())
	_faq.add_child(list)
	box.add_child(_faq)
	box.move_child(_faq, _table.get_index() + 1)


## One tab or the other: the keys, or the questions.
func _show(questions: bool) -> void:
	_table.visible = not questions
	_faq.visible = questions
	_faq.scroll_vertical = 0
	for i in _tabs.get_child_count():
		var button: Button = _tabs.get_child(i)
		button.set_pressed_no_signal(i == int(questions))


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Remember what had the keyboard, so closing this hands it back rather than
	# leaving the menu with nothing selected.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_show(false)
	_back.grab_focus()


func close() -> void:
	visible = false
	if _was_focused:
		_was_focused.grab_focus()
