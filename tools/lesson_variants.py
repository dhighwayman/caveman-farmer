#!/usr/bin/env python3
"""Builds the intermediate files the lessons after 14 end with.

The course applies its lessons in order and runs Godot at each one, so a lesson
cannot hand out a file that mentions a script two lessons away. The finished
game is the source of truth; every intermediate version is the finished file
with one *feature* taken back out again, and the features compose:

    lesson 15  main.gd  without the map, the fire and the thoughts
    lesson 16  main.gd  without the map and the fire
    lesson 17  main.gd  without the map
    lesson 18  main.gd  as it is

Written as removals rather than as four hand-kept copies because there is only
one real file: if a removal stops matching, the assert says so instead of a
lesson quietly drifting out of step with the game.

**Some removals are stale, and that is recorded rather than hidden.** Lessons 25
to 27 deleted `highlight.gd` outright and reshaped `main.gd`'s `_process`, and a
removal cannot give a lesson back code the finished game no longer contains
anywhere - which is the one thing this design cannot do. The lessons on disk are
correct and `verificar.py` passes all of them; what is broken is only the ability
to *rebuild* the intermediate ones, and the course's own rule is that an
intermediate lesson has to run clean and nothing more.

Fixing it means turning the affected `cut(a)` removals into `cut(a, b)`
substitutions that put the old shape back, plus new removals for the features
added since: the place notice, the two-step farming with its seed slots, and
solid props with `_target`. Until then, `expand_lessons.py` works for any draft
whose `@name` markers already exist under `curso/build/variants` or
`curso/drafts/kept`.
"""

import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

## Where the intermediate versions land. Under `curso/build/`, which is already
## gitignored: they are derived files and committing them would be committing the
## same code twice, once for real and once with a feature missing.
OUT = os.path.join(ROOT, "curso", "build", "variants")

## The snippets a removal cuts out that are too long to sit inside a call. Inputs,
## not outputs, so they live beside this script and are committed with it.
SNIPPETS = os.path.join(HERE, "lesson_snippets")

os.makedirs(OUT, exist_ok=True)


def cut(text, a, b=""):
    assert a in text, (
        "a removal no longer matches the finished file - the game changed and this "
        "script did not. See the note at the top. Looking for:\n%s" % a[:200])
    assert text.count(a) == 1, "ambiguous:\n%s" % a[:200]
    return text.replace(a, b)


def read(rel):
    return open(os.path.join(ROOT, rel)).read()


def write(name, text):
    open(os.path.join(OUT, name), "w").write(text)
    print("  %-22s %d lines" % (name, text.count("\n")))


# --------------------------------------------------------------------------
# The map (lesson 18)
# --------------------------------------------------------------------------

def main_without_map(s):
    s = cut(s, '''@onready var _map: CanvasLayer = $MapScreen\n''')
    s = cut(s, '''	if event.is_action_pressed("map"):
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			House.footprint(_house.origin) if _house else [],
			_fires.keys(), _decks.keys())
		get_viewport().set_input_as_handled()
		return\n''')
    return cut(s, '''	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if zone != World.zone_at(World.START) and _thought.think(&"mapa"):
		return\n''')


def thought_without_map(s):
    return cut(s, '\t&"mapa": "Esto es mucho más grande de lo que pensaba. '
                  'Con la M puedo hacerme una idea de por dónde ando.",\n')


def instructions_without_map(s):
    return cut(s, '\t["M", "Mirar el mapa del mundo y dónde estás"],\n')


def scene_without_map(s):
    s = cut(s, '[ext_resource type="PackedScene" '
               'path="res://scenes/map_screen.tscn" id="11_map"]\n')
    return cut(s, '[node name="MapScreen" parent="." '
                  'instance=ExtResource("11_map")]\n\n')


# --------------------------------------------------------------------------
# The fire and the long sleep (lesson 17)
# --------------------------------------------------------------------------

