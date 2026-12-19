extends RefCounted

const INK := Color("3B2A1E")
const GRASS := Color("9BCB5B")
const PARCHMENT := Color("F7E7C4")
const PARCHMENT_EDGE := Color("E2C98F")
const WOOD := Color("9A6534")
const WOOD_RIM := Color("C48A4E")
const GREEN := Color("5DBB46")
const GREEN_DARK := Color("3E9A34")
const GOLD := Color("FFC93C")
const GOLD_ACTIVE := Color("FFD24A")
const GOLD_DARK := Color("E0A92A")
const RED := Color("E2553A")
const RED_DARK := Color("B8432C")
const RED_ACCENT := Color("B4441F")
const TEAL := Color("2FA7A0")
const TRACK_BROWN := Color("6B4A2A")
const FILL_GREEN := Color("6CC04A")
const LOCKED_BG := Color("E6DCC6")
const LOCKED_TEXT := Color("6E6252")
const INPUT_BG := Color("FFFDF7")

const BG_PRIMARY := Color("FFF1DF")
const BG_SECONDARY := Color("FFF8EB")
const BG_CARD := Color("FFFDF7")

const PASTEL_PEACH := Color("FFE0B2")
const PASTEL_BUTTER := Color("FFF5CF")
const PASTEL_BLUE := Color("DCEEFF")
const PASTEL_MINT := Color("D4EBD4")
const PASTEL_APRICOT := Color("FCE8C5")
const PASTEL_CORAL := Color("F8DCDC")

const TEXT_PRIMARY := Color("594B3D")
const TEXT_SECONDARY := Color("806F5C")
const TEXT_MUTED := Color("A39482")
const BORDER_SOFT := Color(0.349, 0.294, 0.239, 0.35)

const MENU_THEMES := {
	"amber":  {"bg": Color("FFF2CC"), "border": Color("EBCB75"), "icon_bg": Color("F8D57E"), "icon_fg": Color("A15509"), "title": Color("202A38")},
	"peach":  {"bg": Color("FDE1CF"), "border": Color("EAB392"), "icon_bg": Color("F4B289"), "icon_fg": Color("9C3B19"), "title": Color("202A38")},
	"sky":    {"bg": Color("D9EEFF"), "border": Color("99C9F0"), "icon_bg": Color("A3D3FA"), "icon_fg": Color("0B5A94"), "title": Color("163B5C")},
	"indigo": {"bg": Color("E4ECFF"), "border": Color("A5B9F0"), "icon_bg": Color("BACBF9"), "icon_fg": Color("2B4596"), "title": Color("1C2C5C")},
	"rose":   {"bg": Color("FDE4E2"), "border": Color("EEB4AE"), "icon_bg": Color("F6BAB4"), "icon_fg": Color("B4232C"), "title": Color("202A38")},
	"mint":   {"bg": Color("DAF0D7"), "border": Color("9ECD9A"), "icon_bg": Color("A8D9A2"), "icon_fg": Color("1D6B34"), "title": Color("1D3C28")},
	"teal":   {"bg": Color("D5F2F0"), "border": Color("8AD3CE"), "icon_bg": Color("95DFD9"), "icon_fg": Color("0F6E6A"), "title": Color("123E3C")},
	"sand":   {"bg": Color("F3E8FF"), "border": Color("C9B0EB"), "icon_bg": Color("D6BFF5"), "icon_fg": Color("5B2C91"), "title": Color("2A2042")},
	"logout": {"bg": Color("FFF5F5"), "border": Color("F0C2C2"), "icon_bg": Color("FCE1E1"), "icon_fg": Color("C93B3B"), "title": Color("B83232")},
}


static func menu_theme(name: String) -> Dictionary:
	return MENU_THEMES.get(name, MENU_THEMES["amber"])


static func apply_dashboard_menu_item(btn: Button, theme_name: String) -> void:
	var th: Dictionary = menu_theme(theme_name)
	var bg: Color = th["bg"]
	var border: Color = th["border"]
	var title_col: Color = th["title"]
	var normal := style_box(bg, border, 1, 2, 16, 14, 11)
	var hover := style_box(bg.lightened(0.04), border, 1, 2, 16, 14, 11)
	var pressed := style_box(bg.darkened(0.06), border, 1, 1, 16, 14, 13)
	var focus := style_box(bg, border.darkened(0.2), 2, 2, 16, 14, 11)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_stylebox_override("disabled", normal)
	btn.add_theme_color_override("font_color", title_col)
	btn.add_theme_color_override("font_hover_color", title_col)
	btn.add_theme_color_override("font_pressed_color", title_col)
	btn.add_theme_constant_override("outline_size", 0)


