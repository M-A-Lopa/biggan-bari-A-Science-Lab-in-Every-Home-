extends Control
## Base for simple dashboard pages: cream page, gold band with a back button, scrolling content, toast.
## Extend it, call build_page() in _ready(), then fill `band` and `content`.

const DASHBOARD_SCENE := "res://scenes/dashboard/student_dashboard.tscn"
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const BOLD_FONT := preload("res://assets/fonts/HindSiliguri-Bold.ttf")

var band: VBoxContainer
var top_row: HBoxContainer
var content: VBoxContainer
var scroll: ScrollContainer
var _toast_holder: CenterContainer
var _toast_label: Label
var _toast_tween: Tween


func build_page(title: String, subtitle: String) -> void:
	BBTheme.apply_base_theme(self)
	var bg := ColorRect.new()
	bg.color = UI.C_PAGE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 12)
	scroll.add_child(main)

	var band_panel := PanelContainer.new()
	band_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	band_panel.add_theme_stylebox_override("panel", UI.band_box())
	main.add_child(band_panel)
	band = VBoxContainer.new()
	band.add_theme_constant_override("separation", 10)
	band_panel.add_child(band)

	top_row = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	band.add_child(top_row)
	var back := Button.new()
	back.name = "BackButton"
	back.text = "‹"
	back.accessibility_name = "ফিরে যাও"
	back.custom_minimum_size = Vector2(44, 44)
	back.add_theme_font_size_override("font_size", 26)
	UI.plain_btn(back, UI.C_CARD, UI.C_INK)
	back.pressed.connect(go_back)
	top_row.add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	top_row.add_child(titles)
	titles.add_child(bold(title, 20))
	titles.add_child(UI.label(subtitle, 12, UI.C_AVATAR_TEXT))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 28)
	main.add_child(margin)
	content = VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	_toast_holder = CenterContainer.new()
	_toast_holder.visible = false
	_toast_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_holder.offset_top = -90
	_toast_holder.offset_bottom = -30
	add_child(_toast_holder)
	var toast_panel := PanelContainer.new()
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", UI.box(UI.C_TOAST, UI.C_TOAST, 0, 999, 18, 10))
	_toast_holder.add_child(toast_panel)
	_toast_label = UI.fit_label("", 14, Color("FFF9EE"))
	toast_panel.add_child(_toast_label)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	get_tree().change_scene_to_file(DASHBOARD_SCENE)


func bold(text: String, size_px: int, color: Color = UI.C_INK) -> Label:
	var l := UI.label(text, size_px, color)
	l.add_theme_font_override("font", BOLD_FONT)
	return l


## Same raised pastel button as the rest of the app: darkens on hover, sinks when pressed.
func action_btn(text: String, variant: String) -> Button:
	var b := Button.new()
	b.text = text
	BBTheme.apply_pastel_btn(b, variant)
	b.add_theme_font_override("font", BOLD_FONT)
	b.add_theme_font_size_override("font_size", 15)
	b.custom_minimum_size = Vector2(0, 48)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


func toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_holder.visible = true
	_toast_holder.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_holder, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast_holder, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(_toast_holder.hide)
