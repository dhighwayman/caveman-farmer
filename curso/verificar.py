#!/usr/bin/env python3
"""Comprueba que el curso funciona, construyendo el proyecto lección a lección.

Extrae los bloques de fichero del markdown (una línea con solo **`ruta`**
seguida de un bloque de código), aplica las lecciones en orden y ejecuta Godot
sin ventana en cada punto de control. Verifica el texto del curso en sí, no una
copia aparte del código, así que si editas una lección y rompes algo, salta.

    python3 curso/verificar.py

Necesita `godot` en el PATH. Construye en un directorio temporal; no toca el
proyecto.
"""

import os
import re
import shutil
import subprocess
import tempfile
import sys

COURSE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(COURSE)
BUILD = os.path.join(tempfile.gettempdir(), "curso-cavemanfarmer")

BLOCK = re.compile(r'^\*\*`([^`]+)`\*\*\s*\n+```[a-z]*\n(.*?)^```', re.M | re.S)


def lesson_files(path):
    """Returns {path: content}, last occurrence winning."""
    found = {}
    for match in BLOCK.finditer(open(path).read()):
        found[match.group(1)] = match.group(2)
    return found


def set_main_scene():
    """Points project.godot at whichever entry scene exists yet.

    Lesson 9 moves the entry point from the game to the splash screen, so before
    that lesson the splash does not exist and booting it would fail.
    """
    entry = ("res://scenes/splash.tscn"
             if os.path.exists(os.path.join(BUILD, "scenes/splash.tscn"))
             else "res://scenes/main.tscn")
    path = os.path.join(BUILD, "project.godot")
    text = open(path).read()
    open(path, "w").write(
        re.sub(r'run/main_scene="[^"]*"', 'run/main_scene="%s"' % entry, text))


def run_godot(label):
    result = subprocess.run(
        ["godot", "--headless", "--path", BUILD, "--quit-after", "90"],
        capture_output=True, text=True, timeout=180)
    noise = ("Godot Engine", "Metal", "vulkan", "OpenGL", "--- Debug")
    problems = [line for line in (result.stdout + result.stderr).splitlines()
                if line.strip() and not line.startswith(noise)]
    status = "ok " if result.returncode == 0 and not problems else "FAIL"
    print("  [%s] %s" % (status, label))
    for line in problems[:12]:
        print("        %s" % line)
    return status == "ok "


def main():
    shutil.rmtree(BUILD, ignore_errors=True)
    os.makedirs(BUILD)

    # Lesson 0 says to copy the art in, and lesson 1 to set everything through
    # the editor UI, so those two arrive ready-made rather than as file blocks.
    shutil.copytree(os.path.join(REPO, "assets"), os.path.join(BUILD, "assets"),
                    ignore=shutil.ignore_patterns("*.import"))
    shutil.copy(os.path.join(REPO, "project.godot"), BUILD)

    # Any two digits, rather than a range that has to be widened every ten
    # lessons - which is exactly what happened at lesson 20: it was written, it
    # passed nothing, and the summary still said everything was clean.
    lessons = sorted(f for f in os.listdir(COURSE)
                     if re.match(r'^[0-9][0-9]-', f))
    ok = True
    for name in lessons:
        files = lesson_files(os.path.join(COURSE, name))
        for rel, content in files.items():
            target = os.path.join(BUILD, rel)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            open(target, "w").write(content)
        set_main_scene()
        subprocess.run(["godot", "--headless", "--path", BUILD, "--import"],
                       capture_output=True, timeout=300)
        label = "%s  (%s)" % (name, ", ".join(sorted(files)) or "no files")
        ok = run_godot(label) and ok
    print("\n%s" % ("ALL LESSONS RUN CLEAN" if ok else "SOMETHING FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
