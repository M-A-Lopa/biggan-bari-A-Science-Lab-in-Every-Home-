extends Control

const DASHBOARD_SCENE := "res://scenes/dashboard/student_dashboard.tscn"
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")

@onready var _back_btn: Button = $Root/TopBar/BackBtn
@onready var _messages: VBoxContainer = %Messages
@onready var _scroller: ScrollContainer = %Scroller
@onready var _query_input: LineEdit = %QueryInput
@onready var _send_btn: Button = %SendBtn


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	BBTheme.apply_big_btn(_back_btn, "plank")
	_back_btn.custom_minimum_size = Vector2(130, 40)
	_back_btn.add_theme_font_size_override("font_size", 14)
	BBTheme.apply_big_btn(_send_btn, "green")
	_back_btn.pressed.connect(func(): get_tree().change_scene_to_file(DASHBOARD_SCENE))
	_send_btn.pressed.connect(_on_send)
	_query_input.text_submitted.connect(func(_t: String): _on_send())
	_show_welcome()


func _show_welcome() -> void:
	_append_bot_card({
		"ok": true,
		"source_type": "welcome",
		"answer_bn": "আমি বন্ধু বট। পদার্থবিজ্ঞানের অধ্যায় ১-৪ থেকে প্রশ্ন করো — ধারণা, সূত্র বা সাধারণ ভুল সম্পর্কে। উদাহরণ: \"স্কেলার আর ভেক্টর কী?\" বা \"গতিশক্তির সূত্র কী?\"",
		"hints_bn": [
			"ছোট, স্পষ্ট প্রশ্ন সবচেয়ে ভালো উত্তর দেয়।",
			"বাংলায় বা বাংলিশে লেখা যাবে।",
		],
		"related_concepts": [],
		"related_formulas": [],
		"related_misconceptions": [],
		"suggestions": [],
	})


func _on_send() -> void:
	var q := _query_input.text.strip_edges()
	if q == "":
		return
	_query_input.text = ""
	_append_user_card(q)
	_send_btn.disabled = true
	await get_tree().process_frame
	var answer: Dictionary = BondhuBot.ask(q)
	_append_bot_card(answer)
	_send_btn.disabled = false
	await get_tree().process_frame
	_scroll_to_bottom()


func _scroll_to_bottom() -> void:
	await get_tree().process_frame
	_scroller.scroll_vertical = int(_scroller.get_v_scroll_bar().max_value)


