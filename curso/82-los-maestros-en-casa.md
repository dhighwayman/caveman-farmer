# 82. Los maestros en casa

Dos cosas que no cuadraban al entrar en la casa de un maestro:

- **Estaba en dos sitios.** Lo dejabas en la calle, entrabas, y ya estaba
  dentro, en su sitio.
- **Estaba de pie sin hacer nada,** mirando a la puerta.

## Detrás de ti

`Village.welcome` recibe ahora `door`: dónde aparece quien entra. `main.gd` se
la da si el maestro está en la calle (en `folk` y no durmiendo). Entonces el
maestro tarda `FOLLOWS_IN` segundos, aparece en la puerta y va a su sitio al
paso de un guía.

Si sales antes de que llegue, no debe entrar a una sala vacía. Para eso,
`dismiss` cuenta las visitas (`_visit`), y el que llega tarde comprueba que
sigue siendo la misma.

La puerta por la que entra es la misma en la que tú sigues de pie, así que su
cuerpo caería encima del tuyo y te arrastraría por la sala. Por eso entra
atravesándote (`Villager.solid(false)`) y solo vuelve a ser sólido cuando ya
está en su sitio y tú estás a más de `CLEAR_OF` píxeles.

`_show_round`, que enseña la sala la primera vez, espera a que el anfitrión
esté en su sitio antes de hablar.

## En su banco

Cada maestro tiene una animación de PixelLab de su oficio, de una sola
dirección (`villager_NN_work.png`, nueve fotogramas: de pie y ocho de trabajo):

- Urko sierra.
- Tarsa pica con el martillo.
- Ameka remienda la red.
- Bruk muele.
- Ruma golpea con la maza.
- Dako raspa una piel.
- Brak remueve la olla.

Cada sala dice en `Interior.ROOMS` dónde está el maestro (`master`, junto a lo
que trabaja) y hacia dónde mira (`works`). Siempre que cabe se pone de lado,
para que se vean las manos.

En `Villager`:

- `bench` es esa dirección, o -1 fuera de casa.
- Parado en su sitio, `_toil` se pone la hoja de trabajo (`_at_bench`) y la
  recorre de ida y vuelta, del 1 al 8 y otra vez al 2, así que el bucle no
  tiene costura.
- Girarse hacia cualquier cosa (`_face`) es dejar el banco, porque esa hoja
  sólo mira hacia un lado. Cuando le hablas te mira con su hoja de andar, y
  al acabar vuelve al trabajo.

<!-- código: scripts/folk.gd -->
**`scripts/folk.gd`** (cambios)

```gdscript
static func laden_of(who: int) -> Texture2D:
	...


## At work at their bench indoors (`Villager.bench`): one row, the way their
## room's bench is, `WORK_FRAMES` frames - standing, then eight of their trade
## (PixelLab `work`, v3, one direction each).
const WORK_FRAMES := 9


static func work_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_work.png" % who)
```
<!-- /código -->

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one), beside what they work at, and `works` the way they face it.
## The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), the herbs and the flax on
## the floor below them, baskets, a big pot and a quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets. The cantina is the hut's picture again, for
## now: the clay pots at the back are its store, and the hearth is where the
## cook cooks, always burning. Ruma's workshop: the workbench with a wheel on
## it, the pile of poles, the logs and a stool, the coils of rope and the
## baskets of pegs; it keeps nothing, and he stands at his bench.
##
## A store's heap is drawn as full as it is: `heap` is that corner of the
## picture at each of `HEAP_LEVELS` - bare, a little, piled up - side by side
## (`pixellab.py stores`), laid over the picture at `heap_at`. The bare and
## the little are PixelLab inpaintings of the corner, because the room was
## painted with its store full (the cantina's with its pots bare).
##
## A store that keeps more than one thing shows each: `heap` is the first of its
## building's `stores`, and `piles` the rest, material -> its picture (`art`, at
## the same three levels) and where it goes (`at`), a patch of bare floor beside
## the heap with the pile inpainted on it - so its bare level is the room
## itself. The pile's patch is furniture too, in `blocks`.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(70, 130, 46, 28),
			Rect2(148, 144, 40, 28)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(160, 128), "works": Player.EAST,
		"hearth": Vector2.INF,
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)},
			&"yew": {"art": preload("res://assets/interior/carpentry_yew.png"),
			"at": Vector2(140, 128)}}},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28), Rect2(54, 188, 32, 28)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "works": Player.NORTH,
		"hearth": Vector2.INF,
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)},
			&"resin": {"art": preload("res://assets/interior/stoneyard_resin.png"),
			"at": Vector2(48, 176)}}},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30), Rect2(26, 188, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 128), "works": Player.WEST,
		"hearth": Vector2.INF,
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)},
			&"flax": {"art": preload("res://assets/interior/granary_flax.png"),
			"at": Vector2(20, 176)}}},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(160, 192), "works": Player.EAST,
		"hearth": Vector2.INF,
		"heap": preload("res://assets/interior/fishery_store.png"), "heap_at": Vector2(8, 92),
		"fire": Vector2(128, 166)},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(192, 128), "works": Player.EAST,
		"hearth": Vector2.INF,
		"heap": preload("res://assets/interior/smokehouse_store.png"), "heap_at": Vector2(56, 32),
		"fire": Vector2(181, 163)},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(192, 128), "works": Player.WEST,
		"hearth": Vector2(128, 145),
		"heap": preload("res://assets/interior/cantina_store.png"), "heap_at": Vector2(128, 28)},
	House.INVENTOR: {"picture": preload("res://assets/interior/inventor.png"),
		"blocks": [Rect2(88, 52, 64, 22), Rect2(20, 60, 52, 38), Rect2(198, 56, 42, 22),
			Rect2(218, 84, 20, 12), Rect2(22, 124, 24, 46), Rect2(218, 118, 22, 40)],
		"store": Rect2(), "master": Vector2(128, 96), "works": Player.NORTH,
		"hearth": Vector2.INF},
}


