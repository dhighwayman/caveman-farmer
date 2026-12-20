# 41. El oso ataca

El oso de la lección 34 tenía tres defectos:

- **Flotaba.** PixelLab deja unas filas vacías bajo las patas de algunos
  dibujos, hasta nueve píxeles en el oso, y `Critter` clavaba el sprite por el
  borde de abajo de su celda. Por eso se veía siete píxeles por encima de su
  sombra.
- **Huía.** Un oso no huye como un conejo: si te acercas a su guarida, va a
  por ti.
- **La trampa no saltaba al dormir.** Pedía medio día de reloj desde que la
  pusiste. Si la ponías por la tarde, la noche dormida no llegaba a medio día,
  y te despertabas con la trampa aún vacía.

## Los pies en el suelo

`_stand` mide, una vez por hoja de animal, cuántas filas vacías hay bajo cada
fila del dibujo. Usa `get_used_rect` sobre un trozo de la imagen, que hace el
trabajo en C++ y no píxel a píxel en GDScript. Con eso sube el sprite lo que
sobra. Se llama cada vez que cambia el fotograma, porque cada dirección tiene
su margen. Es una función estática, `pin`, porque el oso atrapado de
`work.gd` es otro sprite con la misma hoja, y también flotaba.

## La carga

Una fila de `KINDS` con `charges` no huye. A `CHARGE` píxeles se vuelve hacia
ti y se queda quieto un momento (`WIND_UP`): ese es el aviso. Luego corre en
línea recta hacia donde estabas. La línea se fija al arrancar, así que
**apartarse** es la forma de librarse. Si te alcanza, emite `mauled` y se va.
Si falla, se va igual.

El comentario de `KINDS` ya hablaba de `charges` desde antes: en el curso, los
comentarios describen el código terminado.

<!-- código: scripts/critter.gd -->
**`scripts/critter.gd`** (cambios)

```gdscript
signal fled
## It went for you and reached you: only a kind that `charges` does.
signal mauled


## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second while its feet are off the ground; `climbs` whether it heads for its
## tree. `sheet` is a PixelLab character at 32 pixels, `pixellab.py <export>
## rotations,<move> ...`: eight rows of it standing, one per heading in
## `Player`'s order, then eight rows of the move. `air` is the part of each pass
## of the move it is airborne for, which is the only part it travels in: the
## rabbit's is a `v3` hop drawn whole - it gathers itself, leaps and sits back up
## - so it goes nowhere while crouching or settling; the squirrel's is a gallop,
## off the ground throughout. `meat` is what one gives a hunter, and `shadow`
## the size of its shadow, for one bigger than a rabbit. One that `charges`
## does not run from you at all: it goes for you (`CHARGE`).
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 230.0, "climbs": false, "air": Vector2(0.25, 0.75),
		"lift": 9.0, "meat": 2, "sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true, "air": Vector2(0.0, 1.0),
		"lift": 4.0, "meat": 1, "sheet": preload("res://assets/critter_squirrel.png")},
	BEAR: {"name": "oso", "zones": [], "share": 0, "speed": 70.0, "climbs": false,
		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(22.0, 7.0),
		"charges": true, "sheet": preload("res://assets/critter_bear.png")},
}


const FIDGET := Vector2(1.5, 4.0)
## A bear's charge: within `CHARGE` pixels it turns on you and stands a beat
## (`WIND_UP`), which is the warning, then runs at where you were at
## `RUSH` pixels a second, for at most `RUSH_FOR` seconds. The line is fixed
## when it sets off, so stepping aside is how you get out of it; within
## `HIT` of you it has you (`mauled`). Either way it then lumbers off.
const CHARGE := 120.0
const WIND_UP := 0.6
const RUSH := 190.0
const RUSH_FOR := 1.2
const HIT := 22.0


var _stride := 0.0
## Where a charge is in it: below zero for none, else the seconds since it
## turned on you (the wind-up, then the rush).
var _charge := -1.0

## How many clear rows there are under each row's feet, per sheet: PixelLab
## leaves a margin under some drawings (the bear's is up to nine pixels), and a
## sprite pinned by the bottom of its cell stands that far over its shadow.
static var _feet := {}


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = KINDS[kind]["sheet"]
	_sprite.hframes = FRAMES
	_sprite.vframes = Player.HEADINGS * 2
	add_child(_sprite)
	_heading = World.roll(home, 4001) % Player.HEADINGS
	_fidget = randf_range(FIDGET.x, FIDGET.y)
	_show()


func _process(delta: float) -> void:
	if _charge >= 0.0:
		_charging(delta)
		return
	if _running:
		_run(delta)
		return
	var near: bool = watch and watch.position.distance_to(position) \
		< (CHARGE if KINDS[kind].get("charges", false) else SCARE)
	if near and KINDS[kind].get("charges", false):
		_charge = 0.0
		_head((watch.position - position).normalized())
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		return
	if near:
		_bolt()
		return
	# Sitting: now and then it turns to look somewhere else.
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(FIDGET.x, FIDGET.y)
		_heading = posmod(_heading + (1 if randf() < 0.5 else -1), Player.HEADINGS)
		_show()


