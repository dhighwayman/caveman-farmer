# 23. Los efectos de sonido

Hay música desde la lección 20, pero el hacha muerde el tronco en silencio. Esta
lección pone quince ruidos, y la mayor parte del trabajo **no está en el juego**:
está en una herramienta que arregla lo que un generador de sonido devuelve mal
siempre de la misma manera.

## Lo que llega, y lo que hay que hacerle

Los quince se pidieron a un servicio de texto a sonido. Llegan con tres problemas,
y los tres son sistemáticos:

**Vienen acolchados.** Pides «un paso» y te dan un fichero de dos segundos con una
décima de paso dentro y silencio a los lados. En un juego ese silencio **es
latencia**: el golpe tiene que sonar en el fotograma en que llegan las manos, y un
clip que empieza 200 ms dentro suena 200 ms tarde haga lo que haga el código.

**Vienen a volúmenes dispares.** Dos clips del mismo servicio, de la misma sesión,
pueden llevarse 12 dB sin que nada en la descripción lo explique.

**Y vienen en estéreo**, que en un campo 2D sin paneo es el mismo sonido dos veces
y el doble de bytes.

Crea `tools/import_audio.py`. Decodifica con `afconvert`, que viene con macOS —el
mismo trato que el proyecto ya hace al pedirte `brew install godot`—, y todo lo
demás es el módulo `wave` de la biblioteca estándar.

### Recortar

```python
    peak = max(abs(s) for s in samples) or 1
    floor = max(int(peak * SILENCE), NOISE_FLOOR)
```

El umbral va **relativo al pico del propio clip**, no absoluto: un clip flojo tiene
el ruido de fondo flojo, y un umbral fijo o te deja el siseo en los fuertes o te
come la cola de los suaves. Y debajo lleva un suelo, para el clip que es *todo*
ruido, donde el 2% del pico sigue siendo ruido.

Se guardan unos milisegundos a cada lado: pocos delante, porque la primera muestra
de un golpe no es la más fuerte y afeitarla le quita el ataque; y más detrás,
porque una cola cortada en el umbral **suena cortada**.

### El clic

```python
    span = min(rate * FADE_MS // 1000, len(samples))
```

Todo corte acaba en la muestra que haya ahí, y una onda que se para en un valor
distinto de cero es un **clic**. Es el artefacto que más destaca de todos: por
encima de la música, por encima de todo. Seis milisegundos de bajada a cero y no
existe.

### «Un paso» son tres pasos

Esta no se ve venir. Pedir «one footstep on grass» devuelve dos o tres pasos, y
recortarle el silencio de los lados te deja un clip que hace *crunch crunch* cada
vez que el cavernícola da **un** paso.

```python
ONE_SHOT = {"paso_hierba", "paso_arena", "paso_piedra"}
```

Y cortarlo no es coger desde el principio hasta el primer hueco, porque dos de los
tres tienen el paso más fuerte el segundo, y uno empieza con medio segundo de
ruido de fondo que está por encima del umbral de silencio. Se ancla **en el pico**
y se crece hacia los dos lados:

```python
    peak = max(range(len(samples)), key=lambda i: abs(samples[i]))
```

Solo los pasos. `craftear` y `construir` son varios ruidos a propósito —atar un
cordel no es un sonido— y cortarlos a uno dejaría un golpe donde había un trabajo.

### Normalizar, y por qué

Todos los clips salen al mismo pico, −3 dBFS. No a cero: un clip al tope distorsiona
en cuanto suenan dos a la vez.

Y esto es lo que hace que la tabla del juego sirva para algo. **Con todos los
ficheros al mismo pico, la única cosa que decide el equilibrio es la columna `db`
de `Sound.CLIPS`**, y hay un sitio donde cambiarlo. Lo contrario —dejar los
volúmenes como llegaron— reparte esa decisión entre quince ficheros que no puedes
leer.

Lo alto que suena un fichero contra el máximo es una propiedad del fichero. Lo alto
que suena un sonido contra los demás es una decisión del juego.

**`tools/import_audio.py`**

```python
#!/usr/bin/env python3
"""Turns generated sound effects in audio_src/ into game-ready clips in assets/.

The counterpart to import_art.py, and much smaller, because a generated mp3 is
already sound in a way a generated png is not already a sprite. Three things do
need doing, and all three are things a text-to-sound service gets wrong the same
way every time:

**They arrive padded.** Ask for a footstep and you get a two-second file with a
tenth of a second of footstep in it and silence either side. In a game that
silence is latency: the sound has to land on the frame the hands do, and a clip
that starts 200 ms in lands 200 ms late whatever the code does.

**They arrive at wildly different levels.** Two clips from the same service, same
session, can be 12 dB apart for no reason you can hear in the description. So
every clip is normalised to the same peak here, and how loud a *sound* should be
is decided in `sound.gd`, where the rest of the game's balance lives. Loudness
relative to other sounds is a game decision; loudness relative to full scale is a
file property.

**They arrive in stereo.** The game is a flat 2D field with no panning, so the
two channels are the same sound twice and half the bytes.

Decoding is `afconvert`, which comes with macOS - the same trade the project
already makes by telling you to `brew install godot`. Everything after that is
the standard library's `wave` module.

    python3 tools/import_audio.py            # every sound in audio_src/
    python3 tools/import_audio.py talar      # just one, by its game name
"""

import os
import struct
import subprocess
import sys
import tempfile
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "audio_src")
TARGET = os.path.join(ROOT, "assets", "audio", "sfx")

## What each generated file is called here. The services name their downloads
## after the first few words of the prompt, so the key is that prefix and the
## value is what the game calls it. A table, so a sound you add is a line here
## and a line in `Sound.CLIPS`.
SOUNDS = {
    "stone_axe_biting": "talar",
    "stone_pick_striking": "picar",
    "bare_fist_hitting": "golpe",
    "picking_up_a_piece": "recoger",
    "hand_pressing_a_seed": "sembrar",
    "fishing_line_whippin": "lanzar",
    "a_fish_tugging_a_lin": "pica",
    "a_small_campfire_cat": "hoguera",
    "lashing_a_stone_head": "craftear",
    "stacking_heavy_logs": "construir",
    "a_short_dry_wooden_c": "negar",
    "a_single_soft_low_wo": "pensar",
    "one_footstep_on_gras": "paso_hierba",
    "one_footstep_on_sand": "paso_arena",
    "one_footstep_on_loos": "paso_piedra",
}

## What counts as silence, as a fraction of the clip's own peak, and never less
## than this many counts of a 16-bit scale.
##
## Relative to the peak rather than absolute, because a quiet clip has a quiet
## noise floor and an absolute threshold would either keep the hiss on the loud
## ones or eat the tail of the soft ones. The floor under it is for a clip that
## is *all* noise, where two percent of the peak is still noise.
SILENCE = 0.02
NOISE_FLOOR = 220

## How much of the silence to keep, in milliseconds. A few at the front so the
## attack is not shaved - the first sample of a struck sound is not the loudest
## one - and more at the back, because a tail cut at the threshold sounds cut.
KEEP_BEFORE = 8
KEEP_AFTER = 60

## Clips that came back with more than one of the thing in them.
##
## "One footstep on grass" reliably returns two or three footsteps, and trimming
## the silence off the ends of that leaves you with a clip that goes *crunch
## crunch* every time the caveman takes one step. These get cut down to the single
## loudest event in them.
##
## It is only the footsteps. `craftear` and `construir` are several noises on
## purpose - lashing a cord is not one sound - and cutting them to one would leave
## a knock where a job was.
ONE_SHOT = {"paso_hierba", "paso_arena", "paso_piedra"}

## Finding that one event: how loud a sample has to be, as a fraction of the
## peak, to count as the attack rather than the run-up to it, and how long a quiet
## stretch has to be to count as the event being over.
ONSET = 0.15
GAP_MS = 110

## How long the fade out at the very end is. Ending on a non-zero sample is a
## click, and a click is the one artefact that stands out over everything.
FADE_MS = 6

## Where every clip's peak ends up, in dB below full scale. Not zero: a clip
## normalised to the very top distorts the moment two of them play at once.
PEAK_DB = -3.0


def decode(path):
    """mp3 (or anything else CoreAudio reads) -> (rate, mono samples)."""
    handle, temp = tempfile.mkstemp(suffix=".wav")
    os.close(handle)
    subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16", path, temp],
                   check=True, capture_output=True)
    with wave.open(temp) as clip:
        rate = clip.getframerate()
        channels = clip.getnchannels()
        raw = clip.readframes(clip.getnframes())
    os.unlink(temp)

    samples = list(struct.unpack("<%dh" % (len(raw) // 2), raw))
    if channels == 1:
        return rate, samples
    # Averaged rather than one channel taken: the two are near enough the same
    # sound that dropping one would throw away half of a stereo-widened tail.
    return rate, [(samples[i] + samples[i + 1]) // 2
                  for i in range(0, len(samples) - 1, 2)]


def trim(samples, rate):
    """Cuts the padding off both ends and fades the last few milliseconds."""
    peak = max(abs(s) for s in samples) or 1
    floor = max(int(peak * SILENCE), NOISE_FLOOR)

    first = next((i for i, s in enumerate(samples) if abs(s) > floor), 0)
    last = len(samples) - 1
    while last > first and abs(samples[last]) <= floor:
        last -= 1

    first = max(0, first - rate * KEEP_BEFORE // 1000)
    last = min(len(samples) - 1, last + rate * KEEP_AFTER // 1000)
    cut = samples[first:last + 1]

    return fade(cut, rate)


def fade(samples, rate):
    """Ramps the last few milliseconds down to nothing.

    Every cut this file makes ends on whatever sample happened to be there, and a
    waveform that stops at a non-zero value is a click - which is the one artefact
    that stands out over absolutely everything else in a game.
    """
    span = min(rate * FADE_MS // 1000, len(samples))
    for i in range(span):
        at = len(samples) - span + i
        samples[at] = int(samples[at] * (1.0 - (i + 1) / span))
    return samples


def one_event(samples, rate):
    """Cuts a clip down to the single loudest thing in it.

    Anchored on the peak and grown outwards, rather than taken from the start.
    Two of the three footsteps have their loudest step second, and one of them
    opens with half a second of floor noise above the silence threshold - so
    "from the beginning to the first gap" would have returned the noise.
    """
    peak = max(range(len(samples)), key=lambda i: abs(samples[i]))
    level = abs(samples[peak])
    onset = level * ONSET
    floor = max(int(level * SILENCE), NOISE_FLOOR)

    first = peak
    while first > 0 and abs(samples[first - 1]) > onset:
        first -= 1

    gap = rate * GAP_MS // 1000
    last = peak
    quiet = 0
    while last < len(samples) - 1 and quiet < gap:
        last += 1
        quiet = quiet + 1 if abs(samples[last]) <= floor else 0

    first = max(0, first - rate * KEEP_BEFORE // 1000)
    return samples[first:last + 1]


def normalise(samples):
    peak = max(abs(s) for s in samples) or 1
    gain = (32767 * (10.0 ** (PEAK_DB / 20.0))) / peak
    return [max(-32768, min(32767, int(round(s * gain)))) for s in samples]


def write(name, rate, samples):
    os.makedirs(TARGET, exist_ok=True)
    path = os.path.join(TARGET, name + ".wav")
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(rate)
        out.writeframes(struct.pack("<%dh" % len(samples), *samples))
    return path


def main():
    wanted = sys.argv[1:]
    found = {}
    for entry in sorted(os.listdir(SOURCE)):
        for prefix, name in SOUNDS.items():
            if entry.startswith(prefix):
                found[name] = os.path.join(SOURCE, entry)

    missing = set(SOUNDS.values()) - set(found)
    if missing and not wanted:
        print("no source for: %s" % ", ".join(sorted(missing)))

    for name in sorted(found):
        if wanted and name not in wanted:
            continue
        rate, samples = decode(found[name])
        was = len(samples) / rate
        samples = trim(samples, rate)
        if name in ONE_SHOT:
            samples = fade(one_event(samples, rate), rate)
        samples = normalise(samples)
        path = write(name, rate, samples)
        print("%-12s %.2f s -> %.2f s   %s"
              % (name, was, len(samples) / rate, os.path.relpath(path, ROOT)))


if __name__ == "__main__":
    main()
```

