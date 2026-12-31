# 63. Cinco al día

En la lección 61 el pueblo empezó a comer de los almacenes, y cada aldeano
dejaba al amanecer 5 de lo suyo en su montón, de golpe, sin que nadie lo viera.
Ahora lo traen **carga a carga**, mientras trabajan, y el marcador del pueblo,
junto al reloj, lo enseña cada vez: un «+1» con el dibujo de lo que ha llegado.

- Cada uno trae **5 cargas al día** y no más. Con las cinco en el almacén, el
  resto de su jornada es suyo: se van un rato al **estanque**, dan **una vuelta
  por el pueblo** o se paran a **charlar** con otro que también haya acabado.
- Si el pueblo está **enfadado**, no salen a trabajar: pasan el día en esas
  mismas cosas, refunfuñando, y llevan encima de la cabeza una **nube de
  tormenta**, en el mismo sitio donde va la admiración de un encargo.
- Al mudarse a su casa, cada uno te **explica** lo que traerá cada día y lo que
  hará después, antes de decirte lo que el pueblo gasta.
- Y una cosa pequeña de las vallas: la primera vez que llevas una en la mano,
  el cavernícola dice que **se gira con la R** (o la rueda) **y se pone con el
  botón de acción**.

## Cinco cargas, y lo que se ve de ellas

El aldeano que trabaja delante de ti ya iba y volvía con su carga en brazos.
Lo único nuevo es que, al llegar a su puerta, avisa al pueblo: `bring`, un
`Callable` que le da `Village` como ya le daba `find_work` y `works_at`. Y
antes de salir a por otra pregunta si ha acabado (`done`); si ha acabado, le
pide al pueblo qué hacer con su tiempo (`pastime`), un plan con la misma forma
que los de su rutina:

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
var drop_at := Vector2.ZERO
## And the village's three about the day's work (`Village`): a load is home
## (`bring`, into the stores), whether their day's work is done - `Folk.GATHERS`
## loads, or none at all while the village is upset (`done`) - and what to do
## with the rest of it then (`pastime`, a plan like `Routine.at`'s).
var bring := Callable()
var done := Callable()
var pastime := Callable()


var _beckon: Sprite2D
## A PixelLab storm cloud in its place while the village is upset and they will
## not work (`Village._process`), so you see it from afar as you see a `!`.
const CROSS := preload("res://assets/ui/icon_angry.png")
var cross := false
var _cross: Sprite2D

## Who they are chatting with, on their own time (`charla`, from `pastime`),
## and how many more things they have to say before they go their way.
var _partner: Villager = null
var _chat_left := 0
const CHAT_LINES := 3
## The last one they chatted with: not straight away again (`Village._company`).
var chatted: Villager = null
## How long a chat may take, meeting included, in seconds: two who cannot reach
## each other give up.
const CHAT_FOR := 30.0
## How long they leave between one thing said and the next, at least and most.
const CHAT_PAUSE := Vector2(1.5, 3.5)
## How long a pastime lasts before they think of another, at least and most,
## in seconds: their own time is a few things, not one walk all afternoon.
const SPARE := Vector2(20.0, 40.0)
var _spare := INF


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
	_cross = Sprite2D.new()
	_cross.texture = CROSS
	_cross.centered = false
	_cross.visible = false
	add_child(_cross)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)
	if trade.get("rod", false):
		_tool = Rod.new()
		_tool.visible = false
		add_child(_tool)


func _process(delta: float) -> void:
	_show_beckon()
	_spare -= delta
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		if _speech.busy() and (listener or _speech.aside):
			_listen(delta)
			return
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
## The cloud of an upset villager hangs there too, unless a `!` has it.
func _show_beckon() -> void:
	_beckon.visible = beckons and not _speech.busy()
	_cross.visible = cross and not beckons and not _speech.busy() and visible
	var top := _sprite.offset.y * 2.0
	var bob := roundf(sin(Time.get_ticks_msec() / 1000.0 * BECKON_SPEED) * BECKON_BOB)
	if _beckon.visible:
		_beckon.position = Vector2(-BECKON.get_width() / 2, top - BECKON.get_height() + bob).round()
	if _cross.visible:
		_cross.position = Vector2(-CROSS.get_width() / 2, top - CROSS.get_height() + bob).round()