def main_without_fire(s):
    s = cut(s, '''## What pushing a seed into the soil takes out of you, and what banking a fire up
## and getting it lit does.
const PLANT_ENERGY := 2
const FIRE_ENERGY := 3
''', '''## What pushing a seed into the soil takes out of you.
const PLANT_ENERGY := 2
''')
    s = cut(s, '''## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6''', '''## What a night in the open leaves you with, against a roof's full hundred. It is
## generous on purpose - the point is that sleeping rough is worse than a house,
## not that you can be trapped without one.
const ROUGH_SLEEP := 0.6''')
    s = cut(s, '''## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

''')
    s = cut(s, '''var _house: House = null
var _fires := {}  # Vector2i -> Campfire
''', '''var _house: House = null
''')
    s = cut(s, '''			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
				continue''', '''			if _props.has(cell) or _crops.has(cell):
				continue''')
    s = cut(s, '''	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \\
			or _fires.has(cell):
		return''', '''	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell):
		return''')
    s = cut(s, '''		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return''', '''		# Nothing to work underfoot. If you have the rod out and there is water
		# within reach, that same key is a cast rather than a wasted press -
		# which is why fishing needed no key of its own.
		if _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return''')
    s = cut(s, '''	_player.tired = _tired()
	if _tired():
		_thought.think(&"cansado")''', '''	_player.tired = _tired()''')
    s = cut(s, '''	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.''',
            '''	# The one place energy leaves is the one place that can notice you are spent.''')
    s = cut(s, '''## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.''', '''## come back with nothing - and that miss has to say something too, for the same
## reason.''')
    s = cut(s, '''# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \\
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \\
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.died.connect(func() -> void: _fires.erase(cell))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_thought.think(&"hoguera_puesta")


## The fire you could lie down beside, or null.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire:
			return fire
	return null


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house != null and _house.finished() \\
		and _house.covers(_player_cell())

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")''', '''# --------------------------------------------------------------------------
# Shelter and sleep
# --------------------------------------------------------------------------

## Sleeps until dawn. Under a finished roof that is a full night; anywhere else it
## is a night on the ground, which is worth less but is never worth nothing - the
## whole point is that you cannot get stuck without a house.
func _on_rest_requested() -> void:
	# The blink is awaited, so guard against lying down twice while it plays.
	if _resting:
		return
	_resting = true

	var indoors := _house != null and _house.finished() \\
		and _house.covers(_player_cell())
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false''')
    s = cut(s, '''## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing, growing or burning on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell) \\
				or _fires.has(cell):
			return false
	return true''', '''## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing or growing on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell):
			return false
	return true''')
    return cut(s, '''	_held = Toolkit.NONE if _held == kind else kind
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()''', '''	_held = Toolkit.NONE if _held == kind else kind
	_show_tools()''')


def thought_without_fire(s):
    for line in ["cansado", "hoguera_mano", "hoguera_puesta", "sin_hoguera",
                 "al_raso"]:
        start = s.index('\t&"%s": ' % line)
        s = s[:start] + s[s.index("\n", start) + 1:]
    return s


# --------------------------------------------------------------------------
# The thoughts (lesson 16)
# --------------------------------------------------------------------------

def main_without_thoughts(s):
    s = cut(s, '@onready var _thought: CanvasLayer = $Thought\n')
    s = cut(s, '''	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)''', '''	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()''')
    s = cut(s, '''## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.''',
            '''## Which chunk the streaming last ran for, and which cell you were in when it
## last looked. Both start nowhere, so the first frame counts as arriving.''')
    # The whole "what he notices" section, keeping the one helper the rest uses.
    start = s.index('''# --------------------------------------------------------------------------
# What he notices''')
    end = s.index('''# --------------------------------------------------------------------------
# Working the land''')
    s = s[:start] + '''## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


''' + s[end:]
    s = cut(s, '''	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
	var bare := prop.kind
''', '''	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
''')
    s = cut(s, '''	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(cell)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")''', '''	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()''')
    return cut(s, '''	_hud.show_amount(resource, _carried[resource])
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return''', '''	_hud.show_amount(resource, _carried[resource])''')


