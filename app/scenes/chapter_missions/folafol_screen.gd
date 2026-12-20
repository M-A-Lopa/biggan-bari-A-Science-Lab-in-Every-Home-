extends Control

const CHAPTER_SELECT_SCENE := "res://scenes/chapter_missions/parle_thekao_screen.tscn"
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const ChatUI := preload("res://scripts/utilities/chat_ui.gd")
const AnswerChecker := preload("res://scripts/mission/answer_checker.gd")
const AssessmentEngine := preload("res://scripts/mission/assessment_engine.gd")

const QTYPE_BN := {
	"mcq": "বহুনির্বাচনি",
	"numerical": "গাণিতিক",
	"short_answer": "সংক্ষিপ্ত প্রশ্ন",
	"scientific_reasoning": "বৈজ্ঞানিক যুক্তি",
	"prediction": "অনুমান",
	"what_if": "যদি এমন হতো",
	"error_identification": "ভুল শনাক্তকরণ",
	"justification": "যৌক্তিক ব্যাখ্যা",
	"experimental_outcome": "পরীক্ষণের ফল",
}

const DIFF_BN := {
	"basic": "সহজ",
	"intermediate": "মাঝারি",
	"advanced": "উন্নত",
}

static var selected_chapter_id: String = "PHY_CH01"

var chapter_id: String = "PHY_CH01"
var chapter_meta: Dictionary = {}
var questions: Array = []
var q_index: int = 0
var responses: Dictionary = {}
var state: String = "taking"
var report: Dictionary = {}
var save_result: Dictionary = {}
var self_assessments: Dictionary = {}

var _num_input: LineEdit = null
var _unit_option: OptionButton = null
var _open_input: TextEdit = null
var _option_buttons: Array[Button] = []
var _warn_label: Label = null
var _rawr_banner: PanelContainer = null

@onready var _back_btn: Button = %BackBtn
@onready var _header_title: Label = %HeaderTitle
@onready var _header_subtitle: Label = %HeaderSubtitle
@onready var _count_label: Label = %CountLabel
@onready var _body_vbox: VBoxContainer = %BodyVBox
@onready var _scroll: ScrollContainer = $MainVBox/BodyScroll
@onready var _nav_row: HBoxContainer = %NavRow
@onready var _prev_btn: Button = %PrevBtn
@onready var _next_btn: Button = %NextBtn
@onready var _primary_btn: Button = %PrimaryBtn
@onready var _secondary_btn: Button = %SecondaryBtn


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_style_page()
	_back_btn.pressed.connect(_on_back_pressed)
	_prev_btn.pressed.connect(_on_prev_pressed)
	_next_btn.pressed.connect(_on_next_pressed)
	_primary_btn.pressed.connect(_on_primary_pressed)
	_secondary_btn.pressed.connect(_on_secondary_pressed)

	load_assessment(selected_chapter_id)


func load_assessment(ch_id: String) -> void:
	chapter_id = ch_id
	chapter_meta = ContentLoader.get_chapter_meta(chapter_id)
	var cache_key: String = LocalDB.personal_key("last_folafol_qids_" + chapter_id)
	var cached_prev: Variant = LocalDB.get_cache_json(cache_key, [])
	var avoid_ids: Array = cached_prev if cached_prev is Array else []

	questions = AssessmentEngine.select_question_set(chapter_id, avoid_ids, 10, 2)
	q_index = 0
	responses.clear()
	self_assessments.clear()
	report.clear()
	save_result.clear()
	state = "taking"
	_render()


func _clear_body() -> void:
	_num_input = null
	_unit_option = null
	_open_input = null
	_option_buttons.clear()
	_warn_label = null
	_rawr_banner = null
	for child in _body_vbox.get_children():
		_body_vbox.remove_child(child)
		child.queue_free()


func _make_plank(bg: Color = BBTheme.BG_CARD, border: Color = Color("E7C987")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ChatUI.raised_box(bg, border.lerp(bg, 0.45), 18, 12, 10))
	return p


