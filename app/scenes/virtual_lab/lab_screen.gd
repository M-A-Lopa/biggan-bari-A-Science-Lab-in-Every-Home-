extends Control

const AppRouter := preload("res://scripts/utilities/app_router.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const BOLD_FONT := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const BONDHU_CHAT := preload("res://scenes/bondhu_bot/bondhu_chat.tscn")
## Labs with their own screen. The others use the generic form built in this file.
const OWN_SCREENS := {"PHY_CH01_L01": preload("res://scenes/virtual_lab/exp1_calipers.tscn")}

static var selected_experiment_id: String = ""

@onready var _title_label: Label = $Root/TopBar/TitleLabel
@onready var _back_btn: Button = $Root/TopBar/BackBtn
@onready var _content: VBoxContainer = %Content
@onready var _running_root: VBoxContainer = $Root
@onready var _picker: ScrollContainer = %LabPicker

var _mode: String = "picker"
var _current_exp: Dictionary = {}
var _current_params: Array = []
var _param_values: Dictionary = {}
var _observations: Array = []
var _student_calculations: Dictionary = {}
var _post_lab_answers: Dictionary = {}
var _submitted_payload: Dictionary = {}
var _own_screen: Control = null


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_back_btn.pressed.connect(_on_back_pressed)
	_picker.back_requested.connect(_on_back_pressed)
	_picker.experiment_selected.connect(_open_experiment)
	_picker.bot_requested.connect(_open_bondhu_chat)
	BBTheme.apply_big_btn(_back_btn, "plank")
	_back_btn.custom_minimum_size = Vector2(140, 40)
	_back_btn.add_theme_font_size_override("font_size", 14)
	if selected_experiment_id != "" and ContentLoader.labs_by_id.has(selected_experiment_id):
		_open_experiment(selected_experiment_id)
	else:
		_render_picker()


## A new chat every time, so it always starts with the greeting.
func _open_bondhu_chat() -> void:
	if has_node("BondhuChat"):
		return
	var chat := BONDHU_CHAT.instantiate()
	add_child(chat)
	chat.set_context("lab_question", str(_current_exp.get("chapter_id", "")), selected_experiment_id)
	chat.closed.connect(chat.queue_free)


func _on_back_pressed() -> void:
	if _mode == "picker":
		selected_experiment_id = ""
		var target := AppRouter.current_dashboard()
		get_tree().change_scene_to_file(target if target != "" else AppRouter.STUDENT_DASHBOARD)
	else:
		selected_experiment_id = ""
		_current_exp = {}
		_current_params = []
		_param_values.clear()
		_observations.clear()
		_student_calculations.clear()
		_post_lab_answers.clear()
		_submitted_payload.clear()
		_render_picker()


func _clear_content() -> void:
	for child in _content.get_children():
		child.queue_free()


func _make_plank_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", BBTheme.style_box(BBTheme.PARCHMENT, BBTheme.INK, 3, 5, 14, 12, 10))
	return card


func _make_label(text: String, size: int = 14, color: Color = BBTheme.INK, wrap: bool = true) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


func _render_picker() -> void:
	_mode = "picker"
	if _own_screen != null:
		_own_screen.queue_free()
		_own_screen = null
	_clear_content()
	_running_root.hide()
	_picker.refresh()
	_picker.show()


## Shown instead of the page of an experiment that is not ready yet.
func _show_coming_later(exp_id: String) -> void:
	if has_node("ComingLater"):
		return
	var shade := ColorRect.new()
	shade.name = "ComingLater"
	shade.z_index = 5  # above the floating Bondhu Bot
	shade.color = Color(0.2, 0.15, 0.1, 0.45)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := UI.card(BBTheme.BG_SECONDARY, Color("E3BE8C"))
	card.custom_minimum_size = Vector2(310, 0)
	center.add_child(card)
	var col: VBoxContainer = card.get_child(0)
	var title := str(ContentLoader.labs_by_id[exp_id].get("experiment_title_bn", ""))
	for item in _picker.FEATURED:
		if item["id"] == exp_id:
			title = "%s %s" % [item["number"], item["title"]]
	for line in [["শীঘ্রই আসছে", 22], [title, 17], ["এই পরীক্ষাটি ভবিষ্যতে যোগ করা হবে! ততদিন স্লাইড ক্যালিপার্সের পরীক্ষাটি করতে পারো। 💙", 15]]:
		var text := UI.label(line[0], line[1], BBTheme.TEXT_PRIMARY)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_font_override("font", BOLD_FONT)
		col.add_child(text)
	var ok := Button.new()
	ok.name = "ComingLaterOk"
	ok.text = "ঠিক আছে"
	ok.add_theme_font_override("font", BOLD_FONT)
	BBTheme.apply_pastel_btn(ok, "peach")
	ok.pressed.connect(shade.queue_free)
	col.add_child(ok)


func _open_experiment(exp_id: String) -> void:
	if exp_id in ContentLoader.LABS_COMING_LATER:
		selected_experiment_id = ""
		if not _picker.visible:
			_render_picker()
		_show_coming_later(exp_id)
		return
	selected_experiment_id = exp_id
	_current_exp = ContentLoader.labs_by_id.get(exp_id, {})
	_current_params = ContentLoader.lab_params_by_experiment.get(exp_id, [])
	_param_values.clear()
	_observations.clear()
	_student_calculations.clear()
	_post_lab_answers.clear()
	for p in _current_params:
		var pname: String = str(p.get("parameter_name", ""))
		var dv: Variant = p.get("default_value", null)
		if dv == null:
			_param_values[pname] = 0.0
		elif str(p.get("observation_type", "")) == "text":
			_param_values[pname] = str(dv)
		else:
			_param_values[pname] = float(dv)
	_recompute_dependents()
	LocalDB.upsert_experiment_progress(exp_id, str(_current_exp.get("chapter_id", "")), "in_progress", false)
	if OWN_SCREENS.has(exp_id):
		_show_own_screen(exp_id)
	else:
		_render_running()


func _show_own_screen(exp_id: String) -> void:
	_mode = "running"
	_picker.hide()
	_running_root.hide()
	_own_screen = OWN_SCREENS[exp_id].instantiate()
	_own_screen.back_requested.connect(_on_back_pressed)
	_own_screen.bot_requested.connect(_open_bondhu_chat)
	_own_screen.submitted.connect(_on_own_screen_submitted)
	add_child(_own_screen)


func _on_own_screen_submitted(report: Dictionary) -> void:
	_param_values = report["param_values"]
	_observations = report["observations"]
	_student_calculations = report["student_calculations"]
	_post_lab_answers = report["post_lab_answers"]
	_submit_experiment()


func _render_running() -> void:
	_mode = "running"
	_picker.hide()
	_running_root.show()
	_title_label.text = "%s · চলছে" % str(_current_exp.get("textbook_activity_id", ""))
	_clear_content()

	_content.add_child(_build_objective_card())
	_content.add_child(_build_apparatus_card())
	_content.add_child(_build_procedure_card())
	_content.add_child(_build_parameters_card())
	_content.add_child(_build_observations_card())
	_content.add_child(_build_calculations_card())
	_content.add_child(_build_submit_card())


func _build_objective_card() -> PanelContainer:
	var card := _make_plank_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	vb.add_child(_make_label(str(_current_exp.get("experiment_title_bn", "")), 16, BBTheme.INK))
	vb.add_child(_make_label("উদ্দেশ্য", 13, BBTheme.TEAL))
	vb.add_child(_make_label(str(_current_exp.get("objective_bn", "")), 13, BBTheme.INK))
	return card


func _build_apparatus_card() -> PanelContainer:
	var card := _make_plank_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	vb.add_child(_make_label("যন্ত্রপাতি", 13, BBTheme.TEAL))
	var apparatus: Array = _current_exp.get("apparatus_bn", [])
	if apparatus.is_empty():
		vb.add_child(_make_label("তালিকা নেই", 12, BBTheme.LOCKED_TEXT))
	else:
		for item in apparatus:
			vb.add_child(_make_label("• " + str(item), 12, BBTheme.INK))
	return card


func _build_procedure_card() -> PanelContainer:
	var card := _make_plank_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	vb.add_child(_make_label("ধাপ", 13, BBTheme.TEAL))
	var steps: Array = _current_exp.get("procedure_bn", [])
	for i in range(steps.size()):
		vb.add_child(_make_label("%s. %s" % [BanglaUtils.to_bangla_digits(i + 1), str(steps[i])], 12, BBTheme.INK))
	return card


func _build_parameters_card() -> PanelContainer:
	var card := _make_plank_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)
	vb.add_child(_make_label("যন্ত্র সমন্বয়", 13, BBTheme.TEAL))
	for p in _current_params:
		var role: String = str(p.get("role", ""))
		var editable: bool = bool(p.get("editable", false))
		if role == "dependent" and _has_calc_rule(p):
			continue
		var row := _build_param_row(p, editable)
		if row != null:
			vb.add_child(row)
	return card


