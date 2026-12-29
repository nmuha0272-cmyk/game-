class_name KeyPrompt
extends HBoxContainer
## "[E] Open the door" drawn as a key cap and words, in the middle of the
## screen. More than one [key] in the text works too.

var _shown := ""


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 9)


func show_text(text: String) -> void:
	if text == _shown:
		return
	_shown = text
	for child in get_children():
		child.queue_free()
		remove_child(child)
	var rest := text
	while not rest.is_empty():
		var open := rest.find("[")
		var close := rest.find("]", open)
		if open < 0 or close < 0:
			_words(rest)
			break
		_words(rest.left(open))
		add_child(HudStyle.key_cap(rest.substr(open + 1, close - open - 1).to_upper()))
		rest = rest.substr(close + 1)


func _words(words: String) -> void:
	words = words.strip_edges()
	if words.is_empty():
		return
	var label := Label.new()
	label.text = words
	HudStyle.text(label, HudStyle.HEAD, 21)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(label)