## El lado del juego

Crea `scripts/sound.gd`. Es corto porque el trabajo ya está hecho:

```gdscript
	&"talar": {"clip": preload(".../talar.wav"), "db": -5.0},
	&"paso_hierba": {"clip": preload(".../paso_hierba.wav"), "db": -18.0},
```

Trece decibelios entre un paso y un hachazo, a propósito: un paso suena dos veces
por segundo durante toda la partida y un árbol cae de vez en cuando. **Lo que oyes
constantemente tiene que ir por debajo de lo que oyes rara vez**, o es lo único que
oyes.

`VOICES` reproductores en anillo y no uno. Los sonidos se solapan sin parar —un
paso bajo un hacha bajo la hoguera prendiendo— y con uno solo cada sonido cortaría
al anterior. Ocho es más de los que coinciden nunca y no cuesta nada cuando están
parados.

### El paso que no es un metrónomo

```gdscript
const WANDER = 0.06
```

Las mismas veinte milésimas de onda, dos veces por segundo, durante una hora, dejan
de ser un sonido y se convierten en un **tic**. Un 6% de variación de tono arriba o
abajo no se oye como un cambio de tono y basta para que el oído no se enganche.

Solo lo llevan los pasos, que son los que suenan cientos de veces.

**`scripts/sound.gd`**

```gdscript
class_name Sound
extends Node

## The sound effects: a table of clips and a handful of players to put them on.
##
## Small because the work was done at import. `import_audio.py` trimmed the
## padding off, cut the footsteps down to one footstep and normalised every clip
## to the same peak, so what is left here is the one thing that is a *game*
## decision rather than a file property: **how loud each sound is next to the
## others**. That is the `db` column, and it is the whole reason the clips were
## normalised rather than left as they arrived - with every file at the same peak,
## this column is the only thing deciding the balance, and there is one place to
## change it.
##
## `VOICES` players in a ring, rather than one. Sounds overlap constantly - a
## footstep under an axe under the fire catching - and a single player would cut
## whatever was already going every time. Eight is more than ever happens at once
## and costs nothing when they are idle.

## Every sound the game makes, and how loud it is relative to the others.
##
## Two footsteps at -18 and an axe at -5 is a thirteen decibel gap on purpose: a
## step happens twice a second for the whole game and a tree falls now and then,
## and the thing you hear constantly has to sit under the thing you hear rarely or
## it is all you hear.
const CLIPS := {
	&"talar": {"clip": preload("res://assets/audio/sfx/talar.wav"), "db": -5.0},
	&"picar": {"clip": preload("res://assets/audio/sfx/picar.wav"), "db": -6.0},
	&"golpe": {"clip": preload("res://assets/audio/sfx/golpe.wav"), "db": -8.0},
	&"recoger": {"clip": preload("res://assets/audio/sfx/recoger.wav"), "db": -9.0},
	&"sembrar": {"clip": preload("res://assets/audio/sfx/sembrar.wav"), "db": -9.0},
	&"lanzar": {"clip": preload("res://assets/audio/sfx/lanzar.wav"), "db": -8.0},
	&"pica": {"clip": preload("res://assets/audio/sfx/pica.wav"), "db": -6.0},
	&"hoguera": {"clip": preload("res://assets/audio/sfx/hoguera.wav"), "db": -6.0},
	&"craftear": {"clip": preload("res://assets/audio/sfx/craftear.wav"), "db": -7.0},
	&"construir": {"clip": preload("res://assets/audio/sfx/construir.wav"), "db": -6.0},
	&"negar": {"clip": preload("res://assets/audio/sfx/negar.wav"), "db": -10.0},
	&"pensar": {"clip": preload("res://assets/audio/sfx/pensar.wav"), "db": -13.0},
	&"paso_hierba": {"clip": preload("res://assets/audio/sfx/paso_hierba.wav"),
		"db": -18.0},
	&"paso_arena": {"clip": preload("res://assets/audio/sfx/paso_arena.wav"),
		"db": -18.0},
	&"paso_piedra": {"clip": preload("res://assets/audio/sfx/paso_piedra.wav"),
		"db": -17.0},
}

const VOICES := 8

## How much a clip's pitch is allowed to wander, up or down.
##
## Only the footsteps use it, and it is the difference between a game that has
## footsteps and a game that has a *tick*. The same twenty pixels of waveform
## played twice a second for an hour stops being a sound and becomes a metronome;
## six percent either way is not enough to hear as a change of pitch and is enough
## to stop the brain locking onto it.
const WANDER = 0.06

## Which clips get that treatment: the ones you hear hundreds of times.
const WANDERING = [&"paso_hierba", &"paso_arena", &"paso_piedra"]

var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	# Crafting something in the workshop makes a noise, and the workshop pauses
	# the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		_voices.append(voice)


## Makes a noise. Unknown names are ignored rather than an error, so a sound that
## has not been generated yet is silence instead of a crash - which is what lets
## the table be filled in one clip at a time.
func play(name: StringName) -> void:
	if not CLIPS.has(name):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = CLIPS[name]["clip"]
	voice.volume_db = CLIPS[name]["db"]
	voice.pitch_scale = 1.0
	if name in WANDERING:
		voice.pitch_scale = randf_range(1.0 - WANDER, 1.0 + WANDER)
	voice.play()
```

## Quién dispara cada uno

Lo de siempre: el sitio que ya lo sabía.

| Sonido | Dónde |
| --- | --- |
| El gesto (talar, picar, coger, sembrar) | `_on_gather_requested`, tras el `await` |
| `lanzar` y `pica` | `_cast`, al echar el sedal y al tirón |
| `hoguera`, `craftear`, `construir` | Donde se paga cada cosa |
| `negar` | Las cinco funciones `deny_` del HUD |
| `pensar` | `thought.gd`, junto al respiro |
| Los pasos | `main.gd`, cuando el jugador dice que ha pisado |

### El gesto, no la herramienta

```gdscript
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	...
}
```