## Talking to you: standing where they are, turned to you, breathing - and
## their plans waiting until they have finished, wherever they were going.
## Chatting, it is the one they chat with they turn to.
func _listen(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	var to: Node2D = _partner if _speech.aside and is_instance_valid(_partner) else listener
	if to and to.position.distance_to(position) > 1.0:
		_face(Player.heading_of(to.position - position))
	_breath_time += delta
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)


## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. `working` is whether they have a trade to ply yet - until then a trip
## to work is a walk there and back, a round of two.
func follow(plan: Dictionary, working: bool) -> void:
	_spare = INF
	# The day's work done, or none to be done while the village is upset: the
	# working part of the day is their own.
	if plan["does"] == "trabajar" and working and not trade.is_empty() and _done():
		plan = pastime.call()
		_spare = randf_range(SPARE.x, SPARE.y)
	_partner = plan.get("with")
	_chat_left = CHAT_LINES
	if _partner:
		chatted = _partner
		_spare = CHAT_FOR
	_carry(false)
	_show_tool(false)
	_job = IDLE
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_tries = 0
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar" and not (working and not trade.is_empty()):
		_does = "ronda"
		_stops.assign([home, plan["at"]])
	match _does:
		"ronda":
			_head_to(_stops[0])
		"trabajar":
			_to_work()
		_:
			go(plan["at"], plan["reach"])
			_does = plan["does"]


## What to do next, standing where the last thing left them.
func _next() -> void:
	if _spare <= 0.0 and _does in ["pasear", "ronda"] and _done():
		_take_pastime()
		return
	match _does:
		"pasear":
			_pick()
		"ronda":
			_round()
		"trabajar":
			_work()
		"corro":
			look_at_cell(_looks_at)
		"charla":
			_chat()
		"dormir":
			_indoors(true)
		_:
			_rest = rest_max


## A trip to work, one leg at a time.
func _work() -> void:
	match _job:
		GOING:
			if not _at_work():
				_to_work()
				return
			_tries = 0
			_face(Player.heading_of(Vector2(_facing_cell - _cell)))
			_job = WORKING
			_beats = BEATS
			_show_tool(true)
			_rest = BEAT
		WORKING:
			if _beats > 0 and not _at_work():
				# Gone from under them: off to the next, as if they had not set out.
				_job = IDLE
				_rest = BEAT
				return
			if _beats > 0:
				_beats -= 1
				_blow(_beats == 0)
				_rest = BEAT
				return
			_show_tool(false)
			_carry(true)
			_job = HOMING
			_head_to(home)
		HOMING:
			_face(Player.NORTH)
			if visible and is_inside_tree():
				Handover.throw(get_parent(), Handover.ICONS[trade["carries"]], position,
					drop_at - Handover.HANDS)
			# One load, into the village's stores.
			if bring.is_valid():
				bring.call()
			_carry(false)
			_job = RESTING
			_rest = DOOR_PAUSE
		_:
			if _done():
				_take_pastime()
				return
			_to_work()


## Whether their day's work is over (`done`): it never is for one who has no
## village to ask.
func _done() -> bool:
	return done.is_valid() and pastime.is_valid() and done.call()


## Something else to do with their own time, for a while.
func _take_pastime() -> void:
	follow(pastime.call() if pastime.is_valid() else Routine.plan(home, reach), true)
	_spare = randf_range(SPARE.x, SPARE.y)


## A chat: once the two of them are both standing where they meant to meet,
## turns at saying something, never both at once, and then each their own way.
func _chat() -> void:
	_rest = 0.5
	if not is_instance_valid(_partner) or _partner._partner != self or _spare <= 0.0:
		_partner = null
		_take_pastime()
		return
	if not (settled() and _partner.settled()):
		return
	_face(Player.heading_of(_partner.position - position))
	if _speech.busy() or _partner.voice().busy():
		return
	if _chat_left <= 0:
		# Said their piece: off, and the other one finds the chat over.
		_partner = null
		_take_pastime()
		return
	_chat_left -= 1
	_speech.aside = true
	_speech.say([Village.chatter(who, cross)])
	_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)


