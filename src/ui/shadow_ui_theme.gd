class_name ShadowUITheme
extends RefCounted

## Shared SHADOW Series Pixel UI Theme Builder & Asset Loader.
##
## Loads the real extracted PNG assets from `assets/ui/shadow_ui/`:
## - `borders/Sprite/border 1.png`..`border 4.png` (117x59 crisp #8ac6c8 pixel frames)
## - `Loading Icons/Sprite/Loading Icons {1,2,3,5,6,7}.png` (14x14 animated spritesheets)
##
## Composites watertight dark charcoal/slate interiors inside the real PNG border
## silhouettes with integer nearest-neighbor scaling (`TEXTURE_FILTER_NEAREST`),
## producing distortion-free 9-slice `StyleBoxTexture` presets for menus, cards,
## buttons, pills, and mobile touch controls.

const BORDER_PATHS: Dictionary = {
	1: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/borders/Sprite/border 1.png",
	2: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/borders/Sprite/border 2.png",
	3: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/borders/Sprite/border 3.png",
	4: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/borders/Sprite/border 4.png",
}

const LOADING_ICON_PATHS: Dictionary = {
	1: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/Loading Icons/Sprite/Loading Icons 1.png",
	2: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/Loading Icons/Sprite/Loading Icons 2.png",
	3: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/Loading Icons/Sprite/Loading Icons 3.png",
	5: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/Loading Icons/Sprite/Loading Icons 5.png",
	6: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/Loading Icons/Sprite/Loading Icons 6.png",
	7: "res://assets/ui/shadow_ui/SHADOW Series - Free Ui/Loading Icons/Sprite/Loading Icons 7.png",
}

# Exact SHADOW Series palette sampled directly from border 1..4.png (#8ac6c8) + harmonizing dark charcoal/slate
const PAL_BORDER_PACK := Color("#8ac6c8")      # Exact pack pixel color (138, 198, 200)
const PAL_BORDER_BRIGHT := Color("#b8ecee")    # Hover / active crisp mint-teal
const PAL_BORDER_PRESSED := Color("#e4fafa")   # Tactile press highlight
const PAL_BORDER_MID := Color("#5f9498")       # Sub-cards & resting buttons
const PAL_BORDER_DIM := Color("#395a5f")       # Disabled / subtle dividers

const PAL_BG_PANEL := Color(0.052, 0.074, 0.086, 0.94)
const PAL_BG_DARK := Color(0.038, 0.055, 0.066, 0.92)
const PAL_BG_CARD := Color(0.062, 0.088, 0.102, 0.91)
const PAL_BG_BTN_NORMAL := Color(0.066, 0.094, 0.110, 0.93)
const PAL_BG_BTN_HOVER := Color(0.115, 0.168, 0.190, 0.97)
const PAL_BG_BTN_PRESSED := Color(0.165, 0.242, 0.268, 0.99)
const PAL_BG_BTN_DISABLED := Color(0.045, 0.060, 0.070, 0.78)
const PAL_INNER_BEVEL := Color(0.145, 0.225, 0.248, 0.90)

const PAL_TEXT_MAIN := Color("#e6f4f4")
const PAL_TEXT_MUTED := Color("#95b5b8")
const PAL_TEXT_DIM := Color("#587276")

# Exact pixel specs measured from the 117x59 SHADOW PNGs (tight crop + guaranteed uniform 9-slice margins)
# border 1: bbox (1,1..116,58) -> 115x57, uniform X=53..64, uniform Y=24..40 -> margins L=52, R=52, T=23, B=18
# border 2: bbox (2,3..115,57) -> 113x54, uniform X=23..85, uniform Y=17..45 -> margins L=21, R=30, T=14, B=12
# border 3: bbox (3,3..114,56) -> 111x53, uniform X=9..108, uniform Y=18..24 -> margins L=6, R=6, T=15, B=32
# border 4: bbox (3,3..114,56) -> 111x53, uniform X=24..66, uniform Y=15..45 -> margins L=21, R=48, T=12, B=11
const BORDER_SPECS: Dictionary = {
	1: {"crop": Rect2i(1, 1, 115, 57), "ml": 52, "mr": 52, "mt": 23, "mb": 18},
	2: {"crop": Rect2i(2, 3, 113, 54), "ml": 21, "mr": 30, "mt": 14, "mb": 12},
	3: {"crop": Rect2i(3, 3, 111, 53), "ml": 6,  "mr": 6,  "mt": 15, "mb": 32},
	4: {"crop": Rect2i(3, 3, 111, 53), "ml": 21, "mr": 48, "mt": 12, "mb": 11},
}

