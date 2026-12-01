#!/usr/bin/env python3
"""Generates the course's code from the finished game.

The game is the source of truth, and the course has to end byte-identical to it
(`curso/verificar.py` checks). So every lesson's code is *derived*: the version
of a file at lesson N is the finished file with everything the lessons after N
added taken back out, one lesson at a time, from the last backwards. What each
lesson takes out is written in `tools/cortes/NN.py` as a list of operations per
file - `CUTS = {"scripts/main.gd": [drop("func _save"), cut("...", "...")]}` -
which is the same thing as saying what that lesson adds, from where the game
ends rather than from where it starts.

    python3 tools/curso.py check          # every version builds and runs clean
    python3 tools/curso.py check 12       # ...just version 12
    python3 tools/curso.py write          # fills the code into the lessons
    python3 tools/curso.py show 12 scripts/main.gd   # one file at one lesson

A lesson's markdown says where its code goes with markers, which `write` fills:

    <!-- código: scripts/grid.gd -->
    <!-- /código -->

A marker can name members - `<!-- código: scripts/main.gd _ready _process -->` -
to show just those, so prose can go between the parts of one file's change; one
without names shows whatever of that file is left. A lesson that changes a file
with no marker for it, or has a marker for a file it does not change, is an
error rather than a silent gap.
"""

import importlib.util
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
COURSE = os.path.join(ROOT, "curso")
CUTS_DIR = os.path.join(HERE, "cortes")
sys.path.insert(0, COURSE)
import verificar  # noqa: E402

## The files the course builds: everything under these, as in the repository.
TOPS = verificar.CHECKED
## A fragment bigger than this share of the whole file is shown whole instead:
## past that point the reader is better off replacing the file.
WHOLE_PAST = 0.6

LANG = {".gd": "gdscript", ".tscn": "ini", ".txt": "text"}


# --------------------------------------------------------------------------
# Operations
# --------------------------------------------------------------------------

class Gone:
    """The file does not exist before this lesson."""


def gone():
    return Gone()


def cut(old, new=""):
    """Replaces exactly one occurrence of `old` with `new`."""
    def op(text, where):
        n = text.count(old)
        assert n == 1, "%s: %s veces:\n%s" % (where, n, old[:300])
        return text.replace(old, new)
    return op


def drop(*keys):
    """Takes whole members out - `func _save`, `var _bag`, `const REACH` - with
    their comments and the blank lines that separated them."""
    def op(text, where):
        for key in keys:
            items = verificar.parse(text)
            at = [n for n, item in enumerate(items) if item[0] == key]
            assert len(at) == 1, "%s: no encuentro %s" % (where, key)
            n = at[0]
            blank = lambda i: 0 <= i < len(items) and items[i][0] is None \
                and all(l.strip() == "" for l in items[i][1])
            member = lambda i: 0 <= i < len(items) and items[i][0] is not None
            # Packed against a neighbour (`var a` / `var b` on consecutive
            # lines): the blank lines round the group stay where they are.
            if member(n - 1) or member(n + 1):
                del items[n]
            elif blank(n + 1) and n > 0:
                del items[n:n + 2]
            elif blank(n - 1):
                del items[n - 1:n + 1]
            else:
                del items[n]
            text = "".join("".join(lines) for _, lines in items)
        return text
    return op


def lines(*pieces):
    """Takes out the one line containing each piece."""
    def op(text, where):
        for piece in pieces:
            found = [l for l in text.splitlines(keepends=True) if piece in l]
            assert len(found) == 1, "%s: %d líneas con %r" % (where, len(found), piece)
            text = text.replace(found[0], "", 1)
        return text
    return op


def regex(pattern, new="", count=None):
    """Every match of a pattern, for a column taken out of every row of a table.
    `count` says how many matches there must be."""
    def op(text, where):
        found = len(re.findall(pattern, text, re.M | re.S))
        assert found and (count is None or found == count), \
            "%s: %d coincidencias de %r" % (where, found, pattern)
        return re.sub(pattern, new, text, flags=re.M | re.S)
    return op


