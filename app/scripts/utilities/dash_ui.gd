extends RefCounted
## Shared look for the dashboards: cream page, gold profile band, pastel cards, no scenery.
## Colours and builders match scenes/dashboard/teacher_dashboard.gd so both dashboards look the same.
## (teacher_dashboard.gd still has its own private copies; it can switch to this file later.)

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")

const C_PAGE := Color("FFF1DF")
const C_CARD := Color("FFFDF7")
const C_CARD_BORDER := Color("E7C987")
const C_BAND := Color("F8C67C")
const C_BAND_DEEP := Color("EAA74C")
const C_INK := Color("202A38")
const C_MUTED := Color("525D6E")
const C_AVATAR := Color("B85B43")
const C_AVATAR_TEXT := Color("6B4226")
const C_TOAST := Color("20375D")
const C_GOOD := Color("1D6B34")
const C_GOOD_BG := Color("DAF0D7")
const C_WARN := Color("A15509")
const C_WARN_BG := Color("FFF2CC")
const C_BAD := Color("B4232C")
const C_BAD_BG := Color("FDE4E2")
const C_INFO := Color("0B5A94")
const C_INFO_BG := Color("D9EEFF")
const C_TRACK := Color("EFE3CC")
const C_FILL := Color("5DBB46")


static func box(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func band_box() -> StyleBoxFlat:
	var sb := box(C_BAND, C_BAND_DEEP, 0, 0, 16, 14)
	sb.border_width_bottom = 2
	sb.corner_radius_bottom_left = 22
	sb.corner_radius_bottom_right = 22
	return sb


## wrap=true: wraps to the container width. wrap=false: one line, trimmed with "…".
static func label(text: String, size: int = 14, color: Color = C_INK, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func fit_label(text: String, size: int, color: Color) -> Label:
	var l := label(text, size, color, false)
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	return l


## Plain cream card. Returns the panel; its first child is the VBoxContainer to fill.
static func card(bg: Color = C_CARD, border: Color = C_CARD_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(bg, border, 1, 18, 14, 12)
	sb.border_width_bottom = 2
	sb.shadow_color = Color(0.137, 0.169, 0.22, 0.08)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return p


## Section card with a pastel heading strip in one of the menu themes (amber, peach, sky,
## indigo, rose, mint, teal, sand). Returns [panel, body VBoxContainer, value Label].
static func section_card(theme_name: String, icon: String, title: String, subtitle: String) -> Array:
	var th: Dictionary = BBTheme.menu_theme(theme_name)
	var p := card(C_CARD, th["border"])
	var col: VBoxContainer = p.get_child(0)
	col.add_theme_constant_override("separation", 10)

	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", box(th["bg"], th["border"], 1, 14, 10, 8))
	col.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	head.add_child(row)
	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(40, 40)
	icon_frame.add_theme_stylebox_override("panel", box(th["icon_bg"], th["icon_bg"], 0, 12, 4, 2))
	row.add_child(icon_frame)
	var il := fit_label(icon, 20, th["icon_fg"])
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_frame.add_child(il)
	var tcol := VBoxContainer.new()
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tcol.add_theme_constant_override("separation", 0)
	row.add_child(tcol)
	tcol.add_child(label(title, 17, th["title"]))
	if subtitle != "":
		tcol.add_child(label(subtitle, 12, C_MUTED))
	var value := fit_label("", 20, th["icon_fg"])
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	col.add_child(body)
	return [p, body, value]


static func avatar(letter: String, size_px: int = 52) -> PanelContainer:
	var ring := PanelContainer.new()
	ring.custom_minimum_size = Vector2(size_px, size_px)
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", box(C_AVATAR, C_AVATAR, 0, 999, 3, 3))
	var inner := PanelContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", box(Color("FFF9EE"), Color("FFF9EE"), 0, 999, 2, 2))
	ring.add_child(inner)
	var l := fit_label(letter if letter != "" else "শ", int(size_px * 0.42), C_AVATAR_TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inner.add_child(l)
	return ring


static func chip(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.add_theme_stylebox_override("panel", box(bg, fg.lerp(bg, 0.6), 1, 999, 9, 2))
	p.add_child(fit_label(text, 12, fg))
	return p


static func stat_tile(caption: String, value: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", box(Color(1, 0.992, 0.969, 0.9), C_CARD_BORDER, 1, 14, 6, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var val := fit_label(value, 20, C_INK)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.name = "Value"
	v.add_child(val)
	var cap := label(caption, 11, C_MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	return p


static func set_stat(tile: PanelContainer, value: String) -> void:
	var lbl := tile.find_child("Value", true, false) as Label
	if lbl != null:
		lbl.text = value


static func bar(pct: float, fill: Color = C_FILL) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0
	b.max_value = 100
	b.value = clampf(pct, 0.0, 100.0)
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 12)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", box(C_TRACK, C_TRACK, 0, 6, 0, 0))
	b.add_theme_stylebox_override("fill", box(fill, fill, 0, 6, 0, 0))
	return b


static func plain_btn(b: Button, bg: Color, fg: Color, border: Color = C_CARD_BORDER) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var col := bg if st != "pressed" else bg.darkened(0.08)
		b.add_theme_stylebox_override(st, box(col, border, 1, 999, 6, 0))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)


static func small_link(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", C_INFO)
	b.add_theme_color_override("font_hover_color", C_INFO.darkened(0.2))
	b.add_theme_color_override("font_pressed_color", C_INFO.darkened(0.2))
	return b


static func divider() -> ColorRect:
	var r := ColorRect.new()
	r.color = C_TRACK
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func date_bn(iso: String) -> String:
	if iso.length() < 10:
		return "—"
	return BanglaUtils.to_bangla_digits("%s/%s" % [iso.substr(8, 2), iso.substr(5, 2)])


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
