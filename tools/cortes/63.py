# 63 - Cinco al día: cada aldeano trae lo suyo al almacén carga a carga, cinco
# al día, y el marcador del pueblo lo enseña ("+1"); hecho eso, el resto del día
# es suyo: el estanque, una vuelta por el pueblo o una charla con otro. Enfadados
# no salen a trabajar y llevan una nube encima. Al mudarse lo explican. Y la
# primera valla en la mano dice que se gira con la R y se pone con la acción.

CUTS = {
    "scripts/speech.gd": [
        cut('''var hushed_by_escape := true
## Said to somebody else - two villagers chatting: no key or click is its, and
## nobody waits for it to end (`Village.speaking`).
var aside := false
var _holding := false
''',
            '''var hushed_by_escape := true
var _holding := false
'''),
        cut('''	if not hushed_by_escape or aside or _signs.is_empty() or _holding or get_tree().paused:''',
            '''	if not hushed_by_escape or _signs.is_empty() or _holding or get_tree().paused:'''),
        cut('''	if _signs.is_empty() or _holding or aside or event.is_echo() or not event.is_pressed():''',
            '''	if _signs.is_empty() or _holding or event.is_echo() or not event.is_pressed():'''),
    ],
    "scripts/key_pad.gd": [
        cut('''## different one from the button that presses it; any other action's
## `{name}`, off the input map.''',
            '''## different one from the button that presses it.'''),
        cut('''			text = text.replace("{%s}" % key["action"], "(%s)" % key["key"])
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
''',
            '''			text = text.replace("{%s}" % key["action"], "(%s)" % key["key"])
	return text
'''),
    ],
    "scripts/thought.gd": [
        lines('''	&"valla": {"says":''', '''"draws": [&"wood", &"arrow", &"plot"], "key": &"gather", "word": "Poner valla"},'''),
    ],
    "scripts/routine.gd": [
        drop("func named"),
    ],
    "scripts/folk.gd": [
        cut('''## What they bring home goes into the stores a load at a time, `GATHERS`
## loads a day (`Village.gathered`), out of sight as well as in it; after that
## the working part of the day is their own (`Village._pastime`); hungry, they
## bring fewer and slower (`Village.LOADS`, `SLOW`): a village going about its
## life, and what keeps it fed. They say so when they thank you (`main.gd`'s
## `_housed`).''',
            '''## What they bring home goes on their building's heap (`GATHERS` a day, at
## dawn, while the village is content): a village going about its life, and
## what keeps it fed.'''),
        cut('''## How many loads of their trade a settled villager brings home a day.''',
            '''## How much of their trade a settled villager puts on their heap a day.'''),
    ],
    "scripts/village_panel.gd": [
        cut('''const ICON := Vector2(14, 12)
## A load brought home (`brought`): its count lights up this colour, and a
## "+1" with its picture rises up to the panel's foot and fades, `RISE`
## pixels over `RISING` seconds.
const LIT := Color(1.00, 0.86, 0.40)
const RISE := 14.0
const RISING := 1.2
''',
            '''const ICON := Vector2(14, 12)
'''),
        drop("func brought"),
        lines('''	row.set_meta(&"keeps", keeps)'''),
    ],
    "scripts/hud.gd": [
        drop("func village_brought"),
    ],
    "scripts/villager.gd": [
        drop("func working", "func at_leisure", "func chatting", "func _done",
            "func _take_pastime", "func _chat"),
        cut('''var drop_at := Vector2.ZERO
## And the village's three about the day's work (`Village`): a load is home
## (`bring`, into the stores), whether their day's work is done - `Folk.GATHERS`
## loads, or none at all while the village is upset (`done`) - and what to do
## with the rest of it then (`pastime`, a plan like `Routine.at`'s).
var bring := Callable()
var done := Callable()
var pastime := Callable()
''',
            '''var drop_at := Vector2.ZERO
'''),
        cut('''var _beckon: Sprite2D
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
''',
            '''var _beckon: Sprite2D
'''),
        cut('''	add_child(_beckon)
	_cross = Sprite2D.new()
	_cross.texture = CROSS
	_cross.centered = false
	_cross.visible = false
	add_child(_cross)
''',
            '''	add_child(_beckon)
'''),
        cut('''	_show_beckon()
	_spare -= delta
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		if _speech.busy() and (listener or _speech.aside):''',
            '''	_show_beckon()
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		if listener and _speech.busy():'''),
        cut('''## while they speak, since the balloon hangs in the same place.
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
''',
            '''## while they speak, since the balloon hangs in the same place.
func _show_beckon() -> void:
	_beckon.visible = beckons and not _speech.busy()
	if not _beckon.visible:
		return
	var top := _sprite.offset.y * 2.0
	var bob := roundf(sin(Time.get_ticks_msec() / 1000.0 * BECKON_SPEED) * BECKON_BOB)
	_beckon.position = Vector2(-BECKON.get_width() / 2, top - BECKON.get_height() + bob).round()
'''),
        cut('''## their plans waiting until they have finished, wherever they were going.
## Chatting, it is the one they chat with they turn to.
func _listen(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	var to: Node2D = _partner if _speech.aside and is_instance_valid(_partner) else listener
	if to and to.position.distance_to(position) > 1.0:
		_face(Player.heading_of(to.position - position))''',
            '''## their plans waiting until they have finished, wherever they were going.
func _listen(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	if listener.position.distance_to(position) > 1.0:
		_face(Player.heading_of(listener.position - position))'''),
        cut('''func follow(plan: Dictionary, working: bool) -> void:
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
	_carry(false)''',
            '''func follow(plan: Dictionary, working: bool) -> void:
	_carry(false)'''),
        cut('''func _next() -> void:
	if _spare <= 0.0 and _does in ["pasear", "ronda"] and _done():
		_take_pastime()
		return
	match _does:''',
            '''func _next() -> void:
	match _does:'''),
        cut('''			look_at_cell(_looks_at)
		"charla":
			_chat()
''',
            '''			look_at_cell(_looks_at)
'''),
        cut('''					drop_at - Handover.HANDS)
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
			_to_work()''',
            '''					drop_at - Handover.HANDS)
			_carry(false)
			_job = RESTING
			_rest = DOOR_PAUSE
		_:
			_to_work()'''),
        cut('''## Says these rows of pictures over their head, one after another: to you, so
## whatever they were saying to somebody else is cut off.
func say(lines: Array) -> void:
	_speech.aside = false
	_speech.say(lines)''',
            '''## Says these rows of pictures over their head, one after another.
func say(lines: Array) -> void:
	_speech.say(lines)'''),
        cut('''	met = true
	say([["¡Hola!", &"hello"]])''',
            '''	met = true
	_speech.say([["¡Hola!", &"hello"]])'''),
    ],
    "scripts/village.gd": [
        drop("const TRIP", "const POND", "const CHAT_APART", "const CHAT_FROM",
            "const CHATTER", "const GRUMBLES", "signal brought", "var gathered", "var _away",
            "func done", "func _bring", "func _process", "func new_day", "func _pastime",
            "func _company", "func chatter"),
        cut('''			if row.has("site") else Grid.cell_to_world(World.HEARTH)
		person.bring = _bring.bind(who)
		person.done = done.bind(who)
		person.pastime = _pastime.bind(who)
''',
            '''			if row.has("site") else Grid.cell_to_world(World.HEARTH)
'''),
        cut('''		if person.voice().busy() and not person.voice().aside:''',
            '''		if person.voice().busy():'''),
    ],
    "scripts/main.gd": [
        drop("func _on_brought"),
        cut('''	# Deferred, so that at dawn the day turns over first (`_on_day_changed`:
	# the village eaten, nothing brought home yet) and they set off knowing it.
	_clock.phase_changed.connect(_village.send, CONNECT_DEFERRED)
	_village.brought.connect(_on_brought)
''',
            '''	_clock.phase_changed.connect(_village.send)
'''),
        cut('''				or not _upset and (who == Folk.HUNTER and _bear_due() \\
					or who == Folk.MASON and _statue_due()) \\
				or _errand_waits(who):''',
            '''				or (who == Folk.HUNTER and _bear_due()) or (who == Folk.MASON and _statue_due()) \\
				or _errand_waits(who):'''),
        cut('''	await person.finished_speaking
	# What they will bring the village's stores every day, and what they do
	# once it is in...
	var trade: Dictionary = Folk.KINDS[who].get("works", {})
	if trade.has("carries") and is_instance_valid(person):
		person.say([[("Cada día traeré %d de %s al almacén, y lo verás llegar junto al reloj. "
			+ "Hecho eso, el resto del día es mío: me verás en el estanque, paseando "
			+ "o de charla.") % [Folk.GATHERS, Bag.NAMES[trade["carries"]]],
			Folk.GATHERS, Handover.ICONS[trade["carries"]], &"arrow", &"store"]])
		await person.finished_speaking
	# ...and what the village needs of you for it.''',
            '''	await person.finished_speaking
	# And now that they live here, what the village needs of you for it.'''),
        cut('''	# A fence in hand for the first time: how it turns and how it goes down.
	if _bag.placing == Work.FENCE and not (_building or _handing):
		_thought.think(&"valla")
''', ''),
        cut('''		_feed_village()
		_village.new_day()
''',
            '''		_feed_village()
'''),
        cut('''## A dawn in the village: the day's upkeep comes out of the stores, never your
## bag - what the villagers brought home yesterday is already in them
## (`_on_brought`). Anything short and the village is upset until a dawn is
## paid in full.
func _feed_village() -> void:
	_short_of = {}''',
            '''## A dawn in the village: first what each settled villager brought home goes
## onto their heap - not if they were upset, since then nobody worked - and
## then the day's upkeep comes out of the stores, never your bag. Anything
## short and the village is upset until a dawn is paid in full.
func _feed_village() -> void:
	if not _upset:
		for who: int in Folk.KINDS:
			var trade: Dictionary = Folk.KINDS[who].get("works", {})
			if trade.has("carries") and _village.works(who):
				_bag.store(trade["carries"], Folk.GATHERS)
	_short_of = {}'''),
        lines('''		"gathered": _village.gathered,''', '''	_village.gathered = data.get("gathered", {})'''),
    ],
}
