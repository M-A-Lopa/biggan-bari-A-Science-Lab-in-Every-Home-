extends Control

const DASHBOARD_SCENE := "res://scenes/dashboard/student_dashboard.tscn"
const CHAPTER_SELECT_SCENE := "res://scenes/chapter_missions/parle_thekao_screen.tscn"
const FOLAFOL_SCENE := "res://scenes/chapter_missions/folafol_screen.tscn"
const FOLAFOL_SCRIPT := preload("res://scenes/chapter_missions/folafol_screen.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const AnswerChecker := preload("res://scripts/mission/answer_checker.gd")
const HintEngine := preload("res://scripts/mission/hint_engine.gd")
const HintLadder := preload("res://scripts/mission/hint_ladder.gd")
const TeaStallIntro := preload("res://scenes/chapter_missions/tea_stall_intro.gd")
const WhyBox := preload("res://scenes/components/why_box.gd")
const Tutor := preload("res://scripts/bondhu_bot/bondhu_tutor.gd")
const SceneVisual := preload("res://scenes/chapter_missions/scene_visual.gd")

const DIFFICULTY_BN := {
	"basic": "সহজ",
	"intermediate": "মাঝারি",
	"advanced": "উন্নত",
}

const TYPE_LABEL_BN := {
	"numerical": "গাণিতিক",
	"mcq": "বহুনির্বাচনি",
	"decision": "সিদ্ধান্ত",
	"prediction": "অনুমান",
	"conceptual": "ধারণাগত",
}

const KAKA_QUIPS := {
	"PHY_CH01": "ওহে পদার্থবিজ্ঞানী! চা ঠান্ডা হওয়ার আগেই শুনে নাও — পদ্মা সেতু থেকে পতেঙ্গা পর্যন্ত আজ মাপজোকের দারুণ এক কাণ্ড অপেক্ষা করছে!",
	"PHY_CH02": "আরে মেট্রো যাত্রী! আগে দাঁড়াও — এক কাপ গরম চা হাতে নাও, তারপর মেট্রোরেল আর রেলসেতুর গতির রহস্য ধরতে বের হও!",
	"PHY_CH03": "আরে বাহাদুর! মাওয়া যাওয়ার বাসস্ট্যান্ডে কী এক জট পাকিয়েছে শোনো — বল আর ঘর্ষণের সব রহস্য আজ তোমাকেই খুলতে হবে!",
	"PHY_CH04": "চরের বিজ্ঞানী চলে এসেছে! সৌর প্যানেল থেকে রূপপুর পর্যন্ত শক্তির সব হিসাব আজ চায়ের কাপে ঝড় তুলবে!",
}

static var selected_chapter_id: String = "PHY_CH01"
## Set by tea_stall_story.gd: skip this screen's own story page once.
static var story_already_told := false

var chapter_id: String = "PHY_CH01"
var chapter_meta: Dictionary = {}
var scenes: Array = []
var scene_index: int = 0
var challenge_index: int = 0
var state: String = "preview"

var current_challenges: Array = []
var selected_option_idx: int = -1
var hints_revealed: int = 0
var _hints: Array[String] = []
var _ladder: HintLadder
var attempts_on_current: int = 0
var current_solved: bool = false
var solution_unlocked: bool = false
var last_error_category: String = ""
var last_misconception_id: String = ""
var last_feedback_bn: String = ""
var last_is_correct: bool = false
var total_attempts_run: int = 0
var total_wrong_run: int = 0
var solved_challenges_run: int = 0

var _num_input: LineEdit = null
var _unit_option: OptionButton = null
var _option_buttons: Array[Button] = []
var _bot_feedback_lbl: Label = null
var _bot_hints_box: VBoxContainer = null
var _hint_btn: Button = null
var _solution_btn: Button = null
var _solution_box: VBoxContainer = null
var _bot_query_edit: LineEdit = null
var _bot_query_reply: Label = null
var _why: WhyBox = null
var _why_reply: Label = null

@onready var _back_btn: Button = %BackBtn
@onready var _header_title: Label = %HeaderTitle
@onready var _header_subtitle: Label = %HeaderSubtitle
@onready var _net_chip: Label = %NetChipLabel
@onready var _body_vbox: VBoxContainer = %BodyVBox
@onready var _primary_btn: Button = %PrimaryBtn
@onready var _secondary_btn: Button = %SecondaryBtn


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_back_btn.add_theme_stylebox_override("normal", BBTheme.style_box(BBTheme.WOOD, BBTheme.INK, 3, 5, 12, 8, 6))
	_back_btn.add_theme_stylebox_override("hover", BBTheme.style_box(BBTheme.WOOD_RIM, BBTheme.INK, 3, 5, 12, 8, 6))
	_back_btn.add_theme_color_override("font_color", Color.WHITE)
	_back_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_back_btn.add_theme_color_override("font_outline_color", BBTheme.INK)
	_back_btn.add_theme_constant_override("outline_size", 3)

	_back_btn.pressed.connect(_on_back_pressed)
	_primary_btn.pressed.connect(_on_primary_pressed)
	_secondary_btn.pressed.connect(_on_secondary_pressed)

	load_chapter(selected_chapter_id)
	if story_already_told:
		story_already_told = false
		_on_primary_pressed()


func load_chapter(ch_id: String) -> void:
	chapter_id = ch_id
	chapter_meta = ContentLoader.get_chapter_meta(chapter_id)
	scenes = ContentLoader.get_scenes_for_chapter(chapter_id)
	scene_index = 0
	challenge_index = 0
	state = "preview"
	total_attempts_run = 0
	total_wrong_run = 0
	solved_challenges_run = 0
	_render()


func _clear_body() -> void:
	_num_input = null
	_unit_option = null
	_option_buttons.clear()
	_bot_feedback_lbl = null
	_bot_hints_box = null
	_hint_btn = null
	_solution_btn = null
	_solution_box = null
	_bot_query_edit = null
	_why = null
	_why_reply = null
	_bot_query_reply = null
	for child in _body_vbox.get_children():
		_body_vbox.remove_child(child)
		child.queue_free()


func _make_plank(bg: Color = BBTheme.PARCHMENT, border: Color = BBTheme.INK) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", BBTheme.style_box(bg, border, 3, 5, 14, 12, 10))
	return p


func _make_label(txt: String, sz: int = 13, col: Color = BBTheme.INK) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func _render() -> void:
	_clear_body()
	_net_chip.text = "অনলাইন" if SupabaseClient.is_online else "অফলাইন"
	_secondary_btn.visible = false

	var ch_num_bn := str(chapter_meta.get("chapter_number_bn", "১"))
	var ch_title := str(chapter_meta.get("title_bn", chapter_id))
	var mission_title := str(chapter_meta.get("mission_title_bn", "পারলে ঠেকাও!"))

	match state:
		"preview":
			_header_title.text = "অধ্যায় %s · %s" % [ch_num_bn, ch_title]
			_header_subtitle.text = "বিজ্ঞানী টং · %s" % mission_title
			_render_preview()
		"scene_story":
			var sc: Dictionary = scenes[scene_index]
			_header_title.text = str(sc.get("scene_name_bn", ""))
			_header_subtitle.text = "দৃশ্য %s/%s · %s" % [
				BanglaUtils.to_bangla_digits(scene_index + 1),
				BanglaUtils.to_bangla_digits(scenes.size()),
				mission_title,
			]
			_render_scene_story(sc)
		"challenge":
			var sc: Dictionary = scenes[scene_index]
			var ch: Dictionary = current_challenges[challenge_index]
			_header_title.text = str(sc.get("scene_name_bn", ""))
			_header_subtitle.text = "দৃশ্য %s/%s · প্রশ্ন %s/%s" % [
				BanglaUtils.to_bangla_digits(scene_index + 1),
				BanglaUtils.to_bangla_digits(scenes.size()),
				BanglaUtils.to_bangla_digits(challenge_index + 1),
				BanglaUtils.to_bangla_digits(current_challenges.size()),
			]
			_render_challenge(sc, ch)
		"complete":
			_header_title.text = "মিশন সম্পন্ন!"
			_header_subtitle.text = "অধ্যায় %s · %s" % [ch_num_bn, mission_title]
			_render_complete()


func _render_preview() -> void:
	var stall_frame := _make_plank(BBTheme.WOOD, BBTheme.INK)
	var tea := TeaStallIntro.new()
	stall_frame.add_child(tea)
	_body_vbox.add_child(stall_frame)

	var bubble := _make_plank()
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 6)
	bubble.add_child(bvb)
	bvb.add_child(_make_label("বিজ্ঞানী টংয়ের কাকা", 12, BBTheme.TEAL))
	bvb.add_child(_make_label(str(KAKA_QUIPS.get(chapter_id, "")), 13, BBTheme.RED_ACCENT))
	bvb.add_child(_make_label(str(chapter_meta.get("preview_bn", "")), 14, BBTheme.INK))

	var chars: Array = chapter_meta.get("characters", [])
	if chars.size() > 0:
		bvb.add_child(_make_label("অভিযানের সঙ্গীরা: " + ", ".join(chars), 12, BBTheme.TEAL))
	_body_vbox.add_child(bubble)

	_primary_btn.visible = true
	_primary_btn.text = "শুরু করি · " + str(chapter_meta.get("mission_title_bn", "মিশন"))
	BBTheme.apply_big_btn(_primary_btn, "green")