func _make_label(txt: String, sz: int = 13, col: Color = BBTheme.TEXT_PRIMARY) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func _render() -> void:
	_clear_body()
	_scroll.scroll_vertical = 0
	# No way back until the answers are in and the verdict is shown.
	_back_btn.visible = state == "result" or questions.is_empty()
	var ch_num_bn := str(chapter_meta.get("chapter_number_bn", "১"))
	var ch_title := str(chapter_meta.get("title_bn", chapter_id))

	if state == "taking":
		_header_title.text = "ফলাফল যাচাই"
		_header_subtitle.text = "অধ্যায় %s · %s (পাস নম্বর ৬০%%)" % [ch_num_bn, ch_title]
		_count_label.text = "%s/%s" % [
			BanglaUtils.to_bangla_digits(q_index + 1),
			BanglaUtils.to_bangla_digits(questions.size()),
		]
		_render_question_step()
	else:
		_header_title.text = "ফলাফল ও দক্ষতা প্রতিবেদন"
		_header_subtitle.text = "অধ্যায় %s · %s" % [ch_num_bn, ch_title]
		_count_label.text = "%s%%" % BanglaUtils.to_bangla_digits(int(round(float(report.get("score_pct", 0.0)))))
		_render_result_report()


func _is_question_answered(q: Dictionary) -> bool:
	var qid := str(q.get("question_id", ""))
	if not responses.has(qid):
		return false
	var resp: Dictionary = responses[qid]
	var gmode := str(q.get("grading_mode", "auto"))
	var opts: Array = q.get("options_bn", [])
	if gmode == "auto" and opts.size() > 0:
		return int(resp.get("selected_idx", -1)) >= 0
	return str(resp.get("raw_input", "")).strip_edges() != ""


func _save_active_input() -> void:
	if state != "taking" or questions.is_empty():
		return
	var q: Dictionary = questions[q_index]
	var qid := str(q.get("question_id", ""))
	var prev: Dictionary = responses.get(qid, {"raw_input": "", "selected_idx": -1, "unit": ""})
	if _num_input != null:
		prev["raw_input"] = _num_input.text
	if _open_input != null:
		prev["raw_input"] = _open_input.text
	if _unit_option != null and _unit_option.selected >= 0:
		var u_lbl := _unit_option.get_item_text(_unit_option.selected)
		prev["unit"] = "" if u_lbl == "একক ছাড়া" else u_lbl
	responses[qid] = prev


func _answered_count() -> int:
	var cnt := 0
	for q in questions:
		if _is_question_answered(q):
			cnt += 1
	return cnt


