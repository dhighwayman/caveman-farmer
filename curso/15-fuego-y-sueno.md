# 15. Fuego y sueño

Al terminar esta lección, en el claro arde una hoguera que nunca se apaga, la
misma junto a la que despiertas. Con **E** a su lado, el cavernícola se tumba, se
duerme, la pantalla se funde a negro y vuelve con el amanecer del día siguiente
y la energía recuperada entera. Sin fuego al lado no hay manera de dormir. Cuando se queda sin
fuerzas, piensa que tiene que dormir junto a una hoguera; de noche el fuego
alumbra de verdad a su alrededor, y él lleva un poco de luz propia; y la primera vez que vuelve a un
fuego encendido después de alejarse del primero, es el fuego el que le dice, en
un bocadillo sobre las llamas, que durmiendo junto a él se recuperan todas.

## La hoguera

`assets/campfire.png` son cuatro filas de PixelLab, cada una un momento de la
vida de un fuego: prendiendo, ardiendo, en brasas y apagado. La hoguera del
claro sólo usa las dos primeras: prende una vez y arde para siempre.

Crea `scripts/campfire.gd`. Es un nodo que se dibuja a sí mismo, como la casa, y
va en `Entities` para que el orden en Y te ponga detrás cuando estás al norte de
él. Su cabecera describe ya la hoguera tal como será al final del curso, con sus
noches contadas y su leña; de momento sólo arde.

<!-- código: scripts/campfire.gd -->
**`scripts/campfire.gd`**

```gdscript
class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## It was drawn - three tongues of flame each breathing on its own beat, a ring
## of stones split so the back half went down before the fire and the front half
## after - and the reason was that a fire is a movement rather than a shape: a
## four-frame sprite of a flame loops, and a loop you can see the period of stops
## looking like fire. PixelLab's is nine frames drawn as nine different moments,
## sparks and all, and at this rate the eye does not catch it coming round. What
## the drawing did that a sprite cannot is still drawn: the **light** it throws,
## which breathes on a beat of its own, so the two never come back into step.
##
## Four rows, each a moment of a fire's life: catching, burning, embers and out:
## a ring of blackened stones round the ash. The embers are drawn but not used:
## a fire burns one night, so it is never on its last of several.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn. Zero is not gone. A fire used to free itself on its last
## night, and the hearth you had built went with it; now it goes out and stays
## where you put it, a ring of stones that a little wood brings back.
##
## A fire is a place you made, and the stones are the part that took making. That
## is why lighting it again costs less than a new one: the ring is already there,
## and what has burned away is the wood.

## How far over its base its balloon ends, in pixels: above the stones, about
## where the flames would be.
const ASK_ABOVE := 34.0

## The fire, from PixelLab through `pixellab.py objects`: catching, burning and
## embers, nine frames each, and the cold hearth, one; all standing on their base
## `BASE` pixels down the cell.
const SHEET := preload("res://assets/campfire.png")
const CATCHING := 0
const BURNING := 1
const EMBERS := 2
const OUT := 3
const ROWS := 4
const FRAMES := 9
const FPS := 9.0
const BASE := 43.0

## The ring of stones, which is the part of the fire that is on the ground: its
## middle from the node, and its width, which is the whole frame. The opening
## shot reads both to land its painted fire on this one. `FOOTPRINT` is what
## blocks the way, from the node: the ring's back stones down to a little past its
## front ones, wider than it is deep like the ring seen from above. A box rather
## than a rock's disc, because a disc you meet off-centre slides you round it, and
## it has to reach past the front stones or your feet slip along them and your
## body walks through the flames.
const RING := Vector2(0.0, -13.0)
const WIDTH := 42.0
const FOOTPRINT := Rect2(-18.0, -22.0, 36.0, 26.0)

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

## The hearth in the clearing, `World.HEARTH`: it was burning before you woke
## and it never goes out, which is what makes it the middle of the place rather
## than one more camp. Set before adding the node to the tree.
var everlasting := false

var _time := 0.0
## The balloon over it.
var _balloon: Speech
## Its light at night, on only while it burns.
var _light: NightLight


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Already roaring: nobody saw it catch.
	if everlasting:
		_time = float(FRAMES) / FPS
	_balloon = Speech.new()
	_balloon.above = ASK_ABOVE
	add_child(_balloon)
	_light = NightLight.fire()
	_light.position = Vector2(0.0, -6.0)
	add_child(_light)


## Says something over itself, once: a row of pictograms.
func say(signs: Array) -> void:
	_balloon.say([signs])


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, ROWS)
	_glow(1.0 + sin(_time * 2.7) * 0.05)
	var row := BURNING
	var frame := int(_time * FPS)
	if frame < FRAMES:
		row = CATCHING
	draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, row) * size, size))


func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))
```
<!-- /código -->