func _scene_badge_for(sc: Dictionary) -> String:
	var stype := str(sc.get("scene_type", "main"))
	if stype == "entry":
		return "ফিরে দেখা"
	if stype == "exit":
		return "চূড়ান্ত দৃশ্য"
	return "মূল দৃশ্য %s" % BanglaUtils.to_bangla_digits(scene_index + 1)


func _scene_lcd_for(sc: Dictionary) -> String:
	var facts: Array = sc.get("real_world_facts", [])
	if facts.size() > 0:
		var f0: Dictionary = facts[0]
		return BanglaUtils.to_bangla_digits(str(f0.get("value", ""))) + " " + str(f0.get("unit", ""))
	var env := str(sc.get("environment_type", ""))
	match env:
		"boatyard": return "VC = 0.1 mm"
		"shipyard": return "LC = 0.01 mm"
		"railway_station": return "২০.১ km"
		"metro_rail": return "১০০ km/h"
		"village_road": return "d = ১.২ km"
		"railway_bridge": return "৪.৮ km"
		"school_field": return "g = ৯.৮ m/s²"
	return "±0.5 m"


func _render_scene_story(sc: Dictionary) -> void:
	var vis_frame := _make_plank(BBTheme.WOOD, BBTheme.INK)
	var vis := SceneVisual.new()
	var chars: Array = chapter_meta.get("characters", [])
	vis.configure(
		str(sc.get("environment_type", "bridge")),
		str(sc.get("scene_id", "")),
		_scene_badge_for(sc),
		_scene_lcd_for(sc),
		chars
	)
	vis_frame.add_child(vis)
	_body_vbox.add_child(vis_frame)

	var story_card := _make_plank()
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 6)
	story_card.add_child(svb)
	svb.add_child(_make_label("স্থান: " + str(sc.get("location_bn", "")), 12, BBTheme.RED_ACCENT))
	svb.add_child(_make_label(str(sc.get("storyline_bn", "")), 14, BBTheme.INK))
	svb.add_child(_make_label(str(sc.get("scene_description_bn", "")), 12, Color("5A4634")))

	if str(sc.get("scene_type", "")) == "entry":
		var prev_ids: Array = sc.get("previous_chapter_dependencies", [])
		if prev_ids.size() > 0:
			var revise_box := _make_plank(Color("FFF4D6"), BBTheme.WOOD)
			var rvb := VBoxContainer.new()
			rvb.add_theme_constant_override("separation", 3)
			revise_box.add_child(rvb)
			rvb.add_child(_make_label("ফিরে দেখা · আগের অধ্যায় থেকে মনে করো", 12, BBTheme.TEAL))
			for cid in prev_ids:
				var cobj: Dictionary = ContentLoader.concepts_by_id.get(str(cid), {})
				if cobj.is_empty():
					continue
				var ch_src := str(cobj.get("chapter_id", ""))
				var ch_bn := "অধ্যায় ১"
				if ch_src != "":
					var src_meta: Dictionary = ContentLoader.get_chapter_meta(ch_src)
					var num_bn := str(src_meta.get("chapter_number_bn", ""))
					if num_bn != "":
						ch_bn = "অধ্যায় " + num_bn
				rvb.add_child(_make_label("• [%s] %s" % [ch_bn, str(cobj.get("concept_name_bn", cid))], 12, BBTheme.INK))
			svb.add_child(revise_box)

	var facts: Array = sc.get("real_world_facts", [])
	if facts.size() > 0:
		var fact_box := _make_plank(Color("EAF7F5"), BBTheme.TEAL)
		var fvb := VBoxContainer.new()
		fvb.add_theme_constant_override("separation", 2)
		fact_box.add_child(fvb)
		fvb.add_child(_make_label("বাস্তব তথ্যবোর্ড", 12, BBTheme.TEAL))
		for f in facts:
			fvb.add_child(_make_label("• %s: %s %s" % [
				str(f.get("fact_bn", "")),
				BanglaUtils.to_bangla_digits(str(f.get("value", ""))),
				str(f.get("unit", "")),
			], 12, BBTheme.INK))
		svb.add_child(fact_box)

	var objs: Array = sc.get("learning_objectives_bn", [])
	if objs.size() > 0:
		svb.add_child(_make_label("শিখনফল (উদ্দেশ্য)", 12, BBTheme.TEAL))
		for o in objs:
			svb.add_child(_make_label("• " + str(o), 12, BBTheme.INK))

	var fids: Array = sc.get("formula_ids", [])
	if fids.size() > 0:
		var formula_strip := _make_plank(Color("FFFDF7"), BBTheme.INK)
		var flvb := VBoxContainer.new()
		flvb.add_theme_constant_override("separation", 2)
		formula_strip.add_child(flvb)
		flvb.add_child(_make_label("প্রয়োজনীয় সূত্র", 11, BBTheme.TEAL))
		for fid in fids:
			var fobj: Dictionary = ContentLoader.formulas_by_id.get(str(fid), {})
			if not fobj.is_empty():
				flvb.add_child(_make_label("%s: %s" % [
					str(fobj.get("formula_name_bn", "")),
					BanglaUtils.format_formula_latin(str(fobj.get("expression", ""))),
				], 13, BBTheme.INK))
		svb.add_child(formula_strip)

	_body_vbox.add_child(story_card)

	_primary_btn.visible = true
	_primary_btn.text = "চ্যালেঞ্জ শুরু করি"
	BBTheme.apply_big_btn(_primary_btn, "green")


