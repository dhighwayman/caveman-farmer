# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A small top-down pixel-art farming game in Godot 4 (`4.8`, `brew install --cask godot`),
**and** a Spanish-language course that builds it from nothing, one lesson at a time.
The two are the same code. Treat `curso/` as part of the deliverable, not documentation.

`README.md` is in English and explains *why* each decision was made; the course
(`curso/*.md`) is in Spanish and explains *how* to do it in the editor. Both are
worth reading before changing anything they cover.

## Commands

```bash
godot --headless --import                 # (re)import assets after adding art
godot --headless --quit-after 200         # boot the game; clean output == no errors
python3 curso/verificar.py                # rebuild the course lesson by lesson and run Godot at each checkpoint
python3 tools/import_art.py inspect art_src/foo.png   # raw art -> game-ready sprite
python3 tools/make_font.py                # redraw the pixel font atlas
python3 tools/import_audio.py             # trim, de-pad and normalise the sound effects
python3 tools/make_icons.py               # redraw the hand-authored icons (fish, rod, hoe)
python3 tools/make_icons.py preview       # ...as text, to check the pixel grid
python3 tools/make_villagers.py           # redraw the placeholder villagers (skips the PixelLab ones)
python3 tools/make_villagers.py preview 3 # ...one of them as text
python3 tools/villager_prompts.py         # the Nano Banana orders, one villager per row
python3 tools/villager_prompts.py 13      # ...the three sheets to ask for, for one
python3 tools/pixellab.py art_src/pixellab/caveman                       # what a PixelLab export holds
python3 tools/pixellab.py art_src/pixellab/caveman Walking player_walk.png \
    east south-east south south-west west north-west north north-east   # ...as a sheet, at its own size
python3 tools/pixellab.py art_src/pixellab/caveman Walking east south north  # ...or as strips for import_art.py
python3 tools/pixellab.py tileset art_src/pixellab/tilesets/tileset_plain.png tileset_plain.png  # a ground tileset (Godot export)
python3 tools/pixellab.py objects art_src/pixellab/objects props.png stump "tree_pine@swaying+tree_pine@shaking" ...  # objects, one row per look (full command in lesson 32)
python3 tools/pixellab.py objects art_src/pixellab/objects decor.png "plain_cluster_of_small_white_daisies+plain_cluster_of_small_white_daisies_2+plain_cluster_of_small_white_daisies_3+plain_cluster_of_small_white_daisies_4+plain_yellow_dandelions+plain_yellow_dandelions_2+plain_yellow_dandelions_3+plain_small_purple_wildflowers+plain_small_purple_wildflowers_2+plain_small_purple_wildflowers_3"  # ground adornments, a row per zone
python3 tools/pixellab.py objects art_src/pixellab/objects bridge.png "bridge_a+bridge_b"  # two pieces of deck
python3 tools/pixellab.py objects art_src/pixellab/objects house.png house_1 house_2 house_3  # the 5-cell house, three stages
python3 tools/pixellab.py art_src/pixellab/caveman48 walk_v3,walk_v3_tool_0,walk_v3_tool_1,walk_v3_tool_2,walk_v3_tool_3,walk_v3_tool_4 player_walk.png \
    east south-east south south-west west north-west north north-east   # the walk at 48: bare hands, then each tool (v3, 9 frames, specks cleared)
python3 tools/pixellab.py actions art_src/pixellab/caveman48 player_actions.png raises,bends,crouches,axe,pick,grip_cast,kneels,grip_wait,hoe east south-east south south-west west north-west north north-east
godot --headless --script res://tools/draw_map.gd   # redraw assets/ui/map.png from the world (after changing geography)
python3 tools/pixellab.py art_src/pixellab/ameka48 Walking villager_00.png \
    east south-east south south-west west north-west north north-east   # a villager, same canvas, same rows
```