def scene_without_thoughts(s):
    s = cut(s, '[ext_resource type="PackedScene" '
               'path="res://scenes/thought.tscn" id="10_thought"]\n')
    return cut(s, '\n[node name="Thought" parent="." '
                  'instance=ExtResource("10_thought")]\n')


# --------------------------------------------------------------------------

# --------------------------------------------------------------------------
# The hoe and the seeds (lesson 19)
# --------------------------------------------------------------------------

def main_without_seeds(s):
    s = cut(s, """## What pushing a seed into the soil takes out of you, what pulling a ripe plant
## up does, and what banking a fire up and getting it lit does.
const PLANT_ENERGY := 2
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50""", """## What pushing a seed into the soil takes out of you, and what banking a fire up
## and getting it lit does.
const PLANT_ENERGY := 2
const FIRE_ENERGY := 3""")
    s = cut(s, """var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
## Crop kind -> grains of it in the bag, and which of them the hoe is set to put
## in the ground. Two dictionaries rather than four more entries in `_carried`,
## because the grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var _seeds := {}
var _sowing := Crop.NONE""",
        """var _tools := {}  # Toolkit kind -> uses left; only what you have actually made""")
    s = cut(s, """	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()""", """	_show_tools()""")
    s = cut(s, """## Breaks the ground and puts a seed in it. Three things have to be true, and each
## of them is refused somewhere that can say why.
func _on_plant_requested""", """func _on_plant_requested""")
    s = cut(s, """	# Bare hands do not break ground. The hoe has to be *in them*, like the rod
	# for a cast, because a tool you own but have not reached for is a tool you
	# are not using - and it wears, so a field costs more than the seed.
	if _held != Toolkit.HOE:
		_hud.deny_tool()
		_thought.think(&"azada")
		return
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	_wear(Toolkit.HOE)
	var sown := _sowing
	_take_seed(sown)
""", """	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
""")
    s = cut(s, """	var crop := CropScene.instantiate()
	crop.kind = sown
	crop.position""", """	var crop := CropScene.instantiate()
	crop.position""")
    s = cut(s, """	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return

	var prop: Harvestable""", """	var prop: Harvestable""")
    start = s.index("""## Pulls a ripe plant up.""")
    end = s.index("""## Whether there is enough left for an action.""")
    s = s[:start] + s[end:]
    s = cut(s, """	_hud.show_amount(resource, _carried[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
		_thought.think(&"semilla_hallada")""",
        """	_hud.show_amount(resource, _carried[resource])""")
    return cut(s, """	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house,
		_seeds, _sowing)""",
        """	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house)""")


def thought_without_seeds(s):
    for line in ["azada", "semillas", "semilla_hallada", "cosecha"]:
        start = s.index('\t&"%s": ' % line)
        s = s[:start] + s[s.index("\n", start) + 1:]
    return s


def instructions_without_seeds(s):
    s = cut(s, '\t["Espacio / Intro", "Sembrar, con la azada en la mano y semilla en la mochila"],',
            '\t["Espacio / Intro", "Sembrar en la casilla que pisas"],')
    s = cut(s, '\t["E / F", "Talar, romper, recoger o cosechar lo que pisas"],',
            '\t["E / F", "Talar, romper o recoger lo que hay en ella"],')
    return cut(s, '\t["1 - 5", "Coger o dejar una herramienta de la barra"],',
               '\t["1 - 4", "Coger o dejar una herramienta de la barra"],')


# --------------------------------------------------------------------------
# The music (lesson 20)
# --------------------------------------------------------------------------

def world_without_music(s):
    s = cut(s, """## `music` is which of the five beds plays there. Five for thirteen zones, because
## thirteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline and the badland are all
## the same kind of empty.
##
""")
    for line in re.findall(r'"music": &"[a-z]+", ', s):
        s = s.replace(line, "", 1)
    return s