## Says these rows of pictures over their head, one after another: to you, so
## whatever they were saying to somebody else is cut off.
func say(lines: Array) -> void:
	_speech.aside = false
	_speech.say(lines)


## Hello, the first time he comes up to them: a hand raised in the balloon and a
## little hop on the spot, which is how a conversation begins when nobody has
## words. Returns whether they waved, so the one talking to them can wait for
## it; after that, the next thing they say cuts the hand off.
func greet() -> bool:
	if met:
		return false
	met = true
	say([["¡Hola!", &"hello"]])
	var hop := create_tween()
	for i in 2:
		hop.tween_property(_sprite, "position:y", -WAVE_HOP, 0.1)
		hop.tween_property(_sprite, "position:y", 0.0, 0.1)
	return true


## Whether they are chatting with somebody, or on their way to.
func chatting() -> bool:
	return _partner != null


## Whether they are working at their trade right now, rather than strolling for
## want of anything of it near (`Village._process`).
func working() -> bool:
	return _does == "trabajar"


## Whether they are out on their own time (`pastime`), free for a chat.
func at_leisure() -> bool:
	return _partner == null and _job == IDLE and _does in ["pasear", "ronda"] and _done()
```
<!-- /código -->

Al aldeano que **no ves** no lo mueve nadie: fuera del cuadrado vivo no existe
como nodo. Pero trabaja igual. `Village._process` le apunta los segundos de
jornada que lleva trabajando, y cada `TRIP` (lo que tarda más o menos una carga
a la vista) cuenta una. Así los almacenes se llenan al mismo ritmo mires o no.
La cuenta del día, `gathered`, se vacía al amanecer y se guarda con la partida.

Los pasatiempos también son del pueblo, porque para charlar hacen falta dos:
`_pastime` elige entre una charla (si hay alguien cerca libre, `_company`, que
no sea con quien acaba de hablar), el estanque (`laguna`, de
`data/lugares.txt`, que `Routine.named` lee por su nombre) o una ronda por la
hoguera y un par de puertas. Cada pasatiempo dura un rato (`SPARE`) y luego
piensan otro, para que su tarde sea varias cosas y no un solo paseo.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
const WORK_LOOKS := 5
## How long a load takes somebody working out of sight, in seconds: about what
## a trip there, its blows and the walk home take in sight, so the stores fill
## at much the same pace whether you watch or not.
const TRIP := 55.0
## Where somebody with the day's work done goes to idle by the water: the pond's
## shore (`data/lugares.txt`), give or take a few cells.
const POND := &"laguna"
## How many cells apart two villagers stand to chat, and how far apart they may
## be to think of it.
const CHAT_APART := 2
const CHAT_FROM := 14.0
## What they say to each other, content and upset: a line each, picked at random.
const CHATTER := [
	["¿Qué tal el día?", &"hello"],
	["Lo mío ya está en el almacén.", &"store", &"full"],
	["Esta noche, al fuego.", &"fire", &"plus", &"sleep"],
	["Con casa se vive mejor.", &"house", &"full"],
	["Mañana, más.", &"sleep", &"arrow", &"energy"],
]
const GRUMBLES := [
	["Con hambre no se trabaja.", &"tired"],
	["En los almacenes no queda nada.", &"store", &"tired"],
	["¡Que traiga lo que falta!", &"store", &"arrow", &"house"],
]

## Someone brought a load home: `main.gd` puts it in the stores.
signal brought(who: int)


var upset := false
## Loads each villager has brought home today, `Folk.GATHERS` at most: emptied
## at dawn by `main.gd`, saved.
var gathered := {}
## Seconds of working day somebody out of sight has put towards the next load.
var _away := {}


func _work_spot(place: Vector2i, who: int) -> Array:
	...


## Whether somebody's work for the day is over: their loads are home, or the
## village is upset and nobody works at all.
func done(who: int) -> bool:
	return upset or gathered.get(who, 0) >= Folk.GATHERS


## A load is home: one more of today's, and into the stores.
func _bring(who: int) -> void:
	if done(who):
		return
	gathered[who] = gathered.get(who, 0) + 1
	brought.emit(who)


## Somebody out of sight works all the same, at a load every `TRIP` of their
## working day; somebody in sight brings their loads home where you see them -
## unless they found nothing of their trade near and are only strolling, when
## the loads come as if they were out of sight. And upset, everybody settled
## wears the cloud.
func _process(delta: float) -> void:
	var phase: int = clock.moment()[1] if clock else 0
	for who: int in Folk.KINDS:
		if folk.has(who):
			folk[who].cross = upset and works(who)
		if not works(who) or not Folk.KINDS[who].has("works") or done(who) \
				or Routine.at(who, phase)["does"] != "trabajar" \
				or folk.has(who) and folk[who].working():
			continue
		_away[who] = _away.get(who, 0.0) + delta
		if _away[who] >= TRIP:
			_away[who] -= TRIP
			_bring(who)


## A new day's work: nothing brought home yet.
func new_day() -> void:
	gathered = {}
	_away = {}


## What somebody does with the rest of their working day: a chat with someone
## else who is free, a while by the pond, or a round of the village - its fire
## and a couple of doorsteps.
func _pastime(who: int) -> Dictionary:
	var person: Villager = folk.get(who)
	if person and randi() % 2 == 0:
		var other := _company(who)
		if other:
			var here := Grid.world_to_cell(person.position)
			var there := Grid.world_to_cell(other.position)
			var mid := _free_near((here + there) / 2)
			var beside := _free_near(mid + Vector2i(CHAT_APART, 0))
			if beside == mid:
				beside = _free_near(mid - Vector2i(CHAT_APART, 0))
			other.follow({"at": beside, "reach": 0, "does": "charla", "stops": [beside],
				"with": person}, true)
			return {"at": mid, "reach": 0, "does": "charla", "stops": [mid], "with": other}
	if randi() % 2 == 0:
		var shore: Vector2i = Routine.named(POND)
		return Routine.plan(_free_near(shore + Vector2i(randi_range(-2, 2), randi_range(0, 2))), 2)
	var doors: Array = World.VILLAGE.values()
	doors.shuffle()
	var stops: Array[Vector2i] = [_free_near(Routine.named(&"hoguera"))]
	for plot: Vector2i in doors.slice(0, 2):
		stops.append(_free_near(plot + Folk.DOORSTEP))
	return {"at": stops[0], "reach": 0, "does": "ronda", "stops": stops}


## Somebody near, out on their own time and not already chatting, to chat with.
func _company(who: int) -> Villager:
	var person: Villager = folk[who]
	for other: int in folk:
		var them: Villager = folk[other]
		if other != who and them.at_leisure() and not them.asleep() \
				and them.chatted != person and person.chatted != them \
				and them.position.distance_to(person.position) <= CHAT_FROM * Grid.TILE_SIZE.x:
			return them
	return null


## A thing to say in a chat: their own trade's work done, or a grumble.
static func chatter(who: int, upset_now: bool) -> Array:
	if upset_now:
		return GRUMBLES.pick_random()
	var line: Array = CHATTER.pick_random()
	var trade: Dictionary = Folk.KINDS[who].get("works", {})
	if line == CHATTER[1] and trade.has("carries"):
		return [line[0], Folk.GATHERS, Handover.ICONS[trade["carries"]], &"arrow", &"store"]
	return line


## Whether anybody is saying something to him right now - out of doors or
## the host of the room he is in - which is when he stands and listens.
func speaking() -> bool:
	for person: Villager in folk.values():
		if person.voice().busy() and not person.voice().aside:
			return true
	return host != null and host.voice().busy()


## A person, standing at `at` among the entities, in front of whom he still is.
## `can_stand` is handed in rather than answered by them: whether a cell can be
## stood in depends on the planks you laid and the trees you felled.
func _spawn(who: int, at: Vector2, can_stand: Callable, walks := true) -> Villager:
	var person: Villager = VillagerScene.instantiate()
	person.who = who
	person.home = Folk.KINDS[who]["home"]
	var row: Dictionary = Folk.KINDS[who]
	if walks and row.has("works"):
		person.trade = row["works"]
		person.find_work = _work_spot.bind(who)
		person.works_at = _works_at.bind(who)
		# What they bring home goes into their building, or onto the hearth for
		# one who has none.
		person.drop_at = Grid.cell_to_world(row["site"]) + House.PLAN.get_center() \
			if row.has("site") else Grid.cell_to_world(World.HEARTH)
		person.bring = _bring.bind(who)
		person.done = done.bind(who)
		person.pastime = _pastime.bind(who)
	person.position = at
	person.can_stand = can_stand
	person.listener = player
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person
```
<!-- /código -->