func _append_user_card(text: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", BBTheme.style_box(BBTheme.GOLD, BBTheme.INK, 2, 3, 12, 12, 8))
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	var lbl := _make_label(text, 13, BBTheme.INK, true)
	lbl.custom_minimum_size = Vector2(0, 0)
	card.add_child(lbl)
	row.add_child(card)
	_messages.add_child(row)


func _append_bot_card(ans: Dictionary) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", BBTheme.style_box(BBTheme.PARCHMENT, BBTheme.INK, 3, 5, 14, 12, 10))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	vb.add_child(header)
	header.add_child(_make_label("বন্ধু বট", 11, BBTheme.TEAL, false))
	var meta := _source_meta(ans)
	if meta != "":
		header.add_child(_make_label(meta, 10, BBTheme.LOCKED_TEXT, false))

	var answer_bn := str(ans.get("answer_bn", ""))
	if answer_bn != "":
		vb.add_child(_make_label(answer_bn, 13, BBTheme.INK, true))

	var hints: Array = ans.get("hints_bn", [])
	if not hints.is_empty():
		var hints_btn := Button.new()
		hints_btn.text = "ইঙ্গিত দেখাও (%s)" % BanglaUtils.to_bangla_digits(hints.size())
		hints_btn.custom_minimum_size = Vector2(0, 32)
		hints_btn.add_theme_font_size_override("font_size", 12)
		BBTheme.apply_big_btn(hints_btn, "gold")
		var hints_box := VBoxContainer.new()
		hints_box.add_theme_constant_override("separation", 3)
		hints_box.visible = false
		for i in range(hints.size()):
			hints_box.add_child(_make_label("ইঙ্গিত %s: %s" % [BanglaUtils.to_bangla_digits(i + 1), str(hints[i])], 12, BBTheme.WOOD, true))
		hints_btn.pressed.connect(func():
			hints_box.visible = not hints_box.visible
			hints_btn.text = "ইঙ্গিত লুকাও" if hints_box.visible else "ইঙ্গিত দেখাও (%s)" % BanglaUtils.to_bangla_digits(hints.size())
		)
		vb.add_child(hints_btn)
		vb.add_child(hints_box)

	var related_c: Array = ans.get("related_concepts", [])
	if not related_c.is_empty():
		vb.add_child(_make_label("সম্পর্কিত ধারণা", 11, BBTheme.TEAL, false))
		var chips := HBoxContainer.new()
		chips.add_theme_constant_override("separation", 6)
		vb.add_child(chips)
		for c in related_c:
			chips.add_child(_make_chip(str(c.get("title_bn", str(c.get("concept_id", "")))), BBTheme.TEAL))

	var related_f: Array = ans.get("related_formulas", [])
	if not related_f.is_empty():
		vb.add_child(_make_label("সূত্র", 11, BBTheme.TEAL, false))
		for f in related_f:
			var line := str(f.get("title_bn", ""))
			if str(f.get("expression", "")) != "":
				line += " · " + str(f.get("expression", ""))
			vb.add_child(_make_label("• " + line, 12, BBTheme.INK, true))

	var related_m: Array = ans.get("related_misconceptions", [])
	if not related_m.is_empty():
		vb.add_child(_make_label("সাধারণ ভুল যা এড়াতে হবে", 11, BBTheme.RED_ACCENT, false))
		for m in related_m:
			if str(m.get("correct_bn", "")) != "":
				vb.add_child(_make_label("✗ " + str(m.get("wrong_bn", "")), 12, BBTheme.RED_ACCENT, true))
				vb.add_child(_make_label("✓ " + str(m.get("correct_bn", "")), 12, BBTheme.GREEN_DARK, true))
			elif str(m.get("wrong_bn", "")) != "":
				vb.add_child(_make_label("• " + str(m.get("wrong_bn", "")), 12, BBTheme.INK, true))

	var suggestions: Array = ans.get("suggestions", [])
	if not suggestions.is_empty():
		vb.add_child(_make_label("তুমি কি এগুলোর কথা বলছিলে?", 11, BBTheme.WOOD, false))
		for s in suggestions:
			var btn := Button.new()
			btn.text = "→ " + str(s.get("title_bn", ""))
			btn.custom_minimum_size = Vector2(0, 32)
			btn.add_theme_font_size_override("font_size", 12)
			BBTheme.apply_big_btn(btn, "plank")
			var s_title: String = str(s.get("title_bn", ""))
			btn.pressed.connect(func():
				_query_input.text = s_title
				_on_send()
			)
			vb.add_child(btn)

	_messages.add_child(card)
	_scroll_to_bottom()


func _make_label(text: String, size: int, color: Color, wrap: bool) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


func _make_chip(text: String, color: Color) -> Control:
	var panel := PanelContainer.new()
	var bg_color: Color = Color(color.r, color.g, color.b, 0.15)
	panel.add_theme_stylebox_override("panel", BBTheme.style_box(bg_color, color, 1, 2, 10, 8, 4))
	var lbl := _make_label(text, 11, color, false)
	panel.add_child(lbl)
	return panel


func _source_meta(ans: Dictionary) -> String:
	var src := str(ans.get("source_type", ""))
	var conf: float = float(ans.get("confidence", 0.0))
	match src:
		"bot_example": return "বইয়ের উদাহরণ · %s%%" % BanglaUtils.to_bangla_digits(int(conf * 100))
		"concept": return "ধারণা · %s%%" % BanglaUtils.to_bangla_digits(int(conf * 100))
		"formula": return "সূত্র · %s%%" % BanglaUtils.to_bangla_digits(int(conf * 100))
		"suggestions": return "অনুমান"
		"no_match": return "মিল পাইনি"
		"welcome": return ""
		_: return ""
