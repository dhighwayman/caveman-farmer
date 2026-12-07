#!/usr/bin/env python3
"""Comprueba que el curso funciona, construyendo el proyecto lección a lección.

Extrae los bloques de fichero del markdown, aplica las lecciones en orden en un
directorio temporal y, en cada lección, arranca Godot dos veces sin ventana: el
juego desde su escena de entrada y la escena del juego en sí (`main.tscn`), que
es la que de verdad compila `main.gd`. Al terminar comprueba que lo construido
es **idéntico, byte a byte, al repositorio**: el curso no es una copia del
juego, es el juego.

    python3 curso/verificar.py            # todas las lecciones
    python3 curso/verificar.py 12         # solo hasta la 12 (sin comparar al final)

Hay tres clases de bloque:

    **`scripts/grid.gd`**                 el fichero entero
    ```gdscript
    ...
    ```

    **`scripts/main.gd`** (cambios)       solo lo que cambia
    ```gdscript
    ...
    ```

    **Borra `scripts/viejo.gd`**          fuera

Un bloque de **cambios** es una lista de miembros de GDScript - funciones,
variables, constantes, señales -, cada uno con los comentarios que lleva
encima. Uno que ya existe con el mismo nombre se sustituye entero; uno nuevo
se pone justo después del que le precede en el bloque o, si es el primero del
bloque, justo antes del que le sigue; y si en el bloque le sigue uno que ya
existía y que estaba justo detrás, las líneas en blanco entre los dos son las del
bloque. Un miembro cuyo cuerpo es solo `...`, o copiado tal cual sin sus
comentarios, no cambia nada: está para decir dónde va el nuevo.

Necesita `godot` en el PATH. No toca el proyecto.
"""

import os
import re
import shutil
import subprocess
import sys
import tempfile

COURSE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(COURSE)
BUILD = os.path.join(tempfile.gettempdir(), "curso-cavemanfarmer")

BLOCK = re.compile(
    r'^(?:\*\*`([^`]+)`\*\*( \(cambios\))?\s*\n+```[a-z]*\n(.*?)^```'
    r'|\*\*Borra `([^`]+)`\*\*\s*$)', re.M | re.S)

## Lo que el curso construye y tiene que acabar igual que el repositorio. El arte
## y `project.godot` no: llegan hechos en las lecciones 0 y 1.
CHECKED = ("scripts", "scenes", "data")

## Un miembro de GDScript empieza con una de estas palabras en la columna 0.
DECL = re.compile(r'^(?:@onready |@export\S* )?(?:static )?'
                  r'(func|var|const|signal|enum|class_name|extends)\b\s*(\w*)')


def blocks(path):
    """The blocks of a lesson, in order: (path, kind, content)."""
    out = []
    for m in BLOCK.finditer(open(path, encoding="utf-8").read()):
        if m.group(4):
            out.append((m.group(4), "borra", None))
        else:
            out.append((m.group(1), "cambios" if m.group(2) else "entero",
                        m.group(3)))
    return out


# --------------------------------------------------------------------------
# Members
# --------------------------------------------------------------------------

def parse(text):
    """Splits a script into glue and members.

    Returns a list of [key, lines]: key None for glue (blank lines and comments
    standing on their own), and "func _ready" and the like for a member, whose
    lines are the comments right above it, its declaration and its body, with
    no blank lines at either end. Joining every item's lines gives the text back.
    """
    lines = text.splitlines(keepends=True)
    items = []
    i = 0
    while i < len(lines):
        decl = DECL.match(lines[i])
        if not decl:
            if items and items[-1][0] is None:
                items[-1][1].append(lines[i])
            else:
                items.append([None, [lines[i]]])
            i += 1
            continue
        # The comments right above it are its own, taken back off the glue.
        comments = []
        if items and items[-1][0] is None:
            glue = items[-1][1]
            while glue and glue[-1].startswith("#"):
                comments.insert(0, glue.pop())
            if not glue:
                items.pop()
        body = [lines[i]]
        i += 1
        # Its body: indented lines, closing brackets in column 0, and the blank
        # lines between them - but not the blank lines after the last.
        while i < len(lines):
            line = lines[i]
            if line.strip() == "":
                j = i
                while j < len(lines) and lines[j].strip() == "":
                    j += 1
                if j < len(lines) and lines[j][0] in " \t":
                    body.extend(lines[i:j])
                    i = j
                    continue
                break
            if line[0] in " \t" or line[0] in ")]}":
                body.append(line)
                i += 1
                continue
            break
        kind, name = decl.group(1), decl.group(2)
        key = kind if kind in ("class_name", "extends") else "%s %s" % (
            "func" if kind == "func" else kind, name)
        items.append([key, comments + body])
    return items