<!-- código: scripts/routine.gd -->
**`scripts/routine.gd`** (cambios)

```gdscript
static func plan(cell: Vector2i, reach: int, does := "pasear") -> Dictionary:
	...


## A place of `data/lugares.txt` by name, or the origin if there is none.
static func named(word: StringName) -> Vector2i:
	if _places.is_empty():
		_places = _read_places()
	return _places.get(String(word), Vector2i.ZERO)
```
<!-- /código -->

## Hablar entre ellos sin pararte a ti

Un globo de `Speech` está pensado para hablarte a ti: se traga la tecla que
pulses para pasarlo, y mientras hay uno arriba, el cavernícola se queda quieto
escuchando (`Village.speaking`). Dos aldeanos charlando no pueden hacer eso, o
te quedarías clavado cada vez que pasas junto a una charla. Así que un globo
puede ser `aside`, dicho a otro: no oye teclas ni Esc, y nadie espera a que
acabe. Si les hablas tú, `Villager.say` lo vuelve a poner a tu nombre y corta
lo que estuvieran diciendo.

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`** (cambios)

```gdscript
var hushed_by_escape := true
## Said to somebody else - two villagers chatting: no key or click is its, and
## nobody waits for it to end (`Village.speaking`).
var aside := false


## Esc dissolves what is being said. Heard before anything else, in `_input`:
## the quit dialog is further down the tree and would hear it first otherwise.
## Only in play - a paused tree has a screen over it, and its Esc is that
## screen's.
func _input(event: InputEvent) -> void:
	if not hushed_by_escape or aside or _signs.is_empty() or _holding or get_tree().paused:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		hush()