func _reset_challenge_attempt_state() -> void:
	selected_option_idx = -1
	hints_revealed = 0
	_hints.clear()
	_ladder = null
	attempts_on_current = 0
	current_solved = false
	solution_unlocked = false
	last_error_category = ""
	last_misconception_id = ""
	last_feedback_bn = ""
	last_is_correct = false


func _render_challenge(sc: Dictionary, ch: Dictionary) -> void:
	var vis_frame := _make_plank(BBTheme.WOOD, BBTheme.INK)
	var vis := SceneVisual.new()
	vis.custom_minimum_size = Vector2(0, 145)
	vis.configure(
		str(sc.get("environment_type", "bridge")),
		str(sc.get("scene_id", "")),
		_scene_badge_for(sc),
		_scene_lcd_for(sc),
		[]
	)
	vis_frame.add_child(vis)
	_body_vbox.add_child(vis_frame)

	var ctype := str(ch.get("challenge_type", "numerical"))
	var diff := str(ch.get("difficulty_level", "basic"))
	var ver: Dictionary = ContentLoader.get_verification_for(str(ch.get("challenge_id", "")))

	var q_card := _make_plank()
	var qvb := VBoxContainer.new()
	qvb.add_theme_constant_override("separation", 6)
	q_card.add_child(qvb)

	var meta_line := "%s · %s · মান: %s" % [
		TYPE_LABEL_BN.get(ctype, ctype),
		DIFFICULTY_BN.get(diff, diff),
		BanglaUtils.to_bangla_digits(challenge_index + 1) + "/" + BanglaUtils.to_bangla_digits(current_challenges.size()),
	]
	qvb.add_child(_make_label(meta_line, 11, BBTheme.TEAL))
	qvb.add_child(_make_label(str(ch.get("challenge_title_bn", "")), 15, BBTheme.RED_ACCENT))
	var instr := str(ch.get("instruction_bn", "")).strip_edges()
	if instr != "":
		qvb.add_child(_make_label(instr, 12, Color("5A4634")))
	qvb.add_child(_make_label(str(ch.get("question_bn", "")), 15, BBTheme.INK))

	var given := str(ch.get("given_information_bn", "")).strip_edges()
	if given != "":
		var g_box := _make_plank(Color("E9F6DC"), BBTheme.GREEN_DARK)
		g_box.add_child(_make_label("দেওয়া আছে: " + given, 12, BBTheme.INK))
		qvb.add_child(g_box)

	var fids: Array = ch.get("formula_ids", [])
	if fids.is_empty():
		fids = sc.get("formula_ids", [])
	if fids.size() > 0:
		var f_lines: Array[String] = []
		for fid in fids:
			var fobj: Dictionary = ContentLoader.formulas_by_id.get(str(fid), {})
			if not fobj.is_empty():
				f_lines.append(BanglaUtils.format_formula_latin(str(fobj.get("expression", ""))))
		if f_lines.size() > 0:
			var f_box := _make_plank(Color("FFFDF7"), BBTheme.INK)
			f_box.add_child(_make_label("সূত্র: " + " | ".join(f_lines), 13, BBTheme.INK))
			qvb.add_child(f_box)

	var options: Array = ch.get("options_bn", [])
	if ctype == "numerical" or (options.is_empty() and str(ver.get("answer_type", "")) == "numerical"):
		var input_row := HBoxContainer.new()
		input_row.add_theme_constant_override("separation", 6)
		_num_input = LineEdit.new()
		_num_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_num_input.custom_minimum_size = Vector2(0, 44)
		_num_input.placeholder_text = "উত্তর লেখো (যেমন: ১৫০ বা 150)"
		input_row.add_child(_num_input)

		_unit_option = OptionButton.new()
		_unit_option.custom_minimum_size = Vector2(88, 44)
		var unit_choices := _build_unit_choices(ver)
		for u in unit_choices:
			_unit_option.add_item(u if u != "" else "একক ছাড়া")
		_unit_option.select(0)
		input_row.add_child(_unit_option)
		qvb.add_child(input_row)
	elif options.size() > 0:
		for i in range(options.size()):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 44)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", 13)
			btn.text = "%s) %s" % [AnswerChecker.OPTION_LETTERS[i], str(options[i])]
			BBTheme.apply_big_btn(btn, "plank")
			var idx := i
			btn.pressed.connect(func(): _on_option_selected(idx))
			_option_buttons.append(btn)
			qvb.add_child(btn)
	else:
		_num_input = LineEdit.new()
		_num_input.custom_minimum_size = Vector2(0, 44)
		_num_input.placeholder_text = "তোমার উত্তর বাংলায় লেখো"
		qvb.add_child(_num_input)

	_body_vbox.add_child(q_card)

	var bot_card := _make_plank(Color("FFFDF7"), BBTheme.TEAL)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 6)
	bot_card.add_child(bvb)
	bvb.add_child(_make_label("বন্ধু Bot", 13, BBTheme.TEAL))

	_bot_feedback_lbl = _make_label("চ্যালেঞ্জটি সমাধান করো; ভুল হলে বা সাহায্য লাগলে আমি ধাপে ধাপে ইঙ্গিত দেব।", 13, BBTheme.INK)
	bvb.add_child(_bot_feedback_lbl)

	_why = WhyBox.new()
	bvb.add_child(_why)
	var why_reply := _make_label("", 13, BBTheme.INK)
	why_reply.visible = false
	bvb.add_child(why_reply)
	_why_reply = why_reply
	_why.replied.connect(func(text: String, _label: String):
		why_reply.text = text
		why_reply.show())

	_bot_hints_box = VBoxContainer.new()
	_bot_hints_box.add_theme_constant_override("separation", 4)
	bvb.add_child(_bot_hints_box)

	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 6)
	_hint_btn = Button.new()
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.custom_minimum_size = Vector2(0, 38)
	_hint_btn.text = "পরবর্তী ইঙ্গিত (০/৩)"
	BBTheme.apply_big_btn(_hint_btn, "gold")
	_hint_btn.pressed.connect(_on_next_hint_pressed)
	hint_row.add_child(_hint_btn)

	_solution_btn = Button.new()
	_solution_btn.visible = false
	_solution_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_solution_btn.custom_minimum_size = Vector2(0, 38)
	_solution_btn.text = "ধারণা ও সমাধান দেখো"
	BBTheme.apply_big_btn(_solution_btn, "plank")
	_solution_btn.pressed.connect(_on_show_solution_pressed)
	hint_row.add_child(_solution_btn)
	bvb.add_child(hint_row)

	_solution_box = VBoxContainer.new()
	_solution_box.visible = false
	_solution_box.add_theme_constant_override("separation", 4)
	bvb.add_child(_solution_box)

	var ask_row := HBoxContainer.new()
	ask_row.add_theme_constant_override("separation", 6)
	_bot_query_edit = LineEdit.new()
	_bot_query_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bot_query_edit.placeholder_text = "বন্ধু Bot-কে ধারণা প্রশ্ন করো..."
	ask_row.add_child(_bot_query_edit)

	var ask_btn := Button.new()
	ask_btn.custom_minimum_size = Vector2(76, 38)
	ask_btn.text = "জিজ্ঞেস"
	BBTheme.apply_big_btn(ask_btn, "plank")
	ask_btn.pressed.connect(_on_ask_bot_pressed)
	ask_row.add_child(ask_btn)
	bvb.add_child(ask_row)

	_bot_query_reply = _make_label("", 12, Color("1F7A74"))
	_bot_query_reply.visible = false
	bvb.add_child(_bot_query_reply)

	_body_vbox.add_child(bot_card)
	_update_challenge_buttons()