static var _raw_border_images: Dictionary = {}
static var _interior_masks: Dictionary = {}
static var _compact_b4_img: Image = null
static var _compact_b4_mask: PackedByteArray = PackedByteArray()
static var _style_cache: Dictionary = {}
static var _texture_cache: Dictionary = {}
static var _loading_frames_cache: Dictionary = {}


static func _get_raw_border_image(border_idx: int) -> Image:
	if _raw_border_images.has(border_idx):
		return _raw_border_images[border_idx] as Image
	var path: String = str(BORDER_PATHS.get(border_idx, BORDER_PATHS[4]))
	var img: Image = null
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			img = (res as Texture2D).get_image()
	if img == null or img.is_empty():
		img = Image.create(117, 59, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
	else:
		img = img.duplicate() as Image
		if img.is_compressed():
			img.decompress()
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
	_raw_border_images[border_idx] = img
	return img


static func _compute_interior_mask(img: Image) -> PackedByteArray:
	var w := img.get_width()
	var h := img.get_height()
	var mask := PackedByteArray()
	mask.resize(w * h)
	mask.fill(0)
	var cx := w / 2
	var cy := h / 2
	if img.get_pixel(cx, cy).a > 0.05:
		return mask

	var queue := PackedInt32Array()
	queue.append(cy * w + cx)
	mask[cy * w + cx] = 1
	var head := 0
	while head < queue.size():
		var idx := queue[head]
		head += 1
		var x := idx % w
		var y := idx / w
		# 4-connected neighbors (verified watertight on all 4 SHADOW border PNGs)
		if x > 0:
			var ni := idx - 1
			if mask[ni] == 0 and img.get_pixel(x - 1, y).a <= 0.05:
				mask[ni] = 1
				queue.append(ni)
		if x + 1 < w:
			var ni := idx + 1
			if mask[ni] == 0 and img.get_pixel(x + 1, y).a <= 0.05:
				mask[ni] = 1
				queue.append(ni)
		if y > 0:
			var ni := idx - w
			if mask[ni] == 0 and img.get_pixel(x, y - 1).a <= 0.05:
				mask[ni] = 1
				queue.append(ni)
		if y + 1 < h:
			var ni := idx + w
			if mask[ni] == 0 and img.get_pixel(x, y + 1).a <= 0.05:
				mask[ni] = 1
				queue.append(ni)
	return mask


static func _get_border_mask(border_idx: int) -> PackedByteArray:
	if _interior_masks.has(border_idx):
		return _interior_masks[border_idx] as PackedByteArray
	var raw := _get_raw_border_image(border_idx)
	var mask := _compute_interior_mask(raw)
	_interior_masks[border_idx] = mask
	return mask


## Builds a compact 22x22 native pixel-art 9-slice frame extracted verbatim from real `border 4.png`:
## Left corner x=3..9 (7px) + uniform middle x=30..37 (8px) + right corner x=108..114 (7px),
## Top corner y=3..9 (7px) + uniform middle y=24..31 (8px) + bottom corner y=49..55 (7px).
## Upscaled 2x Nearest -> 44x44 with 14px margins (28px min size), fitting EVERY button/pill cleanly!
static func _ensure_compact_border4() -> void:
	if _compact_b4_img != null:
		return
	var raw := _get_raw_border_image(4)
	var out := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var xs: Array[int] = [
		3, 4, 5, 6, 7, 8, 9,
		30, 31, 32, 33, 34, 35, 36, 37,
		108, 109, 110, 111, 112, 113, 114
	]
	var ys: Array[int] = [
		3, 4, 5, 6, 7, 8, 9,
		24, 25, 26, 27, 28, 29, 30, 31,
		49, 50, 51, 52, 53, 54, 55
	]
	for dy in range(22):
		var sy := ys[dy]
		for dx in range(22):
			var sx := xs[dx]
			if sx < raw.get_width() and sy < raw.get_height():
				out.set_pixel(dx, dy, raw.get_pixel(sx, sy))
	_compact_b4_img = out
	_compact_b4_mask = _compute_interior_mask(out)


static func _composite_border_texture(
	raw_img: Image,
	mask: PackedByteArray,
	crop: Rect2i,
	bg_col: Color,
	border_tint: Color,
	pixel_scale: int,
	add_inner_bevel: bool
) -> ImageTexture:
	var cw := crop.size.x
	var ch := crop.size.y
	var rw := raw_img.get_width()
	var comp := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	comp.fill(Color(0, 0, 0, 0))

	for y in range(ch):
		var sy := crop.position.y + y
		for x in range(cw):
			var sx := crop.position.x + x
			var p := raw_img.get_pixel(sx, sy)
			if p.a > 0.05:
				# Preserve real SHADOW PNG pixel silhouette with exact tint (no neon glow)
				comp.set_pixel(x, y, Color(border_tint.r, border_tint.g, border_tint.b, border_tint.a * p.a))
			elif mask[sy * rw + sx] == 1:
				var col := bg_col
				if add_inner_bevel:
					var adj_border := false
					if sx > 0 and raw_img.get_pixel(sx - 1, sy).a > 0.05:
						adj_border = true
					elif sx + 1 < rw and raw_img.get_pixel(sx + 1, sy).a > 0.05:
						adj_border = true
					elif sy > 0 and raw_img.get_pixel(sx, sy - 1).a > 0.05:
						adj_border = true
					elif sy + 1 < raw_img.get_height() and raw_img.get_pixel(sx, sy + 1).a > 0.05:
						adj_border = true
					if adj_border:
						col = bg_col.lerp(PAL_INNER_BEVEL, 0.45)
				comp.set_pixel(x, y, col)

	if pixel_scale > 1:
		comp.resize(cw * pixel_scale, ch * pixel_scale, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(comp)


static func _color_key(c: Color) -> String:
	return "%02x%02x%02x%02x" % [
		int(round(clampf(c.r, 0.0, 1.0) * 255.0)),
		int(round(clampf(c.g, 0.0, 1.0) * 255.0)),
		int(round(clampf(c.b, 0.0, 1.0) * 255.0)),
		int(round(clampf(c.a, 0.0, 1.0) * 255.0)),
	]


## Returns a crisp 9-slice StyleBoxTexture built from real `border {1..4}.png`.
static func get_panel_style(
	border_idx: int = 1,
	bg_col: Color = PAL_BG_PANEL,
	border_tint: Color = PAL_BORDER_PACK,
	content_pad: int = 16,
	pixel_scale: int = 2
) -> StyleBoxTexture:
	var key := "p_%d_%s_%s_%d_%d" % [border_idx, _color_key(bg_col), _color_key(border_tint), content_pad, pixel_scale]
	if _style_cache.has(key):
		return _style_cache[key] as StyleBoxTexture

	var spec: Dictionary = BORDER_SPECS.get(border_idx, BORDER_SPECS[1])
	var crop: Rect2i = spec["crop"]
	var tex_key := "t_%d_%s_%s_%d" % [border_idx, _color_key(bg_col), _color_key(border_tint), pixel_scale]
	var tex: ImageTexture
	if _texture_cache.has(tex_key):
		tex = _texture_cache[tex_key] as ImageTexture
	else:
		tex = _composite_border_texture(
			_get_raw_border_image(border_idx),
			_get_border_mask(border_idx),
			crop,
			bg_col,
			border_tint,
			pixel_scale,
			true
		)
		_texture_cache[tex_key] = tex

	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = float(int(spec["ml"]) * pixel_scale)
	sb.texture_margin_right = float(int(spec["mr"]) * pixel_scale)
	sb.texture_margin_top = float(int(spec["mt"]) * pixel_scale)
	sb.texture_margin_bottom = float(int(spec["mb"]) * pixel_scale)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.draw_center = true
	var pad := content_pad
	if border_idx == 2:
		pad = maxi(content_pad, 16)
	sb.content_margin_left = float(pad)
	sb.content_margin_right = float(pad)
	sb.content_margin_top = float(pad)
	sb.content_margin_bottom = float(pad)
	_style_cache[key] = sb
	return sb


## Returns a compact 9-slice StyleBoxTexture built from real `border 4.png` chamfered corners.
## Minimum clean size is 28x28 at pixel_scale=2 (14x14 at pixel_scale=1) — zero corner stretching on buttons/pills!
static func get_compact_frame_style(
	bg_col: Color = PAL_BG_BTN_NORMAL,
	border_tint: Color = PAL_BORDER_MID,
	pad_x: int = 12,
	pad_y: int = 7,
	pixel_scale: int = 2,
	press_nudge_y: int = 0
) -> StyleBoxTexture:
	var key := "c_%s_%s_%d_%d_%d_%d" % [_color_key(bg_col), _color_key(border_tint), pad_x, pad_y, pixel_scale, press_nudge_y]
	if _style_cache.has(key):
		return _style_cache[key] as StyleBoxTexture

	_ensure_compact_border4()
	var tex_key := "tc_%s_%s_%d" % [_color_key(bg_col), _color_key(border_tint), pixel_scale]
	var tex: ImageTexture
	if _texture_cache.has(tex_key):
		tex = _texture_cache[tex_key] as ImageTexture
	else:
		tex = _composite_border_texture(
			_compact_b4_img,
			_compact_b4_mask,
			Rect2i(0, 0, 22, 22),
			bg_col,
			border_tint,
			pixel_scale,
			true
		)
		_texture_cache[tex_key] = tex

	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var m := float(7 * pixel_scale)
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.draw_center = true
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y + press_nudge_y)
	sb.content_margin_bottom = float(maxi(2, pad_y - press_nudge_y))
	_style_cache[key] = sb
	return sb


# ==============================================================================
# NAMED STYLEBOX PRESETS (PART 1 API)
# ==============================================================================

static func style_panel(content_pad: int = 18, border_idx: int = 1, border_tint: Color = PAL_BORDER_PACK) -> StyleBoxTexture:
	return get_panel_style(border_idx, PAL_BG_PANEL, border_tint, content_pad, 2)


static func style_panel_dark(content_pad: int = 12, border_idx: int = 2, border_tint: Color = PAL_BORDER_MID) -> StyleBoxTexture:
	return get_panel_style(border_idx, PAL_BG_DARK, border_tint, content_pad, 2)


static func style_card_compact(content_pad: int = 10, border_tint: Color = PAL_BORDER_MID, bg_col: Color = PAL_BG_CARD) -> StyleBoxTexture:
	return get_compact_frame_style(bg_col, border_tint, content_pad, content_pad, 2, 0)


static func style_button_normal(border_tint: Color = PAL_BORDER_MID, pad_x: int = 12, pad_y: int = 7) -> StyleBoxTexture:
	return get_compact_frame_style(PAL_BG_BTN_NORMAL, border_tint, pad_x, pad_y, 2, 0)


static func style_button_hover(border_tint: Color = PAL_BORDER_BRIGHT, pad_x: int = 12, pad_y: int = 7) -> StyleBoxTexture:
	return get_compact_frame_style(PAL_BG_BTN_HOVER, border_tint, pad_x, pad_y, 2, 0)


static func style_button_pressed(border_tint: Color = PAL_BORDER_PRESSED, pad_x: int = 12, pad_y: int = 7) -> StyleBoxTexture:
	return get_compact_frame_style(PAL_BG_BTN_PRESSED, border_tint, pad_x, pad_y, 2, 1)


static func style_button_disabled(pad_x: int = 12, pad_y: int = 7) -> StyleBoxTexture:
	return get_compact_frame_style(PAL_BG_BTN_DISABLED, PAL_BORDER_DIM * Color(1, 1, 1, 0.72), pad_x, pad_y, 2, 0)


static func style_pill_button(border_tint: Color = PAL_BORDER_PACK, pressed: bool = false) -> StyleBoxTexture:
	if pressed:
		return get_compact_frame_style(PAL_BG_BTN_PRESSED, PAL_BORDER_PRESSED, 8, 4, 2, 1)
	return get_compact_frame_style(PAL_BG_BTN_NORMAL, border_tint, 8, 4, 2, 0)


# ==============================================================================
# CONVENIENCE APPLIERS (ALWAYS ENFORCE TEXTURE_FILTER_NEAREST!)
# ==============================================================================

static func apply_panel(
	panel: PanelContainer,
	border_idx: int = 1,
	content_pad: int = 18,
	dark: bool = false,
	border_tint: Color = Color(-1, -1, -1, -1)
) -> void:
	if panel == null:
		return
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tint := border_tint
	if tint.r < 0.0:
		tint = PAL_BORDER_MID if dark else PAL_BORDER_PACK
	var sb := style_panel_dark(content_pad, border_idx, tint) if dark else style_panel(content_pad, border_idx, tint)
	panel.add_theme_stylebox_override("panel", sb)


static func apply_compact_panel(
	panel: PanelContainer,
	content_pad: int = 10,
	border_tint: Color = PAL_BORDER_MID,
	bg_col: Color = PAL_BG_CARD,
	pixel_scale: int = 2
) -> void:
	if panel == null:
		return
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", get_compact_frame_style(bg_col, border_tint, content_pad, content_pad, pixel_scale, 0))


static func apply_button(
	btn: Button,
	text_color: Color = PAL_TEXT_MAIN,
	hover_border_tint: Color = PAL_BORDER_BRIGHT,
	normal_border_tint: Color = PAL_BORDER_MID,
	pad_x: int = 12,
	pad_y: int = 7,
	active_selected: bool = false
) -> void:
	if btn == null:
		return
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.focus_mode = Control.FOCUS_NONE
	var norm_bg := PAL_BG_BTN_HOVER if active_selected else PAL_BG_BTN_NORMAL
	var norm_border := hover_border_tint if active_selected else normal_border_tint
	btn.add_theme_stylebox_override("normal", get_compact_frame_style(norm_bg, norm_border, pad_x, pad_y, 2, 0))
	btn.add_theme_stylebox_override("hover", style_button_hover(hover_border_tint, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", style_button_pressed(hover_border_tint.lerp(PAL_BORDER_PRESSED, 0.5), pad_x, pad_y))
	btn.add_theme_stylebox_override("disabled", style_button_disabled(pad_x, pad_y))
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color.lerp(Color.WHITE, 0.25))
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", PAL_TEXT_DIM)


## Renders a crisp pixel-art SHADOW button image at native pixel grid (`w_px` x `h_px`)
## using the real `border 4.png` chamfered corners & edges (used by MobileControls TouchScreenButtons).
static func build_pixel_button_image(
	w_px: int,
	h_px: int,
	bg_col: Color,
	border_col: Color,
	inner_col: Color
) -> Image:
	_ensure_compact_border4()
	var img := Image.create(w_px, h_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Sample exact 7px chamfer corners and middle rails from compact real border 4.png (22x22)
	var c := mini(7, mini(w_px / 2, h_px / 2))
	for y in range(h_px):
		var sy: int
		if y < c:
			sy = y
		elif y >= h_px - c:
			sy = 22 - (h_px - y)
		else:
			sy = 10
		for x in range(w_px):
			var sx: int
			if x < c:
				sx = x
			elif x >= w_px - c:
				sx = 22 - (w_px - x)
			else:
				sx = 10
			var bp := _compact_b4_img.get_pixel(sx, sy)
			if bp.a > 0.05:
				img.set_pixel(x, y, Color(border_col.r, border_col.g, border_col.b, border_col.a * bp.a))
			elif _compact_b4_mask[sy * 22 + sx] == 1:
				var is_inner_rim := (
					(sx > 0 and _compact_b4_img.get_pixel(sx - 1, sy).a > 0.05)
					or (sx < 21 and _compact_b4_img.get_pixel(sx + 1, sy).a > 0.05)
					or (sy > 0 and _compact_b4_img.get_pixel(sx, sy - 1).a > 0.05)
					or (sy < 21 and _compact_b4_img.get_pixel(sx, sy + 1).a > 0.05)
				)
				img.set_pixel(x, y, inner_col if is_inner_rim else bg_col)
	return img


# ==============================================================================
# ANIMATED SHADOW LOADING ICONS HELPER (`Loading Icons {1,2,3,5,6,7}.png`)
# ==============================================================================

static func get_loading_frames(icon_index: int = 1, pixel_scale: int = 2) -> Array[Texture2D]:
	var key := "load_%d_%d" % [icon_index, pixel_scale]
	if _loading_frames_cache.has(key):
		return _loading_frames_cache[key] as Array[Texture2D]

	var frames: Array[Texture2D] = []
	var path: String = str(LOADING_ICON_PATHS.get(icon_index, LOADING_ICON_PATHS[1]))
	var img: Image = null
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			img = (res as Texture2D).get_image()
			if img != null and not img.is_empty() and img.is_compressed():
				img.decompress()
	if img != null and not img.is_empty():
		var fw := 14
		var fh := mini(14, img.get_height())
		var stride := 18
		var x := 0
		while x + fw <= img.get_width():
			var sub := img.get_region(Rect2i(x, 0, fw, fh))
			if pixel_scale > 1:
				sub.resize(fw * pixel_scale, fh * pixel_scale, Image.INTERPOLATE_NEAREST)
			frames.append(ImageTexture.create_from_image(sub))
			x += stride

	_loading_frames_cache[key] = frames
	return frames


static func create_loading_spinner(icon_index: int = 1, fps: float = 10.0, pixel_scale: int = 2) -> AnimatedSprite2D:
	var frames := get_loading_frames(icon_index, pixel_scale)
	var sf := SpriteFrames.new()
	sf.add_animation("spin")
	sf.set_animation_speed("spin", fps)
	sf.set_animation_loop("spin", true)
	for tex in frames:
		sf.add_frame("spin", tex)
	var spr := AnimatedSprite2D.new()
	spr.name = "ShadowLoadingSpinner"
	spr.sprite_frames = sf
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sf.has_animation("spin") and sf.get_frame_count("spin") > 0:
		spr.play("spin")
	return spr