func _render_question_step() -> void:
	if questions.is_empty():
		var empty := _make_plank()
		empty.add_child(_make_label("এই অধ্যায়ের জন্য কোনো প্রশ্ন পাওয়া যায়নি।", 14))
		_body_vbox.add_child(empty)
		_nav_row.visible = false
		_primary_btn.text = "ফিরে যাও"
		_paint_btn(_primary_btn, "gold")
		_secondary_btn.visible = false
		return

	var pill_card := _make_plank(BBTheme.BG_SECONDARY)
	var pflow := HFlowContainer.new()
	pflow.add_theme_constant_override("h_separation", 4)
	pflow.add_theme_constant_override("v_separation", 4)
	pill_card.add_child(pflow)
	for i in range(questions.size()):
		var pbtn := Button.new()
		pbtn.custom_minimum_size = Vector2(26, 26)
		pbtn.add_theme_font_size_override("font_size", 11)
		pbtn.text = BanglaUtils.to_bangla_digits(i + 1)
		var answered := _is_question_answered(questions[i])
		if i == q_index:
			_paint_btn(pbtn, "gold")
		elif answered:
			_paint_btn(pbtn, "green")
		else:
			_paint_btn(pbtn, "plank")
		var target_i := i
		pbtn.pressed.connect(func():
			_save_active_input()
			q_index = target_i
			_render()
		)
		pflow.add_child(pbtn)
	_body_vbox.add_child(pill_card)

	var q: Dictionary = questions[q_index]
	var qid := str(q.get("question_id", ""))
	var qtype := str(q.get("question_type", "mcq"))
	var diff := str(q.get("difficulty_level", "basic"))
	var gmode := str(q.get("grading_mode", "auto"))
	var marks := int(q.get("marks", 1))
	var saved: Dictionary = responses.get(qid, {"raw_input": "", "selected_idx": -1, "unit": ""})

	var q_card := _make_plank()
	var qvb := VBoxContainer.new()
	qvb.add_theme_constant_override("separation", 6)
	q_card.add_child(qvb)

	var mode_tag := "স্ব-মূল্যায়ন (উন্মুক্ত)" if gmode == "self_assessed" else "স্বয়ংক্রিয় যাচাই"
	qvb.add_child(_make_label(
		"%s · %s · নম্বর: %s · %s" % [
			QTYPE_BN.get(qtype, qtype),
			DIFF_BN.get(diff, diff),
			BanglaUtils.to_bangla_digits(marks),
			mode_tag,
		],
		11,
		UI.C_INFO
	))

	var scen := str(q.get("scenario_bn", "")).strip_edges()
	if scen != "":
		var sc_box := _make_plank(BBTheme.PASTEL_BLUE, UI.C_INFO)
		sc_box.add_child(_make_label("উদ্দীপক: " + scen, 12, BBTheme.TEXT_PRIMARY))
		qvb.add_child(sc_box)

	qvb.add_child(_make_label(str(q.get("question_bn", "")), 15, BBTheme.TEXT_PRIMARY))

	var options: Array = q.get("options_bn", [])
	if gmode == "self_assessed":
		_open_input = TextEdit.new()
		_open_input.custom_minimum_size = Vector2(0, 120)
		_open_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		_open_input.placeholder_text = "নিজের ভাষায় উত্তর ও যুক্তি লেখো (জমা দেওয়ার পর নমুনা উত্তর ও রুব্রিক দেখতে পাবে)..."
		_open_input.text = str(saved.get("raw_input", ""))
		_open_input.add_theme_stylebox_override("normal", UI.box(Color.WHITE, Color("99C9F0"), 2, 12, 10, 8))
		_open_input.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
		_open_input.add_theme_color_override("font_placeholder_color", BBTheme.TEXT_MUTED)
		qvb.add_child(_open_input)
	elif options.size() > 0:
		var sel_idx := int(saved.get("selected_idx", -1))
		for i in range(options.size()):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 44)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", 13)
			btn.text = "%s) %s" % [AnswerChecker.OPTION_LETTERS[i], str(options[i])]
			_paint_btn(btn, "gold" if i == sel_idx else "plank")
			var idx := i
			btn.pressed.connect(func():
				responses[qid] = {"raw_input": AnswerChecker.OPTION_LETTERS[idx], "selected_idx": idx, "unit": ""}
				for j in range(_option_buttons.size()):
					_paint_btn(_option_buttons[j], "gold" if j == idx else "plank")
			)
			_option_buttons.append(btn)
			qvb.add_child(btn)
	else:
		var ver := ContentLoader.get_verification_for(qid)
		var input_row := HBoxContainer.new()
		input_row.add_theme_constant_override("separation", 6)
		_num_input = LineEdit.new()
		_num_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_num_input.custom_minimum_size = Vector2(0, 44)
		_num_input.placeholder_text = "সংখ্যা ও একক লেখো"
		_num_input.text = str(saved.get("raw_input", ""))
		input_row.add_child(_num_input)

		_unit_option = OptionButton.new()
		_unit_option.custom_minimum_size = Vector2(88, 44)
		var units := _unit_choices_for(ver)
		var saved_u := str(saved.get("unit", ""))
		var pick_u := 0
		for u_i in range(units.size()):
			var lbl := units[u_i] if units[u_i] != "" else "একক ছাড়া"
			_unit_option.add_item(lbl)
			if units[u_i] == saved_u:
				pick_u = u_i
		_unit_option.select(pick_u)
		input_row.add_child(_unit_option)
		qvb.add_child(input_row)

	_warn_label = _make_label("", 12, UI.C_BAD)
	_warn_label.visible = false
	qvb.add_child(_warn_label)
	_body_vbox.add_child(q_card)

	_nav_row.visible = true
	_prev_btn.disabled = q_index == 0
	_next_btn.disabled = q_index >= questions.size() - 1
	_paint_btn(_prev_btn, "plank")
	_paint_btn(_next_btn, "plank")

	var ans_cnt := _answered_count()
	_primary_btn.visible = true
	_primary_btn.text = "ফলাফল যাচাই জমা দাও (%s/%s)" % [
		BanglaUtils.to_bangla_digits(ans_cnt),
		BanglaUtils.to_bangla_digits(questions.size()),
	]
	_paint_btn(_primary_btn, "green" if ans_cnt == questions.size() else "gold")
	_secondary_btn.visible = false


