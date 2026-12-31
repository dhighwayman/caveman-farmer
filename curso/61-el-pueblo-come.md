# 61. El pueblo come

Hasta ahora el pueblo crecía solo: cada aldeano llegaba, te enseñaba su oficio,
le levantabas la casa, y a partir de ahí vivía de nada. Ahora el pueblo tiene
un gasto, y es tuyo mantenerlo.

Cada aldeano, al darte las gracias por su casa, te dice lo que el pueblo va a
necesitar desde entonces:

- Urko, el de la madera: una de madera al día **por cada casa**, para
  remendarlas.
- Tarsa, la de la piedra: una de piedra al día por cada casa, para los muros.
- Ameka, la pescadora: un pescado al día **por cada persona** del pueblo.
- Dako, el cazador: una pieza de carne al día por persona.
- Bruk, el agricultor: algo del campo al día por persona, sea cosecha guardada
  en la cantina o grano del granero.

Todo se paga al amanecer y **sólo de los almacenes**, nunca de tu bolsa: para
que el pueblo coma hay que dejarlo en el montón de cada edificio. A cambio, el
pueblo también trabaja: cada aldeano asentado deja al amanecer 5 de lo suyo en
su almacén (Urko y Ruma madera, Tarsa piedra, Ameka pescado, Bruk hierba, Dako
carne). Al principio eso basta, porque Urko sólo pide dos maderas al día y trae
cinco. Con el pueblo entero ya no: siete bocas comen siete pescados, y Ameka
trae cinco.

Si un amanecer falta algo, el pueblo se enfada. Nadie trabaja (salen a pasear),
nadie te manda a ningún encargo, y nadie te ayuda a construir. Se les pasa el
primer amanecer en que todo se paga.

Junto al reloj, un panel nuevo dice cómo está el pueblo, contento o enfadado, y
cuánto gasta al día de cada cosa frente a lo que hay guardado: «-7 (2)», en rojo
cuando no llega. Pinchándolo se despliega lo que hay en todos los almacenes.

## El consumo, una columna más

El consumo es de cada aldeano, así que va en `Folk.KINDS`, como su oficio:
`upkeep` dice qué almacén toma (`takes`), si cuenta casas o cabezas (`per`) y
lo que dice al explicarlo (`says`). `GATHERS` es lo que cada uno trae al día:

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
## What they bring home goes on their building's heap (`GATHERS` a day, at
## dawn, while the village is content): a village going about its life, and
## what keeps it fed.
##
## `upkeep` is what the village eats once they are housed, and they say so
## (`says`) when they thank you: `takes` of a store a day, `per` house standing
## (`PER_HOUSE`) or person living in the village (`PER_HEAD`). It is paid at
## dawn out of the stores alone, never the bag; a dawn with anything short
## leaves the village unhappy, a second one angry (`main.gd`'s `_feed_village`,
## warned of the evening before by `_warn_short`), and angry nobody sends you
## on errands or helps you build until a dawn is paid in full.
const KINDS := {
	FISHER: {"name": "Ameka", "errand": Errand.SHELL, "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true},
		"upkeep": {"takes": &"fish", "per": PER_HEAD,
			"says": "Cada uno en el pueblo se come un pescado al día. Que no falten en el almacén del pesquero, o nos enfadaremos."}},
	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE, "sacks": true,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"},
		"upkeep": {"takes": Bag.HARVEST, "per": PER_HEAD,
			"says": "Y cada uno se come algo del campo al día: guarda la cosecha en la cantina, o el grano en el granero."}},
	ELDER: {"name": "Urko", "errand": Errand.YEW, "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3,
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"},
		"upkeep": {"takes": &"wood", "per": PER_HOUSE,
			"says": "Una casa se cae si no se remienda: una de madera al día por cada casa. Tenla siempre en el almacén de la carpintería."}},
	MASON: {"name": "Tarsa", "errand": Errand.OBSIDIAN, "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3,
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"},
		"upkeep": {"takes": &"stone", "per": PER_HOUSE,
			"says": "Y los muros piden piedra: una al día por cada casa. Que no falte en el almacén de la cantería."}},
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "teaches": Toolkit.FIRE, "after": FARMER,
		"builds": House.INVENTOR, "site": World.VILLAGE[&"taller"], "invents": true,
		"works": {"props": [Harvestable.TREE, Harvestable.STUMP, Harvestable.WOOD],
			"chips": Puff.WOOD, "carries": &"wood"}},
	HUNTER: {"name": "Dako", "errand": Errand.ANTLERS, "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "teaches": Toolkit.SPEAR,
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true},
		"upkeep": {"takes": &"meat", "per": PER_HEAD,
			"says": "Cada uno en el pueblo se come una pieza de carne al día. Que no falte en el ahumadero."}},
	COOK: {"name": "Brak", "errand": Errand.HONEY, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2,
		"cooks": true, "comes": &"cosecha",
		"builds": House.CANTINA, "site": World.VILLAGE[&"cantina"]},
}

