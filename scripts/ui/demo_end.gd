class_name DemoEnd
extends CanvasLayer
## The last screen of the demo: after the elevator falls, "Thanks for playing"
## with the studio logo. Button: back to the main menu.

signal menu_requested

const LOGO := "res://assets/ui/deep_static_logo.png"
const FONT_TITLE := "res://assets/fonts/Oswald-Bold.woff2"
const FONT_MONO := "res://assets/fonts/IBMPlexMono-400.woff2"


func _ready() -> void:
	layer = 80
	var black := ColorRect.new()
	black.color = Color(0.01, 0.01, 0.015)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	black.add_child(box)
	_label(box, "END OF THE DEMO", 20, Color("c0392b"), FONT_MONO)
	_label(box, "THANKS FOR PLAYING", 84, Color("e9e4da"), FONT_TITLE)
	_label(box, "The elevator fell. Level B is waiting.\nChapter 2 is coming.", 22, Color("d9d3c1"), FONT_MONO)
	if ResourceLoader.exists(LOGO):
		var logo := TextureRect.new()
		logo.texture = load(LOGO)
		logo.custom_minimum_size = Vector2(300, 200)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(logo)
	var button := Button.new()
	button.text = "BACK TO THE MAIN MENU"
	button.custom_minimum_size = Vector2(320, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: menu_requested.emit())
	box.add_child(button)
	button.grab_focus.call_deferred()
	black.modulate.a = 0.0
	create_tween().tween_property(black, "modulate:a", 1.0, 1.5)


func _label(parent: Control, text: String, size: int, color: Color, font_path: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if ResourceLoader.exists(font_path):
		l.add_theme_font_override("font", load(font_path))
	parent.add_child(l)
