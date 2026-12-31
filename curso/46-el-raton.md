# 46. El ratón

Hasta ahora el ratón solo servía en los menús. En esta lección también se juega
con él: **el clic izquierdo lleva al cavernícola allí**, rodeando árboles,
agua y casas, y **junto a algo que la tecla de acción trabajaría, el puntero
cambia** al dibujo de esa acción (un saludo si es una persona, el hacha si es un
árbol y la llevas en la mano, el puño si no). **El clic derecho** la hace: es el
botón de acción del ratón.

La regla que lo mantiene simple: el ratón no decide nada nuevo. Lo que hace un
clic sobre algo es **exactamente lo que haría la tecla de acción** si estuvieras
mirando hacia allí: la misma `_intent`, preguntada con él girado un momento.

## El camino: `Route`

Andar hasta un punto no puede ser una línea recta: hay un río, árboles, la
casa. `Route.find` es una búsqueda en anchura por celdas, en ocho direcciones
(una diagonal por un prado abierto, no una escalera), que nunca corta una
esquina: entre dos árboles en diagonal no cabe su cuerpo. Se queda dentro de
`REACH` celdas de donde está, como todo lo que recorre celdas en este juego; un
clic al otro lado del río lleva a la orilla más cercana, no a un bucle por el
mundo entero.

Luego `Route.points` quita los puntos que sobran: desde cada punto salta al más
lejano que se ve en línea recta (`_clear` prueba la línea cada `PROBE` píxeles y
a media anchura de él a cada lado). El último punto es donde hiciste clic, si
se puede llegar a esa celda.

<!-- código: scripts/route.gd -->
**`scripts/route.gd`**

```gdscript
class_name Route
extends RefCounted

## The way to where a click points: cells first, then the few straight lines he
## walks along them.
##
## Eight-way steps, so the way across an open meadow is a diagonal and not a
## staircase, but never across a corner: his body is wider than a point, and a
## diagonal between two trees is a gap he would stick in. The search stays inside
## `REACH` cells of where he stands - the square the `Streamer` keeps props for,
## near enough - so it is bounded like everything else that iterates cells: a click
## on the far side of the river finds the nearest bank, not a loop over the world.

const REACH := 24
## How far apart the points on a straight line are tested, in pixels, and how far
## either side of it: half his width, so a line that grazes a trunk is not straight.
const PROBE := 8.0
const WIDTH := 6.0


## The cells from `from` to `to`, without `from`; if `to` cannot be reached,
## to whichever reachable cell is nearest it. Empty when he is already there.
static func find(from: Vector2i, to: Vector2i, can_stand: Callable) -> Array[Vector2i]:
	var box := Rect2i(from - Vector2i.ONE * REACH, Vector2i.ONE * (REACH * 2 + 1))
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	var best := from
	var nearest := _apart(from, to)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if at == to:
			best = at
			break
		var apart := _apart(at, to)
		if apart < nearest:
			nearest = apart
			best = at
		for step: Vector2i in World.RING:
			var next: Vector2i = at + step
			if came.has(next) or not box.has_point(next) or not can_stand.call(next):
				continue
			if step.x != 0 and step.y != 0 and not (can_stand.call(at + Vector2i(step.x, 0))
					and can_stand.call(at + Vector2i(0, step.y))):
				continue
			came[next] = at
			queue.append(next)
	var found: Array[Vector2i] = []
	while best != from:
		found.push_front(best)
		best = came[best]
	return found


## The points to walk through: the cells' centres, with every one dropped that a
## straight line from the point before can skip, and `end` instead of the last
## centre when he could reach the cell it is in.
static func points(from: Vector2, cells: Array[Vector2i], end: Vector2,
		can_stand: Callable) -> Array[Vector2]:
	var way: Array[Vector2] = []
	for cell in cells:
		way.append(Grid.cell_to_world(cell))
	if not cells.is_empty() and Grid.world_to_cell(end) == cells[-1]:
		way[-1] = end
	var pulled: Array[Vector2] = []
	var at := from
	var i := 0
	while i < way.size():
		var far := i
		while far + 1 < way.size() and _clear(at, way[far + 1], can_stand):
			far += 1
		pulled.append(way[far])
		at = way[far]
		i = far + 1
	return pulled


static func _clear(a: Vector2, b: Vector2, can_stand: Callable) -> bool:
	var side := (b - a).orthogonal().normalized() * WIDTH
	var steps := ceili(a.distance_to(b) / PROBE)
	for n in steps + 1:
		var point := a.lerp(b, float(n) / maxf(steps, 1))
		for edge: Vector2 in [point + side, point - side]:
			if not can_stand.call(Grid.world_to_cell(edge)):
				return false
	return true


static func _apart(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
```
<!-- /código -->