## How much of their trade a settled villager puts on their heap a day.
const GATHERS := 5
## What an `upkeep` is counted by: the buildings standing finished, yours too,
## or the people living in the village, you not among them.
const PER_HOUSE := 0
const PER_HEAD := 1
```
<!-- /código -->

## Almacenes que sólo son almacenes

Hasta ahora los almacenes se gastaban siempre junto con la bolsa (`take`,
`take_out`). El consumo no: `in_stores` y `take_stored` sólo miran los
almacenes, y para el campo miran primero los cacharros de la cantina y luego el
grano del granero. `store` es lo que un aldeano deja en su montón, sin límite:

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
func take_out(resource: StringName, most: int) -> int:
	...


## What the stores alone hold of `keeps`, for the village's upkeep, which
## never comes out of your bag: for `HARVEST`, the cantina's pots and the
## granary's grain together, because either is something from the field.
func in_stores(keeps: StringName) -> int:
	if keeps == HARVEST:
		return kept(HARVEST) + kept(SEEDS)
	return stored.get(keeps, 0)


## Takes up to `most` of `keeps` out of the stores alone, the pots before the
## grain, and says how many came.
func take_stored(keeps: StringName, most: int) -> int:
	if keeps != HARVEST:
		var got := mini(most, stored.get(keeps, 0))
		if got > 0:
			stored[keeps] -= got
			if stored[keeps] <= 0:
				stored.erase(keeps)
		return got
	var taken := 0
	for store: Dictionary in [harvest_store, seed_store]:
		for kind: int in store.keys():
			var got := mini(most - taken, store[kind])
			store[kind] -= got
			taken += got
			if store[kind] <= 0:
				store.erase(kind)
			if taken >= most:
				return taken
	return taken


## What a villager brings home, onto their store's heap: no limit there.
func store(resource: StringName, amount: int) -> void:
	stored[resource] = stored.get(resource, 0) + amount
```
<!-- /código -->

Enfadado, nadie trabaja: `_works_at`, que cada aldeano pregunta al llegar a su
sitio y antes de cada golpe, dice que no, y se van a pasear:

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
var host: Villager = null
## The village went hungry at the last dawn (`main.gd`'s `_feed_village`):
## nobody works until a dawn is paid in full.
var upset := false


## Whether `cell` is something of `who`'s trade to work at: water for a fisher,
## one of their `props` for the rest - still, since a rock you picked clean is
## gone from under the blows of someone who set out for it.
func _works_at(cell: Vector2i, who: int) -> bool:
	# Upset, nobody works: they stroll about instead.
	if upset:
		return false
	var trade: Dictionary = Folk.KINDS[who]["works"]
	return World.watery(cell) if trade.get("water", false) \
		else kind_at.call(cell) in trade.get("props", [])
