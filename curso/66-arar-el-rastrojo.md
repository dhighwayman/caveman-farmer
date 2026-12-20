# 66. Arar el rastrojo

Cuando recoges la hierba queda un rastrojo, un corro bajo de tallos cortados
que vuelve a ser hierba al día siguiente. Hasta ahora la azada no podía con él:
`_sowable` decía que no a cualquier casilla con algo encima, y el rastrojo es
algo. En medio de un prado lleno de hierba eso dejaba el campo lleno de huecos
que no se podían arar.

Ahora la azada abre surco también sobre el rastrojo, el de la hierba y el del
lino, y lo entierra: esa casilla ya no vuelve a dar hierba.

## Qué se puede enterrar

No hace falta una columna nueva en `Harvestable.KINDS`: el rastrojo es lo que
no tiene golpes que dar (`hits` 0) y no corta el paso. El pino al que ya le has
sacado la resina tampoco tiene golpes, pero es sólido, así que no cuenta.
`plough` lo hace desaparecer igual que cuando recoges algo, y la señal
`emptied` hace que `main.gd` lo apunte como desaparecido:

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`** (cambios)

```gdscript
## Whether the hoe turns a kind under: what is left of a plant once it has been
## picked - the bush's and the flax's stubble - which has nothing on it to work
## and nothing that stands in the way. Read off the table, as `reachable` is:
## no hits and not solid. A furrow dug through it takes it for good.
static func ploughed(kind: int) -> bool:
	return KINDS.has(kind) and KINDS[kind]["hits"] == 0 and not blocks(kind)


## Dug under by the hoe: gone, as if it had been picked up, and `emptied` has
## `main.gd` write it down so nothing grows back.
func plough() -> void:
	_become(GONE)

const LIT := Color(1.55, 1.45, 1.10)
```
<!-- /código -->

## La azada

`_sowable` deja pasar el rastrojo. `_till` lo entierra al caer el golpe, y
también en los surcos de al lado si llevas la azada del maestro. Entre que
levantas la azada y que cae, puede amanecer y el rastrojo volver a ser hierba:
por eso, antes de abrir el surco, se pregunta otra vez si la casilla se puede
arar. `_plough_under` borra además la espera de `_regrows`, porque si no la
hierba volvería a salir en mitad del surco:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it. Stubble is not in the way: the hoe digs it under.
func _sowable(cell: Vector2i) -> bool:
	var prop: Harvestable = _streamer.props.get(cell)
	if not World.sowable(cell) or _crops.has(cell) or _fires.has(cell) \
			or (prop and not Harvestable.ploughed(prop.kind)):
		return false
	return not _covered(cell)


## Breaks the ground open, which is the half of farming that is work.
##
## Reached through `E` with the hoe in your hands rather than through a key of its
## own, and that is the same rule the rod and the campfire already follow: with
## nothing to work underfoot, **what you are holding decides what `E` means**. So
## the hoe needed no new key, no new gesture and no new line in the instructions
## beyond its own.
##
## This used to be the first half of sowing, and the two were one action. They are
## separate now because they are separate jobs: you break a field once and sow it
## every season, and an action that did both charged you for the digging every
## time you put a seed in ground you had already dug.
func _till(cell: Vector2i) -> void:
	if _tilled.has(cell) or not _sowable(cell):
		return
	if not _has_energy(TILL_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(TILL_ENERGY)
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	# The stubble may have grown back into a bush while the hoe was up.
	if not _sowable(cell):
		return
	_sound.play(&"sembrar")
	_plough_under(cell)
	_ground.till(cell)
	_tilled[cell] = true
	# The plough opens the furrows either side too, across the way he faces.
	if _bag.masters.has(Toolkit.HOE):
		var ahead := _player.facing_step()
		var across := Vector2i(-ahead.y, ahead.x)
		for side in range(1, (Toolkit.MASTER_FURROW - 1) / 2 + 1):
			for furrow: Vector2i in [cell + across * side, cell - across * side]:
				if not _tilled.has(furrow) and _sowable(furrow):
					_plough_under(furrow)
					_ground.till(furrow)
					_tilled[furrow] = true


## The stubble on a cell the hoe has just opened goes under the furrow, and does
## not grow back: `plough` empties it, which writes it down as gone.
func _plough_under(cell: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(cell)
	if prop and Harvestable.ploughed(prop.kind):
		_regrows.erase(cell)
		prop.plough()
```
<!-- /código -->

## Pruébalo

Recoge una mata de hierba con las manos, coge la azada de la barra y ponte encima del
rastrojo: el botón de acción dice «Arar». Ara, aléjate y vuelve otro día: el
surco sigue allí y no ha vuelto a crecer nada.