func _unit_choices_for(ver: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var exp_u := str(ver.get("expected_unit", "")).strip_edges()
	var si_u := str(ver.get("si_unit", "")).strip_edges()
	if exp_u != "":
		out.append(exp_u)
	if si_u != "" and not (si_u in out):
		out.append(si_u)
	if exp_u in ["m", "km", "cm", "mm"]:
		for lu in ["m", "km", "cm", "mm"]:
			if not (lu in out):
				out.append(lu)
	elif exp_u in ["g", "kg"]:
		for mu in ["kg", "g"]:
			if not (mu in out):
				out.append(mu)
	elif exp_u in ["s", "min", "h"]:
		for tu in ["s", "min", "h"]:
			if not (tu in out):
				out.append(tu)
	if out.is_empty():
		out.append("")
	return out


func submit_assessment() -> Dictionary:
	_save_active_input()
	for i in range(questions.size()):
		if not _is_question_answered(questions[i]):
			q_index = i
			_render()
			if _warn_label != null:
				_warn_label.visible = true
				_warn_label.text = "জমা দেওয়ার আগে সব প্রশ্নের উত্তর দাও (প্রশ্ন %s বাকি)।" % BanglaUtils.to_bangla_digits(i + 1)
			return {"ok": false, "unanswered_index": i}

	report = AssessmentEngine.grade_assessment(chapter_id, questions, responses, AssessmentEngine.DEFAULT_PASS_PCT)

	var qids_used: Array = []
	for q in questions:
		qids_used.append(str(q.get("question_id", "")))
	LocalDB.set_cache_json(LocalDB.personal_key("last_folafol_qids_" + chapter_id), qids_used)

	for item in report.get("correct_items", []):
		var q: Dictionary = item["question"]
		var res: Dictionary = item["result"]
		var cids: Array = q.get("concept_ids", [])
		var pcid := str(cids[0]) if cids.size() > 0 else ""
		LocalDB.record_attempt({
			"source_type": "folafol",
			"activity_id": str(item["question_id"]),
			"chapter_id": chapter_id,
			"concept_id": pcid,
			"submitted_answer": str(res.get("submitted_answer", "")),
			"normalized_value": str(res.get("normalized_value", "")),
			"submitted_unit": str(res.get("submitted_unit", "")),
			"accepted_answer": str(res.get("accepted_answer", "")),
			"is_correct": true,
			"score_awarded": float(item.get("marks", 1.0)),
			"explanation_bn": str(res.get("feedback_bn", "")),
		})
		for mid in q.get("misconception_ids", []):
			if str(mid) != "":
				LocalDB.record_misconception_observation(str(mid), true)

	for item in report.get("incorrect_items", []):
		var q: Dictionary = item["question"]
		var res: Dictionary = item["result"]
		var cids: Array = q.get("concept_ids", [])
		var pcid := str(cids[0]) if cids.size() > 0 else ""
		var mis_id := str(res.get("misconception_id", ""))
		LocalDB.record_attempt({
			"source_type": "folafol",
			"activity_id": str(item["question_id"]),
			"chapter_id": chapter_id,
			"concept_id": pcid,
			"submitted_answer": str(res.get("submitted_answer", "")),
			"normalized_value": str(res.get("normalized_value", "")),
			"submitted_unit": str(res.get("submitted_unit", "")),
			"accepted_answer": str(res.get("accepted_answer", "")),
			"is_correct": false,
			"score_awarded": 0.0,
			"error_category": str(res.get("error_category", "")),
			"misconception_id": mis_id,
			"explanation_bn": str(res.get("feedback_bn", "")),
		})
		if mis_id != "":
			LocalDB.record_misconception_observation(mis_id, false)

	save_result = LocalDB.save_assessment_result({
		"chapter_id": chapter_id,
		"score_pct": report["score_pct"],
		"passed": report["passed"],
		"auto_total": report["auto_total_q"],
		"auto_correct": report["auto_correct_q"],
		"right_answer_wrong_reason": report["right_answer_wrong_reason"],
		"report": {
			"weak_concept_ids": report["weak_concept_ids"],
			"weak_formula_ids": report["weak_formula_ids"],
			"misconception_ids": report["misconception_ids"],
		},
		"answers_payload": report["answers_payload"],
	})
	BondhuAI.check_written_answers(report["open_items"], chapter_id)

	state = "result"
	_render()
	return {"ok": true, "report": report, "save_result": save_result}


func mark_open_self_assessment(question_id: String, level: String) -> void:
	self_assessments[question_id] = level
	if level == "weak_reason" or level == "needs_study":
		report["right_answer_wrong_reason"] = true
		if _rawr_banner != null:
			_rawr_banner.visible = true
	LocalDB.enqueue_sync_event("self_assessment_recorded", question_id, {
		"chapter_id": chapter_id,
		"question_id": question_id,
		"self_assessment": level,
	})


func _render_result_report() -> void:
	var passed := bool(report.get("passed", false))
	var score_pct := float(report.get("score_pct", 0.0))
	var unlocked_next := str(save_result.get("unlocked_next_chapter", ""))

	var hero := _make_plank(UI.C_GOOD_BG if passed else UI.C_BAD_BG, UI.C_GOOD if passed else UI.C_BAD)
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 5)
	hero.add_child(hvb)
	hvb.add_child(_make_label(
		"অভিনন্দন! ফলাফল যাচাই পাস হয়েছে!" if passed else "পাস নম্বর (৬০%) পূর্ণ হয়নি — ভুলগুলো দেখে আবার চেষ্টা করো",
		16,
		UI.C_GOOD if passed else UI.C_BAD
	))
	hvb.add_child(_make_label(
		"প্রাপ্ত নম্বর: %s%% (%s/%s স্বয়ংক্রিয় প্রশ্ন সঠিক · মার্ক: %s/%s)" % [
			BanglaUtils.to_bangla_digits(int(round(score_pct))),
			BanglaUtils.to_bangla_digits(int(report.get("auto_correct_q", 0))),
			BanglaUtils.to_bangla_digits(int(report.get("auto_total_q", 0))),
			BanglaUtils.format_bangla_number(float(report.get("auto_earned_marks", 0.0))),
			BanglaUtils.format_bangla_number(float(report.get("auto_total_marks", 0.0))),
		],
		13,
		BBTheme.TEXT_PRIMARY
	))
	hvb.add_child(_make_label(
		"সঠিক: %s · ভুল: %s · স্ব-মূল্যায়ন: %s" % [
			BanglaUtils.to_bangla_digits(report.get("correct_items", []).size()),
			BanglaUtils.to_bangla_digits(report.get("incorrect_items", []).size()),
			BanglaUtils.to_bangla_digits(report.get("open_items", []).size()),
		],
		12,
		UI.C_INFO
	))

	var ch_row := LocalDB.get_chapter_progress(chapter_id)
	var mastery_val := float(ch_row.get("mastery_pct", score_pct))
	var mbar := ProgressBar.new()
	mbar.custom_minimum_size = Vector2(0, 16)
	mbar.value = mastery_val
	mbar.show_percentage = false
	mbar.add_theme_stylebox_override("background", UI.box(UI.C_TRACK, UI.C_TRACK, 0, 8, 0, 0))
	mbar.add_theme_stylebox_override("fill", UI.box(UI.C_FILL, UI.C_FILL, 0, 8, 0, 0))
	hvb.add_child(_make_label("অধ্যায়ের দক্ষতা: %s%%" % BanglaUtils.to_bangla_digits(int(round(mastery_val))), 12, BBTheme.TEXT_PRIMARY))
	hvb.add_child(mbar)

	if unlocked_next != "":
		var next_meta := ContentLoader.get_chapter_meta(unlocked_next)
		hvb.add_child(_make_label(
			("অধ্যায় %s · %s ভবিষ্যতে যোগ করা হবে।" if unlocked_next in ContentLoader.COMING_LATER else "নতুন অধ্যায় খুলে গেছে: অধ্যায় %s · %s!") % [
				str(next_meta.get("chapter_number_bn", "")),
				str(next_meta.get("title_bn", unlocked_next)),
			],
			13,
			UI.C_GOOD
		))
	_body_vbox.add_child(hero)
	_render_verdicts()

	_rawr_banner = _make_plank(Color("FFF3C9"), Color("EBCB75"))
	_rawr_banner.visible = bool(report.get("right_answer_wrong_reason", false))
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 3)
	_rawr_banner.add_child(rvb)
	rvb.add_child(_make_label("সতর্কতা: উত্তর ঠিক, কিন্তু কারণ স্পষ্ট নয়", 13, UI.C_BAD))
	rvb.add_child(_make_label("একই ধারণার একটি প্রশ্নে উত্তর মিললেও ব্যাখ্যা বা অন্য প্রশ্নে ভুল হয়েছে। সংশ্লিষ্ট ধারণাটি আরেকবার পড়ো।", 12, BBTheme.TEXT_PRIMARY))
	_body_vbox.add_child(_rawr_banner)

	var diag_card := _make_plank()
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 4)
	diag_card.add_child(dvb)
	dvb.add_child(_make_label("শেখার বিশ্লেষণ ও পরামর্শ", 14, UI.C_INFO))

	var rel_names: Array[String] = []
	for cid in report.get("related_concept_ids", []):
		var cobj: Dictionary = ContentLoader.concepts_by_id.get(str(cid), {})
		if not cobj.is_empty():
			rel_names.append(str(cobj.get("concept_name_bn", "")))
	if rel_names.size() > 0:
		dvb.add_child(_make_label("মূল্যায়িত ধারণা: " + ", ".join(rel_names), 12, BBTheme.TEXT_PRIMARY))

	var weak_f_names: Array[String] = []
	for fid in report.get("weak_formula_ids", []):
		var fobj: Dictionary = ContentLoader.formulas_by_id.get(str(fid), {})
		if not fobj.is_empty():
			weak_f_names.append("%s (%s)" % [str(fobj.get("formula_name_bn", "")), str(fobj.get("expression", ""))])
	if weak_f_names.size() > 0:
		dvb.add_child(_make_label("দুর্বল সূত্র: " + ", ".join(weak_f_names), 12, UI.C_BAD))

	var mis_ids: Array = report.get("misconception_ids", [])
	for mid in mis_ids:
		var mobj: Dictionary = ContentLoader.misconceptions_by_id.get(str(mid), {})
		if not mobj.is_empty():
			dvb.add_child(_make_label("সম্ভাব্য ভুল ধারণা: %s — %s" % [
				str(mobj.get("misconception_name_bn", "")),
				str(mobj.get("correct_understanding_bn", "")),
			], 12, UI.C_BAD))

	var sug: Array = report.get("suggested_practice", [])
	if sug.size() > 0:
		dvb.add_child(_make_label("প্রস্তাবিত অনুশীলন:", 12, UI.C_INFO))
		for s in sug:
			dvb.add_child(_make_label("• " + str(s), 12, BBTheme.TEXT_PRIMARY))
	else:
		dvb.add_child(_make_label("সব মূল ধারণায় চমৎকার দখল দেখা গেছে!", 12, UI.C_GOOD))
	_body_vbox.add_child(diag_card)

	var open_items: Array = report.get("open_items", [])
	if open_items.size() > 0:
		var o_card := _make_plank(Color("FFFDF7"), UI.C_INFO)
		var ovb := VBoxContainer.new()
		ovb.add_theme_constant_override("separation", 6)
		o_card.add_child(ovb)
		ovb.add_child(_make_label("উন্মুক্ত প্রশ্ন (স্ব-মূল্যায়ন · পাসের নম্বরে গণ্য নয়, শিক্ষকের জন্য সংরক্ষিত)", 13, UI.C_INFO))
		for oi in open_items:
			var q: Dictionary = oi["question"]
			var qid := str(oi["question_id"])
			ovb.add_child(_make_label(str(q.get("question_bn", "")), 13, BBTheme.TEXT_PRIMARY))
			ovb.add_child(_make_label("তোমার উত্তর: " + str(oi.get("student_answer", "")), 12, BBTheme.TEXT_SECONDARY))
			ovb.add_child(_make_label("নমুনা উত্তর: " + str(oi.get("model_answer_bn", "")), 12, UI.C_GOOD))
			var rub := str(oi.get("marking_rubric_bn", "")).strip_edges()
			if rub != "":
				ovb.add_child(_make_label("নম্বর নির্দেশিকা: " + rub, 12, UI.C_INFO))
			var srow := HBoxContainer.new()
			srow.add_theme_constant_override("separation", 4)
			var choices := [
				["mastered", "পুরোপুরি পেরেছি"],
				["weak_reason", "কারণ দুর্বল"],
				["needs_study", "আবার পড়ব"],
			]
			var row_btns: Array[Button] = []
			for cpair in choices:
				var sb := Button.new()
				sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				sb.custom_minimum_size = Vector2(0, 34)
				sb.add_theme_font_size_override("font_size", 11)
				sb.text = cpair[1]
				_paint_btn(sb, "plank")
				var lvl: String = cpair[0]
				sb.pressed.connect(func():
					mark_open_self_assessment(qid, lvl)
					for rb in row_btns:
						_paint_btn(rb, "plank")
					_paint_btn(sb, "green" if lvl == "mastered" else "gold")
				)
				row_btns.append(sb)
				srow.add_child(sb)
			ovb.add_child(srow)
		_body_vbox.add_child(o_card)

	_nav_row.visible = false
	_primary_btn.visible = true
	_primary_btn.text = "ফিরে যাও"
	_paint_btn(_primary_btn, "green")

	_secondary_btn.visible = true
	_secondary_btn.text = "আবার চেষ্টা করি (নতুন প্রশ্ন)"
	_paint_btn(_secondary_btn, "gold")