```
<!-- /código -->

## El amanecer

`main.gd` guarda el último día que pagó (`_fed_day`) y cobra cada amanecer que
falte, por si se carga una partida. `_feed_village` primero deja lo que traen
los aldeanos (si no estaban enfadados, porque entonces no han trabajado), y
luego cobra. Lo que falta se apunta en `_short_of`, para que lo digan los
aldeanos y el aviso: «falta 2 de pescado y 1 de carne». Las casas son las
terminadas, la tuya incluida, y las cabezas, los aldeanos que viven ya en el
pueblo; tú no cuentas.

Enfadado el pueblo, hablar con un aldeano fuera de casa sólo da la queja. No
salen encargos (`_errand_waits`), ni el oso, ni el mamut, y `_build` se niega
antes de coger nada. Y `_housed`, después de las gracias, hace que el aldeano te
explique su parte del consumo. El panel del pueblo se pide en cada `_process`,
porque los almacenes cambian a cualquier hora (un montón que dejas, un precio que
pagas, una obra), y tiene que enseñar lo que hay ahora, no lo que había al
amanecer:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _statue := {}
## The village's upkeep (`Folk.KINDS`' `upkeep`): the last day whose dawn was
## paid (or tried), whether it went short, and of what (store -> how many it
## lacked), for the villagers to say. Saved.
var _fed_day := 1
var _upset := false
var _short_of := {}


func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	# The village's panel says what the stores hold now, whatever emptied or
	# filled them - a heap, a price, a building - not what they held at dawn.
	# It rebuilds only when something changed.
	_hud.show_village(_upkeep(), _in_stores(), _upset)
	if _crossing:
		return
	Cursor.point(_pointer())
	_show_ghost()
	# A work clicked down out of reach: set down once he is beside it, or
	# forgotten if he went elsewhere.
	if _set_at != NOWHERE and not _player.following() and _free():
		var at := _set_at
		_set_at = NOWHERE
		if _beside(at) and _can_set(at):
			_set_down(at)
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
	var beckoning := _beckoning()
	for who: int in _village.folk:
		_village.folk[who].beckons = who in beckoning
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
	if _errands.has(who) and _errand_ready(who):
		_deliver(who, person)
		return
	# Upset, out of doors, nobody has anything for you but the complaint: no
	# errand, no bear, no mammoth, until the village has eaten.
	if _upset and person != _village.host and _village.works(who):
		person.say([["Con hambre no se trabaja. Falta %s en los almacenes." % _lacking_words(),
			&"store", &"tired"]])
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


## The same, wherever they are: whether talking to them out of doors would send
## you on an errand now.
func _errand_waits(who: int) -> bool:
	if not Folk.KINDS[who].has("errand"):
		return false
	if not _village.works(who) or _errands.has(who) or _upset:
		return false
	if not _errand_done.has(who):
		return true
	# Once done, asked again only while it is still good for something - a
	# master's tool not made yet that wants more of it than you have - and a
	# day after the last: otherwise they would send you for what nobody needs.
	return _errand_wanted(Folk.KINDS[who]["errand"]) \
		and _clock.now() - _errand_done[who] >= Clock.DAY


## Their house is up: they move in, and say what they are about now that they
## have somewhere to be it.
func _housed(who: int) -> void:
	_village.lessons[who] = Folk.HOUSED
	if who == Folk.ELDER:
		_streamer.relook()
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
	# And now that they live here, what the village needs of you for it.
	var upkeep: Dictionary = Folk.KINDS[who].get("upkeep", {})
	if not upkeep.is_empty() and is_instance_valid(person):
		var takes: Variant = Dish.CROP_ICONS[0] if upkeep["takes"] == Bag.HARVEST \
			else Handover.ICONS[upkeep["takes"]]
		person.say([[upkeep["says"], &"store", takes, &"arrow",
			&"house" if upkeep["per"] == Folk.PER_HOUSE else &"hello"]])
		await person.finished_speaking
	if is_instance_valid(person):
		_village.send_home(who)


## The action key at a building that still has something to put up: it hands
## over what the next stage wants, and once nothing is missing, puts it up.
func _build(site: House) -> void:
	# Nobody helps raise a building in a hungry village.
	if _upset:
		_hud.deny_materials()
		if not _says.busy():
			_says.say([["El pueblo está enfadado: hasta que coma, nadie me ayuda a construir.",
				&"house", &"tired"]])
		return
	# Whatever it still wants that you have goes onto it first - the bag, then
	# the stores - so a stage can want more than a bag holds, and a full store
	# is a stage built in one go.
	var handed := {}
	var wanted := site.needs()
	for resource: StringName in wanted:
		var amount := _bag.take_out(resource, wanted[resource])
		if amount > 0:
			site.give(resource, amount)
			_show_stock(resource)
			handed[resource] = amount
	var missing := site.needs()
	if not missing.is_empty():
		if not handed.is_empty():
			# Seen going over, the way paying a teacher is: hands out, and each
			# piece flies to the building that asked for it.
			var middle := site.position + House.PLAN.get_center()
			_player.face(middle - _player.position)
			_player.act(Player.GIVE)
			Handover.pay(_entities, handed, _player.position, middle)
			_sound.play(&"recoger")
			site.ask(true)
		else:
			_hud.deny_materials(missing)
		return
	# Everything is there: the work itself, if there is the strength for it.
	var stage: Dictionary = site.stages()[site.next_stage()]
	if not _has_energy(stage["energy"]):
		return
	_spend(stage["energy"])
	_sound.play(&"construir")
	site.ask(false)
	_refresh_craft()
	_raise(site)


func _refresh_craft() -> void:
	...


## Store -> what is in it, every material and the field's (`Bag.HARVEST`):
## what the HUD's village panel unfolds to.
func _in_stores() -> Dictionary:
	var out := {}
	for resource: StringName in _bag.carried:
		out[resource] = _bag.in_stores(resource)
	out[Bag.HARVEST] = _bag.in_stores(Bag.HARVEST)
	return out


## A new day only turns the counter: energy comes back from sleeping, and where
## you sleep decides how much, because time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)
	# Every dawn not yet paid - one, unless a load skipped some.
	while _fed_day < day:
		_fed_day += 1
		_feed_village()


# --------------------------------------------------------------------------
# The village's upkeep
# --------------------------------------------------------------------------

## Every building standing finished, yours too: what `Folk.PER_HOUSE` counts.
func _houses() -> int:
	return _all.filter(func(building: House) -> bool: return building.finished()).size()


## The people living in the village, you not among them: `Folk.PER_HEAD`.
func _heads() -> int:
	return Folk.KINDS.keys().filter(_village.works).size()


## What the village eats a day, store -> how much: every housed villager's
## `upkeep`, counted by houses or by heads.
func _upkeep() -> Dictionary:
	var out := {}
	for who: int in Folk.KINDS:
		var upkeep: Dictionary = Folk.KINDS[who].get("upkeep", {})
		if upkeep.is_empty() or _village.state(who) < Folk.HOUSED:
			continue
		var count := _houses() if upkeep["per"] == Folk.PER_HOUSE else _heads()
		if count > 0:
			out[upkeep["takes"]] = out.get(upkeep["takes"], 0) + count
	return out


## A dawn in the village: first what each settled villager brought home goes
## onto their heap - not if they were upset, since then nobody worked - and
## then the day's upkeep comes out of the stores, never your bag. Anything
## short and the village is upset until a dawn is paid in full.
func _feed_village() -> void:
	if not _upset:
		for who: int in Folk.KINDS:
			var trade: Dictionary = Folk.KINDS[who].get("works", {})
			if trade.has("carries") and _village.works(who):
				_bag.store(trade["carries"], Folk.GATHERS)
	_short_of = {}
	var upkeep := _upkeep()
	for takes: StringName in upkeep:
		var got := _bag.take_stored(takes, upkeep[takes])
		if got < upkeep[takes]:
			_short_of[takes] = upkeep[takes] - got
	var was := _upset
	_upset = not _short_of.is_empty()
	_village.upset = _upset
	_refresh_craft()
	if _upset and not was:
		_says.say([["El pueblo pasa hambre: falta %s en los almacenes." % _lacking_words(),
			&"house", &"tired"]])
	elif was and not _upset:
		_says.say([["Hoy el pueblo ha comido. Vuelven al trabajo.", &"house", &"full"]])


## What the last dawn lacked, in words: "2 de madera y 1 de pescado".
func _lacking_words() -> String:
	var parts := []
	for takes: StringName in _short_of:
		var name: String = "cosecha" if takes == Bag.HARVEST else Bag.NAMES[takes]
		parts.append("%d de %s" % [_short_of[takes], name])
	if parts.size() < 2:
		return "".join(parts)
	return "%s y %s" % [", ".join(parts.slice(0, -1)), parts[-1]]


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
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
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
	# Before the clock, which announces the day: a game saved before the
	# upkeep has paid every dawn so far.
	_fed_day = data.get("fed_day", data["clock"][0])
	_upset = data.get("upset", false)
	_short_of = data.get("short_of", {})
	_village.upset = _upset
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

## El panel del pueblo

`VillagePanel` es un `PanelContainer` que se construye en código, porque sus
filas cambian con lo que se consume. Está oculto mientras nadie consume nada, y
al pincharlo (`_gui_input`) despliega los almacenes. Sólo se reconstruye si ha
cambiado algo, porque se le llama en cada fotograma:

<!-- código: scripts/village_panel.gd -->
**`scripts/village_panel.gd`**

```gdscript
class_name VillagePanel
extends PanelContainer

