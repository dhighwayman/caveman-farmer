# Caveman Farmer

A tiny top-down pixel-art starting point in Godot 4: one stage, one character,
two actions — plant a crop, or work whatever is growing on the tile you stand on.

## Run it

1. Install Godot 4 (`brew install --cask godot`, or from https://godotengine.org).
2. Open the Godot project manager → **Import** → pick this folder's `project.godot`.
3. Press **F5** (or the play button).

## Controls

| Key | Action |
| --- | --- |
| `WASD` / arrows | Walk |
| `Space` / `Enter` | Plant on the highlighted tile |
| `E` / `F` | Chop, break or pick up whatever is on it |
| `1` - `4` | Take a tool from the quick bar, or put it away |
| `E` / `F` | With the rod, cast from the bank where the water ripples |
| `B` | Build the shelter, one stage per press |
| `R` | Sleep until dawn |
| `I` / `C` | Open the workshop: character, bag and crafting |
| `Esc` | Back to the menu, or close whatever is open |

Both actions play an animation, and the effect lands on the frame the hands do -
so the axe causes the tree to fall rather than accompanying it, and chopping
cannot be sped up by mashing the key. Working costs energy, shown as a bar under
the counters; the day is eight two-minute moments, shown as a ring of stones with
the sun or moon in it, and it tints the whole world as it turns.

Planting turns the tile to soil and drops a seed that grows through three stages
(6 seconds each).

The field starts covered in things to work: trees (3 hits), ore (4 hits), berry
bushes, and loose logs and stones. Trees and ore don't hand you anything
directly — they leave a log or a stone on their tile, which you then pick up, so
clearing a tree is two actions rather than one. A picked bush regrows after 25
seconds, which makes it the only renewable source of herbs. Counters for wood,
stone and herbs sit in the top-left. A tile with something on it can't be
planted until you clear it.

What you gather goes into four tools: a bonfire, an axe, a pick and a fishing
rod. They live in a quick bar along the bottom, one key each, and the right tool
halves what its job takes out of you — an axe on a tree, a pick on ore. Each has
a durability bar and breaks when it runs out. The workshop (`I`) is where you
make them, and doubles as the expanded inventory and the character sheet.

It also goes into a **shelter**, put up in three presses of `B` — a stone floor,
log walls, a thatch roof — each stage priced in the material it is made of. Sleep
under the finished roof (`R`) and you wake at dawn restored; sleep in the open and
you wake at 60%. Dawn on its own no longer gives anything back, so the day now has
to be ended rather than merely survived.

Run low enough that the energy bar turns red and you are **tired**: you walk at
60% and you cannot swing at anything. Picking things up, planting and fishing
still work — being tired narrows what you can do rather than stopping you. The
river holds **fish**, marked by spreading ripples, and the rod casts into them
from the sand, which is the one ring of border you can walk out onto.

## Layout

```
art_src/           raw AI-generated art (not imported by Godot)
assets/            game-ready pixel art (PNG)
scenes/
  main.tscn        the stage: ground, tile highlight, entities
  player.tscn      CharacterBody2D + sprite + camera
  crop.tscn        a single planted crop
  prop.tscn        one harvestable: tree, log, ore, stone or bush
  hud.tscn         counters, energy bar, the day's clock and the quick bar
  menu.tscn        title screen: play, instructions, quit
  craft_menu.tscn  the workshop: character, bag and crafting bench
  instructions.tscn  the key table, over the menu
  quit_dialog.tscn confirmation; quits or goes back to the menu
scripts/
  grid.gd          grid cell <-> world position maths
  main.gd          builds the stage, plants, gathers, crafts, pays in energy
  player.gd        movement, walk cycle and the six action animations
  crop.gd          growth stages
  harvestable.gd   the five props: hits, cost, yields, what they turn into
  toolkit.gd       the four tools: cost, durability, job helped, gesture, icons
  tool_slot.gd     one quick-bar slot: key, icon, durability
  tool_row.gd      the four slots in a row; used by the HUD and the workshop
  house.gd         the shelter: three stages, and how a hut is drawn standing up
  shoals.gd        the ripples that say where the fish are
  craft_menu.gd    the workshop screen
  instructions.gd  the key table
  clock.gd         eight moments a day; a CanvasModulate that tints the world
  clock_dial.gd    draws the ring of eight stones with the sun or moon
  energy_bar.gd    draws the energy bar
  hud.gd           updates all of the above
  highlight.gd     outlines the current tile
tools/
  import_art.py    turns raw art_src/ images into game-ready sprites
  make_font.py     draws the pixel font atlas
  make_icons.py    draws the two icons no generated image survived at size
```

## How the grid works

Tiles are 32x32 squares, axis-aligned, so a cell maps to a world position by
plain multiplication and `Grid.world_to_cell()` divides back — "which tile am I
standing on" is just the player's position run through that. Tiles are centred
on their cell, which is why the inverse shifts by half a tile before flooring.
Depth sorting is handled by `y_sort_enabled` on the `Entities` node: whatever is
lower on screen draws in front.

There is no backdrop image - the world is tiles all the way out. A border of
impassable tiles rings the farmable field, blocked by four static walls (one
per side, rather than a collider per tile) and backed by camera limits, so the
view stops at the border's outer edge and the void beyond is never visible.
That is what lets `BORDER` stay as narrow as 8 tiles. Its first ring, the sand,
is the exception: the walls sit one ring out so the bank can be walked on.

The project started isometric and was converted; the art was generated as
isometric diamonds and gets unrotated at import (see below) rather than
redrawn.

## How the props work

The five harvestables are one scene and one script, because they differ only in
four numbers: how many hits they take, what the last hit yields, what they leave
behind, and how long that takes. `Harvestable.KINDS` is that table, and a kind's
number is also its frame in `props.png`, so switching kind is `_sprite.frame =
kind` with nothing to keep in sync. `_become()` recurses, which is what lets a
picked bush schedule its own regrowth: "turns into" and "turns into, later" are
the same operation with a different delay.

They carry no collider. The active tile is the one under the player's feet
(lesson 4), so anything that pushed the player away would also be unreachable.
Walking through a tree is the price; `y_sort_enabled` at least makes it look
deliberate.

Placement reuses the flower trick from `_ground_texture` — one hash per cell,
different multipliers — so the field is the same every run. `SCATTER`'s
percentages come out of that single number and therefore *add up* rather than
being independent rolls, which is also why a cell can never hold two things.
They total ~13%, which on the 40x40 field is a bit over 200 things to clear and
still leaves room between them to farm.

## How energy and the day work

`Clock` **is** a `CanvasModulate` rather than owning one, because tinting is most
of what a clock does in a game with no sky. A `CanvasModulate` only stains the
canvas it belongs to, so sitting in the world layer it leaves the HUD and the
quit dialog alone - they stay readable at midnight for free. `PHASES` is a table
in the same spirit as `Harvestable.KINDS`: eight rows of data, not eight
behaviours. The colour lerps towards the next phase across the two minutes, or
dusk would arrive as a jump.

`announce()` exists because a child's `_ready` runs *before* its parent's, so a
clock that emitted its first phase from `_ready` would be shouting into an empty
room before `main.gd` had connected anything.

Energy is priced against `MAX_ENERGY = 100`: a tree costs 4 a hit, ore 5, and
anything off the ground 1. `main.gd` is the only place that deducts it, so no
action can forget to pay. Running out is silent unless something says so, which
is what `EnergyBar.deny()`'s red flash is for. **Restoring energy at dawn is
deliberately temporary** - eating and sleeping will replace that one line.

## How the tools work

`Toolkit.KINDS` is the third table in the same spirit as `Harvestable.KINDS` and
`Clock.PHASES`: the four tools are one behaviour with four sets of numbers, so
adding a fifth is a row rather than a branch. A tool's `helps` field names a
*harvestable*, not an action - the axe does not know how to chop, it knows it
halves the price of a `TREE` and that it is swung *like this* (`acts`) - which
keeps `main.gd` the only thing that swings.
The bonfire and the rod point at `Harvestable.GONE`, so their discount can never
match anything: cooking and fishing aren't in the game, and no special case was
needed to say so.

Halving the energy is the whole reason to carry one. Gating the job behind the
tool would mean you cannot start playing without crafting first; changing nothing
would mean crafting is pointless. And the tool wears **when the swing is paid
for, not when it lands** - beside the energy and before the `await` - so one
refusal from `Player.act()` covers both and there is no window to walk out of.

`_tools` holds only what you have actually made, and a tool that runs out is
*erased* rather than left at zero, the same decision `_props` makes: the
dictionary is the answer. `Toolkit.NONE` is `-1`, so `_tools.get(_held, 0)` needs
no "are your hands empty" test in front of it.

The four icons are **drawn, not imported**, for the reason the clock dial is: a
mango and a wedge is four `draw_line` calls, and a `_draw` that walks the table
cannot fall out of step with it the way four PNGs could. Every coordinate in
`Toolkit.draw_icon` is a fraction of its box, which is what lets the quick bar
and the workshop share one drawing at two sizes, and the `alpha` argument is what
draws the *ghost* of a tool you have not made - so the bar tells you what `3`
will hold before you can make a pick.

`ToolRow` is used twice with nothing changed: as the quick bar over the field and
as the tool half of the workshop's bag. Two placements of one widget rather than
two similar widgets, so what you reach for while working and what you read while
crafting cannot disagree. Building its slots by walking `Toolkit.KINDS` is also
what makes a slot's position *be* its key.

## How the shelter, sleeping and tiredness work

One number decides tiredness, and it is **the energy bar's own** — `main.gd` reads
`EnergyBar.WARN` rather than keeping a threshold of its own, so the red bar means
exactly "tired" instead of merely "low". A bar that warns at one point while your
legs give out at another is a bar that lies.

What tiredness *forbids* is expressed as one comparison: no action whose recipe
calls for `Player.SWING`. That covers trees and ore without naming either, because
they are precisely the two you work by swinging. Everything else still works,
deliberately — tiredness should narrow what you can do, not leave you with nothing
to do, and fishing is what you fall back on.

`House.STAGES` is the fourth table in the family, and its costs are the materials
the stage is made of: stones underfoot, logs upright, straw overhead. That is what
makes the table readable without a legend, and it also makes bushes — the only
renewable herb — the roof's bottleneck. `_built` counts stages *done* rather than
pending, so founding the house is laying its floor and the whole state of a
building is one integer. `footprint()` is static because "is there room here?" has
to be asked before there is a house to ask it of.

`_pay_for` checks materials *and* energy before spending either. Charging the
materials and then discovering you were short of energy would leave the stage
unbuilt and the wood gone — you would pay twice for the same roof.

Sleeping is allowed anywhere, and that is a decision rather than a concession: if
only a finished roof would do, running out of energy before owning one would be a
stuck game — no energy, no felling, no wood, no house. The open air gives 60%,
enough to carry on and not enough to settle for. In exchange, **dawn no longer
restores anything**: the line lesson 9 marked as temporary is gone, because hours
passing is not rest.

The floor is not drawn, it is a **tile swap**, the same way planting swaps in
tilled soil — and `tile_rock.png` had been imported and unused since the border
work, which is what having spare tiles is for. The house sits in `Entities`, so
`y_sort_enabled` puts the wall in front of you when you are behind it for free.

It carries no collider, like the props and for the same reason. That is the
weakest part of it, and what makes the house read as a place anyway is the roof
fading while you are under it — one tween on one float that `_draw` reads.

The hut is drawn **at an angle**, not from straight above, because everything else
is: the trees show their trunks, the caveman is seen from a high three quarters. A
roof seen from the zenith is a rectangle, and a rectangle with a seam down it reads
as a crate however good the straw on it is — which is what the first version was.

Standing it up is one rule: **each wall rises up the screen from the ground line it
stands on**. The back wall's line is the plot's far edge, so it climbs out of the
footprint; the front wall's is the near edge, so it climbs into it and hides the
strip of floor closest to you. That difference *is* the depth — no projection, no
camera maths, two ground lines. The same logs carry three tones (front lit, sides
turned away, back seen from inside), because three values on one texture is what
makes a box read as a box.

The logs and the straw are real textures (`import_art.py house`). The walls tile
them with `draw_texture_rect`, which needs `texture_repeat` enabled on the node or
it draws one stretched copy. The roof cannot: it is a trapezoid, so it goes through
`draw_colored_polygon`, whose **UVs are normalised** — dividing each point by the
texture's size is what stops one 32x32 tile being stretched over the whole roof,
and taking them from a shared origin is what makes the courses line up where the
two pitches meet.

Three things the roof needs beyond the texture, all learned by drawing it wrong
first. Straw runs ridge-to-eaves, so the strokes are *down the slope*; laid across
it reads as decking. The near pitch is drawn in four courses that darken towards
the eaves, because one flat tint over a hundred pixels is a painted ramp. And the
ridge carries a **pole**, lifted from the generated straw panel: it is the one line
that says two pitches meet there rather than the roof changing colour. A fourth
detail is about reading rather than drawing — the eaves stop above the front wall,
leaving it and its doorway in view, since a roof that covers everything hides the
one thing that identifies a house.

## How fishing works

You fish with your feet on the sand. `WALKABLE` is how many rings of border you can
stand on — one, the bank — and the four walls ring the walkable area rather than the
field, so the shore is inside them. `Grid.in_bounds` still ends at the field, so
nothing grows or gets built out there: walkable and *field* are two different
questions, and keeping them apart is what makes the bank a place you go to do one
thing.

Shoals are placed by the same per-cell hash as the flowers, over the two nearest
rings of river only: from the bank, `SHOAL_REACH` of 2 lands exactly on the far one,
so a shoal further out would be a promise the shore cannot keep. Fixed rather than
rolled, so a stretch you learn is good stays good. That hash is shifted onto
positive coordinates first, unlike the flowers', because unlike the flowers this
runs outside the field, and a negative coordinate xored and then made positive does
not spread the same way — the north bank was coming out with a quarter of the south
bank's fish.

Casting where nothing moves is refused before anything is spent, the same way a
stripped bush is free to poke at: the ripples already said where the fish are, so it
is a mistake the game can simply decline. There is no longer a worse place to fish,
only places you cannot. That is also why the rate dropped to `SHOAL_CHANCE` of 4 —
once the ripples are the whole permission they have to be somewhere rather than
everywhere, and about half the bank is now dead water.

`shoals.gd` draws spreading rings rather than fish, because this is the one thing
on screen that has to say "something is alive down there" without ever showing a
fish, and a still image cannot. The two `fmod` offsets are the whole trick: one per
ring so each shoal always has one on its way out, one per shoal so the river does
not pulse in unison. Without them, casting would be a key that works anywhere along
the shore — the ripples are what make fishing a *place*.

Casting has no key of its own; it is `E`, after the check for something underfoot
fails. Precedence removes the ambiguity: a log at your feet is a log, otherwise it
is a cast. It is also the only action in the game that can come back with nothing,
which is why the miss has to say something — an empty line and a broken rod look
identical otherwise.

Three overlays, one pattern: a self-contained `CanvasLayer` that knows how to
show and hide itself, so whoever opens it only says which. `quit_dialog.tscn` is
now instanced in both the menu and the field and differs by one exported
property - `leaves_to` empty closes the game, a scene path leaves for it - which
is `@export var kind` on the props again. Its `get_tree().paused = false` before
changing scene matters more than it looks: pausing belongs to the *tree*, so a
menu arrived at from a paused game would draw perfectly and respond to nothing.

Escape is handled by whichever overlay is open, and each consumes it, because
Godot delivers `_unhandled_input` bottom-up: the overlays are instanced *after*
the quit dialog so they see the key first. And opening the workshop lives in
`main.gd` while closing it lives in the workshop, which is not an oversight -
the open workshop pauses the tree, and a paused node hears no keyboard.

## How the animations work

There are six actions across two 4x3 sheets: `player_act.png` holds the three
bare-handed ones, `player_tool.png` the same three performed with a tool. Two
files rather than six rows of one, because the image generator's canvas is what
caps how tall the character can be drawn — twelve frames of him at 260 px fit on
one, twenty-four come back at half the detail.

That is also where `Player.ACTIONS` comes from. Everywhere else in this codebase a
kind's *number* doubles as its frame, but with two sheets a number can no longer
say both which action and which row, so the correspondence gets written down.

The player has three `Sprite2D` children rather than one. The walk cycle is
anchored on the head (the feet move) and the actions on the feet (he crouches, so
the head moves), which means the sheets come out of the importer with different
cell sizes and offsets — 24x36, 34x40, 40x42, and an offset each that puts the
feet on `y = 0`. A sprite each is cheaper than forcing them to share geometry, and
nothing jumps when the state changes.

`player_walk.png` is three rows: the same eight-frame stride seen from the side,
the front and the back. Only the side row is mirrored — the other two are not
symmetrical, and flipping them would move the hide to the other shoulder every
other step. Sideways wins a diagonal, and the *row* and the *flip* are kept as two
variables because they answer different questions: the row is where he is going,
the flip is the last sideways he faced, which is what the action sheets use since
they only exist turned.

The three directions came from three separate generations, and the model drew him
323, 339 and 373 pixels tall in them. So `cmd_character` measures its scale **per
source** while sharing one palette and one cell across the batch: preserving that
difference faithfully would have meant growing fifteen percent on every corner.

Which animation plays is decided by the *tool*, in `Toolkit.KINDS[…]["acts"]`,
next to the discount it gives — the same question answered once. `_helping_tool`
already returns `NONE` for empty hands, the wrong tool or a broken one, so all
three keep the bare-handed swing without a single extra branch: chopping with the
pick in your hands looks exactly like chopping with nothing, which is what it is.

Standing on what you are working means the two sprites share a `y`, and a Y sort
breaks ties by child order — so the whole swing used to happen behind the trunk.
`_stand_in_front()` keeps the player last among the entities. It only changes
ties: anything genuinely in front still has the greater `y`.

`act()` refuses while an action is playing, and that refusal is load-bearing:
every action that starts runs to the end and emits exactly one `action_hit`, so
`main.gd`'s `await` can never be left hanging, and the swing cannot be hurried.
After the await, `main.gd` looks the prop up again instead of trusting the
reference from before - a tree that ran out of hits freed itself while the arms
were in the air.

## How the border works

`RINGS` is the border as a cross-section, one entry per ring outwards from the
field: bank, three of river, then forest. A table rather than width arithmetic,
because the border is a shape and this way it reads off in one line.

Two of those rings are transitions, and their tiles are **computed rather than
drawn** (`import_art.py edges`, the one command with no source image). A
transition is directional - four sides and four corners per boundary - and more
importantly it has to line up pixel-exactly with tiles that already exist, which
is something a generator cannot do for art it has never seen. So the neighbour's
pixels are copied from the *same* coordinates, which is what makes the seam
invisible, with a boundary that wanders instead of running straight. Three
different wanderings per edge, picked per cell, because one tile repeated along a
border shows its period every 32 pixels and reads as a decorative frieze.

`_ring_sides` returns a bitmask of which sides of its own ring a cell is on - one
for a straight run, two at a corner - and that indexes the sheet with no
per-case branching.

The forest's front row is not a tile at all. It is real `prop.tscn` trees
scattered over the first two forest rings, so the trunks the field looks out at
are actual trunks. They never go into `_props`, so nothing can work them, which
takes no code: the dictionary is what makes a prop harvestable.

## Tweaking the art

Every asset is AI-generated. Drop the raw image in `art_src/` and run
`tools/import_art.py`, which handles what such images reliably get wrong:
the background is **painted into the pixels** rather than being real alpha
(asking for transparency returns a drawn checkerboard), and a requested palette
often comes back drawn as a caption strip along the bottom. The tool learns the
background tones from the image border and flood-fills inwards — which works
whatever colour the backdrop is, and unlike a threshold cannot eat the dark
outlines *inside* a sprite. Then it splits the frames apart and downscales with
alpha-weighted area averaging plus a hard alpha cut, so the result is crisp
pixel art again.

```
python3 tools/import_art.py inspect   art_src/foo.png   # what did it find?
python3 tools/import_art.py character art_src/foo.png
python3 tools/import_art.py crops     art_src/foo.png
python3 tools/import_art.py actions   art_src/foo.png   # swing, pick, plant
python3 tools/import_art.py props     art_src/foo.png   # tree, log, ore, ...
python3 tools/import_art.py tiles     art_src/foo.png   # drawn isometric
python3 tools/import_art.py ground    art_src/foo.png   # flat top-down
python3 tools/import_art.py house     art_src/foo.png   # hut floor, wall, thatch
python3 tools/import_art.py icons     art_src/foo.png   # HUD icons
python3 tools/import_art.py edges                       # no image; see below

Every default is the size this game uses, so a bare run reproduces the committed
asset; pass sizes only when changing the world scale.
```

`character`, `crops` and `props` share their extraction; the trailing numbers are
frame height, columns, and the first and last frame to keep. Every frame is scaled by
one common factor, so relative sizes survive — the character keeps a stable
build and a crop actually looks like it grew. They differ only in what they
align on, and the bounding box is wrong for both: a walk cycle is anchored on
the head-and-shoulders centroid so swinging arms don't slide the body sideways,
and a crop on the base of the stem so the plant doesn't drift as it gets
bushier. `props` anchors like a crop, and there the shared scale factor is the
whole point rather than a side effect: it is what keeps a tree towering over a
pebble instead of both being blown up to fill their cell. All three print the
sprite `offset` to set in the scene whenever the cell size changes.

`house` is the only mode that yields **more pieces than panels**: three panels
(flagstones, stacked logs, thatch-with-ridge) give a floor tile, a wall strip and a
thatch tile, and the thatch is cropped from *beside* the ridge pole rather than
through it. Three things it taught, none of which are visible in the code:

- **The backdrop was not grey.** `key_background` only accepts a neutral backdrop,
  and rightly so — that test is what stops the flood eating the warm browns inside
  the props and character sheets. This sheet came back on `(149, 137, 121)`, a
  spread of 28, so nothing was keyed and the whole image arrived as one panel. The
  fix is `key_backdrop` beside it, which **measures** the border's median colour
  instead of assuming grey. Measuring beats assuming; it just cannot become the
  default without re-importing every asset and checking each by eye.
- **The ridge pole did not survive.** Transposed to a 32-pixel strip, the straw
  lashings along it land every eight pixels and it reads as a ladder. So it is not
  taken: on screen the ridge is two pixels of dark line, and a drawn line beats a
  texture at that size. The drawn art still earns its place — it is what says the
  roof *has* a ridge, which is why the thatch is cropped to one side of it.
- **Specks tile.** The first thatch crop reached the panel's own dark outline, and
  the quantiser kept a few of those pixels, which then repeated across the entire
  roof. Invisible in a 32x32 file, obvious the moment you tile it 3x3 — which is
  now how the pieces get checked.

`icons` is the deliberate exception — it scales each shape on its own to fill its
cell, because relative size means nothing next to a number and a pebble drawn
true to scale would be invisible. It also drops the extra shape the generator
stamps into the corner, since it knows how many icons it is looking for.

`props` and `icons` find their frames with `find_shapes` rather than
`find_frames`. Splitting on empty rows and columns is right for a sheet laid out
on a grid and wrong for a row of loose objects: a tree's canopy overhangs the log
pile beside it, so no empty column separates them and the two arrive fused. So
`find_shapes` buckets opaque pixels into a coarse grid and joins touching
buckets, which groups by how close the *pixels* are — three scattered pebbles
stay one object, the tree and the logs do not.

`tiles` does the most work. Generators will not draw a flat square ground tile
— asked repeatedly, they return 3D isometric slabs with a side wall, at
inconsistent sizes. That turns out not to matter, because the top face of an
isometric tile *is* a square in world space, merely drawn rotated. So the tool
reconstructs the geometry and unrotates it:

- **Find the diamond.** Its left and right vertices are the highest rows
  reaching the extreme columns. The wall hangs straight down from those, so the
  silhouette stays full width below the diagonal and "widest scanline" is
  ambiguous — the vertices are not. The top vertex is the highest opaque pixel,
  and everything below the diagonal is wall.
- **Unrotate.** Walking the destination square along the diamond's two edge
  vectors samples the source in its own coordinate space. Detail drawn along an
  isometric axis, like the furrows on the tilled tile, lands parallel to a
  square edge.
- **Make it tile.** The dark rim every generated tile is drawn with is eroded,
  or adjacent rims read as a grid. Ground tiles additionally get their
  large-scale shading removed by a *wrap-around* blur (the wrap is what makes
  it seamless rather than merely flat), get pulled towards their median so the
  repeated texture stops reading as a grid, and `grass_flowers` is shifted to
  share `grass`'s base tone so the field doesn't look patchy.

`ground` is the one to use for new ground textures now that the game is
top-down: it takes flat overhead art, crops the largest centred square from
each panel rather than squashing it (which would stretch ripples and treetops
out of shape), and **forces it to tile**. Generated textures are never actually
seamless however firmly the prompt asks, so their pattern breaks at the seam.
Shifting a copy by half the tile puts its middle where the seam is; fading to
it across a margin leaves opposite edges as adjacent columns of the original,
which join cleanly. Only the margin is touched, so the middle stays sharp.

Transition sheets are 24 frames each (8 orientations x 3 wanderings).

Current sizes: tiles 32x32, player 24x36 (8 walk frames, `hframes = 8`) plus a
34x40 action sheet (`hframes = 4`, `vframes = 3`),
crop sheet 102x34 (3 growth stages, `hframes = 3`), prop sheet 336x84 (tree, log,
ore, stone, bush, picked bush, `hframes = 6`), HUD icons 24x24. The field is
40x40 tiles, so the 960x540 viewport shows 30x17 of them at once.

Those last two numbers are one decision, not two. Detail is viewport pixels per
tile, and framing is viewport size divided by tile size, so raising both together
adds definition without changing what fits on screen. The window override is
1920x1080 because `scale_mode = integer` rounds the factor down: 960 goes into
1920 exactly twice, where a 1440-wide window would fall back to 1x and spend half
the screen on black bars.

Imported tiles: `grass`, `grass_flowers`, `tilled`, `water`, `forest` are in
use. `soil_wet`, `dirt_cracked`, `pond`, `rock` and `sand` are imported and
spare. `main.gd` scatters `grass_flowers` across the field with a hash, swaps
in `tilled` on planting, and rings the field with `water` then `forest`.

`forest` and `water` are damped like `grass` is, or an undamped tile repeated
across the border reads as a hard checkerboard rather than as woodland.

**Everything is quantised, and the sprites are outlined.** This is the step that
decides whether the result looks drawn or merely shrunk, and it is easy to miss
because the fix looks like a loss of information. Area-averaging a 1400-pixel
source down to 30 leaves almost every pixel a slightly different colour: measured
on the prop sheet, 2250 opaque pixels came back as **1818 distinct colours**. Not
one flat surface anywhere, so the sprite reads as soft no matter how many pixels
it is given. A median-cut palette collapses that to 24 tones and the shapes
snap into focus. One palette per sheet, not per frame, so a walk cycle cannot
shimmer and the six props stay in the same world.

The source art is drawn with outlines too, but they average away at these
reductions, so `outline()` redraws a one-pixel border in a darkened tone from the
sprite's own palette. Tiles are quantised but never outlined - a border around
every tile is exactly the dark grid `strip_border` exists to remove.
