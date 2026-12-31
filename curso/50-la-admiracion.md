# 50. La admiración

Hasta ahora, para saber si alguien tenía un encargo para ti había que ir a
hablar con él: Urko te manda a por tejo una vez al día, Dako te habla del oso
cuando tiene ahumadero y Ruma taller, Tarsa del mamut cuando tiene cantería. Pero
nada decía *quién* tenía algo que pedirte. Ahora lo lleva encima: una
**admiración** de PixelLab sobre la cabeza, subiendo y bajando para que se vea
de lejos, y la misma admiración sobre su muñequito en el mapa.

## Quién tiene algo que encargarte

La pregunta ya la hacía `_talk`, en tres sitios: `_bear_due` para Dako,
`_statue_due` para Tarsa y `_errand_due` para cualquiera con un `errand` en su
fila. Esta última pedía además que no fuera el anfitrión de una sala (dentro no
se mandan recados), así que la partimos en dos: `_errand_waits`, que no
necesita a la persona y sirve para quien está lejos o ni siquiera está cargado,
y `_errand_due`, que es eso más «no estás en su sala». `_beckoning` junta las
tres preguntas, en el mismo orden que `_talk`, para que la admiración no
prometa nunca lo que hablar con él no daría. Y una cuarta, la primera: quien
acaba de llegar a ofrecerte su oficio. Un maestro (o el cocinero) traído hasta
tu puerta está aún en `COMING` (por eso se mira también que esté en
`_village.folk`, que es estar ya aquí), y en `ASKING` una vez que te ha
saludado y hasta que le pagas.

Y si la admiración va a estar ahí todo el rato, que no mienta sobre lo que
importa: un encargo que ya hiciste se repetía cada día para siempre, aunque
lo que te traías no sirviera ya para nada. Ahora el primero se pide siempre,
pero los siguientes solo mientras alguna herramienta de maestro que aún no
has hecho necesite más de ese hallazgo del que tienes (`_errand_wanted`):
Dako te manda a por astas mientras te falten para el pico y la lanza, y Brak
te pide miel una sola vez.

<!-- código: scripts/main.gd _errand_due _errand_waits _errand_wanted _beckoning -->
**`scripts/main.gd`** (cambios)

```gdscript
## Whether somebody has an errand for you: they have one in their row, they are
## settled (`Village.works`), you are not on one of theirs already, and a day
## has gone by since the last. Only out of doors: at their bench they make
## things, and the first time in, they show you round.
func _errand_due(who: int, person: Villager) -> bool:
	return person != _village.host and _errand_waits(who)


## The same, wherever they are: whether talking to them out of doors would send
## you on an errand now.
func _errand_waits(who: int) -> bool:
	if not Folk.KINDS[who].has("errand"):
		return false
	if not _village.works(who) or _errands.has(who):
		return false
	if not _errand_done.has(who):
		return true
	# Once done, asked again only while it is still good for something - a
	# master's tool not made yet that wants more of it than you have - and a
	# day after the last: otherwise they would send you for what nobody needs.
	return _errand_wanted(Folk.KINDS[who]["errand"]) \
		and _clock.now() - _errand_done[who] >= Clock.DAY


## Whether the masters' tools you have still to make want more of a find than
## you have, kept by the villagers or carried.
func _errand_wanted(find: int) -> bool:
	var wanted := 0
	for tool: int in Toolkit.MASTERS:
		if not _bag.masters.has(tool):
			wanted += Toolkit.MASTERS[tool]["finds"].get(find, 0)
	return _bag.all_finds().get(find, 0) < wanted


## Who has something for you, out of doors: a newcomer come to offer you their
## trade (fetched to your door, `COMING`, or met and still asking, `ASKING`: a
## teacher's tool, the cook's cantina), an errand, Dako's bear, Tarsa's mammoth.
## The same tests `_talk` makes, in its order, so the mark over a head
## (`Villager.beckons`) and on the map never promises what talking to them
## would not give.
func _beckoning() -> Array:
	var out := []
	for who: int in Folk.KINDS:
		var row: Dictionary = Folk.KINDS[who]
		var state := _village.state(who)
		var comes := state == Folk.ASKING or state == Folk.COMING and _village.folk.has(who)
		if ((row.has("teaches") or row.has("cooks")) and comes) \
				or (who == Folk.HUNTER and _bear_due()) or (who == Folk.MASON and _statue_due()) \
				or _errand_waits(who):
			out.append(who)
	return out
```
<!-- /código -->