func _build_param_row(p: Dictionary, editable: bool) -> Control:
	var role: String = str(p.get("role", ""))
	var pname: String = str(p.get("parameter_name", ""))
	var display: String = str(p.get("display_name_bn", pname))
	var unit: String = str(p.get("unit", ""))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)

	var header := _make_label("%s %s · %s" % [display, (" (" + unit + ")") if unit != "" else "", _role_label(role)], 12, BBTheme.WOOD)
	row.add_child(header)

	if editable and role in ["independent", "controlled", "measured"]:
		row.add_child(_build_slider_widget(p))
	else:
		var val: Variant = _param_values.get(pname, p.get("default_value", 0.0))
		var txt: String = _format_value(val, p)
		row.add_child(_make_label("মান: " + txt, 13, BBTheme.INK))
	return row


func _build_slider_widget(p: Dictionary) -> Control:
	var pname: String = str(p.get("parameter_name", ""))
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 2)

	var min_v: float = _as_float(p.get("min_value", 0.0), 0.0)
	var max_v: float = _as_float(p.get("max_value", min_v + 100.0), min_v + 100.0)
	var step: float = _as_float(p.get("step_size", 1.0), 1.0)
	if step <= 0.0:
		step = 1.0
	var cur: float = _as_float(_param_values.get(pname, p.get("default_value", min_v)), min_v)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = clamp(cur, min_v, max_v)
	slider.custom_minimum_size = Vector2(0, 32)

	var value_lbl := _make_label(_format_value(slider.value, p), 13, BBTheme.INK, false)
	slider.value_changed.connect(func(v: float):
		_param_values[pname] = v
		value_lbl.text = _format_value(v, p)
		_recompute_dependents()
	)
	wrap.add_child(slider)
	wrap.add_child(value_lbl)
	return wrap


