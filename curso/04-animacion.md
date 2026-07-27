# 4. El ciclo de andar

`player_walk.png` son ocho fotogramas de un paso. Ya le dijimos al `Sprite2D`
que la partiera en ocho con `Hframes = 8`; ahora solo hay que ir cambiando
cuál se dibuja.

Godot tiene nodos dedicados a esto (`AnimatedSprite2D`, `AnimationPlayer`), pero
para un ciclo de ocho fotogramas son más máquina de la que hace falta. Cambiar
un número es suficiente, y de paso se ve exactamente qué está pasando.

## El código

Toda la lección cabe en `player.gd`. Añade arriba:

```gdscript
## Walk cycle frames per second.
@export var walk_fps := 12.0

@onready var _sprite: Sprite2D = $Sprite2D

var _walk_time := 0.0
```

Y al final de `_physics_process`:

```gdscript
	if not is_zero_approx(input.x):
		_sprite.flip_h = input.x < 0.0

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_sprite.frame = 0
	else:
		_walk_time += delta * walk_fps
		_sprite.frame = int(_walk_time) % _sprite.hframes
```

Fíjate en que la firma cambia: donde ponía `_delta` ahora pone `delta`. El guion
bajo delante es la forma de decirle a Godot «recibo este parámetro pero no lo
uso»; ahora sí lo usamos.

## Qué hace cada parte

**`flip_h`** voltea el sprite horizontalmente. Solo tenemos al cavernícola
mirando a la derecha; para ir a la izquierda se refleja. Con eso, un dibujo vale
para las dos direcciones.

**La condición `if not is_zero_approx(input.x)`** es importante: solo cambiamos
la dirección si te estás moviendo *en horizontal*. Sin ella, al soltar las
teclas `input.x` valdría 0, `0 < 0` sería falso, y el personaje daría un
respingo mirando a la derecha cada vez que paras.

`is_zero_approx` en vez de `== 0.0` porque son decimales, y comparar decimales
por igualdad exacta es pedir problemas.

**El acumulador `_walk_time`.** Sumamos `delta * walk_fps` en cada tick. Como
`delta` son segundos, al cabo de un segundo llevamos sumado `walk_fps`. Así el
número entero de `_walk_time` avanza 8 veces por segundo, y ese entero es el
fotograma.

**El `%`** hace que vuelva a empezar: 0, 1, 2, 3, 0, 1, 2, 3... Usamos
`_sprite.hframes` en vez de escribir `8` para que si algún día cambias la hoja
de sprites por una de seis fotogramas, esto siga funcionando.

**Parado vuelve al fotograma 0** y reinicia el contador, así el ciclo siempre
arranca desde la misma pose al echar a andar.

## Compruébalo

Pulsa **F5**. El cavernícola mueve las piernas al andar, se para en seco al
soltar y mira a la izquierda cuando vas hacia allá.

Si te parece que corre demasiado, cambia `walk_fps` en el *Inspector* sin tocar
el código: para eso pusimos `@export`.

## Ficheros al terminar

**`scripts/player.gd`**

```gdscript
extends CharacterBody2D

## Pixels per second.
@export var speed := 120.0
## Walk cycle frames per second.
@export var walk_fps := 12.0

@onready var _sprite: Sprite2D = $Sprite2D

var _walk_time := 0.0


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	velocity = input * speed
	move_and_slide()

	if not is_zero_approx(input.x):
		_sprite.flip_h = input.x < 0.0

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_sprite.frame = 0
	else:
		_walk_time += delta * walk_fps
		_sprite.frame = int(_walk_time) % _sprite.hframes
```
