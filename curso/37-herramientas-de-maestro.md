# 37. Herramientas de maestro

Los maestros tienen una herramienta mejor que la que te enseñan: Urko un hacha
de obsidiana, Tarsa un pico de asta, Ameka una caña de lino, Bruk un arado y
Dako una lanza de obsidiana. Se hacen en su banco, como la normal, pero lo
difícil es el precio: además de madera y piedra piden **cosas que solo se
encuentran muy lejos**, las que traes de los encargos (lección 32). Hasta ahora
los aldeanos se las guardaban (`Bag.finds_given`); ahora sirven para algo.

Una herramienta de maestro ocupa el hueco de la normal, se dibuja con su propio
icono y **no se rompe nunca**. Además hace mejor su trabajo:

| Herramienta | Piden | Qué hace mejor |
| --- | --- | --- |
| Hacha de obsidiana | obsidiana + madera de tejo | tres troncos por golpe |
| Pico de asta | astas de ciervo + madera de tejo | tres piedras por golpe |
| Caña de lino | lino + caracola | dos peces de cada vez |
| Arado | madera de tejo + lino | tres surcos de una pasada |
| Lanza de obsidiana | obsidiana + astas de ciervo | acierta mucho más |

Cada cosa sale de un encargo de alguien distinto, y cada aldeano manda uno al
día. Por eso hace falta tiempo y caminar mucho para conseguirlas.

## La tabla

Las herramientas de maestro son otra tabla en `Toolkit`, `MASTERS`, con una
fila por herramienta: nombre, precio en materiales (`costs`), precio en
hallazgos (`finds`), qué hace mejor (`does`) e icono. Lo que hacen mejor no
está en la tabla: es una línea en el sitio del código que ya hacía ese
trabajo, con su número (`MASTER_YIELD`, `MASTER_CATCH`, `MASTER_AIM`,
`MASTER_FURROW`). `icon_of` elige el dibujo, y `draw_icon` lo usa para la
barra rápida.

<!-- código: scripts/toolkit.gd -->
**`scripts/toolkit.gd`** (cambios)