## Andar por su cuenta, pero andando él

El jugador ya sabía andar solo: `walk_to`, el paseo alrededor de una casa
mientras la construyes. Pero ese paseo atraviesa lo que haya, porque es el
juego quien lo lleva. Un clic es **su** paseo: `follow` le da los puntos y
`_physics_process` los anda como si fueran las teclas, con `move_and_slide`,
chocando con lo que haya. Una tecla lo corta, y si empuja `STUCK` segundos sin
avanzar (un vecino en medio) lo deja.

`turned` y `turn_back` guardan y devuelven hacia dónde mira: para preguntar qué
haría la tecla hacia el puntero hay que girarlo un instante sin que se vea.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
var _hurry := 1.0
## Where a click sent him: points to walk through, the next first. Unlike `_goal`
## this is his own walk, so he walks it as he walks with the keys - into trees,
## round villagers - and a key, or getting stuck, ends it.
var _route: Array[Vector2] = []
## How close to a point of the route counts as there, and how long he may push
## without getting anywhere before he gives up on it: a villager standing in
## the way would otherwise have him treading on the spot for good.
const ARRIVE := 3.0
const STUCK := 0.4
var _stuck := 0.0


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()
	if still:
		input = Vector2.ZERO
		_route.clear()
	if input != Vector2.ZERO:
		_route.clear()

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	var routed := _goal == NOWHERE and _steer(pace * delta)
	if routed:
		input = (_route[0] - position).normalized()
	if _goal != NOWHERE:
		pace *= _hurry
		# Straight there, through whatever is in the way: the way round a house
		# is clear by the time there is a house, and a walk the game takes for
		# you must not be able to get stuck on a tree.
		var way := _goal - position
		if way.length() <= pace * delta:
			position = _goal
			_goal = NOWHERE
			input = Vector2.ZERO
			got_there = true
		else:
			input = way.normalized()
			position += input * pace * delta
	else:
		var was := position
		velocity = input * pace
		move_and_slide()
		if routed:
			_stuck = _stuck + delta if position.distance_to(was) < pace * delta * 0.25 else 0.0
			if _stuck > STUCK:
				_route.clear()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite, and the screen is scaled by any
		# fraction, so nothing downstream would round it back.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		_walk.frame = _walk_row() * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step
	# Last, so that whoever was waiting can start an action straight away without
	# this frame's walking drawing over it.
	if got_there:
		arrived.emit()


## Walks him to a point in the world on his own, `hurry` times his usual pace -
## the cycle speeds up with it, so his feet still land; `arrived` says when he is
## there.
func walk_to(point: Vector2, hurry := 1.0) -> void:
	_goal = point
	_hurry = hurry
	_route.clear()


## Sends him along `route`, a click's way somewhere: through each point in
## turn, walking as the keys walk him.
func follow(route: Array[Vector2]) -> void:
	_route = route
	_stuck = 0.0


## Stops a click's walk where he is.
func halt() -> void:
	_route.clear()


## Drops the points of the route he has reached; whether any are left to go to.
func _steer(step: float) -> bool:
	while not _route.is_empty() and position.distance_to(_route[0]) <= maxf(ARRIVE, step):
		_route.remove_at(0)
	return not _route.is_empty()


## Whether an action is playing: a click does nothing until it is over, as the
## key does nothing.
func acting() -> bool:
	return _action != NONE


## Which way he faces, as `face` leaves it, to put back with `turn_back`: asking
## what the key would do towards the pointer means turning him there for a
## moment without him being seen to turn.
func turned() -> Array:
	return [_heading, _want, _facing_left]


func turn_back(was: Array) -> void:
	_heading = was[0]
	_want = was[1]
	_facing_left = was[2]
