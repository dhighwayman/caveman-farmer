class_name Bear
extends Node2D

## Dako's bear: a trail of prints somewhere out in the world, and at its end
## the den, where the bear is.
##
## Not a row in a table, because there is one of it and it happens once: Dako,
## settled in his smokehouse once Ruma has his workshop, tells you he has seen
## bear tracks and that Ruma can make a trap. Where is random, like an errand's
## find (`Errand.spot`): a `den` in the woods or the heights, far from the
## village, and a `trail` walking away from it, `TRAIL` cells long. The map
## points at the den, where the trap goes, and the prints lead there from
## wherever you meet them. Set the trap there (`Work.TRAP`, which goes down
## nowhere else) and come back later.
##
## This node is the trail: paw prints pressed into the ground, drawn - like
## everyone's footprints (`Tracks`) - rather than pictures, and unlike theirs
## they do not fade, because they are the bear's way home. A child of the
## ground, so they lie under everything. The bear itself is a `Critter`
## (`Critter.BEAR`) standing at the den, which lumbers off when you come near
## and is back later.

## How it goes, saved in `main.gd`'s `_bear["stage"]`: asked to look for it,
## the trap set, the bear in it, and handed over to Dako.
const HUNTING := 0
const TRAPPED := 1
const CAUGHT := 2
const DONE := 3

## Where a den can be, how far from the village, and how long its trail is.
const ZONES := [World.BOSQUE, World.CUMBRES]
const FAR := 45
const TRAIL := 18
## How long a set trap takes to catch it - half a day, and not while you watch:
## you must be `AWAY` cells from the den.
const SETTLE := Clock.DAY * 0.5
const AWAY := 14
## How long it keeps away from its den after running off, in game seconds.
const SHY := Clock.DAY * 0.25
## How close to the den the trap has to go down, in cells.
const AT_DEN := 2
## What it costs you to be caught by it (`Critter.mauled`), in energy, and
## how far it throws you.
const MAUL := 25
const THROWN := 24.0
## What it gives Dako's smokehouse, and you.
const MEAT := 12
## A mission's id for the hunt: past every errand's.
const MISSION := 200

## A print: a pad and four toes, dark, pressed in along the way it walked.
const INK := Color(0.16, 0.10, 0.05, 0.55)
const PAD := 3.0
const TOE := 1.2
const STANCE := 6.0

var trail: Array = []


## Somewhere for the bear: its den and the trail away from it, far end first.
## Empty if nowhere fits.
static func plan(rng: RandomNumberGenerator) -> Dictionary:
	for attempt in 40:
		var den := _den(rng)
		if den == Errand.NOWHERE:
			return {}
		var cells := [den]
		var way := Vector2.from_angle(rng.randf() * TAU)
		while cells.size() < TRAIL:
			way = way.rotated(rng.randf_range(-0.6, 0.6))
			var next: Vector2i = cells[-1] + Vector2i(roundi(way.x), roundi(way.y))
			if next == cells[-1] or not World.walkable(next) \
					or World.prop_at(next) != Harvestable.GONE or next in cells:
				break
			cells.append(next)
		if cells.size() == TRAIL:
			cells.reverse()
			return {"stage": HUNTING, "den": den, "trail": cells}
	return {}


static func _den(rng: RandomNumberGenerator) -> Vector2i:
	for i in Errand.TRIES:
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() < FAR or not World.zone_at(cell) in ZONES:
			continue
		if World.walkable(cell) and World.prop_at(cell) == Harvestable.GONE \
				and not World.on_road(cell):
			return cell
	return Errand.NOWHERE


func _draw() -> void:
	for i in trail.size() - 1:
		var from := Grid.cell_to_world(trail[i])
		var to := Grid.cell_to_world(trail[i + 1])
		var way := (to - from).normalized()
		# Two prints a cell, left and right of the way it went.
		for step in 2:
			var side := 1.0 if step == 0 else -1.0
			var at := from.lerp(to, 0.25 + 0.5 * step) + way.orthogonal() * STANCE * side
			_paw(at.round(), way)


func _paw(at: Vector2, way: Vector2) -> void:
	draw_circle(at, PAD, INK)
	for toe in 4:
		var spread := (toe - 1.5) * 0.45
		draw_circle(at + (way.rotated(spread) * (PAD + 2.0)).round(), TOE, INK)