def node(name, parent=None):
    """Takes a node out of a scene - its section, up to the next one - and
    every node under it."""
    def op(text, where):
        sections = re.split(r'(?=^\[)', text, flags=re.M)
        found = [n for n, sec in enumerate(sections)
                 if re.match(r'\[node name="%s"' % re.escape(name), sec)
                 and (parent is None or 'parent="%s"' % parent in sec.split("\n")[0])]
        assert len(found) == 1, "%s: %d nodos %s" % (where, len(found), name)
        sec = sections[found[0]]
        m = re.search(r'parent="([^"]*)"', sec.split("\n")[0])
        own = name if not m or m.group(1) == "." else m.group(1) + "/" + name
        if not m:
            own = "."
        keep = []
        for n, other in enumerate(sections):
            head = other.split("\n")[0]
            pm = re.search(r'parent="([^"]*)"', head)
            under = pm and (pm.group(1) == own or pm.group(1).startswith(own + "/"))
            if n != found[0] and not under:
                keep.append(other)
        return "".join(keep)
    return op


def ext(id_):
    """Takes an `ext_resource` (or `sub_resource`) line out of a scene by its id."""
    def op(text, where):
        found = re.findall(r'^\[ext_resource [^\n]*id="%s"\]\n' % re.escape(id_), text, re.M) \
            + re.findall(r'^\[sub_resource [^\n]*id="%s"\]\n(?:[^\[\n][^\n]*\n)*\n'
                         % re.escape(id_), text, re.M)
        assert len(found) == 1, "%s: %d recursos %s" % (where, len(found), id_)
        return text.replace(found[0], "", 1)
    return op


# --------------------------------------------------------------------------
# Versions
# --------------------------------------------------------------------------

def load_cuts():
    """Lesson number -> {path: [ops]}."""
    out = {}
    for name in sorted(os.listdir(CUTS_DIR)):
        m = re.match(r"^(\d\d)\.py$", name)
        if not m:
            continue
        spec = importlib.util.spec_from_file_location("corte_" + m.group(1),
                                                      os.path.join(CUTS_DIR, name))
        module = importlib.util.module_from_spec(spec)
        module.__dict__.update(gone=gone, cut=cut, drop=drop, lines=lines, regex=regex,
                               node=node, ext=ext)
        spec.loader.exec_module(module)
        out[int(m.group(1))] = module.CUTS
    return out


def finished():
    """Path -> text of every file the course builds, as the game has it."""
    out = {}
    for top in TOPS:
        for path, _, files in os.walk(os.path.join(ROOT, top)):
            for name in files:
                if name.endswith((".uid", ".import")):
                    continue
                full = os.path.join(path, name)
                out[os.path.relpath(full, ROOT)] = open(full, encoding="utf-8").read()
    return out


def versions(cuts):
    """Lesson number -> {path: text}, from the last lesson back to before the
    first. Version N is the project as it stands at the end of lesson N."""
    last = max(cuts)
    current = finished()
    out = {last: dict(current)}
    for n in range(last, -1, -1):
        for path, ops in cuts.get(n, {}).items():
            assert path in current, "lección %02d: %s ya no existe" % (n, path)
            for op in ops:
                if isinstance(op, Gone):
                    del current[path]
                    break
                current[path] = op(current[path], "lección %02d, %s" % (n, path))
            if path in current:
                # Whatever came off the end, the file still ends in one newline.
                current[path] = current[path].rstrip("\n") + "\n"
        out[n - 1] = dict(current)
    if out[-1]:
        print("  (aún sin lección: %d ficheros)" % len(out[-1]))
    return out


# --------------------------------------------------------------------------
# Blocks
# --------------------------------------------------------------------------

def name_of(key):
    return key.split(" ", 1)[-1]


def anchor(lines):
    """A member reduced to the line that names it, for saying where the next
    one goes: the declaration, and `...` for a body."""
    decl = [l for l in lines if not l.startswith("#")]
    if len(decl) == 1:
        return decl
    return [decl[0], "\t...\n"]