- **`everlasting`** es la hoguera del claro (`World.HEARTH`): ya ardía antes de
  que despertaras, que es lo que la hace el centro del lugar y no un campamento
  más. Empieza ya en plena llama: nadie la vio prender. Cualquier otra hoguera
  empieza en el primer fotograma de prender y pasa a arder cuando se acaba.
- **La luz se dibuja**, en `_glow`: seis círculos naranjas cada vez más
  transparentes, que respiran a un ritmo propio (un seno), distinto del de las
  llamas, para que los dos no vuelvan a coincidir nunca y no se vea el bucle.
- **`FOOTPRINT`** es lo que corta el paso: una caja algo más ancha que honda,
  como el círculo visto desde arriba, que llega un poco por delante de las
  piedras de delante para que no se te cuelen los pies entre ellas y el cuerpo
  atraviese las llamas.
- **Habla.** En `_ready` se hace un `Speech` (el bocadillo de la lección 13),
  `_balloon`, que acaba `ASK_ABOVE` píxeles sobre su base, a la altura de las
  llamas; `say(signs)` dice una fila de pictogramas una vez. Un fuego que explica
  para qué sirve lo explica él, sobre sí mismo.
- `process_mode` es *Always* para que siga titilando detrás de los menús que
  pausan el juego.
- **De noche alumbra.** En `_ready` se cuelga un `NightLight` (abajo), `_light`,
  un poco por encima de la base. Sólo se ve mientras arde (`lit()`); de momento
  toda hoguera arde siempre, pero en la lección 25 se apagarán.

## La luz de la noche

La noche es el `CanvasModulate` del reloj (lección 6), que multiplica todo hacia
abajo. Un círculo naranja dibujado encima no devuelve el color: sólo pone una
mancha parda en una pantalla oscura. Lo único que devuelve el color es una luz de
verdad, un `PointLight2D`.

Crea `scripts/night_light.gd`. Es un `PointLight2D` con dos maneras de hacerse:
`fire()`, cálida, ancha y temblorosa, para las hogueras, y `aura()`, pequeña,
pálida y quieta, para él, lo justo para verse los pies. `_made` le pone de
textura un degradado radial (`GradientTexture2D` con `FILL_RADIAL`) del tamaño
del alcance. Su fuerza no se enciende ni se apaga: en `_process` sigue lo oscuro
que esté el tinte del reloj (`darkness`, a partir de la luminancia de
`Clock.tint`), así que a mediodía no es nada y a medianoche es toda, y no hace
falta avisarle de que cae la noche. `flicker` lo hace temblar con dos senos de
ritmos distintos.

<!-- código: scripts/night_light.gd -->
**`scripts/night_light.gd`**

