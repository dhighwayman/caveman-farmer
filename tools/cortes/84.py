# 84 - La productora: antes del autor y del título, el emblema de Six-Seven
# Productions, un cavernícola que sopesa una palma contra la otra.

CUTS = {
    'scripts/splash.gd': [
        cut('\ttween.tween_callback(_go_to_menu)\n\n\nfunc _process(delta: float) -> void:\n\t_time += delta\n\tvar frame := int(_time * EMBLEM_FPS) % EMBLEM_FRAMES\n\t_emblem.region.position.x = frame * _emblem.region.size.x\n\n',
            '\ttween.tween_callback(_go_to_menu)\n\n'),
        cut('\tvar tween := create_tween()\n\ttween.tween_property(_studio, "modulate:a", 1.0, FADE)\n\ttween.tween_interval(STUDIO_HOLD)\n\ttween.tween_property(_studio, "modulate:a", 0.0, FADE)\n\tfor card in [_credit, _title]:\n',
            '\tvar tween := create_tween()\n\tfor card in [_credit, _title]:\n'),
        cut('\t_title.modulate.a = 0.0\n\t_studio.modulate.a = 0.0\n\n',
            '\t_title.modulate.a = 0.0\n\n'),
        cut('var _leaving := false\nvar _time := 0.0\n\n',
            'var _leaving := false\n\n'),
        cut('@onready var _title: Label = $Title\n@onready var _studio: Control = $Studio\n@onready var _emblem: AtlasTexture = $Studio/Emblem.texture\n\n',
            '@onready var _title: Label = $Title\n\n'),
        cut("const HOLD := 1.4\n## The emblem's frames, and how many of them a second.\nconst EMBLEM_FRAMES := 9\nconst EMBLEM_FPS := 10.0\n## The studio's card stays longer, for the gesture to be seen twice or so.\nconst STUDIO_HOLD := 2.2\n\n",
            'const HOLD := 1.4\n\n'),
        cut("\n## Opening credits: the studio's card, the author card, then the game title,\n## then the menu. The studio's emblem (PixelLab, `ui/sixseven.png`) weighs one\n## open palm against the other, a row of frames played round and round.\n\n",
            '\n## Opening credits: the author card, then the game title, then the menu.\n\n'),
    ],
    'scenes/splash.tscn': [
        cut('color = Color(0.05, 0.05, 0.07, 1)\n\n[node name="Studio" type="VBoxContainer" parent="."]\nlayout_mode = 1\nanchors_preset = 8\nanchor_left = 0.5\nanchor_top = 0.5\nanchor_right = 0.5\nanchor_bottom = 0.5\noffset_left = -150.0\noffset_top = -140.0\noffset_right = 150.0\noffset_bottom = 140.0\ngrow_horizontal = 2\ngrow_vertical = 2\ntheme_override_constants/separation = 10\n\n[node name="Emblem" type="TextureRect" parent="Studio"]\ncustom_minimum_size = Vector2(270, 240)\nlayout_mode = 2\ntexture = SubResource("AtlasTexture_emblem")\nstretch_mode = 5\n\n[node name="Name" type="Label" parent="Studio"]\nlayout_mode = 2\ntheme_override_font_sizes/font_size = 18\ntext = "Six-Seven Productions"\nhorizontal_alignment = 1\n\n',
            'color = Color(0.05, 0.05, 0.07, 1)\n\n'),
        cut('[ext_resource type="Script" path="res://scripts/splash.gd" id="1_splash"]\n[ext_resource type="Texture2D" path="res://assets/ui/sixseven.png" id="2_emblem"]\n\n[sub_resource type="AtlasTexture" id="AtlasTexture_emblem"]\natlas = ExtResource("2_emblem")\nregion = Rect2(0, 0, 90, 80)\n\n',
            '[ext_resource type="Script" path="res://scripts/splash.gd" id="1_splash"]\n\n'),
        cut('[gd_scene load_steps=4 format=3]\n\n',
            '[gd_scene load_steps=2 format=3]\n\n'),
    ],
}
