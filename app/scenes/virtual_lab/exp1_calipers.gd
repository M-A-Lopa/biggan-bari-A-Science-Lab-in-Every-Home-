extends Control
## Experiment 1, slide calipers (from Hasibul's Experiment1 prototype).
## The student measures a cylinder on the calipers, fills in the table and the volume
## by hand, and calipers_checker.gd checks each step. Nothing is ever filled in for them.

signal back_requested
signal bot_requested
## report: {param_values, observations, student_calculations, post_lab_answers}
signal submitted(report: Dictionary)

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const Checker := preload("res://scripts/utilities/calipers_checker.gd")
const CaliperView := preload("res://scenes/virtual_lab/caliper_view.gd")
const VernierLens := preload("res://scenes/virtual_lab/vernier_lens.gd")
const BONDHU_FLOAT := preload("res://scenes/components/bondhu_bot_float.tscn")
const REGULAR := preload("res://assets/fonts/HindSiliguri-Regular.ttf")
const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const APPARATUS := preload("res://assets/illustrations/virtual_lab/exp1_apparatus.jpg")
const ZERO_ERROR := preload("res://assets/illustrations/virtual_lab/exp1_zero_error.jpg")
const CYLINDER := preload("res://assets/illustrations/virtual_lab/exp1_cylinder.jpg")

const JAW_MAX := 600
const GOOD := Color("4B8B4B")
const BAD_LINE := Color("D98A8A")
const GOOD_LINE := Color("96C796")
const STEPS := ["উদ্দেশ্য", "যন্ত্রপাতি", "সিমুলেশন", "ছক", "হিসাব", "কুইজ"]
const ZERO_CHOICES := [[0, "নেই (0.00 cm)"], [2, "ধনাত্মক (+0.02 cm)"], [-2, "ঋণাত্মক (−0.02 cm)"]]
const QUIZ := [
	{"id": "q1", "text": "ধনাত্মক যান্ত্রিক ত্রুটি (+0.02 cm) থাকলে প্রকৃত পাঠ পেতে কী করতে হয়?",
		"options": [["add", "ত্রুটি যোগ করতে হয়"], ["sub", "ত্রুটি বিয়োগ করতে হয়"]]},
	{"id": "q2", "text": "ভার্নিয়ার স্কেলের ১০ ঘর যদি প্রধান স্কেলের ৯ ঘরের (9 mm) সমান হয়, তবে VC কত?",
		"options": [["0.01", "0.01 cm (0.1 mm)"], ["0.1", "0.1 cm (1 mm)"]]},
]

@onready var _page: VBoxContainer = %Page
@onready var _content: VBoxContainer = %Content
@onready var _scroller: ScrollContainer = %Scroller

var _object := "A"
var _diameter := false
var _zero := 0
var _jaw := 460
## What was typed, kept separately for each cylinder and zero error.
var _typed := {}
var _quiz := {}
var _sent := false

var _caliper: CaliperView
var _lens: VernierLens
var _slider: HSlider
var _touch_hint: Label
var _length_btn: Button
var _diameter_btn: Button
var _table_note: Label
var _fields := {}
var _feedback: PanelContainer
var _submit_btn: Button
var _submit_msg: PanelContainer
var _step_tags: Array[PanelContainer] = []
var _step_panels: Array[Control] = []


func _ready() -> void:
	theme = _make_theme()
	_build_header()
	_build_objective()
	_build_apparatus()
	_build_simulation()
	_build_table()
	_build_calculation()
	_build_bot_hint()
	_build_quiz()
	_build_submit()
	_load_typed()
	_refresh()
	_scroller.get_v_scroll_bar().value_changed.connect(func(_v): _mark_step.call_deferred())
	_mark_step.call_deferred()


func _process(_delta: float) -> void:
	# Keep the answer boxes above the phone keyboard.
	var lift := 0.0
	var window_h := float(get_window().size.y)
	if window_h > 0.0 and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		lift = -DisplayServer.virtual_keyboard_get_height() / window_h * get_viewport_rect().size.y
	if not is_equal_approx(_page.offset_bottom, lift):
		_page.offset_bottom = lift
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and _scroller.is_ancestor_of(focused):
			_scroller.ensure_control_visible.call_deferred(focused)


