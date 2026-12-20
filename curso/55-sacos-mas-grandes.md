# 55. Sacos más grandes

Diez de cada cosa es poco cuando el pueblo ya pide obras de veinte troncos. En
esta lección Bruk, el de las hierbas, aprende a coser sacos de lino. Hay dos,
uno detrás de otro: el **saco de lino** deja llevar quince de cada cosa, y el
**saco grande**, veinte. Se pagan con lo que da su campo, lino y hierba, y cada
uno cuesta justo lo que cabe en esa parte de la bolsa antes de comprarlo (el
lino comparte hueco con la hierba): 5 y 5 el primero, 8 de lino y 7 de hierba
el segundo. Cambias una bolsa llena de lo suyo por una bolsa más grande.

## El saco es una tabla

Como las herramientas de maestro, los sacos son filas de una tabla,
`Bag.SACKS`: lo que cabe, el precio, qué hace y su dibujo. Los dos iconos son
dos `create_image_pixen` de PixelLab (ver el apéndice de arte). `sacks` cuenta
cuántos has comprado, y `carry` es lo que cabe en el que llevas.

`CARRY` sigue existiendo: es la bolsa con la que empiezas, y la medida de un
montón lleno en los almacenes. Pero ningún límite lo pregunta ya: `room`,
`give_find`, `give_seed`, `seeds_full` y `give_harvest` preguntan `carry`. Así
el saco nuevo vale para todo, materiales, semillas, cosecha y hallazgos. Se
guarda con la partida, y una partida de antes empieza con el saco de siempre.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling. It is the bag he starts
## with: Bruk sews bigger ones (`SACKS`), and `carry` is what the one on his
## back holds.
const CARRY := 10

## The sacks Bruk sews (`Folk.KINDS`' `sacks`), one after the other: how much
## of each thing the new one holds, and its price in flax and herbs - his own
## field's, and each a full part of the bag before it (flax shares the herb's),
## so buying one is a bag of his stuff swapped for a bigger bag. A row on his
## bench past everything else (`SACK_ROW` + its number).
const SACKS := [
	{"name": "Saco de lino", "carry": 15, "costs": {&"flax": 5, &"herb": 5},
		"does": "Caben quince de cada cosa en vez de diez.",
		"icon": preload("res://assets/ui/icon_sack_15.png")},
	{"name": "Saco grande", "carry": 20, "costs": {&"flax": 8, &"herb": 7},
		"does": "Caben veinte de cada cosa.",
		"icon": preload("res://assets/ui/icon_sack_20.png")},
]
const SACK_ROW := 300


var masters := {}
## How many of Bruk's `SACKS` you have bought, and so how much of each thing
## fits on your back: every limit of the bag asks this, never `CARRY`.
var sacks := 0
var carry: int:
	get:
		return CARRY if sacks == 0 else SACKS[sacks - 1]["carry"]


## How many more of a material fit on your back: `carry` less everything
## carried that shares its part of the bag (`SHARES`).
func room(resource: StringName) -> int:
	return carry - load_of(resource)


## Puts finds in the bag, as many as fit (`carry` of each, like materials), and
## says how many went in.
func give_find(find: int, amount: int) -> int:
	var room := mini(amount, carry - finds.get(find, 0))
	if room > 0:
		finds[find] = finds.get(find, 0) + room
	return maxi(room, 0)


## Into the bag, as much as fits. The first seed you ever see is the one the hoe
## is set to, so that finding one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room: int = carry - seeds.get(kind, 0)
	if room > 0:
		seeds[kind] = seeds.get(kind, 0) + mini(amount, room)
	if sowing == Crop.NONE:
		sowing = kind


## Whether there is no room on your back for any more of this crop's grain.
func seeds_full(kind: int) -> bool:
	return seeds.get(kind, 0) >= carry


## Into the bag, as much of a harvest as fits.
func give_harvest(kind: int, amount: int) -> void:
	var room: int = carry - harvest.get(kind, 0)
	if room > 0:
		harvest[kind] = harvest.get(kind, 0) + mini(amount, room)


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks}


