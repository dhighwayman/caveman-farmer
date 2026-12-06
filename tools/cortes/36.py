# 36 - El mamut de Tarsa: diez huesos repartidos por el mundo y una estatua en
# la plaza que se levanta con ellos.

CUTS = {
    "scripts/statue.gd": [gone()],
    "scripts/main.gd": [
        drop("var _statue", "var _plinth", "var _bones",
             "func _statue_due", "func _gathering_bones", "func _propose_statue",
             "func _show_statue", "func _bone_at_hand", "func _pick_bone",
             "func _give_bones", "func _statue_mission"),
        cut('''
# --------------------------------------------------------------------------
# Tarsa's mammoth
# --------------------------------------------------------------------------
'''),
        cut('''	# Tarsa and her mammoth, once she has her stoneyard.
	if who == Folk.MASON and person != _village.host and _statue_due() \\
			and _propose_statue(person):
		return
'''),
        cut('''	var bone := _bone_at_hand()
	if bone != Errand.NOWHERE:
		return ["Recoger hueso", _pick_bone.bind(bone)]
	if _plinth and _statue["carried"] > 0 \\
			and _plinth.position.distance_to(_player.position) < Statue.REACH:
		return ["Poner huesos", _give_bones]
'''),
        cut('''	return _plinth != null and Statue.blocks(cell)''', '''	return false'''),
        cut('''	if _plinth and Statue.blocks(cell):
		return false
'''),
        cut('''	if _plinth:
		_plinth.ask(not _building
			and _plinth.position.distance_to(_player.position) < Statue.ASKS)
'''),
        cut(''' \\
		+ ([Statue.MISSION] if _gathering_bones() else [])'''),
        cut('''	if _gathering_bones():
		out.append(_statue_mission(follow == Statue.MISSION))
'''),
        lines('		"statue": _statue,'),
        cut('''	_statue = data.get("statue", {})
	_show_statue()
'''),
    ],
}
