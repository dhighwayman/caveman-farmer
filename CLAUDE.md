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
godot --headless --import                 # (re)import assets after adding art (and compile the .yarn: needs ysc)
dotnet tool install -g YarnSpinner.Console   # ysc, once (after `brew install --cask dotnet-sdk`)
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
    "boulder+boulder@shakes&boulder_worn_1&boulder_worn_2&boulder_worn_3" stones "grass@swaying" stubble stump_pine stump_oak \
    "tree_yew@swaying+tree_yew@shaking+tree_yew@tips" "tree_resin@sway+tree_resin@shaken" "flax@swaying" \
    "obsidian+obsidian@shakes&obsidian_worn_1&obsidian_worn_2&obsidian_worn_3"  # the props (`&` = same canvas as the piece before; 15 rows, `prop.tscn`'s vframes)
# ^ tree_resin is the `amber_streaks` state (matte streaks of resin): the first one's bright drops flickered
#   like embers when animated, and the pine looked on fire; it is kept as tree_resin_glowing, as history
P=plain_small_purple_wildflowers@noddin; python3 tools/pixellab.py objects art_src/pixellab/objects decor.png \
    plain_cluster_of_small_white_daisies@swaying plain_cluster_of_small_white_daisies_2@swaying \
    plain_cluster_of_small_white_daisies_3@swaying plain_cluster_of_small_white_daisies_4@swaying \
    plain_yellow_dandelions@swaying plain_yellow_dandelions_2@swaying plain_yellow_dandelions_3@swaying \
    "$P#0!+$P#1!+$P#2!+$P#3!+$P#3!+$P#5!+$P#6!+$P#7!+$P#8!" \
    plain_small_purple_wildflowers_2@swaying plain_small_purple_wildflowers_3@swaying \
    grass_blades_1@swaying grass_blades_2@swaying grass_blades_3@swaying grass_blades_4@swaying  # the flowers, a row each, swaying (`!` = specks cleared; frame 4 had one stuck to a blade), then the grass (lesson 75)
python3 tools/pixellab.py art_src/pixellab/rabbit32 rotations,hop critter_rabbit.png \
    east south-east south south-west west north-west north north-east   # an animal: 8 rows standing, then 8 of the move (squirrel32: rotations,running; bear64: rotations,walk -> critter_bear.png; homotherium92: rotations,walk,run -> critter_homotherium.png, three blocks)
python3 tools/pixellab.py tileset art_src/pixellab/tilesets/tileset_road.png tileset_road.png   # paths (tileset_crag.png the same: crags)
python3 tools/pixellab.py face art_src/pixellab/tilesets/tileset_road_rock_wang.png 0,192 tileset_road_rock.png  # the path through rock (World.ROCKY): one Wang tile on every tile
python3 tools/pixellab.py objects art_src/pixellab/objects fords.png stepping_stones_across stepping_stones_up  # stones where a path crosses a brook (World.stones_at)
python3 tools/pixellab.py objects art_src/pixellab/objects waterfall.png "waterfall_curtain@flowing"   # a 64x32 create_image_pro curtain, animate_image frames laid out as an object
python3 tools/pixellab.py objects art_src/pixellab/objects ui/sixseven.png "sixseven_emblem@alternately"  # the studio's emblem on the splash (lesson 84)
python3 tools/pixellab.py crop art_src/pixellab/tilesets/tileset_cave_wang.png tileset_cave.png 0,0,256,256  # the caves' Wang sheet as PixelLab gives it (16 tiles; its Godot layout comes resampled at 2x)
python3 tools/pixellab.py objects art_src/pixellab/objects cave_mouth.png cave_mouth   # a cave's mouth  # where a brook steps down (Ground._show_falls; the 48-px `waterfall` was too narrow)
python3 tools/pixellab.py art_src/pixellab/urko48_work work_adze villager_20_work.png east --pick 0,4,5,5,6,7,8,8,8   # a master at their bench (Folk.work_of): Urko's adze, standing frames dropped, the strike held (`--pick`)
python3 tools/pixellab.py art_src/pixellab/tarsa48_work work villager_21_work.png north   # ...ameka48_work 00 east, bruk48_work 01 west, ruma48_work 22 north, dako48_work 23 east, brak48_work 24 west
python3 tools/pixellab.py art_src/pixellab/urko48_work sleep_flat villager_20_sleep.png east --pick 6,7,8   # asleep in their room (Folk.sleep_of): ameka 00 and ruma 22 sleep_flat too; tarsa 21, bruk 01, dako 23, brak 24 `sleep`
python3 tools/pixellab.py objects art_src/pixellab/objects bridge.png "bridge_a+bridge_b"  # two pieces of deck
python3 tools/pixellab.py objects art_src/pixellab/objects house.png "home_00&home_01&home_02&home_03&home_04&home_05&home_06&home_07&home_08&home_09&home_10&home_11&home_12"  # the house, a picture per blow
python3 tools/pixellab.py objects art_src/pixellab/objects workshop.png "home_00&carp_1&carp_2&carp_3&carp_4&carp_5&carp_6w"  # Urko's workshop, two pictures a stage
# ^ carp_6w, inv_3w and cant_6w are the finished pictures widened (208, 192 and 224 px) and their
#   cut-off eaves, sign, rail and lean-to inpainted (`inpaint_image_pro_flash`, the margins only); the
#   stages before are still cut at the canvas. cant_6w's first inpainting looked wrong; the second
#   asked for each edge by name (eave ending in a board over a corner post, lean-to ending in its own post)
python3 tools/pixellab.py art_src/pixellab/urko48 Walking villager_20.png east south-east south south-west west north-west north north-east  # Urko
python3 tools/pixellab.py objects art_src/pixellab/objects stoneyard.png "home_00&cant_1&cant_2&cant_3&cant_4&cant_5&cant_6w"  # Tarsa's stoneyard
python3 tools/pixellab.py art_src/pixellab/tarsa48 Walking villager_21.png east south-east south south-west west north-west north north-east  # Tarsa
python3 tools/pixellab.py objects art_src/pixellab/glyphs ui/glyphs.png "house&wood&stone&herb&plot&arrow&plus&axe&pick&hoe&rod&fire&sleep&energy&full&tired&spear&meat&hello&bag&store&fist&oak&obsidian&flax&resin&yew&stamina&hunger&roast_meat&roast_fish&drowsy&paws&fossil"  # the pictograms (then share_icons.gd)
python3 tools/pixellab.py balloon art_src/pixellab/ui/speech_balloon.png ui/balloon.png ui/balloon_tail.png 84,72,90,55 123,123,13,11
# ^ the balloon's stone slab (Speech.stone, also under Bubble's thoughts) and its tail apart, the border the tail breaks mended
python3 tools/pixellab.py objects art_src/pixellab/objects hearth.png "hearth_flames@burning"  # the flames in the hut's hearth
python3 tools/pixellab.py objects art_src/pixellab/objects finds.png find_yew find_obsidian find_flax find_shell find_antlers find_hive find_resin  # the errands' finds
python3 tools/pixellab.py objects art_src/pixellab/objects ui/finds_icons.png icon_yew icon_obsidian icon_flax icon_shell icon_antlers icon_honey icon_resin  # ...and their icons
python3 tools/pixellab.py art_src/pixellab/ruma48 Walking villager_22.png east south-east south south-west west north-west north north-east  # Ruma
python3 tools/pixellab.py art_src/pixellab/dako48 Walking villager_23.png east south-east south south-west west north-west north north-east  # Dako, the hunter
python3 tools/pixellab.py art_src/pixellab/urko48_carry carry_v3 villager_20_carry.png --frames 8 \
    east south-east south south-west west north-west north north-east   # Urko walking home with a log (Folk.laden_of)
# ...and the same for tarsa48_carry (21), ameka48_carry (00), bruk48_carry (01), ruma48_carry (22), dako48_carry (23):
# each a `carry` state of the villager, exported alone (`download?states=<id>`), walked in v3, first 8 of 9 frames
python3 tools/pixellab.py objects art_src/pixellab/objects granary.png "home_00&gran_1&gran_2&gran_3"  # Bruk's granary (fishery.png: pesq_*, smokehouse.png: ahum_*)
python3 tools/pixellab.py objects art_src/pixellab/objects cantina.png "home_00&home_04&coc_2&coc_3"  # Brak's cantina (on the house's floor)
cd tools && python3 make_icons.py && cd ..   # the hand-drawn icons: fish, rod, hoe, spear (the meat is the `meat` glyph, via share_icons.gd)
# row 0 (east, bare hands) of player_walk.png and of each player_sack.png block is `walk_v4_east`, a v3 redo pasted in
# at the sheets' own boxes (walk (11,13) 54x52, sack (13,20) 50x36 on the 76 canvas; the stone layer cut to the rock):
# walk_v3's east merged the legs and changed outfit mid-stride. Details in curso/apendice-arte.md
# player_walk.png is the committed six-walk sheet with the spear's eight rows (`--box 6`: cut with the six walks'
# box) pasted under it - the first 48 rows no longer rebuild byte-identical from the export, so they are not rebuilt:
python3 tools/pixellab.py art_src/pixellab/caveman48 walk_v3,walk_v3_tool_0,walk_v3_tool_1,walk_v3_tool_2,walk_v3_tool_3,walk_v3_tool_4,walk_v3_tool_5 player_walk.png --box 6 \
    east south-east south south-west west north-west north north-east   # the walk at 48: bare hands, then each tool (v3, 9 frames, specks cleared)