## Beside the clock: what the village eats a day out of the stores
## (`main.gd`'s `_upkeep`), against what the stores hold of it, and whether it
## is content. A click unfolds every store - the one place out of doors that
## says what is put by, because the upkeep is paid out of the stores alone and
## you need to know what is in them without walking into each building. A need
## that tomorrow's dawn will not meet, counting what is still to come home
## today (`main.gd`'s `_tomorrow`), is drawn in the warning colour, and a line
## under them says so: the day before, not the morning after.
##
## Hidden until somebody's upkeep has started: before then the village eats
## nothing, and a panel of noughts would be one more thing to read.

## The order the needs are shown in: the houses' first, then the mouths'.
const ORDER := [&"wood", &"stone", &"fish", &"meat", Bag.HARVEST]
const CONTENT := Color(0.62, 0.86, 0.45)
const UPSET := Color(1.00, 0.62, 0.50)
## The pictures at half their size, as in the corner.
const ICON := Vector2(14, 12)

var _mood: Label
var _needs: HBoxContainer
var _stores: GridContainer
## What was last shown, so a refresh that changes nothing rebuilds nothing.
var _shown := []


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Clic: lo que hay en los almacenes"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_mood = Label.new()
	box.add_child(_mood)
	_needs = HBoxContainer.new()
	_needs.add_theme_constant_override("separation", 8)
	_needs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_needs)
	_stores = GridContainer.new()
	_stores.columns = 3
	_stores.add_theme_constant_override("h_separation", 8)
	_stores.visible = false
	_stores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_stores)