func master_spot() -> Vector2:
	...


## The way the master faces at work: their bench, the sawhorse, the quern,
## the nets, the hides or the pot - beside it, side on where there is room, so
## what their hands do shows.
func works_facing() -> int:
	return ROOMS[kind].get("works", Player.SOUTH)
```
<!-- /código -->

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const FRAMES := 8

## At their bench, indoors: the heading they work facing (`Interior.ROOMS`'
## `works`), or -1. They work a PixelLab loop of their trade there
## (`Folk.work_of`: one row, frame 0 standing, then eight of the work), played
## there and back so it needs no seam, `WORK_FPS`; spoken to, they turn to
## you on their walking sheet and go back to it after.
var bench := -1
const WORK_FPS := 8.0
var _work_time := 0.0
var _working := false


## Talking to you: standing where they are, turned to you, breathing - and
## their plans waiting until they have finished, wherever they were going.
## Chatting, it is the one they chat with they turn to.
func _listen(delta: float) -> void:
	_at_bench(false)
	position = Grid.cell_to_world(_cell)
	var to: Node2D = _partner if _speech.aside and is_instance_valid(_partner) else listener
	if to and to.position.distance_to(position) > 1.0:
		_face(Player.heading_of(to.position - position))
	_breath_time += delta
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)


## Standing still: breathe, and after a while decide where to go next - or,
## at their bench, work.
func _stand(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	if bench >= 0 and _path.is_empty():
		_toil(delta)
		return
	_sprite.frame = _row * _sprite.hframes + STANDING
	_breath_time += delta
	# A whole pixel or none, for the same reason the player's breath is: at this
	# scale half a pixel is not a smaller movement, it is a blurred sprite.
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	if not _path.is_empty():
		# Someone in the way - you, usually. Wait for the cell to clear, and if
		# it does not, look for another way round - unless it is the last step,
		# where there is no way round: then they wait for you to move. They used
		# to walk into you there, because the goal is exempt from `_find`'s check.
		if can_stand.is_valid() and not can_stand.call(_path[0]):
			_rest -= delta
			if _rest <= -BLOCKED and _path.size() > 1:
				_rest = 0.0
				_path = _find(_cell, anchor)
			return
		_step_to(_path.pop_front())
		return
	_rest -= delta
	if _rest <= 0.0:
		_next()


## A frame of work at the bench: their loop, out and back.
func _toil(delta: float) -> void:
	if not _working:
		_face(bench)
		_at_bench(true)
	_work_time += delta * WORK_FPS
	var beat := int(_work_time) % ((_sprite.hframes - 2) * 2)
	_sprite.frame = 1 + beat if beat < _sprite.hframes - 1 else (_sprite.hframes - 1) * 2 - 1 - beat
	_sprite.position.y = 0.0


## Puts on their sheet of work (one row, facing the bench), or back to their
## walk.
func _at_bench(on: bool) -> void:
	if on == _working:
		return
	_working = on
	_sprite.texture = Folk.work_of(who) if on else Folk.sheet_of(who)
	_sprite.hframes = Folk.WORK_FRAMES if on else FRAMES
	_sprite.vframes = 1 if on else Player.HEADINGS
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_sprite.frame = STANDING if on else _row * FRAMES + STANDING


func _indoors(on: bool) -> void:
	...


## Whether you bump into them, or walk through them: off while they come in
## through a door you are standing in (`Village.welcome`).
func solid(on: bool) -> void:
	$Body/CollisionShape2D.set_deferred("disabled", not on)


func _face(row: int) -> void:
	# Turning to anything is leaving the bench: its sheet has the one way.
	_at_bench(false)
	_row = row
	_sprite.frame = _row * _sprite.hframes + STANDING
```
<!-- /código -->

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
var host: Villager = null
## How long one out in the street takes to follow you in, and which time in
## this is, so a host still on the way is not let in after you left.
const FOLLOWS_IN := 1.0
var _visit := 0
## How far from him one walking in through him must be before they are solid
## again: their disc and his, apart.
const CLEAR_OF := 22.0