## And back.
func restore(data: Dictionary) -> void:
	# Games saved before oak and obsidian were materials have none of them: the
	# saved bag goes over the noughts, not in place of them.
	for resource: StringName in data["carried"]:
		carried[resource] = data["carried"][resource]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	seed_store = data["seed_store"]
	sowing = data["sowing"]
	# Games saved before the cantina have no harvest in them: nothing yet.
	harvest = data.get("harvest", {})
	harvest_store = data.get("harvest_store", {})
	dishes = data.get("dishes", {})
	finds = data.get("finds", {})
	finds_given = data.get("finds_given", {})
	# Games saved before Ruma's workshop have made nothing of his.
	works = data.get("works", {})
	placing = data.get("placing", Work.FENCE)
	# Games saved before the masters' tools have none of them.
	masters = data.get("masters", {})
	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)
```
<!-- /código -->

## Quién los cose

Bruk tiene una columna nueva en `Folk.KINDS`, `sacks`:

<!-- código: scripts/folk.gd -->
**`scripts/folk.gd`** (cambios)

```gdscript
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
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE, "sacks": true,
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
```
<!-- /código -->

Y su banco la lee: después de su herramienta y del arado, ofrece **el siguiente**
saco que no tienes, en la fila `Bag.SACK_ROW` más su número. Como
`SACK_ROW` es mayor que `Toolkit.MASTER_ROW`, se pregunta antes. La fila dice
qué hace el saco, igual que la de una herramienta de maestro.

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
## The cook's bench is the same screen with dishes on it instead of a tool
## (`Folk.KINDS`' `cooks`, `Dish.KINDS`): priced in crops, and nothing to renew.
## The inventor's has his tool and, under it, the things you set down yourself
## (`invents`, `Work.KINDS`), each keyed past every tool (`Work.ROW`). Under
## a teacher's tool, the master's version of it (`Toolkit.MASTERS`), keyed past
## those (`Toolkit.MASTER_ROW`); and at Bruk's, the next of his sacks
## (`Bag.SACKS`), past those (`Bag.SACK_ROW`).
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

## Toolkit (or Dish) kind -> [row, price label, button], for whoever is at the
## bench now, and whether it is the cook's.
var _rows := {}
var _cooks := false
## What the villagers keep of your errands (`Bag.finds_given`): what a master's
## tool is paid in besides materials.
var _finds := {}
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


## Opens on `who`'s bench, with what you have (`stock`), the tools you carry
## and the crops you have (`harvest`), which are what the cook's prices are in;
## an inventor offers the `works` asked for, not always all of them. A teacher
## also offers the master's version of their tool (`Toolkit.MASTERS`) until you
## have it (`masters`), priced partly in `finds`; one who `sacks` the next of
## `Bag.SACKS`, past the `sacks` you have.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := Work.KINDS.keys(), finds := {}, masters := {}, sacks := 0) -> void:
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
	_cooks = row.has("cooks")
	var kinds: Array = Dish.KINDS.keys() if _cooks else [row["teaches"]]
	if row.has("invents"):
		kinds += works.map(func(work: int) -> int: return Work.ROW + work)
	if row.has("teaches") and Toolkit.MASTERS.has(row["teaches"]) \
			and not masters.has(row["teaches"]):
		kinds.append(Toolkit.MASTER_ROW + row["teaches"])
	if row.get("sacks", false) and sacks < Bag.SACKS.size():
		kinds.append(Bag.SACK_ROW + sacks)
	_finds = finds
	for kind: int in kinds:
		_rows[kind] = _build_row(kind)
	show_state(stock, tools, harvest)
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
func show_state(stock: Dictionary, tools: Dictionary, harvest := {}) -> void:
	for kind: int in _rows:
		if _cooks:
			var price: Dictionary = Dish.KINDS[kind]["costs"]
			var short := Bag.missing(harvest, price)
			_rows[kind][1].text = Dish.bill(price) if short.is_empty() \
				else "%s (faltan %s)" % [Dish.bill(price), Dish.listed(short)]
			_rows[kind][2].disabled = not short.is_empty()
			continue
		if kind >= Bag.SACK_ROW:
			var cost: Dictionary = Bag.SACKS[kind - Bag.SACK_ROW]["costs"]
			var lack := Bag.missing(stock, cost)
			_rows[kind][1].text = Bag.bill(cost) if lack.is_empty() \
				else "%s (%s)" % [Bag.bill(cost), Bag.lacking(lack).to_lower()]
			_rows[kind][2].disabled = not lack.is_empty()
			continue
		if kind >= Toolkit.MASTER_ROW:
			var master: Dictionary = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]
			# Some are all materials now: no finds, and no " + " after them.
			var bill := Bag.bill(master["costs"])
			if not master["finds"].is_empty():
				bill += " + " + Toolkit.finds_bill(master["finds"])
			var short := Bag.missing(stock, master["costs"])
			var far := Bag.missing(_finds, master["finds"])
			var lacking := PackedStringArray()
			if not short.is_empty():
				lacking.append(Bag.lacking(short).to_lower())
			if not far.is_empty():
				# Finds are not bought: they come from errands, so say so.
				lacking.append("y " + Toolkit.finds_bill(far) + " de un encargo" if lacking.size()
					else "falta " + Toolkit.finds_bill(far) + " de un encargo")
			_rows[kind][1].text = bill if lacking.is_empty() \
				else "%s (%s)" % [bill, " ".join(lacking)]
			_rows[kind][2].disabled = not (short.is_empty() and far.is_empty())
			continue
		if kind >= Work.ROW:
			var price: Dictionary = Work.KINDS[kind - Work.ROW]["costs"]
			var lacking := Bag.missing(stock, price)
			_rows[kind][1].text = Bag.bill(price) if lacking.is_empty() \
				else "%s (%s)" % [Bag.bill(price), Bag.lacking(lacking).to_lower()]
			_rows[kind][2].disabled = not lacking.is_empty()
			continue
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
	if _cooks:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Dish.ICONS[kind]
	elif kind >= Bag.SACK_ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Bag.SACKS[kind - Bag.SACK_ROW]["icon"]
	elif kind >= Toolkit.MASTER_ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["icon"]
	elif kind >= Work.ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Work.icon(kind - Work.ROW)
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	if _cooks:
		title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
	elif kind >= Bag.SACK_ROW:
		title.text = Bag.SACKS[kind - Bag.SACK_ROW]["name"]
	elif kind >= Toolkit.MASTER_ROW:
		title.text = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["name"]
	elif kind >= Work.ROW:
		title.text = Work.KINDS[kind - Work.ROW]["name"]
	else:
		title.text = Toolkit.KINDS[kind]["name"]
	var price := Label.new()
	price.modulate = COST_TONE
	text.add_child(title)
	text.add_child(price)
	# A master's tool says what is better about it, which its name alone does
	# not, and so does a sack.
	if kind >= Toolkit.MASTER_ROW:
		var does := Label.new()
		does.text = Bag.SACKS[kind - Bag.SACK_ROW]["does"] if kind >= Bag.SACK_ROW \
			else Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["does"]
		does.modulate = COST_TONE
		text.add_child(does)
	row.add_child(text)
	var button := Button.new()
	button.text = "Cocinar" if _cooks else "Crear"
	button.custom_minimum_size.x = 52.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(craft_requested.emit.bind(kind))
	row.add_child(button)
	_rows_box.add_child(row)
	return [row, price, button]
```
<!-- /código -->