```gdscript
## The masters' tools: one better version of each teacher's tool, made at their
## bench once they have taught you the plain one. What makes them hard is the
## price: besides materials, `finds` - what the villagers' errands bring back
## from the far ends of the map (`Errand.KINDS`), counted out of what you have
## handed over (`Bag.finds_given`) - so each is several errands' worth of
## walking. A master tool replaces the plain one in its slot and never wears out
## (`Bag.masters`); what it does better is in the code that uses it, a line
## each: `MASTER_YIELD` for the axe and the pick, `MASTER_CATCH` fish for the
## rod, `MASTER_AIM` more to hit for the spear, and a furrow `MASTER_FURROW`
## wide for the plough.
const MASTERS := {
	AXE: {"name": "Hacha de obsidiana", "costs": {&"wood": 4, &"stone": 4},
		"finds": {Errand.OBSIDIAN: 1, Errand.YEW: 1},
		"does": "No se rompe nunca y saca tres troncos por golpe.",
		"icon": preload("res://assets/ui/icon_axe_master.png")},
	PICK: {"name": "Pico de asta", "costs": {&"wood": 3, &"stone": 5},
		"finds": {Errand.ANTLERS: 1, Errand.YEW: 1},
		"does": "No se rompe nunca y saca tres piedras por golpe.",
		"icon": preload("res://assets/ui/icon_pick_master.png")},
	ROD: {"name": "Caña de lino", "costs": {&"wood": 3, &"herb": 3},
		"finds": {Errand.FLAX: 1, Errand.SHELL: 1},
		"does": "No se rompe nunca y saca dos peces de cada vez.",
		"icon": preload("res://assets/ui/icon_rod_master.png")},
	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4},
		"finds": {Errand.YEW: 1, Errand.FLAX: 1},
		"does": "No se rompe nunca y abre tres surcos de una pasada.",
		"icon": preload("res://assets/ui/icon_hoe_master.png")},
	SPEAR: {"name": "Lanza de obsidiana", "costs": {&"wood": 3, &"stone": 2},
		"finds": {Errand.OBSIDIAN: 1, Errand.ANTLERS: 1},
		"does": "No se rompe nunca y acierta mucho más.",
		"icon": preload("res://assets/ui/icon_spear_master.png")},
}
const MASTER_YIELD := 3
const MASTER_CATCH := 2
const MASTER_AIM := 25
const MASTER_FURROW := 3
## A master tool's row on a bench: past every tool and every work (`Work.ROW`).
const MASTER_ROW := 200


## What a tool is drawn as: the master's picture once you have it.
static func icon_of(kind: int, master: bool) -> Texture2D:
	return MASTERS[kind]["icon"] if master and MASTERS.has(kind) else KINDS[kind]["icon"]


## A master tool's finds as they would be said: "1 obsidiana + 1 madera de tejo".
static func finds_bill(finds: Dictionary) -> String:
	var parts := PackedStringArray()
	for find: int in finds:
		parts.append("%d %s" % [finds[find], Errand.KINDS[find]["name"]])
	return " + ".join(parts)


## Draws a tool inside `box`, faded by `alpha`.
##
## These four used to be drawn here out of lines and triangles, on the grounds that
## a shape built from the table cannot fall out of step with it. What changed is
## that the tools stopped being icons: the caveman now holds them, drawn, in
## his walk (`player_walk.png`), and a line-drawn axe with a blade next to a sprite swinging a
## blunt stone mallet is exactly the falling out of step that reasoning was meant
## to prevent. So the picture comes from the same generated art as the sprite, and
## the table holds it in a column like everything else.
##
## Centred rather than stretched, because the icons are imported at the size the
## slot shows them: 22x20 after padding, the same in the quick bar and in the
## workshop. `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0, master := false) -> void:
	var icon := icon_of(kind, master)
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
```
<!-- /código -->

## La bolsa

`Bag.masters` dice qué herramientas de maestro tienes. `make_master` gasta los
hallazgos y te da la herramienta nueva. `wear` no gasta una de maestro. Las
partidas guardadas antes de esta lección no tienen ninguna.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
const WORK := -3
## Tool kind -> true for the masters' tools you have (`Toolkit.MASTERS`): the
## same slot as the plain one, and it never wears out.
var masters := {}


func make(kind: int) -> void:
	...


## A master's tool, paid for: it takes the plain one's slot for good, and its
## finds are what the villagers kept of your errands, used up.
func make_master(kind: int) -> void:
	var finds_cost: Dictionary = Toolkit.MASTERS[kind]["finds"]
	for find: int in finds_cost:
		finds_given[find] -= finds_cost[find]
		if finds_given[find] <= 0:
			finds_given.erase(find)
	masters[kind] = true
	make(kind)


## Uses a tool up by one job, and drops it when there is nothing left of it.
## A master's never wears.
func wear(kind: int) -> void:
	if masters.has(kind):
		return
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters}


## And back.
func restore(data: Dictionary) -> void:
	carried = data["carried"]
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
```
<!-- /código -->

## El banco y la barra rápida

El banco de cada maestro añade una fila debajo de su herramienta, con su
número más allá de las obras (`Toolkit.MASTER_ROW`), hasta que la tengas. El
precio dice qué falta, y si es un hallazgo, que sale de un encargo. Debajo,
en una línea, pone qué hace mejor.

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
## those (`Toolkit.MASTER_ROW`).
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
## have it (`masters`), priced partly in `finds`.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := Work.KINDS.keys(), finds := {}, masters := {}) -> void:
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
		if kind >= Toolkit.MASTER_ROW:
			var master: Dictionary = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]
			var bill := "%s + %s" % [Bag.bill(master["costs"]), Toolkit.finds_bill(master["finds"])]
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
	# A master's tool says what is better about it, which its name alone does not.
	if kind >= Toolkit.MASTER_ROW:
		var does := Label.new()
		does.text = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["does"]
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

La barra rápida dibuja la herramienta de maestro con su icono. Para eso
`show_tools` pasa `masters` de la HUD a la fila y de la fila a cada hueco.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	_hotbar.show_tools(tools, held, masters)
	_hands.show_tools({Toolkit.NONE: 1}, held)
```
<!-- /código -->

<!-- código: scripts/tool_row.gd -->
**`scripts/tool_row.gd`** (cambios)

```gdscript
## `tools` is kind -> uses left, holding only what you actually have; `held` is
## what is in your hands. The hands' row is the same call with `{NONE: 1}`.
func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held, masters.has(kind))
```
<!-- /código -->

<!-- código: scripts/tool_slot.gd -->
**`scripts/tool_slot.gd`** (cambios)

```gdscript
var _held := false
## Whether the tool is its master's version (`Toolkit.MASTERS`), drawn as that.
var _master := false