def changes(old, new, only=None):
    """The block of changes that turns `old` into `new`, or None if one cannot
    say it (something was taken out or moved), restricted to the members named
    in `only` when given. Proven by applying it."""
    before = verificar.parse(old)
    after = verificar.parse(new)
    old_members = {k: l for k, l in before if k}
    old_order = [k for k, _ in before if k]
    new_order = [k for k, _ in after if k]
    if set(old_order) - set(new_order):
        return None
    if [k for k in new_order if k in old_members] != old_order:
        return None
    changed = [k for k, l in after if k and old_members.get(k) != l]
    if only is not None:
        changed = [k for k in changed if name_of(k) in only or k in only]
    out = []
    shown = set()
    for n, (key, member) in enumerate(after):
        if key not in changed:
            continue
        if key not in old_members:
            # Where it goes: after the member before it, shown if it is not.
            prev = n - 1
            while prev >= 0 and after[prev][0] is None:
                prev -= 1
            if prev >= 0 and after[prev][0] not in shown:
                if out:
                    out.append("\n\n")
                out.append("".join(anchor(after[prev][1])))
                shown.add(after[prev][0])
            glue = after[n - 1][1] if n > 0 and after[n - 1][0] is None else ["\n"]
            out.append("".join(glue) if out else "")
        elif out:
            out.append("\n\n")
        out.append("".join(member))
        shown.add(key)
    return "".join(out)


def proven(old, fragment, new):
    try:
        return verificar.apply_changes(old, fragment) == new
    except ValueError:
        return False


def block(path, text, fragment=False):
    lang = LANG.get(os.path.splitext(path)[1], "")
    head = "**`%s`**%s" % (path, " (cambios)" if fragment else "")
    return "%s\n\n```%s\n%s```\n" % (head, lang, text)


def blocks_for(path, old, new, markers):
    """The blocks for one file in one lesson, one per marker, in marker order.

    `markers` is a list of member-name lists (None for "the rest"). Returns a
    list of block texts, the same length.
    """
    if old is None or not path.endswith(".gd"):
        assert len(markers) == 1, "%s: un fichero entero va en un solo marcador" % path
        return [block(path, new)]
    named = [set(m) for m in markers if m is not None]
    rest = [m for m in markers if m is None]
    whole = changes(old, new)
    if whole is None or not proven(old, whole, new) or \
            len(whole) > WHOLE_PAST * len(new):
        assert not named, "%s: no se puede partir, va entero" % path
        return [block(path, new)]
    out = []
    current = old
    for marker in markers:
        if marker is None:
            continue
        piece = changes(current, new, set(marker))
        assert piece, "%s: nada cambia en %s" % (path, marker)
        out.append(piece)
        current = verificar.apply_changes(current, piece)
    left = changes(current, new)
    if rest:
        assert left, "%s: el marcador del resto no tiene nada" % path
        out.append(left)
        current = verificar.apply_changes(current, left)
    else:
        assert not left, "%s: falta un marcador para %s" % (path, left[:200])
    assert current == new, "%s: los bloques no dan el fichero" % path
    # Rest goes where its marker is.
    result = []
    pieces = iter(out[:len(named)])
    for marker in markers:
        result.append(block(path, next(pieces) if marker is not None else out[-1], True))
    return result


MARKER = re.compile(r'^<!-- código: (\S+)((?: [^ ]+)*?) -->\n(.*?)^<!-- /código -->\n',
                    re.M | re.S)


def lesson_files():
    return {int(f[:2]): os.path.join(COURSE, f) for f in verificar.lessons()}