```gdscript
class_name NightLight
extends PointLight2D

## Light that only shows in the dark: a fire's pool of it, and the faint aura
## round him so the ground at his feet is never quite black.
##
## A real `PointLight2D` rather than a circle drawn over the ground, because the
## night is the `Clock`'s `CanvasModulate` multiplying everything down, and only a
## light gets the colour back - a circle drawn on top would just be a brown
## smear on a dark screen. Its strength follows how dark the tint is
## (`darkness`), so it is nothing at noon and all of itself at midnight, and it
## needs no telling when night falls.

## How bright the tint has to be for there to be no light at all, and how much
## darker it has to get for the light to be full. Read off `Clock.PHASES`:
## sunset is still day, dusk is most of the way, night is all of it.
const DAY_ABOVE := 0.8
const NIGHT_SPAN := 0.4

## How much it trembles, for a fire: a fraction of its strength, at this pace.
const FLICKER_PACE := 9.0

var strength := 1.0
var flicker := 0.0
var _time := 0.0


## A fire's light: warm and wide, and it trembles.
static func fire() -> NightLight:
	return _made(120.0, Color(1.00, 0.62, 0.30), 0.8, 0.06)


## The aura round him: smaller, paler and steady - enough to see his feet by,
## nothing like a fire.
static func aura() -> NightLight:
	return _made(72.0, Color(0.95, 0.85, 0.70), 0.45, 0.0)


static func _made(reach: float, colour: Color, strength: float, flicker: float) -> NightLight:
	var light := NightLight.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.4, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = int(reach * 2.0)
	texture.height = int(reach * 2.0)
	light.texture = texture
	light.color = colour
	light.strength = strength
	light.flicker = flicker
	light.energy = 0.0
	return light


## How dark it is now, from nothing to full night.
static func darkness() -> float:
	return clampf((DAY_ABOVE - Clock.tint.get_luminance()) / NIGHT_SPAN, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	var tremble := 1.0 + flicker * (sin(_time * FLICKER_PACE) + sin(_time * FLICKER_PACE * 1.7)) * 0.5
	energy = strength * darkness() * tremble
```
<!-- /código -->

Los bocadillos (`scripts/speech.gd`) ya deshacen el tinte de la noche por su
cuenta; con la luz de una hoguera encima se quemarían a blanco. `light_mask = 0`
en su `_ready` hace que ninguna luz los toque.

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`** (cambios)

```gdscript
func _ready() -> void:
	# Over everything in the world, whatever the Y sort makes of the speaker.
	z_as_relative = false
	z_index = 100
	# Already undoing the night's tint; a fire's light on top would burn it white.
	light_mask = 0
	modulate.a = 0.0
```
<!-- /código -->

En `scripts/streamer.gd`, `fires` pregunta qué hogueras hay y `stream` levanta la
pared de cada una que cae dentro del cuadrado vivo (`add_fire_wall`); el
comentario de `taken` ya cuenta las hogueras.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
## Whether a cell has something of yours on it that no prop can share: a fire,
## a building.
var taken: Callable


var untouched: Callable
## Every fire there is.
var fires: Callable


## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop and
## animal.
func stream(live: Rect2i) -> void:
	for cell: Vector2i in props.keys():
		if not live.has_point(cell):
			props[cell].queue_free()
			props.erase(cell)
	for home: Vector2i in critters.keys():
		if not live.has_point(home):
			critters[home].queue_free()
			critters.erase(home)
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
	trunks.clear()

	var homes := []
	var now := clock.now()
	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			var cell := Vector2i(x, y)
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var inside := x < live.end.x
			var solid: bool = inside and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)
			if not inside:
				continue
			if not props.has(cell) and not taken.call(cell):
				var kind: int = kind_at.call(cell)
				if kind != Harvestable.GONE:
					_add_prop(cell, kind)
			if not critters.has(cell):
				var animal := World.critter_at(cell)
				if animal != Critter.NONE \
						and now - fled.get(cell, -Critter.HIDES) >= Critter.HIDES \
						and untouched.call(cell):
					homes.append([cell, animal])

	# Animals after props, because a squirrel's tree may be further down the
	# square than its home.
	for home: Array in homes:
		_add_critter(home[0], home[1])
	for cell: Vector2i in props:
		_add_trunk(cell)
	# Fires too, lit or cold: a ring of stones is something you walk round.
	for fire: Campfire in fires.call():
		if live.has_point(fire.cell):
			add_fire_wall(fire)
	entities.move_child(player, -1)


func retrunk(cell: Vector2i) -> void:
	...


## A fire's ring of stones, which blocks the way from the moment it is laid.
func add_fire_wall(fire: Campfire) -> void:
	walls.add_child(Grid.box(Rect2(fire.position + Campfire.FOOTPRINT.position,
		Campfire.FOOTPRINT.size)))
```
<!-- /código -->

## Fundido a negro

En `scenes/hud.tscn`, añade al final, como hijo de `HUD`, un **`ColorRect`**
llamado **`Fade`** con *Anchors Preset* `Full Rect`, *Mouse → Filter* `Ignore` y
color negro totalmente transparente `(0, 0, 0, 0)`. Al ir el último, tapa todo
lo demás.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=10 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)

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
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
layout_mode = 2
texture = SubResource("AtlasTexture_bag")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 30)
layout_mode = 2
script = ExtResource("5_energy")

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