def main_without_music(s):
    s = cut(s, "@onready var _jukebox: Jukebox = $Jukebox\n")
    s = cut(s, """	_jukebox.play(World.ZONES[World.zone_at(World.START)]["music"])\n""")
    return cut(s, """	# Asked on every step rather than remembered, because the jukebox already
	# ignores being asked for what it is playing - and one of the two has to do
	# that check, so it may as well be the one that knows.
	_jukebox.play(World.ZONES[World.zone_at(cell)]["music"])\n""")


def scene_without_music(s):
    s = cut(s, '[ext_resource type="Script" path="res://scripts/jukebox.gd" '
               'id="12_jukebox"]\n')
    return cut(s, '[node name="Jukebox" type="Node" parent="."]\n'
                  'script = ExtResource("12_jukebox")\n\n')


# --------------------------------------------------------------------------
# The on-screen buttons (lesson 21)
# --------------------------------------------------------------------------

def hud_without_pads(s):
    s = cut(s, '[ext_resource type="Script" path="res://scripts/key_pad.gd" '
               'id="9_pad"]\n')
    start = s.index('[node name="Do" type="PanelContainer" parent="."]')
    end = s.index('[node name="Fade" type="ColorRect" parent="."]')
    return s[:start] + s[end:]


# --------------------------------------------------------------------------
# The painted map (lesson 22)
# --------------------------------------------------------------------------

def chart_before_the_painting(s):
    """Puts the sampler back, which is what lesson 18 ends with.

    The only variant in here that is a rewrite rather than a removal, because
    lesson 22 does not add to the map - it swaps what the map is made of.
    """
    s = cut(s, open(os.path.join(SNIPPETS, "chart_head_new.txt")).read(),
            open(os.path.join(SNIPPETS, "chart_head_old.txt")).read())
    s = cut(s, """var _you := Vector2i.ZERO""",
            """var _world: ImageTexture
var _you := Vector2i.ZERO""")
    s = cut(s, """	_decks = decks
	set_process(true)""", """	_decks = decks
	if not _world:
		_world = ImageTexture.create_from_image(_survey())
	set_process(true)""")
    s = cut(s, """func _draw() -> void:""",
            """## Walks the whole world once, at one pixel per `STEP` cells. Nineteen thousand
## hashes, which is a lot to do every frame and nothing at all to do once.
func _survey() -> Image:
	var size := World.SIZE / STEP
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var zone := World.zone_at(Vector2i(x, y) * STEP)
			image.set_pixel(x, y, World.ZONES[zone]["chart"])
	return image


func _draw() -> void:""")
    s = cut(s, """	var span := MAP.get_size()""",
            """	var span := Vector2(World.SIZE / STEP) * ZOOM""")
    s = cut(s, """	draw_texture(MAP, at)""",
            """	draw_texture_rect(_world, Rect2(at, span), false)""")
    s = cut(s, """func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)""",
            """func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	draw_rect(Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK)), tone)""")
    s = cut(s, """##
## Both arms are outlined first and filled second, rather than filled inside an
## outline. Growing the dark rectangle outwards cannot eat the bright one however
## thin the arm is; insetting the bright one inside the dark one can, and did.
func _mark_you""", """func _mark_you""")
    return cut(s, """	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		var box := Rect2(middle - arm, arm * 2.0)
		draw_rect(box.grow(EDGE), OUTLINE)
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), YOU)""",
        """	for arm in [Vector2(5.0, 1.0), Vector2(1.0, 5.0)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), Color(0.09, 0.08, 0.06))
		draw_rect(Rect2(middle - arm + Vector2.ONE,
			arm * 2.0 - Vector2.ONE * 2.0), YOU)""")


# --------------------------------------------------------------------------
# The sound effects (lesson 23)
# --------------------------------------------------------------------------

