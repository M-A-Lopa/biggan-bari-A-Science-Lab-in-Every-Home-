extends Button

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")

@export var menu_theme: String = "amber": set = set_menu_theme
@export var title_text: String = "": set = set_title_text
@export var subtitle_text: String = "": set = set_subtitle_text
@export var icon_text: String = "●": set = set_icon_text
@export var badge_text: String = "": set = set_badge_text

@onready var _icon_frame: PanelContainer = $Row/IconFrame
@onready var _icon_label: Label = $Row/IconFrame/IconLabel
@onready var _title_label: Label = $Row/TextVBox/TitleLabel
@onready var _subtitle_label: Label = $Row/TextVBox/SubtitleLabel
@onready var _badge_label: Label = $Row/BadgeLabel
@onready var _chevron_label: Label = $Row/ChevronLabel


func _ready() -> void:
	custom_minimum_size = Vector2(0, 76)
	text = ""
	_apply_all()


func set_menu_theme(v: String) -> void:
	menu_theme = v
	if is_inside_tree():
		_apply_all()


func set_title_text(v: String) -> void:
	title_text = v
	if is_inside_tree() and _title_label != null:
		_title_label.text = v


func set_subtitle_text(v: String) -> void:
	subtitle_text = v
	if is_inside_tree() and _subtitle_label != null:
		_subtitle_label.text = v
		_subtitle_label.visible = v != ""


func set_icon_text(v: String) -> void:
	icon_text = v
	if is_inside_tree() and _icon_label != null:
		_icon_label.text = v


func set_badge_text(v: String) -> void:
	badge_text = v
	if is_inside_tree() and _badge_label != null:
		_badge_label.text = v
		_badge_label.visible = v.strip_edges() != ""
		_chevron_label.visible = not _badge_label.visible


func _apply_all() -> void:
	BBTheme.apply_dashboard_menu_item(self, menu_theme)
	var th: Dictionary = BBTheme.menu_theme(menu_theme)
	var icon_bg: Color = th["icon_bg"]
	var icon_fg: Color = th["icon_fg"]
	var title_col: Color = th["title"]
	var border: Color = th["border"]

	if _icon_frame != null:
		var sb := BBTheme.style_box(icon_bg, border, 0, 0, 14, 8, 8)
		_icon_frame.add_theme_stylebox_override("panel", sb)

	if _icon_label != null:
		_icon_label.text = icon_text
		_icon_label.add_theme_color_override("font_color", icon_fg)

	if _title_label != null:
		_title_label.text = title_text
		_title_label.add_theme_color_override("font_color", title_col)

	if _subtitle_label != null:
		_subtitle_label.text = subtitle_text
		_subtitle_label.add_theme_color_override("font_color", BBTheme.TEXT_SECONDARY)
		_subtitle_label.visible = subtitle_text != ""

	if _badge_label != null:
		_badge_label.text = badge_text
		_badge_label.visible = badge_text.strip_edges() != ""
		var badge_sb := BBTheme.style_box(Color("6B4226"), Color("6B4226"), 0, 0, 999, 10, 2)
		_badge_label.add_theme_stylebox_override("normal", badge_sb)
		_badge_label.add_theme_color_override("font_color", Color("FFF9EE"))

	if _chevron_label != null:
		_chevron_label.visible = badge_text.strip_edges() == ""
		_chevron_label.add_theme_color_override("font_color", BBTheme.TEXT_MUTED)