**Everyone is drawn on PixelLab's 48-pixel canvas** — the caveman and every
villager — because they are one species and so one height (about 45 px, on
32-px tiles). Generate a new villager as a v3 character at `size: 48` with the
caveman's prompt and a different description, animate it with the
`walking-8-frames` template, and export; frame 0 of that template is the idle
pose in every row, which is all `STANDING` says. The `caveman`/`caveman2`
exports are the old 64-pixel drawing and are kept only as history.

`import_art.py` subcommands: `inspect`, `character`, `villagers`, `tiles`, `crops`, `actions`,
`tools`, `long`, `props`, `ground`, `terrain`, `house`, `screen`, `emblem`,
`icons`, `tool_icons`, `button_icons`, `edges` (the last takes no file). `ground` and `terrain`
are the same code over two name lists, because a generator draws four or five
ground panels well and ten badly, and the batch is what shares a palette; `long`
is the third character sheet, for the two actions that are not blows.

The sheet commands take **several sources as one batch** — `character` wants side,
front and back — which is what makes them share a palette and a cell; `character`
also measures its scale per source, because the generator does not draw the same
character the same size twice. `villagers` wants those same three plus the number
of the villager it replaces (it predates the PixelLab villagers, whose sheets
come from `pixellab.py` instead), and is the one command that does **not** get to pick
its own cell: 26x36 is handed to it, because the sheet it writes has to stand in a
crowd of the ones `make_villagers.py` drew and drop into the same `Sprite2D`. Its
`frame_h` is where age lives — 34 fills the cell like an adult, 25 is a child — and
the numbers to match are `make_villagers.AGES`' `tall` column. Every default is the
size this game uses, so a bare run reproduces the committed asset. Never hand-edit anything in `assets/` — regenerate it from
`art_src/` (which is gitignored: 13 MB the game never loads).

Two traps when adding an importer mode:

- **`key_background` only keys a *neutral* backdrop**, and that restriction is
  load-bearing — it is what stops the flood eating warm browns inside sprites. When
  a sheet comes back on a warm grey, use `key_backdrop`, which measures the
  border's median colour instead of assuming grey. Do not widen `SAT_TOL`: every
  existing asset was imported under it.
- **Check new textures tiled 3x3, not as a single file.** A crop that grazes a
  panel's dark outline leaves specks the quantiser keeps, and they then repeat
  across the whole surface — invisible at 32x32, obvious when tiled.

### Verifying a change

There is no test framework. Verification is: **the game boots clean headless**,
**`verificar.py` passes all checkpoints**, and for anything with behaviour, a
throwaway driver script:

```bash
# a temporary file at the project root, `extends SceneTree`, with `_initialize() -> void: _run()`
godot --headless --fixed-fps 60 --script res://scratch.gd
```

Two traps that will waste your time:

- **`--fixed-fps 60` is not optional** when the thing under test involves
  `_physics_process` (any player action). Headless runs idle frames far faster
  than real time, so physics barely steps and animations never finish.
- Nodes added to `root` from `_initialize()` do **not** run `_ready()` until the
  first frame. `await process_frame` twice before touching `@onready` fields, or
  you get `Nonexistent function ... in base 'Nil'`.

`_draw()` *does* run under `--headless`, so drawing code is exercised. To look at
layout, render to PNG instead of opening a window (the project is fullscreen):
`godot --windowed --resolution 960x540 --script res://scratch.gd` and save
`root.get_texture().get_image()` after `await RenderingServer.frame_post_draw`.

Delete the driver script when done.

## The course is the source of truth

`curso/verificar.py` extracts every block of the form

    **`path/to/file.ext`**

    ```lang
    ...contents...
    ```

from the lesson markdown, applies the lessons in order into a temp directory, and
runs Godot at each checkpoint. **The last lesson's blocks must be byte-identical to
the files in the repo** — intermediate lessons only have to run clean, so a lesson
does not need updating just because a later one changed the same file. So:

- Changing a `.gd` or `.tscn` means writing or updating a lesson that contains its
  full final contents. Generate those blocks *from* the real files rather than
  retyping them, then round-trip them through the same regex to prove they match.