## Any key or click while the words are being written writes them in whole;
## once they are written, and have been up `SKIP_AFTER` or were written in by a
## key, it puts the line away. Either way it is used up - except Esc (above, or
## `Thought`'s) and the key a spotlit line is about, which does its job.
## Unhandled, so a screen over the game or a button pressed hears it first.
func _unhandled_input(event: InputEvent) -> void:
	if _signs.is_empty() or _holding or aside or event.is_echo() or not event.is_pressed():
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if event.is_action("ui_cancel"):
		return
	if lets_through != &"" and event.is_action(lets_through):
		return
	if _letters < _letter_count(_signs):
		get_viewport().set_input_as_handled()
		_stop_typing()
		_skippable = true
		queue_redraw()
		return
	if not _skippable:
		return
	_skippable = false
	get_viewport().set_input_as_handled()
	_turn.emit()
```
<!-- /código -->

## La nube

La nube es de PixelLab, como la admiración: un `create_image_pixen` de 24×24,
«una nube de tormenta gris oscura, enfadada, con un rayo rojo en zigzag»,
recortada con

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_angry.png icon_angry
```

El aldeano la lleva con `cross`, que `Village._process` pone a todos los que
viven en el pueblo mientras está enfadado, y la dibuja donde la admiración, con
el mismo vaivén. Si tiene a la vez algo para ti, gana la admiración; y estando
enfadados, la admiración del oso y la del mamut ya no salen, porque hablarles
solo da la queja.

## El marcador

`VillagePanel.brought` enciende la cuenta de lo que ha llegado y saca un «+1»
con su dibujo que sube hasta el pie del panel y se desvanece. Es un nodo con
`top_level`, para que el `PanelContainer` no lo meta en su caja:

<!-- código: scripts/village_panel.gd -->
**`scripts/village_panel.gd`** (cambios)

