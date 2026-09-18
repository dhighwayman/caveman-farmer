#!/usr/bin/env python3
"""Expands <<<path>>> markers in a lesson draft into real file blocks.

The course's rule is that the file blocks are generated from the files rather
than retyped, and then round-tripped through verificar.py's own regex to prove
they come back byte-identical. This does the generating and the round trip.

    python3 tools/expand_lessons.py curso/drafts/*.draft.md

Writes `curso/<name>.md` for each draft. Run `tools/lesson_variants.py` first:
the `@name` markers are the intermediate versions it generates.
"""

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

## Where `@name` markers are looked for: first the versions `lesson_variants.py`
## generated, then the ones that had to be kept by hand - a file the finished game
## no longer has at all, which no removal can produce because there is nothing
## left to remove it from.
VARIANTS = [os.path.join(ROOT, "curso", "build", "variants"),
	os.path.join(ROOT, "curso", "drafts", "kept")]

LANG = {".gd": "gdscript", ".py": "python", ".tscn": "", ".md": ""}

MARKER = re.compile(r'^<<<(\S+?)(?:\s+as\s+(\S+))?>>>$', re.M)
BLOCK = re.compile(r'^\*\*`([^`]+)`\*\*\s*\n+```[a-z]*\n(.*?)^```', re.M | re.S)


def source_of(name):
    """A marker is either a repo path, or @name for an intermediate version."""
    if not name.startswith("@"):
        return os.path.join(ROOT, name)
    for folder in VARIANTS:
        path = os.path.join(folder, name[1:])
        if os.path.exists(path):
            return path
    raise SystemExit("no such intermediate version: %s (looked in %s)"
                     % (name[1:], " and ".join(VARIANTS)))


def expand(draft, wanted):
    """Substitutes the markers, recording what each block should contain.

    The alias form (`@main_v1.gd as scripts/main.gd`) is how an intermediate
    lesson hands out a file that the finished game no longer has, so the round
    trip has to check against the *source*, not against the path it is written
    under.
    """
    def one(match):
        name, alias = match.group(1), match.group(2)
        path = alias or name
        body = open(source_of(name)).read()
        wanted.append((path, body))
        return "**`%s`**\n\n```%s\n%s```" % (
            path, LANG[os.path.splitext(path)[1]], body)
    return MARKER.sub(one, draft)


def main():
    for draft in sys.argv[1:]:
        wanted = []
        text = expand(open(draft).read(), wanted)
        out = os.path.join(ROOT, "curso",
                           os.path.basename(draft).replace(".draft", ""))
        if os.path.dirname(os.path.abspath(out)) == os.path.dirname(os.path.abspath(draft)):
            raise SystemExit("%s: a draft must not live in curso/ itself" % draft)
        open(out, "w").write(text)
        found = BLOCK.findall(text)
        if len(found) != len(wanted):
            raise SystemExit("%s: %d blocks in, %d back out"
                             % (out, len(wanted), len(found)))
        for (path, body), (back_path, back) in zip(wanted, found):
            if path != back_path or body != back:
                raise SystemExit("ROUND TRIP FAILED for %s in %s" % (path, out))
        print("wrote %s (%d lines, %d file blocks)"
              % (out, text.count("\n"), len(found)))


if __name__ == "__main__":
    main()