- Do not put `**`some inline code`**` immediately before a fenced block; the
  extractor will treat it as a file path and write a junk file.
- Lesson numbering drives everything (`^[0-9][0-9]-`, so a lesson that is not
  two digits is silently not run); the index lives in
  `curso/README.md`.

`project.godot` is copied from the repo at the start of the build, so input-map
additions are available to every checkpoint. Lessons still have to *tell* the
reader to add them (see lesson 1's Input Map table for the format).

## Architecture

**The world is a function, not a structure.** `scripts/world.gd` answers what any
of the 280x280 cells is — zone, ground tile, what grows there, whether there are
fish under it — from about fifteen numbers, without being asked first and without
storing anything. That is what makes the world fifty times the old field's area at
no cost: `ground.gd` draws the ~600 cells the camera can see, `main.gd` keeps prop
nodes and colliders for a 50x50 square around the player (keyed on the **chunk**,
not the cell, because you cross a cell four times a second and there is almost
never anything to do), and both are free to forget, because asking again gives the
same answer. `_wave` is how a river wanders without being remembered. Never add a
loop over the whole world: `_stream`'s live rect and `ground.gd`'s visible rect are
the only two places allowed to iterate cells, and both are bounded.

**One script owns state.** `scripts/main.gd` is the **only** place that spends
energy, spends materials, mutates what you carry, or writes down what you changed
about the map. That last one is `_worked`: cell → what is there now, one entry per
cell you have actually touched. It exists because `World` can say what *should* be
standing somewhere but not what you did to it, which is also why `Harvestable`
emits `became` — without it, walking away from a felled tree and back found it
standing again. Everything else reports upwards by signal: a prop emits `gathered`,
the HUD forwards `tool_picked`. Nothing reaches down into another node's children.

**Variants are rows in a table, not branches.** Nine tables carry almost all of
the game's content, and they are the pattern to follow for a tenth:

| Table | Holds |
| --- | --- |
| `Harvestable.KINDS` | the six props: hits, energy, action, yield, what it becomes, whether it blocks, which `LOOKS` rows it is drawn as |
| `Clock.PHASES` | the eight moments of the day: name, tint, night |
| `Toolkit.KINDS` | the five tools: cost, durability, harvestable helped, gesture |
| `Crop.KINDS` | the four crops: how many days they take, how much they give back, grain colour |
| `House.STAGES` | the shelter's three stages: materials, energy, the gesture it is built with and what flies off |
| `World.ZONES` | the thirteen zones: ground, walkable, sowable, fish, scatter, note |
| `Player.ACTIONS` | the ten actions: fps, first frame, loops, hold, which frame lands, what it runs into (and, optionally, whose rows it plays, backwards, after a lead) |
| `Thought.HINTS` | the whole tutorial, one line each, and which key it teaches |
| `Sound.CLIPS` | the fifteen effects: the file, and how loud it is next to the others |

A kind's *number* doubles as its quick-bar slot or its row in `crop.png` (props are the exception: several looks per kind, from `Harvestable.LOOKS`, picked per cell),
so there is no lookup to keep in sync — and the quick bar holds two tables at once
for that reason: five tools on `1`-`5`, four crops on `6`-`9`, one `ToolSlot` that
reads whichever `holds` says. `Player.ACTIONS` follows it again: all nine drawn actions are on one PixelLab sheet (`WAKE` borrows `REST`'s rows, backwards)
(`player_actions.png`, from `pixellab.py actions`), eight rows each in heading
order, so an action's row is its number times eight plus the heading and nothing
is mirrored. Its columns are what the two slow actions needed (`fps`, `from`,
`loops`, `holds`, `lands`, `then`) instead of a second animation system. `then` is
what makes a cast run into a wait while staying one action to everything else,
because exactly one `action_hit` comes out of a chain and it comes out at the end.

`World.ZONES` is the one to copy when adding somewhere to go. Its `finds` column
has exactly the shape the old field's `SCATTER` had — a zone *is* a scatter, which
is why "the forest is where the trees are" needed no new machinery — and its `walk`
column is what makes something scenery rather than a resource, because the active
cell is the one under your feet: a tree you cannot stand in is a tree you cannot
fell. That one column deleted `_build_treeline` outright.

Adding a variant should be one row.

`Toolkit.KINDS[…]["helps"]` points at a `Harvestable` kind and `["acts"]` at a
`Player` action — the axe does not know how to chop, it knows it halves the price of
a `TREE` and that it is swung like *that*. The discount and the animation are chosen
in the same `if`, because they answer the same question. `Harvestable.GONE` and
`Player.NONE` (both `-1`) are the "matches nothing" values, which is why a tool
that helps with no harvestable needs no special case. The hoguera is the one to
read for how far those columns stretch: `uses: 1` because its only job is being put
down, and `acts: Player.PLANT` because setting a fire down is the same crouch as
pushing in a seed. It also needs no key — with it in your hands, the gather key
plants it, the same trick the rod already pulled.

**Small UI is drawn, not imported.** `energy_bar.gd`, `clock_dial.gd`,
`tool_slot.gd`, `bubble.gd`, `lesson.gd` and `notice.gd` all draw in `_draw()`. This is deliberate: a
`_draw` that walks the table cannot fall out of step with it the way a hand-made
image can. The tool icons were drawn too and are now imported (`import_art.py
tool_icons`, a column in `Toolkit.KINDS`) — not a reversal but the same rule
applied: once the caveman holds the tools in `player_tool.png`, a line-drawn axe
beside a sprited mallet *is* the thing falling out of step. They are imported at
22x20, the size `ToolSlot`'s box is in both the quick bar and the workshop, and
drawn centred, so nothing is ever scaled at runtime.

**Three ways of saying something, and they are not interchangeable.** A
**lesson** (`lesson.gd`) is a rule: it pauses the tree and waits for its own key,
so it cannot be missed. A **thought** (`bubble.gd`) is something he notices: a beat
of slow motion, then it drifts off. A **notice** (`notice.gd`) is a place: a banner
that fades itself out, no key, no pause. Which of the first two a `Thought.HINTS`
row gets is its `press` column; places never reach `thought.gd` at all, their words
living in `World.ZONES`. **Lessons are switched off for now** — `Thought.TEACHING`
is `false`, so a row with a key is declined rather than shown — while what the game
should teach and what it should let you find is still open. Thoughts and notices are
unaffected, and the rows stay in the table because the table is the only record of
which key goes with which moment. Lessons are also rationed — `Thought.APART` declines one
that would land too soon after the last, and a declined hint is *re-offered* rather
than queued, because a queue delivers the same wall a few seconds later.

**Overlays are self-contained `CanvasLayer` scenes** — `quit_dialog.tscn`,
`craft_menu.tscn`, `instructions.tscn` — each with `open()`/`close()`, and
`process_mode = Always` if it pauses the tree. Four rules learned the hard way:

- Godot delivers `_unhandled_input` **bottom-up**: later siblings see the key
  first. Overlays are instanced *after* `QuitDialog` so they can consume `Esc`
  before it opens the quit dialog. Always `set_input_as_handled()`.
- An overlay that pauses the tree must close *itself*. A paused node gets no
  input, so `main.gd` can open the workshop but cannot hear the key that closes it.
- `get_tree().paused = false` **before** `change_scene_to_file`. Pausing belongs
  to the tree, not the scene, so a menu arrived at from a paused game draws
  perfectly and responds to nothing.
- Restore `gui_get_focus_owner()` on close, or the keyboard dies on a menu whose
  focus is on a hidden button.

**Grid.** 32x32 tiles, axis-aligned, cell `(0,0)` centred on the world origin, so
`world_to_cell` shifts by half a tile before flooring. The active tile is the one
under the player's feet **and then the one he faces**, in that order — `_target`.
It used to be only the first, and props carried no collider because of it; the two
things drawn standing up (`solid` in `Harvestable.KINDS`) now block the way, so
`facing_step` is what reaches them. Underfoot still wins where it applies, which is
what keeps tool actions — tilling, casting, banking a fire — on the cell you are
standing on. Three things fall out of that and all three bit: turning on the spot
counts as arriving somewhere (pressed against a tree your cell never changes
again), felling has to rebuild the walls (`became`), and `_walkable` must make the
same exclusions `_stream_props` does or there is an invisible tree in your hut. Depth is `y_sort_enabled` on
`Entities`, and because working something means standing *in* it, the two sprites
tie on `y`; a Y sort breaks ties by child order, so `_stand_in_front()` keeps the
player last. Call it after adding anything to `Entities`.

**Reachability.** `Grid.in_bounds` used to answer three questions at once; they are
now three columns. `World.walkable` is where your feet can be, `World.sowable` is
where seed takes — the plain and the marsh, and nowhere else, because the world got
fifty times bigger and the farm is still the farm — and a zone's `fish` percentage
is where you can cast. Water gets colliders rather than the field getting a fence:
`_stream_walls` sweeps each row of the live square into **runs** of unwalkable
cells, one rectangle per run, so the river is a handful of long boxes instead of a
thousand little ones. `main.gd`'s `_walkable` is `World.walkable` plus the one thing
the ground cannot know about, which is the planks a `Bridge` has laid over it.

The river is the map's one real wall, and it has two kinds of door: `World.FORDS`,
two stretches where it runs shallow, and a bridge you lay yourself from the bank
with `B`, priced per cell and capped at `MAX_SPAN` so the fords stay worth knowing.

**Ground is two-faced.** Every walkable zone's `ground` is a PixelLab tileset in
Godot's blob layout (12x4 tiles of 64 px): a poor face and a rich one, and every
way the rich can sit against the poor. Cells are grouped in 2x2 **patches**, the
patch picks its tile from which of its eight neighbours are rich (`World.BLOB`,
read off the art; PixelLab omits masks 119 and 221, which `_tile_for` builds from
quarters), and each cell draws its quarter — so nothing is scaled. Which patches
are rich is three octaves of value noise against the zone's `lush` column, and
`lush` is a threshold, not a percentage. `_bare` memoises the noise: without it
a screen of ground cost 41 ms instead of 24. Water and the canopy are still single
32x32 tiles, and `ground_of` tells them apart by size.

**Transitions.** Only the river and the sea get a bank, and it is a quarter of a
`tileset_shore.png` tile per cell (`World._bank`): the quarter covering the most of
the water in the cell's eight neighbours, from the tile with exactly that water
against that corner. Per cell, not per patch, because the river is decided per cell
and a bank drawn a patch at a time would put water on cells you can walk on. Water
itself is that tileset's poor face (`lush` 0). Every other frontier is **drawn**,
not tiled: each cell stays its own zone, and `ground.gd`'s `_frontier` lays a
ragged polygon of the neighbour's ground a few pixels into it (`draw_polygon`, the
neighbour's own tile mirrored across the shared edge so there is no seam). Land
reaches into water (round ponds) and half as far into a bank; between two lands the
higher zone number reaches into the lower. `World.look_of` is what "different"
means (zone, or `BANKED`). Two traps: `draw_polygon` silently draws nothing for a
polygon with a repeated point, and its `uvs` are normalised, not pixels. The deep
forest's fringe against water is the one old 24-frame strip left.

**The map is drawn from the world.** `tools/draw_map.gd` averages every cell's
`ground_of` tile down and stamps the woods' and quarry's props, writing
`assets/ui/map.png` (420x420, `Chart.STEP`/`ZOOM`). Rerun it after changing
geography; it is the only loop over the whole world, and it is offline.

**The clearing, the hearth and building.** `World.in_clearing` (radius
`World.CLEARING` round `START`) has no props: it is where the village goes.
`World.HEARTH` is a `Campfire` with `everlasting`, placed in `_ready` before any
load; a new game starts with `Player.WAKE` beside it. The house is 5x5
(`House.SIZE`) and starts empty; `B` pays for a stage and `_raise` walks him round
`House.ROUND` with `Player.walk_to`, raising the stage a quarter per side
(`House.rise`). `_building` blocks all input meanwhile.

**The opening shot.** A new game's `_wake` adds an `Intro` (`scripts/intro.gd`, a
`CanvasLayer` built in code, `PROCESS_MODE_ALWAYS`) and pauses the tree until it
emits `revealing`; then it unpauses, plays `Player.WAKE`, sets the camera to
`Intro.handover_zoom()` with an `offset` that puts the game's fire where the
painted one is (`Intro.landing()`, so the dissolve is one fire), and after
`Intro.REVEAL` tweens zoom to 1 and offset to 0. The shot is drawn at 320x180 and scaled x3: sky, stars,
clouds and smoke in code, mountains and moor from two PixelLab `create_image_pro`
images (`assets/intro/`, originals in `art_src/pixellab/intro/`, used as-is),
asked for with a native-scale crop of a game screenshot as the style image.
Depth is each layer's own `*_TRAVEL`; the push-in is one `draw_set_transform`
round `Intro.FIRE`. Fires block the way with a box, `Campfire.FOOTPRINT`, added in
`_stream_walls` (and on `_place_fire`); `_walkable` is false on a fire cell. Any key skips to the reveal and is swallowed. Loaded games
never see it.

**Bodies and tracks.** Villagers carry a `StaticBody2D` disc at the feet
(`villager.tscn`'s `Body`); they never step into the player's cell
(`main.gd`'s `_room_for_folk` is their `can_stand`) and, blocked on a path, wait
`Villager.BLOCKED` seconds and re-plan. Footprints are `Tracks` (a child of the
ground): anyone who emits `stepped` on `Player.FOOTFALLS` frames leaves one,
fading over `Tracks.LIFE`, none on planks.

**Crops grow in game days.** `Crop.KINDS`' `days` is sowing-to-ripe in
`Clock.DAY`s; a crop holds the `clock` and the `sown` time and works its stage
out from `clock.now()`, so a slept night counts. A save stores `[kind, sown]`;
`_load` resumes the clock before the crops and converts the old
`[kind, stage, elapsed]` form.

**Routines are data, not code.** The one exception to "variants are rows in a
`const` table": `Routine` reads `data/lugares.txt` (name -> `x,y`) and
`data/rutinas/<name, lowercase, no accents>.txt` (`Momento: lugar hace`, one line
per `Clock.PHASES` moment that changes anything; unlisted moments inherit the one
before, round the clock). They are meant to be edited by hand, in Spanish, as
villagers are added. `Routine.DOES` is the verb table (`pasear`, `quieto`). A
villager is streamed in at its routine's place for the current phase (not at
`home`), and `_send_folk` (on `phase_changed`) calls `Villager.go`, a BFS bounded
by `DETOUR`. Bad lines `push_warning` with file:line and are skipped. When the
game is first exported, `data/*.txt` must be added to the export's include filter
— they are not resources.

**The rod is drawn too.** `rod.gd` puts a stick, line and float in the fists of the
`grip_cast`/`grip_wait` rows (`HANDS`, one point per heading); PixelLab could not
draw one rod reliably and no picture can aim a line at the water you cast at.
**The walk carries the tool in your hands**: `player_walk.png` is six walks stacked
(bare, then `Toolkit.KINDS` order), and `Player.holding` picks the block. The walks are PixelLab
`v3` animations ("legs stepping clearly apart", "keeps holding the axe"), not the
`walking-8-frames` template, which merged the far leg into the near one sideways
and dropped the tool on the far side: 9 columns (`Player.WALK_FRAMES`), frame 0
standing, 1-8 the looped stride, footfalls on `Player.FOOTFALLS`. Villagers are
still on the template (8 frames, their own `FOOTFALLS`). `pixellab.py` clears
patches under `SPECK` pixels from character sheets (`despeck`).

**The tutorial is a table, and it lives where the knowledge already was.**
`thought.gd` holds `HINTS` and `think(id)`, which returns whether the line was
news — that is what lets `main.gd`'s `_notice` try several in order of importance
and say only the first, so arriving somewhere with a tree beside you is one thought
rather than two. Every trigger is a line in a function that already knew: tiredness
fires from `_spend` (the only way energy leaves is the only thing that can notice it
has run out), the axe from the `await` after a bare-handed swing felled something, a
zone's line from `World.ZONES` itself. Do not give the tutorial state of its own,
and keep every line first person — he works things out, he does not instruct.

**Dictionaries are the answer.** `_props`, `_crops`, `_tools` and `_seeds` hold only what
exists; an exhausted entry is *erased* rather than left at zero, so `has()` is the
question and there is no "or is it zero" to remember at each call site.

**One number, one owner.** Where two things must agree, one reads the other rather
than both holding a copy: `main.gd` takes its tiredness threshold from
`EnergyBar.WARN`, and both the workshop's greyed-out button and the refusal behind
it call `Toolkit.can_pay`. A UI that warns at one threshold while the rules use
another is a UI that lies.

**Costs are checked in full before anything is spent.** `_pay_for` tests materials
*and* energy up front, because charging one and failing the other leaves the player
paying twice for the same thing.

**World-art is PixelLab's, drawn at its own size.** Props (`props.png`, rows in
`Harvestable.LOOKS`), crops (`crop.png`), the fire (`campfire.png`), the house's three
stages (`house.png`; `hut.png` is the old 3-cell one, kept for earlier lessons) and the bursts (`fx.png`, played by `Puff`) all come out of
`pixellab.py objects`, which lines every piece up on its own base and prints the
`offset` (for a `Sprite2D`) or the `BASE` (for a node that draws itself). The fire
still draws its **glow** in code, on its own beat, so the flame's nine-frame loop
never lines up with anything. `bridge.gd` lays one PixelLab
piece of deck per cell (`bridge.png`), turned a quarter for a north-south span.
**Adornments** (`World.ADORNS`, `decor.png`) are flowers and the like that are only
walked over: no body, but a `Sprite2D` each, Y-sorted in `Entities/Flowers` so
they stand in front of his feet. `ground.gd` makes and frees them for exactly the
cells it draws (`_show_flowers`, `_blooms`), keeps them off props, banks, the
house and fires (`Ground.cover`) and tilled soil. They grow in **meadows**: density is value noise
(`World.MEADOWS`) against each zone's `meadow`/`thick`/`stray`, and a coarser
field picks one dominant species per meadow (`kinds` is pictures per species).

## Constraints that bite

- **The pixel font has 103 glyphs.** ASCII minus `@ $ ^ { } | ~ \`` plus
  `¡¿ÁÉÍÑÓÚÜáéíñóúü`. No `·`, no `«»`, no dashes beyond `-`. A missing glyph
  renders as an empty box. Check any new UI string against `assets/ui/font.fnt`.
- Viewport is 960x540, with `aspect = expand` and `scale_mode = fractional`.
  Those are **two** settings answering different questions — how big the logical
  viewport is, and what it is multiplied by — and getting one right leaves black
  borders anyway: `integer` floored a 3.75 factor to 3 and put 36% of a laptop
  screen in black while every setting read correct. Diagnose this by measuring
  `root.get_texture().get_image().get_size()` against
  `DisplayServer.window_get_size()`, never by dividing the settings. There is no
  window size override: 1920x1080 is bigger than many laptop panels.
  Detail and framing are one decision, not two.
- User-facing text is **Spanish**; code, comments and `README.md` are **English**.
- Comments explain *why*, at the density of the surrounding files — load-bearing
  decisions get a sentence, obvious code gets nothing.
