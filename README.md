# Caveman Farmer

A small top-down pixel-art farming game in Godot 4: a 280x280 world of thirteen
zones — plain, river, sea, forest, quarry, snowline, badland, marsh, bog — with one
character who works whatever is on the tile he stands on, and who teaches you the
game by thinking out loud as he meets it.

## Run it

1. Install Godot 4 (`brew install --cask godot`, or from https://godotengine.org).
2. Install `ysc`, which compiles the Yarn dialogue on import:
   `brew install --cask dotnet-sdk && dotnet tool install -g YarnSpinner.Console`.
3. Open the Godot project manager → **Import** → pick this folder's `project.godot`.
4. Press **F5** (or the play button).

## Controls

| Key | Action |
| --- | --- |
| `WASD` / arrows | Walk |
| `E` / `F` | Chop, break, pick up or harvest whatever is on it |
| `0` | Empty hands: work bare-handed ("Golpear") |
| `1` - `6` | Take a tool from the quick bar |
| `7` | Take seed, of the grain chosen in the inventory |
| `E` / `F` | With the hoe, break the ground into a furrow |
| `E` / `F` | With seed in hand, drop one into the furrow |
| `E` / `F` | With the rod, cast from the bank where the water ripples |
| `E` / `F` | With the bonfire, set it down and light it |
| `B` | Build the shelter one stage, or bridge the water in front of you |
| `R` | Sleep until dawn, beside a lit fire |
| `M` | Look at the map of the world and where you are |
| `I` / `C` | Open the workshop: character, bag and crafting |
| `Esc` | Back to the menu, or close whatever is open |

Both actions play an animation, and the effect lands on the frame the hands do -
so the axe causes the tree to fall rather than accompanying it, and chopping
cannot be sped up by mashing the key. Working costs energy, shown as a bar under
the counters; the day is eight two-minute moments, shown as a ring of stones with
the sun or moon in it, and it tints the whole world as it turns.

Farming is **two** actions, because it is two jobs. `E` with the hoe in your hands
breaks the ground open into a furrow; `Space` drops a seed into an open furrow, and
it grows through three stages. Nearly all of the cost is in the first: the work in a
field is the digging, and the seed is a flick of the wrist. And the furrow **outlasts
the harvest**, so you break a field once and sow it every season — which is what a
field is, as opposed to something you dig again every morning.

They were one action once, which charged you for the digging every time you put a
seed into ground you had already dug.

Seeds come from two places. Stripping a bush turns one up half the time — which is
where the first one always comes from, since before you have a field you have
bushes — and pulling up a ripe plant hands back three to five grains for the one
that went in. That multiplication is the whole reason to clear ground.

There are four crops, and the grain *is* the seed: wheat, barley, lentils and peas,
the four founder crops of the actual Neolithic, which between them offer the one
decision a seed has to offer. Barley is ready in half the time lentils take and
pays 40% less. Which one the next seed comes from is a setting, chosen in the
inventory by clicking its box on a shelf of the same slots (no button: picking
the grain is choosing it, and it goes into your hand); taking seed up to sow is the choice you make while working, so it is
one slot at the end of the quick bar, `7`, beside the six tools and after the
empty hands on `0` — the same widget reading another table. It used to be four
slots, one per crop: four keys for one job.

The world is covered in things to work: trees (3 hits), ore (4 hits), berry
bushes, and loose logs and stones. Trees and ore don't hand you anything
directly — they leave a log or a stone on their tile, which you then pick up, so
clearing a tree is two actions rather than one. A picked bush regrows after 25
seconds, which makes it the only renewable source of herbs. Counters for wood,
stone and herbs sit in the top-left. A tile with something on it can't be
planted until you clear it.

Which of them you find where is a **zone**. The plain you wake in has a bit of
everything and is one of only two places seed takes; the forest across the river
is a third trees; the quarry is a third stone; the marsh is bushes and ponds. So
the map is not scenery, it is a reason to walk somewhere. The river is the one real
wall, crossed at two stony **fords** or on a **bridge** you lay yourself with `B`
from the bank, priced by the cell.

What you gather goes into five tools: a bonfire, an axe, a pick, a fishing rod and
a hoe. They live in a quick bar along the bottom, one key each, and the right tool
halves what its job takes out of you — an axe on a tree, a pick on ore. Each has
a durability bar and breaks when it runs out. The workshop (`I`) is where you
make them, and doubles as the expanded inventory and the character sheet.

It also goes into a **bonfire** and a **shelter**. The fire is the one thing you
cannot sleep without: carry it out of the quick bar, press `E`, and it burns where
you put it for three nights. Sleep beside one (`R`) and you wake at 60%; sleep
beside one under a finished roof and you wake restored. The shelter goes up in
three presses of `B` — a stone floor, log walls, a thatch roof — each stage priced
in the material it is made of, and each one built by walking round the plot and
working at every side of it. Dawn on its own gives nothing back, so the day has
to be ended rather than merely survived.

Run low enough that the energy bar turns red and you are **tired**: you walk at
60% and you cannot swing at anything. Picking things up, planting and fishing
still work — being tired narrows what you can do rather than stopping you. The
river, the sea and the marsh's ponds hold **fish**, marked by spreading ripples,
and the rod casts into them from whatever dry land is within two cells.

Nobody tells you any of this on a menu. The caveman **thinks**, in a bubble over
the screen and once each: the first time he stands under a tree, the first time he
has felled one with his bare hands, the first time he has an axe in them, the
first time he cannot keep his eyes open, the first time he sees each zone.

## Layout

```
art_src/           raw AI-generated art (not imported by Godot)
assets/            game-ready pixel art (PNG)
assets/audio/      the five music beds (MP3, imported as they are)
scenes/
  main.tscn        the stage: ground, walls, entities
  player.tscn      CharacterBody2D + sprite + camera
  crop.tscn        a single planted crop
  prop.tscn        one harvestable: tree, log, ore, stone or bush
  hud.tscn         counters, energy bar, the day's clock and the quick bar
  menu.tscn        title screen: play, instructions, quit
  craft_menu.tscn  the workshop: character, bag and crafting bench
  instructions.tscn  the key table, over the menu
  thought.tscn     the thought bubble, over the world
  map_screen.tscn  the world, small, with you on it
  quit_dialog.tscn confirmation; quits or goes back to the menu
scripts/
  grid.gd          grid cell <-> world position maths
  world.gd         the thirteen zones, and the geography as a function
  ground.gd        draws the screenful of ground the camera can see
  main.gd          owns the state, streams the world, pays in energy
  player.gd        movement, walk cycle and the eight action animations
  crop.gd          the four crops: how fast they grow and what they give back
  harvestable.gd   the five props: hits, cost, yields, what they turn into
  toolkit.gd       the four tools: cost, durability, job helped, gesture, icons
  tool_slot.gd     one quick-bar slot: key, picture, how much is left
  tool_row.gd      a row of them; the five tools, the four seeds, the workshop
  house.gd         the shelter: three stages, and how a hut is drawn standing up
  campfire.gd      the fire you sleep beside, drawn as three tongues out of step
  bridge.gd        planks over the water, priced by the cell
  shoals.gd        the ripples that say where the fish are
  thought.gd       the tutorial, as a table of things he works out once each
  bubble.gd        draws the thought bubble around whatever it has to say
  lesson.gd        draws the card that stops the game until you press its key
  notice.gd        draws the banner that says where you have just arrived
  map_screen.gd    the map overlay: opens, pauses, closes itself
  chart.gd         draws the painted map, and puts your things on it
  jukebox.gd       five music beds for thirteen zones, and the crossfade
  key_pad.gd       the on-screen buttons, which press keys rather than call code
  craft_menu.gd    the workshop screen
  instructions.gd  the key table
  clock.gd         eight moments a day; a CanvasModulate that tints the world
  clock_dial.gd    draws the ring of eight stones with the sun or moon
  energy_bar.gd    draws the energy bar
  hud.gd           updates all of the above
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

There is no backdrop image - the world is tiles all the way out, ringed by eight
tiles of deep forest and open sea and backed by camera limits, so the view stops
before the void and the ring can stay that narrow.

None of those tiles is a node, and neither is most of the world, which is the
next section.

The project started isometric and was converted; the art was generated as
isometric diamonds and gets unrotated at import (see below) rather than
redrawn.

## How the world works

The field was 40x40 and was built cell by cell in `_ready()`: a `Sprite2D` per
tile, a node per prop. Fifty times the area is 87,616 tiles and some eleven
thousand props, and that is not a bigger loop, it is a different design — 99% of
those nodes would never do anything.

So the world stopped being *built* and became something you can **ask**. It has
two halves and they are both in `world.gd`.

`ZONES` is the table, the fifth in the family: name, ground tile, whether you can
stand on it, whether seed takes, what fraction of it holds fish, what is scattered
over it, and what he thinks the first time he stands in it. Two of those columns
do more than they look. `walk` is what makes something *scenery* rather than a
resource — the active tile is the one under your feet, so a tree you cannot stand
in is a tree you cannot fell, and that one column deleted the old `_build_treeline`
outright: the forest edge is ordinary trees on unwalkable ground. And `finds` has
exactly the shape the old field's `SCATTER` had, because a zone *is* a scatter.
"The forest is where the trees are" needed no new machinery, only a row with 24 in
it where the plain has 4.

The geography is a **function**. `zone_at` works out which zone a cell belongs to
from about fifteen numbers — where the coast runs, where the river wanders, how far
it widens at the mouth, where the snowline caps the north — so nothing is generated
up front, nothing is stored, and nothing has to be saved. It reads top to bottom
like a description of the place: the sea first, because it is the one thing that
carries on past the edge of the world; then everything outside; then the river,
which cuts the land in two before the land is asked what it is.

A river needs to wander without being remembered, which is `_wave`: a hashed value
every *n* cells, eased between them with the usual `t*t*(3-2t)`. Two hash
operations per call, no data, and the river at cell 4,000 is the same river every
time it is asked. The coast, the snowline and the depth of the beach all use it,
because a beach exactly four cells deep reads as a ruled line.

Everything else follows. `ground.gd` walks the ~600 cells the camera can see and
draws them, redrawing only when that rectangle changes — so standing still costs
nothing and walking costs one redraw every 32 pixels. `main.gd` keeps prop nodes
and colliders for a 50x50 square around you, keyed on the **chunk** rather than
the cell, because you cross a cell four times a second and there is almost never
anything to do. Both are free to forget, because asking again gives the same
answer for ever.

The one thing that has to be remembered is what *you* changed, and that is one
dictionary: cell -> what is there now, or `GONE`. It needed a `became` signal on
`Harvestable`, because until then a tree turned into a log without telling anybody
and walking away and back found it standing again. The clearing you wake up in
used to come out of the same mechanism — a few cells written as `GONE` before the
world was first asked. It is the village's ground now, fourteen cells across with a
ragged edge, and so it moved into `World`: `prop_at` puts nothing inside
`World.in_clearing`, which is the same answer in a new game and a loaded one
without anything being written down. In the middle of it is `World.HEARTH`, a
fire that was burning before you woke (`Campfire.everlasting`: it never burns a
night), placed before a save is loaded because it is part of the place rather
than something you made. You wake beside it, and waking is `Player.WAKE` — the
nine frames of lying down to sleep, played backwards after a moment asleep
(`plays`, `backwards`, `lead`), so it cost no art.

### The banks and the boundaries

With a border in rings, knowing which transition tile to use was arithmetic. With
a river that wanders there are no rings, so the four neighbours are asked whether
they are water and the answer is a four-bit mask. A mask has sixteen values and the
strip draws eight (four edges, four corners), so `EDGE_FRAME` lists all sixteen: a
spit of land with water on three sides borrows the corner that turns its back on
the open side. Not perfect, and one line of table rather than a pile of cases.

Only the river and the sea get a bank. The marsh's ponds are water you can fish
too, but the strips are pebbled sand with grass reaching in from the landward
side — laid round a one-cell pond in a marsh, that draws a little beach with a lawn
on it. A bank belongs to something with two sides.

The strips themselves are **computed rather than drawn** (`import_art.py edges`,
the one command with no source image). A transition is directional and, more
importantly, has to line up pixel-exactly with tiles that already exist, which is
something a generator cannot do for art it has never seen. So the neighbour's
pixels are copied from the *same* coordinates, which is what makes the seam
invisible, with a boundary that wanders instead of running straight — three
wanderings per edge, picked per cell, because one tile repeated along a border
shows its period every 32 pixels and reads as a decorative frieze. There are now
two of these strips rather than one, because the river's water and the sea's are
two different tiles and the sand has to reach into whichever is actually next to
it.

Land meeting land gets no strip at all. There are 150 cells of boundary between
the forest and the quarry, and a strip per pair of zones would be forty sheets
nobody looks at for long enough. It was a scatter for a while — cells near the
edge borrowing their neighbour's whole tile — and a scatter of 32-pixel squares is
a frontier drawn in squares. So now the line is drawn instead, in code, by the same
trick the strips used: the neighbour's own pixels, from its own tile, mirrored
across the shared edge so the seam cannot show, reaching a wandering 3 to 13 pixels
into the cell (`ground.gd`, `_frontier`). The depth is a function of where on the
map the point is, so the line runs on unbroken from one cell into the next, and it
comes to a point where the frontier turns a corner. Land reaches into water too,
which is what finally rounds the marsh's square ponds, and half as far into the
sand of a bank, which roughens the line where the grass meets the beach.

### The walls, and the way through them

There used to be four walls around a square field. Water is not a ring any more, so
the walls are worked out *from* the ground instead of drawn around it — but not one
body per cell: each row of the live square is swept into **runs** of unwalkable
cells, and each run is one rectangle. The river comes out as a handful of long
boxes rather than a thousand little ones.

That makes the river the map's one real wall, which needs two answers or half the
game is closed. `FORDS` is two stretches of `x` where it runs shallow, one within
sight of where you wake and one far east for coming back from the quarry — a river
is a wall with two doors. And `bridge.gd` is a door of your own: priced per cell,
so the narrows upstream are cheap and the mouth is not, and *where to cross*
becomes a decision. It is capped at 14 cells of water, which is what keeps the
fords worth knowing.

`B` already built the house and now does two things, and that is not ambiguous: a
house was never going to go on the water's edge, and a bridge cannot be laid from
anywhere else. The bank goes first.

## How the props work

The five harvestables are one scene and one script, because they differ only in
four numbers: how many hits they take, what the last hit yields, what they leave
behind, and how long that takes. `Harvestable.KINDS` is that table, and a kind's
number is also its frame in `props.png`, so switching kind is `_sprite.frame =
kind` with nothing to keep in sync. `_become()` recurses, which is what lets a
picked bush schedule its own regrowth: "turns into" and "turns into, later" are
the same operation with a different delay.

They carry no collider. The active tile is the one under the player's feet
(lesson 3), so anything that pushed the player away would also be unreachable.
Walking through a tree is the price; `y_sort_enabled` at least makes it look
deliberate.

Placement reuses the flower trick — one hash per cell, different multipliers — so
the world is the same every run. A zone's `finds` percentages come out of that
single number and therefore *add up* rather than being independent rolls, which is
also why a cell can never hold two things. The plain totals ~15%, enough to clear
and still leave room to farm; the forest totals ~36%, which is what a forest is.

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
pending, so the whole state of a building is one integer; a house starts at zero,
a plot with nothing on it, and the floor is built the way the other two are.

Building is a walk. `B` charges the stage in full, then `main.gd`'s `_raise` sends
him round the plot along `House.ROUND` — one step outside it, clockwise from the
front, through the corners so he goes round rather than through. At the middle of
each side he faces in and works with the stage's own gesture (`STAGES[…]["acts"]`:
a crouch to set stones, both fists for logs, a stoop for thatch) and its chips fly
(`chips`), and the stage rises a quarter: `_draw` cuts the next stage's picture at
that height from the bottom, so the walls climb out of the floor and the thatch
goes on from the eaves up. `Player.walk_to` is the one new thing he can do, a walk
in a straight line that ignores collisions — a walk the game takes for you must not
be able to stick on a tree — at `BUILD_HURRY` times his pace, with the cycle sped up
to match so his feet still land. Nothing else is listened to while `_building`, and
a save in the middle counts the stage as built, because it is already paid for. `footprint()` is static because "is there room here?" has
to be asked before there is a house to ask it of.

`_pay_for` checks materials *and* energy before spending either. Charging the
materials and then discovering you were short of energy would leave the stage
unbuilt and the wood gone — you would pay twice for the same roof.

Sleeping needs a **fire**, and the fire is what made the big world walkable. The
shelter used to be both a roof and the only way to sleep well, which stops working
when the quarry is four minutes' walk from the house: half a morning would go on
the journey back. So the two were split. Sleeping needs fire, which is cheap and
travels in your hand, so you can camp in the bog. Sleeping *well* needs a roof over
the fire, which is still in one place. The house went from a requirement to an
improvement, and the map became somewhere you can go.

A fire is one row of `Toolkit.KINDS` doing three things with its existing columns.
`uses` is 1, because its only "job" is being put down; `acts` is `Player.PLANT`, the
same crouch that pushes in a seed, because it is the same gesture. And it needs no
key: with the fire in your hands, `E` plants it — the same trick the rod already
pulled, where what you are carrying decides what that key means. It burns for three
nights, which makes it a camp rather than an address.

Sleeping beside one gives 60% and under a roof gives everything, so "wake up whole"
means the fire lit *inside* the hut, which is the picture that was wanted. Refusing
does two things, because a dead key and a refusal look identical: the bar flashes
and he says what is missing. In exchange, **dawn no longer restores anything**: the
line lesson 8 marked as temporary is gone, because hours passing is not rest.

The floor is not drawn, it is a **tile swap**, the same way planting swaps in
tilled soil — and `tile_rock.png` had been imported and unused since the border
work, which is what having spare tiles is for. The house sits in `Entities`, so
`y_sort_enabled` puts the wall in front of you when you are behind it for free.

It carries no collider, like the props and for the same reason. That is the
weakest part of it, and what makes the house read as a place anyway is the roof
fading while you are under it — one tween on one float that `_draw` reads.

The house is five cells, PixelLab's second drawing of it: the small hut was handed
in as the style reference for a 224-pixel one, and its floor and its roofless
walls are states of that object, so the three line up. Its smoke is drawn
(`House._smoke`), a few staggered puffs, because PixelLab's came out as sticks.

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

You fish with your feet on dry land and the water within two cells. `Grid.in_bounds`
used to answer three questions at once — where you sow, where you build, where you
can walk — and they are now three: `World.sowable`, `World.walkable` and
`_water_near`, each reading its own column. Only the plain and the marsh have `sow`
set. The world is fifty times bigger and the farm is still the farm, which is the
plain's one privilege and the reason it stays worth coming back to.

Shoals are placed by the same per-cell hash as the flowers, at a percentage the
zone's own row decides: 6% of the river, 5% of the sea, 9% of a marsh pond. Fixed
rather than rolled, so a stretch you learn is good stays good — and worked out on
the spot rather than listed, which is what lets the sea be the size it is:
`_shoal_near` asks the twenty-five cells around you instead of walking a dictionary
of every fish in the world. Every hash in the game is shifted onto positive
coordinates before multiplying, because a negative coordinate xored and then made
positive does not spread the same way; the old north bank came out with a quarter of
the south bank's fish for exactly that reason, and the world now has genuinely
negative cells.

Casting where nothing moves is refused before anything is spent, the same way a
stripped bush is free to poke at: the ripples already said where the fish are, so it
is a mistake the game can simply decline. There is no longer a worse place to fish,
only places you cannot — which is why the rates are low enough that walking the bank
to find a patch is part of fishing.

The answer arrives late on purpose. A cast now runs into a **wait** (see the
animations below), so the fish or the empty line lands when the rod twitches, three
seconds after the line goes out, instead of the instant it hits the water.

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

The rod, the line and the float are drawn in code (`rod.gd`), not in the sheet.
PixelLab was asked three times for a caveman holding one rod and drew two, or one
with loose threads, or none from behind; a long thin stick is the thing it draws
worst. And no picture could have aimed the line at the water you actually cast at.
So the sheet's two fishing rows are him gripping nothing, and `rod.gd` puts the
stick in his fists from a table of where the fists are per heading, swings it over
during the cast, flies the float in an arc to the shoal and bobs it while you wait.

## Walks redrawn

The walk came from PixelLab's `walking-8-frames` template, and it had two faults
you could not see on the sheet and could not miss in the game: walking sideways
the far leg was drawn into the near one, so he hopped along on one; and carrying
a tool, the template kept whatever was on the near side and lost the rest - the
axe was there walking south and gone walking east or north, although every one of
the character's turnarounds holds it. The six walks are now PixelLab's `v3`
animations, which animate from the character's own turnaround and a sentence:
legs apart so both show, the tool kept in the hand as the arm swings. They hand
back the pose they started from as their first frame, so the sheet is nine
columns - standing, then a stride of eight that loops without passing through it.
A few frames came back with a stray dash of outline beside him; `pixellab.py`
now clears any patch of under a dozen pixels that touches nothing, on character
sheets only, because an object's sparks are exactly such patches.

## The house first

The game used to open on a field and a workshop full of recipes: an axe, a pick,
a rod, a hoe, a fire, any of them yours for the materials. Now he wakes knowing
how to make nothing and wanting one thing, a roof, and the first thing he
thinks - in pictures, because he has no words - is wood, stone and grass making
a house. The house is no longer founded wherever you press `B`: its plot is
there from the start, staked out a few steps north of where you wake
(`World.PLOT`), so the game has somewhere to point. When the bag holds a floor's
worth the plot pulses and he thinks where it goes.

Tools are learnt by building, and the knowledge is not stored: `Toolkit.KINDS`
says which stage of the house teaches each one (`learnt`), so what he knows is
read off how far the house has got, exactly as the costs are read off the table.
Walls gave him the fire he can carry and the rod; a roof over his head, the
hoe; the floor, the axe and the pick. That had him wanting tools the moment the
first stones were down, in pictograms after every stage, so all five are
`Toolkit.UNTAUGHT` now - taught by no stage - until it is decided how he comes by
them. The machinery stays: one column per tool, and nothing he knows is saved. Each arrives as a thought
in pictures - stone and stick make an axe - and the workshop shows only what he
knows. Every hint about making a tool now waits until he could make it.

**Thinking in pictures.** A row of `Thought.HINTS` with `draws` is shown as
PixelLab pictograms on a slab of rock (`Bubble.show_signs`, `assets/ui/glyphs.png`)
instead of words. They were asked for as one batch of 32-pixel "cave painting
pictogram" objects, one item each, which is what keeps them one hand.

**The house was redrawn to fit its square.** The five-cell house was a diagonal
drawing in a game seen from the front: it filled the bottom of its square and
left the back two rows empty, so it looked smaller than the ground it took. It
is drawn square on now, as wide as five cells and as tall. Seen from above at
an angle, a house stands on the front of its square and its roof covers the
back, so the square stays what it covers and `House.PLAN` - the floor, three
rows deep - is what it stands on: the walk round it to build it goes round the
plan, half a step out, rather than a step outside the whole square, which had
him laying the back of the floor from two cells away; and once the walls are up
the bottoms of the walls are a body, with a gap at the door. And it goes up a
picture per blow instead of the finished drawing cut off at a height: thirteen
pictures, the plot and four per stage, each a PixelLab *state* of the finished
house asked for backwards - the thatch two thirds laid, a third, bare rafters,
no roof, and so on down - so they are all one house on one canvas. The floor was
the exception: asked for as states, PixelLab kept drawing it deeper than the
finished floor, so the footing is the finished floor with its inside inpainted
to earth, the stakes are that again, and the third and two thirds of a floor are
composited from the two along a ragged line.

**And then it stopped being a terrace.** That roof was a long ridge between two
tall plank gables, which from above is what a house looks like with its
neighbours taken away. The walls and roof - pictures 5 to 12 - were asked for
again as states of a hipped version: thatch down all four sides, four walls of
one low height. The floor stages kept their pictures, because states share the
canvas and the base. The first "walls two thirds up" came back taller than the
finished walls; asking for "take off the top log" instead of a fraction is what
worked.

**A door he fits through, and a room behind it.** The door was a hatch half his
height. The finished house was asked for again with a doorway as tall as he is
and the thatch lifted in an arch over it; the other stages, asked the same,
each drew a door of their own width, so that door is copied into them instead,
straw filtered out where there is no roof yet and the dark of the opening
replaced by the stone floor where there is nothing over it to cast it.

Through it, once the house is finished, is a room of its own (`Interior`): one
PixelLab `create_room`, seven cells by six, about three times the floor the
house really stands on - every game's lie about houses, and the one that makes
going in worth it. It is not on the map. It stands at `Interior.AT`, far outside
the world, and stepping into `House.DOOR` moves him there behind a blink; the
ground is hidden and stops drawing, the camera is held still on the room
(`_frame_camera`), and `_process` stops asking the world where he is. The
furniture is painted into the picture, so its feet are in `Interior.BLOCKS`
beside the walls. Inside, `R` sleeps the whole night with no fire; the keys that
act on the world do nothing; and a game saved there is saved at the door,
because indoors is not a place in the world.

**Paths of their own, and a quicker walk.** A path was drawn with the plain's
bare face, so a path across the plain was a patch of the plain with the grass
worn off. It has a tileset of its own now (`tileset_road.png`, a standard
PixelLab set of trodden pale earth against the plain's own grass), of which only
the bare face is used: the ragged edge is `ground.gd`'s, as before. And he walks
a quarter faster, `speed` and `walk_fps` together so his feet still land.

## Tools in hand, meadows and paths

The axe, pick and hoe blows were animated from the bare-handed character, and
each drew a tool of its own - a different axe from the one he walked with. They
are animated now from the same tool-holding states as the walks, and where a
direction came back wrong (a halberd going north) it was asked again in plainer
words.

A meadow is now one flower. Species used to come from a field of its own, whose
frontiers ran wherever its noise crossed a third, through the middle of meadows;
now each meadow takes the species of the peak of the density field that makes
it. And nothing flowers on bare earth.

**Paths** run from the village to both fords, the wood, the quarry, the marsh and
the beach. They are not a zone - walking along one must not change the music or
announce itself - but a property of the cell, `World.on_road`, that draws the
plain's bare earth, reaches ragged into whatever it crosses through the same
frontier code as everything else, and lets nothing grow on it. A path is a
polyline of cells measured from a point nudged by value noise, which is what
makes it bend.

## Stumps and worn rock

A felled tree left a stump that belonged to no tree - one small picture for all
three, a different brown, on a 32 canvas - so a broad oak went down and a
sapling's stump came up out of its roots. The stump is now its own kind,
`STUMP`, with one look per tree in the trees' order, so the `look` that chose the
tree chooses its stump. And the stumps are not drawn apart from the trees: each is
the tree's first frame with everything above the trunk cleared, and only the
sawn top was asked of PixelLab (`inpaint_image`, a band across the cut), so every
root is the tree's own pixel for pixel. Loose logs stay `WOOD`.

A boulder took four blows that all looked alike and then was stones. It now
wears down a picture per blow - cracked, crumbling, a low heap - before the last
leaves the stones. They are PixelLab object *states*, each made from the one
before, so they stay the same rock; `Harvestable.LOOKS` has a `worn` column for
how many there are, and they are spread over the kind's `hits`. A state is drawn
on its source's canvas, and `pixellab.py objects` joins it with `&` to keep that
registration rather than lining it up on its own lowest pixel - the chips a
cracked rock drops lie lower than the whole rock stood, and lined up on those it
would have jumped.

The axe walk had two axes in three directions. The fault was not the animation
but the character's own turnarounds south-east, south-west and west, which held
an axe and had a second one drawn hanging beside it; the walk copied them. Those
three views were fixed (PixelLab's `edit_image`, and three columns of pixels
erased by hand where it left one), saved back into the character, and only those
three walks animated again.

## Bodies, flowers and footprints

Three things that used to be painted on the world are now in it. **Villagers have
bodies**: a disc at the feet like his, carried on a `StaticBody2D`, so you walk
round people. They still walk cell by cell without physics, and what keeps one
from shoving you is that the cell you are in is not a cell they may step into;
one blocked on a path waits a moment and looks for another way. **Flowers stand
up**: they were drawn in the ground's own pass, which made them a print on the
grass he walked over the head of; each is now a sprite sorted by its base among
the trees and people, so a dandelion in front of him hides his feet. Only the ones
in view exist - the ground makes and frees them for the cells it draws - so a
meadow costs a few hundred sprites. **Everyone leaves tracks**: on the frames a
foot comes down, a heel-sole-toe dab of pixels to one side of the way they were
going, alternating feet, fading out over half a minute.

## Fields take days

A crop used to grow by the second: wheat was ripe twelve seconds after sowing,
which made a field a vending machine. Now `Crop.KINDS` says how many days of the
game's clock a crop takes - two for barley, four for lentils - and a crop's stage
is worked out from the clock's time since it was sown rather than counted up
frame by frame, so the night you sleep through is a night it grew, and nothing
can drift.

## The opening shot

A new game opens on a painting, not on the world: a night sky, "Hace 12.000 años,
en unas tierras muy lejanas...", and the camera coming down past snowy mountains
to a moor with a fire smoking in the middle of it, then in on the fire. The world
cannot do that shot itself, because it is seen from above and the shot is seen
from the side; what the two share is the fire, so the cut is made on it - the
painting closes on its fire, and the game opens with its own fire the same width
on the screen and in the same spot (a computed zoom and a camera offset), holds
still through the dissolve, then pulls back to him while he wakes. Two views of
one place rather than two places.

It is drawn at the game's own pixel (320x180, scaled by three) so it reads as the
same art. The mountains and the moor are two PixelLab images made with a crop of
a screenshot as their style reference, which is what gives them the game's palette
and outline; everything that is a gradient or moves - the dithered sky, stars,
clouds, smoke - is drawn in code. Depth is nothing but each layer travelling a
different distance in the same seconds. The game is paused underneath and starts
again the moment the painting begins to fade, so what shows through is already
alive. Any key skips it.

## How villagers' routines work

Every table in this game is a `const` in a script, because whoever changes it is
whoever writes the code. Routines break that rule on purpose: they are a village's
life, written and rewritten as people arrive, by someone thinking about Ameka going
down to the hearth in the afternoon rather than about GDScript. So they are text:
`data/lugares.txt` names cells, and `data/rutinas/ameka.txt` says, a line per moment
of the day that changes anything, where she goes and what she does there. A moment
with no line keeps the one before it, round the clock, so a routine is short.

`Routine` only answers "where should this person be now". Two places ask. The
stream creates a villager **where their routine has them at this moment**, not at
home — arriving mid-afternoon you find her already at the hearth, because nothing
remembers where anyone was and nothing has to: the clock says. And on every phase
change the ones in sight are sent on with `Villager.go`, a breadth-first search in
one-cell steps inside a box round both ends (`DETOUR`), so the cost is bounded; with
no way through the box — the river and no ford near — they stay put. The verbs are
a table, `Routine.DOES`, with the two that need no new art: wander, stand still.

A bad line is a warning with the file and line number, then skipped, because a
typo in a villager's afternoon should not stop the game.

## How the on-screen buttons work

Six buttons: the two things you do all day and the four that open something. A
button does not call `main.gd` and does not emit a signal anybody wires up. **It
presses the key**, by pushing a synthesised `InputEventAction` through
`Input.parse_input_event`, which is the same pipeline the keyboard arrives on.

That is the whole point, and it falls out of the fact that `E` does not mean one
thing: bare-handed it fells, with the rod it casts, with the fire it sets it down,
on a ripe plant it harvests, and `B` builds a house or lays a bridge depending on
where you stand. Those rules live in `main.gd`, and a button calling
`_on_gather_requested` would have to either repeat them or skip them. Pressing the
key means nothing in the game knows buttons exist.

Two traps, both of which cost time. `Input.action_press()` is the neighbouring
function that does *not* work: it sets the action's polled state — which is what
walking reads — but dispatches no event, so nothing in `_unhandled_input` hears it.
And every button needs `focus_mode = FOCUS_NONE`, or the first mouse click gives it
the keyboard focus and every `E` after that activates the focused button instead of
swinging.

## How the music works

Five beds for thirteen zones, because thirteen pieces would be a record rather than
a game — and because you would never hear them: it is ten seconds from the quarry
to the snowline. The zones group by what they *sound* like, which is coarser than
what they are, and the quarry, the snowline and the badland are all the same kind
of empty. Which group a zone belongs to is a `music` column in `World.ZONES`, so a
zone you add arrives with a bed by being a row — the fourth time that has happened,
after the ground tile, the scatter and the map colour.

The whole machinery is that there are **two** players rather than one. A boundary
here is a two-cell dither, so a single player swapping streams would snap the music
back and forth as you walked along the edge of the wood. With two, the outgoing one
fades while the incoming one rises over 2.2 seconds — long on purpose, because at
half a second you hear the machinery and at two you hear the place.

`main.gd` asks for a bed on every step without checking whether it changed: `play`
already ignores being asked for what is playing, and one of the two has to do that
check, so it may as well be the one that knows. The players are `PROCESS_MODE_ALWAYS`
(a pause that also kills the music sounds like a crash) and the outgoing one is
genuinely stopped at the end of its fade, since a player sitting at -40 dB is still
decoding an mp3 for nobody.

There are two jukeboxes, in the menu and in the field, rather than one autoload:
the two scenes want different music and neither outlives the other, so an autoload
would exist to share something that is never shared.

Music is the one asset that does not go through `import_art.py`. A generated PNG is
not a sprite; a generated MP3 is music.

## How the map works

Press `M`. It began as the world sampled every other cell and coloured from a
`chart` column in `World.ZONES` — free, always right, and flat blocks of colour
with stepped edges. Then it was a painting, which was pretty and looked like a
different game: you walked about in pixel-art tiles and opened a watercolour.

Now it is drawn from the world again, offline: `tools/draw_map.gd` asks
`World.ground_of` for every cell, averages each tile down to a few pixels, stamps
the woods' trees and the quarry's boulders on as their own sprites shrunk the same
way, and writes `assets/ui/map.png`. The map has the ground's own colours, and
moving the river means running it again rather than commissioning a new painting.
It is a script and not something the map screen does when it opens because it is
the one loop over all 78,400 cells, and that is a few seconds nobody should wait
for in play. Only props that *are* the landscape are stamped — a zone has to grow
them on one cell in twenty — because the plain's scattered trees, drawn, turned
the whole map to speckle.

**Kept from the painting, and it is the part that mattered:** nothing drawn on top
of the map is in the picture. You, the house, the fires and the bridges are placed
from world coordinates, so they land correctly however the map is drawn. That is
also why the picture fills its square edge to edge with no frame of its own —
twenty pixels of decorative border would have shifted every cell inwards and put
the marker in the wrong place, with nothing failing and no error to see.

Putting the painting in found a four-lesson-old bug immediately: the "you are here"
cross was drawn as a dark outline with a bright fill inset one pixel a side, and the
arms are two pixels thick, so the fill was two minus two — the cross had been solid
black all along. On flat blocks of colour nobody looks twice; on a painted forest it
vanishes. It outlines *outwards* and fills after now, which cannot eat itself.

`chart.gd` keeps nothing else either — the house, the fires and the bridges are
handed to it by `main.gd` when it opens, because they are `main.gd`'s.

You are the caveman himself, taken from the front row of the walk sheet and drawn
at three quarters of his size (`YOU`): whole, he towered over the houses, and the
villagers are at half, so he is still the biggest thing walking. He was a blinking cross first, and a cross is the honest answer
while the map is flat blocks of colour: a dot the size of the house *is* the house,
and a cross is the one shape nothing in the world draws. On a painting it is a pen
mark on a landscape — it says where you are without saying that the thing there is
you. The frame is read from `Player.STANDING`, never copied, because that number was
measured out of the sheet and a second copy of a measured number goes stale the day
the sheet is redrawn.

What makes a standing figure still work as a marker is that he is drawn *above* the
point, so the only thing actually at your cell is a dark smudge under his feet. That
smudge is what lets the body be clamped into the panel without lying: at the top of
the world he leans down into the map instead of climbing out over the frame, and the
mark stays where you are. He breathes a pixel rather than blinking, for the reason
the cross blinked at all — with that much detail painted behind it, the thing that
finds itself is the thing that moves — except that a figure which comes and goes
reads as a fault and one that bobs reads as a man standing there.

And the map earned its keep the first time it was opened. The bog had been a
`Rect2i` for three lessons and nobody had noticed, because on the ground the
boundary dither hides a straight edge and there are trees in the way. Seen from
above at one pixel per two cells it was the only thing in the world that looked
drawn by a machine. It is an ellipse with a wobbling edge now — two `_wave` calls
rather than an angle, because an `atan2` per cell is a real cost when something
asks for nineteen thousand of them. A new view of the same thing is a cheap way to
find bugs.

## How the thoughts work

The keys used to live in a table on the menu, which is where a manual goes and not
where anybody reads one. `thought.gd` delivers the same knowledge where it is
useful, and three rules keep it from becoming a tutorial system.

First, though, what it does *not* deliver. There are three kinds of thing the game
has to say and they are not interchangeable. A **rule** — which key fells a tree —
is something a player cannot do without, so it arrives as a **lesson**: a card in
the middle of the screen with the key drawn on it, the tree paused, and no way past
it but the key itself. Something he merely **notices** arrives as a **thought**, in
the bubble, with its beat of slow motion, and drifting off whether you read it or
not. And **where you are** is neither: it is a caption, it costs nothing to miss
because the place is still there, and it goes through `notice.gd` — a banner that
fades itself out, with its words in `World.ZONES` and no involvement from this file
at all.

That last split is also what fixed the opening. Thirteen zones each stopping the
world to announce itself made the first few minutes a slideshow.

**And the lessons are off for now.** `TEACHING` is `false`: a row with a key in it
is declined the way a too-soon one is, and only the card is silenced — the bubble
still drifts by when he works something out, and the zone banner was never in this
file. It is one constant rather than twenty rows deleted, because `HINTS` *is* the
written record of which key belongs to which moment, and the question being left
open is how much of that a player should be told rather than find. Declining rather
than deleting also costs nothing at the call sites: `_notice` offers three things in
order of importance and keeps the first that was news, so a silenced lesson simply
lets the thought behind it through.

**A hint is a row.** `HINTS` is the whole script. Adding one is a line there plus
the one place that knows the moment has arrived — and that place always knew
already: tiredness fires from `_spend`, because the only function energy leaves by
is the only one that can notice it has run out; the axe fires from the `await` after
a bare-handed swing felled something; the empty furrow fires from the end of
`_till`. The tutorial has no state of its own.

**A lesson has to be earned, twice.** Every trigger asks whether he could act on
the thing *right now* — not whether it is nearby, not whether it exists. So the prop
hint reads the cell under his feet rather than the nine around them, which is also
simply more correct, since that is the only cell `E` can reach; and the field hints
wait until there is grain in the bag to put in the ground, because "this can be
tilled" said in the first ten seconds is about a job that cannot be started.

And then they are **rationed**. All of the above was still not enough at the
beginning, because at the beginning everything is new: four steps in, four different
things are true for the first time at once, each card reasonable and the sequence a
wall. So `APART` declines a lesson that would land within twenty seconds of the
last, and declining is the trick — it is not marked as said and not queued, so it
comes round again next time the moment does. A queue would deliver the same wall
slightly later, and there is no hurry: the tree is not going anywhere.

**Once, ever.** `think` remembers what it has said and *returns whether it said
it*, which is what lets `_notice` try several things in order of importance and stop
at the first that was news. Walking into the forest with a tree beside you says one
thing, not two; the tree waits for the next step.

**He thinks, he does not instruct.** Every line is first person. "Pulsa E para
talar" is a tooltip; "si me pongo justo debajo y pulso E, lo tiro a golpes" is a man
working something out, and it teaches the same key. Which one of two lines he thinks
depends on what he owns — the same tree says "I could knock it down" with empty
hands and "every blow costs half" with an axe — and that is the whole of the
progression: a table and an `if`.

`bubble.gd` is drawn, like the rest of the small interface, and here the reason is
the text: the box has to be exactly as wide as the words and as tall as the lines
they wrap onto, and a panel that measures its own contents cannot be a stretched
nine-patch without one of the two lying. Two traps. `draw_multiline_string` puts the
*baseline* of the first line at the `y` you give it, so the ascent has to be added
or the first line sits above the box. And the control covers the whole screen and
centres itself inside `_draw`, because a panel that changes size every time it
speaks would spend its life fighting a container.

## How the animations work

There are eight actions on one sheet, `player_actions.png`, drawn by PixelLab
from all eight sides: nine frames across, eight rows per action in the walk's
heading order, so an action's row is its number times eight plus where he faces
and nothing is mirrored. It used to be three sheets drawn sideways only and
flipped for the left, because the image generator's canvas capped how tall the
character could be drawn; PixelLab draws each animation on its own canvas, and
`pixellab.py actions` lines every row up on the feet of its first frame.

Nine frames are paced differently from action to action — the fists come down on
the sixth, the axe is wound up for four and bites on the eighth — so which frame
`lands` is a column read off the art. Lying down to sleep and waiting
for a bite are frames of *time passing*, so `ACTIONS` also says `fps`, `loops`,
`from` (the wait loops from the fourth frame, after he has lifted the rod) and
`holds` (sleep holds the last frame, a man asleep).

**He is drawn on a 48-pixel canvas, and so is everybody else.** He used to be
PixelLab's 64, which made him 58 pixels tall on 32-pixel tiles — nearly two cells
— while the villagers `make_villagers.py` drew were 34. Shrinking the sheet would
have thrown his detail away, so he was generated again at 48 (about 45 pixels
tall), and the villagers are now generated alongside him at the same canvas, from
the same prompt with a different description. They are the same species, so they
are the same height, and that falls out of the canvas rather than out of a number
somebody keeps in step. All of them walk on PixelLab's `walking-8-frames`
template, which starts every direction at rest: frame zero is the idle pose in
every row of every sheet, which is why `Player.STANDING` is one number now and the
villagers read it rather than holding their own. A villager's sheet is the same
eight rows as his walk, so a villager turns the way he does, by angle, and nothing
is mirrored; its cell is whatever PixelLab's figure reaches, so `villager.gd`
reads the offset off the sheet instead of the scene saying one number for all.

`then` is what turns a cast into a cast *and* a wait, and only the end of a chain
lands: exactly one `action_hit` still comes out of the whole thing, so as far as
`main.gd` is concerned it is one action. A cast is not the moment anything is
caught, and saying so in a table column is what fixed the fish appearing before the
line had settled.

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
python3 tools/import_art.py long      art_src/foo.png   # resting, waiting
python3 tools/import_art.py props     art_src/foo.png   # tree, log, ore, ...
python3 tools/import_art.py tiles     art_src/foo.png   # drawn isometric
python3 tools/import_art.py ground    art_src/foo.png   # flat top-down
python3 tools/import_art.py terrain   art_src/foo.png   # ...for the other zones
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
crop sheet 102x136 (four crops of three growth stages, `hframes = 3`,
`vframes = 4`), prop sheet 336x84 (tree, log, ore, stone, bush, picked bush,
`hframes = 6`), HUD icons 24x24, button icons 24x24, quick-bar icons 20x20. The
world is 280x280 tiles, of which the 960x540 viewport shows about 30x17 at once.

Those last two numbers are one decision, not two. Detail is viewport pixels per
tile, and framing is viewport size divided by tile size, so raising both together
adds definition without changing what fits on screen.

Filling the screen took **two** settings, and they answer different questions:
`aspect` decides how big the logical viewport is, `scale_mode` decides what it is
multiplied by to fill the window. Getting only one of them right leaves black
either way, which is how this was got wrong twice.

`aspect = expand` is the first: instead of staying 960x540 and centring, the
viewport *grows* to the window's proportions — a 3600x2260 window comes out as a
960x602 viewport rather than 960x540 in a frame of black.

`scale_mode = fractional` is the second, and it replaced `integer`, which keeps
pixels square by only ever scaling by a whole number. 3600 / 960 is **3.75**, so
integer floored it to 3 and drew the game at 2880x1806 in the middle of a
3600x2260 window: 360 pixels of black down each side, 227 top and bottom, 36% of
the screen. `expand` had fixed the viewport's size and could do nothing about the
factor.

Two things worth keeping from that. `fractional` costs nothing where `integer` was
already working — a whole factor is whole under both, so a 1920x1080 monitor at 2x
is pixel-for-pixel unchanged — and with the texture filter on **nearest** there is
no blur at 3.75 either, just some strokes four device pixels wide and some three,
which at 300 dpi is invisible.

And the way to diagnose it is to **measure the output, not the settings**.
`content_scale_size` says 960x540, `content_scale_factor` says 1.0, `root.size`
says the window: all three are true and none of them answers the question. The
number that does is `root.get_texture().get_image().get_size()` — the size of the
texture Godot actually drew — against `DisplayServer.window_get_size()`. The first
attempt at this divided the settings by each other, concluded there were no bars,
and shipped with a third of the screen black.

Nothing in the interface had to change for that, which was luck earned rather
than luck: every panel is anchored to a corner, the bubble, the lesson card and
the map centre themselves on `size` inside their own `_draw`, and `ground.gd`
works out what the camera can see every frame rather than assuming 30x17. None of
that was done with window sizes in mind — it fell out of drawing the interface
instead of laying it out, and out of the ground having to be dynamic for a
280x280 world to be possible at all. A HUD positioned by hand in 960x540
coordinates would have needed redoing.

Every imported tile is now in use: the eleven grounds are the thirteen zones'
`ground` column, minus the two that share one. `soil_wet` is the one leftover,
kept because `tile_marsh` replaced it and the course's earlier lessons still
reference it.

The ground tiles are damped (`DAMP` in the importer), or one tile repeated across
a whole zone reads as a hard checkerboard rather than as woodland. That table was
calibrated blind and then corrected against the real art: leaf litter and marsh
silt were damped so hard they became flat colour, and the snow's four big rocks
repeated visibly every 32 pixels until it went to 0.85. **The only way to see
either is to tile the texture 3x3** - at a single 32x32 tile both look fine.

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

## A world that moves: flowers, bees, animals, lakes and crags

**Flowers sway.** Each of the ten flower pictures got a PixelLab sway
(`animate_object`, nine frames with the still first), so `decor.png` is now a
row per picture and a column per frame. They do not each loop on a beat of
their own - a meadow doing that shivers. One clock in `ground.gd` sends a gust
every few seconds from the west, reaching each cell a little later than the one
to its left, so the wind crosses a meadow as a wave and the flowers stand still
between gusts. One of the animations set a speck floating over its clump, so
`pixellab.py` learnt a `!` that clears a single piece's specks, the same cleaning
the characters get.

**Bees** are drawn, like every small thing here: a few pixels of amber with two
dark bands and a blur of wing. A tenth of the flowers ever get them, a bee or
two at a time, for part of every visit - they fly in from one side, wander over
the flower heads and fly off - and never at night. Over the heads and not on
them, because an amber bee on a dandelion is a bee nobody sees.

**Rabbits and squirrels** live where the world says, the way trees grow there:
`World.critter_at` is a roll per cell against each kind's share, in its zones,
on open ground. They come and go with the live square like the props. Get close
and a rabbit is off in fits and starts - a bound, a sit, a bound a different
way, always more or less away from you - until it is off the edge of the
screen; a squirrel lives beside a tree and scampers up it. One that has run off stays away for half a day. They have
no body - an animal that stopped you would be one you walked round - and each is
a PixelLab character: a sitting sprite drawn front-on, turned into eight
directions as a four-legged character. The squirrel has the template run. The
rabbit had it too, and it read as a small animal running, not hopping: the cat
template's gallop is a low crouch, a head shorter than the rabbit sitting, so it
shrank every time it moved. Its bound is now a `v3` animation described as one
hop - gather, push off, stretched out in the air, land, sit up - and it only
travels during the airborne half (`air` in the row), with an arc over that half.
The arc alone does not read from above: a body that rises looks like one that
moved up the screen. What says *off the ground* is a shadow that stays where the
feet were and shrinks. The `v3` frames come on a 44-pixel canvas round the
32-pixel stills, so `pixellab.py` centres every frame on the largest canvas
(`centred`), which is exactly where PixelLab put the character.

**Places you cannot go.** Lakes and crags are blobs like the bog, a centre and a
size each, none near the clearing or across a path. A lake is water with the
river's sand bank and fish in it. A crag is unwalkable scree with boulders heaped
on it: the PixelLab tileset on its own read as paving, and it is the boulders that
make it a massif.

## Urko, the workshop, and a world with frontiers

**Saying how much is missing.** A refusal for want of materials used to flash
every counter. It now flashes only the short ones and puts a line under them -
"Faltan 2 madera y 1 piedra" - from `Toolkit.shortfall`, which is `can_pay` said
the other way round and written beside it. The workshop shows the same under
each price.

**Reaching things.** The action key used to act on the cell under your feet or
the one square ahead, so you stood *on* a pebble to pick it up. It now takes the
nearest workable prop within reach that you are more or less facing, and turns
you to it. With a hoe, a fire or a rod in hand it keeps the old caution - only
solid things are reached for from beside them - because the key then means the
ground you are on.

**People, and talking to them.** Nobody has words yet, so people speak the way
he thinks: pictograms on a slab of rock (`Speech`), in a balloon over their own
head. You talk to anyone with the action key when they are in front of you;
they light up when it would. Ameka draws a rod, Bruk a pick and a stone. The
"there is somebody there" thought is gone.

**Urko** is the first who has something to teach (`Folk.KINDS`' `teaches`). The
morning after your first night in your own bed, he walks in from the edge of the
screen and comes to wherever you are. Talk to him and he draws an axe, and what
it is made of - one picture per piece, so two stones are two stones and nobody
needs numbers. Talk to him again with that in your bag and you hand it over: he
makes the axe, it is yours, and you know how (`Toolkit.known`'s `taught`). How
far each teacher has got is `main.gd`'s `_lessons`, and it is saved.

**His workshop** is what he asks for next (`builds`, `site`). Its plot appears
where he lives, and you build it with `B` like your own house, but it is a
different building: an open shed - frame, then thatch, then a bench, a sawhorse
and a woodpile. `House` became a table for it (`House.KINDS`): the two differ in
their stages, their pictures, which walls stop you, whether there is a door and
whether there is smoke, and nothing else. The pictures are PixelLab states of
the finished workshop, which is itself a state of the finished house, so all of
them share the house's canvas and floor.

**Frontiers.** The land zones are decided at a point shoved about by two layers
of smooth noise, so the snowline, the edge of the wood and the marsh are coasts
with headlands rather than lines; the river, sea, beach and fords stay put
because the paths were laid out on them. Then the frontiers blur, three ways.
The ground of a cell near another land is drawn from somewhere up to four cells
off (`ground_zone`), so the two meet as islands of each other. Trees and rocks
are rolled from a neighbour's scatter as often as not (`MINGLE`), so the wood
thins out rather than stopping. And each zone's `lush` moves towards an `edge`
value as another land gets near - the plain going bald to earth, the moor
growing tufts - which is the part that does most of it, because each tileset's
two faces are already a step towards the next land.

**Brooks** (`World.STREAMS`) run off the moor and the snow into the river: bent
lines like the paths, a zone you can wade (`ARROYO`) so they are not fences, and
`quiet`, so crossing one does not put up a notice. A path stops at the water
either side, which is a ford.

**The map** got relief, detail and a fog. `draw_map.gd` invents heights for it
alone - noise plus how high each land sits - and lights them from the north-west;
water darkens with distance from its shore. It also draws a second map at four
pixels a cell with every tree, rock, bush and log on it, which is what the map
screen opens on, centred on you; the walking keys pan it and `Z` or the wheel
shows the whole world. What you have not been near is under a mist: the world
is cut into four-cell blocks and one byte each is set once a block has been on
screen, saved with the game, smoothed up to the map's size so the edge is soft.

## Tarsa and the stoneyard

**A second teacher.** Tarsa the stonemason (`Folk.MASON`) is the first teacher
who is sent for by another: her row's `after` names Urko, so the moment he has
taught you the axe she is `COMING`, and she sets off half a minute later
(`NEXT_TEACHER`, `_due`) - not on his heels. She finds you the way he did, draws
a pick and what it takes, and makes you one for it. Then she wants her
**stoneyard** (`House.STONEYARD`), on the west side of the clearing: dry-stone
walls, a roof of stone slabs on posts, then a stone worktable with mallet and
chisels and a stack of cut blocks, which is what makes it a store of stone as
much as a workshop. Mostly stone to build, as it should be.

Two teachers meant taking Urko's name out of the code. The first night in bed
now sends for whoever's row `comes` on `cama`, the buildings are `_sites`
(teacher -> `House`, saved as `sites`), and `_buildings`, `_covered` and
`_blocked` ask all of them. A third teacher is a row in `Folk.KINDS`, a row in
`House.KINDS` and a routine file.

## A bag that fills up, and stores to empty it into

**What you carry is not what you have.** The bag (`_carried`) holds at most ten
of each material (`CARRY`). Everything else was always unlimited, which made the
world one big pocket and the buildings nothing but scenery. Now the carpentry
and the stoneyard have rooms, and in each room is a heap - Urko's log stack,
Tarsa's stacked blocks - that you empty the bag onto with the action key
(`_stored`). What is in a store still counts as yours wherever you stand: every
price is checked against the stock, bag plus stores (`_stock`), and paid from
the bag first and the store after (`_take`). A store is somewhere to put things,
not a second wallet you have to walk back to - the walk is for emptying the
bag, which is the only thing that fills up. So the HUD says both: the counters
in the corner are the stock, and a row over the quick bar is the bag, `7/10`.

Reaching for more of something the bag is full of - a tree with ten logs on your
back, a pebble, a fish - is refused before any energy is spent: he bends double
with his hands on his knees and wipes his brow (`Player.STRAIN`, a PixelLab `v3`
animation added to the action sheet as rows 72-79), sweat flies off (`Sweat`,
drawn, because drops have to leave him and a sprite's frames cannot), and the
bag's count flashes. A tree that gives three logs with two places left gives two.

Ten is low enough that the house, built before any store exists, could not cost
more of anything: the walls went from fourteen logs to ten, the workshop frame
and the stoneyard walls from twelve. Bridges are still priced by the plank, so a
long one waits for a store.

**Every building has a room.** `Interior` was the hut's; it is now a table,
`ROOMS`, one PixelLab `create_room` per building kind, each far from the world
and from each other (`AT`, `SPACING`). The sheds have no front wall, so their
door (`House.SHED_DOOR`) is the whole open front: walk in under the roof
anywhere and you are in. Two are drawn otherwise and follow their pictures: the
stoneyard's front is a dry-stone stub and a heap of blocks with a gap between
(`STONEYARD_WALLS`, `STONEYARD_DOOR`), and the granary is a hut with a real
doorway, so it has the house's walls and door. A teacher's room has its teacher in it, at their bench
(`master`), every time you come in - a `Villager` made on entering and dropped on
leaving, not the one walking round outside, because whoever's house it is should
be at home when you call. And the bench is where tools are made: the workshop
screen offers only what the host of the room you are in teaches (`_bench`), so
the axe is made at Urko's and the pick at Tarsa's, and out in the field the
screen says where to go instead of listing recipes.

**Counts, not piles.** People said what they wanted one picture per piece, so
that nobody needed to have invented numbers. At ten logs that was a row too long
to read. `Folk.signs` now puts the count before a single picture, and `Speech`
writes it - `10x` - in the game's pixel font at twice its size, so it stands as
tall as the glyphs beside it.

## Tidying up: three helpers for `main.gd`, and three ways to lose a teacher

**`main.gd` had grown to 2,300 lines**, and most of it was not rules. Three
helpers now do its bookkeeping, and the rule that one script owns state still
holds, because they decide nothing that costs you: `main.gd` creates them, is the
only thing that calls them, and still does every spending itself.

- **`Bag`** is the arithmetic of what you have: the bag and the stores, tools,
  seeds, and its own save and restore. Restore *merges* the bag rather than
  replacing it, so a save from before a material existed no longer crashes the
  first time you pick that material up.
- **`Village`** is where people are: streaming them, fetching teachers and
  keeping them following you, who is in front of you, who is at home in the room.
  How far each lesson has got lives there too.
- **`Streamer`** is the live square: props, animals, water walls, shoals. It
  sweeps the square once where there used to be four sweeps, and it keeps each
  trunk's disc by cell, so felling a tree removes one disc instead of rebuilding
  every wall within twenty-five cells.

They ask `main.gd` what they cannot know through Callables handed in at the
start, the same pattern villagers already used for `can_stand`.

**Three bugs, all about teachers, all fixed:**

- *Saved while he was still talking.* The lesson was recorded at once, but the
  building was staked out only when the speech ended. A game saved in between
  came back taught with no site, and so with no bench, ever. The site is now
  founded in the same instant as the lesson, and only the telling waits.
- *Saved during the last stage.* A stage being built counts as built in a save,
  but loading never moved the teacher in, so their room stayed empty. Loading now
  mends both cases (`_mend_lessons`).
- *Fetched too early.* Stepping out of the house, or choosing a seed while
  indoors, called every teacher on their way at once, ignoring the half minute
  Tarsa waits. Indoors, it put her in the void beside the room. That shortcut is
  gone: the per-frame check that already knew the rules does the fetching.

A villager whose last step was onto your cell used to walk into you, because a
path's goal is exempt from the check. Now they wait for you to move.

**Smaller things:**

- Collision boxes are built in one place (`Grid.box`, `Grid.disc`), not five.
- Plants and props share one highlight pulse (`Harvestable.glow`).
- The heading arithmetic everybody did is `Player.heading_of`.
- A tool's pictogram is a column of `Toolkit.KINDS` instead of a second table.
- Bees stop redrawing when there is no bee.
- The ground's caches forget cells far from the view.
- What stands on a cell (`_prop_kind`) no longer works out the world's answer
  when your own is already written down. It is asked from inside every
  villager's path search.

## The game as it ends, with nothing kept for history

The course is to be rewritten from the finished game, so the game first lost
everything that was only there because of how it got here.

- **The lesson cards are gone.** They had been switched off (`TEACHING = false`)
  while it was decided what to teach. Most of `Thought.HINTS` was rows nobody
  could ever see, and the card, its rationing and its key handling went with
  them. So did thoughts in words: nobody has words, and the two that were left
  ("the open sea", "it has gone out") are now a picture and a fire's own
  balloon.
- **Tools are learnt from people, all of them.** The house-stage columns that
  used to teach them (`learnt`, `idea`, `UNTAUGHT`) are gone. The three tools
  nobody taught have teachers now: Ameka the rod, Bruk the hoe, and Ruma - a new
  villager drawn in PixelLab - the fire you can carry, each arriving after the
  one before. None of the three builds anything, so they make what they teach
  wherever you find them. The workshop screen's recipes are always one
  teacher's.
- **Old art and old saves.** The 1.0 tiles, the old sheets and the placeholder
  villagers are deleted, along with the tools that drew them. Saves carry a
  version, 2, and an old one is refused rather than converted.

**Buildings ask for their materials, not people.** Over a building that still
wants something there is a balloon - "12x [wood] + 2x [stone] -> [house]" - and
`B` beside it hands over whatever of that you carry. It goes down a bagful at a
time, so a stage can ask for more than a bag holds again: the walls are back to
fourteen logs. When nothing is missing, `B` builds. The teachers only point at
their plot. The roof no longer fades while he walks round building it.

**Fires ask too, and the hut has a hearth.** A cold fire shows "2x [wood] ->
[fire]" when you are near it. The ring of stones in the middle of the hut can
be lit the same way: PixelLab flames, a warm glow on the floor, until morning.

**Three thoughts about rest**, in new pictograms: the first time he is tired,
"tired -> fire"; the first time he comes back to a burning fire, "fire + sleep
-> strength"; the first time he walks into his own finished house, "house +
sleep -> all of it".

**Nothing across the top of the screen.** The zone banner went too: crossing
into the forest changes the music and nothing else, because the forest looks
like a forest. `notice.gd`, the zones' `note` lines and the list of places
already seen are gone; `quiet` now only means a brook keeps the music of the
place either side.

**Counts painted like the pictures, balloons out of the night.** "8x" in a
balloon was the interface's font beside cave paintings; it is now painted in
the plus sign's own ochre with its charcoal edge, digits three dabs by five.
A balloon is something you read, so it undoes the world's tint over itself and
stays as pale at midnight as the thought at the top of the screen. The bolt the
rest thoughts use for strength now sits at the end of the energy bar, so the
picture points at something. And he no longer wakes thinking of wood, stone and
grass: the plot says that itself.

**Things change hands where you can see them.** Paying a teacher was a counter
going down and a tool appearing in a slot. Now he holds out both hands (a new
PixelLab animation, `offer`), the logs and stones fly to the teacher one at a
time, the teacher leans in and the tool flies back into his hands - the HUD's
own icons, so what flies is what is counted. A teacher who builds then has the
camera go over to the plot they have just staked out, pulsing and asking, and
come back. And `B` now reaches a building from wherever its balloon shows: it
used to need you a step away while the balloon asked from three, which left the
stone in the bag and no clue why.
Buildings now take from the stores too, after the bag: what you put on the log
stack counts for every price, a building's included, instead of only for tools
and bridges.

**Prices live with the bag.** The sums every price is checked with - whether
you have enough (`Bag.enough`), what you are short (`Bag.missing`), and how a
bill or a shortfall is said (`bill`, `lacking`) - lived in `Toolkit`, the tools'
table, although the bag, the HUD and the buildings ask them long before there
is a tool. They are statics of `Bag` now, which is where what you have is.

## A village, a pond and a hunter

**The buildings are a village.** They stood where each teacher happened to
want one. They are now two rows of three either side of the square the hearth
is in (`World.VILLAGE`): the stoneyard, the house and the carpentry face the
square from the north; the fishing hut, the smokehouse and the granary stand
to the south, on the way to a pond - a small lake a short walk south-west,
because the river is a long way to go to learn to fish. The paths leave from
the east end of the square instead of running through the middle of it.

**Every teacher who deals in something keeps it.** Ameka wants a fishing hut
and Bruk a granary, with a store each - fish on the racks, seed in the jars -
and a new teacher, Dako the hunter (PixelLab, the last to come), teaches the
spear and wants a smokehouse for meat. The three were drawn with three
pictures each rather than six, at ten generations a picture.

**Seed has a bag limit**, ten of each crop like every material, and the granary
takes all of it at once; sowing spends from the bag first and the granary after.

**Hunting.** The spear is the sixth tool (keys 1-6, the seed moved to 7). With
it in hand, `E` throws it at the nearest animal in range - a new PixelLab throw
for the caveman, a walk carrying it, and the spear flying as a `Handover` - and
a hit is meat, the fifth material: two off a rabbit, one off a squirrel. A
running animal is harder to hit than a sitting one.

**A teacher's bench is theirs.** Talking to one who has taught you opens their
bench - their face, their name, what they make and what you are short of -
instead of your inventory with their tool in a corner of it. The inventory
(`I`) is only yours now. And the store's heap lights up when `E` would put
something on it, and wins over a teacher standing beside it.

## The course, from where the game ends

The old course was the game's history: fifty-nine lessons, each the state of
the code on the day it was written, with later lessons tearing out what earlier
ones had built. It is rewritten from the finished game, in thirty-one lessons
in the order you would build it knowing how it ends, and every line a lesson
adds survives to the last one.

Nobody types its code. `tools/curso.py` makes each lesson's version of a file
by taking the finished file and removing, lesson by lesson from the end, what
the later lessons add (`tools/cortes/NN.py` - a lesson is described by what
undoing it removes, because the end is the only fixed point). The lessons hold
markers that `curso.py write` fills: a whole file when it is new or mostly
changed, otherwise only the functions, variables and constants that change.
`curso/verificar.py` applies those blocks the way a reader would, boots Godot
at every lesson, and fails unless the last one leaves the repo's scripts,
scenes and data byte for byte. A change to the game that a lesson does not
account for therefore breaks the build at once, rather than drifting.

Writing it shook a few things loose in the game. The crags play the stone bed,
not the plain's. The instructions screen says what `E` does with the spear in
hand. `Jukebox.hush`, `Routine.reload` and the zones' `chart` colour, which
nothing had called or read since the map started being drawn from the world,
are gone. And a fire's going out moved to where it can first happen: the
hearth in the clearing never does, so nights, embers and relighting arrive
with Ruma's fire you carry.

## One key, and the village kept

**One key does everything.** `B` built and `Space` sowed, and a player had to
remember three keys for what is one intention: do the thing here. `E` now
builds at a building that is asking, sows an open furrow underfoot, and lays a
bridge on a bank when there is nothing else to do there - the rod still casts
first, and the hoe still breaks new ground. The two keys and their buttons are
gone.

**What is used is seen.** The materials you hand a building fly to it from your
hands, a partial delivery included, and when he builds each blow throws its
share of them into the floor. The fire, not he, says what a night beside it is
worth, in a balloon over the fire. The music of the place starts under the
opening painting rather than after it.

**One picture per material.** The balloons and the HUD had drawn the same log
and the same meat twice, differently; `tools/share_icons.gd` copies the chosen
one over the other (the wood and the meat from the pictograms, the herb from
the icons). The times sign in a count is bigger, finer and set apart from the
number. Buildings never ask for meat or fish: they are built of what the land
gives.

**The village is kept.** All grass, the odd flower and none where a building is
to go, and a main street from where the paths leave down to the pond. Paths
and banks have a dark lip along their ragged edge, so they read as edges.
Footprints are a heel and a forefoot and belong to the ground: a dent in a
path, a long-lasting hollow in sand or snow, flattened grass that springs back,
next to nothing on rock. The map zooms in five steps, each a whole multiple of
one of its two pictures.

**And sleeping too.** `R` went the way of `B` and `Space`: beside a burning
fire, `E` lies him down, and indoors the hearth is the fire - lit with `E`, then
slept beside with `E`. A fire burns one night, so a camp is something you keep
up. The inventory no longer says what the house costs, because the house says
so itself; putting things in a store is a hand-over like any other, the pieces
flying onto the heap; and the map shows the villagers, small, where they are.

**Brak is his own man.** The cook was Bruk's twin, drawn from Bruk's sheets,
which saved art and cost the village a face: two identical men in a village of
seven. He is a PixelLab character of his own now (`villager_24.png`), bald with
a grey topknot and an apron, and `Folk.KINDS` lost its `looks` column with him.

**A store looks as full as it is.** A room is painted with its store full, so
the log stack stood ceiling-high over nothing. Each store is now that corner of
the picture three times - bare, a little, piled up (`Interior.ROOMS`' `heap`) -
and the room draws the one that matches what is put away: nothing is bare, a
bag's worth (`Bag.CARRY`) is full. The bare and the little are PixelLab
inpaintings of the corner rather than new drawings, so they cannot drift from
the room; emptying worked far better than asking for "half", so the little is
painted over the bare, and where the store is a row of baskets or racks it is
the bare with part of the full laid over it (`pixellab.py stores`). What you put
away drops onto the heap.

**Ruma gets a house, and you get a hammer of sorts.** The fire-keeper was the
one teacher with nowhere to live; now, after the fire, he asks for a workshop,
and at its bench he makes things that are not tools: fences, signs and benches
(`Work.KINDS`, the fourteenth table). They are carried, picked off the
inventory's shelf into your hands, and set down with the action key on the
cell you face - which is the hoguera's trick again, what is in your hands
deciding what the key means. They are kept like fires, a node each that is
never streamed out, because they are few and yours. A sign tells you where you
are and which way the village is; a bench is a rest that is not a night; the
axe takes any of them down again. A fence picks its picture from its
neighbours, so a line of them is a line.

**A bear, once.** Dako's hunt is the first thing in the game that happens only
once, so it is not a row in a table but one dictionary in `main.gd`, `_bear`,
with a stage. Where is decided when he tells you, like an errand's find: a den
far off and a trail of prints walking away from it, drawn rather than pictured -
the same reasoning as everyone's footprints - but kept, because they are the
way there. The bear is an ordinary `Critter` with no zone, so the streamer never
makes one and `main.gd` puts it at its den; it runs from you like a rabbit
does. The trap is one more of Ruma's works, offered only while there is a bear
for it, and it only catches anything while you are away: the waiting is the
point, and it is a change of the moment of the day that checks, not a timer.

**A mammoth, a bone at a time.** Tarsa's statue is the bear's pattern again -
one dictionary for something that happens once - with the errand's way of
placing things: ten bones dropped on open ground far from the village and far
from each other, so gathering them is a tour of the map. They are not a
material, because a bone is good for nothing but this, and a sixth counter on
the HUD for one mission would be a counter lying idle the rest of the game. The
statue's four pictures are one PixelLab object and three of its states on one
canvas, which is what keeps the plinth from shifting as the skeleton goes up.

**Tools worth the walk.** The errands' finds were handed over and kept "for
later"; later is the masters' tools. Each costs two finds from two different
villagers' errands, and an errand is a day apart, so a master's tool is days of
walking to the edges of the map - which is what "very hard to get" can mean in
a game where nothing is scarce for long. They are a second table beside the
first rather than a column of it, because only five of the six tools have one
and a column would be a hole in the hoguera's row. What each does better is
deliberately not in the table: it is one line in the place that already did
the work - the blow, the catch, the throw, the furrow - because that is where
someone reading the work will look for it.

## Words in Yarn

What villagers say used to be columns of `Folk.KINDS`, and Urko's now is a
[Yarn Spinner](https://yarnspinner.dev) script, `data/dialogos/urko.yarn`, a
node per moment (`Urko_Conoce`, `Urko_Cuenta`...). Words are the one kind of
content better written as a script than as a row: a line wants to be read next
to the one before it, by someone who is not reading GDScript, and the day a
conversation has to depend on what you have done, a column has nowhere to put
the `if`. The GDScript port of Yarn Spinner (`addons/yarn_spinner/`, copied in
as-is) needs no .NET build of Godot, only `ysc` to compile on import.

Yarn's own dialogue box is not used. `Dialogue` is a presenter that shows
nothing: it gathers a node's lines into the pages `Speech` already shows, so
the balloon, the pixel font and the pictograms stay the game's, and a line's
pictograms ride along as a `#signos:` tag. Keys are a Yarn function,
`{tecla("gather")}`, because Yarn reads `{gather}` as an expression. Anybody
without a node keeps their columns (`Folk.column`), so villagers move over one
at a time with no code change.

Yarn Spinner is by Yarn Spinner Pty Ltd, under the Yarn Spinner Public Licence
(`addons/yarn_spinner/LICENSE.md`), which asks for a credit beside the engine's
wherever the game credits its tools.

## Fish you can see

A shoal was bubbles: where, never what. Now the fish are there (`School`): a
few shadows circling under each shoal, and now and then one leaping out on an
arc, splashing out and back in. None of it is stored. Where a fish is comes
from the clock and the shoal's position - a point going round an ellipse, a
leap if a hash of the shoal and the turn says so - the same way the world
comes from the cell, because shoals come and go with the live square and move
when fished, and a fish that only exists while it is drawn never has to be told.
The shadows are drawn (a dark shape under water has no pixels to get wrong, and
it points the way it swims); the fish in the air is PixelLab's, a trout curled
mid-leap and wriggling (`fish.png`).

Fishing got the same treatment. One of the shoal's fish swims to the float
once it lands (`Shoals.lure`), the float dips and rings at `Rod.NIBBLES`, and
at the bite - still the one `action_hit` at the end of the wait, which now
`holds` its last frame - the rod bends back and the fish comes up out of the
water on a tight line to his hands (`Player.reel`). A miss leaves a slack line
and the shadow bolting (`Shoals.scare`). The only state is that one lured fish.

## Going to get what you hunted

A spear that lands used to put the meat straight into the bag while the animal
sank away. Now it lies where it fell (`Critter.dead`, `main.gd`'s
`_carcasses`) until you walk over and pick it up with the action key ("Recoger
carne", `_pick_meat`), which is also where a full bag of meat is refused - the
moment something goes into the bag. Left alone, it goes by itself after
`Critter.ROTS`, so the world is not strewn with them, and carcasses are not
saved for the same reason.

## Esc puts a hint away

Hints leave on their own, after their reading time, but once a line has been
read the wait is in the way, most of all with the screen darkened round a key.
Esc now puts away whatever is up: the thought, the line said out loud
(`Speech.hush`) and the spotlight (`Hud.unspot`, which now says whether there
was one). It is Esc and not "any key" because you keep playing while a hint is
up, and a line that vanished on the first step would never be read.

The handler is in `Thought`, because `_unhandled_input` runs bottom-up and
`Thought` is `Main`'s last child, after `QuitDialog`: it sees Esc first and
takes it only when there was something to put away, so with nothing up Esc
still opens the quit dialog. It does nothing while the tree is paused, since
the map, the inventory and the quit dialog close on the same key. A thought
used to `await` its timer, which cannot be cut short from outside; it now
waits on its own `_over` signal, which the timer or Esc emits, and `_run`
makes a stale timer from a thought already put away end nothing.

## The bear stands, charges, and is caught overnight

PixelLab leaves clear rows under some drawings - up to nine pixels under the
bear - and `Critter` pinned its sprite by the bottom of the cell, so the bear
hovered over its shadow. `_stand` measures each row's margin once per sheet
(`get_used_rect` on a region, native rather than a GDScript pixel loop) and
lifts the sprite by it.

A bear does not bolt like a rabbit. A `KINDS` row with `charges` turns on you
within `CHARGE`, stands for `WIND_UP` - the warning - and rushes along the line
it set off on; the line is fixed, so stepping aside is the way out. Reaching you
is `mauled`, which `main.gd` turns into `Bear.MAUL` energy and a shove
(`move_and_collide`, so it never puts you through a wall).

A trap wanted half a day of clock, so one set in the evening was still empty
after a night slept, which reads as the night not having passed. A dawn since
it was set now counts as long enough too.

## Renaming a saved game

A game's name was set when it was saved and never again. Each slot now has a
`Nombre` button: one `LineEdit` (`Slots._editor`, a copy of the save-name box,
so it looks the same) takes the slot button's place in its row, Enter keeps
the name, Esc keeps the old one. `SaveGame.rename` rewrites only `title`, not
through `write`, because `write` stamps `saved` and that is when the game was
played. `main.gd` listens to `retitled` so the game being played does not save
its old name back over the new one - `retitled`, not `renamed`, which every
`Node` already has. A focused `LineEdit` swallows Esc before
`_unhandled_input`, so the editor's own `gui_input` hears it.

Ruma's fence, sign and bench were redrawn in PixelLab at the same 48-pixel
canvas, with rope lashings and shading like the rest of the world; the first
attempt at 64 pixels made one fence section span two cells. The trapped bear
in `Work` is pinned by its feet with `Critter.pin`, like the free one.

## Finds that grow

Four of the errands' finds - yew wood, resin, flax, obsidian - were a single
piece an errand put down somewhere, which made them scarce in a way nothing
else in the world is. They are now props as well (`Harvestable.YEW`, `RESIN`
and the `BLED` pine it leaves for a day, `FLAX` and `PICKED_FLAX`, `OBSIDIAN`),
in their errand's zones, worked like any tree or rock and gathered a few at a
time into `Bag.finds` (capped at `CARRY`, refused with the same strain as a
full bag of logs). A row's `find` makes `hit` emit `found` with an `Errand`
kind instead of `gathered` with a material; `like` is the kind a tool takes it
for, so the axe fells a yew without `Toolkit` knowing yews exist.

They were added at the **end** of each zone's `finds`: `prop_at` walks the
dictionary summing percentages, so appending only turns empty cells into
something, and no tree or rock of a saved game moves. Their art is the
PixelLab objects that already drew the finds, animated like the trees and the
boulder (`props.png` grew four rows, `prop.tscn` 15 `vframes`).

An errand for one of them (`grows`) places nothing: it wants `wants` of it in
the bag (`_errand_ready`) and points at one growing, found by `Errand.spot`
with more tries (`GROWN_TRIES`) since they are rare. Masters' tools pay their
finds from what the villagers kept and then from the bag (`Bag.all_finds`).
The inventory shows what you carry on a "Hallazgos" shelf under the portrait,
three to a row - the bag's column was already the height of the screen.

## A sack on his back

What you carry shows: a sack on his back whenever the bag holds any material
(`Player.carrying`, set in `main.gd`'s `_show_stock`, the one place every change
to the bag already passes) - flat, half full or full by how much there is in
all, and with the two materials there is most of poking out of its mouth, the
most on top. Those five were made with the half-full sack worn and carry a
little of it, which the full one covers and the flat one would not, so nothing
pokes out of a flat sack - which is also right. It is PixelLab **equipment** - `character_equipment`
draws an item as its own transparent layer per heading and frame, registered on
the character's canvas - so none of the walks was generated again. Only the
bare-handed walk was dressed (29 generations); the six tool walks take the same
strides, so the one layer serves all seven, its frame the walk's column in the
heading's row (`_wear_sack`, on the walk's `frame_changed`).

It is a child of `Walk` rather than of the player, so it breathes with the
sprite and goes when an action hides the walk - no action was drawn with a sack,
and one hanging in the air while he crouches is worse than none. It is on top
of him, as PixelLab composites it, except facing us (`SACK_BEHIND`: south-east,
south, south-west), where its rope strap would cross the arms holding a tool,
which that layer was never drawn round. Behind him sideways, it was worse: the
hide on his back showed through it like a hole. `pixellab.py --layer` cuts it
with the walks' own box on their canvas, into its own smaller cell, and prints
the offset that puts it back on him. Six of the eight rows of the committed
`player_walk.png` stand two pixels lower than today's export cuts them (cut
when those headings had a smaller canvas), so `--layer` measures that against
the committed sheet, frame by frame, and moves the sack with it; unmoved, it
jumped two pixels every time he turned between a side and a diagonal.

