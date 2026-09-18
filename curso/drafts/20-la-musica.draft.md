# 20. La música de cada sitio

Diecinueve lecciones y el juego no hace ningún ruido. Esta le pone música: una
pieza en el menú y **cuatro camas de ambiente** que cambian según dónde estés, con
un fundido cruzado al pasar de una zona a otra.

Es una lección corta y casi toda es una decisión de diseño, no de código.

## Cinco piezas para trece zonas

La tentación es una pieza por zona. Trece piezas son un disco, no un juego: te
costarían trece encargos, veintitantos megas y, sobre todo, **no las oirías** —
cruzas de la cantera a las cumbres en diez segundos.

Las zonas se agrupan por **a qué suenan**, que es más grueso que lo que son:

| Cama | Zonas | A qué suena |
| --- | --- | --- |
| `llanura` | llanada, marisma, vado | Pastoral, abierta, sin prisa |
| `bosque` | bosque, ciénaga, fronda | Cerrada, oscura, atenta |
| `piedra` | cantera, cumbres, páramo | Fría, vacía, dura |
| `agua` | playa, río, mar, poza | Aireada, amplia, salitre |

La cantera, las cumbres y el páramo son sitios distintos y son **el mismo tipo de
vacío**. Eso es lo que justifica la agrupación, y no el ahorro.

Y como todo lo demás de una zona, cuál le toca es una columna:

```gdscript
	CANTERA: {
		"name": "la cantera", "ground": ROCK, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 20, Harvestable.STONE: 12},
		"music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"thought": "La cantera. Piedra a la vista por todas partes.",
	},
```

Una zona que añadas trae música por el hecho de ser una fila. Es la cuarta vez que
pasa lo mismo en este curso — el tile, la dispersión, el color del mapa y ahora el
sonido — y es exactamente el motivo de que todo esté en tablas.

## Dónde van los ficheros

La música **no se procesa**: Godot importa `.mp3` y `.ogg` tal cual, así que, a
diferencia del arte, no hay un `audio_src/` con un script que lo convierta. Los
cinco ficheros van directos a `assets/audio/`:

```
assets/audio/menu.mp3
assets/audio/llanura.mp3
assets/audio/bosque.mp3
assets/audio/piedra.mp3
assets/audio/agua.mp3
```

El apéndice cuenta con qué se generaron y con qué prompts.

## Dos reproductores, no uno

Crea `scripts/jukebox.gd`. Toda la maquinaria es esta decisión:

```gdscript
	var going := _players[_live]
	_live = 1 - _live
	var coming := _players[_live]
```

Con **un** reproductor, cambiar de pista corta la música en seco justo en la
frontera. Y una frontera aquí no es una línea: es un difuminado de dos casillas
(lección 15), así que andando por el borde del bosque oirías la música saltar
adelante y atrás varias veces. Con dos, la que se va baja mientras la que viene
sube, y cruzar una frontera suena a llegar a algún sitio.

El fundido es **largo a propósito**:

```gdscript
const FADE := 2.2
```

A medio segundo se nota la maquinaria; a dos segundos se nota el lugar. Esto es
ambiente, no un efecto de aviso.

Tres detalles que parecen menores y no lo son:

**`process_mode = ALWAYS`**, en el nodo y en los dos reproductores. El taller y el
mapa pausan el árbol, y una pausa que además apaga la música suena a que el juego
se ha colgado.

**Parar de verdad al terminar el fundido.** Godot no tiene «silencio» por debajo de
apagar el reproductor, así que la pista que sale baja hasta -40 dB y **entonces**
se para. Un reproductor a -40 dB sigue decodificando un mp3 para nadie.

**`LEVEL` a -14 dB.** La música generada llega masterizada a tope, y esto tiene que
ir por debajo de todo lo demás y no por encima.

<<<scripts/jukebox.gd>>>

## Pedirla en cada paso

En `main.gd`, una línea donde ya se miraba en qué casilla estás:

```gdscript
	_jukebox.play(World.ZONES[World.zone_at(cell)]["music"])
```

Sin comprobar si ha cambiado. `play` ya ignora que le pidan lo que está sonando, y
**una de las dos partes tiene que hacer esa comprobación**: que la haga la que sabe
lo que suena, y así quien llama no tiene que acordarse de nada.

En el editor hace falta el nodo. En `scenes/main.tscn`, con `Main` seleccionado,
añade un hijo `Node` llamado `Jukebox`, ponlo el primero de todos y dale el script
`scripts/jukebox.gd`. Lo mismo en `scenes/menu.tscn`, y ahí `menu.gd` pide la suya
al arrancar.

Dos instancias y **no un autoload**, que es lo primero que se le ocurre a
cualquiera. Las dos escenas quieren música distinta y ninguna sobrevive a la otra:
al cambiar de escena, la del menú se libera con todo lo demás y la del campo
arranca su propio fundido desde el silencio. Un autoload existiría para compartir
algo que no se comparte.

Por eso `_on_play_pressed` tampoco funde nada al salir del menú: un fundido ahí
solo retrasaría el corte dos segundos y luego cortaría igual.

## Compruébalo

Pulsa F5.

1. En el menú suena su pieza.
2. Dale a Jugar: empieza otra, la de la llanura, subiendo desde el silencio.
3. Anda hacia el norte y cruza el vado al bosque: a mitad de camino la llanura se
   va y el bosque entra por debajo. No hay ningún corte.
4. Sigue hasta la cantera: cambia otra vez.
5. Vete al este hasta las cumbres: **no** cambia, porque comparten cama. Es a
   propósito.
6. Abre el taller con `I` o el mapa con `M`: la música sigue.
7. Vuelve al menú con `Esc`: la del menú otra vez.

## Ficheros al terminar

<<<@world_v3.gd as scripts/world.gd>>>

<<<scripts/jukebox.gd>>>

<<<scripts/menu.gd>>>

<<<@main_v6.gd as scripts/main.gd>>>

<<<scenes/menu.tscn>>>

<<<@main_v4.tscn as scenes/main.tscn>>>

## Y ahora qué

Hay música pero el mundo sigue mudo: el hacha no hace ruido al morder el tronco y
el sedal entra en el agua en silencio. Eso son los efectos, y es un problema
distinto — no una cama que se cruza con otra, sino un sonido que tiene que sonar
**en el fotograma exacto** en que las manos llegan.
