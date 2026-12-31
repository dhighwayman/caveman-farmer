class_name NightLight
extends PointLight2D

## Light that only shows in the dark: a fire's pool of it, and the faint aura
## round him so the ground at his feet is never quite black.
##
## A real `PointLight2D` rather than a circle drawn over the ground, because the
## night is the `Clock`'s `CanvasModulate` multiplying everything down, and only a
## light gets the colour back - a circle drawn on top would just be a brown
## smear on a dark screen. Its strength follows how dark the tint is
## (`darkness`), so it is nothing at noon and all of itself at midnight, and it
## needs no telling when night falls.

## How bright the tint has to be for there to be no light at all, and how much
## darker it has to get for the light to be full. Read off `Clock.PHASES`:
## sunset is still day, dusk is most of the way, night is all of it.
const DAY_ABOVE := 0.8
const NIGHT_SPAN := 0.4

## How much it trembles, for a fire: a fraction of its strength, at this pace.
const FLICKER_PACE := 9.0

var strength := 1.0
var flicker := 0.0
var _time := 0.0


## A fire's light: warm and wide, and it trembles.
static func fire() -> NightLight:
	return _made(120.0, Color(1.00, 0.62, 0.30), 0.8, 0.06)


## The aura round him: smaller, paler and steady - enough to see his feet by,
## nothing like a fire.
static func aura() -> NightLight:
	return _made(72.0, Color(0.95, 0.85, 0.70), 0.45, 0.0)


## A light to see by where it is always dark - a cave's: as strong as a
## fire's, barely trembling, `reach` round.
static func lamp(reach: float, colour: Color) -> NightLight:
	return _made(reach, colour, 1.0, 0.02)


static func _made(reach: float, colour: Color, strength: float, flicker: float) -> NightLight:
	var light := NightLight.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.4, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = int(reach * 2.0)
	texture.height = int(reach * 2.0)
	light.texture = texture
	light.color = colour
	light.strength = strength
	light.flicker = flicker
	light.energy = 0.0
	return light


## How dark it is now, from nothing to full night.
static func darkness() -> float:
	return clampf((DAY_ABOVE - Clock.tint.get_luminance()) / NIGHT_SPAN, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	var tremble := 1.0 + flicker * (sin(_time * FLICKER_PACE) + sin(_time * FLICKER_PACE * 1.7)) * 0.5
	energy = strength * darkness() * tremble