python3 tools/pixellab.py art_src/pixellab/caveman48 walk_v3,walk_v3_tool_0,walk_v3_tool_1,walk_v3_tool_2,walk_v3_tool_3,walk_v3_tool_4,walk_v3_tool_5 player_sack.png --box 6 \
    --layer <the eight item folders, in Player's block order; the full line is in curso/apendice-arte.md> east south-east south south-west west north-west north north-east
# ^ the sack (`Player.carrying`): PixelLab equipment layers (`character_equipment` on caveman48: three sacks in `back`, five materials poking out in `shoulders`, dressed on walk_v3 only), cut with the walks' box
python3 tools/pixellab.py art_src/pixellab/caveman48 run_v3 player_run.png east south-east south south-west west north-west north north-east   # the run (sneak_v3 -> player_sneak.png the same): Player.GAITS
for n in energy stamina hunger sleep; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/bar_$n.png bar_$n; done   # the bars' 16-px icons (EnergyBar.icon)
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_dish_4.png icon_roast_fish   # the roasts' icons (icon_dish_5: icon_roast_meat), the glyphs cut to size
python3 tools/pixellab.py objects art_src/pixellab/objects market.png stall_shells stall_amber stall_hides   # the market's stalls (lesson 89)
python3 tools/pixellab.py objects art_src/pixellab/objects ui/market_goods.png "fossil&good_waterskin&good_fang&good_firestone&good_sandals"   # the fossil and the goods
python3 tools/pixellab.py art_src/pixellab/trader_shells48 rotations trader_0.png east south-east south south-west west north-west north north-east  # a trader standing (amber48 -> trader_1, hills48 -> trader_2)
python3 tools/pixellab.py actions art_src/pixellab/caveman48 player_actions.png raises,bends,crouches,chop_tool,mine_tool,grip_cast,kneels,grip_wait,hoe_tool,strain,offer,throw,build_floor,build_wall,build_roof east south-east south south-west west north-west north north-east
# ^ the local caveman48 export is hand-fixed: never replace it with a fresh PixelLab download (its frames differ,
#   and it has stray chop_tool_b/mine_tool_b); add a new animation's folder and its metadata entry to it instead
godot --headless --script res://tools/draw_map.gd   # redraw assets/ui/map.png and map_detail.png from the world (after changing geography)
python3 tools/pixellab.py art_src/pixellab/ameka48 Walking villager_00.png \
    east south-east south south-west west north-west north north-east   # a villager, same canvas, same rows
python3 tools/pixellab.py art_src/pixellab/brak48 Walking villager_24.png east south-east south south-west west north-west north north-east  # Brak, the cook
D=art_src/pixellab/stores; python3 tools/pixellab.py stores $D assets/interior/carpentry.png interior/carpentry_store.png 8,76,72,96 carpentry_empty carpentry_half room
# ^ a store's heap bare, a little and full (Interior.ROOMS' `heap`); the other five, and the `piles`, are in curso/apendice-arte.md
python3 tools/pixellab.py objects art_src/pixellab/objects inventor.png "home_00&inv_1&inv_2&inv_3w"  # Ruma's workshop (states of the granary)
python3 tools/pixellab.py objects art_src/pixellab/objects works.png work_fence_h work_fence_v work_sign work_bench work_trap  # Ruma's works (fence, sign, bench redrawn at 48 with rope lashings, 2026-12;
#   work_fence_v is a `north_south` state of the across fence: the first one ran diagonally, kept as work_fence_v_diagonal)
python3 tools/pixellab.py objects art_src/pixellab/objects ui/works_icons.png icon_fence icon_sign icon_bench icon_trap  # ...and their icons
python3 tools/pixellab.py objects art_src/pixellab/objects statue.png "mammoth_plinth&mammoth_1&mammoth_2&mammoth_3&mammoth_legs&mammoth_5&mammoth_6&mammoth_7&mammoth_noskull&mammoth_9&mammoth_full"  # Tarsa's mammoth, a picture per bone (each state asked of the next with a bone off)
python3 tools/pixellab.py objects art_src/pixellab/objects bones.png bones_a bones_b   # ...the bones on the ground
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_bone.png icon_bone  # ...and one in a balloon
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_angry.png icon_angry  # an upset villager's cloud (pixen 24x24)
for n in play continue help quit save keys faq back; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_menu_$n.png icon_menu_$n; done  # the menus' buttons (save: the Esc menu's, a sealed pot; keys, faq, back: the instructions' tabs and Volver)
python3 tools/pixellab.py objects art_src/pixellab/objects ui/scroll_grabber.png scroll_grabber  # every VScrollBar's grabber (theme.tres: ends kept, middle stretched; the track is a flat groove)
for n in axe pick rod hoe spear; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_${n}_master.png icon_${n}_master; done  # the masters' tools
for n in 15 20; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_sack_$n.png icon_sack_$n; done  # Bruk's sacks
python3 tools/pixellab.py objects art_src/pixellab/objects fish.png "fish_leap@wriggle"   # a trout mid-leap, wriggling (School, Rod)
python3 tools/pixellab.py objects art_src/pixellab/objects birds.png "bird_sparrow@pecking" "bird_sparrow_flight@flapping" \
    "bird_robin@pecking" "bird_robin_flight@flapping"   # the birds (Bird): pecking, then a wings-open object flapping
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

