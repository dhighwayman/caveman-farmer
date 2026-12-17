extends SceneTree

## One picture per material, wherever it is shown.
##
## The balloons draw materials from the pictograms (`assets/ui/glyphs.png`) and
## the HUD, the inventory and the hand-over from the icons (`assets/ui/icon_*.png`),
## and two drawings of the same log side by side is the thing falling out of step.
## So each material has one picture, chosen by eye, and this copies it over the
## other: the wood, the meat, the oak, the obsidian, the flax, the resin and the
## yew are the pictograms' (the last four are their errand icons' PixelLab drawings),
## the herb is the icon's. Run it after anything that rewrites either -
## `pixellab.py objects ... glyphs.png`, `make_icons.py`, `import_art.py icons`:
##
##     godot --headless --script res://tools/share_icons.gd
##
## Copied whole and never scaled: an icon taken from a pictogram is the
## pictogram's painted part, a few pixels bigger than the other icons, which the
## HUD's centred `TextureRect`s take as they are; an icon put into a pictogram is
## centred in its cell.

const GLYPHS := "res://assets/ui/glyphs.png"
const ICON := "res://assets/ui/icon_%s.png"
## Material -> where its one picture comes from.
const FROM_GLYPH := [&"wood", &"meat", &"oak", &"obsidian", &"flax", &"resin", &"yew"]
const FROM_ICON := [&"herb"]


func _initialize() -> void:
	var sheet := Image.load_from_file(GLYPHS)
	var cell := Vector2i(Bubble.GLYPH)
	for name: StringName in FROM_GLYPH:
		var at := Vector2i(Bubble.GLYPHS.find(name) * cell.x, 0)
		var glyph := sheet.get_region(Rect2i(at, cell))
		glyph.get_region(glyph.get_used_rect()).save_png(ICON % name)
	for name: StringName in FROM_ICON:
		var icon := Image.load_from_file(ICON % name)
		var at := Vector2i(Bubble.GLYPHS.find(name) * cell.x, 0)
		sheet.fill_rect(Rect2i(at, cell), Color.TRANSPARENT)
		sheet.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()),
			at + (cell - icon.get_size()) / 2)
	sheet.save_png(GLYPHS)
	print("shared: ", FROM_GLYPH, " from the pictograms, ", FROM_ICON, " from the icons")
	quit()
