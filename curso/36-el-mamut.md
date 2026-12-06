# 36. El mamut de Tarsa

Tarsa, la cantera, tiene una idea para el centro del pueblo: un esqueleto de
mamut sobre una piedra suya. Cuando su cantería está en pie, hablar con ella
pone el **pedestal** en la plaza y reparte **diez huesos** por el mundo, lejos
del pueblo y lejos unos de otros. Los recoges, los llevas a la plaza y, con la
tecla de acción junto al pedestal, los pones. El mamut se va levantando: las
patas, luego el lomo y las costillas, y por fin el cráneo con sus colmillos.

Como el oso, pasa una sola vez: es un diccionario en `main.gd`, `_statue`, y
no una fila de una tabla.

## La estatua

`Statue` (`scripts/statue.gd`) es el nodo del pedestal y lo que sabe del
mamut: cuántos huesos hay (`BONES`), cuántos hacen cada dibujo (`STEPS`),
dónde está (`CELL`, al oeste de la plaza, entre la cantería y el pesquero) y
dónde pueden caer los huesos (`scatter`).

Los cuatro dibujos son un mismo objeto de PixelLab en un mismo lienzo
(`statue.png`): el esqueleto entero sobre su piedra, y tres estados suyos: sin
cráneo, solo las patas y la piedra sola. Así comparten tamaño y base, como las
etapas de una casa. `picture()` elige cuál según los huesos puestos.

Pide lo que le falta con un globo, como un edificio (`ask`), y para el paso
con una caja en el pie de la piedra. Los huesos del suelo son dos dibujos
(`bones.png`), uno u otro según la casilla (`make`).

<!-- código: scripts/statue.gd -->
**`scripts/statue.gd`**