```
<!-- /código -->

## El puntero que cambia

`Cursor.point` pone un pictograma de `Bubble.GLYPHS` en vez de la punta de
flecha, o la punta otra vez con `&""`. Se puede llamar en cada fotograma: solo
un cambio llega al sistema, y cada dibujo ampliado se guarda (`_made`). El punto
que hace clic de un pictograma es su centro: representa lo que tiene debajo.
Al lado, abajo a la derecha, lleva un ratoncito con el botón derecho en ocre
(`MOUSE`, dibujado fila a fila como la fuente, `_with_mouse`): el pictograma
dice qué se haría y el ratoncito, con qué botón.

<!-- código: scripts/cursor.gd -->
**`scripts/cursor.gd`**

```gdscript
class_name Cursor
extends RefCounted

## The mouse pointer: a knapped flint arrowhead on a stub of shaft, pointing up
## and to the left like any pointer, its tip the hot spot. PixelLab's art
## rather than the system's arrow, which is the one thing on screen that would
## otherwise not belong to the game.
##
## A custom cursor is drawn in the screen's pixels, not the game's: the viewport
## is scaled up to the window but the cursor is not. So it is blown up here by
## half the same factor, and again whenever the window changes size. Half,
## because at the game's own scale it would be a twentieth of the screen high,
## far bigger than any pointer; a whole factor still, so its pixels stay square.

const PICTURE := "res://assets/ui/cursor.png"
## The window height the game is drawn for, as in project.godot.
const HEIGHT := 540.0
## The most a cursor image may measure, Godot's limit.
const LARGEST := 256
## A mouse with its right button lit, at the pictogram's bottom right:
## the pictogram says what would be done, and this which button does it. Drawn
## here a row a pixel, like the font, in the rope's ochre and the balloons'
## bone and charcoal.
const MOUSE := [
	".ooooo.",
	"owwoRRo",
	"owwoRRo",
	"ooooooo",
	"owwwwwo",
	"owwwwwo",
	"owwwwwo",
	".owwwo.",
	"..ooo..",
]
const MOUSE_INK := {"o": Color(0.12, 0.1, 0.09), "w": Color(0.93, 0.89, 0.8),
	"R": Color(0.85, 0.53, 0.25)}

## What it is now: the arrowhead (`&""`), or a pictogram of `Bubble.GLYPHS` -
## what a right click would do to whatever it is over, worn instead of the
## arrowhead, with a mouse beside it to say so.
static var _sign := &""
## Each picture as it was last blown up, with its hot spot, so pointing at a tree
## a frame at a time is not an image resized a frame at a time.
static var _made := {}


## Puts it on, for good: a cursor outlives the scene that set it.
static func wear(tree: SceneTree) -> void:
	_fit()
	if not tree.root.size_changed.is_connected(_fit):
		tree.root.size_changed.connect(_fit)


## Points with `sign` (`&""` for the arrowhead). Cheap to call every frame: only
## a change reaches the display server.
static func point(sign: StringName) -> void:
	if sign == _sign:
		return
	_sign = sign
	_fit(false)


static func _fit(resized := true) -> void:
	if resized:
		_made.clear()
	if not _made.has(_sign):
		_made[_sign] = _blown_up(_sign)
	var made: Array = _made[_sign]
	Input.set_custom_mouse_cursor(made[0], Input.CURSOR_ARROW, made[1])


## A picture at the window's scale, and its hot spot: the flint's tip, or a
## pictogram's middle, since it stands for what it is held over.
static func _blown_up(sign: StringName) -> Array:
	var head: Image
	if sign == &"":
		head = (load(PICTURE) as Texture2D).get_image()
	else:
		head = Bubble.SIGNS.get_image().get_region(Rect2i(
			Vector2i(Bubble.GLYPHS.find(sign) * int(Bubble.GLYPH.x), 0), Vector2i(Bubble.GLYPH)))
	head = head.get_region(head.get_used_rect())
	var tip := _tip(head) if sign == &"" else head.get_size() / 2
	if sign != &"":
		head = _with_mouse(head)
	var scale := maxi(1, floori(DisplayServer.window_get_size().y / HEIGHT / 2.0))
	scale = mini(scale, LARGEST / maxi(head.get_width(), head.get_height()))
	head.resize(head.get_width() * scale, head.get_height() * scale,
		Image.INTERPOLATE_NEAREST)
	return [head, tip * scale]