## Every machine-checked question with its options, the right one and the student's pick marked.
func _render_verdicts() -> void:
	var results := {}
	for item in report.get("correct_items", []) + report.get("incorrect_items", []):
		results[str(item["question_id"])] = item
	if not report.get("incorrect_items", []).is_empty():
		_body_vbox.add_child(_make_label("📓 ভুলগুলো তোমার ভুলের ঝুলিতে জমা হয়েছে।", 13, UI.C_BAD))
	for i in questions.size():
		var q: Dictionary = questions[i]
		var qid := str(q.get("question_id", ""))
		if not results.has(qid):
			continue
		var item: Dictionary = results[qid]
		var res: Dictionary = item["result"]
		var ok := bool(res["is_correct"])
		var card := _make_plank(UI.C_GOOD_BG if ok else UI.C_BAD_BG, UI.C_GOOD if ok else UI.C_BAD)
		card.name = "Verdict_" + qid
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)
		col.add_child(_make_label("প্রশ্ন %s · %s" % [BanglaUtils.to_bangla_digits(i + 1), "✓ সঠিক" if ok else "✗ ভুল"], 14, UI.C_GOOD if ok else UI.C_BAD))
		col.add_child(_make_label(str(q.get("question_bn", "")), 14))
		var options: Array = q.get("options_bn", [])
		if options.is_empty():
			col.add_child(_make_label("তোমার উত্তর: " + str(res.get("submitted_answer", "")), 13, UI.C_GOOD if ok else UI.C_BAD))
			if not ok:
				col.add_child(_make_label("সঠিক উত্তর: " + str(res.get("accepted_answer", "")), 13, UI.C_GOOD))
		else:
			var right := AnswerChecker.OPTION_LETTERS.find(str(ContentLoader.get_verification_for(qid).get("correct_option", "")))
			var picked := int(responses.get(qid, {}).get("selected_idx", -1))
			for o in options.size():
				var mark := "✓ " if o == right else ("✗ " if o == picked else "    ")
				var ink := UI.C_GOOD if o == right else (UI.C_BAD if o == picked else BBTheme.TEXT_SECONDARY)
				var suffix := "  (তোমার উত্তর)" if o == picked else ""
				col.add_child(_make_label("%s%s) %s%s" % [mark, AnswerChecker.OPTION_LETTERS[o], str(options[o]), suffix], 13, ink))
		if not ok:
			var why := str(res.get("feedback_bn", ""))
			# The general "look at the hints" line makes no sense here: there are no hints in an exam.
			if "ইঙ্গিত" in why:
				why = str(q.get("explanation_bn", ""))
			if why != "":
				col.add_child(_make_label(why, 13))
			for step in item.get("solution_steps", []):
				col.add_child(_make_label("→ " + str(step), 12, UI.C_GOOD))
		_body_vbox.add_child(card)