def write(vs):
    problems = []
    for n, path in sorted(lesson_files().items()):
        if n not in vs or n - 1 not in vs:
            continue
        text = open(path, encoding="utf-8").read()
        old, new = vs[n - 1], vs[n]
        changed = sorted(p for p in set(old) | set(new) if old.get(p) != new.get(p))
        found = {}
        for m in MARKER.finditer(text):
            names = m.group(2).split() or None
            found.setdefault(m.group(1), []).append(names)
        for p in changed:
            if p not in found:
                problems.append("%02d: sin marcador para %s" % (n, p))
        for p in found:
            if p not in changed:
                problems.append("%02d: marcador para %s, que no cambia" % (n, p))
        made = {}
        for p in found:
            if p in changed:
                if p not in new:
                    made[p] = iter(["**Borra `%s`**\n" % p])
                else:
                    made[p] = iter(blocks_for(p, old.get(p), new[p], found[p]))

        def fill(m):
            p = m.group(1)
            if p not in made:
                return m.group(0)
            return "<!-- código: %s%s -->\n%s<!-- /código -->\n" % (
                p, m.group(2), next(made[p]))
        open(path, "w", encoding="utf-8").write(MARKER.sub(fill, text))
    return problems


# --------------------------------------------------------------------------
# Checking a version
# --------------------------------------------------------------------------

def build(files, root):
    shutil.rmtree(root, ignore_errors=True)
    os.makedirs(root)
    shutil.copytree(os.path.join(ROOT, "assets"), os.path.join(root, "assets"),
                    ignore=shutil.ignore_patterns("*.import"))
    shutil.copy(os.path.join(ROOT, "project.godot"), root)
    for path, text in files.items():
        target = os.path.join(root, path)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        open(target, "w", encoding="utf-8").write(text)
    entry = "res://scenes/splash.tscn" if "scenes/splash.tscn" in files \
        else "res://scenes/main.tscn"
    project = os.path.join(root, "project.godot")
    text = open(project).read()
    open(project, "w").write(
        re.sub(r'run/main_scene="[^"]*"', 'run/main_scene="%s"' % entry, text))


def run(root, *scene):
    result = subprocess.run(
        ["godot", "--headless", "--path", root, "--quit-after", "90", *scene],
        capture_output=True, text=True, timeout=180)
    return verificar.quiet(result.stdout + result.stderr)


def unused(files):
    """Local variables nothing reads: what the editor would underline in yellow,
    and what a cut leaves behind when it takes the only use of one away."""
    out = []
    for path, text in files.items():
        if not path.endswith(".gd"):
            continue
        for key, lines in verificar.parse(text):
            if not key or not key.startswith("func "):
                continue
            body = "".join(lines)
            for m in re.finditer(r'^\s+var (\w+)', body, re.M):
                name = m.group(1)
                if len(re.findall(r'\b%s\b' % name, body)) < 2:
                    out.append("%s %s: %s sin usar" % (path, key, name))
    return out


def check(vs, only=None):
    root = os.path.join(tempfile.gettempdir(), "curso-version")
    ok = True
    for n in sorted(vs):
        if n < 0 or (only is not None and n != only):
            continue
        build(vs[n], root)
        subprocess.run(["godot", "--headless", "--path", root, "--import"],
                       capture_output=True, timeout=300)
        problems = unused(vs[n]) + run(root)
        if "scenes/main.tscn" in vs[n]:
            problems += run(root, "res://scenes/main.tscn")
        print("  [%s] versión %02d (%d ficheros)" % (
            "ok " if not problems else "FAIL", n, len(vs[n])))
        for line in problems[:10]:
            print("        " + line)
        ok = ok and not problems
    return ok


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else "check"
    vs = versions(load_cuts())
    if command == "check":
        only = int(sys.argv[2]) if len(sys.argv) > 2 else None
        return 0 if check(vs, only) else 1
    if command == "show":
        sys.stdout.write(vs[int(sys.argv[2])].get(sys.argv[3], "(no existe)\n"))
        return 0
    if command == "write":
        problems = write(vs)
        for p in problems:
            print("  " + p)
        return 1 if problems else 0
    if command == "files":
        n = int(sys.argv[2])
        old, new = vs.get(n - 1, {}), vs[n]
        for p in sorted(set(old) | set(new)):
            if old.get(p) != new.get(p):
                print("  %s %s" % ("+" if p not in old else "-" if p not in new
                                   else "~", p))
        return 0
    print(__doc__)
    return 1


if __name__ == "__main__":
    sys.exit(main())
