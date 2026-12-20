extends PanelContainer
## Bondhu Bot's live speech bubble for the mission scenes: typing dots, then the words one by
## one. It hangs from its top edge and is sized for the whole line before the words appear.

signal finished

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const ChatUI := preload("res://scripts/utilities/chat_ui.gd")
const WordReveal := preload("res://scripts/utilities/word_reveal.gd")
const TypingDots := preload("res://scenes/components/typing_dots.gd")

const EDGE := Color("D8946A")
const THINK_SECONDS := 0.6
const FONT_SIZE := 15

## idle, thinking (dots), typing, done
var phase := "idle"
var full_text := ""

var _tween: Tween
var _label: Label
var _dots: Control
var _box := Vector2(112, 58)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI.box(Color("FFF9EE"), EDGE, 2, 22, 10, 8)
	sb.shadow_color = Color(0.349, 0.294, 0.239, 0.25)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 3)
	add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(ChatUI.avatar(38))
	_label = UI.label("", FONT_SIZE, BBTheme.TEXT_PRIMARY)
	_label.name = "Words"
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_label.add_theme_font_override("font", ChatUI.BOLD_FONT)
	_label.add_theme_constant_override("line_spacing", -4)
	row.add_child(_label)
	_dots = TypingDots.new()
	_dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_dots)


func say(text: String, ink: Color = BBTheme.TEXT_PRIMARY) -> void:
	full_text = text
	phase = "thinking"
	_label.add_theme_color_override("font_color", ink)
	_label.hide()
	_dots.show()
	_fit(Vector2(112, 0))
	_restart()
	pivot_offset = Vector2(30, 0)
	scale = Vector2(0.8, 0.8)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(THINK_SECONDS)
	_tween.tween_callback(_type)


## A tap: dots -> words -> whole line.
func hurry() -> void:
	if phase == "thinking":
		_type()
	elif phase == "typing":
		_done()


func _type() -> void:
	phase = "typing"
	scale = Vector2.ONE
	_dots.hide()
	_label.text = full_text
	_label.visible_characters = 0
	_label.show()
	_fit(Vector2(_wide(), 0))
	_restart()
	WordReveal.play(_tween, _label, full_text)
	_tween.tween_callback(_done)


func _done() -> void:
	phase = "done"
	_restart()
	_tween.kill()
	WordReveal.show_all(_label)
	finished.emit()


func _wide() -> float:
	return get_parent_control().size.x - 24.0


func _restart() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()


func _fit(box: Vector2) -> void:
	if _label.visible:
		# Measured from the font: the label's own wrapped height is only right a frame later.
		var width := box.x - 20.0 - 4.0 - 38.0 - 8.0
		var text_size := ChatUI.BOLD_FONT.get_multiline_string_size(full_text, HORIZONTAL_ALIGNMENT_LEFT, width, FONT_SIZE)
		var lines := roundf(text_size.y / ChatUI.BOLD_FONT.get_height(FONT_SIZE))
		_label.custom_minimum_size.x = width
		_label.size.x = width
		box.y = maxf(text_size.y - (lines - 1.0) * 4.0, 38.0) + 20.0
	else:
		box.y = 58.0
		_label.custom_minimum_size.x = 0.0
	_box = box
	size = box
	# The label reports its old wrapped height for one frame, so stay unseen until it settles.
	modulate.a = 0.0


func _process(_delta: float) -> void:
	if size.is_equal_approx(_box):
		modulate.a = 1.0
	else:
		size = _box