Cada fotograma, fuera de casa, `_process` le dice a cada aldeano cargado si la
lleva. Son media docena como mucho, y las tres preguntas son unas
comparaciones: no hace falta guardarlo en ningún sitio.

<!-- código: scripts/main.gd _process -->
**`scripts/main.gd`** (cambios)

```gdscript
func _process(_delta: float) -> void:
	if _crossing:
		return
	Cursor.point(_pointer())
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
```
<!-- /código -->

## Sobre la cabeza

El dibujo es un `create_image_pixen` de 16×16 (ver el apéndice de arte). El
aldeano lo lleva en un `Sprite2D` suyo, encima de lo alto de su celda (el doble
del `offset` de su dibujo, que tiene los pies en el nodo) y se apaga mientras
habla, porque el bocadillo cuelga en el mismo sitio.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
var _speech: Speech

## A PixelLab exclamation mark over their head while they have something to send
## you off on (`main.gd`'s `_beckoning`), bobbing so it is seen from afar.
const BECKON := preload("res://assets/ui/icon_beckon.png")
const BECKON_BOB := 2.0
const BECKON_SPEED := 4.0
var beckons := false
var _beckon: Sprite2D


func _ready() -> void:
	_sprite.texture = Folk.sheet_of(who)
	# Feet on the node. Measured from the sheet rather than written in the scene,
	# because PixelLab cuts each person's cell to what they reach - a broad man is
	# a taller cell than a slight woman - and the cell's bottom edge is the floor.
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_cell = Grid.world_to_cell(position)
	if reach == 0 and anchor == Vector2i.ZERO:
		anchor = home
		reach = Folk.KINDS[who]["roam"]
	_rest = randf_range(rest_min, rest_max)
	# Staggered on purpose: without it every villager in a village starts its
	# first step on the same frame and the place looks mechanical for as long as
	# it takes them to drift apart.
	_walk_time = randf() * _sprite.hframes
	_face(Player.SOUTH)
	_beckon = Sprite2D.new()
	_beckon.texture = BECKON
	_beckon.centered = false
	_beckon.visible = false
	add_child(_beckon)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)
	if trade.get("rod", false):
		_tool = Rod.new()
		_tool.visible = false
		add_child(_tool)


func _process(delta: float) -> void:
	_show_beckon()
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		_stand(delta)
		return
	position = position.move_toward(goal, pace * delta)
	_walk_time += delta * walk_fps
	var step := int(_walk_time) % _sprite.hframes
	_sprite.frame = _row * _sprite.hframes + step
	if step != _last_step and step in FOOTFALLS:
		stepped.emit()
	_last_step = step
	_sprite.position.y = 0.0


## The mark over the head: above the top of their cell, and out of the way
## while they speak, since the balloon hangs in the same place.
func _show_beckon() -> void:
	_beckon.visible = beckons and not _speech.busy()
	if not _beckon.visible:
		return
	var top := _sprite.offset.y * 2.0
	var bob := roundf(sin(Time.get_ticks_msec() / 1000.0 * BECKON_SPEED) * BECKON_BOB)
	_beckon.position = Vector2(-BECKON.get_width() / 2, top - BECKON.get_height() + bob).round()