## A pictogram with `MOUSE` at its bottom right, just clear of it, the canvas
## grown to hold it.
static func _with_mouse(picture: Image) -> Image:
	var mouse := Vector2i(MOUSE[0].length(), MOUSE.size())
	var at := Vector2i(picture.get_width() + 1, picture.get_height() - mouse.y)
	var out := Image.create(maxi(picture.get_width(), at.x + mouse.x),
		maxi(picture.get_height(), at.y + mouse.y), false, Image.FORMAT_RGBA8)
	picture.convert(Image.FORMAT_RGBA8)
	out.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i.ZERO)
	for y in mouse.y:
		for x in mouse.x:
			var ink: String = MOUSE[y][x]
			if MOUSE_INK.has(ink):
				out.set_pixel(at.x + x, at.y + y, MOUSE_INK[ink])
	return out


## The opaque pixel nearest the top-left corner: where the flint ends.
static func _tip(picture: Image) -> Vector2i:
	for reach in picture.get_width() + picture.get_height():
		for x in reach + 1:
			var y := reach - x
			if x < picture.get_width() and y < picture.get_height() \
					and picture.get_pixel(x, y).a > 0.5:
				return Vector2i(x, y)
	return Vector2i.ZERO
```
<!-- /código -->

## Clic: actuar o andar

En `main.gd`, `_intent_at` es la pregunta de la tecla hecha hacia un punto:
solo si está a menos de `CLICK_REACH` de él (la tecla solo llega a su lado) y
si está libre (`_free`: ni construyendo, ni a mitad de un golpe, ni mirando
algo que le enseña el juego). `_pointer` elige el dibujo por lo que haría
(`POINTERS`, y para un golpe, la herramienta que ayuda o el puño), y `_process`
se lo pone al puntero en cada fotograma.

`_click` sabe qué botón fue. El derecho hace la acción de debajo del puntero,
girándolo antes hacia allí, y si no hay ninguna, lo mismo que la tecla
(`_on_gather_requested`). El izquierdo solo anda, aunque pinches sobre un árbol
a su lado: con un solo botón para las dos cosas, ir hacia algo acababa a veces
en un hachazo que no querías. Anda por `_way_to`: dentro de una habitación, recto (es un solo suelo, y
a `World` no se le pregunta nada dentro); fuera, por `Route`, y si el clic cae
en un edificio terminado, hasta dentro por su puerta. El clic llega por
`_unhandled_input`, así que uno sobre un botón del HUD es del botón; y su
posición se lee del propio evento (`make_input_local`), no de dónde esté el
ratón ahora.

<!-- código: scripts/main.gd -->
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
			_village.whereabouts(), _seen_map, _tracked_mission(_missions()))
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


## How far from him, in pixels from his middle, the pointer can be and a click
## still act rather than walk: beside him, as the key only reaches beside him.
const CLICK_REACH := 60.0
const MIDDLE := Vector2(0, -20)


## Whether he is his own to move: not walked by the game, not mid-blow, not
## being shown something.
func _free() -> bool:
	return not (_crossing or _building or _handing or _resting or _player.still
		or _player.walking_to() or _player.acting())


## What the action key would do if he were facing `point`, which must be beside
## him: `_intent`'s answer, asked with him turned there for the asking and turned
## straight back. The same question as the key's, so a click can do nothing the
## key could not.
func _intent_at(point: Vector2) -> Array:
	if not _free() or point.distance_to(_player.position + MIDDLE) > CLICK_REACH:
		return []
	var was := _player.turned()
	_player.face(point - _player.position)
	var intent := _intent()
	_player.turn_back(was)
	return intent


## The pictogram the pointer wears over what a click there would act on: whose
## voice, or what in his hands, or his fist; `&""` for the arrowhead.
const POINTERS := {&"_talk": &"hello", &"_sleep": &"sleep", &"_relight": &"fire",
	&"_light_fire": &"fire", &"_light_hearth": &"fire", &"_cast": &"rod", &"_till": &"hoe",
	&"_hunt": &"spear", &"_build": &"house", &"_store": &"store"}


func _pointer() -> StringName:
	var intent := _intent_at(get_global_mouse_position())
	if intent.is_empty():
		return &""
	var does: Callable = intent[1]
	if POINTERS.has(does.get_method()):
		return POINTERS[does.get_method()]
	if does.get_method() == &"_work":
		var prop: Harvestable = _streamer.props.get(does.get_bound_arguments()[0])
		var tool := _bag.helping(prop.kind) if prop else Toolkit.NONE
		if tool != Toolkit.NONE:
			return Toolkit.KINDS[tool]["sign"]
	return &"fist"


## A click. The left button only ever walks him there. The right one is the
## action key: on something beside him the key would act on, under the pointer,
## it acts on that, him turned to it first; anywhere else it does what the key
## would. Two buttons, because one that sometimes walked and sometimes swung
## had you chopping a tree you only meant to walk past.
func _click(point: Vector2, acts: bool) -> void:
	if not _free():
		return
	if acts:
		var intent := _intent_at(point)
		if intent.is_empty():
			_on_gather_requested()
			return
		_player.halt()
		_player.face(point - _player.position)
		intent[1].call()
		return
	_player.follow(_way_to(point))


## The points he walks through to get to `point`: round what is in the way
## (`Route`), as near as he can get if he cannot get there, and in through the
## door of a finished building clicked on. Indoors straight there - a room is
## one open floor - and never asking `World`, which does not know rooms.
func _way_to(point: Vector2) -> Array[Vector2]:
	var straight: Array[Vector2] = [point]
	if _indoors:
		return straight
	var to := Grid.world_to_cell(point)
	if to == _player_cell():
		return straight
	var stand := func(cell: Vector2i) -> bool:
		return _walkable(cell) and not _blocked(cell)
	var way := Route.points(_player.position, Route.find(_player_cell(), to, stand),
		point, stand)
	for building: House in _all:
		if building.finished() and building.blocks(to):
			way.append(building.position + building.row()["door"].get_center())
	return way
```
<!-- /código -->