func _style_page() -> void:
	theme.default_font = ChatUI.REGULAR_FONT
	var field := UI.box(Color.WHITE, Color("99C9F0"), 2, 12, 10, 6)
	for st in ["normal", "focus"]:
		theme.set_stylebox(st, "LineEdit", field)
	theme.set_color("font_color", "LineEdit", BBTheme.TEXT_PRIMARY)
	for st in ["normal", "hover", "pressed", "focus"]:
		theme.set_stylebox(st, "OptionButton", field)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(c, "OptionButton", BBTheme.TEXT_PRIMARY)
	for panel in [$MainVBox/TopBarRow/TitlePlank, $MainVBox/TopBarRow/CountChip]:
		panel.add_theme_stylebox_override("panel", ChatUI.raised_box(BBTheme.BG_CARD, Color("E7C987"), 16, 10, 4))
	_header_title.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	_header_subtitle.add_theme_color_override("font_color", BBTheme.TEXT_SECONDARY)
	_count_label.add_theme_color_override("font_color", UI.C_INFO)
	_paint_btn(_back_btn, "plank")
	var bar := _scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", UI.box(UI.C_TRACK, UI.C_TRACK, 0, 4, 3, 0))
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(st, UI.box(Color("E3C9A0"), Color("E3C9A0"), 0, 4, 3, 0))