```
<!-- /código -->

## En el mapa

`main.gd` le pasa al mapa quién la lleva al abrirlo, como le pasa todo lo
demás:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building or _handing:
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_click((make_input_local(event) as InputEventMouseButton).position,
			event.button_index == MOUSE_BUTTON_RIGHT)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(), _snapshots(), _fires.keys(), _decks.keys(),
			_village.whereabouts(), _seen_map, _tracked_mission(_missions()), _beckoning())
		get_viewport().set_input_as_handled()
		return
	# A key for each thing the hands can hold: `0` for nothing, a tool's number
	# plus one for the tool, and `SEED_KEY` for the seed - whichever crop the
	# inventory is set to, so one key however many crops there are.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE,
		"slot_%d" % ToolSlot.SEED_KEY: Bag.GRAIN}
	for kind in Toolkit.KINDS:
		keys["slot_%d" % (kind + 1)] = kind
	for key: String in keys:
		if event.is_action_pressed(key):
			_hold(keys[key])
			get_viewport().set_input_as_handled()
			return
```
<!-- /código -->

<!-- código: scripts/map_screen.gd -->
**`scripts/map_screen.gd`** (cambios)

```gdscript
func open(you: Vector2i, buildings: Array, fires: Array, decks: Array, people: Dictionary,
		seen := PackedByteArray(), mission := {}, beckoning := []) -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	_chart.show_world(you, buildings, fires, decks, people, seen, mission, beckoning)
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
```
<!-- /código -->

Y `Chart` la dibuja encima de cada persona que está en la lista, a su tamaño:
la gente del mapa va a la mitad, y una admiración a la mitad sería una mota.

<!-- código: scripts/chart.gd -->
**`scripts/chart.gd`** (cambios)

```gdscript
var _people := {}
## Who of them has something to send you off on (`main.gd`'s `_beckoning`):
## the same mark over them as over their head in the world.
var _beckoning := []


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, buildings: Array, fires: Array, decks: Array,
		people: Dictionary, seen := PackedByteArray(), mission := {}, beckoning := []) -> void:
	_fog = _mist(seen, MAP.get_size()) if not seen.is_empty() else null
	_fog_detail = _mist(seen, DETAIL_MAP.get_size()) if not seen.is_empty() else null
	_you = you
	_level = OPENS
	_view = Vector2(you) + Vector2(0.5, 0.5)
	_buildings = buildings
	_mission = mission
	_fires = fires
	_decks = decks
	_people = people
	_beckoning = beckoning
	_seen = seen
	for who: int in people:
		if not _sheets.has(who):
			_sheets[who] = Folk.sheet_of(who)
	set_process(true)
	queue_redraw()


## Somebody else, small: their own sheet's front row, standing, at half size
## with no bob, so the people of the place are on the map without anyone being
## mistaken for you.
func _mark_person(at: Vector2, who: int, cell: Vector2i) -> void:
	var block := cell / FOG
	if not _seen.is_empty() and not _seen[block.y * blocks().x + block.x]:
		return
	var middle := (at + _place(cell)).round()
	if not Rect2(at, _span()).has_point(middle):
		return
	var sheet: Texture2D = _sheets[who]
	var frame := sheet.get_size() / Vector2(Villager.FRAMES, Player.HEADINGS)
	var small := (frame * PERSON).round()
	draw_rect(Rect2(middle - SOLE * 0.25, SOLE * 0.5), SHADOW)
	var box := Vector2(middle.x - small.x * 0.5, middle.y - small.y).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(sheet, Rect2(box, small),
		Rect2(Vector2(Villager.STANDING, Player.SOUTH) * frame, frame))
	if who in _beckoning:
		# At its own size: a mark shrunk with the person would be a speck.
		var mark := Villager.BECKON.get_size()
		draw_texture(Villager.BECKON, (Vector2(middle.x - mark.x * 0.5,
			maxf(box.y - mark.y - 1.0, at.y))).round())
```
<!-- /código -->

## Pruébalo

Termina tu casa: cuando Urko llega a tu puerta, ya lleva la admiración.

Con la carpintería de Urko terminada, sal a la plaza: Urko lleva la admiración
encima. Abre el mapa (`M`): también la lleva allí. Habla con él, te manda a por
tejo, y la admiración desaparece. Al día siguiente, Dako vuelve a llevarla si
aún te faltan astas; Brak, después de la primera miel, ya no.
