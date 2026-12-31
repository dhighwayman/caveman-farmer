# 72. Las flores se apartan

Desde la lección 7 las flores se mecen con la brisa: una ráfaga cada pocos
segundos que cruza el prado de oeste a este. Pero cuando él las pisa, siguen
quietas, como si no estuviera. En esta lección, cada pisada (suya o de un
vecino) inclina las flores que tiene cerca hacia donde va quien pasa, y
vuelven a su sitio con un par de vaivenes.

## Inclinar, no cambiar de fotograma

Los fotogramas de `decor.png` son la flor meciéndose con el viento, y el
viento sopla a todas igual. Una pierna empuja cada flor por su lado, así que
aquí no se usan los fotogramas: se usa el `skew` del `Sprite2D`. El `skew`
tuerce el dibujo alrededor de su origen, y el origen de cada flor es su base
(así se ordena en Y), de modo que la flor se dobla por el pie, como un tallo.

El vaivén es un seno que se apaga:

```
inclinación = BRUSH_LEAN * lado * sin(t * TAU * BRUSH_SWINGS) * (1 - t)²
```

con `t` de 0 a 1 a lo largo de `BRUSH_FOR` segundos: empieza derecha, se
inclina hacia `lado`, pasa al otro lado más flojo y se queda quieta.

## Hacia dónde

La primera idea fue inclinarla *lejos del pie*. Pero el pie cae ya pasada la
flor que atravesaba, y todas caían hacia atrás, contra la marcha. Ahora `Ground`
recuerda dónde cayó el último pie de cada caminante (`_strides`, por su
`get_instance_id()`); de ese pie a este va la marcha, y hacia ahí se inclinan.
Si alguien anda en vertical, cada casilla elige lado con `World.roll`, para que
una fila de flores no caiga entera hacia el mismo sitio.

## Quién avisa

`main.gd` ya tenía un sitio por el que pasan todas las pisadas, las suyas y
las de los vecinos: `_footprint`, que deja la huella. Ahí mismo se llama a
`Ground.brush`. Sus pasos caen más o menos a una casilla de distancia, y
`BRUSH_REACH` (16 píxeles alrededor del pie, en las nueve casillas de su
alrededor) basta para que un paseo por el prado lo vaya abriendo entero.

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
var _blooms := {}
## Cell -> `[seconds since, side]` for a flower someone has just walked
## through: it leans the way they were going (`side`, -1 west, 1 east), swings
## back past upright and settles. A lean, not the breeze's frames, because the
## wind blows every flower the same way and a leg pushes each one its own.
var _brushed := {}
## Walker's instance id -> where their last foot came down: the way from that
## one to this one is the way they are going. Away from the foot was the first
## try, and since a foot lands past the flower it was going through, every
## flower fell back against the walk.
var _strides := {}
## How near a foot a flower has to be to be pushed, in pixels; how long it takes
## to settle, in seconds; how far it leans at most (the sprite's skew, which
## bends it at its base); and how many swings it makes before it is still.
const BRUSH_REACH := 16.0
const BRUSH_FOR := 1.0
const BRUSH_LEAN := 0.6
const BRUSH_SWINGS := 1.5


func _process(delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		_show_flowers()
		if _tiles.size() > KEEP:
			_forget_far()
	_breeze(delta)
	_sway_back(delta)


func _breeze(delta: float) -> void:
	...


## `walker`'s foot has come down at `at`: every flower within `BRUSH_REACH` of
## it is pushed over the way they are going. Called on footfalls, his and the
## villagers', which come about a cell apart, so a walk through a meadow parts
## it all the way.
func brush(walker: Node2D, at: Vector2) -> void:
	var id := walker.get_instance_id()
	var going: float = at.x - _strides.get(id, at).x
	# Nobody is forgotten when they go, so the list is let go of now and then;
	# losing it only costs the next step its direction.
	if _strides.size() > 64:
		_strides.clear()
	_strides[id] = at
	var middle := Grid.world_to_cell(at)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cell := middle + Vector2i(dx, dy)
			var bloom: Sprite2D = _blooms.get(cell)
			if not bloom or bloom.position.distance_to(at) > BRUSH_REACH:
				continue
			# Walking straight up or down the screen, it falls whichever way the
			# cell says, so a row of them does not all go over the same side.
			var side := signf(going) if absf(going) >= 4.0 else float(World.roll(cell, 4241) % 2 * 2 - 1)
			_brushed[cell] = [0.0, side]


## Each pushed flower a frame further through its swing back, and let go once
## it is upright and still, or no longer in view.
func _sway_back(delta: float) -> void:
	for cell: Vector2i in _brushed.keys():
		var bloom: Sprite2D = _blooms.get(cell)
		var swing: Array = _brushed[cell]
		swing[0] += delta
		var through: float = swing[0] / BRUSH_FOR
		if not bloom or through >= 1.0:
			if bloom:
				bloom.skew = 0.0
			_brushed.erase(cell)
			continue
		bloom.skew = BRUSH_LEAN * swing[1] \
			* sin(through * TAU * BRUSH_SWINGS) * (1.0 - through) * (1.0 - through)
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## A footprint where someone has just put a foot down, unless it is on planks,
## and the flowers round it pushed aside.
func _footprint(walker: Node2D) -> void:
	_ground.brush(walker, walker.position)
	var cell := Grid.world_to_cell(walker.position)
	if not _decks.has(cell):
		_tracks.press(walker, World.print_of(cell))
```
<!-- /código -->

## Pruébalo

Pulsa F5 y cruza un prado de flores: se inclinan hacia donde vas y vuelven
balanceándose cuando ya has pasado. Quédate cerca de un vecino que vuelva a
casa por la hierba: las que pisa él también se apartan.