static func style_box(
	bg: Color,
	border_col: Color = INK,
	border_w: int = 3,
	bottom_w: int = 5,
	radius: int = 14,
	pad_x: int = 12,
	pad_y: int = 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = bottom_w
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func apply_base_theme(root_ctrl: Control) -> void:
	var th := Theme.new()
	var ml := Engine.get_main_loop()
	var bu: Node = ml.root.get_node_or_null("BanglaUtils") if (ml is SceneTree and ml.root != null) else null
	var font: Font = bu.get_bangla_font() if bu != null else null
	if font != null:
		th.default_font = font

	var input_normal := style_box(INPUT_BG, INK, 2, 3, 10, 10, 8)
	var input_focus := style_box(INPUT_BG, GOLD, 3, 4, 10, 10, 8)
	th.set_stylebox("normal", "LineEdit", input_normal)
	th.set_stylebox("focus", "LineEdit", input_focus)
	th.set_color("font_color", "LineEdit", INK)
	th.set_color("font_placeholder_color", "LineEdit", LOCKED_TEXT)
	th.set_color("caret_color", "LineEdit", INK)

	var opt_normal := style_box(INPUT_BG, INK, 2, 3, 10, 10, 8)
	th.set_stylebox("normal", "OptionButton", opt_normal)
	th.set_stylebox("hover", "OptionButton", opt_normal)
	th.set_stylebox("pressed", "OptionButton", opt_normal)
	th.set_color("font_color", "OptionButton", INK)
	th.set_color("font_hover_color", "OptionButton", INK)
	th.set_color("font_pressed_color", "OptionButton", INK)

	th.set_color("font_color", "CheckBox", INK)
	th.set_color("font_hover_color", "CheckBox", INK)
	th.set_color("font_pressed_color", "CheckBox", INK)
	th.set_color("font_hover_pressed_color", "CheckBox", INK)

	root_ctrl.theme = th


static func apply_big_btn(btn: Button, variant: String = "green") -> void:
	var bg := GREEN
	var hover_bg := Color("69C752")
	var txt_col := Color.WHITE
	var use_outline := true

	match variant:
		"gold":
			bg = GOLD
			hover_bg = GOLD_ACTIVE
			txt_col = INK
			use_outline = false
		"red":
			bg = RED
			hover_bg = Color("EE654A")
			txt_col = Color.WHITE
			use_outline = true
		"plank":
			bg = PARCHMENT
			hover_bg = PARCHMENT_EDGE
			txt_col = INK
			use_outline = false
		"locked":
			bg = LOCKED_BG
			hover_bg = LOCKED_BG
			txt_col = LOCKED_TEXT
			use_outline = false

	btn.add_theme_stylebox_override("normal", style_box(bg, INK, 3, 6, 14, 12, 8))
	btn.add_theme_stylebox_override("hover", style_box(hover_bg, INK, 3, 6, 14, 12, 8))
	btn.add_theme_stylebox_override("pressed", style_box(bg, INK, 3, 3, 14, 12, 10))
	btn.add_theme_stylebox_override("disabled", style_box(LOCKED_BG, INK, 3, 4, 14, 12, 8))
	btn.add_theme_stylebox_override("focus", style_box(bg, GOLD, 3, 6, 14, 12, 8))

	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", LOCKED_TEXT)
	if use_outline:
		btn.add_theme_color_override("font_outline_color", INK)
		btn.add_theme_constant_override("outline_size", 4)
	else:
		btn.add_theme_constant_override("outline_size", 0)


static func apply_pastel_btn(btn: Button, variant: String = "peach") -> void:
	var bg := PASTEL_PEACH
	match variant:
		"peach":
			bg = PASTEL_PEACH
		"butter":
			bg = PASTEL_BUTTER
		"blue":
			bg = PASTEL_BLUE
		"mint":
			bg = PASTEL_MINT
		"apricot":
			bg = PASTEL_APRICOT
		"coral":
			bg = PASTEL_CORAL
	var hover_bg: Color = bg.darkened(0.08)
	var pressed_bg: Color = bg.darkened(0.14)
	var disabled_bg: Color = bg.lerp(Color("EDE6DA"), 0.6)
	var border: Color = BORDER_SOFT

	var normal := style_box(bg, border, 2, 4, 16, 18, 12)
	var hover := style_box(hover_bg, border, 2, 4, 16, 18, 12)
	var pressed := style_box(pressed_bg, border, 2, 2, 16, 18, 14)
	var disabled := style_box(disabled_bg, border, 2, 3, 16, 18, 12)
	var focus := style_box(bg, TEXT_PRIMARY.lerp(Color.TRANSPARENT, 0.55), 3, 4, 16, 18, 12)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_pressed_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.add_theme_constant_override("outline_size", 0)


static func apply_hotbar_slot(btn: Button, active: bool) -> void:
	var bg := GOLD_ACTIVE if active else PARCHMENT
	var border := Color.WHITE if active else INK
	var bottom := 4
	btn.add_theme_stylebox_override("normal", style_box(bg, border, 3, bottom, 10, 4, 4))
	btn.add_theme_stylebox_override("hover", style_box(GOLD_ACTIVE if active else PARCHMENT_EDGE, border, 3, bottom, 10, 4, 4))
	btn.add_theme_stylebox_override("pressed", style_box(GOLD_ACTIVE, INK, 3, 2, 10, 4, 6))
	btn.add_theme_stylebox_override("disabled", style_box(bg, border, 3, bottom, 10, 4, 4))
	btn.add_theme_stylebox_override("focus", style_box(bg, GOLD, 3, bottom, 10, 4, 4))
	btn.add_theme_color_override("font_color", INK)
	btn.add_theme_color_override("font_hover_color", INK)
	btn.add_theme_color_override("font_pressed_color", INK)
	btn.add_theme_color_override("font_disabled_color", INK)
	btn.add_theme_constant_override("outline_size", 0)


static func apply_progress_bar(bar: ProgressBar) -> void:
	bar.add_theme_stylebox_override("background", style_box(TRACK_BROWN, INK, 2, 2, 7, 0, 0))
	bar.add_theme_stylebox_override("fill", style_box(FILL_GREEN, INK, 0, 0, 5, 0, 0))