Haz clic lejos: va, rodeando los árboles. Acércate a un árbol y pasa el ratón
por encima: el puntero es un puño (o el hacha, si la llevas). Clic derecho, y
golpea.

## Con el juego en pausa, la punta de lanza

El puntero lo cambia `main.gd` en cada fotograma, pero sólo mientras el juego
corre. Si abres el menú de Esc, el inventario, el banco o el mapa, el árbol
se pausa y el puntero se queda con el último dibujo, el puño o el hacha, encima
de una pantalla en la que no hay nada que golpear. Así que cada una de esas
cuatro pantallas, al abrirse, se lo devuelve a la punta de lanza. Al cerrarlas,
`main.gd` vuelve a decidir:

<!-- código: scripts/quit_dialog.gd -->
**`scripts/quit_dialog.gd`** (cambios)

```gdscript
func open() -> void:
	# Remember what had the keyboard. Without this, cancelling out of the dialog
	# on a menu leaves the focus on a button nobody can see any more, and the
	# arrows stop working.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_said.visible = false
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	# Focus "No" so a reflexive Enter cannot quit the game by accident.
	_no.grab_focus()
```
<!-- /código -->

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
func open() -> void:
	# Always on the bag, whichever page it was closed on: the inventory is
	# opened to look at what you have.
	_turn_to(0)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	_close.grab_focus()
```
<!-- /código -->

<!-- código: scripts/bench.gd -->
**`scripts/bench.gd`** (cambios)

```gdscript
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
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	for kind: int in _rows:
		if not _rows[kind][2].disabled:
			_rows[kind][2].grab_focus()
			return
	_close.grab_focus()
```
<!-- /código -->

<!-- código: scripts/map_screen.gd -->
**`scripts/map_screen.gd`** (cambios)

```gdscript
func open(you: Vector2i, buildings: Array, fires: Array, decks: Array, people: Dictionary,
		seen := PackedByteArray(), mission := {}) -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	_chart.show_world(you, buildings, fires, decks, people, seen, mission)
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
```
<!-- /código -->

## En las instrucciones

Y una línea más en la pantalla de instrucciones del menú, para quien busque cómo
se juega con el ratón:

<!-- código: scripts/instructions.gd -->
**`scripts/instructions.gd`** (cambios)

```gdscript
## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["Clic izquierdo", "Ir hasta allí"],
	["Clic derecho", "Actuar, como la E, sobre lo que tengas al lado"],
	["E", "Actuar: lo que diga el botón de acción, abajo a la derecha"],
	["0 - 7", "Coger de la barra: manos vacías, una herramienta o el grano"],
	["M", "Mirar el mapa del mundo y dónde estás"],
	["I", "Abrir el inventario: personaje, mochila y semillas"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
]
```
<!-- /código -->