func _build_unit_choices(ver: Dictionary) -> Array[String]:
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


func _on_option_selected(idx: int) -> void:
	if current_solved:
		return
	selected_option_idx = idx
	for i in range(_option_buttons.size()):
		BBTheme.apply_big_btn(_option_buttons[i], "gold" if i == idx else "plank")


func _on_ask_bot_pressed() -> void:
	if _bot_query_edit == null or _bot_query_reply == null:
		return
	var ch: Dictionary = current_challenges[challenge_index]
	var reply_label := _bot_query_reply
	var question := _bot_query_edit.text
	if question.strip_edges() != "" and await BondhuAI.refresh():
		var tutor := Tutor.new()
		tutor.context = {"source": "bot_question", "chapter_id": chapter_id, "activity_id": str(ch.get("challenge_id", ""))}
		var told: Dictionary = await tutor.answer(question)
		if is_instance_valid(reply_label):
			reply_label.text = str(told["text"])
			reply_label.show()
		return
	if not is_instance_valid(reply_label):
		return
	var res := HintEngine.handle_student_bot_query(question, ch, false)
	_bot_query_reply.visible = true
	var reply := str(res.get("reply_bn", ""))
	if res.get("show_local_concepts", false):
		var ver := ContentLoader.get_verification_for(str(ch.get("challenge_id", "")))
		var cs := HintEngine.get_concept_and_solution(ch, ver)
		for c in cs.get("concepts", []):
			reply += "\n• %s: %s" % [str(c.get("name_bn", "")), str(c.get("explanation_bn", ""))]
	_bot_query_reply.text = reply


