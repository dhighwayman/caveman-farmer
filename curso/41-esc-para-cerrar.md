# 41. Esc para cerrar

Las pistas se quitan solas: un pensamiento dura unos segundos más uno por
dibujo, y lo que dice en voz alta, lo que tardas en leerlo letra a letra. Pero
cuando ya lo has leído, esperar estorba, sobre todo si además la pantalla está
oscurecida alrededor de una tecla. En esta lección, **Esc** quita lo que se
esté mostrando: el pensamiento, la frase sobre su cabeza y la tecla iluminada.
Si no hay nada que quitar, Esc sigue abriendo el menú de salir, como siempre.

¿Por qué Esc y no «cualquier tecla»? Porque mientras lees una pista sigues
jugando: si al andar se cerrara, desaparecería al primer paso, antes de que la
leyeras. Pulsar la tecla iluminada ya apagaba el foco, desde la lección 30. Esc es la
tecla que en todos los juegos significa «quita esto».

## Quién oye el Esc

Godot reparte `_unhandled_input` de abajo arriba: el último nodo de la escena
lo oye primero. `Thought` es el último hijo de `Main`, después de `QuitDialog`,
así que puede quedarse el Esc antes de que abra el menú de salir. Por eso el
manejo va en `thought.gd`, y lo marca como atendido
(`set_input_as_handled`) solo si había algo que quitar.

Dos detalles más:

- Con el juego en pausa (el mapa, el inventario, el banco o el propio menú de
  salir abiertos) no hace nada: esas pantallas se cierran con el mismo Esc.
- El pensamiento esperaba a un temporizador con `await`, y eso no se puede
  cortar desde fuera. Ahora espera a una señal propia, `_over`, que emite el
  temporizador o el Esc, lo que llegue antes. `_run` cuenta los pensamientos,
  para que el temporizador de uno que ya quitaste no corte el siguiente.

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
var _spot := Callable()
var _unspot := Callable()


var _busy := false
## The thought up now, and which one: Esc and its own time both end it through
## `_over`, and a time left over from one put away must not end the next.
var _showing := false
var _run := 0

signal _over


func use_voice(voice: Speech, spot: Callable, unspot: Callable) -> void:
	_voice = voice
	_spot = spot
	_unspot = unspot


## Esc on a hint puts it away. Only in play: a screen over the game (the map,
## the workshop, the quit dialog) pauses the tree and closes on the same key;
## and only when there is something to put away, or Esc is the quit dialog's.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or get_tree().paused:
		return
	var put_away: bool = _unspot.is_valid() and _unspot.call()
	if _voice and _voice.busy():
		_voice.hush()
		put_away = true
	if _showing:
		_run += 1
		_over.emit()
		put_away = true
	if put_away:
		get_viewport().set_input_as_handled()


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var next: Dictionary = _queue.pop_front()
	var signs: Array = next["draws"]
	_bubble.show_signs(signs)
	_bubble.pop = 0.0

	if _sound:
		_sound.play(&"pensar")
	_hold_the_world()
	var up := create_tween()
	# Real seconds, not game seconds: the bubble has to arrive *during* the beat
	# rather than be slowed down by it, which would leave it still sliding into
	# place once the world was moving again.
	up.set_ignore_time_scale(true)
	up.tween_property(_bubble, "modulate:a", 1.0, FADE)
	up.parallel().tween_property(_bubble, "pop", 1.0, POP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# A picture is read at a glance, but a row of them is a sentence: a second a
	# glyph.
	_showing = true
	var run := _run
	_real(LINGER + signs.size() * PER_SIGN).timeout.connect(func() -> void:
		if run == _run:
			_over.emit())
	await _over
	_showing = false
	up.kill()
	var down := create_tween()
	down.set_ignore_time_scale(true)
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()
```
<!-- /código -->

## Callar y apagar el foco

`Speech` gana `hush`: corta lo que está diciendo y lo desvanece como si
hubiera acabado. `Hud.unspot` ahora devuelve si había foco que apagar, para que
`Thought` sepa si el Esc era suyo.

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`** (cambios)

```gdscript
func release() -> void:
	...


## Stops what is being said and fades it out now, as if it had run its
## course: Esc on a line already read.
func hush() -> void:
	if _signs.is_empty():
		return
	_run += 1
	var run := _run
	await _fade_to(0.0).finished
	if run == _run:
		_signs = []
		queue_redraw()
		finished.emit()
```
<!-- /código -->

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## Ends the spotlight from outside: whatever it lit has gone, or Esc put it
## away. Whether there was one to end.
func unspot() -> bool:
	if _spot_key == &"":
		return false
	_unspot()
	return true
```
<!-- /código -->

`main.gd` le pasa a `Thought` esa función junto con las otras dos:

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
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_eaten.connect(_eat)
	_craft.work_picked.connect(_take_up)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_slots.chosen.connect(_save)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y empieza una partida. En cuanto salga la primera pista («Si lo
golpeo fuerte...»), pulsa **Esc**: se va al momento, y el menú de salir no
se abre. Pulsa **Esc** otra vez, sin nada en pantalla, y ahora sí se abre.