# --- Simulation ---

func _true_size() -> int:
	return Checker.OBJECTS[_object]["diameter" if _diameter else "length"]


func _set_jaw(value: int) -> void:
	# The jaws can't close past the object.
	_jaw = clampi(value, _true_size(), JAW_MAX)
	_refresh()


func _refresh() -> void:
	_jaw = maxi(_jaw, _true_size())
	_caliper.show_state(_jaw, _true_size(), _zero, _diameter)
	_lens.show_reading(_jaw + _zero)
	_slider.set_value_no_signal(_jaw)
	var touching := _jaw == _true_size()
	_touch_hint.text = "সঠিকভাবে লেগেছে ✓" if touching else "চোয়াল খোলা"
	_touch_hint.add_theme_color_override("font_color", GOOD if touching else BBTheme.TEXT_SECONDARY)
	_style_btn(_length_btn, BBTheme.BG_SECONDARY if _diameter else BBTheme.PASTEL_BLUE, 14)
	_style_btn(_diameter_btn, BBTheme.PASTEL_BLUE if _diameter else BBTheme.BG_SECONDARY, 14)


func _set_diameter(on: bool) -> void:
	_diameter = on
	_refresh()


func _set_setup(object_id: String, zero: int) -> void:
	_object = object_id
	_zero = zero
	_load_typed()
	_refresh()


# --- Student answers ---

func _typed_now() -> Dictionary:
	return _typed.get_or_add("%s/%d" % [_object, _zero], {})


func _load_typed() -> void:
	var typed := _typed_now()
	for key in _fields:
		_fields[key].text = typed.get(key, "")
		_style_field(_fields[key], BBTheme.BORDER_SOFT)
	_feedback.hide()
	_table_note.text = "এই ছক: %s · শূন্য ত্রুটি %s" % [Checker.OBJECTS[_object]["name"], _signed_cm(_zero)]
	if _zero != 0:
		_table_note.text += "\nশেষ ঘরে শূন্য ত্রুটি সংশোধন করা প্রকৃত পাঠ লেখো।"


## The numbers in the boxes, Bangla or English digits. Empty or unreadable boxes are left out.
func _entries() -> Dictionary:
	var out := {}
	for key in _fields:
		var parsed: Dictionary = BanglaUtils.parse_student_number_and_unit(_fields[key].text)
		if parsed["ok"]:
			out[key] = parsed["value"]
	return out


func _check_work() -> void:
	var entries := _entries()
	if entries.size() < Checker.FIELDS.size():
		for key in _fields:
			_style_field(_fields[key], BBTheme.BORDER_SOFT if entries.has(key) else BAD_LINE)
		_show_message(_feedback, "ছক ও হিসাবের সবগুলো ঘর নিজে সংখ্যা লিখে পূরণ করো।", false)
		return
	var wrong := Checker.check(entries, _object, _zero)
	for key in _fields:
		_style_field(_fields[key], BAD_LINE if wrong.has(key) else GOOD_LINE)
	if wrong.is_empty():
		_show_message(_feedback, "দারুণ! তোমার সব পাঠ ও আয়তনের হিসাব সঠিক হয়েছে।", true)
	else:
		_show_message(_feedback, "আবার একটু যাচাই করো:\n• " + "\n• ".join(PackedStringArray(wrong.values())), false)


