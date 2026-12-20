# 41 - El oso ataca: si te acercas a su guarida va a por ti, el oso pisa el
# suelo (también el de la trampa), y una noche dormida basta para que caiga.

CUTS = {
    "scripts/critter.gd": [
        cut('''signal fled
## It went for you and reached you: only a kind that `charges` does.
signal mauled

''',
            '''signal fled

'''),
        cut('''		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(22.0, 7.0),
		"charges": true, "sheet": preload("res://assets/critter_bear.png")},
}
''',
            '''		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(22.0, 7.0),
		"sheet": preload("res://assets/critter_bear.png")},
}
'''),
        cut('''const FIDGET := Vector2(1.5, 4.0)
## A bear's charge: within `CHARGE` pixels it turns on you and stands a beat
## (`WIND_UP`), which is the warning, then runs at where you were at
## `RUSH` pixels a second, for at most `RUSH_FOR` seconds. The line is fixed
## when it sets off, so stepping aside is how you get out of it; within
## `HIT` of you it has you (`mauled`). Either way it then lumbers off.
const CHARGE := 120.0
const WIND_UP := 0.6
const RUSH := 190.0
const RUSH_FOR := 1.2
const HIT := 22.0

''',
            '''const FIDGET := Vector2(1.5, 4.0)

'''),
        cut('''var _stride := 0.0
## Where a charge is in it: below zero for none, else the seconds since it
## turned on you (the wind-up, then the rush).
var _charge := -1.0

## How many clear rows there are under each row's feet, per sheet: PixelLab
## leaves a margin under some drawings (the bear's is up to nine pixels), and a
## sprite pinned by the bottom of its cell stands that far over its shadow.
static var _feet := {}

''',
            '''var _stride := 0.0

'''),
        cut('''	_sprite.vframes = Player.HEADINGS * 2
	add_child(_sprite)
''',
            '''	_sprite.vframes = Player.HEADINGS * 2
	# Standing on its feet, which are at the bottom of the cell.
	_sprite.offset.y = -_sprite.texture.get_height() / (Player.HEADINGS * 2.0) * 0.5
	add_child(_sprite)
'''),
        cut('''func _process(delta: float) -> void:
	if _charge >= 0.0:
		_charging(delta)
		return
	if _running:
''',
            '''func _process(delta: float) -> void:
	if _running:
'''),
        cut('''		return
	var near: bool = watch and watch.position.distance_to(position) \\
		< (CHARGE if KINDS[kind].get("charges", false) else SCARE)
	if near and KINDS[kind].get("charges", false):
		_charge = 0.0
		_head((watch.position - position).normalized())
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		return
	if near:
		_bolt()
''',
            '''		return
	if watch and watch.position.distance_to(position) < SCARE:
		_bolt()
'''),
        cut('''		_show()


## Turned on you: the beat standing there, then the rush along the line it
## set off on, until it has you, runs out of rush or hits water.
func _charging(delta: float) -> void:
	_charge += delta
	if _charge < WIND_UP:
		return
	var rush := _charge - WIND_UP
	_sprite.frame_coords = Vector2i(int(rush * RUN_FPS) % FRAMES, Player.HEADINGS + _heading)
	_stand()
	var next: Vector2 = position + _away * RUSH * delta
	if watch and next.distance_to(watch.position) < HIT:
		_charge = -1.0
		mauled.emit()
		_bolt()
		return
	if rush >= RUSH_FOR or not World.walkable(Grid.world_to_cell(next)):
		_charge = -1.0
		_bolt()
		return
	position = next

''',
            '''		_show()

'''),
        cut('''		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		_sprite.position.y = 0.0
''',
            '''		_sprite.frame_coords = Vector2i(0, _heading)
		_sprite.position.y = 0.0
'''),
        cut('''	_sprite.frame_coords = Vector2i(0, _heading)
	_stand()
	_sprite.position = Vector2.ZERO
''',
            '''	_sprite.frame_coords = Vector2i(0, _heading)
	_sprite.position = Vector2.ZERO
'''),
        cut('''		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		return
''',
            '''		_sprite.frame_coords = Vector2i(0, _heading)
		return
'''),
        cut('''		Player.HEADINGS + _heading)
	_stand()
	var flight := _flight(bound)
''',
            '''		Player.HEADINGS + _heading)
	var flight := _flight(bound)
'''),
        cut('''	queue_redraw()


## Pins the sprite by its feet: the bottom of its cell, less the clear rows
## under this row's drawing.
func _stand() -> void:
	pin(_sprite, kind)


## The same for any sprite showing a kind's sheet - the bear in a trap too.
static func pin(sprite: Sprite2D, of: int) -> void:
	var rows := Player.HEADINGS * 2
	var height := sprite.texture.get_height() / rows
	if not _feet.has(of):
		var sheet := sprite.texture.get_image()
		var gaps := []
		for row in rows:
			var used := sheet.get_region(Rect2i(0, row * height, sheet.get_width(), height)) \\
				.get_used_rect()
			gaps.append(height - used.end.y if used.has_area() else 0)
		_feet[of] = gaps
	sprite.offset.y = -height * 0.5 + _feet[of][sprite.frame_coords.y]

''',
            '''	queue_redraw()

'''),
    ],
    "scripts/bear.gd": [
        cut('''const AT_DEN := 2
## What it costs you to be caught by it (`Critter.mauled`), in energy, and
## how far it throws you.
const MAUL := 25
const THROWN := 24.0
## What it gives Dako's smokehouse, and you.
''',
            '''const AT_DEN := 2
## What it gives Dako's smokehouse, and you.
'''),
    ],
    "scripts/main.gd": [
        cut('''		_bear_shy = _clock.now() + Bear.SHY)
	_beast.mauled.connect(_mauled)
	_entities.add_child(_beast)
	_stand_in_front()


## The bear has you: a blow that costs `Bear.MAUL` energy and throws you back
## the way it came, as far as there is ground to land on.
func _mauled() -> void:
	if not is_instance_valid(_beast):
		return
	var away := (_player.position - _beast.position).normalized()
	_spend(mini(Bear.MAUL, _energy))
	_hud.deny_energy()
	_sound.play(&"golpe")
	_player.move_and_collide(away * Bear.THROWN)
	var flash := _player.create_tween()
	flash.tween_property(_player, "modulate", Color.WHITE, 0.4).from(Color(2.2, 0.6, 0.5))
	_says.say([["¡Ay! Menudo zarpazo. Mejor no acercarme a su guarida mientras él esté dentro.",
		&"energy"]])

''',
            '''		_bear_shy = _clock.now() + Bear.SHY)
	_entities.add_child(_beast)
	_stand_in_front()

'''),
        cut('''## On every moment of the day: a trap set long enough ago, with nobody near
## it, has the bear in it. A night slept counts as long enough whenever the
## trap went down: waking to find it still empty would say the night had not
## passed.
func _spring_trap() -> void:
	if _bear.get("stage", -1) != Bear.TRAPPED:
		return
	var waited: float = _clock.now() - _bear["set"]
	var slept := int(_clock.now() / Clock.DAY) > int(_bear["set"] / Clock.DAY)
	if waited < Bear.SETTLE and not slept:
		return
''',
            '''## On every moment of the day: a trap set long enough ago, with nobody near
## it, has the bear in it.
func _spring_trap() -> void:
	if _bear.get("stage", -1) != Bear.TRAPPED or _clock.now() - _bear["set"] < Bear.SETTLE:
		return
'''),
    ],
    "scripts/work.gd": [
        cut('''		_bear.frame_coords = Vector2i(0, Player.SOUTH)
		Critter.pin(_bear, Critter.BEAR)
		add_child(_bear)
''',
            '''		_bear.frame_coords = Vector2i(0, Player.SOUTH)
		_bear.offset.y = -_bear.texture.get_height() / (Player.HEADINGS * 2.0) * 0.5
		add_child(_bear)
'''),
        cut('''			Player.SOUTH_EAST][randi() % 3])
		Critter.pin(_bear, Critter.BEAR)

''',
            '''			Player.SOUTH_EAST][randi() % 3])

'''),
    ],
}
