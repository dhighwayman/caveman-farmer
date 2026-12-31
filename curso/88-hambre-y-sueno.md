# 88. Hambre y sueño

Dos barras más, que bajan solas con el tiempo:

- **El hambre** (el cuenco). Se llena comiendo. Con el pescado y la carne hay
  dos opciones: comerlos crudos, que llenan poco, o asarlos junto a cualquier
  fuego encendido, que llenan mucho más. Los platos del cocinero llenan más
  todavía. Todo lo que comes da también algo de energía. Con el hambre a cero
  pierdes energía poco a poco.
- **El sueño** (la luna). Se llena durmiendo junto a un fuego, y un poco
  descansando en un banco. Si llega a cero, el cavernícola se queda dormido
  donde esté y despierta al alba con solo un cuarto de la energía: en el
  suelo y sin fuego no se descansa.

Con estas dos, las cuatro barras quedan juntas en el mismo panel: una
rejilla de dos por dos, cada una con su icono pequeño.

## Asar

Los asados son dos platos más de `Dish.KINDS`: `PESCADO_ASADO` y
`CARNE_ASADA`. En vez de un precio en cosecha tienen `roasts`, lo que se asa.
Su icono es el pictograma del mismo nombre, recortado a su tamaño:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_dish_4.png icon_roast_fish
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_dish_5.png icon_roast_meat
```

Los asados no los hace el cocinero, así que su banco los deja fuera. Cada
plato tiene ahora `fills`: cuánta hambre quita. `Dish.RAW` es lo que se come
crudo: lo que llena, lo que da de energía y en qué se asa.

<!-- código: scripts/dish.gd -->
**`scripts/dish.gd`** (cambios)

```gdscript
const GUISO := 3
## Roasted at any burning fire out of what you caught (`roasts`), not cooked by
## the cook: his bench leaves them out.
const PESCADO_ASADO := 4
const CARNE_ASADA := 5
```

**`scripts/dish.gd`** (cambios)

```gdscript
## `fills` is how much of `main.gd`'s hunger (`FED`) a dish takes away.
const KINDS := {
	GACHAS: {"name": "Gachas de trigo", "costs": {Crop.TRIGO: 2}, "energy": 25, "fills": 45},
	TORTA: {"name": "Torta de cebada", "costs": {Crop.CEBADA: 2}, "energy": 25, "fills": 45},
	PURE: {"name": "Puré de guisantes", "costs": {Crop.GUISANTE: 2}, "energy": 35, "fills": 50},
	GUISO: {"name": "Guiso de lentejas", "costs": {Crop.LENTEJA: 2, Crop.GUISANTE: 1},
		"energy": 70, "fills": 80},
	PESCADO_ASADO: {"name": "Pescado asado", "costs": {}, "energy": 15, "fills": 35,
		"roasts": &"fish"},
	CARNE_ASADA: {"name": "Carne asada", "costs": {}, "energy": 20, "fills": 45,
		"roasts": &"meat"},
}

## What you caught, eaten as it is: a little hunger and a little energy, and
## the dish it roasts into at a fire, for much more of both.
const RAW := {
	&"fish": {"name": "Pescado crudo", "energy": 3, "fills": 12, "roasts": PESCADO_ASADO},
	&"meat": {"name": "Carne cruda", "energy": 4, "fills": 15, "roasts": CARNE_ASADA},
}


const ICONS := [preload("res://assets/ui/icon_dish_0.png"),
	preload("res://assets/ui/icon_dish_1.png"), preload("res://assets/ui/icon_dish_2.png"),
	preload("res://assets/ui/icon_dish_3.png"), preload("res://assets/ui/icon_dish_4.png"),
	preload("res://assets/ui/icon_dish_5.png")]