func _submit() -> void:
	if _sent:
		return
	var entries := _entries()
	if entries.size() < Checker.FIELDS.size() or _quiz.size() < QUIZ.size():
		_show_message(_submit_msg, "জমা দেওয়ার আগে ছক, হিসাব ও দুটি প্রশ্নের উত্তর পূরণ করো।", false)
		return
	var wrong := Checker.check(entries, _object, _zero)
	var shown := func(key: String, unit: String) -> String:
		return "%s%s %s" % [entries[key], unit, "✗" if wrong.has(key) else "✓"]
	var quiz_right := 0
	for q in QUIZ:
		if _quiz[q["id"]] == Checker.QUIZ[q["id"]]:
			quiz_right += 1
	_sent = true
	submitted.emit({
		"param_values": {"object": _object, "zero_error_cm": _zero / 100.0},
		"observations": [
			{"measure": "L", "M_cm": entries["LM"], "V": entries["LV"], "reading_cm": entries["LL"]},
			{"measure": "d", "M_cm": entries["DM"], "V": entries["DV"], "reading_cm": entries["DD"]},
		],
		# The teacher dashboard lists these as "name = value".
		"student_calculations": {
			"দৈর্ঘ্য L": shown.call("LL", " cm"),
			"ব্যাস d": shown.call("DD", " cm"),
			"ব্যাসার্ধ r": shown.call("R", " cm"),
			"আয়তন V": shown.call("V", " cm³"),
			"কুইজ": "%d/%d" % [quiz_right, QUIZ.size()],
		},
		"post_lab_answers": _quiz.duplicate(),
	})
	_submit_btn.disabled = true
	_submit_btn.text = "জমা হয়েছে ✓"
	var msg := "তোমার ল্যাব রিপোর্ট সংরক্ষিত হয়েছে। ইন্টারনেট এলে শিক্ষকের কাছে পাঠানো হবে।\n"
	msg += "পাঠ ও হিসাব: %s। কুইজ: %sটির মধ্যে %sটি সঠিক।" % [
		"সব সঠিক" if wrong.is_empty() else "%sটি ঘরে ভুল আছে" % BanglaUtils.to_bangla_digits(wrong.size()),
		BanglaUtils.to_bangla_digits(QUIZ.size()), BanglaUtils.to_bangla_digits(quiz_right)]
	_show_message(_submit_msg, msg, true)
	_scroller.ensure_control_visible.call_deferred(_submit_msg)


# --- Page sections ---

func _build_header() -> void:
	var sb := UI.box(BBTheme.BG_SECONDARY, _soft(), 0, 0, 12, 10)
	sb.border_width_bottom = 1
	%Header.add_theme_stylebox_override("panel", sb)
	_style_btn(%BackBtn, BBTheme.PASTEL_BLUE, 14)
	%BackBtn.pressed.connect(func(): back_requested.emit())
	%Titles.add_child(_centered(UI.label("অধ্যায় ১ • পরীক্ষা ১", 12, BBTheme.TEXT_SECONDARY)))
	%Titles.add_child(_centered(_bold("স্লাইড ক্যালিপার্স", 18)))

	var strip := UI.box(BBTheme.BG_CARD, _soft(), 0, 0, 6, 4)
	strip.border_width_bottom = 1
	%Steps.add_theme_stylebox_override("panel", strip)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 1)
	%Steps.add_child(row)
	for i in STEPS.size():
		if i > 0:
			row.add_child(UI.fit_label("→", 11, BBTheme.TEXT_MUTED))
		var tag := PanelContainer.new()
		tag.add_child(UI.fit_label(STEPS[i], 11, BBTheme.TEXT_SECONDARY))
		row.add_child(tag)
		_step_tags.append(tag)


## Highlights the section being read.
func _mark_step() -> void:
	var line := _scroller.global_position.y + _scroller.size.y * 0.4
	var current := 0
	for i in _step_panels.size():
		if _step_panels[i].global_position.y <= line:
			current = i
	var bar := _scroller.get_v_scroll_bar()
	if bar.value > 0.0 and bar.value + bar.page >= bar.max_value - 2.0:
		current = _step_panels.size() - 1
	for i in _step_tags.size():
		var on := i == current
		_step_tags[i].add_theme_stylebox_override("panel", UI.box(BBTheme.PASTEL_PEACH if on else Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 5, 0))
		var l: Label = _step_tags[i].get_child(0)
		l.add_theme_font_override("font", BOLD if on else REGULAR)
		l.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY if on else BBTheme.TEXT_SECONDARY)


func _build_objective() -> void:
	var col := _section("১. উদ্দেশ্য (Objective)", BBTheme.PASTEL_BLUE)
	col.add_child(_rich("স্লাইড ক্যালিপার্স ব্যবহার করে একটি ধাতব সিলিন্ডারের [b]দৈর্ঘ্য (L)[/b] ও [b]ব্যাস (d)[/b] নির্ণয় করা, ভার্নিয়ার ধ্রুবক ও যান্ত্রিক ত্রুটি বোঝা এবং সিলিন্ডারের [b]আয়তন (V)[/b] হিসাব করা।"))