func _on_next_hint_pressed() -> void:
	_reveal_hint("")
	_refresh_hints_ui()


## common_wrong: the known wrong answer just given, or "" when the student only asks for a hint.
func _reveal_hint(common_wrong: String) -> void:
	if hints_revealed >= 3:
		return
	hints_revealed += 1
	if _ladder == null:
		_ladder = HintLadder.new(current_challenges[challenge_index])
	_hints.append(_ladder.after_wrong(common_wrong, hints_revealed) if common_wrong != "" else _ladder.next(hints_revealed))


func _on_show_solution_pressed() -> void:
	solution_unlocked = true
	_refresh_solution_ui()
	_update_challenge_buttons()


func _refresh_hints_ui() -> void:
	if _bot_hints_box == null:
		return
	for c in _bot_hints_box.get_children():
		_bot_hints_box.remove_child(c)
		c.queue_free()

	for i in _hints.size():
		var h_box := _make_plank(Color("FFF3C9"), BBTheme.GOLD_DARK)
		h_box.add_child(_make_label("ইঙ্গিত %s: %s" % [BanglaUtils.to_bangla_digits(i + 1), _hints[i]], 12, BBTheme.INK))
		_bot_hints_box.add_child(h_box)

	if _hint_btn != null:
		_hint_btn.text = "পরবর্তী ইঙ্গিত (%s/৩)" % BanglaUtils.to_bangla_digits(hints_revealed)
		_hint_btn.disabled = hints_revealed >= 3

	if _solution_btn != null:
		_solution_btn.visible = hints_revealed >= 3 or current_solved