Una tabla sobre `Player.ACTIONS` y no un `if` sobre la herramienta, porque el ruido
es **del gesto**: talar con hacha y aporrear un tronco con los puños son el mismo
trabajo y dos ruidos distintos, y quien ya distingue esos dos es el gesto.

### Los pasos: quién sabe qué

El jugador sabe **cuándo** cae un pie —es él quien lleva el ciclo de andar— y no
sabe nada de sobre qué cae. Así que emite y ya:

```gdscript
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
```

Comparando con el fotograma anterior, no solo mirando cuál es: un cavernícola
cansado anda despacio, y sin esa comparación el mismo fotograma dispararía el paso
varias veces seguidas.

Y qué suena lo decide `main.gd`, que sí sabe en qué zona estás, leyéndolo de la
columna `step` de `World.ZONES`. Quinta vez que una zona nueva trae algo gratis por
ser una fila.

### Dos nodos que reciben el sonido en la mano

`hud.gd` y `thought.gd` necesitan hacer ruido y son **hermanos** del nodo que lo
hace. Un nodo que se va a buscar a un primo por el padre es justo el acoplamiento
que este proyecto evita, así que `main.gd` se lo pasa:

```gdscript
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
```

Lo guardan y comprueban que no es nulo antes de usarlo. Merece la pena por lo que
centraliza: las cinco negativas del juego ya pasaban todas por las funciones
`deny_` del HUD, así que el ruido de «no» se pone **una vez** en vez de en los ocho
sitios que las llaman.

## Compruébalo

Pulsa F5. Con auriculares, que la mitad de esto está a −18 dB.

1. Anda: se oyen los pasos, y cambian de superficie al cruzar el vado a la arena y
   al llegar a la cantera.
2. Anda un rato largo por lo mismo y escucha si se convierte en un tic. No debería:
   eso es `WANDER`.
3. Talar a puñetazos y talar con hacha suenan distinto.
4. Pulsa `R` lejos del fuego: suena el «no» seco a la vez que parpadea la barra.
5. La primera vez que entras en una zona nueva: la flauta corta justo cuando el
   mundo se frena.
6. Craftea algo con el taller abierto: se oye **con el juego pausado**, que es para
   lo que está el `process_mode`.

Si algo suena tarde, el clip tiene silencio al principio y el recorte no lo cogió:
baja `SILENCE` y vuelve a importarlo.

## Ficheros al terminar

**`tools/import_audio.py`**

```python
#!/usr/bin/env python3
"""Turns generated sound effects in audio_src/ into game-ready clips in assets/.

The counterpart to import_art.py, and much smaller, because a generated mp3 is
already sound in a way a generated png is not already a sprite. Three things do
need doing, and all three are things a text-to-sound service gets wrong the same
way every time:

**They arrive padded.** Ask for a footstep and you get a two-second file with a
tenth of a second of footstep in it and silence either side. In a game that
silence is latency: the sound has to land on the frame the hands do, and a clip
that starts 200 ms in lands 200 ms late whatever the code does.

**They arrive at wildly different levels.** Two clips from the same service, same
session, can be 12 dB apart for no reason you can hear in the description. So
every clip is normalised to the same peak here, and how loud a *sound* should be
is decided in `sound.gd`, where the rest of the game's balance lives. Loudness
relative to other sounds is a game decision; loudness relative to full scale is a
file property.

**They arrive in stereo.** The game is a flat 2D field with no panning, so the
two channels are the same sound twice and half the bytes.

Decoding is `afconvert`, which comes with macOS - the same trade the project
already makes by telling you to `brew install godot`. Everything after that is
the standard library's `wave` module.

    python3 tools/import_audio.py            # every sound in audio_src/
    python3 tools/import_audio.py talar      # just one, by its game name
"""

import os
import struct
import subprocess
import sys
import tempfile
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "audio_src")
TARGET = os.path.join(ROOT, "assets", "audio", "sfx")

## What each generated file is called here. The services name their downloads
## after the first few words of the prompt, so the key is that prefix and the
## value is what the game calls it. A table, so a sound you add is a line here
## and a line in `Sound.CLIPS`.
SOUNDS = {
    "stone_axe_biting": "talar",
    "stone_pick_striking": "picar",
    "bare_fist_hitting": "golpe",
    "picking_up_a_piece": "recoger",
    "hand_pressing_a_seed": "sembrar",
    "fishing_line_whippin": "lanzar",
    "a_fish_tugging_a_lin": "pica",
    "a_small_campfire_cat": "hoguera",
    "lashing_a_stone_head": "craftear",
    "stacking_heavy_logs": "construir",
    "a_short_dry_wooden_c": "negar",
    "a_single_soft_low_wo": "pensar",
    "one_footstep_on_gras": "paso_hierba",
    "one_footstep_on_sand": "paso_arena",
    "one_footstep_on_loos": "paso_piedra",
}

## What counts as silence, as a fraction of the clip's own peak, and never less
## than this many counts of a 16-bit scale.
##
## Relative to the peak rather than absolute, because a quiet clip has a quiet
## noise floor and an absolute threshold would either keep the hiss on the loud
## ones or eat the tail of the soft ones. The floor under it is for a clip that
## is *all* noise, where two percent of the peak is still noise.
SILENCE = 0.02
NOISE_FLOOR = 220

## How much of the silence to keep, in milliseconds. A few at the front so the
## attack is not shaved - the first sample of a struck sound is not the loudest
## one - and more at the back, because a tail cut at the threshold sounds cut.
KEEP_BEFORE = 8
KEEP_AFTER = 60

## Clips that came back with more than one of the thing in them.
##
## "One footstep on grass" reliably returns two or three footsteps, and trimming
## the silence off the ends of that leaves you with a clip that goes *crunch
## crunch* every time the caveman takes one step. These get cut down to the single
## loudest event in them.
##
## It is only the footsteps. `craftear` and `construir` are several noises on
## purpose - lashing a cord is not one sound - and cutting them to one would leave
## a knock where a job was.
ONE_SHOT = {"paso_hierba", "paso_arena", "paso_piedra"}

## Finding that one event: how loud a sample has to be, as a fraction of the
## peak, to count as the attack rather than the run-up to it, and how long a quiet
## stretch has to be to count as the event being over.
ONSET = 0.15
GAP_MS = 110

## How long the fade out at the very end is. Ending on a non-zero sample is a
## click, and a click is the one artefact that stands out over everything.
FADE_MS = 6

## Where every clip's peak ends up, in dB below full scale. Not zero: a clip
## normalised to the very top distorts the moment two of them play at once.
PEAK_DB = -3.0


def decode(path):
    """mp3 (or anything else CoreAudio reads) -> (rate, mono samples)."""
    handle, temp = tempfile.mkstemp(suffix=".wav")
    os.close(handle)
    subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16", path, temp],
                   check=True, capture_output=True)
    with wave.open(temp) as clip:
        rate = clip.getframerate()
        channels = clip.getnchannels()
        raw = clip.readframes(clip.getnframes())
    os.unlink(temp)

    samples = list(struct.unpack("<%dh" % (len(raw) // 2), raw))
    if channels == 1:
        return rate, samples
    # Averaged rather than one channel taken: the two are near enough the same
    # sound that dropping one would throw away half of a stereo-widened tail.
    return rate, [(samples[i] + samples[i + 1]) // 2
                  for i in range(0, len(samples) - 1, 2)]


def trim(samples, rate):
    """Cuts the padding off both ends and fades the last few milliseconds."""
    peak = max(abs(s) for s in samples) or 1
    floor = max(int(peak * SILENCE), NOISE_FLOOR)

    first = next((i for i, s in enumerate(samples) if abs(s) > floor), 0)
    last = len(samples) - 1
    while last > first and abs(samples[last]) <= floor:
        last -= 1

    first = max(0, first - rate * KEEP_BEFORE // 1000)
    last = min(len(samples) - 1, last + rate * KEEP_AFTER // 1000)
    cut = samples[first:last + 1]

    return fade(cut, rate)


def fade(samples, rate):
    """Ramps the last few milliseconds down to nothing.

    Every cut this file makes ends on whatever sample happened to be there, and a
    waveform that stops at a non-zero value is a click - which is the one artefact
    that stands out over absolutely everything else in a game.
    """
    span = min(rate * FADE_MS // 1000, len(samples))
    for i in range(span):
        at = len(samples) - span + i
        samples[at] = int(samples[at] * (1.0 - (i + 1) / span))
    return samples


def one_event(samples, rate):
    """Cuts a clip down to the single loudest thing in it.

    Anchored on the peak and grown outwards, rather than taken from the start.
    Two of the three footsteps have their loudest step second, and one of them
    opens with half a second of floor noise above the silence threshold - so
    "from the beginning to the first gap" would have returned the noise.
    """
    peak = max(range(len(samples)), key=lambda i: abs(samples[i]))
    level = abs(samples[peak])
    onset = level * ONSET
    floor = max(int(level * SILENCE), NOISE_FLOOR)

    first = peak
    while first > 0 and abs(samples[first - 1]) > onset:
        first -= 1

    gap = rate * GAP_MS // 1000
    last = peak
    quiet = 0
    while last < len(samples) - 1 and quiet < gap:
        last += 1
        quiet = quiet + 1 if abs(samples[last]) <= floor else 0

    first = max(0, first - rate * KEEP_BEFORE // 1000)
    return samples[first:last + 1]


def normalise(samples):
    peak = max(abs(s) for s in samples) or 1
    gain = (32767 * (10.0 ** (PEAK_DB / 20.0))) / peak
    return [max(-32768, min(32767, int(round(s * gain)))) for s in samples]


def write(name, rate, samples):
    os.makedirs(TARGET, exist_ok=True)
    path = os.path.join(TARGET, name + ".wav")
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(rate)
        out.writeframes(struct.pack("<%dh" % len(samples), *samples))
    return path


def main():
    wanted = sys.argv[1:]
    found = {}
    for entry in sorted(os.listdir(SOURCE)):
        for prefix, name in SOUNDS.items():
            if entry.startswith(prefix):
                found[name] = os.path.join(SOURCE, entry)

    missing = set(SOUNDS.values()) - set(found)
    if missing and not wanted:
        print("no source for: %s" % ", ".join(sorted(missing)))

    for name in sorted(found):
        if wanted and name not in wanted:
            continue
        rate, samples = decode(found[name])
        was = len(samples) / rate
        samples = trim(samples, rate)
        if name in ONE_SHOT:
            samples = fade(one_event(samples, rate), rate)
        samples = normalise(samples)
        path = write(name, rate, samples)
        print("%-12s %.2f s -> %.2f s   %s"
              % (name, was, len(samples) / rate, os.path.relpath(path, ROOT)))


if __name__ == "__main__":
    main()
```