def main_without_sound(s):
    s = cut(s, "@onready var _sound: Sound = $Sound\n")
    s = cut(s, """	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)\n""")
    s = cut(s, """func _on_stepped() -> void:
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])


""")
    start = s.index("""## Which noise each gesture makes.""")
    end = s.index("""## A day's worth of work.""")
    s = s[:start] + s[end:]
    s = cut(s, """	_sound.play(&"sembrar")\n""")
    s = cut(s, """	_sound.play(&"recoger")\n""")
    s = cut(s, """	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))\n""")
    s = cut(s, """	_sound.play(&"lanzar")\n""")
    s = cut(s, """		_sound.play(&"pica")\n""")
    s = cut(s, """	_sound.play(&"hoguera")\n""")
    s = cut(s, """	_sound.play(&"craftear")\n""")
    return cut(s, """	_sound.play(&"construir")\n""")


def world_without_steps(s):
    s = cut(s, """## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
##
""")
    for line in re.findall(r'"step": &"[a-z_]+", ', s):
        s = s.replace(line, "", 1)
    return s


def player_without_steps(s):
    s = cut(s, """## Emitted when a foot lands. The player knows *when* a step happens and nothing
## at all about what it happens on, so the noise is chosen by `main.gd`, which
## knows which zone you are in.
signal stepped\n""")
    s = cut(s, """
## Which frames of the eight-frame cycle a foot lands on. Two of eight, half a
## cycle apart, because he has two feet.
const FOOTFALLS := [0, 4]\n""")
    s = cut(s, "var _last_step := -1\n")
    s = cut(s, """		_walk_time = 0.0
		_last_step = -1""", """		_walk_time = 0.0""")
    return cut(s, """		var step := int(_walk_time) % _walk.hframes
		_walk.frame = _row * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step""",
        """		_walk.frame = _row * _walk.hframes + int(_walk_time) % _walk.hframes""")


def hud_gd_without_sound(s):
    s = cut(s, """
## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null\n""")
    s = cut(s, """func use_sound(sound: Sound) -> void:
	_sound = sound


""")
    while '\tif _sound:\n\t\t_sound.play(&"negar")\n' in s:
        s = s.replace('\tif _sound:\n\t\t_sound.play(&"negar")\n', "", 1)
    return s


def thought_without_sound(s):
    s = cut(s, """
## Handed over by `main.gd`, like the HUD's. A thought arriving is the one moment
## in the game that stops the world, and stopping the world silently is a lot to
## ask of two seconds of slow motion.
var _sound: Sound = null\n""")
    s = cut(s, """func use_sound(sound: Sound) -> void:
	_sound = sound


""")
    return cut(s, """	if _sound:
		_sound.play(&"pensar")\n""")


def scene_without_sound(s):
    s = cut(s, '[ext_resource type="Script" path="res://scripts/sound.gd" '
               'id="13_sound"]\n')
    return cut(s, '\n[node name="Sound" type="Node" parent="."]\n'
                  'script = ExtResource("13_sound")\n')


# --------------------------------------------------------------------------
# The lesson cards (lesson 24)
# --------------------------------------------------------------------------

HINT_ROW = re.compile(
    r'\t&"([a-z_0-9]+)": \{"press": &"[a-z]*", "key": "[^"]*",'
    r'\n\t\t"text": "((?:[^"\\]|\\.)*)"\},')


