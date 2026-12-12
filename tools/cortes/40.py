# 40 - La presa: lo que cazas con la lanza se queda en el suelo, y hay que ir a
# por ello y recogerlo con la tecla de acción para llevarte su carne.

CUTS = {
    "scripts/critter.gd": [
        cut('''## Struck by a spear thrown from `from`: a flash, a toss up and over away from
## the blow, a thud onto its side in a puff of dust, and there it lies until you
## come and pick it up (`taken`) - or, left long enough (`ROTS`), it sinks out
## of sight on its own. Its cell stays empty for as long as a frightened one's
## would (`fled`), so the next is not there the moment you look back.
''',
            '''## Struck by a spear thrown from `from`: a flash, a toss up and over away from
## the blow, a thud onto its side in a puff of dust, a moment lying there, and it
## sinks out of sight. Its cell stays empty for as long as a frightened one's
## would (`fled`), so the next is not there the moment you look back.
'''),
        cut('''## animal deciding to lie down: what says *struck* is the flash and being
## knocked off its feet, and what says *dead* is the stillness after. It used to
## sink away by itself a moment later, too, with the meat already in the bag;
## walking over to it is what makes it something you caught.
func hunted(from := Vector2.INF) -> void:
''',
            '''## animal deciding to lie down: what says *struck* is the flash and being
## knocked off its feet, and what says *dead* is the stillness before it goes.
func hunted(from := Vector2.INF) -> void:
'''),
        cut('''	fall.tween_callback(_thud)
	fall.tween_callback(func() -> void: dead = true)
	fall.tween_interval(ROTS)
	fall.tween_callback(taken)


## Picked up, or left too long: it sinks out of sight and is gone.
func taken() -> void:
	if _going:
		return
	_going = true
	dead = false
	var sink := create_tween()
	sink.tween_property(_sprite, "modulate:a", 0.0, SINK)
	sink.parallel().tween_property(_sprite, "position:y", 3.0, SINK)
	await sink.finished
	queue_free()
''',
            '''	fall.tween_callback(_thud)
	fall.tween_interval(LIE)
	fall.tween_property(_sprite, "modulate:a", 0.0, SINK)
	fall.parallel().tween_property(_sprite, "position:y", 3.0, SINK)
	await fall.finished
	queue_free()
'''),
        cut('''
## Down and lying there, waiting to be picked up.
var dead := false
var _going := false

## How it goes down: how long the flash takes to fade, how far it is knocked and
## how high it is tossed, how long that takes, how long it lies before it goes
## by itself (a few minutes: long enough to walk to, short enough that the
## world is not strewn with them) and how long it takes to sink away; and the
## dust it raises landing.
const STRUCK := 0.25
''',
            '''
## How it goes down: how long the flash takes to fade, how far it is knocked and
## how high it is tossed, how long that takes, how long it lies still and how
## long it takes to sink away; and the dust it raises landing.
const STRUCK := 0.25
'''),
        cut('''const TUMBLE := 0.32
const ROTS := 180.0
const SINK := 0.6
''',
            '''const TUMBLE := 0.32
const LIE := 0.9
const SINK := 0.6
'''),
    ],
    "scripts/main.gd": [
        cut('''var _bones := {}  # Vector2i -> Sprite2D
## The animals you have speared and not yet picked up, lying where they fell.
## Not saved: they go of themselves before long anyway (`Critter.ROTS`).
var _carcasses: Array[Critter] = []
## The blocks of the map you have seen, one byte each (`Chart.FOG`); saved.
''',
            '''var _bones := {}  # Vector2i -> Sprite2D
## The blocks of the map you have seen, one byte each (`Chart.FOG`); saved.
'''),
        cut('''		return ["Poner huesos", _give_bones]
	var body := _carcass_at_hand()
	if body:
		return ["Recoger carne", _pick_meat.bind(body)]
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
''',
            '''		return ["Poner huesos", _give_bones]
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
'''),
        cut('''## spear flies to where it was (`Handover`, the same arc a gift takes). It wears
## with every throw, landed or not. A hit leaves the animal lying where it fell
## (`_carcasses`), for you to go and pick up (`_pick_meat`), and a miss only
## flashes the meat counter: the animal was already watching you, and runs or
''',
            '''## spear flies to where it was (`Handover`, the same arc a gift takes). It wears
## with every throw, landed or not. A hit gives its meat - asked of the bag
## before anything is spent, like every other gathering - and a miss only
## flashes the meat counter: the animal was already watching you, and runs or
'''),
        cut('''func _hunt(prey: Critter) -> void:
	if not _has_energy(THROW_ENERGY):
		return
''',
            '''func _hunt(prey: Critter) -> void:
	if _full(&"meat") or not _has_energy(THROW_ENERGY):
		return
'''),
        cut('''		_sound.play(&"golpe")
		prey.hunted(_player.position)
		_carcasses.append(prey)
	else:
		_hud.deny_catch(&"meat")


## The animal you felled that is lying nearest, within reach, or nobody. The
## ones gone of themselves (`Critter.ROTS`) are let go of here.
func _carcass_at_hand() -> Critter:
	_carcasses.assign(_carcasses.filter(is_instance_valid))
	for body: Critter in _carcasses:
		if body.dead and body.position.distance_to(_player.position) < Errand.REACH:
			return body
	return null


## Picks up what you hunted: he bends for it, it goes, and its meat flies up into
## his hands - asked of the bag first, like everything else you gather, so a full
## bag of meat leaves it lying there for when you have room.
func _pick_meat(body: Critter) -> void:
	_player.face(body.position - _player.position)
	if _full(&"meat") or not _player.act(Player.PICK):
		return
	await _player.action_hit
	if not is_instance_valid(body) or not body.dead:
		return
	_carcasses.erase(body)
	body.taken()
	_sound.play(&"recoger")
	Handover.throw(_entities, Handover.ICONS[&"meat"], body.position, _player.position)
	_on_gathered(&"meat", Critter.KINDS[body.kind]["meat"])

''',
            '''		_sound.play(&"golpe")
		var meat: int = Critter.KINDS[prey.kind]["meat"]
		prey.hunted(_player.position)
		_on_gathered(&"meat", meat)
	else:
		_hud.deny_catch(&"meat")

'''),
    ],
}