## Turned on you: the beat standing there, then the rush along the line it
## set off on, until it has you, runs out of rush or hits water.
func _charging(delta: float) -> void:
	_charge += delta
	if _charge < WIND_UP:
		return
	var rush := _charge - WIND_UP
	_sprite.frame_coords = Vector2i(int(rush * RUN_FPS) % FRAMES, Player.HEADINGS + _heading)
	_stand()
	var next: Vector2 = position + _away * RUSH * delta
	if watch and next.distance_to(watch.position) < HIT:
		_charge = -1.0
		mauled.emit()
		_bolt()
		return
	if rush >= RUSH_FOR or not World.walkable(Grid.world_to_cell(next)):
		_charge = -1.0
		_bolt()
		return
	position = next


func _run(delta: float) -> void:
	_run_time += delta
	_spurt -= delta
	if _spurt <= 0.0:
		# Sitting between spurts, looking. You coming closer cuts it short.
		if _spurt <= -_sit \
				or (watch and watch.position.distance_to(position) < SCARE * 0.5):
			_hop()
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		_sprite.position.y = 0.0
	elif _aloft():
		var next: Vector2 = position + _away * KINDS[kind]["speed"] * delta
		# Into the water is the one way it will not go: it turns along the bank,
		# and the clock keeps running, so one cornered on a spit of sand still goes.
		if refuge == Vector2.INF and not World.walkable(Grid.world_to_cell(next)):
			_head(_away.rotated(PI * 0.5 * (1.0 if randf() < 0.5 else -1.0)))
		else:
			position = next
		_show()
	else:
		_show()
	var there := refuge != Vector2.INF and position.distance_to(refuge) < 6.0
	if refuge == Vector2.INF and _offstage():
		set_process(false)
		fled.emit()
		queue_free()
	elif there or _run_time >= BOLT:
		set_process(false)
		var fade := create_tween()
		if there:
			# Up the trunk: it rises as it goes.
			fade.parallel().tween_property(_sprite, "position:y", -22.0, FADE)
		fade.parallel().tween_property(self, "modulate:a", 0.0, FADE)
		await fade.finished
		fled.emit()
		queue_free()


