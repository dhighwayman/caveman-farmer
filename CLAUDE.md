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
godot --headless --quit-after 200         # boot to the menu; clean output == no errors
godot --headless --quit-after 200 res://scenes/main.tscn   # ...and the game itself: the plain boot never loads main.gd
godot --headless --import                 # also after adding a script with a new class_name, or the class is "not declared"
python3 curso/verificar.py                # rebuild the course lesson by lesson and run Godot at each checkpoint
python3 tools/curso.py check               # the course's code, generated from the game (see below)
python3 tools/import_art.py inspect art_src/foo.png   # raw art -> game-ready sprite
python3 tools/make_font.py                # redraw the pixel font atlas
python3 tools/import_audio.py             # trim, de-pad and normalise the sound effects
python3 tools/make_icons.py               # redraw the hand-authored icons (fish, rod, hoe)
godot --headless --script res://tools/share_icons.gd   # one picture per material: after glyphs, make_icons or import_art icons
python3 tools/make_icons.py preview       # ...as text, to check the pixel grid
python3 tools/pixellab.py art_src/pixellab/caveman                       # what a PixelLab export holds
python3 tools/pixellab.py art_src/pixellab/caveman Walking player_walk.png \
    east south-east south south-west west north-west north north-east   # ...as a sheet, at its own size
python3 tools/pixellab.py art_src/pixellab/caveman Walking east south north  # ...or as strips for import_art.py
python3 tools/pixellab.py tileset art_src/pixellab/tilesets/tileset_plain.png tileset_plain.png  # a ground tileset (Godot export)
python3 tools/pixellab.py objects art_src/pixellab/objects props.png "tree_broadleaf@swaying+tree_broadleaf@shaking+tree_broadleaf@tips" \
    "tree_pine@swaying+tree_pine@shaking+tree_pine@tips" "tree_oak@swaying+tree_oak@shaking+tree_oak@tips" stump_broadleaf logs \
    "boulder+boulder@shakes&boulder_worn_1&boulder_worn_2&boulder_worn_3" stones "grass@swaying" stubble stump_pine stump_oak  # the props (`&` = same canvas as the piece before)
P=plain_small_purple_wildflowers@noddin; python3 tools/pixellab.py objects art_src/pixellab/objects decor.png \
    plain_cluster_of_small_white_daisies@swaying plain_cluster_of_small_white_daisies_2@swaying \
    plain_cluster_of_small_white_daisies_3@swaying plain_cluster_of_small_white_daisies_4@swaying \
    plain_yellow_dandelions@swaying plain_yellow_dandelions_2@swaying plain_yellow_dandelions_3@swaying \
    "$P#0!+$P#1!+$P#2!+$P#3!+$P#3!+$P#5!+$P#6!+$P#7!+$P#8!" \
    plain_small_purple_wildflowers_2@swaying plain_small_purple_wildflowers_3@swaying  # the flowers, a row each, swaying (`!` = specks cleared; frame 4 had one stuck to a blade)
python3 tools/pixellab.py art_src/pixellab/rabbit32 rotations,hop critter_rabbit.png \
    east south-east south south-west west north-west north north-east   # an animal: 8 rows standing, then 8 of the move (squirrel32: rotations,running)
