# 33. Almacenes que se llenan

Desde la lección 22 cada taller tiene un almacén: la pila de troncos de la
carpintería, los sillares de la cantería, los sacos del granero, los cestos
del pesquero, los secaderos del ahumadero y las vasijas de la cantina. Pero
son parte del dibujo de la habitación, así que la pila de troncos está igual
de alta con cero troncos guardados que con cuarenta. En esta lección el
montón se ve como está: vacío, con un poco, o lleno.

## El arte: tres dibujos de cada rincón

La habitación se pintó con el almacén lleno, así que el dibujo lleno ya lo
tenemos. Los otros dos son el mismo rincón **repintado por PixelLab**: se
recorta el trozo de la habitación alrededor del almacén y se le pide
(`inpaint_image_pro_flash`, con la máscara justo sobre el montón) el suelo
sin nada, y luego, sobre ese suelo vacío, sólo un poco. Repintar lo vacío
sale mucho mejor que pedir «la mitad» sobre lo lleno. Dos almacenes no
necesitan ni eso: el pesquero a medias son los cestos vacíos con los dos de
abajo llenos, y el ahumadero, el secadero de la izquierda con carne y los
otros dos desnudos. Basta con pegar un rectángulo del lleno sobre el vacío.
La cantina va al revés, porque sus vasijas se pintaron desnudas: ese dibujo
es el vacío, y lo repintado son el poco y el lleno.

`tools/pixellab.py stores` pone los tres, del vacío al lleno, uno al lado del
otro, cada uno del tamaño del recorte:

```bash
python3 tools/pixellab.py stores art_src/pixellab/stores assets/interior/carpentry.png \
    interior/carpentry_store.png 8,76,72,96 carpentry_empty carpentry_half room
python3 tools/pixellab.py stores art_src/pixellab/stores assets/interior/fishery.png \
    interior/fishery_store.png 8,92,64,104 fishery_empty "fishery_empty+room@0,56,64,48" room
```

`room` es la propia habitación recortada; `a+b@x,y,w,h` es `a` con ese
rectángulo de `b` encima. El apéndice de arte tiene las seis órdenes.

## La habitación dibuja su montón

Cada fila de `Interior.ROOMS` que tiene almacén gana dos columnas: `heap`, la
hoja con los tres niveles, y `heap_at`, dónde va el recorte dentro de la
habitación. `fill` decide el nivel a partir de lo guardado: nada es el
vacío, una bolsa llena (`Bag.CARRY`, diez) ya es el lleno, y lo de en medio,
el poco. Es el mismo número que la bolsa a propósito: un viaje con la bolsa
llena llena el montón.

Cuando el nivel cambia, el nuevo cae: se dibuja `DROP` píxeles más arriba y
transparente, y en `SETTLE` segundos baja a su sitio y aparece encima del
viejo. Así se *ve* llenarse el almacén al dejar las cosas. `_settle` tiene un
*setter* que redibuja, porque un `Tween` cambia la variable, y nadie más se
enteraría de que hay que volver a pintar. Al entrar en la habitación, en
cambio, el montón simplemente está (`settle` a `false`).

`_draw` pinta el nivel encima de la habitación y, cuando el almacén está
iluminado, ilumina el mismo trozo de ese nivel y no el del dibujo de fondo.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), baskets, a big pot and a
## quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets. The cantina is the hut's picture again, for
## now: the clay pots at the back are its store, and the hearth is where the
## cook cooks, always burning.
##
## A store's heap is drawn as full as it is: `heap` is that corner of the
## picture at each of `HEAP_LEVELS` - bare, a little, piled up - side by side
## (`pixellab.py stores`), laid over the picture at `heap_at`. The bare and
## the little are PixelLab inpaintings of the corner, because the room was
## painted with its store full (the cantina's with its pots bare).
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76)},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36)},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36)},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/fishery_store.png"), "heap_at": Vector2(8, 92)},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(96, 144), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/smokehouse_store.png"), "heap_at": Vector2(56, 32)},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(176, 104), "hearth": Vector2(128, 145),
		"heap": preload("res://assets/interior/cantina_store.png"), "heap_at": Vector2(128, 28)},
}
```

**`scripts/interior.gd`** (cambios)

```gdscript
## The heap's levels, and how much on it shows it full: a bag's worth, which is
## what one trip in puts down. What arrives drops onto the heap from `DROP`
## pixels up over `SETTLE` seconds, so a store you fill is seen to fill.
const HEAP_LEVELS := 3
const DROP := 6.0
const SETTLE := 0.35
const HEARTH_REACH := 48.0


var store_lit := false:
	...

## How full the heap looks: an index into `heap`'s levels, and the one it is
## turning from, faded out as `_settle` goes from 0 to 1.
var _level := -1
var _was := -1
var _settle := 1.0:
	set(value):
		_settle = value
		queue_redraw()


func store_rect() -> Rect2:
	...


