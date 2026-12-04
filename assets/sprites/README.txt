SECTOR ZERO — External Pixel-Art Sprite & Texture Override Directory
====================================================================

Place PNG files in this folder (`res://assets/sprites/<key>.png`) to
automatically override the procedural runtime pixel art with zero code changes.
All sprites load with TEXTURE_FILTER_NEAREST at 32 pixels per meter (pixel_size = 0.03125).

Character & Entity Spritesheets (Horizontal strip, transparent background):
- player_sheet.png     : 256 x 64  (8 frames of 32x64: Idle, WalkA, WalkB, Jump, Attack, Parry, Dodge, Shoot)
- enforcer_sheet.png   : 160 x 64  (5 frames of 32x64: Idle, WalkA, WalkB, Windup/Swing, Stunned)
- drone_sheet.png      :  96 x 32  (3 frames of 32x32: Patrol, Charge, Stunned)
- kael_sheet.png       :  64 x 64  (2 frames of 32x64: Fixer Kael Idle)
- vex_sheet.png        :  64 x 64  (2 frames of 32x64: Ripperdoc Dr. Vex Idle)

Telegraph & Status Icons:
- icon_yellow_bolt.png :  24 x 24  (Parryable attack warning icon)
- icon_red_bolt.png    :  24 x 24  (Unblockable attack warning icon)
- icon_stun_stars.png  :  24 x 24  (Counter-stun status icon)

Surface & Skyline Tile Textures (Seamless tileable):
- tex_asphalt.png      :  64 x 64  (Wet street asphalt base)
- tex_deck_grating.png :  64 x 64  (Rooftop industrial metal grating)
- tex_brick.png        :  64 x 64  (Alley storefront brick/wall)
- tex_metal.png        :  64 x 64  (Industrial steel paneling)
- tex_concrete.png     :  64 x 64  (Weathered concrete)
- tex_crate.png        :  64 x 64  (Pushable/loot industrial cargo crate)
- tex_skyline_win.png  :  64 x 64  (Lit pixel-art megacity skyscraper window grid)