def thought_before_lessons(s):
    """Flattens the hint table back to one string per row, and takes the card out.

    A rewrite rather than a removal, like `chart.gd`'s: lesson 24 does not add a
    feature beside the thoughts, it splits them in two. The table is turned back
    mechanically rather than kept as a second copy, so the words themselves still
    have only one home in the project.
    """
    rows = HINT_ROW.findall(s)
    assert rows, "the hint table is not in the shape this expects"
    start = s.index("const HINTS := {")
    end = s.index("\n}\n", start) + 3
    flat = "\n".join('\t&"%s": "%s",' % (name, text) for name, text in rows)
    s = s[:start] + "const HINTS := {\n" + flat + "\n}\n" + s[end:]

    s = cut(s, open(os.path.join(SNIPPETS, "hint_split_doc.txt")).read())
    s = cut(s, "@onready var _lesson: Lesson = $Lesson\n\nvar _said", "var _said")
    s = cut(s, "var _queue: Array[Dictionary] = []",
            "var _queue: Array[String] = []")
    s = cut(s, """var _busy := false
## Whether *this* is what paused the tree. The workshop and the map pause it too,
## and handing one of them back a running game would be worse than any hint.
var _paused_it := false""", "var _busy := false")
    s = cut(s, """	_bubble.modulate.a = 0.0
	_lesson.visible = false
	# A lesson stops the tree, and a stopped node hears no keyboard - the same
	# rule every overlay in this game learned the hard way.
	process_mode = Node.PROCESS_MODE_ALWAYS""", "\t_bubble.modulate.a = 0.0")
    s = cut(s, """	var hint: Dictionary = HINTS.get(id, {})
	var words: String = text if not text.is_empty() else hint.get("text", "")
	if words.is_empty():
		return false
	_said[id] = true
	# A line passed in is a zone's, and a zone is a place rather than a rule, so
	# it never stops the game however it was declared.
	_queue.append({
		"text": words,
		"press": &"" if not text.is_empty() else hint.get("press", &""),
		"key": "" if not text.is_empty() else hint.get("key", ""),
	})""", """	var words: String = text if not text.is_empty() else HINTS.get(id, "")
	if words.is_empty():
		return false
	_said[id] = true
	_queue.append(words)""")
    start = s.index("## What is on the card right now, or empty.")
    end = s.index("func _speak() -> void:")
    s = s[:start] + s[end:]
    s = cut(s, """	var next: Dictionary = _queue.pop_front()
	if not String(next["press"]).is_empty():
		_teach(next)
		return
	var words: String = next["text"]
	_bubble.show_text(words)""", """	var words: String = _queue.pop_front()
	_bubble.show_text(words)""")
    return cut(s, open(os.path.join(SNIPPETS, "teach_block.txt")).read())


def import_art_before_the_fix(s):
    """The cell-width arithmetic as it was, bug and all."""
    return cut(s, """    # Cell must fit the widest frame on both sides of its anchor, and the anchor
    # goes in the *middle* of the cell - so what has to fit on each side is the
    # worst case of either side, not one of each.
    #
    # `left + right` was the bug: with an asymmetric pose it is smaller than
    # `2 * max(left, right)`, and the frames that stick out the far side get
    # blitted straight over the neighbouring cell. It showed as a sliver of the
    # next frame appearing at the edge of this one - worst on the row where he
    # holds a fishing rod out to one side, which is the most lopsided thing the
    # character ever does. Keep the dimensions even so the sprite offset stays on
    # whole pixels.
    reach = max(max(anchors), max(len(f[0]) - a for f, a in zip(scaled, anchors)))
    cell_w = int(reach) * 2 + 2""",
    """    # Cell must fit the widest frame on both sides of its anchor. Keep the
    # dimensions even so the sprite offset stays on whole pixels.
    left = max(anchors)
    right = max(len(f[0]) - a for f, a in zip(scaled, anchors))
    cell_w = int(left + right) + 2 + int(left + right) % 2""")


def scene_without_lesson(s):
    s = cut(s, "[gd_scene load_steps=4 format=3]",
            "[gd_scene load_steps=3 format=3]")
    s = cut(s, '[ext_resource type="Script" path="res://scripts/lesson.gd" '
               'id="3_lesson"]\n')
    return cut(s, open(os.path.join(SNIPPETS, "lesson_node.txt")).read())


# --------------------------------------------------------------------------
# The idle pose and the lit-up target (lesson 25)
# --------------------------------------------------------------------------