func _build_apparatus() -> void:
	var col := _section("২. যন্ত্রপাতি ও নির্দেশনা", Color.TRANSPARENT)
	col.add_child(_picture(APPARATUS, "স্লাইড ক্যালিপার্স ও সিলিন্ডার A, B"))
	for item in ["স্লাইড ক্যালিপার্স (ভার্নিয়ার ধ্রুবক, VC = 0.01 cm)", "ধাতব সিলিন্ডার (A অথবা B)",
			"প্রধান স্কেল ও ভার্নিয়ার স্কেল পাঠ পড়ে [b]নিজেই[/b] ছক ও হিসাব পূরণ করো।"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		var dot := UI.fit_label("•", 14, BBTheme.TEXT_SECONDARY)
		dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(dot)
		row.add_child(_rich(item))
		col.add_child(row)


func _build_simulation() -> void:
	var col := _section("৩. সিমুলেশন ও নিয়ন্ত্রণ", BBTheme.PASTEL_PEACH, "VC = 0.01 cm")

	var objects := []
	for id in Checker.OBJECTS:
		objects.append([id, Checker.OBJECTS[id]["name"]])
	var object_pick := _dropdown(objects, func(id): _set_setup(id, _zero))
	object_pick.name = "ObjectPick"
	col.add_child(_labelled_row("বস্তু বেছে নাও:", object_pick))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_length_btn = _button("দৈর্ঘ্য (L) মাপো", _set_diameter.bind(false))
	_diameter_btn = _button("ব্যাস (d) মাপো", _set_diameter.bind(true))
	tabs.add_child(_length_btn)
	tabs.add_child(_diameter_btn)
	col.add_child(tabs)

	var stage := _box_col(UI.box(BBTheme.BG_SECONDARY, _soft(), 1, 12, 7, 7), 8)
	col.add_child(stage[0])
	var desk := _box_col(UI.box(Color("F0DFC8"), _soft(), 1, 12, 2, 4), 2)
	stage[1].add_child(desk[0])
	_caliper = CaliperView.new()
	_caliper.jaw_dragged.connect(_set_jaw)
	desk[1].add_child(_caliper)
	desk[1].add_child(_centered(UI.label("💡 ভার্নিয়ার চোয়ালটি আঙুল দিয়ে ডানে-বামে টেনে সরাও!", 12, BBTheme.TEXT_SECONDARY)))
	var lens := _box_col(UI.box(BBTheme.BG_CARD, Color("9CB8CE"), 2, 10, 7, 6), 3)
	stage[1].add_child(lens[0])
	lens[1].add_child(_bold("ম্যাগনিফাইড স্কেল পাঠ (cm)", 12, BBTheme.TEXT_SECONDARY))
	_lens = VernierLens.new()
	lens[1].add_child(_lens)

	var head := HBoxContainer.new()
	head.add_child(_bold("ভার্নিয়ার স্লাইডার সরাও", 13))
	_touch_hint = UI.fit_label("", 13, BBTheme.TEXT_SECONDARY)
	_touch_hint.add_theme_font_override("font", BOLD)
	head.add_child(_touch_hint)
	col.add_child(head)
	_slider = HSlider.new()
	_slider.max_value = JAW_MAX
	_slider.custom_minimum_size = Vector2(0, 30)
	_slider.scrollable = false
	_slider.value_changed.connect(func(v: float): _set_jaw(int(v)))
	col.add_child(_slider)
	var nudges := HBoxContainer.new()
	nudges.add_theme_constant_override("separation", 6)
	for item in [["− 0.01 cm", func(): _set_jaw(_jaw - 1), 1.0],
			["বস্তুর সাথে লাগাও", func(): _set_jaw(_true_size()), 1.3],
			["+ 0.01 cm", func(): _set_jaw(_jaw + 1), 1.0]]:
		var b := _button(item[0], item[1])
		b.size_flags_stretch_ratio = item[2]
		_style_btn(b, BBTheme.PASTEL_BUTTER, 13)
		nudges.add_child(b)
	col.add_child(nudges)

	var zero_pick := _dropdown(ZERO_CHOICES, func(z): _set_setup(_object, z))
	zero_pick.name = "ZeroPick"
	col.add_child(_labelled_row("যান্ত্রিক শূন্য ত্রুটি:", zero_pick))
	col.add_child(_picture(ZERO_ERROR, "ধনাত্মক ও ঋণাত্মক যান্ত্রিক শূন্য ত্রুটির চিত্র"))


func _build_table() -> void:
	var col := _section("৪. পর্যবেক্ষণ ছক", BBTheme.PASTEL_BLUE)
	col.add_child(UI.label("সিমুলেটর তোমার জন্য উত্তর পূরণ করবে না। ম্যাগনিফাইড স্কেল দেখে নিচের মানগুলো নিজে বসাও:", 14, BBTheme.TEXT_SECONDARY))
	_table_note = _bold("", 13)
	col.add_child(_table_note)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	col.add_child(grid)
	for text in ["মাত্রা", "M (cm)", "V (সমাপতন)", "পাঠ =\nM + V×VC"]:
		grid.add_child(_cell(_centered(_bold(text, 12)), BBTheme.BG_SECONDARY))
	for row in [["দৈর্ঘ্য (L)", "LM", "LV", "LL"], ["ব্যাস (d)", "DM", "DV", "DD"]]:
		grid.add_child(_cell(_centered(_bold(row[0], 12)), BBTheme.BG_CARD))
		for i in 3:
			grid.add_child(_cell(_field(row[i + 1], ["যেমন 3.5", "0–9", "cm"][i], true), BBTheme.BG_CARD))


func _build_calculation() -> void:
	var col := _section("৫. হিসাব (Calculation)", BBTheme.PASTEL_BUTTER)
	var crop := AtlasTexture.new()
	crop.atlas = CYLINDER
	crop.region = Rect2(90, 120, 900, 850)
	col.add_child(_picture(crop, "সিলিন্ডারের দৈর্ঘ্য L ও ব্যাস d চিত্র"))
	var formula := _box_col(UI.box(BBTheme.BG_SECONDARY, _soft(), 1, 10, 8, 7), 0)
	formula[1].add_child(_centered(_bold("V = π × (d / 2)² × L   (π ≈ 3.1416)", 15)))
	col.add_child(formula[0])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for item in [["R", "ব্যাসার্ধ, r = d/2 (cm):"], ["V", "আয়তন, V (cm³):"]]:
		var part := VBoxContainer.new()
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.add_theme_constant_override("separation", 3)
		part.add_child(_bold(item[1], 13))
		part.add_child(_field(item[0], "নিজে হিসাব করো", false))
		row.add_child(part)
	col.add_child(row)
	var check := _button("আমার হিসাব যাচাই করো", _check_work)
	check.name = "CheckBtn"
	check.custom_minimum_size.y = 46
	_style_btn(check, BBTheme.PASTEL_PEACH, 15)
	col.add_child(check)
	_feedback = _message_box()
	col.add_child(_feedback)


func _build_bot_hint() -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(BBTheme.BG_SECONDARY, Color("9EC5E5"), 2, 16, 10, 8))
	_content.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(74, 104)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot)
	var bot := BONDHU_FLOAT.instantiate()
	bot.messages = PackedStringArray()
	bot.bot_height = 84.0
	bot.bob_height = 5.0
	bot.keep_on_screen = false
	bot.custom_minimum_size = Vector2.ZERO
	bot.tapped.connect(func(): bot_requested.emit())
	slot.add_child(bot)
	bot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text := _rich("[b]বন্ধু বট হিন্ট:[/b] ভার্নিয়ার স্কেলের কোন দাগটি প্রধান স্কেলের দাগের সাথে ঠিক সোজা মিলে গেছে তা খুঁজো! সেটাই তোমার [b]V[/b]।\n[b]আরও জানতে আমাকে ছুঁয়ে দাও।[/b]", BBTheme.TEXT_PRIMARY)
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)


