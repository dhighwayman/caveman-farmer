# 83 - El almacén se ve: la cosecha y el grano vuelan al montón como los
# materiales, y el panel del pueblo pone el almacén junto a lo guardado.

CUTS = {
    'scripts/main.gd': [
        cut('\t\tHandover.pay(_entities, flying, _player.position, heap - Handover.HANDS)\n\t\tdelay += Handover.STAGGER * flying.size()\n\tif Bag.HARVEST in keeps:\n\t\tHandover.pay(_entities, _bag.harvest, _player.position, heap - Handover.HANDS,\n\t\t\tdelay, Dish.CROP_ICONS)\n\t\tdelay += Handover.STAGGER * _bag.harvest.size()\n\tif Bag.SEEDS in keeps:\n\t\tHandover.pay(_entities, _bag.seeds, _player.position, heap - Handover.HANDS,\n\t\t\tdelay, null)\n\tawait _player.action_hit\n',
            '\t\tHandover.pay(_entities, flying, _player.position, heap - Handover.HANDS)\n\tawait _player.action_hit\n'),
        cut('\tvar flying := {}\n\tvar delay := Handover.REACH\n\tfor material: StringName in keeps:\n',
            '\tvar flying := {}\n\tfor material: StringName in keeps:\n'),
        cut("\t\treturn\n\t# What flies to the heap is what goes on it: the materials as their\n\t# pictures, the field's crops as theirs and seed as its grain - those two\n\t# flew nothing, and the hands went out to an empty heap.\n\tvar flying := {}\n",
            '\t\treturn\n\tvar flying := {}\n'),
    ],
    'scripts/handover.gd': [
        cut('func _draw() -> void:\n\tif texture:\n\t\tdraw_texture(texture, (-texture.get_size() * 0.5).round())\n\telse:\n\t\tCrop.draw_seeds(self, grain, Rect2((-Gain.SEEDS * 0.5).round(), Gain.SEEDS))\n',
            'func _draw() -> void:\n\tdraw_texture(texture, (-texture.get_size() * 0.5).round())\n'),
        cut('\t\tfor i in mini(costs[resource], MOST):\n\t\t\tlast = throw(parent, resource if icons == null else icons[resource], from, to, delay)\n\t\t\tdelay += STAGGER\n',
            '\t\tfor i in mini(costs[resource], MOST):\n\t\t\tlast = throw(parent, icons[resource], from, to, delay)\n\t\t\tdelay += STAGGER\n'),
        cut("## `icons` is what each kind of the price is drawn as: the materials, unless it\n## is a price in crops (`Dish.CROP_ICONS`), or null for grain: the costs' keys\n## are then crops, thrown as their seed.\nstatic func pay(parent: Node, costs: Dictionary, from: Vector2, to: Vector2,\n",
            '## `icons` is what each kind of the price is drawn as: the materials, unless it\n## is a price in crops (`Dish.CROP_ICONS`).\nstatic func pay(parent: Node, costs: Dictionary, from: Vector2, to: Vector2,\n'),
        cut('\tvar item := Handover.new()\n\tif picture is Texture2D:\n\t\titem.texture = picture\n\telse:\n\t\titem.grain = picture\n\titem.position = from + HANDS\n',
            '\tvar item := Handover.new()\n\titem.texture = picture\n\titem.position = from + HANDS\n'),
        cut("\n## Throws `texture` from one person's feet to another's, `delay` seconds from\n## now; a crop number instead of a picture throws that crop's grain.\nstatic func throw(parent: Node, picture: Variant, from: Vector2, to: Vector2,\n\t\tdelay := 0.0) -> Handover:\n",
            "\n## Throws `texture` from one person's feet to another's, `delay` seconds from now.\nstatic func throw(parent: Node, picture: Texture2D, from: Vector2, to: Vector2,\n\t\tdelay := 0.0) -> Handover:\n"),
        cut('var texture: Texture2D\n## Or, for seed, which has no picture of its own, the crop whose grain is\n## drawn (`Crop.draw_seeds`, in `Gain.SEEDS` like a gain of it).\nvar grain := Crop.NONE\n\n',
            'var texture: Texture2D\n\n'),
    ],
    'scripts/village_panel.gd': [
        cut('\t\tchild.queue_free()\n\n\nstatic func _glyph(name: StringName) -> AtlasTexture:\n\tvar cut := AtlasTexture.new()\n\tcut.atlas = Bubble.SIGNS\n\tcut.region = Rect2(Vector2(Bubble.GLYPHS.find(name) * Bubble.GLYPH.x, 0.0), Bubble.GLYPH)\n\treturn cut\n',
            '\t\tchild.queue_free()\n'),
        cut('\t\tvar have: int = stores.get(takes, 0)\n\t\tvar tone := SHORT if short.has(takes) else Color.WHITE\n\t\tvar need := _count(takes, "-%d (" % upkeep[takes], tone)\n\t\t# What is put by is the stores\', and says so with their pictogram: a\n\t\t# bare number in brackets read as part of what is eaten.\n\t\tvar store := TextureRect.new()\n\t\tstore.texture = STORE\n\t\tstore.custom_minimum_size = ICON\n\t\tstore.expand_mode = TextureRect.EXPAND_IGNORE_SIZE\n\t\tstore.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED\n\t\tstore.mouse_filter = Control.MOUSE_FILTER_IGNORE\n\t\tneed.add_child(store)\n\t\tvar kept := Label.new()\n\t\tkept.text = "%d)" % have\n\t\tkept.add_theme_color_override("font_color", tone)\n\t\tneed.add_child(kept)\n\t\t_needs.add_child(need)\n\t_clear(_stores)\n',
            '\t\tvar have: int = stores.get(takes, 0)\n\t\t_needs.add_child(_count(takes, "-%d (%d)" % [upkeep[takes], have],\n\t\t\tSHORT if short.has(takes) else Color.WHITE))\n\t_clear(_stores)\n'),
        cut('const ICON := Vector2(14, 12)\n## The `store` pictogram, cut out of `Bubble.SIGNS`.\nstatic var STORE := _glyph(&"store")\n## A load brought home (`brought`): its count lights up this colour, and a\n',
            'const ICON := Vector2(14, 12)\n## A load brought home (`brought`): its count lights up this colour, and a\n'),
    ],
}