func _build_observations_card() -> PanelContainer:
	var card := _make_plank_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	vb.add_child(_make_label("পর্যবেক্ষণ সারণি", 13, BBTheme.TEAL))

	var cols: Array = _current_exp.get("observation_table_columns_bn", [])
	if cols.is_empty():
		vb.add_child(_make_label("এই অনুসন্ধানে আলাদা পর্যবেক্ষণ সারণি নেই।", 12, BBTheme.LOCKED_TEXT))
		return card

	var instr: String = str(_current_exp.get("observation_instruction_bn", ""))
	if instr != "":
		vb.add_child(_make_label(instr, 12, BBTheme.INK))

	var table := VBoxContainer.new()
	table.add_theme_constant_override("separation", 4)
	# Wide tables scroll sideways inside the card instead of pushing the page off screen.
	var table_scroll := ScrollContainer.new()
	table_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	table_scroll.add_child(table)
	vb.add_child(table_scroll)
	_render_observation_rows(table, cols)

	var add_btn := Button.new()
	add_btn.text = "+ এই পাঠ সংরক্ষণ করো"
	add_btn.custom_minimum_size = Vector2(0, 38)
	add_btn.add_theme_font_size_override("font_size", 13)
	BBTheme.apply_big_btn(add_btn, "gold")
	add_btn.pressed.connect(func():
		var row := _snapshot_current_observation()
		_observations.append(row)
		_render_observation_rows(table, cols)
	)
	vb.add_child(add_btn)
	return card