**`scripts/sound.gd`**

```gdscript
class_name Sound
extends Node

## The sound effects: a table of clips and a handful of players to put them on.
##
## Small because the work was done at import. `import_audio.py` trimmed the
## padding off, cut the footsteps down to one footstep and normalised every clip
## to the same peak, so what is left here is the one thing that is a *game*
## decision rather than a file property: **how loud each sound is next to the
## others**. That is the `db` column, and it is the whole reason the clips were
## normalised rather than left as they arrived - with every file at the same peak,
## this column is the only thing deciding the balance, and there is one place to
## change it.
##
## `VOICES` players in a ring, rather than one. Sounds overlap constantly - a
## footstep under an axe under the fire catching - and a single player would cut
## whatever was already going every time. Eight is more than ever happens at once
## and costs nothing when they are idle.

## Every sound the game makes, and how loud it is relative to the others.
##
## Two footsteps at -18 and an axe at -5 is a thirteen decibel gap on purpose: a
## step happens twice a second for the whole game and a tree falls now and then,
## and the thing you hear constantly has to sit under the thing you hear rarely or
## it is all you hear.
const CLIPS := {
	&"talar": {"clip": preload("res://assets/audio/sfx/talar.wav"), "db": -5.0},
	&"picar": {"clip": preload("res://assets/audio/sfx/picar.wav"), "db": -6.0},
	&"golpe": {"clip": preload("res://assets/audio/sfx/golpe.wav"), "db": -8.0},
	&"recoger": {"clip": preload("res://assets/audio/sfx/recoger.wav"), "db": -9.0},
	&"sembrar": {"clip": preload("res://assets/audio/sfx/sembrar.wav"), "db": -9.0},
	&"lanzar": {"clip": preload("res://assets/audio/sfx/lanzar.wav"), "db": -8.0},
	&"pica": {"clip": preload("res://assets/audio/sfx/pica.wav"), "db": -6.0},
	&"hoguera": {"clip": preload("res://assets/audio/sfx/hoguera.wav"), "db": -6.0},
	&"craftear": {"clip": preload("res://assets/audio/sfx/craftear.wav"), "db": -7.0},
	&"construir": {"clip": preload("res://assets/audio/sfx/construir.wav"), "db": -6.0},
	&"negar": {"clip": preload("res://assets/audio/sfx/negar.wav"), "db": -10.0},
	&"pensar": {"clip": preload("res://assets/audio/sfx/pensar.wav"), "db": -13.0},
	&"paso_hierba": {"clip": preload("res://assets/audio/sfx/paso_hierba.wav"),
		"db": -18.0},
	&"paso_arena": {"clip": preload("res://assets/audio/sfx/paso_arena.wav"),
		"db": -18.0},
	&"paso_piedra": {"clip": preload("res://assets/audio/sfx/paso_piedra.wav"),
		"db": -17.0},
}

const VOICES := 8

## How much a clip's pitch is allowed to wander, up or down.
##
## Only the footsteps use it, and it is the difference between a game that has
## footsteps and a game that has a *tick*. The same twenty pixels of waveform
## played twice a second for an hour stops being a sound and becomes a metronome;
## six percent either way is not enough to hear as a change of pitch and is enough
## to stop the brain locking onto it.
const WANDER = 0.06

## Which clips get that treatment: the ones you hear hundreds of times.
const WANDERING = [&"paso_hierba", &"paso_arena", &"paso_piedra"]

var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	# Crafting something in the workshop makes a noise, and the workshop pauses
	# the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		_voices.append(voice)


## Makes a noise. Unknown names are ignored rather than an error, so a sound that
## has not been generated yet is silence instead of a crash - which is what lets
## the table be filled in one clip at a time.
func play(name: StringName) -> void:
	if not CLIPS.has(name):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = CLIPS[name]["clip"]
	voice.volume_db = CLIPS[name]["db"]
	voice.pitch_scale = 1.0
	if name in WANDERING:
		voice.pitch_scale = randf_range(1.0 - WANDER, 1.0 + WANDER)
	voice.play()
```

**`scripts/world.gd`**

```gdscript
class_name World
extends RefCounted

## The map: thirteen zones over 280 by 280 cells, and not one cell of it a node.
##
## The old field was 40x40 and was built in `_ready()`: a `Sprite2D` per tile and
## a node per prop. Fifty times the area is 78400 tiles and some eleven thousand
## props, which is not a bigger loop - it is a different design. So the world
## stopped being *built* and became something you can *ask*:
##
## - `ZONES` is the table. What a zone is called, what it is made of, whether you
##   can stand on it, sow it or fish it, and what grows there. Adding a zone is a
##   row, exactly like a prop, a tool or a moment of the day.
## - The geography is a **function**. `zone_at` works the answer out from a
##   handful of numbers - where the coast is, where the river runs, where the snow
##   starts - so nothing is generated up front, nothing is stored and nothing has
##   to be saved. Walking east for ten minutes costs no more memory than standing
##   still.
##
## Everything else follows from that. The ground is drawn from what the camera can
## see (`ground.gd`), the props and the walls exist only around you (`main.gd`),
## and both of them are free to forget, because asking again gives the same answer
## for ever. The one thing that is remembered is what *you* changed, which is a
## dictionary of the handful of cells you have actually touched.

const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const LEAVES := preload("res://assets/tile_leaves.png")
const ROCK := preload("res://assets/tile_rock.png")
const SNOW := preload("res://assets/tile_snow.png")
const DIRT := preload("res://assets/tile_dirt_cracked.png")
const MARSH := preload("res://assets/tile_marsh.png")
const BOG := preload("res://assets/tile_bog.png")
const SAND := preload("res://assets/tile_sand.png")
const WATER := preload("res://assets/tile_water.png")
const SEA := preload("res://assets/tile_sea.png")
const CANOPY := preload("res://assets/tile_forest.png")

## The three transition strips, each eight edges by three wanderings. Which one a
## bank uses depends on what is lapping at it: the river and the ponds share one,
## the open sea has its own because its water is a different tile, and the deep
## forest gets the canopy fringe. Built by `import_art.py edges` out of the tiles
## either side of them, which is what makes them line up to the pixel.
const SHORE := preload("res://assets/tile_shore.png")
const COAST := preload("res://assets/tile_coast.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")

## How many frames those strips hold: four straight edges and four corners, each
## drawn three ways so a long bank does not repeat every 32 pixels.
const EDGE_FRAMES := 24
const EDGE_VARIANTS := 3

const LLANADA := 0
const BOSQUE := 1
const CANTERA := 2
const CUMBRES := 3
const PARAMO := 4
const MARISMA := 5
const CIENAGA := 6
const PLAYA := 7
const VADO := 8
const RIO := 9
const MAR := 10
const POZA := 11
const FRONDA := 12

## Everything the zones differ in.
##
## `ground` is the tile it is made of. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
##
## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
##
## `music` is which of the five beds plays there. Five for thirteen zones, because
## thirteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline and the badland are all
## the same kind of empty.
##
## `chart` is the one pixel it gets on the map, and it is a column rather than a
## palette somewhere in `chart.gd` for the reason every other column is here: a
## zone you add is a row, and a zone that exists but has no colour on the map is a
## hole in it.
##
## `thought` is what he says to himself the first time he stands in it. Empty for
## water and for the deep forest, because you never do.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": GRASS, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 4, Harvestable.ORE: 3,
			Harvestable.BUSH: 4, Harvestable.WOOD: 2, Harvestable.STONE: 2},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.47, 0.63, 0.31),
		"thought": "La llanada. Tierra blanda y abierta: aquí se puede sembrar.",
	},
	BOSQUE: {
		"name": "el bosque", "ground": LEAVES, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 24, Harvestable.WOOD: 7,
			Harvestable.BUSH: 5},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.21, 0.38, 0.21),
		"thought": "El bosque. Aquí hay más madera que en toda la llanada.",
	},
	CANTERA: {
		"name": "la cantera", "ground": ROCK, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 20, Harvestable.STONE: 12},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"thought": "La cantera. Piedra a la vista por todas partes.",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOW, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 9, Harvestable.STONE: 6},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.89, 0.91, 0.95),
		"thought": "Las cumbres. Hace frío, y la roca asoma entre la nieve.",
	},
	PARAMO: {
		"name": "el páramo", "ground": DIRT, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra", "music": &"piedra", "chart": Color(0.60, 0.46, 0.31),
		"thought": "El páramo. Aquí no crece nada, pero la tierra está partida.",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSH, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 14, Harvestable.WOOD: 3},
		"step": &"paso_hierba", "music": &"llanura", "chart": Color(0.44, 0.50, 0.38),
		"thought": "La marisma. Barro blando, matas por todas partes y pozas.",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOG, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 12},
		"step": &"paso_hierba", "music": &"bosque", "chart": Color(0.24, 0.26, 0.20),
		"thought": "La ciénaga. Turba negra y agua quieta. Aquí no me quedo.",
	},
	PLAYA: {
		"name": "la playa", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 2},
		"step": &"paso_arena", "music": &"agua", "chart": Color(0.83, 0.75, 0.53),
		"thought": "Arena. El mar abierto empieza aquí.",
	},
	VADO: {
		"name": "el vado", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura", "chart": Color(0.71, 0.66, 0.51),
		"thought": "Piedras que asoman. Por aquí se cruza el río sin mojarse.",
	},
	RIO: {
		"name": "el río", "ground": WATER, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.29, 0.49, 0.63), "thought": "",
	},
	MAR: {
		"name": "el mar", "ground": SEA, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.12, 0.27, 0.45), "thought": "",
	},
	POZA: {
		"name": "la poza", "ground": WATER, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua", "chart": Color(0.31, 0.46, 0.56), "thought": "",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba", "music": &"bosque", "chart": Color(0.12, 0.22, 0.14), "thought": "",
	},
}

## The whole world, in cells. Fifty times the old field's 40x40, near enough:
## 78400 against 1600.
const SIZE := Vector2i(280, 280)

## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is deep forest to the north, west and south, and open sea to the east.
const BORDER := 8

## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`; the beach is
## the last `BEACH` cells of land before it. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248
const COAST_SWING := 9
const BEACH := 4
const BEACH_SWING := 3
const RIVER_Y := 118
const RIVER_SWING := 13
const RIVER_HALF := 2
const MOUTH_HALF := 6
const SNOW_Y := 24
const SNOW_SWING := 6
const PARAMO_Y := 238
const PARAMO_SWING := 9
const BOSQUE_X := 140