func _refresh_solution_ui() -> void:
	if _solution_box == null:
		return
	for c in _solution_box.get_children():
		_solution_box.remove_child(c)
		c.queue_free()
	_solution_box.visible = solution_unlocked
	if not solution_unlocked:
		return

	var ch: Dictionary = current_challenges[challenge_index]
	var ver := ContentLoader.get_verification_for(str(ch.get("challenge_id", "")))
	var info := HintEngine.get_concept_and_solution(ch, ver)

	var sol_card := _make_plank(Color("E9F6DC"), BBTheme.GREEN_DARK)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 3)
	sol_card.add_child(svb)
	svb.add_child(_make_label("ধারণা ও সমাধানের ধাপ", 12, BBTheme.GREEN_DARK))
	for c in info.get("concepts", []):
		svb.add_child(_make_label("• %s: %s" % [str(c.get("name_bn", "")), str(c.get("explanation_bn", ""))], 12, BBTheme.INK))
	for step in info.get("solution_steps", []):
		svb.add_child(_make_label("→ " + str(step), 12, BBTheme.INK))
	_solution_box.add_child(sol_card)


func submit_current_attempt(override_raw_input: String = "", override_opt_idx: int = -99, override_unit_txt: String = "") -> Dictionary:
	var ch: Dictionary = current_challenges[challenge_index]
	var ch_id := str(ch.get("challenge_id", ""))
	var ver := ContentLoader.get_verification_for(ch_id)

	var raw_in := override_raw_input
	var opt_idx := selected_option_idx if override_opt_idx == -99 else override_opt_idx
	var unit_txt := override_unit_txt

	if override_raw_input == "" and _num_input != null:
		raw_in = _num_input.text
	if unit_txt == "" and _unit_option != null and _unit_option.selected >= 0:
		var u_lbl := _unit_option.get_item_text(_unit_option.selected)
		unit_txt = "" if u_lbl == "একক ছাড়া" else u_lbl

	if _option_buttons.size() > 0 and opt_idx < 0:
		_bot_feedback_lbl.add_theme_color_override("font_color", BBTheme.RED_ACCENT)
		_bot_feedback_lbl.text = "আগে নিচের বিকল্পগুলো থেকে একটি বেছে নাও।"
		return {"ok": false, "empty": true}

	if _num_input != null and raw_in.strip_edges() == "":
		_bot_feedback_lbl.add_theme_color_override("font_color", BBTheme.RED_ACCENT)
		_bot_feedback_lbl.text = "আগে তোমার উত্তর লেখো।"
		return {"ok": false, "empty": true}

	var check := AnswerChecker.check_challenge_answer(ch, ver, raw_in, opt_idx, unit_txt)
	attempts_on_current += 1
	total_attempts_run += 1

	var is_correct := bool(check["is_correct"])
	last_is_correct = is_correct
	last_error_category = str(check["error_category"])
	last_misconception_id = str(check["misconception_id"])
	last_feedback_bn = str(check["feedback_bn"])

	var cids: Array = ch.get("concept_ids", [])
	var primary_cid := str(cids[0]) if cids.size() > 0 else ""

	if not is_correct:
		total_wrong_run += 1
		_reveal_hint(str(check.get("common_wrong", "")))

	LocalDB.record_attempt({
		"source_type": "mission",
		"activity_id": ch_id,
		"chapter_id": chapter_id,
		"concept_id": primary_cid,
		"submitted_answer": str(check["submitted_answer"]),
		"normalized_value": str(check["normalized_value"]),
		"submitted_unit": str(check["submitted_unit"]),
		"accepted_answer": str(check["accepted_answer"]),
		"is_correct": is_correct,
		"error_category": last_error_category,
		"misconception_id": last_misconception_id,
		"hints_used": hints_revealed,
		"explanation_bn": last_feedback_bn,
	})

	if is_correct:
		if not current_solved:
			solved_challenges_run += 1
		current_solved = true
		solution_unlocked = true
		if opt_idx >= 0 and opt_idx < _option_buttons.size():
			BBTheme.apply_big_btn(_option_buttons[opt_idx], "green")
		if _bot_feedback_lbl != null:
			_bot_feedback_lbl.add_theme_color_override("font_color", BBTheme.GREEN_DARK)
			_bot_feedback_lbl.text = "সঠিক হয়েছে! " + last_feedback_bn
	else:
		if opt_idx >= 0 and opt_idx < _option_buttons.size():
			BBTheme.apply_big_btn(_option_buttons[opt_idx], "red")
		if _bot_feedback_lbl != null:
			_bot_feedback_lbl.add_theme_color_override("font_color", BBTheme.RED_ACCENT)
			_bot_feedback_lbl.text = "ভুলের ধরন: %s\n%s" % [
				HintEngine.error_label_bn(last_error_category),
				last_feedback_bn,
			]

	if _why != null:
		_why_reply.hide()
		_why.open(ch_id, chapter_id, is_correct)
	_refresh_hints_ui()
	_refresh_solution_ui()
	_update_challenge_buttons()
	return check


