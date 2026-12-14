# 46. El puntero

El juego se maneja con el teclado, pero el ratón sigue ahí: en el menú, en las
partidas guardadas, en el inventario. Y su flecha es lo único de la pantalla
que no es del juego. En esta lección el puntero pasa a ser **la lanza** de los
pictogramas (`glyphs.png`, de PixelLab), girada para que la punta de pedernal
apunte arriba a la izquierda, como cualquier puntero.

## Un puntero que se escala

`Input.set_custom_mouse_cursor` pone una imagen como puntero. Pero el puntero se
dibuja en píxeles de la **pantalla**, no del juego: el juego se pinta a 960x540
y se amplía a la ventana, y el puntero no. Así que `Cursor` lo amplía él mismo,
por un factor entero (para que los píxeles sigan siendo cuadrados), y otra vez
cada vez que la ventana cambia de tamaño (`size_changed` de la raíz).

Usa la mitad del factor del juego: a escala completa la lanza mediría una
veinteava parte de la pantalla, mucho más que cualquier puntero.

El punto que hace clic es la punta: el primer píxel opaco empezando por la
esquina de arriba a la izquierda (`_tip`).

<!-- código: scripts/cursor.gd -->
**`scripts/cursor.gd`**

```gdscript
class_name Cursor
extends RefCounted

## The mouse pointer: the spear's pictogram (`Bubble.GLYPHS`), turned to point up
## and to the left like any pointer, its flint tip the hot spot. PixelLab's art
## rather than the system's arrow, which is the one thing on screen that would
## otherwise not belong to the game.
##
## A custom cursor is drawn in the screen's pixels, not the game's: the viewport
## is scaled up to the window but the cursor is not. So it is blown up here by
## half the same factor, and again whenever the window changes size. Half,
## because at the game's own scale the spear is a twentieth of the screen high,
## far bigger than any pointer; a whole factor still, so its pixels stay square.

## The window height the game is drawn for, as in project.godot.
const HEIGHT := 540.0
## The most a cursor image may measure, Godot's limit.
const LARGEST := 256


## Puts it on, for good: a cursor outlives the scene that set it.
static func wear(tree: SceneTree) -> void:
	_fit()
	if not tree.root.size_changed.is_connected(_fit):
		tree.root.size_changed.connect(_fit)


static func _fit() -> void:
	var sheet: Image = load("res://assets/ui/glyphs.png").get_image()
	var at := Vector2i(Bubble.GLYPHS.find(&"spear") * int(Bubble.GLYPH.x), 0)
	var spear := sheet.get_region(Rect2i(at, Vector2i(Bubble.GLYPH)))
	spear = spear.get_region(spear.get_used_rect())
	spear.flip_x()
	var scale := maxi(1, floori(DisplayServer.window_get_size().y / HEIGHT / 2.0))
	scale = mini(scale, LARGEST / maxi(spear.get_width(), spear.get_height()))
	var tip := _tip(spear) * scale
	spear.resize(spear.get_width() * scale, spear.get_height() * scale,
		Image.INTERPOLATE_NEAREST)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(spear),
		Input.CURSOR_ARROW, tip)


## The opaque pixel nearest the top-left corner: where the flint ends.
static func _tip(picture: Image) -> Vector2i:
	for reach in picture.get_width() + picture.get_height():
		for x in reach + 1:
			var y := reach - x
			if x < picture.get_width() and y < picture.get_height() \
					and picture.get_pixel(x, y).a > 0.5:
				return Vector2i(x, y)
	return Vector2i.ZERO
```
<!-- /código -->

## Ponérselo una vez

Un puntero no es de una escena: sigue puesto aunque se cambie de escena. Así
que basta con ponerlo al arrancar, en la pantalla de créditos, que es la
primera.

<!-- código: scripts/splash.gd -->
**`scripts/splash.gd`** (cambios)

```gdscript
func _ready() -> void:
	Cursor.wear(get_tree())
	_credit.modulate.a = 0.0
	_title.modulate.a = 0.0

	# One tween chained end to end: every step waits for the previous one.
	var tween := create_tween()
	for card in [_credit, _title]:
		tween.tween_property(card, "modulate:a", 1.0, FADE)
		tween.tween_interval(HOLD)
		tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(_go_to_menu)
```
<!-- /código -->

Arranca el juego y mueve el ratón por el menú.