```gdscript
const ICON := Vector2(14, 12)
## A load brought home (`brought`): its count lights up this colour, and a
## "+1" with its picture rises up to the panel's foot and fades, `RISE`
## pixels over `RISING` seconds.
const LIT := Color(1.00, 0.86, 0.40)
const RISE := 14.0
const RISING := 1.2


func show_village(upkeep: Dictionary, stores: Dictionary, upset: bool) -> void:
	...


## A villager brought a load of `keeps` home: the panel says so, for each one.
## Called after the stores have been shown with it in.
func brought(keeps: StringName) -> void:
	if not visible:
		return
	for box: Container in [_needs, _stores]:
		for row: Node in box.get_children():
			if row.get_meta(&"keeps", &"") == keeps:
				row.modulate = LIT
				create_tween().tween_property(row, "modulate", Color.WHITE, RISING)
	var plus := _count(keeps, "+1", LIT)
	plus.top_level = true
	add_child(plus)
	plus.reset_size()
	plus.global_position = global_position + Vector2((size.x - plus.size.x) / 2.0, size.y + RISE)
	var tween := create_tween().set_parallel()
	tween.tween_property(plus, "global_position:y", plus.global_position.y - RISE, RISING)
	tween.tween_property(plus, "modulate:a", 0.0, RISING).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(plus.queue_free)


## A store's picture and a number after it.
func _count(keeps: StringName, text: String, tone: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_meta(&"keeps", keeps)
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
```
<!-- /código -->

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
func show_village(upkeep: Dictionary, stores: Dictionary, upset: bool) -> void:
	...


## A villager brought a load of `keeps` home: see `VillagePanel.brought`.
func village_brought(keeps: StringName) -> void:
	_upkeep.brought(keeps)
```
<!-- /código -->

## En `main.gd`

`_on_brought` es quien guarda la carga: `main.gd` sigue siendo el único que
toca lo que tienes. El amanecer ya no deja nada en los montones; solo cobra.
Y `send`, que manda a cada uno a lo suyo al cambiar el momento del día, se
conecta **diferido**: al amanecer el reloj avisa del momento antes que del día,
y sin esperar saldrían a trabajar con la cuenta de ayer, ya llena, y con el
humor de ayer.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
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
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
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
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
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
				or not _upset and (who == Folk.HUNTER and _bear_due() \
					or who == Folk.MASON and _statue_due()) \
				or _errand_waits(who):
			out.append(who)
	return out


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
	# What they will bring the village's stores every day, and what they do
	# once it is in...
	var trade: Dictionary = Folk.KINDS[who].get("works", {})
	if trade.has("carries") and is_instance_valid(person):
		person.say([[("Cada día traeré %d de %s al almacén, y lo verás llegar junto al reloj. "
			+ "Hecho eso, el resto del día es mío: me verás en el estanque, paseando "
			+ "o de charla.") % [Folk.GATHERS, Bag.NAMES[trade["carries"]]],
			Folk.GATHERS, Handover.ICONS[trade["carries"]], &"arrow", &"store"]])
		await person.finished_speaking
	# ...and what the village needs of you for it.
	var upkeep: Dictionary = Folk.KINDS[who].get("upkeep", {})
	if not upkeep.is_empty() and is_instance_valid(person):
		var takes: Variant = Dish.CROP_ICONS[0] if upkeep["takes"] == Bag.HARVEST \
			else Handover.ICONS[upkeep["takes"]]
		person.say([[upkeep["says"], &"store", takes, &"arrow",
			&"house" if upkeep["per"] == Folk.PER_HOUSE else &"hello"]])
		await person.finished_speaking
	if is_instance_valid(person):
		_village.send_home(who)


## The work in your hands, see-through, where it would go: green where it can,
## red where it cannot, a fence turned the way it would stand.
func _show_ghost() -> void:
	if _indoors or _bag.held != Bag.WORK or not _bag.works.has(_bag.placing):
		if _ghost:
			_ghost.visible = false
		return
	if not _ghost or _ghost.kind != _bag.placing:
		if _ghost:
			_ghost.queue_free()
		_ghost = Work.new()
		_ghost.kind = _bag.placing
		_ghost.ghost = true
		_entities.add_child(_ghost)
		_stand_in_front()
	# A fence in hand for the first time: how it turns and how it goes down.
	if _bag.placing == Work.FENCE and not (_building or _handing):
		_thought.think(&"valla")
	var cell := _aim_cell()
	_ghost.visible = true
	_ghost.across = _fence_side % 2 == 0
	_ghost.flip = _fence_side >= 2
	_ghost.position = Grid.cell_to_world(cell) + _ghost.stands()
	_ghost.modulate = GHOST_OK if _can_set(cell) else GHOST_NO


## A new day only turns the counter: energy comes back from sleeping, and where
## you sleep decides how much, because time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)
	# Every dawn not yet paid - one, unless a load skipped some.
	while _fed_day < day:
		_fed_day += 1
		_feed_village()
		_village.new_day()


## A dawn in the village: the day's upkeep comes out of the stores, never your
## bag - what the villagers brought home yesterday is already in them
## (`_on_brought`). Anything short and the village is upset until a dawn is
## paid in full.
func _feed_village() -> void:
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


## A villager brought a load home, in sight or out of it: onto their store's
## heap, and the village's panel says so.
func _on_brought(who: int) -> void:
	var keeps: StringName = Folk.KINDS[who]["works"]["carries"]
	_bag.store(keeps, 1)
	_hud.show_village(_upkeep(), _in_stores(), _upset)
	_hud.village_brought(keeps)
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
		"gathered": _village.gathered,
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
	_village.gathered = data.get("gathered", {})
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

`Folk` solo cambia en lo que cuenta de sí mismo:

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
## What they bring home goes into the stores a load at a time, `GATHERS`
## loads a day (`Village.gathered`), out of sight as well as in it; after that
## the working part of the day is their own (`Village._pastime`); hungry, they
## bring fewer and slower (`Village.LOADS`, `SLOW`): a village going about its
## life, and what keeps it fed. They say so when they thank you (`main.gd`'s
## `_housed`).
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


## How many loads of their trade a settled villager brings home a day.
const GATHERS := 5
```
<!-- /código -->