func _render_observation_rows(container: VBoxContainer, cols: Array) -> void:
	for c in container.get_children():
		c.queue_free()
	var header_parts: PackedStringArray = PackedStringArray()
	for c in cols:
		header_parts.append(str(c))
	container.add_child(_make_label("| " + " | ".join(header_parts) + " |", 11, BBTheme.WOOD, false))
	if _observations.is_empty():
		container.add_child(_make_label("এখনও কোনো পাঠ নেই।", 12, BBTheme.LOCKED_TEXT))
		return
	for i in range(_observations.size()):
		var row: Dictionary = _observations[i]
		var parts: PackedStringArray = PackedStringArray()
		parts.append(BanglaUtils.to_bangla_digits(i + 1))
		for key in row.keys():
			if str(key) == "_recorded_at":
				continue
			parts.append(str(row[key]))
		container.add_child(_make_label("| " + " | ".join(parts) + " |", 11, BBTheme.INK, false))


func _snapshot_current_observation() -> Dictionary:
	var snap: Dictionary = {}
	for p in _current_params:
		var pname: String = str(p.get("parameter_name", ""))
		snap[pname] = _param_values.get(pname, "")
	snap["_recorded_at"] = Time.get_datetime_string_from_system(true)
	return snap


func _build_calculations_card() -> PanelContainer:
	var card := _make_plank_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)
	vb.add_child(_make_label("তোমার গণনা", 13, BBTheme.TEAL))

	var steps: Array = _current_exp.get("calculation_steps_bn", [])
	for i in range(steps.size()):
		vb.add_child(_make_label("ধাপ %s · %s" % [BanglaUtils.to_bangla_digits(i + 1), str(steps[i])], 12, BBTheme.INK))

	var expected: String = str(_current_exp.get("expected_result_bn", ""))
	if expected != "":
		vb.add_child(_make_label("প্রত্যাশিত ফলাফল: " + expected, 12, BBTheme.WOOD))

	for p in _current_params:
		if str(p.get("role", "")) != "dependent" or not _has_calc_rule(p):
			continue
		var pname: String = str(p.get("parameter_name", ""))
		var display: String = str(p.get("display_name_bn", pname))
		var unit: String = str(p.get("unit", ""))
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		vb.add_child(row)
		row.add_child(_make_label("%s %s · নিজে হিসাব করে লেখো" % [display, (" (" + unit + ")") if unit != "" else ""], 12, BBTheme.WOOD))
		var entry := LineEdit.new()
		entry.placeholder_text = "তোমার উত্তর"
		entry.custom_minimum_size = Vector2(0, 36)
		entry.text_changed.connect(func(t: String):
			_student_calculations[pname] = t
		)
		row.add_child(entry)
	return card


func _build_submit_card() -> PanelContainer:
	var card := _make_plank_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var status_lbl := _make_label("", 12, BBTheme.LOCKED_TEXT)
	var submit_btn := Button.new()
	submit_btn.text = "ল্যাব জমা দাও"
	submit_btn.custom_minimum_size = Vector2(0, 48)
	submit_btn.add_theme_font_size_override("font_size", 15)
	BBTheme.apply_big_btn(submit_btn, "green")
	submit_btn.pressed.connect(func():
		submit_btn.disabled = true
		submit_btn.text = "জমা হচ্ছে..."
		_submit_experiment()
		status_lbl.text = "জমা সম্পন্ন হয়েছে। অপেক্ষা করো, ফল দেখানো হচ্ছে..."
		await get_tree().create_timer(0.4).timeout
		_render_submitted()
	)
	vb.add_child(submit_btn)
	vb.add_child(status_lbl)
	return card