## `upkeep` is store -> eaten a day, `stores` store -> what is in it (every
## material, and `Bag.HARVEST` for the field's pots and grain together).
func show_village(upkeep: Dictionary, stores: Dictionary, upset: bool) -> void:
	var shown := [upkeep, stores, upset]
	if shown == _shown:
		return
	_shown = shown.duplicate(true)
	visible = not upkeep.is_empty()
	_mood.text = "Pueblo enfadado" if upset else "Pueblo contento"
	_mood.add_theme_color_override("font_color", UPSET if upset else CONTENT)
	_clear(_needs)
	for takes: StringName in ORDER:
		if not upkeep.has(takes):
			continue
		var have: int = stores.get(takes, 0)
		_needs.add_child(_count(takes, "-%d (%d)" % [upkeep[takes], have],
			UPSET if have < upkeep[takes] else Color.WHITE))
	_clear(_stores)
	for keeps: StringName in stores:
		if stores[keeps] > 0:
			_stores.add_child(_count(keeps, str(stores[keeps]), Color.WHITE))
	if _stores.get_child_count() == 0:
		var none := Label.new()
		none.text = "Almacenes vacíos"
		_stores.add_child(none)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_stores.visible = not _stores.visible
		accept_event()


## A store's picture and a number after it.
func _count(keeps: StringName, text: String, tone: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = Dish.CROP_ICONS[0] if keeps == Bag.HARVEST else Handover.ICONS[keeps]
	icon.custom_minimum_size = ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", tone)
	row.add_child(label)
	return row


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
```
<!-- /código -->

El HUD lo coloca a la izquierda del reloj, como coloca la energía junto a la
barra rápida, pero algo más separado (`APART`), porque son dos cosas que leer y
no una línea:

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=21 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="15_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="16_obsidian"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_resin.png" id="17_resin"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_flax.png" id="18_flax"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_yew.png" id="19_yew"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Script" path="res://scripts/village_panel.gd" id="20_village"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)

[sub_resource type="StyleBoxEmpty" id="StyleBoxEmpty_do"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Panel" type="PanelContainer" parent="."]
offset_left = 4.0
offset_top = 4.0
offset_right = 4.0
offset_bottom = 4.0

[node name="Box" type="VBoxContainer" parent="Panel"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Bag" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
custom_minimum_size = Vector2(14, 15)
layout_mode = 2
size_flags_vertical = 0
texture = SubResource("AtlasTexture_bag")
expand_mode = 1
stretch_mode = 5

[node name="Timber" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("2_wood")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("15_oak")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("19_yew")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Timber"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line1" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Rock" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("3_stone")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("16_obsidian")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("17_resin")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Rock"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line2" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Greens" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("4_herb")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("18_flax")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Greens"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line3" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Food" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("8_fish")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("12_meat")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Line4" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Grain" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Trigo" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Cebada" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Lentejas" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Guisantes" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Short" type="Label" parent="Panel/Box"]
visible = false
layout_mode = 2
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

[node name="Energy" type="Control" parent="Vigor"]
custom_minimum_size = Vector2(96, 30)
layout_mode = 2
script = ExtResource("5_energy")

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
const BESIDE := 10.0
## And between the village's panel and the clock, which are two things to read
## rather than one line.
const APART := 24.0


@onready var _bar: Control = $Hotbar
@onready var _upkeep: VillagePanel = $Upkeep
@onready var _clock: Control = $Clock


func _ready() -> void:
	_build_spot()
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: item_picked.emit())
	# The energy is its own panel, left of the quick bar rather than in it: what
	# you have left in you is not one of the things in your hands.
	_bar.item_rect_changed.connect(_beside_bar)
	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The village's upkeep, left of the clock, the same way.
	_clock.item_rect_changed.connect(_beside_clock)
	_upkeep.resized.connect(_beside_clock)
	_beside_clock.call_deferred()
	# The grain's pictures are drawn, as the seed slot's are (`Crop.draw_seeds`),
	# at half the size, like every picture in the corner.
	for kind: int in _grain:
		var icon: Control = _grain[kind].get_parent().get_node(^"Icon")
		icon.draw.connect(func() -> void:
			icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			Crop.draw_seeds(icon, kind, Rect2(Vector2.ZERO, icon.size * 2.0)))


func _beside_bar() -> void:
	...


## Puts the village's panel just left of the clock, level with its top.
func _beside_clock() -> void:
	var size := _upkeep.get_combined_minimum_size()
	_upkeep.size = size
	_upkeep.position = Vector2(_clock.position.x - size.x - APART, _clock.position.y)


## What the village eats a day, what the stores hold, and whether it is upset:
## see `VillagePanel`.
func show_village(upkeep: Dictionary, stores: Dictionary, upset: bool) -> void:
	_upkeep.show_village(upkeep, stores, upset)
```
<!-- /código -->

## Pruébalo

Termina la carpintería de Urko y escucha lo que dice después de las gracias.
Duerme una noche: el panel junto al reloj aparece con «-2 (3)»: dos casas, y
Urko ha traído cinco y se han comido dos. Vacía el almacén gastando la madera
en otra obra, duerme, y el pueblo amanece enfadado: Urko no tala, no te manda a
por tejo, y la obra no avanza. Deja madera en la carpintería y duerme otra vez.