```
<!-- /código -->

<!-- código: scripts/bench.gd -->
**`scripts/bench.gd`** (cambios)

```gdscript
## Opens on `who`'s bench, with what you have (`stock`), the tools you carry
## and the crops you have (`harvest`), which are what the cook's prices are in;
## an inventor shows every work, and `works` says why one cannot be made now
## (work -> reason; "" or missing, it can). A teacher also shows the master's
## version of their tool (`Toolkit.MASTERS`), done once you have it (`masters`),
## priced partly in `finds`; one who `sacks` every one of `Bag.SACKS`, the
## `sacks` you have done and only the next one for sale.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := {}, finds := {}, masters := {}, sacks := 0) -> void:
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
	var kinds: Array = Dish.KINDS.keys().filter(func(kind: int) -> bool:
		return not Dish.KINDS[kind].has("roasts")) if _cooks else [row["teaches"]]
	if row.has("invents"):
		kinds += Work.KINDS.keys().map(func(work: int) -> int: return Work.ROW + work)
	if row.has("teaches") and Toolkit.MASTERS.has(row["teaches"]):
		kinds.append(Toolkit.MASTER_ROW + row["teaches"])
	if row.get("sacks", false):
		for sack: int in Bag.SACKS.size():
			kinds.append(Bag.SACK_ROW + sack)
	_finds = finds
	_masters = masters
	_sacks = sacks
	_works = works
	for kind: int in kinds:
		_rows[kind] = _build_row(kind)
	show_state(stock, tools, harvest)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	for kind: int in _rows:
		if not _rows[kind][2].disabled:
			_rows[kind][2].grab_focus()
			return
	_close.grab_focus()
```
<!-- /código -->

## Pescado y carne en la mano

Con un clic en el pescado o la carne del inventario, pasan a la mano
(`Bag.RAW`) y a la última casilla de la barra rápida, como un plato:
`raw` dice cuál de los dos es. `CraftMenu` lo avisa con `food_picked`.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
var eating := -1
## Fish or meat in your hands, to eat raw or roast at a fire (`Dish.RAW`):
## `raw` says which.
const RAW := -5
var raw := &"fish"


## How many of what the last slot holds you have, and whether it is any:
## grain of the crop sown, the dish, the work.
func items() -> int:
	match item:
		DISH:
			return dishes.get(eating, 0)
		WORK:
			return works.get(placing, 0)
		RAW:
			return carried.get(raw, 0)
	return seeds_of(sowing) if sowing != Crop.NONE else 0


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks, "eating": eating, "item": item,
		"raw": raw}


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
	# And before the last slot held more than seed.
	eating = data.get("eating", -1)
	item = data.get("item", GRAIN)
	raw = data.get("raw", &"fish")
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)
```
<!-- /código -->

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
signal work_picked(kind: int)
## Fish or meat clicked: in your hands, to eat or roast (`Dish.RAW`).
signal food_picked(material: StringName)


func _row_picked(place: int) -> void:
	if place >= _row.size():
		return
	match _row[place][0]:
		Bag.ROW_SEED:
			seed_picked.emit(_row[place][1])
		Bag.ROW_DISH:
			dish_picked.emit(_row[place][1])
		Bag.ROW_WORK:
			work_picked.emit(_row[place][1])
		Bag.ROW_MATERIAL when Dish.RAW.has(_row[place][1]):
			food_picked.emit(_row[place][1])
		_:
			return
	close()


static func _row_name(what: int, kind: Variant) -> String:
	match what:
		Bag.ROW_MATERIAL when Dish.RAW.has(kind):
			return "%s: a la mano, para comer o asar en un fuego" % Bag.NAMES[kind].capitalize()
		Bag.ROW_MATERIAL:
			return Bag.NAMES[kind].capitalize()
		Bag.ROW_SEED:
			return "Semilla de %s" % Crop.KINDS[kind]["name"].to_lower()
		Bag.ROW_FIND:
			return Errand.KINDS[kind]["name"]
		Bag.ROW_DISH:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
		Bag.ROW_WORK:
			return Work.KINDS[kind]["name"]
	return Crop.KINDS[kind]["name"]
