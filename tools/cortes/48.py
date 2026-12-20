# 48 - Marcos de piedra: paneles y botones son marcos de PixelLab, en el tema
# (que es un asset y viaja entero); y la mochila del inventario, a dos columnas,
# para que quepa en la pantalla.

# 48 - Una interfaz más callada: el HUD solo cuenta lo que llevas (y la línea de
# semillas solo si tienes), con lo que ocupa menos; y un clic para andar deja un
# anillo en el suelo donde pinchaste.

CUTS = {
    "scenes/craft_menu.tscn": [
        cut('''[node name="Counters" type="GridContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/h_separation = 12
theme_override_constants/v_separation = 3
columns = 2
''', '''[node name="Counters" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 3
'''),
    ],
    "scripts/click_mark.gd": [
        gone(),
    ],
    "scripts/main.gd": [
        cut("\t# The count that says the part is full: the last of those sharing it that\n\t# he carries, the one showing the part's load - not one at nought, which\n\t# the HUD does not show.\n\tvar held := _bag.sharing(resource).filter(func(other: StringName) -> bool:\n\t\treturn _bag.carried[other] > 0)\n\t_hud.deny_bag(held[-1] if not held.is_empty() else resource)",
            '\t# The count that says the part is full: the last of those sharing it.\n\t_hud.deny_bag(_bag.sharing(resource)[-1])'),
        cut('''	_player.follow(_way_to(point))
	# Where it sent him, on the floor under everyone (just before `Entities`,
	# after the rooms, so it shows indoors too).
	var mark := ClickMark.new()
	mark.position = point
	add_child(mark)
	move_child(mark, _entities.get_index())
''', '''	_player.follow(_way_to(point))
'''),
        cut('''## and after the last of them, how full the part is: "6", then "2 = 8/10".
##
## Nothing is said of what he is not carrying - an empty string, and the HUD
## hides that counter - so the corner is as small as the bag is light; the part's
## load goes after the last member he does carry, alone it is just "6/10".
func _show_stock(resource: StringName) -> void:
	var sharing := _bag.sharing(resource)
	var held := sharing.filter(func(other: StringName) -> bool:
		return _bag.carried[other] > 0)
	for other: StringName in sharing:
		var bag := ""
		if _bag.carried[other] > 0:
			bag = str(_bag.carried[other])
			if other == held[-1]:
				bag = "%d/%d" % [_bag.carried[other], Bag.CARRY] if held.size() == 1 \\
					else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
''', '''## and after the last of them, how full the part is: "6", then "2 = 8/10".
func _show_stock(resource: StringName) -> void:
	var sharing := _bag.sharing(resource)
	for other: StringName in sharing:
		var bag := "%d/%d" % [_bag.carried[other], Bag.CARRY]
		if sharing.size() > 1:
			bag = str(_bag.carried[other]) if other != sharing[-1] \\
				else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
'''),
    ],
    "scripts/hud.gd": [
        lines('## How long a counter hidden for being empty stays up when a refusal is about',
              '## it: long enough to read "0" once the flash has gone.',
              'const BARE_FOR := 1.5',
              '## Material -> how many times its empty counter was put up for a refusal',
              '## (`_flash_bag`): only the latest may take it down again.',
              'var _bared := {}'),
        drop("func _flash_bag"),
        cut('''		_sound.play(&"negar")
	_flash_bag(resource, SHORT)
''', '''		_sound.play(&"negar")
	_flash(_bag[resource], SHORT)
'''),
        cut('''	_flash_bag(resource, MISS)
''', '''	_flash(_bag[resource], MISS)
'''),
        cut('''		if missing.has(resource):
			_flash_bag(resource, SHORT)
			_flash(_stored[resource], SHORT)
		elif missing.is_empty():
			_flash(_bag[resource], SHORT)
			_flash(_stored[resource], SHORT)
''', '''		if missing.is_empty() or missing.has(resource):
			_flash(_bag[resource], SHORT)
			_flash(_stored[resource], SHORT)
'''),
        lines('## Materials with a store built for them (`show_stores`).', 'var _open := {}'),
        cut('''	_build_spot()
	# Empty-handed until `main.gd` says otherwise: a new game never shows the
	# scene's placeholder counts.
	for resource: StringName in _bag:
		_bag[resource].text = ""
		_bag[resource].get_parent().hide()
''', '''	_build_spot()
'''),
        cut('''## Each flashes only when it changed, so putting wood in the store lights both.
## A counter with nothing to say is hidden - "" in the bag, 0 in a store - so
## the corner is only as wide as what you have.
''', '''## Each flashes only when it changed, so putting wood in the store lights both.
'''),
        cut('''## row, the ones with something in it, and the row only once one has.
func show_stores(open: Dictionary) -> void:
	_open = open
	_show_kept()
''', '''## row, and the row only once there is one.
func show_stores(open: Dictionary) -> void:
	for resource: StringName in _stored:
		_stored[resource].get_parent().visible = open.has(resource)
	_stores.visible = not open.is_empty()
'''),
        drop("func _show_kept"),
        lines('	_bag[resource].get_parent().visible = bag != ""', '	_show_kept()'),
        lines('	# No seed, no line: the empty slot already says so.',
              '	_seed.visible = sowing != Crop.NONE'),
    ],
    "scenes/hud.tscn": [
        cut('''[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(120, 30)''', '''[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 30)'''),
    ],
}