func _build_quiz() -> void:
	var col := _section("৬. ল্যাব-পরবর্তী প্রশ্ন", Color.TRANSPARENT)
	for i in QUIZ.size():
		var q: Dictionary = QUIZ[i]
		col.add_child(_rich("[b]প্রশ্ন %s:[/b] %s" % [BanglaUtils.to_bangla_digits(i + 1), q["text"]], BBTheme.TEXT_PRIMARY))
		var group := ButtonGroup.new()
		for option in q["options"]:
			var radio := CheckBox.new()
			radio.name = "%s_%s" % [q["id"], str(option[0]).replace(".", "_")]
			radio.text = option[1]
			radio.button_group = group
			radio.custom_minimum_size = Vector2(0, 38)
			radio.mouse_filter = Control.MOUSE_FILTER_PASS
			radio.pressed.connect(func(): _quiz[q["id"]] = option[0])
			col.add_child(radio)


func _build_submit() -> void:
	_submit_btn = _button("ল্যাব রিপোর্ট জমা দাও", _submit)
	_submit_btn.custom_minimum_size.y = 50
	_style_btn(_submit_btn, BBTheme.PASTEL_MINT, 16)
	_content.add_child(_submit_btn)
	_submit_msg = _message_box()
	_content.add_child(_submit_msg)