def elided(lines):
    """Whether a member only marks a place: its body is `...`."""
    body = [l for l in lines if not l.startswith("#")]
    return len(body) == 2 and body[1].strip() == "..."


def same_code(lines, existing):
    """Whether a member is written exactly as it is, without its comments: that
    too only marks a place."""
    return not any(l.startswith("#") for l in lines) and \
        lines == [l for l in existing if not l.startswith("#")]


def apply_changes(text, fragment):
    """Applies a block of changes to a script. See the top of this file."""
    items = parse(text)

    def where():
        return {item[0]: n for n, item in enumerate(items) if item[0]}

    after = None
    glue = None
    pending = []
    run_end = None
    for key, lines in parse(fragment):
        if key is None:
            glue = lines
            continue
        at = where()
        if key in at:
            if run_end is not None and at[key] - at[run_end] in (1, 2):
                # New members put between two that were already there: what the
                # block has between the last of them and this one is what goes.
                gap = [[None, glue]] if glue else []
                items[at[run_end] + 1:at[key]] = gap
                at = where()
            run_end = None
            if pending:
                # New members at the top of the block go just before this one.
                seq = []
                for before, new_key, new_lines in pending:
                    if seq and before:
                        seq.append([None, before])
                    seq.append([new_key, new_lines])
                if glue:
                    seq.append([None, glue])
                items[at[key]:at[key]] = seq
                pending = []
                at = where()
            existing = items[at[key]][1]
            if not elided(lines) and not same_code(lines, existing):
                items[at[key]][1] = lines
            after = key
        elif after is None:
            pending.append((glue, key, lines))
        else:
            spot = at[after] + 1
            items[spot:spot] = ([[None, glue]] if glue else []) + [[key, lines]]
            after = key
            run_end = key
        glue = None
    if pending:
        raise ValueError("«%s» es nuevo y no hay nada que diga dónde va" % pending[0][1])
    return "".join("".join(lines) for _, lines in items)


# --------------------------------------------------------------------------
# Building
# --------------------------------------------------------------------------

def apply_lesson(path, root):
    """Writes a lesson's blocks into `root`, and says which files it touched."""
    touched = []
    for rel, kind, content in blocks(path):
        target = os.path.join(root, rel)
        if kind == "borra":
            os.remove(target)
        elif kind == "cambios":
            text = apply_changes(open(target, encoding="utf-8").read(), content)
            open(target, "w", encoding="utf-8").write(text)
        else:
            os.makedirs(os.path.dirname(target), exist_ok=True)
            open(target, "w", encoding="utf-8").write(content)
        touched.append(rel)
    return touched


def lessons():
    # Any two digits, rather than a range that has to be widened every ten
    # lessons - which is exactly what happened at lesson 20 once: it was
    # written, it passed nothing, and the summary still said it was clean.
    return sorted(f for f in os.listdir(COURSE) if re.match(r'^[0-9][0-9]-', f))


def set_main_scene():
    """Points project.godot at the splash screen once there is one."""
    entry = ("res://scenes/splash.tscn"
             if os.path.exists(os.path.join(BUILD, "scenes/splash.tscn"))
             else "res://scenes/main.tscn")
    path = os.path.join(BUILD, "project.godot")
    text = open(path).read()
    open(path, "w").write(
        re.sub(r'run/main_scene="[^"]*"', 'run/main_scene="%s"' % entry, text))