## Comprarlo

`_make_sack` vuelve a comprobarlo todo, aunque el botón ya estuviera gris
(quién está en el banco, que sea el siguiente saco, que puedas pagar), y luego
hace lo de siempre: paga, entrega los materiales con `_exchange` y dice qué
hace el saco nuevo. Antes de eso vuelve a contar la bolsa entera, porque todos
los "6/10" de la esquina pasan a ser "6/15". En el resto de `main.gd`, donde
ponía `Bag.CARRY` ahora pone `_bag.carry`.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The corner's count of a material in the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
## and after the last of them, how full the part is: "6", then "2 = 8/10".
##
## Nothing is said of what he is not carrying - an empty string, and the HUD
## hides that counter - so the corner is as small as the bag is light; the part's
## load goes after the last member he does carry, alone it is just "6/10".
func _show_stock(resource: StringName) -> void:
	var sharing := _bag.sharing(resource)
	var held := sharing.filter(func(other: StringName) -> bool:
		return _bag.carried[other] > 0)
	for other: StringName in sharing:
		var bag := ""
		if _bag.carried[other] > 0:
			bag = str(_bag.carried[other])
			if other == held[-1]:
				bag = "%d/%d" % [_bag.carried[other], _bag.carry] if held.size() == 1 \
					else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), _bag.carry]
		_hud.show_amount(other, bag)
	_player.carrying = _bag.carried


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the bag's count flashes, and he says which -
## the bag, ten of it - over his head, because the strain only says that
## something is too much, and a full bag of logs is no reason not to pick up a
## stone.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", _bag.carry, resource]])
	# The count that says the part is full: the last of those sharing it that
	# he carries, the one showing the part's load - not one at nought, which
	# the HUD does not show.
	var held := _bag.sharing(resource).filter(func(other: StringName) -> bool:
		return _bag.carried[other] > 0)
	_hud.deny_bag(held[-1] if not held.is_empty() else resource)
	return true


