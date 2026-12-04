SECTOR ZERO — External Pixel-Art Sprite & Texture Override Directory
====================================================================

Drop horizontal pixel-art PNG strips into `res://assets/sprites/<key>.png` to
automatically override the procedural runtime sprites with zero code changes.
All sprites load with TEXTURE_FILTER_NEAREST at 32 pixels per meter (pixel_size = 0.03125).

Auto-Slicing Rules:
- Humanoid animation strips default to 48x64 px per frame (1.5m x 2.0m).
- If your PNG width is divisible by 64 and NOT 48 (e.g. 64x64, 128x64, 256x64),
  the loader automatically slices 64x64 frames instead.
- Drone strips slice by image height (32x32 or 48x48).

Character & Entity Horizontal Strips (`AnimatedSprite3D` SpriteFrames):
- player_idle.png      : 48x64 x N frames (default 2 frames = 96x64)
- player_walk.png      : 48x64 x N frames (default 4 frames = 192x64)
- player_jump.png      : 48x64 x 1 frame  (48x64)
- player_attack.png    : 48x64 x N frames (default 3 frames = 144x64)
- player_parry.png     : 48x64 x N frames (default 2 frames = 96x64)
- player_dodge.png     : 48x64 x N frames (default 2 frames = 96x64)
- player_shoot.png     : 48x64 x N frames (default 2 frames = 96x64)
- player_hurt.png      : 48x64 x 1 frame  (48x64)

- enforcer_idle.png    : 48x64 x N frames (default 2 frames = 96x64)
- enforcer_walk.png    : 48x64 x N frames (default 4 frames = 192x64)
- enforcer_attack.png  : 48x64 x N frames (default 2 frames = 96x64)
- enforcer_stunned.png : 48x64 x N frames (default 2 frames = 96x64)
- enforcer_hurt.png    : 48x64 x 1 frame  (48x64)

- drone_idle.png       : 32x32 x N frames (default 2 frames = 64x32)
- drone_attack.png     : 32x32 x N frames (default 2 frames = 64x32)
- drone_stunned.png    : 32x32 x 1 frame  (32x32)
- drone_hurt.png       : 32x32 x 1 frame  (32x32)

- kael_idle.png        : 48x64 x N frames (default 2 frames = 96x64)
- vex_idle.png         : 48x64 x N frames (default 2 frames = 96x64)

Telegraph & Status Icons:
- icon_yellow_bolt.png : 24x24
- icon_red_bolt.png    : 24x24
- icon_stun_stars.png  : 24x24

Surface & Environmental Textures (Seamless tileable):
- tex_asphalt.png      : 64x64
- tex_deck_grating.png : 64x64
- tex_brick.png        : 64x64
- tex_metal.png        : 64x64
- tex_concrete.png     : 64x64
- tex_crate.png        : 64x64
- tex_fence.png        : 32x32 (alpha-cut chain-link fence pattern)
- tex_skyline_win.png  : 64x64 (lit skyscraper pixel windows)
