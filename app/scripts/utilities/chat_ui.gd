extends RefCounted
## Shared look for chat screens: student bubbles (pale blue, right), Bondhu Bot bubbles
## (pale butter, left, with his avatar), the typing indicator and question chips.

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const TypingDots := preload("res://scenes/components/typing_dots.gd")
const REGULAR_FONT := preload("res://assets/fonts/HindSiliguri-Regular.ttf")
const BOLD_FONT := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const HEAD_TEXTURE := preload("res://assets/illustrations/bondhu_bot/bondhu_bot_head.png")
const ROUNDED_SHADER := preload("res://scenes/components/rounded_image.gdshader")

const STUDENT_BG := BBTheme.PASTEL_BLUE
const STUDENT_EDGE := Color("99C9F0")
const BOT_BG := BBTheme.PASTEL_BUTTER
const BOT_EDGE := Color("EBCB75")
const SHADOW := Color(0.349, 0.294, 0.239, 0.12)
const FONT_SIZE := 16
const PAD_X := 14


## Raised 2.5D panel: thin outline, thicker bottom edge, soft shadow.
static func raised_box(bg: Color, edge: Color, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := UI.box(bg, edge, 1, radius, pad_x, pad_y)
	sb.border_width_bottom = 3
	sb.shadow_color = SHADOW
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func avatar(size_px: float) -> PanelContainer:
	var ring := PanelContainer.new()
	ring.custom_minimum_size = Vector2(size_px, size_px)
	ring.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ring.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", UI.box(BBTheme.PASTEL_BLUE, Color("8AD3CE"), 2, 999, 2, 2))
	var face := TextureRect.new()
	face.texture = HEAD_TEXTURE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner := size_px - 4.0
	var mat := ShaderMaterial.new()
	mat.shader = ROUNDED_SHADER
	mat.set_shader_parameter("radius_px", inner * 0.5)
	mat.set_shader_parameter("size_px", Vector2(inner, inner))
	face.material = mat
	ring.add_child(face)
	return ring


## One message row. max_width is the widest the bubble may get, padding included.
static func message_row(text: String, from_student: bool, time_text: String, max_width: float) -> HBoxContainer:
	var bubble := _bubble(from_student)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(col)
	var body := UI.label(text, FONT_SIZE, BBTheme.TEXT_PRIMARY)
	body.name = "Text"
	body.add_theme_constant_override("line_spacing", -3)
	body.add_theme_font_override("font", REGULAR_FONT)
	# Short messages hug their text; long ones wrap at max_width.
	var natural := REGULAR_FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 6.0
	body.custom_minimum_size.x = clampf(natural, 52.0, max_width - PAD_X * 2 - 2)
	col.add_child(body)
	var time := UI.label(time_text, 11, BBTheme.TEXT_SECONDARY)
	time.add_theme_font_override("font", REGULAR_FONT)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(time)
	return _row(bubble, from_student)


static func typing_row() -> HBoxContainer:
	var bubble := _bubble(false)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	bubble.add_child(line)
	var caption := UI.fit_label("বন্ধু বট ভাবছে", 13, BBTheme.TEXT_SECONDARY)
	caption.add_theme_font_override("font", REGULAR_FONT)
	line.add_child(caption)
	var dots := TypingDots.new()
	dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(dots)
	return _row(bubble, false)


static func date_pill(text: String) -> PanelContainer:
	var pill := UI.chip(text, BBTheme.PASTEL_BLUE, UI.C_INFO)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return pill


## Tappable suggested question. theme_name is one of BBTheme.MENU_THEMES.
static func question_chip(text: String, theme_name: String) -> Button:
	var th: Dictionary = BBTheme.menu_theme(theme_name)
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_override("font", BOLD_FONT)
	b.add_theme_font_size_override("font_size", 14)
	UI.plain_btn(b, th["bg"], th["title"], th["border"])
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st)
		sb.border_width_bottom = 2
		sb.content_margin_left = 14
		sb.content_margin_right = 14
	return b


static func _bubble(from_student: bool) -> PanelContainer:
	var bubble := PanelContainer.new()
	bubble.name = "Bubble"
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := raised_box(STUDENT_BG if from_student else BOT_BG, STUDENT_EDGE if from_student else BOT_EDGE, 18, PAD_X, 8)
	if from_student:
		sb.corner_radius_top_right = 5
	else:
		sb.corner_radius_top_left = 5
	bubble.add_theme_stylebox_override("panel", sb)
	return bubble


static func _row(bubble: PanelContainer, from_student: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END if from_student else BoxContainer.ALIGNMENT_BEGIN
	if not from_student:
		row.add_child(avatar(42))
	row.add_child(bubble)
	return row