```gdscript
class_name Statue
extends Node2D

## Tarsa's mammoth: a skeleton put back together on a stone plinth in the
## middle of the village, out of bones you find scattered over the world.
##
## Like Dako's bear, it happens once, so it is not a row in a table but one
## dictionary in `main.gd`, `_statue`: how many bones are on the plinth
## (`given`), how many you carry (`carried`), and where the rest still lie
## (`bones`). Tarsa, settled in her stoneyard, proposes it; the plinth goes up
## in the square there and then and the `BONES` are scattered, far apart and far
## from the village, each one a picture on the ground (`make`). Picked up, they
## are carried - not in the bag, they are not a material - and the action key
## beside the plinth puts them on it.
##
## This node is the statue: one PixelLab object drawn four times on one canvas
## (`statue.png`, `pixellab.py objects ... "mammoth_plinth&mammoth_legs&..."`) -
## the bare plinth, the legs, the body without its head, and whole. Which one is
## `picture()`, from the bones on it: the four legs first, then the spine and
## ribs, then the skull and its tusks.

## How many bones, and how many make each picture after the plinth.
const BONES := 10
const STEPS := [0, 4, 8, 10]
## Where it stands: the west of the square, between the stoneyard and the
## fishing hut, north of the main street.
const CELL := Vector2i(82, 177)
## How far from the village a bone lies, and from every other bone, in cells.
const FAR := 30.0
const APART := 22.0
## How near the plinth the key hands bones over, and its balloon asks, in pixels.
const REACH := 72.0
const ASKS := 140.0
## A mission's id: past every errand's and the bear's.
const MISSION := 210

const SHEET := preload("res://assets/statue.png")
const FRAME := Vector2(134.0, 104.0)
const OFFSET := Vector2(0.0, -51.0)
## Where in its cell it stands, as a prop does, and what of it stops you: the
## plinth's foot, three cells wide.
const STANDS := Vector2(0.0, 12.0)
const FOOT := Rect2(-50.0, -16.0, 100.0, 18.0)
## The bones on the ground (`bones.png`, two looks) and the one in a balloon.
const BONE_SHEET := preload("res://assets/bones.png")
const BONE_CELL := Vector2(40.0, 42.0)
const BONE_OFFSET := Vector2(0.0, -21.0)
const ICON := preload("res://assets/ui/icon_bone.png")
const ASK_ABOVE := 104.0

var given := 0:
	set(value):
		given = value
		if _sprite:
			_sprite.frame = picture()

var _sprite: Sprite2D
var _balloon: Speech
var _asked := -1


func _ready() -> void:
	position = Grid.cell_to_world(CELL) + STANDS
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET
	_sprite.hframes = STEPS.size()
	_sprite.offset = OFFSET
	_sprite.frame = picture()
	add_child(_sprite)
	var body := StaticBody2D.new()
	body.add_child(Grid.box(FOOT))
	add_child(body)
	_balloon = Speech.new()
	_balloon.above = ASK_ABOVE
	add_child(_balloon)


## Which picture the bones on it make.
func picture() -> int:
	var at := 0
	for step in STEPS.size():
		if given >= STEPS[step]:
			at = step
	return at


func finished() -> bool:
	return given >= BONES


## Asks for the bones it still wants, while you are near enough to read it.
func ask(on: bool) -> void:
	var wanted := BONES - given if on and not finished() else 0
	if wanted == _asked:
		return
	_asked = wanted
	if wanted == 0:
		_balloon.release()
	else:
		_balloon.hold([wanted, ICON])


func say(lines: Array) -> void:
	_asked = -1
	_balloon.say(lines)


## The cells its plinth stands on, which nobody walks through and no flower
## grows in.
static func cells() -> Array:
	var out := []
	for x in range(-2, 3):
		for y in range(-1, 1):
			out.append(CELL + Vector2i(x, y))
	return out


static func blocks(cell: Vector2i) -> bool:
	return absi(cell.x - CELL.x) <= 1 and cell.y in [CELL.y - 1, CELL.y]


## Where the bones lie: `BONES` cells of open ground, far from the village and
## from each other. Empty if the world will not give that many.
static func scatter(rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in Errand.TRIES:
		if out.size() == BONES:
			return out
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() < FAR or not World.walkable(cell):
			continue
		if World.prop_at(cell) != Harvestable.GONE or World.on_road(cell):
			continue
		if not World.SIDES.all(func(side: Vector2i) -> bool: return World.walkable(cell + side)):
			continue
		if out.any(func(other: Vector2i) -> bool: return Vector2(cell - other).length() < APART):
			continue
		out.append(cell)
	return out if out.size() == BONES else []


## A bone lying on the ground, one of the two looks, picked by its cell.
static func make(cell: Vector2i) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = BONE_SHEET
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(0.0, absi(cell.x + cell.y) % 2 * BONE_CELL.y), BONE_CELL)
	sprite.offset = BONE_OFFSET
	sprite.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	return sprite
```
<!-- /código -->

## En `main.gd`

- **Tarsa lo propone** (`_talk`, `_statue_due`, `_propose_statue`): con su
  cantería terminada, hablar con ella fuera reparte los huesos y pone el
  pedestal (`_show_statue`). La misión queda seguida y el mapa marca el hueso
  más cercano.
- **Los huesos** no van a la bolsa, porque no son un material: se cuentan en
  `_statue["carried"]`. `_intent` ofrece «Recoger hueso» junto a uno
  (`_bone_at_hand`, `_pick_bone`) y «Poner huesos» junto al pedestal
  (`_give_bones`), que los lanza hacia él y cambia el dibujo.
- **Nadie lo atraviesa**: `_walkable` y `_blocked` dicen que no a sus
  casillas (`Statue.blocks`), y en ellas no crecen flores (`_ground.cover`).
- **La misión** (`_statue_mission`) cuenta los huesos, los puestos más los que
  llevas, y apunta al hueso más cercano o, si no queda ninguno, a la plaza.