func _update_challenge_buttons() -> void:
	if current_solved:
		_primary_btn.text = _next_button_label()
		BBTheme.apply_big_btn(_primary_btn, "green")
		_secondary_btn.visible = false
	else:
		_primary_btn.text = "উত্তর যাচাই করো"
		BBTheme.apply_big_btn(_primary_btn, "green")
		if solution_unlocked:
			_secondary_btn.visible = true
			_secondary_btn.text = _next_button_label()
			BBTheme.apply_big_btn(_secondary_btn, "gold")
		else:
			_secondary_btn.visible = false


func _next_button_label() -> String:
	if challenge_index + 1 < current_challenges.size():
		return "পরবর্তী চ্যালেঞ্জ"
	if scene_index + 1 < scenes.size():
		return "পরবর্তী দৃশ্য"
	return "মিশন সম্পন্ন করো"


func _advance_after_challenge() -> void:
	var sc: Dictionary = scenes[scene_index]
	var sc_id := str(sc.get("scene_id", ""))
	var done_cnt := challenge_index + 1
	LocalDB.upsert_mission_scene_progress(
		sc_id,
		chapter_id,
		done_cnt >= current_challenges.size(),
		done_cnt,
		current_challenges.size()
	)

	if challenge_index + 1 < current_challenges.size():
		challenge_index += 1
		_reset_challenge_attempt_state()
		_render()
		return

	if scene_index + 1 < scenes.size():
		scene_index += 1
		LocalDB.update_chapter_progress(chapter_id, {
			"mission_started": 1,
			"current_scene_order": scene_index + 1,
		})
		state = "scene_story"
		_render()
		return

	_finish_mission()