`blink()` en `scripts/hud.gd` lo lleva a negro en `BLINK` segundos y vuelve.
Sólo la bajada se espera (`await`): quien duerme se despierta con la pantalla a
oscuras, y la noche cae como un corte y no como un salto. La vuelta no se
espera; el mundo ya es la mañana siguiente y no hay por qué hacerte esperar para
andar por él.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

const GAIN := Color(2.0, 1.8, 0.6)


@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _fade: ColorRect = $Fade


func show_day(day: int) -> void:
	...


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)
```
<!-- /código -->

## Un pensamiento y lo que dice el fuego

Dos filas nuevas en `HINTS` de `scripts/thought.gd`: `cansado` (cansado, flecha,
fuego, más, sueño) y `junto_al_fuego` (fuego, más, sueño, flecha, lleno). El último dibujo es
un rayo dentro de una barra llena: no «algo de energía», sino toda.

`cansado` trae además una columna `says`, la misma idea en palabras, como las
filas de la lección anterior. Todavía nadie la lee: se piensa en dibujos. En la
lección 19 él aprenderá a decir en voz alta las filas que la tienen.

`cansado` se piensa, como todo lo de la lección anterior. `junto_al_fuego` no:
lo dice la hoguera en su bocadillo, porque para qué sirve un fuego es cosa del
fuego, no algo que él note. Pero tiene que seguir diciéndose una sola vez en toda
la partida, y es `thought.gd` quien lleva esa cuenta. Por eso llega `learn(id)`:
apunta la línea como sabida sin pensarla, y devuelve sus pictogramas si era nueva
o una lista vacía si no. Quien la dice es otro; la cuenta sigue en un solo sitio
y se guarda con las demás.

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"]},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"]},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"]},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},
}


func think(id: StringName) -> bool:
	...


## Marks a line as known without thinking it, for one said by something else - a
## fire saying what it is for, over itself. Returns its pictograms if it was
## news and nothing if not, so it is still said once ever and saved with the rest.
func learn(id: StringName) -> Array:
	if _said.has(id) or not HINTS.has(id):
		return []
	_said[id] = true
	return HINTS[id]["draws"]
```
<!-- /código -->

## Las hogueras en main.gd

Los cambios de `scripts/main.gd` van en tres tandas. En la primera, `_ready` le
cuelga al jugador su luz (`NightLight.aura()`) y pone
la hoguera del claro con `_place_fire(World.HEARTH)` antes que la casa, partida
guardada o no: es parte del lugar, no algo que hayas hecho tú. `_fires` es casilla
→ hoguera, y como la casa, una casilla con fuego no da objetos ni animales.
`_place_fire` la crea, aparta las flores y, si el `Streamer` ya ha empezado, le
pone la pared al momento.

En `_process` está `junto_al_fuego`. `_left_fire` se pone a cierto en cuanto no
tienes ninguna hoguera a menos de `FIRE_ASKS` píxeles; cuando vuelves a una,
`_thought.learn` dice si la línea es nueva, y si lo es, esa hoguera (`beside`) la
dice con `say`. Despiertas junto a la hoguera, así que el momento
de entender para qué sirve un fuego es volver a él, no abrir los ojos.

<!-- código: scripts/main.gd FIRE_ASKS _left_fire _fires _ready _process _place_fire -->
**`scripts/main.gd`** (cambios)

```gdscript
const MAX_ENERGY := 200

## How close to a fire you are by it, in pixels: near enough for a cold one to
## ask you for its wood, and for a burning one to be the one you came back to.
const FIRE_ASKS := 80.0


var _site: House = null
## Whether he has been away from every burning fire since the game began: he
## wakes beside the hearth, and coming back to a fire is the moment to think
## what it is for - not the moment he opens his eyes.
var _left_fire := false
var _fires := {}  # Vector2i -> Campfire


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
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
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.wire = _wire_prop
	add_child(_streamer)
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	# A burning fire, the first time you come back to one, says over itself what
	# a night beside it is worth - the fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		if fire.position.distance_to(_player.position) < FIRE_ASKS:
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
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _tired() -> bool:
	...


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## A fire on the ground at a cell, burning. Shared by lighting one and by loading
## a game that had one.
func _place_fire(cell: Vector2i) -> Campfire:
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.everlasting = cell == World.HEARTH
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_ground.cover([cell])
	# Its stones block the way from now, not from the next time the square is
	# streamed. Before the first stream there are no walls to add it to.
	if _chunk != NOWHERE:
		_streamer.add_fire_wall(fire)
	return fire
```
<!-- /código -->