- `_statue` se guarda con la partida.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _bear_shy := 0.0
## Tarsa's mammoth (`Statue`): `given`, the bones on the plinth, `carried`, the
## ones you have picked up, and `bones`, the cells where the rest still lie.
## Empty until she proposes it; saved. The plinth, and a picture per bone left.
var _statue := {}
var _plinth: Statue = null
var _bones := {}  # Vector2i -> Sprite2D


func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = not _storable().is_empty()
		# And it is as full as it is: spending what is in it, anywhere, empties it.
		_room.fill(_heap_of(_inside_of))
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		_name_action()
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
	_tend_bear()
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_name_action()
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
			beside = fire
	if _plinth:
		_plinth.ask(not _building
			and _plinth.position.distance_to(_player.position) < Statue.ASKS)
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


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
		person.say([["Aún falta para mi %s. Acércate al sitio y verás qué." % site.row()["name"],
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
		person.say([Folk.telling(who)])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(who))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	if _decks.has(cell):
		return true
	if not World.walkable(cell):
		return false
	# Whatever replaced the prop cleared the way: a crop grows in open ground and
	# a floor is a floor. These are the same
	# exclusions the `Streamer`'s `taken` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell):
		return true
	# A fire is in the way, for the people who walk cell by cell as much as for
	# him; a routine that says "the hearth" means beside it.
	if _fires.has(cell) or _placed.has(cell):
		return false
	if _plinth and Statue.blocks(cell):
		return false
	if _covered(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_streamer.props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	return not Harvestable.blocks(_prop_kind(cell))


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _indoors:
		return _intent_indoors()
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
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead) \
			and (_bag.placing != Work.TRAP or _at_den(ahead)):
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
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


## Whether a cell is taken up by the walls of any, for people walking round.
func _blocked(cell: Vector2i) -> bool:
	for building: House in _all:
		if building.blocks(cell):
			return true
	return _plinth != null and Statue.blocks(cell)


## What he is in the middle of, for the inventory: every building staked out
## and not finished, yours first - what it is, the stage it is on, and what that
## stage still wants against what you have of it, bag and stores. `id` is the
## building's kind, and `tracked` whether it is the one on the HUD.
func _missions() -> Array:
	var out := []
	var stock := _bag.stock()
	var open := _all.filter(func(building: House) -> bool: return not building.finished())
	var ids: Array = open.map(func(building: House) -> int: return building.kind) \
		+ _errands.keys().map(func(who: int) -> int: return Errand.MISSION + who) \
		+ ([Bear.MISSION] if _hunting() else []) \
		+ ([Statue.MISSION] if _gathering_bones() else [])
	var follow := -1
	if _tracking in ids:
		follow = _tracking
	elif not ids.is_empty():
		follow = ids[open.size() - 1] if not open.is_empty() else ids[0]
	for building: House in open:
		var who := _owner_of(building)
		var title := "Mi casa" if who < 0 else "%s de %s" % [
			building.row()["name"].capitalize(), Folk.KINDS[who]["name"]]
		var stages := building.stages()
		var step := "Fase %d de %d: %s" % [building.next_stage() + 1, stages.size(),
			stages[building.next_stage()]["name"].to_lower()]
		var needs := []
		var wanted := building.needs()
		for resource: StringName in wanted:
			needs.append({"icon": Handover.ICONS[resource], "name": Bag.NAMES[resource],
				"have": stock.get(resource, 0), "want": wanted[resource]})
		if needs.is_empty():
			step += " - lista para construir"
		out.append({"id": building.kind, "title": title, "step": step, "needs": needs,
			"tracked": building.kind == follow,
			"at": building.position + House.PLAN.get_center()})
	# The errands: where the find is, until you have it, and then whoever wants it.
	var people := _village.whereabouts() if not _errands.is_empty() else {}
	for who: int in _errands:
		var errand: Dictionary = _errands[who]
		var kind: int = errand["find"]
		var row: Dictionary = Errand.KINDS[kind]
		var name: String = Folk.KINDS[who]["name"]
		var found: bool = errand["found"]
		var person: Villager = _village.folk.get(who)
		var at := Grid.cell_to_world(errand["cell"])
		if found:
			at = person.position if person \
				else Grid.cell_to_world(people.get(who, Folk.KINDS[who]["home"]))
		out.append({"id": Errand.MISSION + who, "title": "Encargo de %s" % name,
			"step": "Llévaselo a %s" % name if found else "Busca %s en %s" % [row["name"],
				World.ZONES[World.zone_at(errand["cell"])]["name"]],
			"needs": [{"icon": Errand.icon(kind), "name": row["name"],
				"have": 1 if found else 0, "want": 1}],
			"tracked": Errand.MISSION + who == follow, "at": at})
	if _hunting():
		out.append(_bear_mission(follow == Bear.MISSION))
	if _gathering_bones():
		out.append(_statue_mission(follow == Statue.MISSION))
	return out


func _offered_works() -> Array:
	...


# --------------------------------------------------------------------------
# Tarsa's mammoth
# --------------------------------------------------------------------------

## Whether Tarsa has a statue to propose: her stoneyard is up and she has not
## yet.
func _statue_due() -> bool:
	return _statue.is_empty() and _village.state(Folk.MASON) >= Folk.HOUSED


## Whether there are still bones to find or to put on the plinth: what makes it
## a mission.
func _gathering_bones() -> bool:
	return not _statue.is_empty() and _statue["given"] < Statue.BONES


## Tarsa proposes the mammoth: the plinth goes up in the square at once, and the
## bones are scattered over the world.
func _propose_statue(person: Villager) -> bool:
	var bones := Statue.scatter(_rng)
	if bones.is_empty():
		return false
	_statue = {"given": 0, "carried": 0, "bones": bones}
	_show_statue()
	_tracking = Statue.MISSION
	_refresh_craft()
	person.say([[KeyPad.keyed("Hay huesos de mamut por todas partes. Tráeme los %d y lo levantamos en la plaza, sobre una piedra mía. Te marco en el mapa {map} dónde está el más cercano." % Statue.BONES),
		Statue.BONES, Statue.ICON, &"arrow", &"house"]])
	return true


## The plinth with the bones on it, and every bone still lying out there, as
## `_statue` has them: when Tarsa proposes it and on loading.
func _show_statue() -> void:
	if _plinth:
		_plinth.queue_free()
		_plinth = null
	for bone: Sprite2D in _bones.values():
		bone.queue_free()
	_bones.clear()
	if _statue.is_empty():
		return
	_plinth = Statue.new()
	_plinth.given = _statue["given"]
	_entities.add_child(_plinth)
	_ground.cover(Statue.cells())
	for cell: Vector2i in _statue["bones"]:
		_bones[cell] = Statue.make(cell)
		_entities.add_child(_bones[cell])
	_stand_in_front()


## The bone within reach, or `Errand.NOWHERE`.
func _bone_at_hand() -> Vector2i:
	for cell: Vector2i in _bones:
		if _bones[cell].position.distance_to(_player.position) < Errand.REACH:
			return cell
	return Errand.NOWHERE


## Picks a bone up: he bends for it, and it is one more to carry home.
func _pick_bone(cell: Vector2i) -> void:
	_player.face(_bones[cell].position - _player.position)
	if not _player.act(Player.PICK):
		return
	await _player.action_hit
	if not _bones.has(cell):
		return
	_bones[cell].queue_free()
	_bones.erase(cell)
	_statue["bones"].erase(cell)
	_statue["carried"] += 1
	_sound.play(&"recoger")
	_refresh_craft()
	var line := "Un hueso de mamut. Ya llevo %d." % _statue["carried"]
	if _statue["bones"].is_empty():
		line = "¡El último! Se los llevo a la plaza."
	_says.say([[line, _statue["carried"], Statue.ICON]])


## Puts every bone carried on the plinth: they fly to it, and it is drawn with
## them in place. The last one finishes the mammoth.
func _give_bones() -> void:
	var count: int = _statue["carried"]
	_statue["carried"] = 0
	_statue["given"] += count
	_player.face(_plinth.position - _player.position)
	_player.act(Player.GIVE)
	var last: Handover = null
	for i in count:
		last = Handover.throw(_entities, Statue.ICON, _player.position,
			_plinth.position + Vector2(0.0, -40.0), Handover.REACH + i * Handover.STAGGER)
	await last.landed
	if not _plinth:
		return
	_plinth.given = _statue["given"]
	var dust := Puff.of(Puff.STONE)
	dust.position = _plinth.position
	_entities.add_child(dust)
	_sound.play(&"recoger")
	_refresh_craft()
	if _plinth.finished():
		_plinth.say([["¡El mamut, entero! Ya tiene el pueblo algo que enseñar.", Statue.ICON]])
	else:
		_plinth.say([[Statue.BONES - _statue["given"], Statue.ICON]])


## The mammoth, as a mission: the bones still to find, then the plinth.
func _statue_mission(tracked: bool) -> Dictionary:
	var at := _plinth.position
	var step := "Lleva los huesos a la plaza"
	var bones: Array = _statue["bones"]
	if not bones.is_empty():
		step = "Busca huesos de mamut"
		var nearest: Vector2i = bones[0]
		var here := _player_cell()
		for cell: Vector2i in bones:
			if Vector2(cell - here).length() < Vector2(nearest - here).length():
				nearest = cell
		at = Grid.cell_to_world(nearest)
	return {"id": Statue.MISSION, "title": "El mamut de Tarsa", "step": step,
		"needs": [{"icon": Statue.ICON, "name": "huesos",
			"have": _statue["given"] + _statue["carried"], "want": Statue.BONES}],
		"tracked": tracked, "at": at}
```

**`scripts/main.gd`** (cambios)

```gdscript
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
		"at": _inside_of.position + House.OUTSIDE if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
		"errands": _errands, "errand_done": _errand_done,
		"bear": _bear,
		"statue": _statue,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = _placed[cell].kind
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
	for cell: Vector2i in placed:
		_place_work(placed[cell], cell)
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
	for who: int in _errands:
		if not _errands[who]["found"]:
			_place_find(who)

	for resource in _bag.carried:
		_show_stock(resource)
	_show_stores()
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y juega hasta que Tarsa tenga su cantería. Háblale fuera: aparece
la piedra en la plaza y la misión «El mamut de Tarsa» con 0/10. Sigue la marca
del mapa (**M**) hasta un hueso y recógelo con **E**. Con unos cuantos, vuelve
y ponlos en la piedra: con cuatro se levantan las patas, con ocho el lomo, y
con diez el mamut está entero.

## Fin

Eso es todo. Has construido, desde un proyecto vacío, un mundo de 280×280 casillas
que no se guarda en ningún sitio porque se calcula, un cavernícola que anda, tala,
pica, pesca, siembra, caza, come, explora y duerme junto al fuego, un pueblo de maestros que
llegan de uno en uno, un cocinero, un oso al que seguirle el rastro, un mamut que
reconstruir hueso a hueso, y la casa, los talleres y los almacenes que les
levantas.

Si vas a seguir por tu cuenta, el patrón que más te va a servir es el que se ha
repetido en casi todas las lecciones, y esta última lo ha vuelto a usar: las
variantes son filas de una tabla, no ramas del código. Un cultivo, un maestro, un
plato, una zona o una herramienta nueva deberían ser una fila más. Y `main.gd` sigue
siendo el único sitio que gasta, cobra y apunta lo que has cambiado; todo lo demás
avisa hacia arriba con señales.

Para exportar el juego, recuerda añadir `data/*.txt` al filtro de inclusión de la
exportación: las rutinas y los lugares no son recursos y Godot no los incluye solo.