func _render_submitted() -> void:
	_mode = "submitted"
	_title_label.text = "ল্যাব জমা দেওয়া হয়েছে"
	_clear_content()

	var top := _make_plank_card()
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	top.add_child(tv)
	tv.add_child(_make_label("✓ ল্যাব সফলভাবে জমা হয়েছে", 16, BBTheme.GREEN_DARK))
	tv.add_child(_make_label("তোমার পাঠ সংখ্যা: %s · গণনা সংখ্যা: %s" % [
		BanglaUtils.to_bangla_digits(_observations.size()),
		BanglaUtils.to_bangla_digits(_student_calculations.size()),
	], 12, BBTheme.INK))
	tv.add_child(_make_label("ইন্টারনেট এলে শিক্ষকের কাছে পাঠিয়ে দেওয়া হবে।", 12, BBTheme.LOCKED_TEXT))
	_content.add_child(top)

	var mistakes: Array = _current_exp.get("common_mistakes_bn", [])
	if not mistakes.is_empty():
		var mc := _make_plank_card()
		var mv := VBoxContainer.new()
		mv.add_theme_constant_override("separation", 4)
		mc.add_child(mv)
		mv.add_child(_make_label("সাধারণ ভুল যা এড়াতে হবে", 13, BBTheme.RED_ACCENT))
		for m in mistakes:
			mv.add_child(_make_label("• " + str(m), 12, BBTheme.INK))
		_content.add_child(mc)

	var post_qs: Array = _current_exp.get("post_lab_questions", [])
	if not post_qs.is_empty():
		var pc := _make_plank_card()
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 6)
		pc.add_child(pv)
		pv.add_child(_make_label("পরবর্তী প্রশ্ন (শিক্ষকের জন্য)", 13, BBTheme.TEAL))
		for i in range(post_qs.size()):
			var q: Variant = post_qs[i]
			var q_text: String = ""
			if q is Dictionary:
				q_text = str(q.get("question_bn", q.get("prompt_bn", "")))
			else:
				q_text = str(q)
			var qk: String = "q%d" % (i + 1)
			pv.add_child(_make_label("%s. %s" % [BanglaUtils.to_bangla_digits(i + 1), q_text], 12, BBTheme.WOOD))
			var ans := TextEdit.new()
			ans.placeholder_text = "তোমার উত্তর (ঐচ্ছিক)"
			ans.custom_minimum_size = Vector2(0, 72)
			ans.text_changed.connect(func():
				_post_lab_answers[qk] = ans.text
			)
			pv.add_child(ans)
		var save_btn := Button.new()
		save_btn.text = "উত্তর সংরক্ষণ করো"
		save_btn.custom_minimum_size = Vector2(0, 40)
		BBTheme.apply_big_btn(save_btn, "gold")
		save_btn.pressed.connect(_persist_post_lab_answers)
		pv.add_child(save_btn)
		_content.add_child(pc)

	var done_btn := Button.new()
	done_btn.text = "অন্য পরীক্ষায় যাও"
	done_btn.custom_minimum_size = Vector2(0, 44)
	BBTheme.apply_big_btn(done_btn, "plank")
	done_btn.pressed.connect(_on_back_pressed)
	_content.add_child(done_btn)


func _submit_experiment() -> void:
	var exp_id: String = str(_current_exp.get("experiment_id", ""))
	var ch_id: String = str(_current_exp.get("chapter_id", ""))
	LocalDB.upsert_experiment_progress(exp_id, ch_id, "completed", true)
	var submission_uuid: String = LocalDB.generate_uuid_v4()
	var assignment_id: String = _find_assignment_id_for(exp_id)
	var payload := {
		"submission_uuid": submission_uuid,
		"experiment_id": exp_id,
		"chapter_id": ch_id,
		"assignment_id": assignment_id,
		"param_values": _param_values.duplicate(true),
		"observations": _observations.duplicate(true),
		"student_calculations": _student_calculations.duplicate(true),
		"post_lab_answers": _post_lab_answers.duplicate(true),
		"client_recorded_at": Time.get_datetime_string_from_system(true),
	}
	_submitted_payload = payload
	LocalDB.enqueue_sync_event("experiment_submitted", exp_id, payload)
	SupabaseClient.sync_student()


func _persist_post_lab_answers() -> void:
	if _submitted_payload.is_empty():
		return
	_submitted_payload["post_lab_answers"] = _post_lab_answers.duplicate(true)
	var exp_id: String = str(_submitted_payload.get("experiment_id", ""))
	LocalDB.enqueue_sync_event("experiment_post_lab_answered", exp_id, {
		"submission_uuid": str(_submitted_payload.get("submission_uuid", "")),
		"experiment_id": exp_id,
		"answers": _post_lab_answers.duplicate(true),
		"client_recorded_at": Time.get_datetime_string_from_system(true),
	})