`_spend` es el único sitio por donde sale energía, y por eso es el único que
puede darse cuenta de que se ha acabado: ahí se piensa `cansado`.

<!-- código: scripts/main.gd _spend -->
**`scripts/main.gd`** (cambios)

```gdscript
func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	# The one place energy leaves is the one place that can notice you are spent.
	if _tired():
		_thought.think(&"cansado")
```
<!-- /código -->

## Dormir

Dormir no tiene tecla propia: es la de acción, `gather` (**E**). `_intent` gana
una pregunta al final: si no hay nada que trabajar delante y hay un fuego al lado
(`_fire_near`), la palabra es «Dormir» y la tecla llama a `_sleep`. Como todo lo
demás que hace la tecla va antes, junto a un arbusto o un árbol la tecla sigue
trabajándolos; sólo con las manos libres de tarea te tumbas.
Un fuego cuenta si está a una casilla como mucho (`FIRE_REACH`: `_fire_near` mira
las casillas de `_around`).

`_sleep` es la única regla de la noche: el tiempo ya no devuelve la energía, ni
tumbarse en el suelo pelado. Vuelve a comprobar el fuego y hace parpadear la barra
de energía si no lo hay; desde la tecla de acción eso no pasa, porque sólo se llama
con un fuego al lado, pero así la regla está entera en un sitio. Con fuego:

1. Hace la acción `REST`, que se tumba, se acomoda y se duerme, y se queda en el
   último fotograma (`holds` en la tabla de acciones). `_resting` impide tumbarse
   dos veces mientras tanto.
2. Al llegar `action_hit`, que en esta acción es el final, funde a negro. La
   pantalla se va cuando ya está dormido, no al pulsar la tecla, que parecía un
   salto.
3. Con la pantalla negra, el reloj salta al amanecer (`skip_to_dawn`) y la
   energía se llena entera. Cualquier fuego da una noche entera, al raso o en
   casa. Hubo un tiempo en que al raso sólo devolvía un 60 %, y era una regla que
   sólo se aprendía perdiendo contra ella: parecía que el juego te escatimaba
   algo. Lo que da el techo es otra cosa, un fuego que no hay que cargar.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
const TIRED_BELOW := EnergyBar.WARN

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1
```

**`scripts/main.gd`** (cambios)

```gdscript
var _resting := false
var _building := false


func _carries_any(wanted: Dictionary) -> bool:
	...


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	return []


func _place_fire(cell: Vector2i) -> Campfire:
	...


## The fire you could lie down beside, or null. A cold hearth is not one.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire:
			return fire
	return null


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## and it burns one of its nights for the trouble. Any fire gives a whole night's
## sleep, out in the open or on your own hearth: it used to be most of one in the
## open, and a rule you could only learn by losing to it was a rule that read as
## the game short-changing you. What the roof gives now is a fire that never has
## to be carried.
func _sleep() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


func _site_at_hand() -> House:
	...
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Junto a ti arde la hoguera del claro, con su luz respirando.
Espera a que anochezca: la hoguera ilumina el suelo a su alrededor, y alrededor
de él hay un poco de luz que le sigue. Pulsa
**E** lejos de ella, sin nada delante: no pasa nada.

Trabaja hasta cansarte: cuando la barra se pone roja, piensa cansado, flecha,
fuego, más, sueño. Vuelve a la hoguera; al acercarte, la hoguera dice en un bocadillo sobre
las llamas fuego, más, sueño, flecha, lleno. Aléjate y vuelve: ya no lo repite. Pulsa **E** a su lado: se tumba, se duerme,
la pantalla se funde a negro y vuelve en el amanecer del día siguiente, con la barra llena. Duerme otra
noche y otra: la hoguera del claro sigue ardiendo igual.