## Somebody at home: stood at `at`, in a room, with nowhere to wander - one
## cell, and nobody else's to share, at work facing `facing`. One you left
## out in the street (`door` given) follows you in: `FOLLOWS_IN` seconds later
## they come through the door and walk to their place, instead of being there
## already as you step in, which had them in two places at once.
func welcome(who: int, at: Vector2, facing: int, door := Vector2.INF) -> void:
	var visit := _visit
	var outside := door != Vector2.INF
	if outside:
		await get_tree().create_timer(FOLLOWS_IN).timeout
		if visit != _visit:
			return
	host = _spawn(who, door if outside else at, func(_cell: Vector2i) -> bool: return true, false)
	host.home = Grid.world_to_cell(at)
	host.anchor = host.home
	host.reach = 0
	# At their bench, working, until you speak to them.
	host.bench = facing
	if not outside:
		return
	# At a guide's pace: you are waiting, and it is their own floor.
	host.pace = LEAD_PACE
	host.walk_fps = LEAD_FPS
	host.go(host.home, 0)
	# They come in through the door he has just come through and is still
	# standing in: solid, their disc lands on his and shoves him across the
	# room. So they walk through him, and are only solid again at their place
	# with him out of the way.
	var walking := host
	walking.solid(false)
	while is_instance_valid(walking) and walking == host and (not walking.settled()
			or walking.global_position.distance_to(player.global_position) < CLEAR_OF):
		await get_tree().process_frame
	if is_instance_valid(walking) and walking == host:
		walking.solid(true)


func dismiss() -> void:
	_visit += 1
	if host:
		host.queue_free()
		host = null
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in(building: House) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_weather.indoors = true
	_hud.show_minimap(false)
	_inside_of = building
	_room = _rooms[building.kind]
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	_room.fill(_heap_of(building), false)
	_player.position = _room.arrival()
	_player.face(Vector2.UP)
	_frame_camera(_room.view())
	if building == _house:
		_thought.think(&"dentro")
	# Whoever lives here is in, at their bench, looking at the door - or, if
	# they were out in the street, comes in after you.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		var out: Villager = _village.folk.get(who)
		_village.welcome(who, _room.master_spot(), _room.works_facing(),
			_room.arrival() if out and not out.asleep() else Vector2.INF)
		_show_round(building, who)
	_crossing = false


## The first time in a teacher's finished building, they show you round it:
## first themselves - what talking to them at their bench is for - and then
## the store, each lit with its key while the rest goes dark. Every step checks
## he is still in the room, because he can walk out halfway through.
func _show_round(building: House, who: int) -> void:
	if not _thought.first(StringName("dentro_%d" % building.kind)):
		return
	var row: Dictionary = Folk.KINDS[who]
	await get_tree().create_timer(ROUND_LEAD).timeout
	# One following you in from the street shows you round once at their place.
	while _indoors and _inside_of == building \
			and not (is_instance_valid(_village.host) and _village.host.settled()):
		await get_tree().process_frame
	var host := _village.host
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	host.look_at_cell(_player_cell())
	var makes: Variant = Toolkit.KINDS[row["teaches"]]["sign"] if row.has("teaches") \
		else Dish.ICONS[Dish.GUISO]
	await _speak(host, &"bench", [makes])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	_hud.spotlight(&"gather", "", host.voice())
	await _hud.spot_ended
	# A room that keeps nothing - Ruma's - has no heap to show.
	if not _dialogue.has(Dialogue.node_of(who, &"heap")):
		return
	# Talking opens the bench, which pauses everything: the store waits for it
	# to close, and for what they were saying to end.
	while get_tree().paused or (is_instance_valid(host) and host.voice().busy()):
		await get_tree().process_frame
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var signs := (building.row()["stores"] as Array).map(func(keeps: StringName) -> Variant:
		if keeps == Bag.SEEDS:
			return &"bag"
		return Dish.CROP_ICONS[Crop.TRIGO] if keeps == Bag.HARVEST else Handover.ICONS[keeps])
	await _speak(host, &"heap", signs + [&"arrow", &"store"])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
	var room := _room
	_hud.spotlight(&"gather", "", host.voice(), func() -> Rect2:
		return get_viewport().get_canvas_transform() * room.store_rect())
	await _hud.spot_ended
```
<!-- /código -->