func _finish_mission() -> void:
	var total_ch := 0
	for sc in scenes:
		total_ch += ContentLoader.get_challenges_for_scene(str(sc.get("scene_id", ""))).size()
	var prev: Dictionary = LocalDB.get_chapter_progress(chapter_id)
	var prev_mastery := float(prev.get("mastery_pct", 0.0))
	var mission_mastery := maxf(prev_mastery, clampf(float(solved_challenges_run) / float(maxi(1, total_ch)) * 50.0, 25.0, 50.0))

	LocalDB.update_chapter_progress(chapter_id, {
		"mission_started": 1,
		"mission_completed": 1,
		"current_scene_order": scenes.size(),
		"mastery_pct": mission_mastery,
	})
	LocalDB.enqueue_sync_event(
		"mission_completed",
		str(chapter_meta.get("mission_id", chapter_id)),
		{
			"chapter_id": chapter_id,
			"scenes_completed": scenes.size(),
			"solved_challenges": solved_challenges_run,
			"total_attempts": total_attempts_run,
			"wrong_attempts": total_wrong_run,
		}
	)
	state = "complete"
	_render()


func _render_complete() -> void:
	var card := _make_plank()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	vb.add_child(_make_label("অভিনন্দন! মিশন সম্পন্ন হয়েছে", 18, BBTheme.GREEN_DARK))
	vb.add_child(_make_label("তুমি %sটি দৃশ্য এবং সব চ্যালেঞ্জ শেষ করেছ।" % BanglaUtils.to_bangla_digits(scenes.size()), 14, BBTheme.INK))

	var stats := _make_plank(Color("EAF7F5"), BBTheme.TEAL)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 3)
	stats.add_child(svb)
	svb.add_child(_make_label("মোট চেষ্টা: %s বার" % BanglaUtils.to_bangla_digits(total_attempts_run), 13, BBTheme.INK))
	svb.add_child(_make_label("সঠিক সমাধান: %s টি" % BanglaUtils.to_bangla_digits(solved_challenges_run), 13, BBTheme.GREEN_DARK))
	svb.add_child(_make_label("ভুলের ঝুলিতে জমা: %s টি" % BanglaUtils.to_bangla_digits(total_wrong_run), 13, BBTheme.RED_ACCENT))
	vb.add_child(stats)

	vb.add_child(_make_label("এবার ফলাফল যাচাই দিয়ে এই অধ্যায়ের দক্ষতা প্রমাণ করো এবং পরের অধ্যায় খোলো!", 13, BBTheme.INK))
	_body_vbox.add_child(card)

	_primary_btn.visible = true
	_primary_btn.text = "আমার বিজ্ঞানবাড়িতে ফিরে যাও"
	BBTheme.apply_big_btn(_primary_btn, "green")

	_secondary_btn.visible = true
	_secondary_btn.text = "ফলাফল যাচাই"
	_secondary_btn.disabled = false
	BBTheme.apply_big_btn(_secondary_btn, "gold")


func _on_primary_pressed() -> void:
	match state:
		"preview":
			if scenes.is_empty():
				return
			LocalDB.update_chapter_progress(chapter_id, {"mission_started": 1})
			state = "scene_story"
			_render()
		"scene_story":
			var sc: Dictionary = scenes[scene_index]
			current_challenges = ContentLoader.get_challenges_for_scene(str(sc.get("scene_id", "")))
			challenge_index = 0
			_reset_challenge_attempt_state()
			if current_challenges.is_empty():
				_advance_after_challenge()
			else:
				state = "challenge"
				_render()
		"challenge":
			if current_solved:
				_advance_after_challenge()
			else:
				submit_current_attempt()
		"complete":
			get_tree().change_scene_to_file(DASHBOARD_SCENE)


func _on_secondary_pressed() -> void:
	if state == "challenge" and solution_unlocked:
		_advance_after_challenge()
	elif state == "complete":
		FOLAFOL_SCRIPT.selected_chapter_id = chapter_id
		get_tree().change_scene_to_file(FOLAFOL_SCENE)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(CHAPTER_SELECT_SCENE)