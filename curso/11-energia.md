# 11. Energía y cansancio

Al terminar esta lección, trabajar cansa. Cada golpe y cada cosa que recoges
gasta energía, una barra arriba a la izquierda se va vaciando y se pone roja
cuando queda poca, y a partir de ahí el cavernícola arrastra los pies y ya no
tiene fuerzas para golpear nada. Si intentas algo para lo que no te llega, la
barra parpadea en rojo y suena una negativa.

De momento la energía sólo baja: recuperarla durmiendo llega en la lección 15.

## La barra

Crea `scripts/energy_bar.gd`. Es un `Control` que se dibuja a sí mismo en
`_draw()`: un fondo, la parte llena encima y un borde. No hay imagen que importar,
y eso es deliberado: una barra dibujada desde el código no puede desincronizarse
de los números como una hecha a mano.

<!-- código: scripts/energy_bar.gd -->
**`scripts/energy_bar.gd`**

```gdscript
class_name EnergyBar
extends Control

## How much work is left in you, as a bar that empties.

const BORDER := Color(0.48, 0.40, 0.29)
const BACK := Color(0.16, 0.13, 0.10)
const FULL := Color(0.44, 0.76, 0.36)
const LOW := Color(0.82, 0.28, 0.24)

## Below this fraction the bar turns red, before you run out rather than after.
##
## `main.gd` reads it as the line where you are *tired*, rather than keeping a
## number of its own: a bar that goes red at one threshold while your legs give
## out at another would be a bar that lies.
const WARN := 0.12

var _level := 1.0


func show_level(amount: int, most: int) -> void:
	_level = 0.0 if most <= 0 else clampf(float(amount) / most, 0.0, 1.0)
	queue_redraw()


## Flashes red for "not enough". Nothing else on screen can explain why the axe
## did not swing, so the bar has to.
func deny() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.35).from(Color(2.0, 0.5, 0.5))


func _draw() -> void:
	var bar := Rect2(Vector2.ZERO, size)
	draw_rect(bar, BACK)
	# Floor the width so a nearly-full bar never spills over its own border.
	var inner := bar.size - Vector2(2.0, 2.0)
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(floorf(inner.x * _level), inner.y)),
		LOW if _level <= WARN else FULL)
	draw_rect(bar, BORDER, false, 1.0)
```
<!-- /código -->

- `show_level(amount, most)` guarda la fracción y pide redibujar.
- Por debajo de `WARN` (35 %) se pinta en rojo, **antes** de que te quedes sin
  nada y no después.
- `deny()` la hace parpadear en rojo con un `Tween`. Nada más en pantalla puede
  explicar por qué el golpe no ha salido, así que tiene que hacerlo la barra.

En `scenes/hud.tscn`, añade como primer hijo de `HUD` (antes de `Clock`) un **`PanelContainer`** llamado
**`Panel`** con los cuatro *offsets* a `4` (arriba a la izquierda, separado del
borde); dentro, un **`VBoxContainer`** llamado **`Box`** con
*Theme Overrides → Constants → Separation* a `4`; y dentro de `Box`, un
**`Control`** llamado **`Energy`** con *Custom Minimum Size* `(120, 7)` y el script
`scripts/energy_bar.gd`. La caja se llenará de más cosas en las lecciones
siguientes; mientras tanto, esos 120 píxeles son lo que le da anchura a la barra.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]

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

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(120, 7)
layout_mode = 2
script = ExtResource("5_energy")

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
```
<!-- /código -->

En `scripts/hud.gd`, `show_energy` pasa el nivel a la barra y `deny_energy` es la
primera de las funciones `deny_`: toca el sonido de negarse y hace parpadear la
barra.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _energy: EnergyBar = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial


func use_sound(sound: Sound) -> void:
	...


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()
```
<!-- /código -->

## Lo que cuesta

En `scripts/main.gd`:

- **`MAX_ENERGY`** es un día de trabajo, 200. Todo lo demás tiene precio en
  relación a este número: con un árbol a 4 por golpe, un día entero tala unos
  dieciséis. Primero fue 100 y el cansancio llegaba a media mañana; doblarlo aquí
  en vez de dividir todos los precios deja los precios como estaban entre sí, que
  era lo que estaba bien.
- **`TIRED_BELOW`** no es un número propio: es `EnergyBar.WARN`. Cuando dos cosas
  tienen que coincidir, una lee a la otra. Así la barra roja significa
  exactamente «cansado», y no hay una barra que avisa en un sitio mientras las
  piernas fallan en otro.
- **`_has_energy`** comprueba si llega y, si no, hace parpadear la barra.
  **`_spend`** es el único sitio por donde sale energía; actualiza el HUD y le
  dice al jugador si está cansado.
- En **`_work`**, el coste es la columna `energy` del objeto. Se
  comprueba **antes** de empezar la acción y se gasta en cuanto empieza. Y
  cansado no puedes golpear (`SWING`), pero sí recoger: lo que impide que el
  cansancio sea un callejón sin salida es que lo ligero sigue funcionando.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
const ACTION_SOUNDS := {
	...

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about sixteen of them. It was 100, and
## tiredness came on in half a morning; doubling it here rather than halving every
## price leaves every price where it is next to the others, which is the part that
## was right.
const MAX_ENERGY := 200

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN


var _veiled := {}
var _energy := MAX_ENERGY


## Works the prop at `at`: a blow, a pull, a stoop, whatever it takes.
func _work(at: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return
	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != _player_cell():
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _streamer.props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW
```
<!-- /código -->

## Arrastrar los pies

En `scripts/player.gd`, `tired` lo pone `main.gd` y lo único que hace aquí es
frenarle a `tired_pace` (60 %) de la velocidad. Lo que ya no puede *hacer*
cansado se decide donde están los precios, no en el jugador. Como el ciclo de
andar ya avanzaba al ritmo de `pace / speed`, las piernas van más despacio a la
vez y los pies no patinan.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
@export var speed := 105.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6


const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false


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

	var pace := speed * (tired_pace if tired else 1.0)
	velocity = input * pace
	move_and_slide()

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
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Arriba a la izquierda aparece un recuadro con la barra de energía,
llena y verde.

Tala árboles y rompe rocas. Con unos treinta golpes la barra baja del 35 %: se
pone roja, el cavernícola anda más despacio y, si intentas golpear un árbol, la
barra parpadea, suena la negativa y no pasa nada. Recoger troncos y piedras
sigue funcionando hasta que ya no queda energía ni para eso.