## `uses` is how many jobs the tool has left, zero for one you have not made;
## `master`, whether it is the master's.
func show_tool(uses: int, held: bool, master := false) -> void:
	_uses = uses
	_held = held
	_master = master
	queue_redraw()


func _draw() -> void:
	var top := 0.0
	if in_bar and keyed:
		top = KEY_HEIGHT
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, font.get_ascent(font_size)),
			str(key() % 10), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	var faint := 1.0 if _uses > 0 or not in_bar else GHOST
	match holds:
		HANDS:
			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			var inner := box.grow(-1.0)
			draw_texture(picture, (inner.position + (inner.size - picture.get_size()) * 0.5).round(),
				Color(1.0, 1.0, 1.0, faint))
		SEED:
			# No seed yet: an empty box, the key still over it.
			if kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
		_:
			Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint, _master)

	if not in_bar or _uses <= 0 or holds == HANDS:
		return

	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED or holds == PICTURE:
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return

	# The wear bar, the same shape as the energy bar and for the same reason:
	# a number would make you read, where a bar you take in while walking.
	var most: int = Toolkit.KINDS[kind]["uses"]
	var left := float(_uses) / most
	var bar := Rect2(1.0, box.end.y + 1.0, WIDTH - 2.0, BAR_HEIGHT)
	draw_rect(bar, WEAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)