# --- Small builders ---

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = REGULAR
	th.default_font_size = 14
	th.set_font("bold_font", "RichTextLabel", BOLD)
	for type in ["OptionButton", "CheckBox", "Button", "PopupMenu"]:
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			th.set_color(c, type, BBTheme.TEXT_PRIMARY)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		th.set_stylebox(state, "OptionButton", UI.box(BBTheme.BG_SECONDARY, BBTheme.BORDER_SOFT, 1, 10, 10, 6))
		th.set_stylebox(state, "CheckBox", UI.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 2, 2))
	th.set_icon("arrow", "OptionButton", _icon(14, "<path d='M2 5l5 5 5-5' fill='none' stroke='#594B3D' stroke-width='2'/>"))
	th.set_stylebox("panel", "PopupMenu", UI.box(BBTheme.BG_CARD, BBTheme.BORDER_SOFT, 1, 10, 6, 6))
	th.set_stylebox("hover", "PopupMenu", UI.box(BBTheme.PASTEL_BLUE, BBTheme.PASTEL_BLUE, 0, 8, 4, 2))
	th.set_constant("v_separation", "PopupMenu", 12)
	var ring := "<circle cx='10' cy='10' r='8' fill='#FFFDF7' stroke='#806F5C' stroke-width='1.8'/>"
	for type in ["CheckBox", "PopupMenu"]:
		th.set_icon("radio_unchecked", type, _icon(20, ring))
		th.set_icon("radio_checked", type, _icon(20, ring + "<circle cx='10' cy='10' r='4.5' fill='#C27F2F'/>"))
	th.set_stylebox("slider", "HSlider", UI.box(Color("EBD9BF"), Color("EBD9BF"), 0, 4, 0, 4))
	var knob := _icon(26, "<circle cx='13' cy='13' r='11' fill='#D49B54' stroke='#FFFDF7' stroke-width='2'/>")
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		th.set_icon(state, "HSlider", knob)
	for state in ["grabber_area", "grabber_area_highlight"]:
		th.set_stylebox(state, "HSlider", UI.box(Color("D49B54"), Color("D49B54"), 0, 4, 0, 4))
	return th


func _icon(px: int, svg_body: String) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>%s</svg>" % [px, px, svg_body], 3.0)
	var tex := ImageTexture.create_from_image(img)
	tex.set_size_override(Vector2i(px, px))
	return tex


func _section(title: String, accent: Color, badge: String = "") -> VBoxContainer:
	var sb := UI.box(BBTheme.BG_CARD, _soft(), 1, 16, 12, 12)
	if accent.a > 0.0:
		sb.border_color = accent.darkened(0.06)
		sb.border_width_top = 5
	sb.shadow_color = Color(BBTheme.TEXT_PRIMARY, 0.08)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	var made := _box_col(sb, 8)
	_content.add_child(made[0])
	_step_panels.append(made[0])
	var head := HBoxContainer.new()
	head.add_child(_bold(title, 16))
	if badge != "":
		var chip := UI.chip(badge, BBTheme.PASTEL_BLUE, BBTheme.TEXT_PRIMARY)
		(chip.get_child(0) as Label).add_theme_font_override("font", BOLD)
		head.add_child(chip)
	made[1].add_child(head)
	return made[1]