python3 tools/pixellab.py tileset art_src/pixellab/tilesets/tileset_road.png tileset_road.png   # paths (tileset_crag.png the same: crags)
python3 tools/pixellab.py objects art_src/pixellab/objects bridge.png "bridge_a+bridge_b"  # two pieces of deck
python3 tools/pixellab.py objects art_src/pixellab/objects house.png "home_00&home_01&home_02&home_03&home_04&home_05&home_06&home_07&home_08&home_09&home_10&home_11&home_12"  # the house, a picture per blow
python3 tools/pixellab.py objects art_src/pixellab/objects workshop.png "carp_0&carp_1&carp_2&carp_3&carp_4&carp_5&carp_6"  # Urko's workshop, two pictures a stage
python3 tools/pixellab.py art_src/pixellab/urko48 Walking villager_20.png east south-east south south-west west north-west north north-east  # Urko
python3 tools/pixellab.py objects art_src/pixellab/objects stoneyard.png "home_00&cant_1&cant_2&cant_3&cant_4&cant_5&cant_6"  # Tarsa's stoneyard
python3 tools/pixellab.py art_src/pixellab/tarsa48 Walking villager_21.png east south-east south south-west west north-west north north-east  # Tarsa
python3 tools/pixellab.py objects art_src/pixellab/glyphs ui/glyphs.png "house&wood&stone&herb&plot&arrow&plus&axe&pick&hoe&rod&fire&sleep&energy&full&tired&spear&meat"  # the pictograms
python3 tools/pixellab.py objects art_src/pixellab/objects hearth.png "hearth_flames@burning"  # the flames in the hut's hearth
python3 tools/pixellab.py art_src/pixellab/ruma48 Walking villager_22.png east south-east south south-west west north-west north north-east  # Ruma
python3 tools/pixellab.py art_src/pixellab/dako48 Walking villager_23.png east south-east south south-west west north-west north north-east  # Dako, the hunter
python3 tools/pixellab.py objects art_src/pixellab/objects granary.png "home_00&gran_1&gran_2&gran_3"  # Bruk's granary (fishery.png: pesq_*, smokehouse.png: ahum_*)
cd tools && python3 make_icons.py && cd ..   # the hand-drawn icons: fish, meat, rod, hoe, spear
# player_walk.png is the committed six-walk sheet with the spear's eight rows (`--box 6`: cut with the six walks'
# box) pasted under it - the first 48 rows no longer rebuild byte-identical from the export, so they are not rebuilt:
python3 tools/pixellab.py art_src/pixellab/caveman48 walk_v3,walk_v3_tool_0,walk_v3_tool_1,walk_v3_tool_2,walk_v3_tool_3,walk_v3_tool_4,walk_v3_tool_5 player_walk.png --box 6 \
    east south-east south south-west west north-west north north-east   # the walk at 48: bare hands, then each tool (v3, 9 frames, specks cleared)
python3 tools/pixellab.py actions art_src/pixellab/caveman48 player_actions.png raises,bends,crouches,chop_tool,mine_tool,grip_cast,kneels,grip_wait,hoe_tool,strain,offer,throw east south-east south south-west west north-west north north-east
# ^ the local caveman48 export is hand-fixed: never replace it with a fresh PixelLab download (its frames differ,
#   and it has stray chop_tool_b/mine_tool_b); add a new animation's folder and its metadata entry to it instead
godot --headless --script res://tools/draw_map.gd   # redraw assets/ui/map.png and map_detail.png from the world (after changing geography)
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
character the same size twice. Every villager is a PixelLab
character now (`pixellab.py`), and the placeholder villagers and their tools
are gone; `import_art.py`'s character modes are history. Every default is the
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

The course's code is **derived from the game**, never typed. `tools/curso.py`
makes version N of every file by taking the finished file and undoing, from the
last lesson backwards, what each lesson after N added; what lesson NN adds is
written as the cuts that remove it, in `tools/cortes/NN.py`
(`CUTS = {path: [gone(), cut(old, new), drop("func _x"), lines(...), regex(...), node(...), ext(...)]}`).
After each lesson's cuts, files are normalised (one trailing newline, `.tscn`
`load_steps` recomputed, never three blank lines in a `.gd`), so cuts never
need to touch those.

```bash
python3 tools/curso.py check [N]        # every version (or just N) builds and boots clean
python3 tools/curso.py brief N          # what lesson N changes, member by member, whole or (cambios)
python3 tools/curso.py show N path      # one file as it stands at the end of lesson N
python3 tools/curso.py write [N]        # fill the code markers in the lesson markdown
python3 curso/verificar.py [N]          # rebuild from the markdown, boot each lesson, compare at the end
```

Lessons (`curso/NN-slug.md`, 00-30, index in `curso/README.md`) hold Spanish
prose and **markers**, `<!-- código: path [members...] -->` ... `<!-- /código -->`,
which `write` fills: a new or mostly-changed file whole, otherwise a
`**`path`** (cambios)` block of only the GDScript members that change (a
member with the same name replaces the old one entirely; a new one goes after
the member above it in the block, or before the one below if it is first; an
elided `...` body or an untouched copy only marks a place). A marker with
member names shows just those, so prose can split a big `main.gd` change; one
without names shows the rest. A missing or surplus marker is an error.
`verificar.py` is the other direction: it extracts the blocks, applies them in
order in a temp dir, boots Godot at every lesson (the menu and `main.tscn`),
and the last lesson must leave **every script, scene and data file
byte-identical to the repo**. So:

