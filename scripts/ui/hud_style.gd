class_name HudStyle
## The look of everything on screen while you play: fonts, colors, key caps.

const HEAD := preload("res://assets/fonts/Oswald-Regular.woff2")
const TITLE := preload("res://assets/fonts/Oswald-Bold.woff2")
const MONO := preload("res://assets/fonts/IBMPlexMono-400.woff2")

const BONE := Color(0.91, 0.89, 0.83)
const DIM := Color(0.91, 0.89, 0.83, 0.55)
const RED := Color(0.78, 0.17, 0.12)
const AMBER := Color(0.93, 0.69, 0.32)


## A font with its letters pulled apart a little.
static func spaced(font: Font, pixels: int) -> FontVariation:
	var wide := FontVariation.new()
	wide.base_font = font
	wide.spacing_glyph = pixels
	return wide


static func text(label: Label, font: Font, size: int, color := BONE, shadow := true) -> void:
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	if shadow:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.add_theme_constant_override("shadow_outline_size", 5)


static func bar(progress: ProgressBar, color := BONE) -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.55)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	progress.add_theme_stylebox_override("background", back)
	progress.add_theme_stylebox_override("fill", fill)
	progress.add_theme_font_size_override("font_size", 1)  # (lets it be this thin)


## A dark card with a thin edge, for panels.
static func card(alpha := 0.86) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.025, 0.027, 0.03, alpha)
	box.border_color = Color(BONE, 0.16)
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.set_content_margin_all(14)
	return box


## A key on the keyboard: "E" in a little outlined square.
static func key_cap(key: String, size := 17) -> PanelContainer:
	var cap := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.02, 0.022, 0.72)
	box.border_color = Color(BONE, 0.85)
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.set_corner_radius_all(4)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 1
	box.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel", box)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var letter := Label.new()
	letter.text = key
	text(letter, HEAD, size, BONE, false)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(letter)
	return cap