```
<!-- /código -->

## En `main.gd`

`_make_master` cobra y entrega la herramienta como cualquier otra
(`_exchange`), y después él dice qué tiene de bueno. Los efectos son una línea
cada uno: el golpe con herramienta da `MASTER_YIELD`, la caña pesca
`MASTER_CATCH`, la lanza suma `MASTER_AIM` a la probabilidad de acertar, y el
arado abre también el surco de cada lado, a izquierda y derecha de hacia donde
mira.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Breaks the ground open, which is the half of farming that is work.
##
## Reached through `E` with the hoe in your hands rather than through a key of its
## own, and that is the same rule the rod and the campfire already follow: with
## nothing to work underfoot, **what you are holding decides what `E` means**. So
## the hoe needed no new key, no new gesture and no new line in the instructions
## beyond its own.
##
## This used to be the first half of sowing, and the two were one action. They are
## separate now because they are separate jobs: you break a field once and sow it
## every season, and an action that did both charged you for the digging every
## time you put a seed in ground you had already dug.
func _till(cell: Vector2i) -> void:
	if _tilled.has(cell) or not _sowable(cell):
		return
	if not _has_energy(TILL_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(TILL_ENERGY)
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)
	_tilled[cell] = true
	# The plough opens the furrows either side too, across the way he faces.
	if _bag.masters.has(Toolkit.HOE):
		var ahead := _player.facing_step()
		var across := Vector2i(-ahead.y, ahead.x)
		for side in range(1, (Toolkit.MASTER_FURROW - 1) / 2 + 1):
			for furrow: Vector2i in [cell + across * side, cell - across * side]:
				if not _tilled.has(furrow) and _sowable(furrow):
					_ground.till(furrow)
					_tilled[furrow] = true


## Works the prop at `at`: a blow, a pull, a stoop, whatever it takes.
func _work(at: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return
	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != _player_cell():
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
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _bag.helping(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _streamer.props.get(at)
	if still:
		var gives := 1
		if helping != Toolkit.NONE:
			gives = Toolkit.MASTER_YIELD if _bag.masters.has(helping) else Toolkit.YIELD
		still.hit(gives)
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	var shoal := _shoal_by(cell)
	if shoal == NO_SHOAL:
		_hud.deny_catch()
		return
	# Towards the fish before anything else: a cast thrown over your shoulder at
	# water behind you is a cast nobody would make.
	_player.face(Vector2(shoal - cell))
	_player.fish_at(Grid.cell_to_world(shoal))
	if _full(&"fish"):
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")

	await _player.action_hit

	var splash := Puff.of(Puff.SPLASH)
	splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
	_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_on_gathered(&"fish", Toolkit.MASTER_CATCH if _bag.masters.has(Toolkit.ROD) else 1)
		# Those fish are caught or scared off: the shoal moves along the water.
		_move_shoal(shoal)
		_streamer.reshoal(_live())
		_reach_key = []
	else:
		_hud.deny_catch()


## Throws the spear at an animal: he turns to it, draws back and hurls, and the
## spear flies to where it was (`Handover`, the same arc a gift takes). It wears
## with every throw, landed or not. A hit gives its meat - asked of the bag
## before anything is spent, like every other gathering - and a miss only
## flashes the meat counter: the animal was already watching you, and runs or
## sits as it would have anyway.
func _hunt(prey: Critter) -> void:
	if _full(&"meat") or not _has_energy(THROW_ENERGY):
		return
	_player.face(prey.position - _player.position)
	if not _player.act(Toolkit.KINDS[Toolkit.SPEAR]["acts"]):
		return
	_spend(THROW_ENERGY)
	_wear(Toolkit.SPEAR)
	var chance := HIT_RUNNING if prey.running() else HIT_SITTING
	if _bag.masters.has(Toolkit.SPEAR):
		chance += Toolkit.MASTER_AIM
	await _player.action_hit
	if not is_instance_valid(prey):
		return
	var spear := Handover.throw(_entities, Toolkit.icon_of(Toolkit.SPEAR, _bag.masters.has(Toolkit.SPEAR)),
		_player.position, prey.position)
	await spear.landed
	if not is_instance_valid(prey):
		return
	if randi() % 100 < chance:
		_sound.play(&"golpe")
		var meat: int = Critter.KINDS[prey.kind]["meat"]
		prey.hunted(_player.position)
		_on_gathered(&"meat", meat)
	else:
		_hud.deny_catch(&"meat")


func _on_craft_requested(kind: int) -> void:
	if _maker >= 0 and Folk.KINDS[_maker].has("cooks"):
		_cook(kind)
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


func _make_work(kind: int) -> void:
	...


## A teacher makes the master's version of their tool: materials paid like any
## tool's, and the finds out of what the villagers kept of your errands. It
## takes the plain one's place for good (`Bag.make_master`).
func _make_master(kind: int) -> void:
	var master: Dictionary = Toolkit.MASTERS[kind]
	if _maker < 0 or Folk.KINDS[_maker].get("teaches", Toolkit.NONE) != kind \
			or _bag.masters.has(kind) or not _bag.can_pay(master["costs"]) \
			or not Bag.enough(_bag.finds_given, master["finds"]):
		return
	_pay(master["costs"])
	_bag.make_master(kind)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, master["costs"], master["icon"])
	else:
		_show_tools()
	_says.say([[master["does"], master["icon"]]])


func _show_tools() -> void:
	_hud.show_tools(_bag.tools, _bag.held, _bag.masters)
	# The seed slot lights with the seed in hand, so it hears too.
	_show_seeds()
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with. A handful of grain is walked
	# with bare hands.
	_player.holding = maxi(_bag.held, Toolkit.NONE)


## Opens `who`'s bench: what they make, and nothing of yours but what it costs.
## A tool is made with the one who knows how - the axe at Urko's bench, the rod
## with Ameka - so there is no making anything from the inventory.
func _open_bench(who: int) -> void:
	_maker = who
	_bench.open(who, _bag.stock(), _bag.tools, _bag.all_harvest(), _offered_works(),
		_bag.finds_given, _bag.masters)
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y haz los encargos de Urko y de Tarsa hasta entregarles madera de
tejo y obsidiana. En el banco de Urko aparece el hacha de obsidiana: hazla, y
tala un árbol. Salen tres troncos por golpe, y la barra de desgaste no baja.
Con lino y madera de tejo, el arado de Bruk abre tres surcos de cada pasada.

## Fin

Eso es todo. Has construido, desde un proyecto vacío, un mundo de 280×280 casillas
que no se guarda en ningún sitio porque se calcula, un cavernícola que anda, tala,
pica, pesca, siembra, caza, come, explora y duerme junto al fuego, un pueblo de maestros que
llegan de uno en uno, un cocinero, un oso al que seguirle el rastro, un mamut que
reconstruir hueso a hueso, herramientas de maestro, y la casa, los talleres y los almacenes que les
levantas.

Si vas a seguir por tu cuenta, el patrón que más te va a servir es el que se ha
repetido en casi todas las lecciones, y esta última lo ha vuelto a usar: las
variantes son filas de una tabla, no ramas del código. Un cultivo, un maestro, un
plato, una zona o una herramienta nueva deberían ser una fila más. Y `main.gd` sigue
siendo el único sitio que gasta, cobra y apunta lo que has cambiado; todo lo demás
avisa hacia arriba con señales.

Para exportar el juego, recuerda añadir `data/*.txt` al filtro de inclusión de la
exportación: las rutinas y los lugares no son recursos y Godot no los incluye solo.
