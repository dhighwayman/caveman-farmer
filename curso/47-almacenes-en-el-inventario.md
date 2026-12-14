# 47. Lo que hay en los almacenes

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

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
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
		finds := {}, stored := {}) -> void:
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
	for kind in _harvest_slots:
		_harvest_slots[kind].show_tool(harvest.get(kind, 0), false)
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), false)
	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
	for kind in _find_slots:
		_find_slots[kind].show_tool(finds.get(kind, 0), false)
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
		_bag.all_seeds(), _bag.sowing, missions, _bag.all_harvest(), _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored)
	_hud.show_mission(_tracked_mission(missions))
```
<!-- /código -->

Guarda madera en el taller y abre el inventario (`I`): la mochila ya no la
cuenta como tuya encima, pero ahí está, al lado.