```
<!-- /código -->

## Las dos barras

`main.gd` lleva la cuenta de las dos barras en `_hunger_and_sleep`, que se
llama al final de `_breathe`:

- `_fed` baja de lleno a vacío en `HUNGRY_IN` segundos de reloj. Cada noche
  dormida resta además `NIGHT_HUNGER`, porque se despierta con hambre.
- `_rested` baja en `SLEEPY_IN`.
- Por debajo de `PECKISH` y de `DROWSY`, el cavernícola piensa en voz alta
  qué hacer (`hambre`, `sueno`).
- `_collapse` es dormir sin fuego: la misma postura y el mismo fundido, pero
  despierta con `COLLAPSED` de energía.

Las dos barras se guardan en la partida. Las partidas viejas empiezan llenas.

La tecla de acción con pescado o carne en la mano dice "Asar" junto a un
fuego encendido (`_roast`: el gesto de agacharse, y el plato al saco) y
"Comer crudo" lejos de él (`_eat_raw`). `_peckish` impide comer cuando ni el
hambre ni la energía lo necesitan, porque sería tirar la comida.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
const PROWLS := 26
## Hunger and sleep, each a bar that empties on its own. `FED` is a full belly,
## gone in `HUNGRY_IN` seconds of the clock, and a night asleep eats `NIGHT_HUNGER`
## of it; empty, you are starving, and every `STARVE` seconds it costs a point
## of energy. `RESTED` is a night's sleep, gone in `SLEEPY_IN` seconds; a bench
## gives back `NAP` of it. Run out of it and he drops where he stands
## (`_collapse`) and wakes at dawn with only `COLLAPSED` energy, because the
## bare ground is no rest. Below `PECKISH` and `DROWSY` he says so, once.
const FED := 100.0
const HUNGRY_IN := Clock.DAY * 1.0
const NIGHT_HUNGER := 30.0
const STARVE := 6.0
const RESTED := 100.0
const SLEEPY_IN := Clock.DAY * 1.3
const NAP := 25.0
const COLLAPSED := MAX_ENERGY / 4
const PECKISH := 0.25
const DROWSY := 0.15


var _prowler: Critter = null
## How full he is and how rested, and how long he has been starving since the
## last point of energy it cost. Saved.
var _fed := FED
var _rested := RESTED
var _starving := 0.0


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_hud.watch_people(_village.about_now, _beckoning)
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
	_says = Speech.new()
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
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
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.kind_at = _prop_kind
	_village.ground = _step_at
	_player.climb.ground = _step_at
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	_village.dialogue = _dialogue
	_village.raining = func() -> bool: return _weather.kind == Weather.RAIN
	add_child(_village)
	_player.get_node("Camera2D").add_child(_weather)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The caves too, and their mouths in the crags.
	for number in Cave.MOUTHS.size():
		_caves[number] = Cave.dig(number)
		add_child(_caves[number])
		move_child(_caves[number], _entities.get_index())
		_entities.add_child(Cave.mouth(number))
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	# Deferred, so that at dawn the day turns over first (`_on_day_changed`:
	# the village eaten, nothing brought home yet) and they set off knowing it.
	_clock.phase_changed.connect(_village.send, CONNECT_DEFERRED)
	_village.brought.connect(_on_brought)
	_village.led.connect(_on_led)
	_clock.phase_changed.connect(_warn_short)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	# The fire in a villager's room burns while they are in for the night.
	_clock.phase_changed.connect(func(phase: int) -> void:
		for room: Interior in _rooms.values():
			if room.burns_at_night():
				room.lit = Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.food_picked.connect(_take_raw)
	_craft.store_all.connect(_store_all)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_quit.help_requested.connect(_help.open)
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _cave:
		return _intent_in_cave()
	if _indoors:
		return _intent_indoors()
	# Offered to take you on their errand: the key is yes.
	if _offered >= 0 and _village.folk.has(_offered) \
			and _village.folk[_offered].position.distance_to(_player.position) <= Village.FORGET:
		return ["Ir con %s" % Folk.KINDS[_offered]["name"], _accept_errand.bind(_offered)]
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var errand := _find_at_hand()
	if errand >= 0:
		return [Errand.KINDS[_errands[errand]["find"]]["verb"], _pick_find.bind(errand)]
	var bone := _bone_at_hand()
	if bone != Errand.NOWHERE:
		return ["Recoger hueso", _pick_bone.bind(bone)]
	if _plinth and _statue["carried"] > 0 \
			and _plinth.position.distance_to(_player.position) < Statue.REACH:
		return ["Poner huesos", _give_bones]
	var body := _carcass_at_hand()
	if body:
		return ["Recoger carne", _pick_meat.bind(body)]
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			return [Toolkit.KINDS[Toolkit.SPEAR]["verb"], _hunt.bind(prey)]
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	# A ripe plant: it is standing on a cell nothing else can be on, so there is
	# nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		return ["Cosechar", _harvest.bind(cell, crop)]
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		return ["Encender", _relight.bind(cold)]
	# Something you set down, just ahead: the axe takes it down again, and
	# otherwise it does what it is for - a sign is read, a bench sat on.
	var ahead := cell + _player.facing_step()
	var work: Work = _placed.get(ahead)
	if work:
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0 \
				and work.kind != Work.TRAP:
			return ["Desmontar", _take_down.bind(ahead)]
		if Work.KINDS[work.kind]["verb"] != "":
			return [Work.KINDS[work.kind]["verb"], _use_work.bind(work)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		# A tree or a rock without the tool for it is not felled or quarried but
		# beaten at with your fists, and the key says so.
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# A dish in your hands is eaten, wherever you are - but not when full, which
	# would be throwing it away.
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _peckish():
		return ["Comer", _eat.bind(_bag.eating)]
	# Fish or meat in your hands: roasted at a burning fire, else eaten raw.
	if _raw_in_hand():
		if _fire_near(cell):
			return ["Asar", _roast]
		if _peckish():
			return ["Comer crudo", _eat_raw]
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _can_set(ahead):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
	var held := _bag.held if _bag.tools.get(_bag.held, 0) > 0 else Toolkit.NONE
	# The hoguera goes in the ground.
	if held == Toolkit.FIRE:
		return [Toolkit.KINDS[held]["verb"], _light_fire.bind(cell)]
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
	# An open furrow takes the seed in your hands, and the hoe breaks new ground.
	if _bag.held == Bag.GRAIN and _tilled.has(cell) and not _crops.has(cell):
		return ["Sembrar", _sow.bind(cell)]
	if held == Toolkit.HOE and not _tilled.has(cell) and _sowable(cell):
		return [Toolkit.KINDS[held]["verb"], _till.bind(cell)]
	# ...and smooths over a furrow with nothing in it.
	if held == Toolkit.HOE and _tilled.has(cell) and not _crops.has(cell):
		return ["Allanar", _untill.bind(cell)]
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


## The last slot of the quick bar, whatever it holds.
func _show_seeds() -> void:
	var picture: Texture2D = null
	if _bag.item == Bag.DISH and _bag.eating >= 0:
		picture = Dish.ICONS[_bag.eating]
	elif _bag.item == Bag.WORK:
		picture = Work.icon(_bag.placing)
	elif _bag.item == Bag.RAW:
		picture = Handover.ICONS[_bag.raw]
	_hud.show_item(_bag.sowing if _bag.item == Bag.GRAIN else Crop.NONE, picture,
		_bag.items(), _bag.held == _bag.item)


## Breath: spent running, back by itself a moment after he stops, and what it
## lets him do next - run or not, walk at his pace or drag.
func _breathe() -> void:
	var delta := get_process_delta_time()
	if _player.running():
		_stamina = maxf(_stamina - RUN_DRAIN * delta, 0.0)
		_breather = BREATHER
		_run_spent += delta
		if _run_spent >= RUN_COST:
			_run_spent -= RUN_COST
			_spend(mini(1, _energy))
		if _stamina <= 0.0:
			_blown = true
			_thought.think(&"sin_aliento")
	else:
		_breather -= delta
		if _breather <= 0.0:
			_stamina = minf(_stamina + CATCH_BREATH * delta, STAMINA)
	if _blown and _stamina >= STAMINA * BLOWN_UNTIL:
		_blown = false
	_player.may_run = not _blown and not _tired() and _stamina > 0.0
	_player.winded = _stamina < STAMINA * WINDED_BELOW
	_hud.show_stamina(_stamina / STAMINA)
	_hunger_and_sleep(delta)


## The belly and the eyelids: both go down with time; an empty belly costs
## energy, and empty eyelids drop him where he stands.
func _hunger_and_sleep(delta: float) -> void:
	if get_tree().paused or _resting:
		return
	_fed = maxf(_fed - FED / HUNGRY_IN * delta, 0.0)
	_rested = maxf(_rested - RESTED / SLEEPY_IN * delta, 0.0)
	if _fed < FED * PECKISH:
		_thought.think(&"hambre")
	if _fed <= 0.0:
		_starving += delta
		if _starving >= STARVE:
			_starving -= STARVE
			_spend(mini(1, _energy))
	if _rested < RESTED * DROWSY:
		_thought.think(&"sueno")
	if _rested <= 0.0 and _free():
		_collapse()
	_hud.show_hunger(_fed / FED)
	_hud.show_sleep(_rested / RESTED)


## Out on his feet: he lies down where he is, and the night passes, but on the
## bare ground, with no fire, it gives back almost nothing.
func _collapse() -> void:
	if not _player.act(Player.REST):
		return
	_resting = true
	await _player.action_hit
	await _hud.blink()
	_clock.skip_to_dawn()
	_fed = maxf(_fed - NIGHT_HUNGER, 0.0)
	_rested = RESTED
	_energy = maxi(_energy, COLLAPSED)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	_says.say([["Me he quedado dormido en el suelo, sin fuego. Apenas he descansado.",
		&"tired", &"arrow", &"fire", &"plus", &"sleep"]])


func _rest(work: Work) -> void:
	if _resting or _energy >= MAX_ENERGY:
		return
	if not _player.act(Player.REST):
		return
	_resting = true
	await _player.action_hit
	await _hud.blink()
	_clock.pass_phase()
	_rested = minf(_rested + NAP, RESTED)
	_energy = mini(_energy + Work.REST, MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if is_instance_valid(work):
		_player.face(work.position - _player.position)


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## and it burns one of its nights for the trouble. Any fire gives a whole night's
## sleep, out in the open or on your own hearth: it used to be most of one in the
## open, and a rule you could only learn by losing to it was a rule that read as
## the game short-changing you. What the roof gives now is a fire that never has
## to be carried.
func _sleep() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	# Indoors the fire is the hearth, which whoever sent him to bed has
	# already seen burning; the room with the roof over it is the whole of a
	# night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:
		_hud.deny_energy()
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	if fire:
		fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	# The hearth burns through the night and is ash by morning.
	_rooms[House.HOME].lit = false
	_rested = RESTED
	_fed = maxf(_fed - NIGHT_HUNGER, 0.0)
	_energy = MAX_ENERGY
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


## In a cave the key quarries what is ahead, and a dish in your hands is
## eaten; there is nothing else down there.
func _intent_in_cave() -> Array:
	var at := _target(_player_cell())
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _peckish():
		return ["Comer", _eat.bind(_bag.eating)]
	if _raw_in_hand() and _peckish():
		return ["Comer crudo", _eat_raw]
	return []


## Eats the dish in your hands: its energy back at once, as far as full, and
## its `fills` off the hunger. Not when he is full of both already - that
## would be throwing it away.
func _eat(kind: int) -> void:
	if not _bag.dishes.has(kind) or not _peckish():
		return
	_bag.eat(kind)
	_fed = minf(_fed + Dish.KINDS[kind]["fills"], FED)
	_energy = mini(_energy + Dish.KINDS[kind]["energy"], MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_sound.play(&"recoger")
	_show_tools()
	_refresh_craft()


## Whether eating would do anything: room in the belly or in the energy.
func _peckish() -> bool:
	return _energy < MAX_ENERGY or _fed < FED - 1.0


## Fish or meat picked off the inventory's shelf: in your hands, to eat raw or
## roast at a fire, in the last slot like a dish.
func _take_raw(material: StringName) -> void:
	if _bag.carried.get(material, 0) <= 0:
		return
	_bag.item = Bag.RAW
	_bag.held = Bag.RAW
	_bag.raw = material
	_show_tools()
	_refresh_craft()


## Whether the fish or meat in your hands is there to eat or roast.
func _raw_in_hand() -> bool:
	return _bag.held == Bag.RAW and _bag.carried.get(_bag.raw, 0) > 0


## Eats the fish or meat in your hands as it is: a mouthful.
func _eat_raw() -> void:
	if not _raw_in_hand() or not _peckish():
		return
	var food: Dictionary = Dish.RAW[_bag.raw]
	_bag.carried[_bag.raw] -= 1
	_show_stock(_bag.raw)
	_fed = minf(_fed + food["fills"], FED)
	_energy = mini(_energy + food["energy"], MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_sound.play(&"recoger")
	_thought.think(&"crudo")
	_show_seeds()
	_refresh_craft()


## Roasts the fish or meat in your hands at the fire beside you: the crouch to
## set it in the embers, and it comes back a dish, into the bag.
func _roast() -> void:
	if not _raw_in_hand():
		return
	var kind: int = Dish.RAW[_bag.raw]["roasts"]
	if _row_full(Bag.ROW_DISH, kind) or not _player.act(Player.PLANT):
		return
	var material := _bag.raw
	await _player.action_hit
	if _bag.carried.get(material, 0) <= 0:
		return
	_bag.carried[material] -= 1
	_show_stock(material)
	_bag.cook(kind)
	_sound.play(&"hoguera")
	Gain.pop(_entities, _player.position + Gain.OVERHEAD, 1, Dish.ICONS[kind])
	_show_seeds()
	_refresh_craft()


## Writes the game into the slot picked, under the name given, and says
## whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save(slot: int, title: String) -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := _bag.save()
	data.merge({
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _outside() if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"fed": _fed,
		"rested": _rested,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
		"errands": _errands, "errand_done": _errand_done, "turned_down": _turned_down,
		"bear": _bear,
		"statue": _statue,
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
		"gathered": _village.gathered,
		"heard": _village.heard, "told_on": _told_on,
		"weather": _weather.kind,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
			return out, {}),
	})
	if not SaveGame.write(slot, data, title):
		_quit.say("No se ha podido guardar.")
		return
	_slot = slot
	_title = title
	_quit.say("Guardada en el hueco %d." % (slot + 1))


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_title = data["title"]
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	# Games saved before hunger and sleep start fed and rested.
	_fed = data.get("fed", FED)
	_rested = data.get("rested", RESTED)
	# Before the clock, which announces the day: a game saved before the
	# upkeep has paid every dawn so far.
	_fed_day = data.get("fed_day", data["clock"][0])
	_upset = int(data.get("upset", Village.CONTENT))
	_short_of = data.get("short_of", {})
	_village.upset = _upset
	_village.gathered = data.get("gathered", {})
	_village.heard = data.get("heard", {})
	_told_on = data.get("told_on", {})
	_weather.restore(data.get("weather", Weather.CLEAR))
	_worked = data["worked"]
	_regrows = data["regrows"]
	# The clock before the crops, because a crop's age is the clock's time since
	# it was sown.
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		_place_crop(cell, saved[0], saved[1])
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	# Games saved before Ruma's workshop have nothing of his set down.
	var placed: Dictionary = data.get("placed", {})
	# A work is `[kind, across, flip]`; games saved before fences were turned by
	# hand kept only the kind, and before they had four sides, not the flip.
	for cell: Vector2i in placed:
		var work: Variant = placed[cell]
		if work is Array:
			_place_work(work[0], cell, work[1], work.size() > 2 and work[2])
		else:
			_place_work(work, cell)
	# Games saved before Dako's bear have never heard of it.
	_bear = data.get("bear", {})
	_show_bear()
	_statue = data.get("statue", {})
	_show_statue()
	_restore_building(_house, data["house"])
	_thought.remember(data["said"])
	_village.lessons = data["lessons"]
	# A game saved with the house up from before the old man came for the house
	# rather than the first night in it.
	if _house.finished():
		_send_for_neighbours()
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_hud.map_seen(_seen_map)
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)
	# Games saved before the errands have none.
	_errands = data.get("errands", {})
	_errand_done = data.get("errand_done", {})
	_turned_down = data.get("turned_down", {})
	for who: int in _errands:
		if not _errands[who]["found"] and not _errands[who].has("wants"):
			_place_find(who)

	for resource in _bag.carried:
		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=13 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Script" path="res://scripts/village_panel.gd" id="20_village"]
[ext_resource type="Texture2D" path="res://assets/ui/bar_energy.png" id="21_bar_energy"]
[ext_resource type="Texture2D" path="res://assets/ui/bar_stamina.png" id="22_bar_stamina"]
[ext_resource type="Texture2D" path="res://assets/ui/bar_hunger.png" id="23_bar_hunger"]
[ext_resource type="Texture2D" path="res://assets/ui/bar_sleep.png" id="24_bar_sleep"]

[sub_resource type="StyleBoxEmpty" id="StyleBoxEmpty_do"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Short" type="Label" parent="."]
visible = false
theme_override_colors/font_color = Color(1, 0.62, 0.5, 1)

[node name="Clock" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -4.0
offset_top = 4.0
offset_right = -4.0
offset_bottom = 4.0
grow_horizontal = 0

[node name="Box" type="HBoxContainer" parent="Clock"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Dial" type="Control" parent="Clock/Box"]
custom_minimum_size = Vector2(32, 32)
layout_mode = 2
script = ExtResource("6_dial")

[node name="Text" type="VBoxContainer" parent="Clock/Box"]
layout_mode = 2
theme_override_constants/separation = 2
alignment = 1

[node name="Day" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Día 1"

[node name="Moment" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Amanecer"

[node name="Upkeep" type="PanelContainer" parent="."]
script = ExtResource("20_village")

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_top = -4.0
offset_bottom = -4.0
grow_horizontal = 2
grow_vertical = 0

[node name="Rows" type="VBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
script = ExtResource("7_row")
holds = 1

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")
holds = 2

[node name="Vigor" type="PanelContainer" parent="."]

[node name="Bars" type="GridContainer" parent="Vigor"]
layout_mode = 2
size_flags_vertical = 4
theme_override_constants/h_separation = 8
theme_override_constants/v_separation = 2
columns = 2

[node name="Energy" type="Control" parent="Vigor/Bars"]
custom_minimum_size = Vector2(52, 16)
layout_mode = 2
script = ExtResource("5_energy")
icon = ExtResource("21_bar_energy")

[node name="Breath" type="Control" parent="Vigor/Bars"]
custom_minimum_size = Vector2(52, 16)
layout_mode = 2
script = ExtResource("5_energy")
icon = ExtResource("22_bar_stamina")
fill = Color(0.42, 0.66, 0.86, 1)

[node name="Hunger" type="Control" parent="Vigor/Bars"]
custom_minimum_size = Vector2(52, 16)
layout_mode = 2
script = ExtResource("5_energy")
icon = ExtResource("23_bar_hunger")
fill = Color(0.86, 0.6, 0.26, 1)

[node name="Sleep" type="Control" parent="Vigor/Bars"]
custom_minimum_size = Vector2(52, 16)
layout_mode = 2
script = ExtResource("5_energy")
icon = ExtResource("24_bar_sleep")
fill = Color(0.66, 0.56, 0.86, 1)

[node name="Do" type="PanelContainer" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -4.0
offset_top = -4.0
offset_right = -4.0
offset_bottom = -4.0
grow_horizontal = 0
grow_vertical = 0
theme_override_styles/panel = SubResource("StyleBoxEmpty_do")

[node name="Keys" type="BoxContainer" parent="Do"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"do"

[node name="Mini" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Map" type="Control" parent="Mini"]
layout_mode = 2
mouse_filter = 2
script = ExtResource("14_mini")

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```
<!-- /código -->

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _breath: EnergyBar = $Vigor/Bars/Breath
@onready var _hunger: EnergyBar = $Vigor/Bars/Hunger
@onready var _sleep: EnergyBar = $Vigor/Bars/Sleep