- Changing a `.gd`, `.tscn` or `data/` file means deciding which lesson adds
  it: if it is new behaviour, add a cut for it to that lesson's `cortes`
  (and to every later lesson's cut that its text now breaks), run
  `curso.py check`, then `curso.py write` and `verificar.py`. A change that
  every version shares needs no cut at all - only `write`.
- A cut's `old` text must exist in the version it is applied to; when a later
  edit moves or rewrites that text, the cut fails loudly and has to follow it.
- A comment-only difference between versions cannot be expressed as
  (cambios): keep comments describing the final code, and say in the prose
  when a header mentions things that arrive later.
- Do not put `**`some inline code`**` immediately before a fenced block; the
  extractor will treat it as a file path.
- Lesson numbering drives everything (`^[0-9][0-9]-`); a file that is not two
  digits is silently not run.

`project.godot` is copied from the repo at the start of the build, so input-map
additions are available to every checkpoint. Lesson 1 lists every action of the
finished game; a lesson that starts using one just names it.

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

`main.gd` has three helpers it creates and alone calls, which do bookkeeping for
it and decide nothing that costs you: **`Bag`** (`scripts/bag.gd`, RefCounted:
`carried`, `stored`, `tools`, `held`, `seeds`, `sowing`, the sums - `stock`,
`take`, `full`, `make`, `wear` - and its own save/restore), **`Village`**
(`scripts/village.gd`, a child Node: `folk`, `host`, `lessons`, `due`; streaming
people, fetching and tending teachers, `ahead`, `welcome`/`dismiss`), and
**`Streamer`** (`scripts/streamer.gd`, a child Node: `props`, `critters`,
`fled`, `trunks`; one sweep of the live square for props, animals, water walls
and shoals). They ask `main.gd` what they cannot know through Callables handed
in at `_ready` (`kind_at`, `taken`, `room_for`, `wire`...), the `can_stand`
pattern. What spends - `_talk`/`_learn`, `_pay`, building - stays in `main.gd`.

**Variants are rows in a table, not branches.** Ten tables carry almost all of
the game's content, and they are the pattern to follow for an eleventh:

| Table | Holds |
| --- | --- |
| `Harvestable.KINDS` | the seven props: hits, energy, action, yield, what it becomes, whether it blocks, which `LOOKS` rows it is drawn as (`LOOKS` also has `worn`: stills a rock wears down through) |
| `Clock.PHASES` | the eight moments of the day: name, tint, night |
| `Toolkit.KINDS` | the six tools (the spear last): cost, durability, harvestable helped, gesture, and its pictogram (`sign`) |
| `Crop.KINDS` | the four crops: how many days they take, how much they give back, grain colour |
| `House.KINDS` | the buildings - your house and the five the teachers want (workshop, stoneyard, granary, fishing hut, smokehouse; the last three a picture a stage): stages (materials, energy, gesture, what flies off), pictures, walls, door, smoke, what its room `stores` |
| `Interior.ROOMS` | each building's room: its PixelLab picture, the furniture feet that block, the `store` heap and the `master` spot |
| `World.ZONES` | the sixteen zones: ground, walkable, sowable, fish, scatter, music, `edge` (lush near a frontier), `quiet` (keeps the music of the place either side) |
| `Folk.KINDS` | the villagers: home, roam, what they say in pictograms (`says`), the tool they teach and the building they want (`teaches`, `builds`, `site`) |
| `Critter.KINDS` | the two animals: where they live and how many, how fast they run, whether they climb, the `meat` a spear gets off one, their sheet |
| `Player.ACTIONS` | the eleven actions (`STRAIN` is the full-bag refusal): fps, first frame, loops, hold, which frame lands, what it runs into (and, optionally, whose rows it plays, backwards, after a lead) |
| `Thought.HINTS` | every thought, in the pictograms it is thought in (`draws`), with what they mean (`text`) for the reader |
| `Sound.CLIPS` | the fifteen effects: the file, and how loud it is next to the others |

A kind's *number* doubles as its quick-bar slot or its row in `crop.png` (props are the exception: several looks per kind, from `Harvestable.LOOKS`, picked per cell),
so there is no lookup to keep in sync — and the quick bar holds two tables at once
for that reason: six tools on `1`-`6`, four crops on `7`-`0` (`slot_10`, drawn as `0`), one `ToolSlot` that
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

Adding a variant should be one row. (That is eleven tables with `Folk.KINDS`.)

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
`tool_slot.gd`, `bubble.gd` and `speech.gd` all draw in `_draw()`. This is deliberate: a
`_draw` that walks the table cannot fall out of step with it the way a hand-made
image can. The tool icons were drawn too and are now imported (`import_art.py
tool_icons`, a column in `Toolkit.KINDS`) — not a reversal but the same rule
applied: once the caveman holds the tools in `player_tool.png`, a line-drawn axe
beside a sprited mallet *is* the thing falling out of step. They are imported at
22x20, the size `ToolSlot`'s box is in both the quick bar and the workshop, and
drawn centred, so nothing is ever scaled at runtime.

**Two ways of saying something, and neither of them is words.** Nobody has a
language yet. A **thought** (`thought.gd`, drawn by `bubble.gd`) is something he
notices, in pictograms (`Thought.HINTS`' `draws`): a beat of slow motion, then
it drifts off, once ever. **Speech** (`speech.gd`) is a balloon over whoever or
whatever is asking: a villager, a building wanting its materials, a cold fire
wanting its wood (`hold`/`release` for the ones that keep asking while you are
near). Nothing is written across the top of the screen: the zone-name banner
(`notice.gd`), the old lesson cards and thoughts in words are all gone.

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
same exclusions the `Streamer`'s `taken` does or there is an invisible tree in your hut. Depth is `y_sort_enabled` on
`Entities`, and because working something means standing *in* it, the two sprites
tie on `y`; a Y sort breaks ties by child order, so `_stand_in_front()` keeps the
player last. Call it after adding anything to `Entities`.

**Reachability.** `Grid.in_bounds` used to answer three questions at once; they are
now three columns. `World.walkable` is where your feet can be, `World.sowable` is
where seed takes — the plain and the marsh, and nowhere else, because the world got
fifty times bigger and the farm is still the farm — and a zone's `fish` percentage
is where you can cast. Water gets colliders rather than the field getting a fence:
`Streamer.stream` sweeps each row of the live square into **runs** of unwalkable
cells, one rectangle per run (`Grid.box`; trunks are `Grid.disc`s kept in
`trunks`, so felling one removes one - `retrunk`), so the river is a handful of long boxes instead of a
thousand little ones. `main.gd`'s `_walkable` is `World.walkable` plus the one thing
the ground cannot know about, which is the planks a `Bridge` has laid over it.

The river is the map's one real wall, and it has two kinds of door: `World.FORDS`,
two stretches where it runs shallow, and a bridge you lay yourself from the bank
with `E` (the last thing the action key tries), priced per cell and capped at `MAX_SPAN` so the fords stay worth knowing.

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
reaches into water (round ponds) and half as far into a bank, with a dark
turf lip along the ragged line (`BANK_LIP`), as a path has along its own
(`PATH_LIP`): those two are borders, other frontiers just a change of ground; between two lands the
higher zone number reaches into the lower. `World.look_of` is what "different"
means (zone, or `BANKED`). Two traps: `draw_polygon` silently draws nothing for a
polygon with a repeated point, and its `uvs` are normalised, not pixels. The deep
forest's fringe against water is the one old 24-frame strip left.

**The map is drawn from the world.** `tools/draw_map.gd` averages every cell's
`ground_of` tile down and stamps the woods' and quarry's props, writing
`assets/ui/map.png` (420x420, `Chart.STEP`/`ZOOM`). Rerun it after changing
geography; it is the only loop over the whole world, and it is offline.

**The clearing, the hearth and building.** `World.in_clearing` (radius
`World.CLEARING` round `START`) has no props: it is where the village goes. It
is all grass (`_bareness` eased to nothing within `World.KEPT` cells of it),
has only the odd flower and none on a plot (`_on_plot`), and a main street
(the last of `World.ROADS`) runs through it to the pond.
`World.HEARTH` is a `Campfire` with `everlasting`, placed in `_ready` before any
load; a new game starts with `Player.WAKE` beside it. **The house comes first**:
it exists from the start (`_found_house(World.PLOT)` in `_ready`, so `_house` is
never null) as a staked-out plot. **There is one action key**: `E` builds
(`_build`, tried first in `_on_gather_requested`) when a building is near
enough that its balloon is up (`House.near`), sows an open furrow underfoot
(`_sow`), and lays a bridge on a bank; there is no build, plant or sleep key. `E` pays for a stage and `_raise` walks
him round `House.ROUND` - pixels round `House.PLAN`, the floor it really stands
on (the front three rows of its square; the roof covers the two behind) - with
`Player.walk_to`, ending at the door; every blow puts up the next of
`House.PICTURES` (one row of `house.png`: the plot, then four per stage -
`House.picture()`), each a PixelLab object state of the finished house so they
share a canvas. `_building` blocks all input meanwhile. Once the walls are up a
`StaticBody2D` of `House.WALLED_IN` rects (back, sides, front either side of the
door) stops you, held open while building (`hold_open`); villagers treat
`House.blocks` cells as taken; a night counts as indoors only in `House.INSIDE`. He wakes thinking nothing - the plot's own balloon says what it wants; with a floor's
worth carried the plot pulses (`House.beckon`) and he thinks `cimientos`.
**Buildings ask for their own materials**: near one (`House.near`) its balloon
(`House.ask`, a `Speech`) shows what the next stage still `needs()` - its costs
less what it has been `given`. `E` beside it hands over whatever of that you
have (`Bag.take_out`: the bag first, then the stores), so a stage may cost
more than `Bag.CARRY` (a partial hand-over is `Player.GIVE` with the pieces
flying to it); once nothing is missing the same `E` spends the
energy and `_raise`s it, each blow throwing its share of the stage's materials
into the floor (`_pieces`, `_use`). `given` is saved per building. The roof does not fade
while he walks round building (`show_inside` is off during `_building`).
**Tools are learnt from people**: every tool has a teacher (`teaches` in
`Folk.KINDS`), `Village.taught()` is what he knows, and the workshop screen only
offers `_bench()` - what `_maker`, the teacher you are talking to, teaches: at
their bench indoors if they have a workshop (Urko, Tarsa), wherever you find
them if not (Ameka, Bruk, Ruma). Opened with its key, it has no recipes.

**Indoors is somewhere else.** Once a building is finished, its door
(`House.DOOR`; the open-fronted sheds' `SHED_DOOR`, the front middle of the
floor) leads to its `Interior`: one PixelLab `create_room` picture per
`Interior.ROOMS` row, each at `Interior.AT` plus `SPACING` times its kind, far
outside the world, walled by `WALLS` plus the row's furniture `blocks`.
`main.gd`'s `_go_in(building)`/`_go_out` move him behind `Hud.blink`, hide and
disable `Ground`, and hold the camera on the room (`_frame_camera`); `_room` and
`_inside_of` say where he is. A teacher's room gets its teacher, `Village.host`, a
`Villager` made on entering at the row's `master` spot and freed on leaving.
While `_indoors`, `_process` only watches the way out and lights the host;
the action key is `_act_indoors` (the `store`, else the host, else the hearth:
cold it lights, burning in your own room it sleeps a full night); the map is
ignored; and a
save puts him at `_inside_of`'s `House.OUTSIDE`. Never ask `World` about his
position while `_indoors`.

**The bag and the stores.** `Bag.carried` is the bag, at most `Bag.CARRY` (10) of each
material; `Bag.stored` is what was put on the carpentry's log stack (wood) or the
stoneyard's blocks (stone), `House.KINDS`' `stores`. Every price is checked
against `Bag.stock()` (bag + stores) and paid by `_pay` (`Bag.take`: bag first, then store), so
stored wood is spendable anywhere. Reaching for more of something the bag is full
of is refused before any energy is spent (`_full`, asking `Bag.full`): `Player.STRAIN` (PixelLab
`v3`, rows 72-79), a few `Sweat` drops, and the HUD's bag count flashes.
`Player.GIVE` (PixelLab `offer`, rows 80-87; `THROW` is 11, PixelLab `throw`; `WAKE` is 12 and borrows `REST`)
is both arms held out, for paying a teacher and taking the tool back. The HUD
counters top-left are the stock; the bag row over the quick bar is `n/CARRY`;
`_show_stock` updates both. Stores are filled with `E` beside the heap in the
finished room (`_act_indoors`, within `Interior.STORE_REACH`; `Player.GIVE`
and the pieces flying to `Interior.store_spot`), which lights up
(`Interior.store_lit`, its corner of the picture redrawn at `Harvestable.LIT`)
whenever the key would put something on it, and spend like the bag everywhere, buildings
included.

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
`Streamer.stream` (and `add_fire_wall` on `_place_fire`); `_walkable` is false on a fire cell. Any key skips to the reveal and is swallowed. Loaded games
never see it.

**Bodies and tracks.** Villagers carry a `StaticBody2D` disc at the feet
(`villager.tscn`'s `Body`); they never step into the player's cell
(`main.gd`'s `_room_for_folk` is their `can_stand`) and, blocked on a path, wait
`Villager.BLOCKED` seconds and re-plan. Footprints are `Tracks` (a child of the
ground): anyone who emits `stepped` on `Player.FOOTFALLS` frames leaves one,
none on planks. What it looks like and how long it lasts is the ground's
(`World.print_of` -> a row of `Tracks.KINDS`: grass, earth, sand, snow, stone).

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
`home`), and `Village.send` (on `phase_changed`) calls `Villager.go`, a BFS bounded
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
still on the template (8 frames, their own `FOOTFALLS`). The axe, pick and hoe
blows (`chop_tool`, `mine_tool`, `hoe_tool`) are animated from the tool-holding
states too, so he swings the tool he carries; their `lands` were read off the
new frames. `pixellab.py` clears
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
A row with `draws` is thought **in pictures**: `Bubble.show_signs` lays PixelLab
pictograms (`assets/ui/glyphs.png`, names in `Bubble.GLYPHS`) on a slab of rock,
because he has no words; its `text` is only the meaning, for the table's reader.

**Dictionaries are the answer.** `Streamer.props`, `_crops`, `Bag.tools` and `Bag.seeds` hold only what
exists; an exhausted entry is *erased* rather than left at zero, so `has()` is the
question and there is no "or is it zero" to remember at each call site.

**One number, one owner.** Where two things must agree, one reads the other rather
than both holding a copy: `main.gd` takes its tiredness threshold from
`EnergyBar.WARN`, and both the workshop's greyed-out button and the refusal behind
it call `Bag.enough`. A UI that warns at one threshold while the rules use
another is a UI that lies.

**Costs are checked in full before anything is spent.** `_pay_for` (bridges) and
`_learn`/`_on_craft_requested` test materials *and* energy up front, because charging one and failing the other leaves the player
paying twice for the same thing.

**Felled trees and worn rock.** A tree becomes `STUMP`, whose `looks` are in
the trees' order so the cell's `look` picks that tree's stump; each stump is the
tree's own first frame cut below the canopy with only the sawn top inpainted by
PixelLab. The boulder's row carries `worn: 3` PixelLab object states (cracked,
crumbling, heap), shown by `Harvestable._wear()` a blow at a time; after the
first blow a worn rock is nudged, not shaken. The axe-carrying character's
SE/SW/W turnarounds were fixed in PixelLab and those walks re-animated.

**World-art is PixelLab's, drawn at its own size.** Props (`props.png`, rows in
`Harvestable.LOOKS`), crops (`crop.png`), the fire (`campfire.png`), the house's thirteen
pictures (`house.png`) and the bursts (`fx.png`, played by `Puff`) all come out of
`pixellab.py objects`, which lines every piece up on its own base and prints the
`offset` (for a `Sprite2D`) or the `BASE` (for a node that draws itself). The fire
still draws its **glow** in code, on its own beat, so the flame's nine-frame loop
never lines up with anything. `bridge.gd` lays one PixelLab
piece of deck per cell (`bridge.png`), turned a quarter for a north-south span.
**Paths** (`World.ROADS`, polylines of cells) are not a zone: `World.on_road`
(memoised, noise-bent, `ROAD_HALF` wide, only on `ROAD_ON` dry land) makes a
cell draw the bare face of its own tileset (`World.ROAD`, `tileset_road.png`), look like `World.ROADED` so its
edge reaches ragged into everything (`ground.gd`'s `_reaches`), and grow no prop,
flower or crop. The music ignores it.

**Adornments** (`World.ADORNS`, `decor.png`) are flowers and the like that are only
walked over: no body, but a `Sprite2D` each, Y-sorted in `Entities/Flowers` so
they stand in front of his feet. `ground.gd` makes and frees them for exactly the
cells it draws (`_show_flowers`, `_blooms`), keeps them off props, banks, the
house and fires (`Ground.cover`) and tilled soil. They grow in **meadows**: density is value noise
(`World.MEADOWS`) against each zone's `meadow`/`thick`/`stray`, and each
meadow takes the species of the lattice point of `MEADOWS`' first octave that
dominates it (`World._species`, `MIXED` percent strays), so a meadow is one
flower; and none grow on bare earth (`World._on_earth`: the cell's patch or the
three its corner touches on the poor face). `kinds` is pictures per species, and
`from` the first picture: **a picture is a row** of `decor.png` and its columns
are `World.DECOR_FRAMES` frames of PixelLab sway, frame 0 at rest. `ground.gd`'s
`_breeze` moves them all off one clock: a gust every `GUST` beats, `LAG` beats
later per cell east, so wind crosses a meadow as a wave and flowers are still in
between. `Bees` (drawn, a child of its flower) visit `SHARE` percent of flowers
for `STAY` of every `VISIT`, never at night (`Bees.out`, set by `main.gd` on
`phase_changed`).

**Animals** (`Critter`) live where `World.critter_at` says - a roll in ten
thousand against `Critter.KINDS`' `share`, their zones, open ground only; a
squirrel needs a tree beside it (`World.refuge`). the `Streamer`
streams them with the live square like props, and its `fled` (home -> when, not
saved) keeps one that bolted away for `Critter.HIDES`. Within `SCARE` pixels of
`watch` (the player) a rabbit hops away in `HOP`-long bounds (one pass of its
`v3` hop, moving and lifted by `lift` only in the row's `air` span, a ground
shadow drawn in `_draw`, `SQUASH` on touching down), sitting `PAUSE` between and swerving up
to `SWERVE`, until it is off the screen (`OFFSTAGE`); a squirrel scampers up
its tree. No body, ever.

**Talking.** Nobody has words: people answer the action key with a `Speech`
balloon of `Bubble.GLYPHS` over their head (`Villager.say`). `Village.ahead`
(within `Village.TALK`, roughly in front - `Player.AHEAD`, shared with `_target`) wins over props in `_on_gather_requested` and
`_aim` lights them. Materials are shown as a count and one picture
(`Speech.signs` puts an int before the glyph; `Speech` paints it "10x" in dabs of the
plus glyph's ochre and charcoal, `DIGITS`, not in the font). Balloons undo the
day's tint (`Clock.tint`, inverted in `Speech._process`) so they stay as pale
as the thought at night. The HUD's energy bar draws the `energy` glyph beside it.
**Teachers** (`teaches` in `Folk.KINDS`) are not streamed until
`Village.lessons[who]` reaches `Folk.ASKING`; Urko (`Folk.ELDER`, sheet
`villager_20.png`) is set `COMING` (`Village.send_for`) by the first night slept
indoors and fetched by `Village.tend` on the next outdoor frame once `due`:
he walks in and follows you until you talk to him. Talk = ask; talk with the
axe's `costs` = pay, get the axe, `TAUGHT` (so `Village.taught()` has it); in
the same instant - **before** the speech, so a save made
while he talks is whole - `_found_site` stakes out `House.WORKSHOP` at his `site`
in `_sites[who]`, `BUILDING`; after the speech `_ask_for_a_house` only points at
it - the building asks for its own materials. `E` beside
it builds it like the house (`_build` picks the unfinished building
at hand, `_raise` takes it, `_site` is the one going up). Finished = `HOUSED`.
**Changing hands is shown**: `_exchange` (from `_learn`, and from a craft at a
teacher's bench, which closes the screen for it) plays `Player.GIVE`, throws
each piece of the price to them and the tool back (`Handover`, a self-freeing
`Node2D` flying the HUD's material icons and `Toolkit`'s tool icon in an arc;
`Villager.reach_out` leans them in), all after the bag is already settled.
Then, if they build, `_show_site` tweens the camera's `offset` to the new
site, holds it pulsing and asking (`_showing`), and back. Both set `_handing`
(input off in `main.gd`) and `Player.still` (keys off in the player).
`_all` (every `House`, appended by `_found`), `_covered` and `_blocked` are how
everything else asks about them all. When is a column: `comes: &"cama"` (first night in bed) or `after: <who>`
(set `COMING` by `Village.next_after` when that one teaches, fetched once `due`,
`Village.NEXT_TEACHER` ms later). The chain: Urko (axe, workshop) after the bed;
Tarsa (`Folk.MASON`, pick, `House.STONEYARD`) after Urko; Ameka (`FISHER`, rod,
`House.FISHERY`), Bruk (`FARMER`, hoe, `House.GRANARY`), Ruma (`FIREKEEPER`,
`villager_22.png`, fire, no building) and Dako (`HUNTER`, `villager_23.png`,
spear, `House.SMOKEHOUSE`), each after the one before.

**The village is laid out**: `World.VILLAGE` names six plots in two rows either
side of the square the hearth is in - stoneyard, house (`PLOT`), carpentry to the
north, fishing hut, smokehouse, granary to the south - and every builder's `site`
is one of them, `home` its `Folk.DOORSTEP`. The paths leave from the east of the
square; the pond (`LAKES[0]`) is a short walk south-west, for learning to fish.

**Hunting.** With the spear in hand, `E` throws it at the nearest animal within
`THROW_REACH` (`_prey`, `_hunt`): `Player.THROW`, the spear flying as a
`Handover`, `HIT_SITTING`/`HIT_RUNNING` percent to land, `Critter.hunted` and its
`meat` into the bag; a miss flashes the meat counter (`Hud.deny_catch`). Meat is
the fifth material (`Bag.carried`, the HUD, `icon_meat.png`).

**Seed has a bag limit too**: `Bag.give_seed` keeps at most `CARRY` of each crop
in `seeds`; the granary's store is `Bag.SEEDS`, every crop at once, into
`seed_store`. Sowing and the seed slots count both (`seeds_of`, `all_seeds`); a
harvest with a full bag of that crop is refused like a full bag of logs.

**Fires ask, and the hut has a hearth.** A fire burns one night
(`Campfire.NIGHTS`), and **sleeping is `E` beside a burning one** (`_sleep`,
first in the empty-handed branch of `_on_gather_requested`; there is no sleep
key). A cold `Campfire` within `FIRE_ASKS`
shows `RELIGHT` over itself (`Campfire.ask`); `E` relights it. The hut's room
has a `hearth` (`Interior.ROOMS`): `E` beside it lights it for `RELIGHT`
(`_light_hearth`), PixelLab flames (`hearth.png`, `pixellab.py objects ...
"hearth_flames@burning"`) and a glow, until the next sleep; `lit` is saved.
The rest thoughts: `cansado` the first time he is tired (from `_spend`),
`junto_al_fuego` the first time he comes back to a burning fire after leaving
the one he woke by (`_left_fire`) - said by the fire over itself
(`Campfire.say`, recorded with `Thought.learn`), because it is the fire's to
explain - `bajo_techo` the first time he walks into his
finished house. Their pictograms `sleep`, `energy`, `full`, `tired` are in
`glyphs.png` after the first twelve.

**Saves are versioned** (`SaveGame.VERSION`, 3): an older file is refused
rather than converted; there is no compatibility code in `_load`.

**Reach.** `_target` is underfoot first, else the nearest workable prop in
`World.RING` within `REACH` px and not behind (`AHEAD`); with a hoe, fire or rod
in hand only `Harvestable.reachable` kinds count from beside you.

**Frontiers and brooks.** Land zones are decided at `World._bent(cell)` (two
noise warps); `ground_zone` draws a cell with a land up to `BLEND` cells off,
`prop_at` rolls finds from up to `MINGLE` cells off, and `_lush` moves a zone's
`lush` to its `edge` as other lands near (sixteen lookouts, memoised per patch
and zone); `_tile_for` asks `_rich` per neighbour so steps in lush still draw
edges. `World.STREAMS` are wadeable `ARROYO` lines (`_near_line`, shared with
the paths); `quiet` zones do not change the music and the banks reach into them.

**The map screen** opens on `map_detail.png` (4 px a cell, every prop) through
`Chart.WINDOW`, panned with the move keys; `Z`/`X` and the wheel step through
`Chart.LEVELS` (map pixels a cell, each a whole multiple of `map.png` or
`map_detail.png`, so nothing is resampled). The villagers are on it, small
(`Village.whereabouts`, `Chart._mark_person`). `draw_map.gd` adds relief (`RISE`, `LIGHT`) and water depth to both. Fog:
`main.gd`'s `_seen_map`, a byte per `Chart.FOG` block, set by `_look_around`
within `Chart.SIGHT`, saved, drawn smoothed (`Chart._mist`).

**Lakes and crags** are `World.LAKES` and `World.CRAGS`: wobbling blobs like the
bog, decided in `_zone_of`, kept off the clearing and the paths. A lake (`LAGO`)
is water with fish and the river's sand bank (it is in `_water_ring`); crags
(`RISCOS`) are unwalkable scree (`tileset_crag.png`) heaped with boulders, which
is what makes them read as a massif - the tileset alone looked like paving.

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