Lessons (`curso/NN-slug.md`, 00-90, index in `curso/README.md`) hold Spanish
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
additions are available to every checkpoint. Lesson 0 lists every action of the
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
`carried`, `stored`, `tools`, `held`, `seeds`, `sowing`, `harvest`, `dishes`, the sums - `stock`,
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
| `Harvestable.KINDS` | the thirteen props (the last six the errands' finds that grow: yew, resin pine and the pine `BLED` of it, flax and `PICKED_FLAX`, obsidian - `find` hands over an `Errand` kind through `found`, `like` is the kind a tool takes it for): hits, energy, action, yield, what it becomes, whether it blocks, which `LOOKS` rows it is drawn as (`LOOKS` also has `worn`: stills a rock wears down through) |
| `Clock.PHASES` | the eight moments of the day: name, tint, night |
| `Toolkit.KINDS` | the six tools (the spear last): cost, durability, harvestable helped, gesture, and its pictogram (`sign`); `Toolkit.YIELD` multiplies each helped blow's yield; `Toolkit.MASTERS` is each teacher's better version (price in materials and errand `finds`, `does`, icon) |
| `Crop.KINDS` | the four crops: how many days they take, how much they give back, grain colour |
| `House.KINDS` | the buildings - your house, the five the teachers want (workshop, stoneyard, granary, fishing hut, smokehouse; the last three a picture a stage) and the cook's cantina (a stone state of your house, `cantina.png`, on its floor and walls): stages (materials, energy, gesture, what flies off), pictures, walls, door, smoke, what its room `stores` (an Array of materials) |
| `Interior.ROOMS` | each building's room: its PixelLab picture, the furniture feet that block, the `store` heap and the `master` spot |
| `World.ZONES` | the sixteen zones: ground, walkable, sowable, fish, scatter, music, `edge` (lush near a frontier), `quiet` (keeps the music of the place either side) |
| `Folk.KINDS` | the villagers: home, roam (their words are Yarn nodes, `data/dialogos/`), the tool they teach and the building they want (`teaches`, `builds`, `site`), what they send you out for (`errand`), what the village eats once they are housed (`upkeep`: `takes`, `per` house or head, `says`); the cook `cooks` instead of teaching, and `looks` borrows another's sheet |
| `Critter.KINDS` | the four animals (the bear lives nowhere: `main.gd` puts it at its den; the homotherium `stalks` round `Critter.lair(day)`): where they live and how many, how fast they run, whether they climb, the `meat` a spear gets off one, their sheet |
| `Player.ACTIONS` | the fifteen actions (`STRAIN` is the full-bag refusal): fps, first frame, loops, hold, which frame lands, what it runs into (and, optionally, whose rows it plays, backwards, after a lead) |
| `Dish.KINDS` | the four dishes the cook makes and the two you roast at a fire (`roasts`, left off his bench; `Dish.RAW` is fish and meat eaten raw): their price in crops, the energy eating one gives back, the hunger it `fills`, and (`CROP_ICONS`, `ICONS`) the pictures of each crop harvested and each dish |
| `Work.KINDS` | what Ruma makes and you set down (fence, sign, bench, and Dako's trap): price, `solid`, the action key's `verb` beside one, its row of `works.png`; a fence stands `across` or up the screen, on the near or (`flip`) far side of its cell, as you turned it (`rotate`/wheel, lesson 56; `Work.stands()`, `UP_STANDS`/`UP_FOOT`) |
| `Errand.KINDS` | the seven finds villagers send you for (four also `grows` as a `Harvestable` kind: their errand places nothing, wants `wants` from `Bag.finds` - `_errand_ready` - and `spot` points at one growing): name, zones, how `far` from `START`, the gesture (`acts`) and button `verb`, what is said asking (`asks`) and thanking (`thanks`); a kind is its row of `finds.png` and `ui/finds_icons.png` |
| `Thought.HINTS` | every thought, in the pictograms it is thought in (`draws`), with what they mean (`text`) for the reader |
| `Sound.CLIPS` | the fifteen effects: the file, and how loud it is next to the others |

A kind's *number* doubles as its quick-bar slot or its row in `crop.png` (props are the exception: several looks per kind, from `Harvestable.LOOKS`, picked per cell),
so there is no lookup to keep in sync. The quick bar is empty hands on `0`
(`slot_10`, `ToolSlot.HANDS_KEY`, drawn with the `fist` glyph), the six tools on
`1`-`6`, and one slot on `7` (`SEED_KEY`) for whatever you carry to use up,
the last the inventory gave you (`Bag.item`: `GRAIN` - the crop `Bag.sowing` -,
`DISH` - `eating` -, or `WORK` - `placing` -; `Bag.items()` counts it; the HUD
hears a click on it as `item_picked`, lesson 60); one `ToolSlot`/`ToolRow` that reads whichever
`holds` says (`TOOL`, `HANDS`, `SEED`, or `PICTURE` - any `picture` with a count, for the crops and dishes on the inventory's shelves and the cook's bench). What is in your hands is `Bag.held`: a
tool, `Toolkit.NONE`, or `Bag.GRAIN` (seed), and sowing needs the grain in hand
just as tilling needs the hoe. Working a `SWING` prop without its tool is
"Golpear" on the action button. `Player.ACTIONS` follows it again: all the drawn actions are on one PixelLab sheet (`WAKE` borrows `REST`'s rows, backwards)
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

**Words are in Yarn, one villager at a time.** `addons/yarn_spinner/` is the
GDScript Yarn Spinner, copied in as-is (never edit it; its licence also asks
that tools never send its source off for AI training, so do not read it beyond
what an API question needs). `data/dialogos/aldea.yarnproject` gathers every
`.yarn` beside it; `ysc` compiles them on import, reading function types from
the generated, gitignored `aldea.ysls.json`. A villager's moments are nodes
`<Name>_<Moment>` (`Dialogue.MOMENTS`: `meets` -> `Conoce`...); `Dialogue`
(a node in `main.tscn`, a `YarnDialoguePresenter`) shows nothing and returns
a node's lines as `Speech` pages, pictograms from a `#signos:a,b` tag, keys as
`{tecla("gather")}`. `main.gd`'s `_words`/`_speak` read the node and nothing
else: since lesson 53 everybody's words are Yarn (one `.yarn` each,
Ruma with no `Monton`), and `Folk.KINDS` has no word columns. The course adds
Yarn in lesson 37 (Urko alone, his columns kept by the others until 53), and
both course builds copy `addons/` in like the art. **The story** the scripts
tell (lesson 53): a long winter and a huge bear drove the clan out of the
clearing; Urko stayed and kept the hearth alight (why it never goes out); he
arrives fleeing a flood, and each teacher comes back on seeing new smoke - so
Dako's bear is that bear and Tarsa's mammoth the clan's pride. Lines said
outside Yarn (`_learn`, `_ask_for_a_house`, the bear, the mammoth, errands'
`asks`/`thanks`, the first morning's thoughts: `mala_noche`, `fuego`, `casa`)
keep to it.

**Balloons write themselves in** (lesson 51): `Speech.say` types the words a letter every `TYPE` s (`_letters`), the pictures once they are all there; a key or click while typing writes the line whole, and once written (`SKIP_AFTER` later, or at once after that key) any key or click (consumed; not Esc, not a spotlit line's own key, `lets_through`) emits `_turn`, the next line, the reading-time timer still the fallback. Esc `hush`es a said line, heard in `_input` so the quit dialog does not open (`hushed_by_escape`, off for the thought's voice, which `Thought` hushes; never a `hold`, lesson 57). `hold` shows a line whole. A villager whose balloon is up finishes the step it is on and stands facing you (`Villager.listener`, `_listen`). **A building's wants are a board, not a balloon**: `Needs` (drawn, a plank on two stakes) shows "Casa: Suelo" and a row per material of the stage, given/takes and a tick; `House.ask` feeds it. The first morning (`_wake`) hides the plot, says `mala_noche` and `casa` (`_muse` awaits each), then fades the plot in on the way to `_show_site`.
**Oak waits for the carpentry** (lesson 52): `Streamer.oaks` (Urko `HOUSED`) gates `_look`: before it an oak look is its kind's first (broadleaf, or its stump); `_housed(ELDER)` calls `Streamer.relook`.
**The splash** (lesson 84) opens on the studio's card, Six-Seven Productions: `Studio` (a PixelLab medallion of a caveman weighing one palm against the other, `ui/sixseven.png`, its `AtlasTexture` region stepped in `_process`, drawn at 3x), then the author, then the title.
**The mouse pointer** is a PixelLab flint arrowhead (`assets/ui/cursor.png`, `pixellab.py objects ... ui/cursor.png cursor`; `Cursor.wear`, from the splash), scaled by half the window's whole factor and again on `size_changed`.
**Panels and buttons are PixelLab frames** (lesson 48): `theme.tres`'s `PanelContainer/panel` and `Button` styles are `StyleBoxTexture`s over `assets/ui/frame_panel.png` (grey wood, rope-lashed corners: `pixellab.py crop art_src/pixellab/ui/sober_frames.png ui/frame_panel.png 7,10,117,76`) and `frame_button.png` (a plain plank: `... sober_buttons.png ui/frame_button.png 10,10,111,23`), margins never stretched, sides tiled, the panel's rope ends drawn outside its box (`expand_margin`); hover and pressed are the same texture modulated; focus stays flat. Kept sober on purpose: the user found the first, orange-lined frames too colourful; the only colour is the rope, dyed ochre at crop time (`crop ... --rope 190,120,58`: warm pale pixels, `ROPE_WARMTH`/`ROPE_LIGHT`). Close/back buttons are the theme variation `CloseButton` (`frame_close.png`, a plank with a rope wrap at each end: `crop art_src/pixellab/ui/close_buttons.png ui/frame_close.png 10,9,112,25 --rope 190,120,58`), set as `theme_type_variation` in their scenes. No script knows.
**The HUD does not count the bag** (lesson 71; lessons 48-69 had a corner top-left counting it, a column per part of the bag, until the inventory made it a second copy). What you pick up rises as "+n" and its picture where it came from (`Gain`, drawn, self-freeing, z 90; `Gain.pop(parent, at, amount, icon, grain, line)`, grain drawn with `Crop.draw_seeds`; `main.gd` pops the difference the bag actually took: `_on_gathered`'s `at` - a prop's cell, bound in `_wire_prop`; the shoal; the carcass -, `_give_seed`, `_harvest`, `_on_found`). Every refusal about the bag (`Hud.deny_bag`, `deny_materials`, `deny_catch`, `deny_seed`) plays `negar` and shakes the Inventario button (`KeyPad.shake`: `position.x` and `self_modulate` `SORE`, `queue_sort` after); `deny_materials(missing)` also writes `Bag.lacking` in `Short`, over that button. The energy is its own panel (`Vigor`) left of the quick bar and as tall as it, placed by `Hud._beside_bar`. A click that walks drops a `ClickMark` (drawn, self-freeing) just before `Entities`.
**The mouse plays too** (lesson 46): a click `main.gd` hears in `_unhandled_input` (so HUD buttons keep theirs; position from the event, `make_input_local`): the left button only walks, the right one acts (`_click(point, acts)`; with nothing actable under the pointer it is the key, `_on_gather_requested`). Beside him (`CLICK_REACH` of his middle) it is `_intent_at`: `_intent` asked with him turned to the point and back (`Player.turned`/`turn_back`), so a click never does what the key could not; `_pointer` wears that action's pictogram (`POINTERS`, the helping tool, or `fist`) through `Cursor.point`, with a little mouse, right button lit, beside it (`Cursor.MOUSE`, `_with_mouse`). Otherwise `_way_to`: `Route.find` (bounded BFS, eight-way, no corner cutting, over `_walkable` minus `_blocked`; nearest reachable cell if not), `Route.points` (string-pulled), into a finished building's door; straight indoors. `Player.follow` walks it with `move_and_slide` (keys cancel; `STUCK` gives up), unlike `walk_to`, which is the game's walk and goes through things.

**Small UI is drawn, not imported.** `energy_bar.gd`, `clock_dial.gd`,
`tool_slot.gd`, `bubble.gd` and `speech.gd` all draw in `_draw()` (since lesson 53
the last two lay their box as a stretched PixelLab slab, `Speech.stone`, the
layout still theirs). This is deliberate: a
`_draw` that walks the table cannot fall out of step with it the way a hand-made
image can. The tool icons were drawn too and are now imported (`import_art.py
tool_icons`, a column in `Toolkit.KINDS`) — not a reversal but the same rule
applied: once the caveman holds the tools in `player_tool.png`, a line-drawn axe
beside a sprited mallet *is* the thing falling out of step. They are imported at
22x20, the size `ToolSlot`'s box is in both the quick bar and the workshop, and
drawn centred, so nothing is ever scaled at runtime.

**Two ways of saying something: words over pictures.** A **thought**
(`thought.gd`, drawn by `bubble.gd`) is something he notices, in pictograms
(`Thought.HINTS`' `draws`): a beat of slow motion, then it drifts off, once ever;
a row with `says` is also said out loud, in words over its pictures, in `main.gd`'s
`_says` balloon (`Thought.use_voice`). **Speech** (`speech.gd`) is a balloon over
whoever or whatever is asking: a villager, a building wanting its materials, a
cold fire wanting its wood (`hold`/`release` for the ones that keep asking while
you are near). A line may start with words (`Speech` wraps them in the pixel font
above the pictograms, and lingers by their length); `{gather}`, `{map}` in a line
become the key, "(E)", through `KeyPad.keyed`, read off `KeyPad.PADS` so a line
can never name a different key from the button. Nothing is written across the top
of the screen: the zone-name banner (`notice.gd`) and the old lesson cards are gone.

**The spotlight.** A `HINTS` row with `key` (and, for the action key, `word`)
points at that key's on-screen button the first time it is said: `Hud.spotlight`
darkens everything (`SPOT_SHADER`) but the button (`KeyPad.rect_of`), the balloon
(`Speech.on_screen`) and optionally a place in the world (a Callable returning a
screen rect, e.g. `Interior.store_rect`), pulses the button's frame, and ends on
the key being pressed, the action button saying another word, or `SPOT_FOR`
seconds, or Esc (`Thought._unhandled_input`, which also `Speech.hush`es the line and cuts the thought short; only unpaused, and only consuming Esc when something was up, so the quit dialog still opens otherwise); `spot_ended` lets a several-step showing (`_show_round`) take its next
step. The on-screen buttons are one `KeyPad` column bottom right ("Inventario",
"Mapa", "Actuar"), with no panel round it and a tighter plank (`KeyPad.PAD`),
always the height a pictogram needs (lesson 54: the action button used to grow
when it wore one); the bottom left is the corner map.

**Overlays are self-contained `CanvasLayer` scenes** — `quit_dialog.tscn`,
`slots.tscn`, `craft_menu.tscn`, `bench.tscn`, `map_screen.tscn`, `instructions.tscn` — each with `open()`/`close()`, and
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
turf lip along the ragged line (`BANK_LIP`, `EARTH_LIP` where the pixel behind
it is earth: `_lip_along`), as a path has along its own (`PATH_LIP`, faint and
broken, frayed by `_fray`'s crumbs and blades; lesson 73). The water a bank
faces (`World.deep`) reaches into it too, `WASH` deep, untapered, covering the
shore tileset's straight rim, with patchy `FOAM` and a `WET` band where the
bank's own pixel is not water (`_ashore`); lines are `[points, colours, width]`
(`draw_polyline_colors`): those two are borders, other frontiers just a change of ground; between two lands the
higher zone number reaches into the lower. `World.look_of` is what "different"
means (zone, or `BANKED`). Two traps: `draw_polygon` silently draws nothing for a
polygon with a repeated point, and its `uvs` are normalised, not pixels. The deep
forest's fringe against water is the one old 24-frame strip left.

**The map is drawn from the world.** `tools/draw_map.gd` averages every cell's
`ground_of` tile down and stamps the woods' and quarry's props, writing
`assets/ui/map.png` (420x420, `Chart.STEP`/`ZOOM`). Rerun it after changing
geography; it is the only loop over the whole world, and it is offline.

**The clearing, the hearth and building.** `World.in_clearing` (radius
`World.CLEARING` round `START`, and a box round every `VILLAGE` plot - the
cantina's is past the circle) has no props: it is where the village goes. It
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
`House.blocks` cells as taken; a night counts as indoors only in `House.INSIDE`. After the opening shot the camera goes over to the plot (`_show_site` at
`PLOT_ZOOM`) and he says `casa` - the plot's own balloon says what it wants; with a floor's
worth carried the plot pulses (`House.beckon`) and he thinks `cimientos`.
**Buildings ask for their own materials**: near one (`House.near`) its balloon
(`House.ask`, a `Speech`) shows what the next stage still `needs()` - its costs
less what it has been `given`. `E` beside it hands over whatever of that you
have (`Bag.take_out`: the bag first, then the stores), so a stage may cost
more than a bag holds (a partial hand-over is `Player.GIVE` with the pieces
flying to it); once nothing is missing the same `E` spends the
energy and `_raise`s it, each blow throwing its share of the stage's materials
into the floor (`_pieces`, `_use`). `given` is saved per building. The roof does not fade
while he walks round building (`show_inside` is off during `_building`).
**Tools are learnt from people**: every tool has a teacher (`teaches` in
`Folk.KINDS`), `Village.taught()` is what he knows, and the workshop screen only
offers `_bench()` - what `_maker`, the teacher you are talking to, teaches: at
their bench in their building once it is up (everyone who `builds`; met
outside, they only chat), wherever you find him for Ruma, who builds
nothing. Opened with its key, it has no recipes.

**Indoors is somewhere else.** Once a building is finished, its door
(`House.DOOR`, also the granary's; the open-fronted sheds' `SHED_DOOR`, their
whole front; the stoneyard's `STONEYARD_DOOR`, the gap in its walled front) leads to its `Interior`: one PixelLab `create_room` picture per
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

**The bag and the stores.** `Bag.carried` is the bag's materials, in its places
(lesson 69, below: `Bag.places`, 8 until Bruk sews you a bigger one: `Bag.SACKS`, 16 then 24, paid in flax
and herb, a row on his bench at `Bag.SACK_ROW` past the master's tool, `Folk.KINDS`' `sacks`,
`_make_sack`; lesson 55); `Bag.stored` is what was put on a finished building's heap - the
carpentry's logs, the stoneyard's blocks, the fishing hut's fish, the smokehouse's
meat, the granary's herbs - `House.KINDS`' `stores`, an Array (`[]` for none) so
one store can take several things: `_storable` lists every one you carry some of
and `_store` puts them all away in one hand-over. Every price is checked
against `Bag.stock()` (bag + stores) and paid by `_pay` (`Bag.take`: bag first, then store), so
stored wood is spendable anywhere. Reaching for more of something the bag is full
of is refused before any energy is spent (`_full`, asking `Bag.full`): `Player.STRAIN` (PixelLab
`v3`, rows 72-79), a few `Sweat` drops, and the HUD's counts flash (`_bag_is_full`).
`Player.GIVE` (PixelLab `offer`, rows 80-87; `THROW` is 11, PixelLab `throw`; `LAY`, `POUND`, `THATCH` are 12-14, PixelLab `build_floor`/`build_wall`/`build_roof`, the building gestures `House` stages' `acts` name (lesson 90); `WAKE` is 15 and borrows `REST`)
is both arms held out, for paying a teacher and taking the tool back. `_show_stock` dresses the sack on his back (`Player.carrying`). Stores are filled with `E` beside the heap in the
finished room (`_act_indoors`, within `Interior.STORE_REACH`; `Player.GIVE`
and the pieces flying to `Interior.store_spot`), which lights up
(`Interior.store_lit`, its corner of the picture redrawn at `Harvestable.LIT`)
whenever the key would put something on it, and spend like the bag everywhere, buildings
included. A store's heap is drawn as full as it is (`Interior.fill`, from
`main.gd`'s `_heap_of` -> `Bag.kept`): `heap` is that corner of the room at
`HEAP_LEVELS` (bare, a little, full from `Bag.STACK`), laid over the picture at
`heap_at`, the new level dropping in. A store of several things has a heap each
(lesson 47): `heap` is the first of `stores`, `piles` the rest (material -> `art`, `at`;
a patch of bare floor inpainted, its bare level the room; also in `blocks`), `Interior.heaps()`
lists them, `fill` takes material -> amount (`main.gd`'s `_heap_of`); lesson 52 adds the yew to the carpentry and the resin to the stoneyard, a pile each, and lesson 58 the flax to the granary.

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
villagers are added. `Routine.DOES` is the verb table (`pasear`, `quieto`,
`ronda`, `trabajar`, `corro` - a seat each round the place, `Routine.SEATS`,
facing in - and `dormir` - home and out of sight, `Villager._indoors`, so
`Villager.asleep` and there is nobody to talk to). Every routine is the same day:
work from dawn, the ring round the hearth (`fuego`) at sunset, bed at dusk. A
villager is streamed in at its routine's place for the current phase (not at
`home`), and `Village.send` (on `phase_changed`) calls `Villager.go`, a BFS bounded
by `DETOUR`. Bad lines `push_warning` with file:line and are skipped. When the
game is first exported, `data/*.txt` must be added to the export's include filter
— they are not resources.

**The rod is drawn too.** `rod.gd` puts a stick, line and float in the fists of the
`grip_cast`/`grip_wait` rows (`HANDS`, one point per heading); PixelLab could not
draw one rod reliably and no picture can aim a line at the water you cast at.
**The sack** (`Walk/Sack`, `player_sack.png`) is PixelLab equipment over the bare walk, worn over all seven walks (same column, heading's row), over him except facing us (`SACK_BEHIND`), moved by `--layer` to match the committed sheet's rows (two of them lower than the export), flat, half or full by the bag's total (`HALF_FROM`, `FULL_FROM`), with the two most carried materials poking out of half and full (`POKES`, sprites `Poke` and `Topmost`), hidden with the walk during actions. **The walk carries the tool in your hands**: `player_walk.png` is six walks stacked
(bare, then `Toolkit.KINDS` order), and `Player.holding` picks the block. The walks are PixelLab
`v3` animations ("legs stepping clearly apart", "keeps holding the axe"), not the
`walking-8-frames` template, which merged the far leg into the near one sideways
and dropped the tool on the far side: 9 columns (`Player.WALK_FRAMES`), frame 0
standing, 1-8 the looped stride, footfalls on `Player.FOOTFALLS`. Villagers are
still on the template (8 frames, their own `FOOTFALLS`), except the walk home
from work: `Villager._carry` swaps to `Folk.laden_of` (`villager_NN_carry.png`,
a PixelLab `carry` state hugging the load, walked in v3 because the template
dropped it), and `Handover` throws the material's icon in at the door. The axe, pick and hoe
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
`Thought.first(id)` is the same once-ever for something that is not a line
(a teacher showing you round their room), saved with the thoughts.
Every row is thought **in pictures**: `Bubble.show_signs` lays PixelLab
pictograms (`assets/ui/glyphs.png`, names in `Bubble.GLYPHS`) on a slab of rock;
`says` is the same in words, spoken over them, and `text` (rows with no `says`)
is only the meaning, for the table's reader.

**The camera goes and shows.** `_show_place` (input off, `_handing`, `Player.still`)
tweens the camera's `offset` to a point, holds, and comes back, saying a `HINTS`
line on the way back: `_show_site` for a staked-out building (the plot at
`PLOT_ZOOM` after the opening shot, with `casa`), `_show_hearth` the first time he
is spent (`cansado`, deferred through `_hearth_due` until he is free), when the
village's fire says what it is for.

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
(memoised, bent by shifting the whole line across itself by noise read at the nearest point - `_near_road`, lesson 77, so the width holds; brooks still use `_near_line`'s per-cell warp -, `ROAD_HALF` wide, only on `ROAD_ON` dry land) makes a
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
A footfall parts them (lesson 72): `main.gd`'s `_footprint` (his and every
villager's) calls `Ground.brush`, which leans each flower within `BRUSH_REACH`
the way the walker is going (`_strides`: their last footfall) by the sprite's
`skew` - bent at its base - and `_sway_back` swings it upright over `BRUSH_FOR`.
Grass tufts are adornments too (lesson 75): `ADORNS`' `blades` percent of cells
with no flower (`adorn_at` = `_flower_at`, else `_blades_at`), even, not in
meadows, rows `blades_from`.. of `decor.png` (PixelLab `grass_blades_1-4`);
`World.flowers(picture)` keeps bees off them.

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
**Birds** (`Bird`, lesson 76) are a flock per node, a `Sprite2D` per bird: `World.bird_at`
(`Bird.KINDS`' `share` on open ground, `trees` on a tree cell - one perched up
it), streamed by the `Streamer` (`birds`, `flown`, `AWAY`). Within `SCARE` they
take off staggered, each on a way out away from you (`SCATTER`) that its heading
swings about (`WANDER`), at `SPEED` (faster than his walk), climbing to `HIGH`,
freed once all are `GONE` px off; `birds.png` is PixelLab: pecking and, a
separate wings-open object, flapping (`pixellab.py objects ... birds.png`).

**Talking.** People answer the action key with a `Speech` balloon over their
head (`Villager.say`): their `tells` in words over their `says` in
`Bubble.GLYPHS` (`Folk.telling`). `Village.ahead`
(within `Village.TALK`, roughly in front - `Player.AHEAD`, shared with `_target`) wins over props in `_on_gather_requested` and
`_aim` lights them. Materials are shown as a count and one picture
(`Speech.signs` puts an int before the glyph; `Speech` paints it "10x" in dabs of the
plus glyph's ochre and charcoal, `DIGITS`, not in the font). Balloons undo the
day's tint (`Clock.tint`, inverted in `Speech._process`) so they stay as pale
as the thought at night. The HUD's energy bar draws the `energy` glyph beside it.
**Teachers** (`teaches` in `Folk.KINDS`) are not streamed until
`Village.lessons[who]` reaches `Folk.ASKING`; Urko (`Folk.ELDER`, sheet
`villager_20.png`) is set `COMING` (`Village.send_for`, `NEIGHBOUR_COMES` ms
later) by `_raise` finishing your house (`_send_for_neighbours`) and fetched by
`Village.tend` once `due` and you are near your door: `Village.come_to` hurries
him in from just off screen and he waits beside it. Talk = ask (`Folk.asking`:
`meets`, then the price); talk with the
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
everything else asks about them all. Finished, `_housed` sets `HOUSED` and the
builder comes over (`come_to`, following for `COME_FOR`) to say their `thanks`; the
first time inside their finished building `_show_round` (`Thought.first`) has them
say their `bench` line, then their `heap` line over the store, each under the
spotlight. When is a column: `comes: &"casa"` (your house finished) or `after: <who>`
(set `COMING` by `Village.next_after` when that one teaches, fetched once `due`,
`Village.NEXT_TEACHER` ms later). The chain: Urko (axe, workshop) after the house;
Tarsa (`Folk.MASON`, pick, `House.STONEYARD`) after Urko; Ameka (`FISHER`, rod,
`House.FISHERY`), Bruk (`FARMER`, hoe, `House.GRANARY`), Ruma (`FIREKEEPER`,
`villager_22.png`, fire, `House.INVENTOR` at `World.VILLAGE[&"taller"]`, `invents`) and Dako (`HUNTER`, `villager_23.png`,
spear, `House.SMOKEHOUSE`), each after the one before. Brak (`Folk.COOK`, 24,
`villager_24.png`) `comes: &"cosecha"`:
`_harvest` calls `_send_for_neighbours(&"cosecha")`. He teaches nothing:
`Village.about(who)` (anyone with `comes`/`after` is nowhere until `ASKING`)
replaced the old teachers-only test, and `_talk` sends him to `_commission`
(stake out `House.CANTINA`, say `meets`, show the site). Once it is up (`TAUGHT`,
`taught()` skips rows without `teaches`), his bench (`Bench` with `_cooks`) lists
`Dish.KINDS`; `_cook` pays crops (`Bag.take_harvest`) and plays `_exchange`,
which takes the picture coming back and what to draw the price as
(`Handover.pay`'s `icons`, `Dish.CROP_ICONS`). Dishes go into `Bag.dishes` and
are taken in hand from the inventory's row (`CraftMenu.dish_picked` ->
`_take_dish`, `Bag.DISH`/`eating`) and eaten with the action key ("Comer", `_eat`):
energy back at once, the one way besides sleep; `comer` is thought after the
first one is cooked.

**The village is laid out**: `World.VILLAGE` names seven plots in two rows either
side of the square the hearth is in - stoneyard, house (`PLOT`), carpentry to the
north, fishing hut, smokehouse, granary to the south, and the cantina at the
south row's east end - and every builder's `site`
is one of them, `home` its `Folk.DOORSTEP`. The paths leave from the east of the
square; the pond (`LAKES[0]`) is a short walk south-west, for learning to fish.

**Hunting.** With the spear in hand, `E` throws it at the nearest animal within
`THROW_REACH` (`_prey`, `_hunt`): `Player.THROW`, the spear flying as a
`Handover`, `HIT_SITTING`/`HIT_RUNNING` percent to land, `Critter.hunted` and its
`meat` into the bag; a miss shakes the inventory's button (`Hud.deny_catch`). Meat is
the fifth material (`Bag.carried`, the HUD, `icon_meat.png`).

**Materials that shared the bag** (lesson 47; since lesson 69 every material takes its own places): `Bag.SHARES` put oak (`&"oak"`, from the oak look's and its stump's `LOOKS` `gives`, `Harvestable.gives()`) in the wood's `CARRY` and obsidian (a material now; its `Errand` row has `material`, so the errand counts `_have_of` the stock and `_deliver` pays it) in the stone's; lesson 49 adds resin (stone's part too) and flax (the herb's), both former finds made materials the same way, their pictograms their errand icons, and the yew (the wood's), so the masters that wanted a yew find want the material and the bench drops the " + " when `finds` is empty. Oak is kept for later: nothing asks for it yet.

**Seed is carried like the rest**: `Bag.give_seed` keeps what has room in the bag's places
(`row_room`) in `seeds` and drops the rest - a harvest with a full bag of its grain is not
refused (lesson 60); the granary `stores` `[Bag.SEEDS, &"herb"]`, `SEEDS` being every
crop at once, into `seed_store` (`Bag.has_for`/`put_away` know the case). Sowing and the seed slots count both (`seeds_of`, `all_seeds`). A
harvest also gives the crop itself (`Bag.give_harvest`, as much as the row has room for,
into `harvest`), which is what dishes cost; the cantina `stores`
`[Bag.HARVEST]`, every crop at once, into `harvest_store`, and the cook's prices
are checked against both (`all_harvest`).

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
explain. The house's: `casa_hecha` when its last stage goes up (`_raise`),
`dentro` the first time through its door (`_go_in`), `hogar` and `dormir_casa`
the first time at its hearth, cold and burning. `NightLight` (a `PointLight2D`
that only shows as `Clock`'s tint darkens) is a fire's pool of light and the faint
aura round him at night; balloons have `light_mask` 0, since they already undo
the tint and a fire's light would burn them white. Their pictograms `sleep`, `energy`, `full`, `tired` are in
`glyphs.png` after the first twelve.

**Saves are versioned** (`SaveGame.VERSION`, 4): an older file is refused
rather than converted; there is no compatibility code in `_load`. There are
`SaveGame.SLOTS` (5), one file each (`user://partida_%d.save`), carrying a
`title` and a `saved` Unix time besides the game. `Slots` (`slots.tscn`) is the
one list for both ends: `open_to_load` from the menu's "Continuar" (empty slots
greyed), `open_to_save` from the quit dialog's save button (a name line, focus
on `main.gd`'s `_slot`, a second press to save over another game); it emits
`chosen`, and `SaveGame.resume` carries the slot across the scene change
(`NEW` for a new game). Each slot has a bin (`icon_bin.png`): two presses
(`_doomed`) and `SaveGame.erase`; a `Nombre` button beside it retitles a game in place (`_editor` takes the button's place in its row; `SaveGame.rename` keeps `saved`; `retitled` tells `main.gd`'s `_title`; Esc is heard in the editor's `gui_input`, since a focused `LineEdit` keeps it); `closed` tells the menu, which drops
"Continuar" if nothing is left. It opens over the paused quit dialog and pauses
nothing itself.

**Stubble goes under the hoe** (lesson 58): `_sowable` lets through a prop `Harvestable.ploughed` (no `hits`, not solid: the bush's and flax's stubble), and `_till` buries it (`_plough_under`: `Harvestable.plough`, `_regrows` erased), so it never grows back. With the hoe on an empty furrow the key says "Allanar" (`_untill`, `Ground.untill`).

**The keys in the game** (lesson 59): the quit dialog's `Help` button (field only, like `Save`) emits `help_requested`; `main.tscn` instances `instructions.tscn` after `QuitDialog`, `process_mode` Always, so the first Esc closes it and the second the dialog.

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
within `Chart.SIGHT`, saved, drawn smoothed (`Chart._mist`). Buildings are their
own picture at the stage they are at (`House.snapshot` -> `Chart.draw_building`,
Lanczos thumbnails cached in `_thumbs`), fires their burning frame
(`Chart.fire_shot`, at least `FIRE_LEAST` wide), and the followed mission a gold
ring that breathes, or an arrow at the window's edge (`Chart.draw_goal`), named
in a `HEADER` line. **The corner map** (`Minimap`, the HUD's `Mini`) is `Chart.DETAIL_MAP`
at its own `SCALE` (`Chart.DETAIL`, lesson 74; `Chart.MAP` doubled before) round him with the same buildings, fires and mission, asked for
through Callables (`Hud.watch_map`); only the fog is handed over (`map_seen`).
`mapa` is thought past `FAR` cells from where he woke.

**Missions** are every building staked out and not finished, yours first
(`main.gd`'s `_missions`: stage, what it still wants against your stock). The
inventory has a tab of them (`CraftMenu`, `mission_tracked` picks one); the two
maps mark the followed one (`_tracked_mission`: the chosen one while it lasts,
else the newest; `_tracking` is not saved).

**Who has something for you** (lesson 50): `main.gd`'s `_beckoning` (the bear, the
mammoth, `_errand_waits`: `_talk`'s own tests, so the mark never lies) sets
`Villager.beckons` each frame outdoors, a bobbing PixelLab `!` (`icon_beckon.png`)
over the head, hidden while they speak; the map gets the same list
(`Chart._beckoning`) and draws it full-size over the person.
The map's wheel zoom is heard in `MapScreen._input`: `Dim` stops the mouse,
and with it the wheel, before `_unhandled_input`.

**Errands.** A settled villager (`Village.works`) with an `errand`, talked to
outdoors with none of theirs open, sends you for a find (`_send_on_errand`) - the
first always, later ones only a `Clock.DAY` after the last and while an unmade
master's tool wants more of that find than you have (`_errand_waits`,
`_errand_wanted`, `_errand_done`; lesson 50):
`Errand.spot` picks a random cell of its zones (`far` from `START`, walkable, no
prop or path, open round it; `NOWHERE` after `TRIES`), `_place_find` stands an
`Errand.make` sprite there (`_finds`, re-placed on load), and `_errands[who]`
(`find`, `cell`, `found`) is saved. Within `Errand.REACH`, `_intent` offers its
`verb` (`_pick_find`, after the person check); with it in `Bag.finds`, talking
to them `_deliver`s it (checked first in `_talk`, before the building one) into
`Bag.finds_given`, kept for later use. Since lesson 78 an errand is **offered,
not given**: `_offer_errand` asks, `_offered` waits for the action key ("Ir con",
first in `_intent`) -> `_accept_errand` (`_send_on_errand` only picks the spot);
walking off (`_watch_offer`) is a no until the next day (`_turned_down`, saved).
Accepted, `Village.lead` takes you there now: `Route.far` (A*, bounded by the box
round both grown by `MARGIN`) once, walked `LEG` cells at a time (`_lead_on`,
`Route.find` per leg), waiting past `LAG`, at `LEAD_PACE` (`Villager.lead`/`unlead`,
plan `guiar`; `escort` is skipped by `send`, let go by `stream`); there `led` ->
`_on_led`, and they wait to be handed it on the spot (`_deliver` `release`s
them). Not saved: a half-done errand is offered again. Each open errand is
still a mission (id `Errand.MISSION + who`) but with no `at`, so no map
arrow; errands come last in `ids`. **One voice at a time** near him
(`Village._someone_speaking`, `_quiet_until`/`TURN_GAP`, `may_speak` handed
to each `Villager` for chats): hails, chats and tales wait their turn.

**Water's edges** (lesson 79): nothing grows on a cell beside water (`World._by_water`); brooks get `ground.gd`'s `_brook_edge` (shade, lip, ripple) and, where a path crosses, a row of stepping stones (`World.stones_at`, `fords.png`, on the cell nearest the path's middle, `_road_off`); paths through `ROCKY` zones draw `ROCK_ROAD`; bog pools (`POZA`) are tinted `POOL` (not against the sea); the beach is `BEACH` 10 wide at `lush` 88 and the coast jags (`COAST_JAGS`); past the world's edge is crag beside `ROCKBOUND` zones, else `FRONDA`; land-land frontiers fade on past their ragged line (`_fade`, `FADE`, `FADE_FROM`), and `BLEND`/`MINGLE` are 6.

**Heights are only drawn, but waterfalls are walls** (lesson 81): `World.tier_at` (any point, in cells: `HILLS` noise plus a `CRUMPLE` octave, cut in `STEP`s up to `TIERS` - 2 on 20-cell hills: the user found 3 on 13 too many cliffs -, held down within `LOWLAND` of the clearing) and `height(cell)` (its centre, memoised). `ground.gd`'s `_cliffs` (cached in `_steps`, a third pass) finds the step inside a cell (`_crossing`) every `STEP` px: going down south it hangs a `_face` of the quarry's rock (`FACE` a step), east or west only a `SIDE_SHADE` (a polygon that does not triangulate is skipped); never on water, banks, brooks or paths (`_terraced`). A brook row's level is its highest cell (`World.brook_row`); `World.falls_at` (memoised in `_falling`, a whole run at once) is a row a step below the one above, and `World.walkable` is false there, so the `Streamer` walls it: you go round a fall on the bank (the user's choice). `_show_falls` lays `waterfall.png` (a PixelLab curtain, no sides, 64x30) across the run, `FALL_INSET` in each side, cut with `region_rect` for one cell, two pieces for three, its top at the land's step beside it (`_crossing`), `_pour` stepping the region. Land walkability is untouched: every path and errand was laid over this map, but whoever crosses a step makes the gesture: `Climb` (the player's and each villager's `climb`, `ground` = `main.gd`'s `_step_at`, -1 indoors or off `_terraced` cells) climbs a face in heaves (`PULL`, `SCRAMBLE` on average, `BOB`) and pulls over the top (`HOP_UP`), jumps off an edge (`JUMP_FOR` at `LEAP`, the body lagging the feet by `FALL * t(1-t)` plus `HOP_DOWN`; `landed` is a footfall), hops a side step (`SIDE_HOP`); legs hold their stride while `airborne`; the player only on his own feet.

**Masters at home** (lesson 82): one left in the street follows you in (`Village.welcome`'s `door`, `FOLLOWS_IN`, `_visit` so a late one does not enter an empty room; `_show_round` waits for them settled); indoors `Villager.bench` (`Interior.ROOMS`' `works`, `works_facing`, `master` beside the bench) plays their one-row PixelLab `work` sheet (`Folk.work_of`, `WORK_FRAMES` 9) there and back (`_toil`, `_at_bench`); any `_face` leaves the bench.

**Caves** (lesson 85): `Cave.MOUTHS` (a cell at the foot of each `World.CRAGS` massif; `Cave.mouth` is its picture and rock boxes, `World.prop_at` grows nothing `by_mouth`). Walking to `mouth_spot` is `main.gd`'s `_enter_cave` (`_cave` set, `_indoors` too, `_room` null - anything that means "a room" asks `_room`); `Cave.dig(n)` is a seeded depth-first maze of `MAZE` cells, each a `BLOCK` of 2x2 cells, `LOOPS` walls knocked through, exit through the south wall, rock in dead ends (`OBSIDIAN`, else ORE) and now and then a passage, at `AT + SPACING * n`; drawn on a dual grid with the 16-tile Wang sheet (`WANG`: rock corners NW 1, NE 2, SW 4, SE 8), a darkened rock `FACE` under walls facing south, walls a box per run down to the face's foot. Dark by `Cave.shade` in `Clock`'s colour, so `NightLight`s show: `lamp` round him (`SEES`) and daylight at the exit. Its rocks are `Streamer.place`d (no sweep reaches them) and let go by `_stream` on `_leave_cave`; `_prop_kind` asks `Cave.holding` cells of the cave; quarried ones come back after `REGROWS` (`_regrow` erases `_worked`); `_intent_in_cave` quarries and eats; `_way_to` routes through `walkable`; a save is at `_outside()`.
**Asleep at home** (lesson 86): at night (`Clock.PHASES[moment()[1]]["night"]`) a master not awake in the street is `Village.welcome`d onto the room's `bed` (`Interior.bed_spot`) and `Villager.lie_down`s: `Folk.sleep_of` (three PixelLab frames, there and back, `SLEEP_FPS`) and a rising `sleep` glyph; `sleeping` hosts are not lit or talked to, and there is no `_show_round`. Rooms with no painted fire have a `fire` with `ring` (the campfire sheet's ring, `OUT` by day, `BURNING` at night via `burns_at_night`, blocked by `Campfire.FOOTPRINT`).
**Running, creeping and the homotherium** (lesson 87): `Player.GAITS` (walk, `RUNNING` with `run` held while `may_run`, `SNEAKING` toggled by `sneak`): `pace`, `cycle`, and a `sheet` of its own (`player_run.png`, `player_sneak.png`, PixelLab v3, bare-handed, no sack) swapped in by `_go_as`. `main.gd`'s `_breathe` owns the stamina (`STAMINA`, `RUN_DRAIN`, `CATCH_BREATH` after `BREATHER`, `_blown` until `BLOWN_UNTIL`, `winded` below `WINDED_BELOW` slows the walk, a point of energy per `RUN_COST` s; not saved) and shows it in `Vigor/Bars` (a grid of `EnergyBar`s with 16-px `icon`s and a `fill`). Creeping, every critter sees you at `SNEAK_SIGHT` of its range (`Critter._sees`). `Critter.HOMOTHERIUM` `stalks` (`_stalk`: prowls `ROAM` round its lair, chases at `CHASE` within `SIGHT` - your run beats it, your walk does not - loses you past `LOSES`, `SATED` after a maul); its lair is `Critter.lair(day)`, seeded by the day, so nothing is saved; `_tend_prowler` puts it there within `PROWLS` cells. `_mauled(by)` serves both beasts, their line in `KINDS`' `mauls`.
**Hunger and sleep** (lesson 88): `main.gd`'s `_fed` (gone in `HUNGRY_IN`, `NIGHT_HUNGER` a night slept, empty costs a point every `STARVE`) and `_rested` (gone in `SLEEPY_IN`, a bench `NAP`, empty is `_collapse`: asleep where he stands till dawn, `COLLAPSED` energy), both saved, ticked in `_hunger_and_sleep` from `_breathe`. Fish or meat clicked in the inventory (`CraftMenu.food_picked` -> `_take_raw`) is `Bag.RAW` in hand (`raw`): "Asar" beside a burning fire (`_roast`, a `Dish` with `roasts`), else "Comer crudo" (`_eat_raw`, `Dish.RAW`); `_peckish` says when eating does anything. `Vigor/Bars` is a 2x2 grid: energy, stamina, hunger, sleep (52-px cells, or the panel touches the corner map).
**The market** (lesson 89): `World.MARKET` (a square of `MARKET_CLEAR`, in `in_clearing`, kept flat by `tier_at` and grassy by `_bareness`, reached by a `ROADS` line off the south road) has an everlasting fire and a `Market` node (`main.gd`'s `_market`, made in `_ready`, never streamed): three stalls (`market.png`, a row each, `TABLE` boxes) and a `Trader` at each (`Market.TRADERS`: `trader_N.png`, PixelLab v3 at 48, standing only; turns to you within `SEES`, says `hello` once). Beside one, `_intent` offers "Hablar con <name>" -> `_trade` opens `Stall` (`stall.tscn`, built like the bench; `buy_requested` -> `_buy`). `Bag.fossils` is a count, no place in the bag (shown in the inventory's title); `_pay_fossils` pays them at `_deliver` (`ERRAND_CHANCE`), `_bear_home` and the mammoth (`HUNT_PAYS`) and one cave rock in `ROCK_ODDS`. `Market.GOODS` are bought once (`_bought`, saved as `bought`): the waterskin multiplies `CATCH_BREATH`, the firestone empties `_relight_cost`, the fang sets `Critter.charm` and the sandals `Player.shod` (`_wear_goods`, in `_ready` too since `charm` is static). Icons: `Market.icon(good)`, `ui/market_goods.png` (the fossil, column 0, is also the `fossil` glyph).
**Stores show** (lesson 83): `_store` throws crops (`Dish.CROP_ICONS`) and grain (`Handover.throw` with a crop number draws `Crop.draw_seeds`; `pay` with `icons` null) as well as materials; `VillagePanel`'s needs read "-n ( [store glyph] m)" (`STORE`, cut from `Bubble.SIGNS`).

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

**Villagers work only at their trade**: `Village._works_at` (bound as `Villager.works_at`) is checked on arrival and before each blow; no spot near means a stroll (`STROLL`), `TRIES` misses give up till the next phase. The inventory's bag column is `Bag.carried`, with each material's store after it (`CraftMenu._kept`).

**Setting works down** (lesson 56): with a work in hand, `_show_ghost` draws a see-through `Work` (`ghost`: no body, its cell drawn under it) where it would go - `_aim_cell`, under the pointer if the mouse moved last (`_aim_mouse`), else the cell faced - tinted `GHOST_OK`/`GHOST_NO` by `_can_set`; `R` or the wheel turns a fence round its cell's four sides (`_fence_side`: south, east, north, west); a right click on a settable cell is `_set_from_afar` (beside: set down; else walk beside it, `_set_at`, set down by `_process` once `Player.following` is over). Saved as `[kind, across, flip]`.

**Ruma's works.** Ruma builds a workshop (`House.INVENTOR`) after teaching the
fire, and once it is up his bench (`Bench`, rows keyed `Work.ROW + kind` past
the tools) also makes `Work.KINDS`. Made works go into `Bag.works`; the
inventory's row (`CraftMenu.work_picked` -> `_take_up`) puts one in
your hands (`Bag.held == Bag.WORK`, `Bag.placing`), and the action key sets it
down on the cell you face if `_open_ground`. Set-down works are nodes kept in
`main.gd`'s `_placed` (cell -> `Work`, saved as `placed`), like fires: never
streamed, solid ones blocking `_walkable` and the `Streamer`'s `taken`. Beside
one, the axe takes it down (back into the bag), otherwise its `verb`: a sign
reads out its zone and the way home (`_read_sign`), a bench is a rest
(`_rest`: `Clock.pass_phase` and `Work.REST` energy). A game where Ruma had
taught before he built gets his site staked out the next time you talk to him.

**Dako's bear.** Once Dako and Ruma are both `HOUSED`, talking to Dako outdoors
starts a once-only hunt, kept in `main.gd`'s `_bear` (saved): `Bear.plan` picks
a `den` far off in the woods or heights and a `trail` of `TRAIL` cells away from
it, far end first (what the mission points at). The `Bear` node draws the trail
as paw prints, a sibling of `Tracks` that never fades. While `HUNTING` the bear
is a `Critter.BEAR` at the den (`_tend_bear`, `_beast`), shy for `Bear.SHY`
after it runs off (not saved), and never prey; it `charges` (`Critter.CHARGE`, a `WIND_UP` beat then a straight `RUSH` you can step out of) and `mauled` costs `Bear.MAUL` energy (`_mauled`). Critters are pinned by their feet (`Critter.pin`, the clear rows under each row of the sheet; the trapped bear in `Work` too). Ruma's bench offers `Work.TRAP`
only then (`_offered_works`, `Bench.open`'s `works`); it goes down only within
`AT_DEN` (`_at_den`), the axe does not take it up, and setting it (`_trap_set`)
makes its cell the den. On a `phase_changed` `SETTLE` later (or after a dawn: a night slept) with you `AWAY`
(`_spring_trap`) it is `CAUGHT` (`Work.caught` draws the bear in it); telling
Dako (`_bear_home`) gives `MEAT`, the bag first and the smokehouse's store the
rest, and removes trap and trail (`DONE`).

**Tarsa's mammoth.** Once Tarsa is `HOUSED`, talking to her outdoors puts a
`Statue` (a plinth at `Statue.CELL`, west of the square) up and scatters
`Statue.BONES` bones (`scatter`: open ground, `FAR` from `START`, `APART` from
each other), kept in `main.gd`'s `_statue` (`given`, `carried`, `bones`;
saved), drawn as `_bones` sprites. Bones are not a material: picked up
(`_pick_bone`, "Recoger hueso") they count in `carried`, and "Poner huesos"
beside the plinth (`_give_bones`) throws them onto it. `statue.png` is one
PixelLab object and ten states of it on one canvas, a picture per bone;
`picture()` is the bones given. The plinth asks like a building (`ask`), blocks
`_walkable`/`_blocked` (`Statue.blocks`) and covers its flowers. The mission
points at the nearest bone left, then the plinth.

**Benches show everything** (lesson 59): `Bench.open` always lists the tool, its master's version, every sack and every work; `show_state` greys what cannot be made now with why ("Ya la tienes", the sack before, `main.gd`'s `_offered_works`: work -> reason, only the trap).

**The masters' tools.** `Toolkit.MASTERS` has a better version of the axe,
pick, rod, hoe and spear, offered at their teacher's bench (row
`Toolkit.MASTER_ROW + kind`, `Bench.open`'s `finds`/`masters`) until made
(`main.gd`'s `_make_master`). Priced in materials and in errand finds out of
`Bag.finds_given` (`Bag.make_master` spends them); `Bag.masters` marks the
tool, which then never wears (`Bag.wear`) and is drawn with its own icon
(`Toolkit.icon_of`, `ToolSlot`'s `_master` through `Hud.show_tools`). Its edge
is one line where the work is done: `MASTER_YIELD` in `_work`, `MASTER_CATCH`
in `_cast`, `MASTER_AIM` in `_hunt`, `MASTER_EASE` in `_hoe_effort` (the plough tills one cell, for half the energy). The walk
still draws the plain tool in his hands.

**Fish you can see.** `School` (static, drawn by `Shoals` with its `_time`)
puts `FISH` shadows circling under every shoal and, a shoal at a time, a leap
(`fish.png`, PixelLab, with `Puff.SPLASH` out and in) - all worked out from the
clock and the shoal's position, nothing stored. Casting `Shoals.lure`s one of
them to the float (the only state); the float dips at `Rod.NIBBLES`; at
`action_hit` `Player.reel(caught)` has the fish come up the line to his hands
(the `WAIT` row `holds` for it), or the line go slack and `Shoals.scare` it off.

**Hunting leaves a carcass.** A hit spear leaves the `Critter` lying (`dead`,
in `main.gd`'s `_carcasses`, not saved); "Recoger carne" (`_pick_meat`, within
`Errand.REACH`, before the spear in `_intent`) takes its `meat` - the `_full`
check is there, not on the throw - and `Critter.taken` sinks it, as `ROTS`
does to one left lying.

**The village eats** (lesson 61). Each housed villager with an `upkeep` row
(Urko wood and Tarsa stone `PER_HOUSE`; Ameka fish, Dako meat, Bruk
`Bag.HARVEST` `PER_HEAD`) explains it after their thanks (`_housed`). At each
dawn (`_on_day_changed`, every day past `_fed_day`, saved, so a load never
charges twice) `_feed_village` takes `_upkeep()`
out of the stores alone (`Bag.take_stored`/`in_stores`: never the bag; the
field's from the cantina's pots, then the granary's grain). Anything short
raises `_upset` a grade (saved, with `_short_of`; lesson 68 below). The first
dawn paid in full ends it. `VillagePanel` (the HUD's `Upkeep`, left of the clock by
`APART`, `Hud._beside_clock`) shows the mood and each need "-n (stored)",
hidden while nothing is eaten; a click unfolds every store (`main.gd`'s
`_in_stores`). `main.gd`'s `_process` hands it the upkeep and stores every frame (it rebuilds only on a change), so it shows the stores as they are now.

**One row in the bag** (lesson 62; lesson 69 made it the whole bag). Crops, dishes and works shared the inventory's row: `Bag.ROW` places, a stack of up to `Bag.STACK` of one thing each. `Bag.row()` deals `harvest`, `dishes` and `works` into stacks when asked (nothing stored); `row_room(what, kind)` is what still fits (`ROW_CROP`, `ROW_DISH`, `ROW_WORK`). A harvest leaves what does not fit in the field; `_cook`, `_make_work` and `_take_down` ask `main.gd`'s `_row_full` first, which closes the bench and says so. `CraftMenu._build_row` draws the ten places (`PICTURE` `ToolSlot`s, an empty one with no picture), titled "Mochila (n de places)".

**A bag of places** (lesson 69). Everything carried but the tools is in `Bag.row()`: `[what, kind, n]` stacks of at most `Bag.STACK` (20), `what` one of `ROW_MATERIAL`, `ROW_SEED`, `ROW_CROP`, `ROW_DISH`, `ROW_WORK`, `ROW_FIND` (`ROW_ORDER`, materials in `carried`'s order), and `Bag.places` of them (`ROW`, 8; `SACKS`' `places`, 16 and 24). `row_room(what, kind)` (the last stack's room plus a stack a free place) is the one limit: `room`/`full`, `give_seed`, `give_find`, `give_harvest`, `_row_full`. No `CARRY`, `SHARES`, `load_of` or per-seed limit. How many places are taken is the inventory's title's to say ("Mochila (n de places)"). `CraftMenu` is one grid of `ACROSS` (8) `ToolSlot.SEED` boxes (a picture, or a crop's grain when `picture` is null), as many as the biggest sack, the bag's `places` shown; a seed, dish or work clicked is taken in hand. Under it "Guardar todo" (`store_all` -> `main.gd`'s `_store_all`: `_homes()`, only in `World.in_clearing` or indoors, every finished building's `stores` that `has_for` something, `Bag.put_away`) and "En los almacenes" (`_in_stores`).

**Five loads a day** (lesson 63). Villagers fill the stores a load at a time: `Villager._work`'s `HOMING` calls `bring` (`Village._bring` -> `brought` -> `main.gd`'s `_on_brought`: `Bag.store` 1, `Hud.village_brought` -> `VillagePanel.brought`, the count lit and a top-level "+1" rising to the panel's foot). `Village.gathered` (who -> loads today, saved, emptied by `new_day` at each paid dawn) stops at `Folk.GATHERS` (fewer when hungry, `Village.LOADS`); out of sight (or strolling for want of work, `Villager.working`) `Village._process` counts a load every `TRIP` s of a `trabajar` phase. `done(who)` (quota met) turns a `trabajar` plan into `_pastime`: a chat (`charla`, `with` a partner from `_company`, `CHAT_LINES` lines of `CHATTER`/`GRUMBLES` in `aside` balloons that take no keys and do not hold him, `Village.speaking`), the pond (`Routine.named("laguna")`) or a round of the hearth and two doorsteps, a new one every `SPARE` s. `send` is connected `CONNECT_DEFERRED` so dawn's `day_changed` (upkeep, `new_day`) comes first. Angry, every settled villager wears `cross`, a PixelLab storm cloud (`icon_angry.png`) where the `!` goes, and the bear's and mammoth's `!` are off. `_housed` has them say what they bring and what they do after, before the upkeep. The first fence in hand thinks `valla` (`{rotate}`: `KeyPad.keyed` falls back on the input map).

**Villagers on the corner map** (lesson 64). `Minimap.people` (`Village.about_now`: world position of the streamed, routine place of the rest, nobody asleep or `dormir`) and `beckoning` (`main.gd`'s `_beckoning`), handed in by `Hud.watch_people`: a token each since lesson 80 (`Minimap._token`: their own face cut from the standing front frame at its own size and cut round, `_head`/`HEAD`/`FACE_DOWN`, on an ochre `FOLK` disc barely bigger; you on a gold `YOU` one), the `!` over a beckoning one, nobody under the mist (`_seen`, the fog's blocks kept too).

**Weather** (lesson 65). `Weather` (a `Node2D` child of the player's camera, z 90, drawn drops landing as squashed rings) is the twelfth table: `KINDS` rows (`CLEAR`, `RAIN`) with `chance` (a weight: rain 10 of 100), `tint` and `drops`. `roll()` at every paid dawn (`_on_day_changed`'s loop), fading in over `TURN`; `restore` on load (saved `weather`); `indoors` hides the drops. `Clock` multiplies its colour by `Weather.tint`; `Hud.show_weather` writes "Día n, lluvia". Rain changes nothing else yet.

**Neighbours' fires** (lesson 66). `Interior.ROOMS`' `fire` (the fishing hut's and the smokehouse's painted fire pits) gets the hearth's flames and glow (`_flame_at`) but none of its asking or sleeping (`has_hearth` stays false); `main.gd` sets `lit` to `Clock.PHASES[phase]["night"]` on every `phase_changed` (`burns_at_night`). The carpentry, stoneyard, granary and Ruma's workshop have no fire in their pictures.

**The village warns, and sulks by grades** (lesson 68). `_upset`/`Village.upset` is a grade, `Village.CONTENT`, `UNHAPPY` (a dawn short), `ANGRY` (two in a row); `Village.LOADS` and `SLOW` are, by grade, the loads a day (5, 3, 2) and how much longer each blow, door pause (`Villager.slow`) and out-of-sight `TRIP` takes: hungry, they still work. Only `ANGRY` wears the cloud and makes `_errand_waits` false, `_talk` outdoors complain, `_build` refuse and the bear's and mammoth's `!` go. `main.gd`'s `_tomorrow` is what the next dawn will lack (upkeep minus stores minus `Village.coming`, the loads still due today); `VillagePanel` reds those needs and shows "Mañana faltará", and `_warn_short` says it at `WARN_AT` (sunset) once a day (`_warned_day`).

**Talking for its own sake** (lesson 70). Settled villagers talked to outdoors with nothing to ask go to `main.gd`'s `_chat_with`: the next chapter of their story (`<Name>_Recuerdo<n>`, `Dialogue.chapter`), one a day (`_told_on`, saved), read by `_converse` a turn at a time - lines spoken by `Yo` (`Dialogue.ME`) go in his own `_says` balloon; Esc (`Speech.hushed`) or walking off ends it, `_conversing` keeps `_talk` out meanwhile. Otherwise one line of a **pool** (`Dialogue.POOLS`: `Saludo`, `Charla`, `Lluvia`, `Fuego`, `Hambre`; `Dialogue.pick`), now and then their `Cuenta`. `Dialogue.turns` keeps each line's speaker; `_keep_all` reads every pool, pair chat and tale once at start (`kept`), since they are said by people who cannot wait for a reading. `Village.heard` (saved) is every chapter, chat and tale heard. `Village._exchange` gives a pastime chat a script (`Corrillo_<A>_<B>_<n>`, names sorted, unheard first; else those or `Corrillo_<n>`, spoken by `A`/`B`), shared by the two `Villager`s (`_script`); heard only within `OVERHEARS`. `tend` adds `_hail` (a `Saludo` line in passing within `HAIL`, once a phase, `Villager.remark`) and `_tell_tale` (at dusk within `TALE_NEAR` of the hearth, a `Fuego_<n>` whose speakers all sit in the ring, `round_the_fire`, once a day). Words in `data/dialogos/<name>.yarn` and `corrillos.yarn`; stories keep to the clan's.

**Questions** (lesson 67). `instructions.gd` has a second table, `FAQ` (question, answer), under a "Preguntas" tab built in code (`_build_faq`, `_show`; a `ScrollContainer`, answers wrapped at `FAQ_WIDTH`); the tabs wear `TAB_ICONS`, Volver `icon_menu_back.png`, and the scroll bar is `theme.tres`'s `VScrollBar` (a PixelLab stick, `scroll_grabber.png`). Keep it true when a mechanic changes: it explains how things work, not just keys.

