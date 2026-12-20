extends CanvasLayer
## Full-screen panels (notebook, experiment, chapter end). The world waits while one is open.

signal closed

const UI := preload("res://scripts/utilities/dash_ui.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const ART := "res://scientist_journey/assets/"
const WIDTH := 390.0

var root := Control.new()
var page := Control.new()  # a phone-wide column, centred on wider screens


func open(background: String, veil: float) -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	BBTheme.apply_base_theme(root)
	var pic := picture("ui/" + background)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := ColorRect.new()
	c.color = Color(1.0, 0.96, 0.87, veil)
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	page.anchor_left = 0.5
	page.anchor_right = 0.5
	page.anchor_bottom = 1.0
	page.offset_left = -WIDTH * 0.5
	page.offset_right = WIDTH * 0.5
	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.25)


func close() -> void:
	get_tree().paused = false
	closed.emit()
	queue_free()


func bold(text: String, size: int, color := UI.C_INK) -> Label:
	var l := UI.label(text, size, color)
	l.add_theme_font_override("font", BOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func picture(path: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ART + path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func button(id: String, text: String, variant: String) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	BBTheme.apply_pastel_btn(b, variant)
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size.y = 50
	return b


func put(c: Control, r: Rect2) -> Control:
	page.add_child(c)
	c.position = r.position
	c.size = r.size
	return c
