extends Control
## Student-to-tutor chat with Bondhu Bot, shown on top of any screen:
##   var chat := BONDHU_CHAT.instantiate()
##   add_child(chat)
##   chat.closed.connect(chat.queue_free)
## Every new instance starts fresh with the greeting. Text questions only.
## Opened from a lab or a mission? Call set_context() so the AI looks there first.

signal closed

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const ChatUI := preload("res://scripts/utilities/chat_ui.gd")
const Tutor := preload("res://scripts/bondhu_bot/bondhu_tutor.gd")
const Talk := preload("res://scripts/bondhu_bot/tutor_talk.gd")
const CHIP_THEMES := ["sky", "amber", "mint", "peach"]

@onready var _root: VBoxContainer = %Root
@onready var _header: PanelContainer = %Header
@onready var _scroller: ScrollContainer = %Scroller
@onready var _messages: VBoxContainer = %Messages
@onready var _chips: HBoxContainer = %Chips
@onready var _chip_scroller: ScrollContainer = %ChipScroller
@onready var _input: LineEdit = %Input
@onready var _send: Button = %SendBtn
@onready var _back: Button = %BackBtn

var _tutor := Tutor.new()
var _thinking := false


func _ready() -> void:
	_style()
	_back.pressed.connect(func(): closed.emit())
	_send.pressed.connect(func(): _ask(_input.text))
	_input.text_submitted.connect(_ask)
	_messages.add_child(ChatUI.date_pill("আজ"))
	_add_message(Talk.GREETING, false)
	_set_chips(Talk.STARTERS)
	BondhuAI.refresh()


func set_context(source: String, chapter_id: String, activity_id: String) -> void:
	_tutor.context = {"source": source, "chapter_id": chapter_id, "activity_id": activity_id}


func _process(_delta: float) -> void:
	# Keep the question box above the phone keyboard.
	var lift := 0.0
	var window_h := float(get_window().size.y)
	if window_h > 0.0 and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		lift = -DisplayServer.virtual_keyboard_get_height() / window_h * get_viewport_rect().size.y
	if not is_equal_approx(_root.offset_bottom, lift):
		_root.offset_bottom = lift
		_scroll_to_end()


func _ask(raw: String) -> void:
	var question := raw.strip_edges()
	if question == "" or _thinking:
		return
	_thinking = true
	_input.clear()
	_send.disabled = true
	_chip_scroller.hide()
	_add_message(question, true)
	var typing := ChatUI.typing_row()
	typing.name = "Typing"
	_messages.add_child(typing)
	_scroll_to_end()
	var asked_ms := Time.get_ticks_msec()
	var answer: Dictionary = await _tutor.answer(question)
	if not is_inside_tree():
		return
	var pause := clampf(str(answer["text"]).length() * 0.008, 0.9, 1.8) - (Time.get_ticks_msec() - asked_ms) / 1000.0
	if pause > 0.0:
		await get_tree().create_timer(pause).timeout
	_messages.remove_child(typing)
	typing.queue_free()
	_add_message(answer["text"], false)
	_set_chips(answer["chips"])
	_send.disabled = false
	_thinking = false


func _add_message(text: String, from_student: bool) -> void:
	var t := Time.get_time_dict_from_system()
	var hour := int(t["hour"]) % 12
	var time_text: String = BanglaUtils.to_bangla_digits("%d:%02d" % [hour if hour != 0 else 12, t["minute"]])
	var row := ChatUI.message_row(text, from_student, time_text, get_viewport_rect().size.x * 0.81)
	_messages.add_child(row)
	row.modulate.a = 0.0
	create_tween().tween_property(row, "modulate:a", 1.0, 0.2)
	_scroll_to_end()


func _set_chips(questions: Array) -> void:
	UI.clear(_chips)
	for i in questions.size():
		var chip := ChatUI.question_chip(questions[i], CHIP_THEMES[i % CHIP_THEMES.size()])
		chip.pressed.connect(_ask.bind(str(questions[i])))
		_chips.add_child(chip)
	_chip_scroller.scroll_horizontal = 0
	_chip_scroller.visible = not questions.is_empty()
	_scroll_to_end()


func _scroll_to_end() -> void:
	# Wrapped labels need two frames before the list knows its final height.
	await get_tree().process_frame
	await get_tree().process_frame
	_scroller.scroll_vertical = int(_scroller.get_v_scroll_bar().max_value)


func _style() -> void:
	var th := Theme.new()
	th.default_font = ChatUI.REGULAR_FONT
	theme = th
	var band := UI.band_box()
	band.content_margin_left = 12
	band.content_margin_right = 12
	band.content_margin_top = 10
	band.content_margin_bottom = 10
	band.shadow_color = ChatUI.SHADOW
	band.shadow_size = 6
	_header.add_theme_stylebox_override("panel", band)
	%AvatarSlot.add_child(ChatUI.avatar(52))
	UI.plain_btn(_back, BBTheme.BG_CARD, BBTheme.TEXT_PRIMARY, Color("E8C592"))
	%BotName.add_theme_color_override("font_color", UI.C_INK)
	%BotNote.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)

	var tray := UI.box(BBTheme.BG_CARD, UI.C_CARD_BORDER, 0, 0, 12, 10)
	tray.border_width_top = 1
	%Composer.add_theme_stylebox_override("panel", tray)
	_input.add_theme_stylebox_override("normal", ChatUI.raised_box(Color.WHITE, ChatUI.STUDENT_EDGE, 24, 18, 8))
	_input.add_theme_stylebox_override("focus", ChatUI.raised_box(Color.WHITE, BBTheme.TEAL, 24, 18, 8))
	_input.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	_input.add_theme_color_override("font_placeholder_color", BBTheme.TEXT_SECONDARY)
	_input.add_theme_color_override("caret_color", BBTheme.TEXT_PRIMARY)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var fill := BBTheme.TEAL
		if st == "pressed":
			fill = fill.darkened(0.1)
		elif st == "disabled":
			fill = fill.lerp(BBTheme.BG_CARD, 0.5)
		_send.add_theme_stylebox_override(st, ChatUI.raised_box(fill, fill.darkened(0.22), 999, 0, 0))
	_send.draw.connect(_draw_send_icon)


## Paper plane.
func _draw_send_icon() -> void:
	var c := _send.size * 0.5 + Vector2(-1, -1)
	for shape in [
		[Vector2(13, -12), Vector2(-13, -1), Vector2(-4, 3)],
		[Vector2(13, -12), Vector2(-1, 5), Vector2(5, 13)],
		[Vector2(-4, 5), Vector2(0, 8), Vector2(-4, 13)],
	]:
		_send.draw_colored_polygon(PackedVector2Array(shape.map(func(p): return c + p)), Color.WHITE)