## Where the river is shallow enough to walk. Each entry is a stretch of `x`, and
## there are two of them: one within sight of where you start, because a river
## that separates the plain from the forest has to be crossable before you own
## anything, and one far east for when you are coming back from the quarry.
##
## The rest of the river is a wall with two doors in it - until you learn to lay a
## bridge, which is `bridge.gd`.
const FORDS := [Vector2i(86, 92), Vector2i(188, 194)]

## The marsh: the delta the river leaves where it meets the sea, and how many of
## its cells are standing water rather than mud.
const MARISMA_X := 196
const MARISMA_DEPTH := 46
const POZA_CHANCE := 12

## The peat bog, which is simply somewhere rather than something the coast and the
## river imply - so unlike everything else here it is a shape rather than a rule.
##
## An ellipse with a wobbling edge and not a rectangle, and that is a lesson the
## map taught rather than the ground. On the ground the boundary dither hides a
## straight edge well enough that nobody notices; seen from above at one pixel per
## two cells, a perfect box is the one thing in the whole world that looks drawn
## by a machine.
const CIENAGA_AT := Vector2i(34, 48)
const CIENAGA_SIZE := Vector2(26.0, 18.0)
const CIENAGA_WOBBLE := 0.22

## Where you wake up on the first morning: in the plain, a few steps south of the
## first ford, so the river and the way across it are both the first things you
## see.
const START := Vector2i(89, 178)

## Added to a cell before it is hashed. Every scatter in the game is a hash of the
## coordinates, and a negative times an odd multiplier does not spread the same
## way a positive one does - the old border came out with a quarter as many shoals
## on its north bank as on its south for exactly this reason. The world now has
## cells outside itself, so every hash shifts first.
const SHIFT := 1024

## Which frame of a transition strip faces which way, for all sixteen ways water
## can surround a cell. The strips hold four straight edges and four corners, so a
## spit of land with water on three sides borrows the corner that turns its back
## on the open side. Index is the mask below; the frame is the group, and the
## wandering within it is picked per cell.
const TOP := 1
const RIGHT := 2
const BOTTOM := 4
const LEFT := 8
const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Roughly what fraction of the plain grows flowers, as a percentage.
const FLOWER_CHANCE := 12