## Struck by a spear thrown from `from`: a flash, a toss up and over away from
## the blow, a thud onto its side in a puff of dust, and there it lies until you
## come and pick it up (`taken`) - or, left long enough (`ROTS`), it sinks out
## of sight on its own. Its cell stays empty for as long as a frightened one's
## would (`fled`), so the next is not there the moment you look back.
##
## It used to tip over a quarter turn where it sat and fade, which read as the
## animal deciding to lie down: what says *struck* is the flash and being
## knocked off its feet, and what says *dead* is the stillness after. It used to
## sink away by itself a moment later, too, with the meat already in the bag;
## walking over to it is what makes it something you caught.
func hunted(from := Vector2.INF) -> void:
	set_process(false)
	_running = false
	fled.emit()
	var away := Vector2.RIGHT if from == Vector2.INF else (position - from).normalized()
	var side := 1.0 if away.x >= 0.0 else -1.0
	_sprite.frame_coords = Vector2i(0, _heading)
	_stand()
	_sprite.position = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	var fall := create_tween()
	fall.tween_property(_sprite, "modulate", Color.WHITE, STRUCK).from(Color(4.0, 4.0, 4.0))
	fall.parallel().tween_property(self, "position", (position + away * KNOCK).round(),
		TUMBLE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_method(_tumble.bind(side), 0.0, 1.0, TUMBLE)
	fall.tween_callback(_thud)
	fall.tween_callback(func() -> void: dead = true)
	fall.tween_interval(ROTS)
	fall.tween_callback(taken)


func _show() -> void:
	if not _running:
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		return
	var bound := _bound()
	var air: Vector2 = KINDS[kind]["air"]
	# Feet down: the moment the airborne part ends, or a gallop wraps round.
	if (_stride < air.y and bound >= air.y) or bound < _stride:
		_land()
	_stride = bound
	_sprite.frame_coords = Vector2i(mini(int(bound * FRAMES), FRAMES - 1),
		Player.HEADINGS + _heading)
	_stand()
	var flight := _flight(bound)
	_sprite.position.y = -roundf(sin(maxf(flight, 0.0) * PI) * KINDS[kind]["lift"])
	queue_redraw()


## Pins the sprite by its feet: the bottom of its cell, less the clear rows
## under this row's drawing.
func _stand() -> void:
	pin(_sprite, kind)


## The same for any sprite showing a kind's sheet - the bear in a trap too.
static func pin(sprite: Sprite2D, of: int) -> void:
	var rows := Player.HEADINGS * 2
	var height := sprite.texture.get_height() / rows
	if not _feet.has(of):
		var sheet := sprite.texture.get_image()
		var gaps := []
		for row in rows:
			var used := sheet.get_region(Rect2i(0, row * height, sheet.get_width(), height)) \
				.get_used_rect()
			gaps.append(height - used.end.y if used.has_area() else 0)
		_feet[of] = gaps
	sprite.offset.y = -height * 0.5 + _feet[of][sprite.frame_coords.y]
```
<!-- /código -->

<!-- código: scripts/work.gd -->
**`scripts/work.gd`** (cambios)

```gdscript
func _ready() -> void:
	set_process(false)
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET
	_sprite.region_enabled = true
	_sprite.region_rect = _region()
	_sprite.offset = OFFSET
	add_child(_sprite)
	if kind == TRAP:
		_bear = Sprite2D.new()
		_bear.texture = Critter.KINDS[Critter.BEAR]["sheet"]
		_bear.hframes = Critter.FRAMES
		_bear.vframes = Player.HEADINGS * 2
		_bear.frame_coords = Vector2i(0, Player.SOUTH)
		Critter.pin(_bear, Critter.BEAR)
		add_child(_bear)
		caught = caught
	if KINDS[kind]["solid"]:
		var body := StaticBody2D.new()
		body.add_child(Grid.box(FOOT))
		add_child(body)


func _process(delta: float) -> void:
	# A tug at the rope every so often, turned a different way each time.
	_time += delta
	var beat := fmod(_time, 1.6)
	_bear.position.x = roundf(sin(beat * 40.0) * 2.0) if beat < 0.3 else 0.0
	if beat < delta:
		_bear.frame_coords = Vector2i(0, [Player.SOUTH, Player.SOUTH_WEST,
			Player.SOUTH_EAST][randi() % 3])
		Critter.pin(_bear, Critter.BEAR)
```
<!-- /código -->

## El zarpazo y la trampa

En `main.gd`, `_mauled` te cuesta `Bear.MAUL` de energía y te empuja hacia
atrás con `move_and_collide`, que se para en las paredes en lugar de
atravesarlas. `_spring_trap` acepta ahora dos cosas: medio día de espera, o
que haya amanecido desde que pusiste la trampa. Dormir es lo segundo.

<!-- código: scripts/bear.gd -->
**`scripts/bear.gd`** (cambios)

```gdscript
const AT_DEN := 2
## What it costs you to be caught by it (`Critter.mauled`), in energy, and
## how far it throws you.
const MAUL := 25
const THROWN := 24.0
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The bear at its den while it is free: there when you are not too close to
## see it arrive, and not for a while after it has run off from you.
func _tend_bear() -> void:
	if _bear.get("stage", -1) != Bear.HUNTING or _beast or _clock.now() < _bear_shy:
		return
	var den: Vector2i = _bear["den"]
	if Vector2(_player_cell() - den).length() < Critter.SCARE / Grid.TILE_SIZE.x * 1.5:
		return
	_beast = Critter.new()
	_beast.kind = Critter.BEAR
	_beast.home = den
	_beast.watch = _player
	_beast.position = Grid.cell_to_world(den)
	_beast.fled.connect(func() -> void:
		_beast = null
		_bear_shy = _clock.now() + Bear.SHY)
	_beast.mauled.connect(_mauled)
	_entities.add_child(_beast)
	_stand_in_front()


## The bear has you: a blow that costs `Bear.MAUL` energy and throws you back
## the way it came, as far as there is ground to land on.
func _mauled() -> void:
	if not is_instance_valid(_beast):
		return
	var away := (_player.position - _beast.position).normalized()
	_spend(mini(Bear.MAUL, _energy))
	_hud.deny_energy()
	_sound.play(&"golpe")
	_player.move_and_collide(away * Bear.THROWN)
	var flash := _player.create_tween()
	flash.tween_property(_player, "modulate", Color.WHITE, 0.4).from(Color(2.2, 0.6, 0.5))
	_says.say([["¡Ay! Menudo zarpazo. Mejor no acercarme a su guarida mientras él esté dentro.",
		&"energy"]])


## On every moment of the day: a trap set long enough ago, with nobody near
## it, has the bear in it. A night slept counts as long enough whenever the
## trap went down: waking to find it still empty would say the night had not
## passed.
func _spring_trap() -> void:
	if _bear.get("stage", -1) != Bear.TRAPPED:
		return
	var waited: float = _clock.now() - _bear["set"]
	var slept := int(_clock.now() / Clock.DAY) > int(_bear["set"] / Clock.DAY)
	if waited < Bear.SETTLE and not slept:
		return
	if Vector2(_player_cell() - _bear["den"]).length() < Bear.AWAY and not _indoors:
		return
	_bear["stage"] = Bear.CAUGHT
	_show_bear()
	_refresh_craft()
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y acércate a la guarida con la caza en marcha. El oso se vuelve,
se para y carga. Apártate de su línea y pasará de largo; si te quedas quieto,
te alcanza y la barra de energía baja. Pon la trampa por la tarde, aléjate y
duerme: al despertar, el oso ya está dentro.