func _find_assignment_id_for(exp_id: String) -> String:
	# The same lab can be assigned twice: work still to hand in comes before finished work.
	var finished := ""
	for a in SupabaseClient.cached_assignments:
		var meta: Variant = a.get("assignments", {})
		if meta is Dictionary and str(meta.get("experiment_id", "")) == exp_id:
			if str(a.get("status", "assigned")) in ["submitted", "reviewed"]:
				finished = str(meta.get("id", ""))
			else:
				return str(meta.get("id", ""))
	return finished


func _recompute_dependents() -> void:
	for pass_i in range(3):
		for p in _current_params:
			var role: String = str(p.get("role", ""))
			if role != "dependent" and role != "measured":
				continue
			if not _has_calc_rule(p):
				continue
			var pname: String = str(p.get("parameter_name", ""))
			_param_values[pname] = _compute_param(p)


func _compute_param(p: Dictionary) -> float:
	var statements: Array = _rule_statements(p)
	if statements.is_empty():
		var dv: Variant = p.get("default_value", 0.0)
		return float(dv) if dv != null else 0.0
	var locals: Dictionary = {}
	for q in _current_params:
		var qn: String = str(q.get("parameter_name", ""))
		if qn == "" or qn == str(p.get("parameter_name", "")):
			continue
		locals[qn] = float(_as_float(_param_values.get(qn, q.get("default_value", 0.0)), 0.0))
	var last_result: float = 0.0
	for stmt_untyped in statements:
		var stmt: Dictionary = stmt_untyped
		var target: String = str(stmt.get("target", ""))
		var expr_str: String = str(stmt.get("expr", ""))
		if expr_str == "":
			continue
		var names: Array = []
		var vals: Array = []
		for key in locals.keys():
			var ks: String = str(key)
			if expr_str.find(ks) == -1:
				continue
			names.append(ks)
			vals.append(float(locals[ks]))
		var expr := Expression.new()
		if expr.parse(expr_str, PackedStringArray(names)) != OK:
			continue
		var result: Variant = expr.execute(vals, self, false)
		if expr.has_execute_failed() or not (result is float or result is int):
			continue
		last_result = float(result)
		if target != "":
			locals[target] = last_result
	return last_result


func _rule_statements(p: Dictionary) -> Array:
	var rule: String = str(p.get("calculation_rule", ""))
	if rule == "":
		return []
	if ":" in rule:
		rule = rule.split(":", true, 1)[1].strip_edges()
	var out: Array = []
	for raw in rule.split(";"):
		var piece: String = str(raw).strip_edges()
		if piece == "":
			continue
		var target: String = ""
		var expr_s: String = piece
		if "=" in piece:
			var halves: PackedStringArray = piece.split("=", true, 1)
			target = str(halves[0]).strip_edges()
			expr_s = str(halves[1]).strip_edges()
		out.append({"target": target, "expr": expr_s})
	return out


func _has_calc_rule(p: Dictionary) -> bool:
	return not _rule_statements(p).is_empty()


func _role_label(role: String) -> String:
	match role:
		"independent": return "নিজে সমন্বয় করো"
		"controlled": return "নিয়ন্ত্রিত চলক"
		"dependent": return "নির্ভরশীল চলক"
		"measured": return "যন্ত্র পাঠ"
		"constant": return "ধ্রুবক"
		_: return role


func _format_value(v: Variant, p: Dictionary) -> String:
	var unit: String = str(p.get("unit", ""))
	if v == null:
		return "—"
	if v is float or v is int:
		var f: float = float(v)
		var s: String = ("%.3f" % f).rstrip("0").rstrip(".")
		if s == "":
			s = "0"
		return BanglaUtils.to_bangla_digits(s) + ((" " + unit) if unit != "" else "")
	return str(v)


func _as_float(v: Variant, fallback: float) -> float:
	if v == null:
		return fallback
	if v is float or v is int:
		return float(v)
	var s: String = str(v)
	if s == "":
		return fallback
	return s.to_float()
