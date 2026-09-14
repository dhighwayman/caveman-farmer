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