func show_stamina(part: float) -> void:
	...


## How full he is and how rested, 0 to 1 (`main.gd`'s `_fed`, `_rested`).
func show_hunger(part: float) -> void:
	_hunger.show_level(roundi(part * 100.0), 100)


func show_sleep(part: float) -> void:
	_sleep.show_level(roundi(part * 100.0), 100)
```
<!-- /código -->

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
	&"hambre": {"says": "Tengo hambre. Pescado o carne, mejor asados en un fuego {gather}, o un plato del cocinero.",
		"draws": [&"hunger", &"arrow", &"roast_fish", &"plus", &"roast_meat"]},
	&"crudo": {"says": "Crudo llena poco. Asado junto a un fuego llenaría mucho más.",
		"draws": [&"meat", &"arrow", &"fire", &"arrow", &"roast_meat"]},
	&"sueno": {"says": "Se me cierran los ojos. O duermo junto a un fuego {gather}, o caeré rendido donde esté.",
		"draws": [&"drowsy", &"arrow", &"fire", &"plus", &"sleep"]},
	&"homoterio": {"says": "¡Un homoterio! Corre {run}, que a la carrera no me alcanza; agachado {sneak} no me ve hasta tenerme encima.",
		"draws": [&"paws", &"arrow", &"stamina"]},
	&"sin_aliento": {"says": "Sin aliento. Andando lo recupero; hasta entonces, nada de correr.",
		"draws": [&"stamina", &"arrow", &"tired"]},
	&"cueva": {"says": "Qué oscuro. Aquí dentro la roca esconde obsidiana y piedra para picar {gather}.",
		"draws": [&"pick", &"arrow", &"obsidian", &"plus", &"stone"]},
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
	&"comer": {"says": "Cuando me falten fuerzas, lo cojo del inventario {craft} y me lo como {gather}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
	&"valla": {"says": "La valla la giro con {rotate} o con la rueda del ratón, y la pongo {gather} donde la veo.",
		"draws": [&"wood", &"arrow", &"plot"], "key": &"gather", "word": "Poner valla"},
}
```
<!-- /código -->

<!-- código: scripts/instructions.gd -->
**`scripts/instructions.gd`**

```gdscript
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
```
<!-- /código -->

## Pruébalo

Pesca un par de peces, cógelos del inventario y ponte junto a la hoguera del
pueblo: la E dice "Asar". Aléjate y te los comes crudos. Y si pasas una noche
sin dormir, mira la luna: cuando se vacíe, caerás rendido.