LIT_DOC = """## What a thing looks like when the action key is aimed at it, at the top and the
## bottom of its pulse.
##
## Warm rather than white: white washes the colour out of a sprite this small, and
## the point is to say "this one", not "this one, faded".
##
## And it pulses, because a steady tint on a tree in a wood full of trees is a
## tree that is slightly the wrong colour. The same reasoning the ripples on the
## water and the cross on the map were built on: at this size, movement is found
## before colour is.
const LIT := Color(1.55, 1.45, 1.10)
const LIT_LOW := Color(1.12, 1.08, 0.96)

## How long one breath of that pulse takes, one way.
const PULSE := 0.75

"""

LIT_FUNC = """## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## A tint on the sprite rather than an outline behind it: `modulate` multiplies,
## so lightening is the one thing it can do well and flattening to a silhouette is
## the one thing it cannot.
func highlight(on: bool) -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	if not on:
		_sprite.modulate = Color.WHITE
		return
	_sprite.modulate = LIT
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_sprite, "modulate", LIT_LOW, PULSE)
	_pulse.tween_property(_sprite, "modulate", LIT, PULSE)


"""


def without_highlight(s, pulse_after):
    """Takes the lit-up tint back out of a prop or a crop."""
    s = cut(s, LIT_DOC)
    s = cut(s, LIT_FUNC)
    return cut(s, pulse_after + "\nvar _pulse: Tween", pulse_after)


def player_without_standing(s):
    s = cut(s, """
## Which frame of each row he stands on when he is not going anywhere, in the
## order `SIDE`, `FRONT`, `BACK`.
##
## Frame zero is the *contact* pose - one leg forward, heel down - so standing on
## it left him frozen halfway through a stride, which is the stiffest a character
## can look. The right frame is the *pass*, where the legs come together, and it
## is not in the same place in all three rows: the three directions were drawn
## from the same description and the generator put the pass where it liked. Found
## by measuring how far apart the feet are in the bottom rows of every frame, not
## by eye.
const STANDING := [2, 0, 2]""")
    return cut(s, "_walk.frame = _row * _walk.hframes + STANDING[_row]",
               "_walk.frame = _row * _walk.hframes")


def main_without_aim(s):
    s = cut(s, """var _resting := false
## What is currently lit up, so it can be put back when you step off it.
var _lit: Node2D = null""", "var _resting := false")
    s = cut(s, """	var cell := _player_cell()
	_highlight.position = Grid.cell_to_world(cell)
	_aim(cell)
	if not _walkable(cell):
		_highlight.visible = false""", """	var cell := _player_cell()
	_highlight.visible = _walkable(cell)
	_highlight.position = Grid.cell_to_world(cell)""")
    start = s.index("## Lights up whatever the action key would act on")
    end = s.index("func _on_stepped() -> void:")
    return s[:start] + s[end:]


print("variants:")

MAIN = main_without_aim(read("scripts/main.gd"))
write("main_v7.gd", MAIN)
MAIN = main_without_sound(MAIN)
write("main_v6.gd", MAIN)
MAIN = main_without_music(MAIN)
write("main_v5.gd", MAIN)
no_seeds = main_without_seeds(MAIN)
write("main_v4.gd", no_seeds)
no_map = main_without_map(no_seeds)
no_fire = main_without_fire(no_map)
write("main_v3.gd", no_map)
write("main_v2.gd", no_fire)
write("main_v1.gd", main_without_thoughts(no_fire))

THOUGHT = thought_before_lessons(read("scripts/thought.gd"))
write("thought_v4.gd", THOUGHT)
THOUGHT = thought_without_seeds(thought_without_sound(THOUGHT))
write("thought_v3.gd", THOUGHT)
write("thought_v2.gd", thought_without_map(THOUGHT))
write("thought_v1.gd", thought_without_fire(thought_without_map(THOUGHT)))

INSTRUCTIONS = instructions_without_seeds(read("scripts/instructions.gd"))
write("instructions_v2.gd", INSTRUCTIONS)
write("instructions_v1.gd", instructions_without_map(INSTRUCTIONS))