## The pointer

The mouse pointer is a PixelLab flint arrowhead on a stub of shaft
(`assets/ui/cursor.png`; `Cursor`, put on once by the splash screen, since a
cursor outlives scenes), pointing up-left, its tip the hot spot. The spear
pictogram was tried first and was too much: a whole weapon on the mouse. A custom cursor is drawn in screen pixels, not the viewport's, so it
is blown up by a whole factor of the window's height over 540 - half the game's
own, because at full scale a 28-pixel spear is a twentieth of the screen - and
again on `size_changed`.

The meat icon is the PixelLab `meat` pictogram again (`share_icons.gd`):
`make_icons.py` no longer draws a haunch, because rerunning it had silently put
its hand-drawn one back over the pictogram.

## Villagers only strike at their work

A villager sent to work (`Village._work_spot`) used to go to the routine's
place and swing at whatever was in front of them when nothing of their trade
was near - Tarsa picking at bare ground once the rocks by her quarry were gone.
Now a trade that aims at something (`props` or `water`; the hunter's does not)
strolls round the place instead, and on arriving, and before every blow, they
check they got where they meant to (a path can end short at `DETOUR`) and that
it is still there (`Village._works_at`, bound into `Villager.works_at`); if
not, they set off for another, and after `TRIES` they give it up until the
next part of the day.

## The stores in the inventory

The inventory's bag column used to show `Bag.stock()`, bag and stores summed,
so twenty logs on the carpentry's heap read as twenty logs on your back. It
shows `Bag.carried` now, and what is kept in a store after each count, dimmer
and only when there is some ("+23 en almacén").

**A lighter HUD.** The corner had grown a row of store counts, the followed
mission with every count it still wanted, and the energy bar, on top of the bag;
the bottom right was three buttons as wide as "Hablar con Tarsa". All of it was
read while walking, and most of it only mattered at a bench. The corner now
counts the bag alone - what is stored shows on its heap and in the inventory,
the followed mission on both maps - the energy bar sits in the quick bar, and
the buttons are a picture and a key, their word a tooltip. They are also always
as tall as a pictogram: the action button wore its 24-pixel icon idle and a
30-pixel glyph when it had something to do, and grew six pixels every time
something came within reach, pushing the whole column.

**A bigger bag is bought, not found.** `Bag.CARRY` was a constant read in a
dozen places; Bruk's sacks made it the bag's own `carry`, the size of the sack
you have, with `CARRY` left as the one you start with. Each sack costs a full
part of the bag in his own flax and herbs, so buying one is swapping a full bag
for a bigger one, and the next is only offered once you have the last.

**What you pick up is said where you pick it up.** Once the inventory held
everything carried, in its places, the HUD's corner was a second copy of it to
read while walking, and it went. What it did that mattered stays, in a better
place: a gain rises as "+3" and its picture off the tree, rock, water or furrow
that gave it (`Gain`), and a refusal about the bag - full, short of a price, a
miss, no grain - shakes the inventory's button, which is where you would go to
see why.

**An errand is walked, not pointed at.** A villager who wants something new
used to send you off with an arrow on the map, and you followed the arrow. Now
they offer to take you, and you go together. "Yes" is the action key, the same
key as every other "yes". "No" is walking away, and they ask again the next
day. The whole way is found once, with A* inside the box from them to the find
(grown enough to reach a ford): walking toward the find a leg at a time got
stuck at the first bend in the river. The find keeps its mission entry, but
with no point on the map, because the person beside you is the pointer.

**One voice at a time.** Saying hello was limited to one person per frame, so
walking through the village got a hello from each of five people in five
consecutive frames. Whether anyone near you may speak is now one question
(`Village.may_speak`): hellos, chats and tales all ask it, so near you there is
never more than one balloon up, with a pause after each.

**Water's edges are drawn, not just tiled.** A brook was a strip of the
river's water with the land reaching ragged into it, and nothing to say which
side was higher. Now it has the bank's shadow, the turf's lip and a ripple.
Where a path crosses one, it carries on over stepping stones instead of
stopping at the water. The marsh's pools used the same water and looked
wadeable, so they are tinted murky. And nothing grows on the cell beside
water, where a canopy or a boulder stood out over it.

**The land has heights, but only to look at.** A map where every meadow
was level read as a floor. The land now rises in terraces: a height that is
noise, like everything else in `World`, cut into steps and held flat round the
village. A step is drawn as a face of rock hung from where it crosses each
cell, found to the pixel, because a height per cell turned every slope into a
staircase of one-cell faces. Where a brook drops a step there is a PixelLab
waterfall, a curtain laid across the brook's whole run from the step down.
Nothing on land blocks you: making heights change where you can walk would
have been a different map, and every path, errand and villager's route was laid
over this one. A waterfall does: `World.walkable` makes its cells a wall, since
wading up one read as walking up a painting of water, so you go round it on
the bank. Two steps on broad hills, not three on narrow ones: the first map
had a cliff every few paces.

**Crossing a step is a gesture.** Heights that change nothing about where
you walk still read as gliding over a painting if you cross them at an even
pace, so everyone who walks carries a `Climb`: up a face they climb in heaves,
at the top they pull themselves over, and off an edge they jump, the body
hanging a moment and then falling after the feet on a parabola.

**A master at home works.** A villager stood at their bench facing the door,
and was already in when you had just left them in the street. Now one in the
street follows you in a second later, and at home each plays a PixelLab loop
of their trade (one direction, beside the bench, side on where the room
allows) until spoken to.

**A frontier fades.** The ragged polygon of the neighbour's ground ended in a
line, so two lands met at a cut however ragged it was. Past that line the
neighbour's ground now carries on as a polygon whose vertex alpha runs to
zero, and the ground blending reaches six cells instead of four. The beach
grew from four cells to ten for the same reason: blending drew four cells of
sand with the meadow behind them.

**A studio card.** The splash opens on Six-Seven Productions, a PixelLab
medallion of a caveman weighing one open palm against the other, played as a
row of frames by stepping an `AtlasTexture`'s region: a `TextureRect` cannot
play a `SpriteFrames`, and one sheet stepped by hand needs no second
animation system. It is drawn at exactly 3x, so the pixels stay square.

**Caves are dug, not stored.** Each of the three caves is a seeded maze:
the same seed digs the same passages, so nothing about one is saved but what
you quarried, which goes into `_worked` like a felled tree - cave cells are
far off the map and belong to nothing else. It is drawn on a dual grid, a
Wang tile where four blocks meet, because a corner-based tileset answers
exactly "which of these four corners is rock". The dark is `Clock`'s own
tint multiplied down, which is what makes the existing `NightLight`s light
the way without being told they are underground.

**Night is seen indoors too.** A master's routine sends them home at dusk
and hides them, which was true in the street and false in their room: you
walked in at midnight to find them at the bench. Now the room asks the hour,
and at night they are on its `bed` breathing three frames of a PixelLab
sleep, by a fire that every room has - painted, or a campfire's ring set on
the floor where the picture had none.

**Breath is not energy.** Energy is the day's work and only sleep or food
gives it back; stamina is the last few seconds and comes back by itself the
moment you stop running. Two bars, because one bar doing both either made
running ruinous or made it free. The run and the creep are each a row of
`Player.GAITS` with its own PixelLab sheet, not a speed multiplier on the
walk: a walk cycle played faster is a man scurrying, not running.

**The homotherium's lair is the day's.** It is somewhere new every dawn,
seeded by the day number, so a load finds it where it was and nothing is
saved - the same trick as the caves. It is faster than your walk and slower
than your run on purpose: the run exists so that you can get away from it,
and creeping (`SNEAK_SIGHT`) is the other way past.

**Eating is a choice of fire.** Fish and meat were only ever materials; now a
click puts one in your hands and the action key reads the place: beside a
burning fire it roasts, anywhere else you eat it raw for a fraction. The
roasts are two more rows of `Dish.KINDS` rather than a second food system,
which is what let them go into the bag, the last slot and `_eat` unchanged.
Missing sleep does not end the game: you drop where you stand and lose the
morning, which is a cost you feel without a fail state.

**A market far off, and money that is not a material.** Fossils are a plain
count in `Bag` and take no place in the bag: a currency that competed with
logs for room would be a currency nobody carries. They are paid out by things
that already end something - an errand delivered, the bear, the mammoth, a
cave rock - so no new loop had to be invented to earn them. What they buy is
bought once and kept (`_bought`), and each good changes one number where
that number is used (`CATCH_BREATH`, `_relight_cost`, `Critter.charm`,
`Player.shod`) rather than adding a buff system. The market is one fixed
place, like the statue, so it is a node made in `_ready`, never streamed, and
it is far down the south road so that getting there is the point.

**Building looks like building.** The three gestures a stage is raised with
used to be borrowed from sowing, the bare-handed blow and gathering, and a
house going up read as someone weeding round it. They are now their own
PixelLab rows - a stone pressed down kneeling, a mallet driving a post, straw
pushed up overhead - and the only code that changed is the `acts` column of
the stages: `_raise` already did whatever a stage named. The sheet's cell grew
to fit arms raised overhead, and because each row stands on its own base the
offset did not move and the old rows are pixel-identical inside the bigger
cell.