## Shows the heap as full as `amount` is: bare at nothing, piled up from a
## bag's worth (`Bag.CARRY`), a little in between. `settle` drops the new heap
## in, for something just put away; without it, as when you walk in, it is
## simply there.
func fill(amount: int, settle := true) -> void:
	if not ROOMS[kind].has("heap"):
		return
	var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.CARRY else 1)
	if level == _level:
		return
	_was = _level if settle else -1
	_level = level
	_settle = 0.0 if settle and _was >= 0 else 1.0
	if _settle < 1.0:
		create_tween().tween_property(self, "_settle", 1.0, SETTLE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queue_redraw()


func _draw() -> void:
	# Dark all round, so there is no world to see past the walls whatever size the
	# screen is.
	var picture: Texture2D = ROOMS[kind]["picture"]
	var room := picture.get_size()
	draw_rect(Rect2(-room * 4.0, room * 9.0), OUTSIDE)
	draw_texture(picture, Vector2.ZERO)
	var store: Rect2 = ROOMS[kind]["store"]
	if _level >= 0:
		var heap: Texture2D = ROOMS[kind]["heap"]
		var at: Vector2 = ROOMS[kind]["heap_at"]
		var size := Vector2(heap.get_width() / float(HEAP_LEVELS), heap.get_height())
		if _was >= 0 and _settle < 1.0:
			draw_texture_rect_region(heap, Rect2(at, size), Rect2(Vector2(size.x * _was, 0), size))
		draw_texture_rect_region(heap, Rect2(at + Vector2(0, -DROP * (1.0 - _settle)), size),
			Rect2(Vector2(size.x * _level, 0), size), Color(1, 1, 1, _settle))
		if store_lit:
			draw_texture_rect_region(heap, store,
				Rect2(store.position - at + Vector2(size.x * _level, 0), store.size), Harvestable.LIT)
	elif store_lit:
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
	if lit:
		var at: Vector2 = ROOMS[kind]["hearth"] + Vector2(0, -8)
		for ring in GLOW_RINGS:
			draw_circle(at, GLOW_REACH * (1.0 - float(ring) / GLOW_RINGS), GLOW)
```
<!-- /código -->

## Lo que guarda cada almacén

`Bag.kept` cuenta lo que hay en un almacén de una cosa: un material, o todas
las semillas o todas las cosechas juntas.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
func has_for(keeps: StringName) -> bool:
	...


## How much a store of `keeps` holds: a material's heap, or every grain or
## crop put away, all kinds together.
func kept(keeps: StringName) -> int:
	if keeps == SEEDS:
		return seed_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if keeps == HARVEST:
		return harvest_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	return stored.get(keeps, 0)
```
<!-- /código -->

Y `main.gd` suma lo de todo lo que guarda un edificio (el granero guarda
semillas y hierba) en `_heap_of`. Se lo dice a la habitación al entrar y,
mientras estás dentro, en cada fotograma. Así, si gastas madera guardada
desde el banco de Urko, la pila baja delante de ti.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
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


## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in(building: House) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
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
	# Whoever lives here is in, at their bench, looking at the door.
	var who := _owner_of(building)
	if who >= 0 and _village.state(who) >= Folk.HOUSED:
		_village.welcome(who, _room.master_spot())
		_show_round(building, who)
	_crossing = false


func _storable() -> Array:
	...


## How much a building's store holds, everything it keeps together.
func _heap_of(building: House) -> int:
	return (building.row()["stores"] as Array).reduce(
		func(sum: int, keeps: StringName) -> int: return sum + _bag.kept(keeps), 0)
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y entra en la carpintería con la pila vacía: sólo hay suelo y
astillas. Sal, tala unos troncos y déjalos en la pila con **E**: caen unos
pocos troncos. Vuelve con la bolsa llena y la pila crece hasta el techo.
Gasta madera en el banco y, al bajar de diez, vuelve a encogerse.
## Fin

Eso es todo. Has construido, desde un proyecto vacío, un mundo de 280×280 casillas
que no se guarda en ningún sitio porque se calcula, un cavernícola que anda, tala,
pica, pesca, siembra, caza, come, explora y duerme junto al fuego, un pueblo de maestros que
llegan de uno en uno, un cocinero, y la casa, los talleres y los almacenes que les
levantas.

Si vas a seguir por tu cuenta, el patrón que más te va a servir es el que se ha
repetido en casi todas las lecciones, y esta última lo ha vuelto a usar: las
variantes son filas de una tabla, no ramas del código. Un cultivo, un maestro, un
plato, una zona o una herramienta nueva deberían ser una fila más. Y `main.gd` sigue
siendo el único sitio que gasta, cobra y apunta lo que has cambiado; todo lo demás
avisa hacia arriba con señales.

Para exportar el juego, recuerda añadir `data/*.txt` al filtro de inclusión de la
exportación: las rutinas y los lugares no son recursos y Godot no los incluye solo.