write("hud_v1.tscn", hud_without_pads(read("scenes/hud.tscn")))
write("chart_v1.gd", chart_before_the_painting(read("scripts/chart.gd")))
write("import_art_v1.py", import_art_before_the_fix(read("tools/import_art.py")))
write("thought_v1.tscn", scene_without_lesson(read("scenes/thought.tscn")))
PLAYER = player_without_standing(read("scripts/player.gd"))
write("player_v2.gd", PLAYER)
write("player_v1.gd", player_without_steps(PLAYER))
write("harvestable_v1.gd",
      without_highlight(read("scripts/harvestable.gd"), "var _shake: Tween"))
write("crop_v1.gd",
      without_highlight(read("scripts/crop.gd"), "var _elapsed := 0.0"))
write("hud_v1.gd", hud_gd_without_sound(read("scripts/hud.gd")))

SCENE = scene_without_sound(read("scenes/main.tscn"))
write("main_v4.tscn", SCENE)
SCENE = scene_without_music(SCENE)
write("main_v3.tscn", SCENE)
write("main_v2.tscn", scene_without_map(SCENE))
write("main_v1.tscn", scene_without_thoughts(scene_without_map(SCENE)))

# --------------------------------------------------------------------------
# The map's two marks on the world itself (lesson 18)
# --------------------------------------------------------------------------

def world_before_the_map(s):
    """Takes back the colour column, and puts the bog's rectangle back.

    Both are lesson 18's, and the second is the point of telling it that way
    round: the bog was a `Rect2i` for three lessons and nobody noticed until it
    was seen from above.
    """
    s = cut(s, '''## `chart` is the one pixel it gets on the map, and it is a column rather than a
## palette somewhere in `chart.gd` for the reason every other column is here: a
## zone you add is a row, and a zone that exists but has no colour on the map is a
## hole in it.
##
''')
    for line in re.findall(r'^\t\t"chart": Color\([^)]*\),\n', s, re.M):
        s = s.replace(line, "", 1)
    s = cut(s, '''## The peat bog, which is simply somewhere rather than something the coast and the
## river imply - so unlike everything else here it is a shape rather than a rule.
##
## An ellipse with a wobbling edge and not a rectangle, and that is a lesson the
## map taught rather than the ground. On the ground the boundary dither hides a
## straight edge well enough that nobody notices; seen from above at one pixel per
## two cells, a perfect box is the one thing in the whole world that looks drawn
## by a machine.
const CIENAGA_AT := Vector2i(34, 48)
const CIENAGA_SIZE := Vector2(26.0, 18.0)
const CIENAGA_WOBBLE := 0.22''', '''## The peat bog, which is simply somewhere rather than something the coast and the
## river imply. A rectangle, because it is a place on a map.
const CIENAGA_RECT := Rect2i(8, 30, 52, 36)''')
    s = cut(s, '''		if _in_cienaga(cell):
			return CIENAGA''', '''		if CIENAGA_RECT.has_point(cell):
			return CIENAGA''')
    return cut(s, '''## Whether a cell is inside the bog. Two waves rather than an angle, because an
## `atan2` per cell is a real cost on a map that asks nineteen thousand of them and
## the wobble does not care where it comes from.
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \\
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge


''')


WORLD = world_without_steps(read("scripts/world.gd"))
write("world_v3.gd", WORLD)
WORLD = world_without_music(WORLD)
write("world_v2.gd", WORLD)
write("world_v1.gd", world_before_the_map(WORLD))

for name, text in [("main_v1.gd", read("scripts/main.gd"))]:
    pass
assert "_thought" not in open(os.path.join(OUT, "main_v1.gd")).read()
assert "_map" not in open(os.path.join(OUT, "main_v2.gd")).read()
assert "Campfire" not in open(os.path.join(OUT, "main_v2.gd")).read()
assert "MapScreen" not in open(os.path.join(OUT, "main_v3.gd")).read()
assert "Jukebox" not in open(os.path.join(OUT, "main_v5.gd")).read()
print("  every removal matched")