## Same look names as BBTheme.apply_big_btn, in the light palette of the newer screens.
func _paint_btn(btn: Button, look: String) -> void:
	var looks := {
		"green": [Color("3F8636"), Color("2B6324"), Color.WHITE],
		"gold": [BBTheme.PASTEL_BLUE, Color("5FA8DE"), Color("163B5C")],
		"plank": [BBTheme.BG_CARD, Color("E3C9A0"), BBTheme.TEXT_PRIMARY],
	}
	var c: Array = looks[look]
	btn.add_theme_font_override("font", ChatUI.BOLD_FONT)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var fill: Color = Color("EFE6D6") if st == "disabled" else (c[0].darkened(0.08) if st == "pressed" else c[0])
		btn.add_theme_stylebox_override(st, ChatUI.raised_box(fill, Color("DDCFB8") if st == "disabled" else c[1], 14, 8, 3))
	for f in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(f, c[2])
	btn.add_theme_color_override("font_disabled_color", BBTheme.TEXT_MUTED)


func _on_prev_pressed() -> void:
	_save_active_input()
	if q_index > 0:
		q_index -= 1
		_render()


func _on_next_pressed() -> void:
	_save_active_input()
	if q_index + 1 < questions.size():
		q_index += 1
		_render()


func _on_primary_pressed() -> void:
	if state == "taking":
		if questions.is_empty():
			_on_back_pressed()
		else:
			submit_assessment()
	else:
		_on_back_pressed()


func _on_secondary_pressed() -> void:
	if state == "result":
		load_assessment(chapter_id)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(CHAPTER_SELECT_SCENE)
