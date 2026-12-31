# 45. Lo que hay en los almacenes

Desde que existen los almacenes, la columna **Mochila** del inventario sumaba
lo que llevas encima y lo que guardaste: veinte troncos en el taller salían
como si los llevaras a la espalda. Los precios sí pueden pagarse con lo
guardado (`Bag.stock`), pero la mochila es otra cosa: es lo que cabe en la
bolsa, hasta diez de cada.

En esta lección cada fila de la mochila dice lo que llevas, y **detrás, en
otro color, lo que hay en los almacenes**: «4 madera +23 en almacén». Solo
cuando hay algo guardado; si no, la fila queda como siempre.

## Una etiqueta más por fila

Las filas de materiales están en la escena (icono, número, nombre); la
etiqueta del almacén se añade en `_ready`, una por material, al final de su
fila. `show_state` recibe ahora lo que llevas (`carried`) en vez de la suma, y
lo guardado (`stored`) aparte.

A la cosecha le pasaba lo mismo: la estantería **Cosecha** contaba también lo
que hay en las ollas de la cantina, así que al guardarla allí los números no
se movían y parecía que no se había guardado nada. Ahora cuenta lo que llevas
(`_bag.harvest`), y su título dice lo de las ollas (`potted`, que es
`_bag.harvest_store`): «Cosecha +12 en la cantina». El título es la etiqueta
que `_shelf` acaba de poner encima de la estantería, la penúltima de la
columna.

Con las semillas y el granero, igual pero al revés: sus casillas siguen
contando también lo guardado, porque sembrar tira del granero y una casilla a
cero no se puede elegir. Lo que se añade es el título: «Semillas - Cebada +49
en el granero» (`granary`, que es `_bag.seed_store`). Así se ve que guardar
sirve de algo.

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
var _harvest_slots := {}  # Crop kind -> ToolSlot
## Over the crops: "Cosecha", and what is in the cantina's pots after it, the
## way a material has its store after its count.
var _harvest_title: Label


var _find_slots := {}  # Errand kind -> ToolSlot
## Material -> a label after its count: how much of it is kept in a store.
## The bag column is what is on your back; what you have put away is yours too
## and every price can take it, but it is not in the bag, so it is said apart,
## dimmer, and only when there is some.
var _kept := {}
const KEPT := Color(0.72, 0.66, 0.55)


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	for resource: StringName in _counts:
		var kept := Label.new()
		kept.add_theme_color_override("font_color", KEPT)
		kept.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_counts[resource].get_parent().add_child(kept)
		_kept[resource] = kept
	_build_seeds()
	_build_harvest()
	_build_works()
	_build_finds()
	_build_missions()
	_build_tabs()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}) -> void:
	_show_missions(missions)
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
		var kept: int = stored.get(resource, 0)
		_kept[resource].text = "+%d en almacén" % kept if kept > 0 else ""
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	# Ghosted with none of it, framed in gold when it is the one you sow: the
	# shelf says both what you can choose and what you chose, and its title says
	# the name the pictures do not.
	for kind in _seed_slots:
		_seed_slots[kind].show_tool(seeds.get(kind, 0), kind == sowing)
	_seed_title.text = "Semillas" if sowing == Crop.NONE \
		else "Semillas - %s" % Crop.KINDS[sowing]["name"]
	# The boxes count the granary's grain too, because sowing takes it; so what
	# was put away there is said after the title, or putting it away would
	# change nothing on this screen.
	var sacks: int = granary.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if sacks > 0:
		_seed_title.text += " +%d en el granero" % sacks
	for kind in _harvest_slots:
		_harvest_slots[kind].show_tool(harvest.get(kind, 0), false)
	var pots: int = potted.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	_harvest_title.text = "Cosecha +%d en la cantina" % pots if pots > 0 else "Cosecha"
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), false)
	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
	for kind in _find_slots:
		_find_slots[kind].show_tool(finds.get(kind, 0), false)


## What the field gave besides its seed, and what the cook made of it: two more
## shelves of the same boxes, a picture each and how many under it. Clicking a
## dish is eating it - the one way to get your strength back without a night's
## sleep - and clicking a crop does nothing, because a crop is for the cook.
func _build_harvest() -> void:
	_harvest_slots = _shelf("Cosecha", Crop.KINDS, Dish.CROP_ICONS,
		func(kind: int) -> String: return Crop.KINDS[kind]["name"])
	# The title `_shelf` has just put in, before the shelf.
	_harvest_title = _bag.get_child(_bag.get_child_count() - 2)
	_dish_slots = _shelf("Platos (clic para comer)", Dish.KINDS, Dish.ICONS,
		func(kind: int) -> String:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]])
	for kind: int in _dish_slots:
		_dish_slots[kind].picked.connect(dish_eaten.emit)
```
<!-- /código -->

## Quien sabe dónde está cada cosa

`main.gd` le pasa la bolsa y los almacenes por separado.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.carried, _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.harvest, _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store)
	_hud.show_mission(_tracked_mission(missions))
```
<!-- /código -->

Guarda madera en el taller y abre el inventario (`I`): la mochila ya no la
cuenta como tuya encima, pero ahí está, al lado.