NOISE = ("Godot Engine", "Metal", "vulkan", "Vulkan", "OpenGL", "--- Debug",
         "WARNING: 1 RID", "   at: ")


def run_godot(*scene):
    result = subprocess.run(
        ["godot", "--headless", "--path", BUILD, "--quit-after", "90", *scene],
        capture_output=True, text=True, timeout=180)
    return quiet(result.stdout + result.stderr)


def quiet(output):
    """What Godot said that is worth reading: not its banner, not where in its
    own source a message came from, not leaks at exit, and not the scenes'
    `uid`s - which the editor makes when *you* create a file, so the ones in the
    blocks never match a fresh project, and Godot falls back to the path."""
    return [line for line in output.splitlines()
            if line.strip() and not line.startswith(NOISE)
            and not line.strip().startswith("at: ")
            and "leaked at exit" not in line and "still in use at exit" not in line
            and "invalid UID" not in line]


def compare():
    """Every file the course writes against the repository, both ways."""
    problems = []
    for top in CHECKED:
        built, real = set(), set()
        for base, found in ((BUILD, built), (REPO, real)):
            for path, _, files in os.walk(os.path.join(base, top)):
                for name in files:
                    if not name.endswith((".uid", ".import", ".ysls.json")):
                        found.add(os.path.relpath(os.path.join(path, name), base))
        for rel in sorted(real - built):
            problems.append("falta en el curso: %s" % rel)
        for rel in sorted(built - real):
            problems.append("sobra en el curso: %s" % rel)
        for rel in sorted(built & real):
            if open(os.path.join(BUILD, rel), "rb").read() != \
                    open(os.path.join(REPO, rel), "rb").read():
                problems.append("distinto del repositorio: %s" % rel)
    return problems


def main():
    upto = int(sys.argv[1]) if len(sys.argv) > 1 else None
    shutil.rmtree(BUILD, ignore_errors=True)
    os.makedirs(BUILD)
    # Lesson 0 says to copy the art in, and lesson 1 to set everything through
    # the editor, so those two arrive ready-made rather than as blocks.
    shutil.copytree(os.path.join(REPO, "assets"), os.path.join(BUILD, "assets"),
                    ignore=shutil.ignore_patterns("*.import"))
    shutil.copy(os.path.join(REPO, "project.godot"), BUILD)
    # The Yarn Spinner addon is somebody else's code: lesson 38 copies it in.
    shutil.copytree(os.path.join(REPO, "addons"), os.path.join(BUILD, "addons"))

    ok = True
    for name in lessons():
        if upto is not None and int(name[:2]) > upto:
            break
        try:
            touched = apply_lesson(os.path.join(COURSE, name), BUILD)
        except (ValueError, OSError) as error:
            print("  [FAIL] %s\n        %s" % (name, error))
            ok = False
            break
        problems = []
        # Lessons 0 and 1 set the project up and write no code: nothing to run.
        if os.path.exists(os.path.join(BUILD, "scenes/main.tscn")):
            set_main_scene()
            subprocess.run(["godot", "--headless", "--path", BUILD, "--import"],
                           capture_output=True, timeout=300)
            problems = run_godot() + run_godot("res://scenes/main.tscn")
        status = "ok " if not problems else "FAIL"
        print("  [%s] %s  (%d ficheros)" % (status, name, len(set(touched))))
        for line in problems[:12]:
            print("        %s" % line)
        ok = ok and not problems

    if upto is None:
        problems = compare()
        print("\n  [%s] igual que el repositorio" % ("ok " if not problems else "FAIL"))
        for line in problems[:30]:
            print("        %s" % line)
        ok = ok and not problems
    print("\n%s" % ("TODAS LAS LECCIONES FUNCIONAN" if ok else "ALGO HA FALLADO"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