## La valla se explica

Girar una valla era cosa de la lección 56, pero nadie te lo decía. Ahora hay un
pensamiento más, `valla`, que se dice la primera vez que una valla en la mano
enseña dónde iría. Nombra la tecla con `{rotate}`, y como la R no tiene botón en
pantalla, `KeyPad.keyed` la busca en el mapa de entradas del proyecto:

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

<!-- código: scripts/key_pad.gd -->
**`scripts/key_pad.gd`** (cambios)

```gdscript
## A line with its keys written in: `{gather}` becomes "(E)", `{map}` "(M)",
## read off `PADS` so a line that tells you which key to press can never name a
## different one from the button that presses it; any other action's
## `{name}`, off the input map.
static func keyed(text: String) -> String:
	for group: StringName in PADS:
		for key: Dictionary in PADS[group]:
			text = text.replace("{%s}" % key["action"], "(%s)" % key["key"])
	# A key with no button, like the fence's turn: its first key in the input map.
	for action: StringName in InputMap.get_actions():
		var tag := "{%s}" % action
		if not text.contains(tag):
			continue
		var events := InputMap.action_get_events(action)
		if not events.is_empty() and events[0] is InputEventKey:
			var key: InputEventKey = events[0]
			var code := key.physical_keycode if key.physical_keycode else key.keycode
			text = text.replace(tag, "(%s)" % OS.get_keycode_string(code))
	return text
```
<!-- /código -->

## Pruébalo

Con Urko y Tarsa en sus casas, quédate en el pueblo una mañana: los verás ir y
volver, y con cada carga el marcador enseña «+1» con un tronco o una piedra.
Tras la quinta se van al estanque, dan una vuelta o se paran a charlar; pasa
junto a una charla y sigue andando, que no te para. Vacía un almacén para que
falte algo al amanecer: salen sin herramientas, con la nube encima, y se quejan
entre ellos. Y coge una valla del inventario para oír lo de la R.
