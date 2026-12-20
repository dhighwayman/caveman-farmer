# 56 - Vallas a mano: una valla se pone de través o de arriba abajo, en
# cualquiera de los cuatro lados de su casilla, como la gires (`rotate`, R, o la
# rueda), y no según sus vecinas; lo que llevas en las
# manos se ve donde iría, en verde o en rojo, bajo el ratón o delante de ti; y
# con el botón derecho se pone donde pinchas, andando hasta allí si hace falta.

CUTS = {
    "scripts/work.gd": [
        cut('''const STANDS := Vector2(0.0, 12.0)
const FOOT := Rect2(-14.0, -8.0, 28.0, 10.0)
## A fence running up the screen stands along its cell's east or west edge,
## its foot at the bottom of it and the box it stops along the whole edge.
const UP_STANDS := Vector2(12.0, 14.0)
const UP_FOOT := Rect2(-4.0, -30.0, 8.0, 32.0)
''', '''const STANDS := Vector2(0.0, 12.0)
const FOOT := Rect2(-14.0, -8.0, 28.0, 10.0)
'''),
        cut('''			_sprite.region_rect = _region()

## For a fence: whether it stands on the far side of its cell - the north edge
## if it runs across, the west one if it runs up - rather than the near one.
var flip := false
''', '''			_sprite.region_rect = _region()
'''),
        drop("func stands", "func _up"),
        cut('''		body.add_child(Grid.box(UP_FOOT if _up() else FOOT))''', '''		body.add_child(Grid.box(FOOT))'''),
        cut('''	var row: int = KINDS[kind]["row"] + (1 if _up() else 0)''',
            '''	var row: int = KINDS[kind]["row"] + (0 if across else 1)'''),
        cut('''## there), and `row` its picture. A fence has two: across, and running up the
## screen (`across`), and stands on any of its cell's four sides (`flip` is the
## far one: north, or west), chosen by whoever sets it down - turned in the
## hands with `rotate` or the wheel, and shown where it would go by its shadow
## (`ghost`).

''', '''## there), and `row` its picture. A fence has two: across, and running up the
## screen, chosen by its neighbours (`across`), so a line of them is a line.

'''),
        cut('''var cell := Vector2i.ZERO
## A shadow of one, where the one in your hands would go: drawn, see-through,
## and stopping nobody.
var ghost := false
## For a fence: whether it runs across the screen (the default) or up it.
''', '''var cell := Vector2i.ZERO
## For a fence: whether it runs across the screen (the default) or up it.
'''),
        cut('''		caught = caught
	if KINDS[kind]["solid"] and not ghost:
		var body := StaticBody2D.new()
''', '''		caught = caught
	if KINDS[kind]["solid"]:
		var body := StaticBody2D.new()
'''),
        cut('''		Critter.pin(_bear, Critter.BEAR)


## A shadow marks the cell it would take, under the work: tinted with the
## rest of it, green or red, so where it goes reads on any ground.
func _draw() -> void:
	if ghost:
		draw_rect(Rect2(-Grid.TILE_SIZE * 0.5 - stands(), Grid.TILE_SIZE),
			Color(1.0, 1.0, 1.0, 0.45))

''', '''		Critter.pin(_bear, Critter.BEAR)

'''),
    ],
    "scripts/player.gd": [
        cut('''
## Whether he is still on a click's way somewhere.
func following() -> bool:
	return not _route.is_empty()


## Drops the points of the route he has reached; whether any are left to go to.
''', '''
## Drops the points of the route he has reached; whether any are left to go to.
'''),
    ],
    "scripts/instructions.gd": [
        cut('''	["I", "Abrir el inventario: personaje, mochila y semillas"],
	["R / rueda", "Girar la valla que llevas en las manos"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
''', '''	["I", "Abrir el inventario: personaje, mochila y semillas"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
'''),
    ],
    "scripts/main.gd": [
        cut('''var _placed := {}  # Vector2i -> Work
## The work in your hands, drawn where it would go (`_show_ghost`), and which
## side of its cell a fence would stand on - south, east, north, west - turned
## with `rotate` or the wheel.
var _ghost: Work = null
var _fence_side := 0
## Whether that is where the pointer is (the mouse moved last) or the cell he
## faces (a key was pressed last): the shadow follows whichever you are using.
var _aim_mouse := false
## A cell clicked too far off to reach with the work in your hands: it goes
## down there once he has walked beside it (`NOWHERE` for none).
var _set_at := NOWHERE
## Dako's bear hunt (`Bear`): `stage`, `den`, `trail`, and `set`, the clock time
''', '''var _placed := {}  # Vector2i -> Work
## Dako's bear hunt (`Bear`): `stage`, `den`, `trail`, and `set`, the clock time
'''),
        cut('''	Cursor.point(_pointer())
	_show_ghost()
	# A work clicked down out of reach: set down once he is beside it, or
	# forgotten if he went elsewhere.
	if _set_at != NOWHERE and not _player.following() and _free():
		var at := _set_at
		_set_at = NOWHERE
		if _beside(at) and _can_set(at):
			_set_down(at)
	if _indoors:
''', '''	Cursor.point(_pointer())
	if _indoors:
'''),
        cut('''		return
	if event is InputEventMouseMotion:
		_aim_mouse = true
	elif event is InputEventKey and event.pressed and not event.is_action("rotate"):
		_aim_mouse = false
	# A fence in your hands turns, with its key or the wheel.
	var wheel: bool = event is InputEventMouseButton and event.pressed \\
		and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	if (event.is_action_pressed("rotate") or wheel) and _bag.held == Bag.WORK \\
			and _bag.placing == Work.FENCE:
		var back: bool = event is InputEventMouseButton \\
			and event.button_index == MOUSE_BUTTON_WHEEL_UP
		_fence_side = posmod(_fence_side + (-1 if back else 1), 4)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed \\
''', '''		return
	if event is InputEventMouseButton and event.pressed \\
'''),
        cut('''	if not _free():
		return
	# A work in your hands goes where you click, if it can: walked to first
	# when it is out of reach.
	var cell := Grid.world_to_cell(point)
	if acts and not _indoors and _can_set(cell):
		_set_from_afar(cell)
		return
''', '''	if not _free():
		return
'''),
        cut('''	# A work in your hands goes down on the cell you face.
	if _can_set(ahead):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
''', '''	# A work in your hands goes down on the cell you face.
	if _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(ahead) \\
			and (_bag.placing != Work.TRAP or _at_den(ahead)):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
'''),
        cut('''
## Whether the work in your hands can go down on `cell`: open ground, and for
## the trap, the den.
func _can_set(cell: Vector2i) -> bool:
	return _bag.held == Bag.WORK and _bag.works.has(_bag.placing) and _open_ground(cell) \\
		and (_bag.placing != Work.TRAP or _at_den(cell))


## Whether `cell` is one of the eight round him: near enough to set a work on.
func _beside(cell: Vector2i) -> bool:
	var off := cell - _player_cell()
	return off != Vector2i.ZERO and absi(off.x) <= 1 and absi(off.y) <= 1


## A click with a work in your hands: down there now if it is beside him,
## otherwise he walks to the nearest open cell beside it and `_process` sets it
## down when he gets there (`_set_at`).
func _set_from_afar(cell: Vector2i) -> void:
	if _beside(cell):
		_player.halt()
		_set_down(cell)
		return
	var best := NOWHERE
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var spot := cell + Vector2i(dx, dy)
			if spot == cell or not _walkable(spot) or _blocked(spot):
				continue
			if best == NOWHERE or Vector2(spot - _player_cell()).length() \\
					< Vector2(best - _player_cell()).length():
				best = spot
	if best == NOWHERE:
		return
	_player.follow(_way_to(Grid.cell_to_world(best)))
	_set_at = cell


## Where the work in your hands would go: under the pointer if the mouse moved
## last, else the cell he faces, which is where the key puts it.
func _aim_cell() -> Vector2i:
	if _aim_mouse:
		return Grid.world_to_cell(get_global_mouse_position())
	return _player_cell() + _player.facing_step()


## How the shadow of the work in your hands is tinted: where it would go down,
## and where it would not.
const GHOST_OK := Color(0.55, 1.00, 0.50, 0.75)
const GHOST_NO := Color(1.00, 0.30, 0.25, 0.75)


## The work in your hands, see-through, where it would go: green where it can,
## red where it cannot, a fence turned the way it would stand.
func _show_ghost() -> void:
	if _indoors or _bag.held != Bag.WORK or not _bag.works.has(_bag.placing):
		if _ghost:
			_ghost.visible = false
		return
	if not _ghost or _ghost.kind != _bag.placing:
		if _ghost:
			_ghost.queue_free()
		_ghost = Work.new()
		_ghost.kind = _bag.placing
		_ghost.ghost = true
		_entities.add_child(_ghost)
		_stand_in_front()
	var cell := _aim_cell()
	_ghost.visible = true
	_ghost.across = _fence_side % 2 == 0
	_ghost.flip = _fence_side >= 2
	_ghost.position = Grid.cell_to_world(cell) + _ghost.stands()
	_ghost.modulate = GHOST_OK if _can_set(cell) else GHOST_NO


## Sets the work in your hands down on `cell`: the same crouch as a seed or a
''', '''
## Sets the work in your hands down on `cell`: the same crouch as a seed or a
'''),
        cut('''	_bag.set_down(kind)
	_place_work(kind, cell, _fence_side % 2 == 0, _fence_side >= 2)
	if kind == Work.TRAP:
''', '''	_bag.set_down(kind)
	_place_work(kind, cell)
	if kind == Work.TRAP:
'''),
        cut('''
## A work standing on a cell, a fence on whichever side of it it was turned to.
## Shared by setting one down and by loading a game.
func _place_work(kind: int, cell: Vector2i, across := true, flip := false) -> Work:
	var work := Work.new()
''', '''
## A work standing on a cell. Shared by setting one down and by loading a game.
func _place_work(kind: int, cell: Vector2i) -> Work:
	var work := Work.new()
'''),
        cut('''	work.cell = cell
	work.across = across
	work.flip = flip
	work.position = Grid.cell_to_world(cell) + work.stands()
''', '''	work.cell = cell
	work.position = Grid.cell_to_world(cell) + Work.STANDS
'''),
        cut('''	_ground.cover([cell])
	return work
''', '''	_ground.cover([cell])
	_join_fences(cell)
	return work
'''),
        cut('''	work.queue_free()
	_sound.play(&"recoger")
	_refresh_craft()


## What a work does: a sign says where you are and which way home is; a bench
''', '''	work.queue_free()
	_join_fences(cell)
	_sound.play(&"recoger")
	_refresh_craft()


## A fence runs up the screen when it has a fence above or below it and none
## either side; otherwise across. Asked of it and of its four neighbours,
## whenever one goes up or comes down.
func _join_fences(cell: Vector2i) -> void:
	for at: Vector2i in [cell] + World.SIDES.map(func(side: Vector2i) -> Vector2i: return cell + side):
		var fence: Work = _placed.get(at)
		if not fence or fence.kind != Work.FENCE:
			continue
		var fenced := func(side: Vector2i) -> bool:
			var other: Work = _placed.get(at + side)
			return other != null and other.kind == Work.FENCE
		fence.across = not ((fenced.call(Vector2i.UP) or fenced.call(Vector2i.DOWN))
			and not (fenced.call(Vector2i.LEFT) or fenced.call(Vector2i.RIGHT)))


## What a work does: a sign says where you are and which way home is; a bench
'''),
        cut('''		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
			return out, {}),
''', '''		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = _placed[cell].kind
			return out, {}),
'''),
        cut('''	var placed: Dictionary = data.get("placed", {})
	# A work is `[kind, across, flip]`; games saved before fences were turned by
	# hand kept only the kind, and before they had four sides, not the flip.
	for cell: Vector2i in placed:
		var work: Variant = placed[cell]
		if work is Array:
			_place_work(work[0], cell, work[1], work.size() > 2 and work[2])
		else:
			_place_work(work, cell)
	# Games saved before Dako's bear have never heard of it.
''', '''	var placed: Dictionary = data.get("placed", {})
	for cell: Vector2i in placed:
		_place_work(placed[cell], cell)
	# Games saved before Dako's bear have never heard of it.
'''),
    ],
}