## [PanelContainer, VBoxContainer inside it]
func _box_col(sb: StyleBox, separation: int) -> Array:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	p.add_child(v)
	return [p, v]


func _picture(tex: Texture2D, description: String) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", UI.box(BBTheme.BG_SECONDARY, BBTheme.BG_SECONDARY, 0, 12, 0, 0))
	var img := TextureRect.new()
	img.texture = tex
	img.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.accessibility_name = description
	frame.add_child(img)
	return frame


func _labelled_row(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_bold(text, 13))
	row.add_child(control)
	return row


func _dropdown(choices: Array, picked: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(0, 40)
	o.mouse_filter = Control.MOUSE_FILTER_PASS
	for c in choices:
		o.add_item(c[1])
	o.item_selected.connect(func(i: int): picked.call(choices[i][0]))
	return o


func _cell(child: Control, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(60, 44)
	p.add_theme_stylebox_override("panel", UI.box(bg, _soft(), 1, 0, 4, 4))
	p.add_child(child)
	return p


func _field(key: String, hint: String, centered: bool) -> LineEdit:
	var f := LineEdit.new()
	f.name = "Field_" + key
	f.placeholder_text = hint
	f.custom_minimum_size = Vector2(0, 38)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	f.mouse_filter = Control.MOUSE_FILTER_PASS
	f.add_theme_constant_override("minimum_character_width", 1)
	f.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	f.add_theme_color_override("caret_color", BBTheme.TEXT_PRIMARY)
	f.add_theme_color_override("font_placeholder_color", BBTheme.TEXT_MUTED)
	if centered:
		f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_field(f, BBTheme.BORDER_SOFT)
	f.text_changed.connect(func(t: String):
		_typed_now()[key] = t
		_style_field(f, BBTheme.BORDER_SOFT))
	_fields[key] = f
	return f


func _style_field(f: LineEdit, border: Color) -> void:
	var w := 1 if border == BBTheme.BORDER_SOFT else 2
	f.add_theme_stylebox_override("normal", UI.box(BBTheme.BG_SECONDARY, border, w, 8, 5, 4))
	f.add_theme_stylebox_override("focus", UI.box(BBTheme.BG_CARD, Color("9EC5E5"), 2, 8, 5, 4))


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(action)
	return b


func _style_btn(b: Button, bg: Color, font_size: int) -> void:
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := UI.box(bg.darkened(0.07) if state == "pressed" else bg, _soft(), 1, 11, 4, 4)
		sb.border_width_bottom = 2
		b.add_theme_stylebox_override(state, sb)


func _message_box() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_child(UI.label("", 14, BBTheme.TEXT_PRIMARY))
	p.hide()
	return p


func _show_message(box: PanelContainer, text: String, good: bool) -> void:
	box.add_theme_stylebox_override("panel", UI.box(BBTheme.PASTEL_MINT if good else BBTheme.PASTEL_CORAL, GOOD_LINE if good else BAD_LINE, 1, 10, 10, 8))
	(box.get_child(0) as Label).text = text
	box.show()


func _bold(text: String, font_size: int, color: Color = BBTheme.TEXT_PRIMARY) -> Label:
	var l := UI.label(text, font_size, color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", BOLD)
	return l


func _centered(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _rich(bbcode: String, color: Color = BBTheme.TEXT_SECONDARY) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.text = bbcode
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_color_override("default_color", color)
	return r


func _signed_cm(hundredths: int) -> String:
	var sign_text := "−" if hundredths < 0 else ("+" if hundredths > 0 else "")
	return "%s%.2f cm" % [sign_text, absi(hundredths) / 100.0]


func _soft() -> Color:
	return Color(BBTheme.TEXT_PRIMARY, 0.16)