## Which zone a cell belongs to.
##
## The one function the whole map comes out of, and it reads top to bottom like a
## description of the place: the sea first, because it is the one thing that
## carries on past the edge of the world, then everything outside, then the river,
## which cuts the land in two before the land is asked what it is.
static func zone_at(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		return FRONDA

	# The river, taken before the beach so that it runs through it and out.
	var centre := RIVER_Y + roundi(_wave(cell.x, 7, 38) * RIVER_SWING)
	var half := RIVER_HALF + roundi((MOUTH_HALF - RIVER_HALF)
		* float(cell.x) / float(coast))
	if absi(cell.y - centre) <= half:
		for ford in FORDS:
			if cell.x >= ford.x and cell.x < ford.y:
				return VADO
		return RIO

	if cell.x >= coast - BEACH - roundi(_wave(cell.y, 29, 21) * BEACH_SWING):
		return PLAYA

	if cell.y < centre:
		if cell.y < SNOW_Y + roundi(_wave(cell.x, 23, 30) * SNOW_SWING):
			return CUMBRES
		if _in_cienaga(cell):
			return CIENAGA
		return BOSQUE if cell.x < BOSQUE_X + roundi(_wave(cell.y, 31, 26) * 8) \
			else CANTERA

	if cell.x >= MARISMA_X and cell.y < centre + MARISMA_DEPTH:
		# A pond is a cell of the marsh that happens to be under water, which is
		# why it is decided here with the rest of the geography rather than being
		# a column in the table: the marsh has ponds the way the north has snow.
		# Rolled per pair of cells rather than per cell, so a pond is a pool of
		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Whether a cell is inside the bog. Two waves rather than an angle, because an
## `atan2` per cell is a real cost on a map that asks nineteen thousand of them and
## the wobble does not care where it comes from.
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge


## Whether a cell is part of the world proper, as opposed to the scenery around
## it. Nothing outside is ever reachable, so this is only asked by `zone_at`.
static func inside(cell: Vector2i) -> bool:
	return Grid.in_bounds(cell, SIZE)


## Whether your feet can be there.
static func walkable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["walk"]


## Whether seed takes there. The plain and the marsh, and nowhere else.
static func sowable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["sow"]


## Whether there are fish under it, shoal or no shoal.
static func watery(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["fish"] > 0


## Whether this particular cell of water has a shoal in it.
##
## Fixed per cell rather than rolled, so a stretch of bank you learn is a good
## spot stays a good spot - and worked out on the spot rather than listed, which
## is what lets the sea be as big as it is.
static func has_shoal(cell: Vector2i) -> bool:
	var chance: int = ZONES[zone_at(cell)]["fish"]
	return chance > 0 and roll(cell, 45589) < chance


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	var finds: Dictionary = ZONES[zone_at(cell)]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


## How far off its cell centre a prop is shoved, so a stand of trees does not
## line up on the grid and read as an orchard. Half a tile at most: any more and
## a trunk ends up in the cell next door, where nobody would think to stand.
static func prop_offset(cell: Vector2i) -> Vector2:
	var noise := roll(cell, 68111)
	return Vector2(noise % 17 - 8, (noise * 7) % 13 - 6)


## The tile a cell is drawn with, as `[texture, frame, frames]`.
##
## Three things happen here. A cell with water against it is drawn with the bank
## tile that faces the right way, which is what gives the river its shore and the
## sea its beach for free. A cell near another zone borrows its neighbour's tile
## now and then, so the boundary between the woods and the quarry is a scatter
## rather than a line - there are a hundred and fifty cells of it and a drawn
## frontier would need a strip per pair. And the plain grows its flowers.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] or zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var strip := _bank_strip(cell, zone)
			return [strip, EDGE_FRAME[mask] * EDGE_VARIANTS
				+ roll(cell, 15485863) % EDGE_VARIANTS, EDGE_FRAMES]
		if ZONES[zone]["walk"]:
			zone = _blurred(cell, zone)
	if zone == LLANADA and roll(cell, 73856093) < FLOWER_CHANCE:
		return [GRASS_FLOWERS, 0, 1]
	return [ZONES[zone]["ground"], 0, 1]


## Which bank tile a cell wears: the canopy fringe if it is deep forest, the
## beach if the sea is what is lapping at it, the river bank otherwise.
static func _bank_strip(cell: Vector2i, zone: int) -> Texture2D:
	if zone == FRONDA:
		return FOREST_EDGE
	for step: Vector2i in AROUND:
		if zone_at(cell + step) == MAR:
			return COAST
	return SHORE


## Which sides of a cell have a bank on them, as a mask.
##
## The river and the sea only. The marsh's ponds are water you can fish too, but
## they are puddles in mud, and the bank strips are pebbled sand with grass
## reaching in from the inland side - laid round a one-cell pond in the middle of
## a marsh, that draws a little sandy beach with a lawn on it. A bank belongs to
## something with two sides.
static func _water_around(cell: Vector2i) -> int:
	var mask := 0
	for i in AROUND.size():
		var step: Vector2i = AROUND[i]
		var zone := zone_at(cell + step)
		if zone == RIO or zone == MAR:
			mask |= 1 << i
	return mask


## The zone a cell is drawn as, which near a frontier is sometimes the one next
## door. One cell in three within two of the boundary, which is enough to read as
## the woods thinning out rather than stopping.
static func _blurred(cell: Vector2i, zone: int) -> int:
	if roll(cell, 19349663) >= 34:
		return zone
	var step: Vector2i = AROUND[roll(cell, 4256233) % AROUND.size()]
	var other := zone_at(cell + step * 2)
	return other if ZONES[other]["walk"] else zone


## A cell's own number from 0 to 99, for whichever scatter `salt` stands for.
## Every "roughly this fraction of the world" in the game comes through here.
static func roll(cell: Vector2i, salt: int) -> int:
	return absi(((cell.x + SHIFT) * salt) ^ ((cell.y + SHIFT) * 196613)) % 100


## A smooth wander between -1 and 1 along one axis: a hashed value every `period`
## cells, eased between them. This is what keeps the river and the coast from
## being straight lines without storing a single point of either.
static func _wave(along: int, seed: int, period: int) -> float:
	var step := floori(float(along) / period)
	var at := float(along - step * period) / period
	at = at * at * (3.0 - 2.0 * at)
	return lerpf(_hash(step, seed), _hash(step + 1, seed), at) * 2.0 - 1.0


static func _hash(i: int, seed: int) -> float:
	return float(absi(((i + SHIFT) * 73856093) ^ (seed * 19349663)) % 1024) / 1024.0
```

**`scripts/player.gd`**

```gdscript
class_name Player
extends CharacterBody2D

signal plant_requested
signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should. For an action that runs into another one - a cast into
## the wait that follows it - this fires at the end of the last, which is what
## makes the fish arrive after the waiting rather than before it.
signal action_hit
## Emitted when a foot lands. The player knows *when* a step happens and nothing
## at all about what it happens on, so the noise is chosen by `main.gd`, which
## knows which zone you are in.
signal stepped

## Pixels per second.
@export var speed := 120.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 12.0

## Which frames of the eight-frame cycle a foot lands on. Two of eight, half a
## cycle apart, because he has two feet.
const FOOTFALLS := [0, 4]


## How fast he breathes standing still, in radians a second.
##
## The walk sheet has no idle frame and the character used to freeze solid the
## instant you let go of the key, which is the stiffest thing on the screen - more
## than the cycle itself, because a still image reads as a bug and a plain cycle
## only reads as plain. One pixel up and down is enough to fix it and costs no art.
@export var breath := 2.1

## Which row of the walk sheet each way of facing is drawn on. Three rows and four
## directions, because sideways is drawn once and mirrored — and only sideways: the
## front and back rows are not symmetrical, and flipping the hide slung over one
## shoulder would swap it every other step.
##
## Note that the side row is not a profile. The caveman was drawn from a high three
## quarters from the start, facing the camera, and the action sheets are drawn to
## match, so "sideways" here means turned rather than in silhouette.
const SIDE := 0
const FRONT := 1
const BACK := 2

## The eight actions: three bare-handed, three with a tool in his hands, and two
## that are not blows at all.
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5
const REST := 6
const WAIT := 7

## Which of the three sheets a row is drawn on.
const BARE := 0
const TOOL := 1
const LONG := 2

## Frames per row of every sheet, and how many frames into a row the hands land.
const ACTION_FRAMES := 4
const IMPACT := 2

## No hold: the action ends on the last frame of its last loop.
const NO_HOLD := 0

## Everything an action differs in.
##
## `sheet` and `row` are where it is drawn; `fps` how fast it plays, `loops` how
## many times the row repeats, `holds` how long the last frame stays up after
## that, `lands` which frame of the last loop is the one that counts, and `then`
## what it runs into when it is over.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is four frames of him breathing, drawn to lead back into the
## first, so it repeats. Sitting down to sleep is four frames of *going* to sleep:
## repeating it stands him back up and sits him down again, three times. It plays
## once and then holds the last frame, which is a man asleep.
##
## Three sheets rather than one because the generator's canvas is what caps how
## tall the character can be drawn: twelve frames of him fit on a sheet and
## twenty-four come back at half the detail. They also came back with different
## cell heights, which is why each is its own sprite with its own offset.
##
## The last three columns are what the two slow actions needed. Every row of the
## first two sheets is four frames of a blow landing, and four frames at ten a
## second is the right length for a blow. Resting and waiting for a bite are four
## frames of *time passing*: played at a third of the speed, repeated, and landing
## at the end rather than in the middle. `then` is what turns a cast into a cast
## followed by a wait - one action as far as everything else is concerned, because
## exactly one `action_hit` still comes out of it.
const ACTIONS := {
	SWING: {"sheet": BARE, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PICK: {"sheet": BARE, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PLANT: {"sheet": BARE, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CHOP: {"sheet": TOOL, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	MINE: {"sheet": TOOL, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CAST: {"sheet": TOOL, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": WAIT},
	REST: {"sheet": LONG, "row": 0, "fps": 3.5, "loops": 1, "holds": 6,
		"lands": ACTION_FRAMES, "then": -1},
	WAIT: {"sheet": LONG, "row": 1, "fps": 5.0, "loops": 3, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": -1},
}

## Not doing anything in particular. Also what a tool with no gesture of its own
## puts in `Toolkit.KINDS[…]["acts"]`, and what `ACTIONS[…]["then"]` holds for an
## action that runs into nothing.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _sheets: Array[Sprite2D] = [$Act, $ActTool, $ActLong]

var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1
var _action := NONE
var _action_time := 0.0
var _landed := false
## Which walk row is showing, and the last way he turned. They are kept apart
## because they answer different questions: the row is where he is going now, and
## the flip is the last *sideways* he faced - which is what the actions use, since
## they only exist turned.
var _row := FRONT
var _facing_left := false
## Whichever of the three action sheets the current action is playing on.
var _sheet: Sprite2D = null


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

	# Sideways wins a diagonal. It has to win something, and it is the only one of
	# the three that also decides which way he will swing an axe.
	if not is_zero_approx(input.x):
		_row = SIDE
		_face(input.x < 0.0)
	elif not is_zero_approx(input.y):
		_row = FRONT if input.y > 0.0 else BACK
		_face(_facing_left)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _row * _walk.hframes
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite - which is the same reason the game is
		# set to integer scaling in the first place.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := int(_walk_time) % _walk.hframes
		_walk.frame = _row * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step


## Starts a one-shot action, or returns false if one is already playing.
##
## That refusal does two jobs. Every action that starts runs to the end and emits
## exactly one `action_hit` - counting whatever it runs into as part of itself -
## so whoever waits on it is never left hanging; and chopping cannot be sped up by
## hammering the key, because the animation is what sets the pace.
func act(action: int) -> bool:
	if _action != NONE:
		return false
	_begin(action)
	return true


## How long an action will take, in seconds, chain and all. `main.gd` asks so that
## the screen can start fading at the moment he actually falls asleep instead of
## at the moment he sits down.
static func length_of(action: int) -> float:
	var total := 0.0
	while action != NONE:
		var step: Dictionary = ACTIONS[action]
		total += (ACTION_FRAMES * step["loops"] + step["holds"]) / step["fps"]
		action = step["then"]
	return total


func _begin(action: int) -> void:
	_action = action
	_breath_time = 0.0
	_walk.position.y = 0.0
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	for sheet in _sheets:
		sheet.visible = false
	_sheet = _sheets[ACTIONS[action]["sheet"]]
	_sheet.visible = true
	_sheet.frame = ACTIONS[action]["row"] * ACTION_FRAMES


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := int(_action_time)
	var playing: int = ACTION_FRAMES * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - ACTION_FRAMES + int(step["lands"]):
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_sheet.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# Every sheet is four columns wide and `frame` counts across then down, so a
	# row starts at its number times four - and a loop is the frame modulo four.
	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_sheet.frame = int(step["row"]) * ACTION_FRAMES \
		+ mini(frame, playing - 1) % ACTION_FRAMES


## Remembers which way he last turned, and points every sprite that way. The walk
## sheet only obeys it on the side row — mirroring the front or the back would move
## the hide to the other shoulder — while the action sheets always do, because they
## are only drawn turned.
func _face(left: bool) -> void:
	_facing_left = left
	_walk.flip_h = left and _row == SIDE
	for sheet in _sheets:
		sheet.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you carry, what you have left in you,
## where the day is, and what is in your hands.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN := Color(2.0, 1.8, 0.6)
const MISS := Color(0.45, 0.60, 0.85)
const SHORT := Color(2.0, 0.6, 0.5)

@onready var _counts := {
	&"wood": $Panel/Box/Counters/Wood/Count,
	&"stone": $Panel/Box/Counters/Stone/Count,
	&"herb": $Panel/Box/Counters/Herb/Count,
	&"fish": $Panel/Box/Counters/Fish/Count,
}
@onready var _seed: Label = $Panel/Box/Seed
@onready var _energy: EnergyBar = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Slots
@onready var _fade: ColorRect = $Fade

## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null


func _ready() -> void:
	_hotbar.tool_picked.connect(tool_picked.emit)


func use_sound(sound: Sound) -> void:
	_sound = sound


func show_amount(resource: StringName, amount: int) -> void:
	_flash(_counts[resource], GAIN)
	_counts[resource].text = str(amount)


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
func deny_materials() -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _counts:
		_flash(_counts[resource], SHORT)


## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_counts[&"fish"], MISS)


## What the hoe is set to sow, and how much of it is left.
##
## A line of text rather than an icon and a number like the four materials, and
## that is not laziness: the four crops are told apart on the ground by silhouette
## and colour, but shrunk into a 24 pixel box they are four green smudges. The
## word is the smaller thing to read.
func show_seeds(seeds: Dictionary, sowing: int) -> void:
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]


## No hoe in your hands. The quick bar is what was wrong, so the quick bar is what
## flashes - the same rule the material counters follow, which is that a refusal
## has to point at the thing that was missing.
func deny_tool() -> void:
	if _sound:
		_sound.play(&"negar")
	var tween := create_tween()
	tween.tween_property(_hotbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_seed, SHORT)


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day


func show_tools(tools: Dictionary, held: int) -> void:
	_hotbar.show_tools(tools, held)


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)


## Flashes a label back down from `tone`. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
func _flash(label: Label, tone: Color) -> void:
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(tone)
```

**`scripts/thought.gd`**

```gdscript
extends CanvasLayer

## What the caveman works out for himself, once each.
##
## The game had a table of keys on the menu, which is where a manual goes and not
## where anybody reads one. This is the same knowledge delivered where it is
## useful: the first time he stands under a tree he thinks about how to fell it,
## the first time he has felled one by hand he thinks about an axe, and the first
## time he cannot keep his eyes open he thinks about fire. Nothing is explained
## before it can be done.
##
## Three rules hold it together:
##
## - **A hint is a row.** `HINTS` is the whole script of the tutorial. Adding one
##   is a line here plus the one place in `main.gd` that knows the moment has
##   arrived, which is always a place that already knew.
## - **Once, ever.** `think` remembers what it has said, and returns whether it
##   actually said it - so the caller can try several in order of importance and
##   stop at the first that was news.
## - **He thinks, he does not instruct.** Every line is first person. "Pulsa E
##   para talar" is a tooltip; "si me pongo debajo y pulso E puedo tirarlo" is a
##   man working something out, and it teaches the same key.
##
## The zones are not in this table: their line lives in `World.ZONES` next to
## everything else about them, and arrives here through `think` as text.

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"sembrar": "Tierra blanda y sin nada encima. Con Espacio puedo hundir aquí una semilla.",
	&"azada": "La tierra está dura. Con las manos no hago un surco: necesito una azada, y llevarla puesta. 2 madera y 2 piedra en el taller.",
	&"semillas": "Tengo la azada pero nada que meter en el surco. Las semillas salen de los arbustos, más o menos una de cada dos.",
	&"semilla_hallada": "Entre las hojas había grano. Esto sí se puede sembrar: en el taller elijo cuál de los que llevo.",
	&"cosecha": "De un grano han salido varios. Si sigo así, esto no se acaba nunca.",
	&"talar": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes.",
	&"recoger": "Eso está en el suelo. Con E lo recojo, y apenas cansa.",
	&"taller": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo.",
	&"hacha": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I.",
	&"con_hacha": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad.",
	&"mena": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo.",
	&"pico": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller.",
	&"con_pico": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella.",
	&"cansado": "No me tengo en pie. Tengo que dormir, y para dormir hace falta una hoguera: 3 madera y 1 hierba en el taller.",
	&"hoguera_mano": "La hoguera en la mano. Con E la dejo encendida donde esté.",
	&"hoguera_puesta": "Ya arde. Pulsando R a su lado duermo hasta el amanecer. Le quedan tres noches.",
	&"sin_hoguera": "Aquí no pego ojo. Me hace falta una hoguera encendida al lado.",
	&"al_raso": "Dormir al raso es dormir a medias. Con un techo sobre el fuego amanecería entero.",
	&"mar": "El mar abierto. Aquí abajo los peces tienen que ser mucho más grandes que en el río.",
	&"rio": "El río. Debajo se mueve algo, pero con las manos no saco nada. Una caña: 1 madera y 1 hierba.",
	&"con_cana": "Con la caña. Desde la arena, donde el agua burbujea, pulso E y echo el sedal.",
	&"mapa": "Esto es mucho más grande de lo que pensaba. Con la M puedo hacerme una idea de por dónde ando.",
	&"vado": "Piedras que asoman. Por aquí se cruza el río sin nadar.",
	&"puente": "Si junto madera puedo tender un puente desde la orilla con la B, y cruzar por donde me convenga.",
	&"refugio": "Con piedra y madera de sobra, aquí mismo podría levantar un refugio con la B.",
}

## How long a thought stays up: a little to read the words, and a little more per
## letter. A short line and a long one get the same time to be noticed and
## different time to be read.
const LINGER := 2.6
const PER_LETTER := 0.045
const FADE := 0.3

## The beat. For a third of a second the world runs at a sixth of its speed while
## the bubble arrives, and then it does not.
##
## Fading a panel in at the top of the screen is easy to walk straight past, and
## a hint you walked past is a hint that did not happen. Something *stopping* is
## not: the eye goes to it before you have decided to look. Short enough that it
## reads as a beat rather than as the game hanging, and not a full stop, because
## freezing solid looks like a crash and stopping short of it looks deliberate.
##
## `Engine.time_scale` rather than `get_tree().paused`, and that is the whole
## reason this is safe: the tree's pause has an owner - the workshop takes it and
## the workshop gives it back - and a second thing pausing and unpausing
## underneath it would hand the workshop a running game. Nothing else in the
## codebase touches the time scale, so there is nobody to disagree with.
const BEAT := 0.32
const BEAT_SCALE := 0.15

## How long the bubble takes to float up into place.
const POP := 0.26

@onready var _bubble: Bubble = $Bubble

## Handed over by `main.gd`, like the HUD's. A thought arriving is the one moment
## in the game that stops the world, and stopping the world silently is a lot to
## ask of two seconds of slow motion.
var _sound: Sound = null

var _said := {}
var _queue: Array[String] = []
var _busy := false


func _ready() -> void:
	_bubble.modulate.a = 0.0


func _exit_tree() -> void:
	# A thought still inside its beat when the scene changes would leave the whole
	# engine running at a sixth speed, on the menu and for ever.
	Engine.time_scale = 1.0


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
##
## `text` is for thoughts whose words belong somewhere else - the zones keep
## theirs in `World.ZONES` - and an empty one means look the id up in `HINTS`.
func use_sound(sound: Sound) -> void:
	_sound = sound


func think(id: StringName, text := "") -> bool:
	if _said.has(id):
		return false
	var words: String = text if not text.is_empty() else HINTS.get(id, "")
	if words.is_empty():
		return false
	_said[id] = true
	_queue.append(words)
	if not _busy:
		_speak()
	return true


## Whether something has been thought already. Asked by the few triggers that
## want to wait until an earlier hint has landed before offering the next one.
func known(id: StringName) -> bool:
	return _said.has(id)


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var words: String = _queue.pop_front()
	_bubble.show_text(words)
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

	await _real(LINGER + words.length() * PER_LETTER).timeout
	var down := create_tween()
	down.set_ignore_time_scale(true)
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()


func _hold_the_world() -> void:
	Engine.time_scale = BEAT_SCALE
	# Two thoughts are always a whole `LINGER` apart, so this can never be undone
	# early by the next one.
	await _real(BEAT).timeout
	Engine.time_scale = 1.0


## A timer in real seconds that keeps counting through a pause. Reading takes as
## long as it takes whatever the world is doing, and the beat has to end even if
## the workshop was opened during it.
func _real(seconds: float) -> SceneTreeTimer:
	return get_tree().create_timer(seconds, true, false, true)
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## Cells around the very first spot cleared of props, so the game does not begin
## with a tree drawn on top of you. It is written into `_worked` before anything
## is streamed in, which makes the clearing the first thing you ever changed about
## the world rather than a special case in the loop that builds it.
const CLEARING := 3

## Which noise each gesture makes. A table rather than an `if` on the tool,
## because the sound belongs to the *gesture*: chopping with an axe and hitting a
## trunk with your fists are the same job and two different noises, and it is
## `Player.ACTIONS` that already tells the two apart.
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	Player.PICK: &"recoger",
	Player.PLANT: &"sembrar",
}

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What pushing a seed into the soil takes out of you, what pulling a ripe plant
## up does, and what banking a fire up and getting it lit does.
const PLANT_ENERGY := 2
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox
@onready var _sound: Sound = $Sound

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
## Crop kind -> grains of it in the bag, and which of them the hoe is set to put
## in the ground. Two dictionaries rather than four more entries in `_carried`,
## because the grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var _seeds := {}
var _sowing := Crop.NONE
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fires := {}  # Vector2i -> Campfire
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_jukebox.play(World.ZONES[World.zone_at(World.START)]["music"])
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_clear_start()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = _walkable(cell)
	_highlight.position = Grid.cell_to_world(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

	if cell == _cell:
		return
	_cell = cell
	# Asked on every step rather than remembered, because the jukebox already
	# ignores being asked for what it is playing - and one of the two has to do
	# that check, so it may as well be the one that knows.
	_jukebox.play(World.ZONES[World.zone_at(cell)]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map"):
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			House.footprint(_house.origin) if _house else [],
			_fires.keys(), _decks.keys())
		get_viewport().set_input_as_handled()
		return
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return


## Clears the props off the spot you wake up on, by writing them out of the world
## before the world is first asked.
func _clear_start() -> void:
	for y in range(-CLEARING, CLEARING + 1):
		for x in range(-CLEARING, CLEARING + 1):
			var cell := World.START + Vector2i(x, y)
			if Vector2(Vector2i(x, y)).length() <= CLEARING:
				_worked[cell] = Harvestable.GONE


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


func _on_stepped() -> void:
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Three things live in that square: the props you could reach, the walls that
## make water water, and the ripples that say where the fish are. None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var span := (CHUNKS * 2 + 1) * CHUNK
	var live := Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK,
		Vector2i(span, span))
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
				continue
			if _house and _house.covers(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
	_stand_in_front()


## The walls, as one static body rebuilt from whatever water is nearby.
##
## There used to be four of them, ringing a square field. Water is not a ring any
## more - it is a river that wanders, a sea with a coast, and ponds in a marsh -
## so the walls are worked out from the ground instead of drawn round it. Not one
## body per cell, though: each row of unwalkable cells is merged into runs first,
## which turns the river into a handful of long rectangles rather than a thousand
## little ones.
func _stream_walls(live: Rect2i) -> void:
	for old in _walls.get_children():
		_walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var solid := x < live.end.x and not _walkable(Vector2i(x, y))
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	_walls.add_child(collider)


func _stream_shoals(live: Rect2i) -> void:
	var spots := []
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if not _decks.has(cell) and World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void: _worked[cell] = next)
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	return _decks.has(cell) or World.walkable(cell)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
func _notice(cell: Vector2i) -> void:
	var zone := World.zone_at(cell)
	if _thought.think(StringName("zona_%d" % zone),
			World.ZONES[zone]["thought"]):
		return
	if zone == World.VADO and _thought.think(&"vado"):
		return
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if zone != World.zone_at(World.START) and _thought.think(&"mapa"):
		return

	for step: Vector2i in _around(1):
		var prop: Harvestable = _props.get(cell + step)
		if prop and prop.workable() and _notice_prop(prop.kind):
			return

	if _notice_water(cell):
		return
	if World.sowable(cell) and not _props.has(cell) and not _crops.has(cell) \
			and _thought.think(&"sembrar"):
		return
	if Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
		return


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA:
			fresh = true
	if not sea and not fresh:
		return false
	if _tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

## Breaks the ground and puts a seed in it. Three things have to be true, and each
## of them is refused somewhere that can say why.
func _on_plant_requested() -> void:
	var cell := _player_cell()
	# Seed only takes where the table says it does, which is the plain and the
	# marsh. The world got fifty times bigger; the farm did not.
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	# Bare hands do not break ground. The hoe has to be *in them*, like the rod
	# for a cast, because a tool you own but have not reached for is a tool you
	# are not using - and it wears, so a field costs more than the seed.
	if _held != Toolkit.HOE:
		_hud.deny_tool()
		_thought.think(&"azada")
		return
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	_wear(Toolkit.HOE)
	var sown := _sowing
	_take_seed(sown)

	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)

	var crop := CropScene.instantiate()
	crop.kind = sown
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return

	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(cell)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the soil tilled - a field
## you cleared once stays a field.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_sound.play(&"recoger")
	_give_seed(still.kind, still.harvest())
	still.queue_free()
	_thought.think(&"cosecha")


## Takes one grain out of the bag, and forgets the crop entirely when that was the
## last one - `_seeds` holds only what you have, like every other dictionary here.
func _take_seed(kind: int) -> void:
	_seeds[kind] -= 1
	if _seeds[kind] <= 0:
		_seeds.erase(kind)
		_sowing = _first_seed()
	_show_seeds()


func _give_seed(kind: int, amount: int) -> void:
	_seeds[kind] = _seeds.get(kind, 0) + amount
	# The first seed you ever see is the one the hoe is set to, so that finding
	# one and sowing it is two actions rather than three.
	if _sowing == Crop.NONE:
		_sowing = kind
	_show_seeds()


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func _first_seed() -> int:
	for kind in Crop.KINDS:
		if _seeds.has(kind):
			return kind
	return Crop.NONE


## Sets the hoe to a crop, if there is any of it left to sow.
func _sow_with(kind: int) -> void:
	if not _seeds.has(kind):
		return
	_sowing = kind
	_show_seeds()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_seeds, _sowing)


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
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired():
		_thought.think(&"cansado")


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Whether any shoal is within casting distance. Asks the world cell by cell
## rather than keeping a list, which is what lets the sea be the size it is.
func _shoal_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step):
			return true
	return false


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	_sound.play(&"hoguera")
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.died.connect(func() -> void: _fires.erase(cell))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_thought.think(&"hoguera_puesta")


## The fire you could lie down beside, or null.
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
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not (_house and _house.covers(cell)) and _lay_bridge(cell):
		return

	if not _house:
		if not _room_for_house(cell):
			_hud.deny_materials()
			return
		if not _pay_for(House.STAGES[House.FLOOR]):
			return
		_found_house(cell)
		_refresh_craft()
		return

	var stage: int = _house.next_stage()
	# You have to be standing in it. A house you can finish from across the field
	# is a menu entry, not a place.
	if stage == House.DONE or not _house.covers(cell):
		_hud.deny_materials()
		return
	if not _pay_for(House.STAGES[stage]):
		return
	_house.advance()
	_refresh_craft()


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		var bridge := Bridge.new()
		bridge.cells = span
		bridge.step = step
		# Under the entities and over the ground, which is exactly where a deck
		# belongs: you walk on it, and it never hides you.
		_ground.add_child(bridge)
		for deck: Vector2i in span:
			_decks[deck] = true
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing, growing or burning on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell) \
				or _fires.has(cell):
			return false
	return true


func _found_house(centre: Vector2i) -> void:
	_house = House.new()
	_house.origin = centre
	_house.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(_house)
	_stand_in_front()
	_ground.lay_floor(House.footprint(centre))


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not Toolkit.can_pay(_carried, costs):
		_hud.deny_materials()
		return false
	if not _has_energy(stage["energy"]):
		return false
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(stage["energy"])
	_sound.play(&"construir")
	return true


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func _helping_tool(prop_kind: int) -> int:
	if _tools.get(_held, 0) <= 0:
		return Toolkit.NONE
	return _held if Toolkit.KINDS[_held]["helps"] == prop_kind else Toolkit.NONE


## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _tools.has(kind):
		return
	_held = Toolkit.NONE if _held == kind else kind
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_tools[kind] -= 1
	if _tools[kind] <= 0:
		_tools.erase(kind)
		if _held == kind:
			_held = Toolkit.NONE
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not Toolkit.affordable(_carried, kind):
		return

	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])

	# Making one you already carry leaves it as good as new instead of handing
	# you a second: two axes of different wear in the same pair of hands is not a
	# decision worth having.
	_sound.play(&"craftear")
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_hold(kind)

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house,
		_seeds, _sowing)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
		_thought.think(&"semilla_hallada")
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return
```

**`scenes/main.tscn`**

```
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" uid="uid://br8dkad2hgwt0" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="PackedScene" path="res://scenes/map_screen.tscn" id="11_map"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="12_jukebox"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("12_jukebox")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Highlight" type="Node2D" parent="." unique_id=1404450633]
script = ExtResource("2_highlight")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```

## Y ahora qué

Ya está: un mundo con sitios, un maestro por dentro, un día que se cierra junto al
fuego, un campo que devuelve más de lo que metiste, un mapa pintado y algo que oír.
Lo que le falta ahora ya no es una pieza, es contenido — más props por zona, más
recetas, algo que hacer con el pescado.