## The same refusal for one of the errands' finds, kept by kind in
## `Bag.finds` rather than as a material.
func _full_of_find(find: int) -> bool:
	if _bag.finds.get(find, 0) < _bag.carry:
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe más %s en la bolsa." % Errand.KINDS[find]["name"],
			&"bag", _bag.carry, Errand.icon(find)]])
	return true


func _on_craft_requested(kind: int) -> void:
	if _maker >= 0 and Folk.KINDS[_maker].has("cooks"):
		_cook(kind)
		return
	if kind >= Bag.SACK_ROW:
		_make_sack(kind - Bag.SACK_ROW)
		return
	if kind >= Toolkit.MASTER_ROW:
		_make_master(kind - Toolkit.MASTER_ROW)
		return
	if kind >= Work.ROW:
		_make_work(kind - Work.ROW)
		return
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
		_exchange(maker, Toolkit.KINDS[kind]["costs"], Toolkit.KINDS[kind]["icon"])
	else:
		_sound.play(&"craftear")
		_show_tools()


func _make_master(kind: int) -> void:
	...


## Buys Bruk's next sack (`Bag.SACKS`): only the next one, only from him, and
## only if you can pay. Every count of the bag says the new size at once.
func _make_sack(sack: int) -> void:
	if _maker < 0 or not Folk.KINDS[_maker].get("sacks", false) or sack != _bag.sacks \
			or sack >= Bag.SACKS.size() or not _bag.can_pay(Bag.SACKS[sack]["costs"]):
		return
	var row: Dictionary = Bag.SACKS[sack]
	_pay(row["costs"])
	_bag.sacks += 1
	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, row["costs"], row["icon"])
	_says.say([[row["does"], row["icon"]]])


## Opens `who`'s bench: what they make, and nothing of yours but what it costs.
## A tool is made with the one who knows how - the axe at Urko's bench, the rod
## with Ameka - so there is no making anything from the inventory.
func _open_bench(who: int) -> void:
	_maker = who
	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works(),
		_bag.all_finds(), _bag.masters, _bag.sacks)


## Dako hears the bear is caught: the meat goes into your bag, as much as fits,
## and the rest onto his smokehouse's racks; the trap and the prints are gone.
func _bear_home(person: Villager) -> void:
	_bear["stage"] = Bear.DONE
	var trap: Work = _placed.get(_bear["den"])
	if trap:
		_placed.erase(_bear["den"])
		trap.queue_free()
	_show_bear()
	var room: int = _bag.carry - _bag.carried.get(&"meat", 0)
	_bag.add(&"meat", Bear.MEAT)
	if Bear.MEAT > room:
		_bag.stored[&"meat"] = _bag.stored.get(&"meat", 0) + Bear.MEAT - room
	_show_stock(&"meat")
	_refresh_craft()
	Handover.throw(_entities, Handover.ICONS[&"meat"], person.position, _player.position)
	person.say([["¡Lo tenemos! Después de tantos inviernos... Ya nadie tendrá que huir de este claro."],
		["Toma tu parte de la carne: lo que no te quepa está en mi ahumadero.", Bear.MEAT, &"meat"]])
```
<!-- /código -->

## Pruébalo

Con el granero de Bruk terminado, junta cinco de lino y cinco de hierba y habla
con él en su banco: el saco de lino está debajo del arado. Cómpralo, y la
esquina dirá "/15". Vuelve con ocho de lino y siete de hierba para el grande.
