extends Control
## ভুলের ঝুলি (Error Notebook). Opened from the student dashboard.
## Same look as আমার অগ্রগতি: cream page, gold band, pastel cards (dash_ui.gd).
##
## Mistakes are grouped by topic with the same rules as আমার অগ্রগতি (student_analytics.gd),
## and the tick saves through the same LocalDB.set_topic_revised(), so both pages always agree.
## Everything reads LocalDB and bundled content, so the page works offline.

const DASHBOARD_SCENE := "res://scenes/dashboard/student_dashboard.tscn"
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const Analytics := preload("res://scripts/progress/student_analytics.gd")
const HintEngine := preload("res://scripts/mission/hint_engine.gd")
const AssessmentEngine := preload("res://scripts/mission/assessment_engine.gd")
const BOLD_FONT := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const BOT := preload("res://assets/illustrations/bondhu_bot/bondhu_bot.png")

const MONTHS_BN := ["জানুয়ারি", "ফেব্রুয়ারি", "মার্চ", "এপ্রিল", "মে", "জুন", "জুলাই", "আগস্ট", "সেপ্টেম্বর", "অক্টোবর", "নভেম্বর", "ডিসেম্বর"]

## Where the report is saved. Empty = the device's Downloads folder, else the app's own folder.
var export_dir := ""

var _content: VBoxContainer
var _stat_total: PanelContainer
var _stat_open: PanelContainer
var _stat_done: PanelContainer
var _save_btn: Button
var _toast_holder: CenterContainer
var _toast_label: Label
var _toast_tween: Tween

var _errors: Array = []
var _topics: Array = []
var _repeats := {}  # misconception_id -> how many times it came back
var _chapter := ""  # "" = all chapters
var _category := ""  # "" = all kinds
var _expanded := {}  # topic_id -> true when its mistakes are showing
var _solutions := {}  # activity_id -> true when its solution is showing
var _show_done := false


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_build_shell()
	_load()
	var open_topics := Analytics.revisit_topics(_topics)
	if not open_topics.is_empty():
		_expanded[str(open_topics[0]["topic_id"])] = true
	_render()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(DASHBOARD_SCENE)


# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

func _build_shell() -> void:
	var bg := ColorRect.new()
	bg.color = UI.C_PAGE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 12)
	scroll.add_child(main)

	var band := PanelContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_PASS
	band.add_theme_stylebox_override("panel", UI.band_box())
	main.add_child(band)
	var band_col := VBoxContainer.new()
	band_col.add_theme_constant_override("separation", 10)
	band.add_child(band_col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	band_col.add_child(top)
	var back := Button.new()
	back.name = "BackButton"
	back.text = "‹"
	back.accessibility_name = "ফিরে যাও"
	back.custom_minimum_size = Vector2(44, 44)
	back.add_theme_font_size_override("font_size", 26)
	UI.plain_btn(back, UI.C_CARD, UI.C_INK)
	back.pressed.connect(_go_back)
	top.add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	top.add_child(titles)
	titles.add_child(_bold("ভুলের ঝুলি", 20, UI.C_INK))
	titles.add_child(UI.label("ভুলগুলো দেখো, বুঝে নাও, আবার শেখো", 12, UI.C_AVATAR_TEXT))
	_save_btn = Button.new()
	_save_btn.name = "SaveButton"
	_save_btn.text = "ডাউনলোড"
	_save_btn.custom_minimum_size = Vector2(92, 40)
	_save_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_save_btn.add_theme_font_override("font", BOLD_FONT)
	_save_btn.add_theme_font_size_override("font_size", 13)
	UI.plain_btn(_save_btn, UI.C_CARD, UI.C_AVATAR_TEXT)
	_save_btn.pressed.connect(_save_report)
	top.add_child(_save_btn)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	band_col.add_child(stats)
	_stat_total = UI.stat_tile("মোট ভুল", "০")
	_stat_open = UI.stat_tile("শেখা বাকি", "০")
	_stat_done = UI.stat_tile("আবার শিখেছি", "০")
	for tile in [_stat_total, _stat_open, _stat_done]:
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		stats.add_child(tile)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 28)
	main.add_child(margin)
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.add_theme_constant_override("separation", 12)
	margin.add_child(_content)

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


func _load() -> void:
	var detections := LocalDB.get_ai_detections()
	_errors = Analytics.tag_errors(LocalDB.get_errors(), detections, ContentLoader.verifications_by_target)
	_repeats.clear()
	for r in Analytics.repeating_misconceptions(_errors, detections):
		_repeats[r["misconception_id"]] = r["times"]
	_topics = Analytics.build_topics(
		_errors,
		LocalDB.get_topic_revisions(),
		ContentLoader.concepts_by_id,
		ContentLoader.misconceptions_by_id,
		ContentLoader.chapters_by_id
	)


func _render() -> void:
	var open := _errors.filter(func(e): return int(e.get("reviewed", 0)) == 0).size()
	UI.set_stat(_stat_total, _bn(_errors.size()))
	UI.set_stat(_stat_open, _bn(open))
	UI.set_stat(_stat_done, _bn(_errors.size() - open))
	_save_btn.visible = not _errors.is_empty()

	UI.clear(_content)
	if _errors.is_empty():
		_content.add_child(_bot_card("ঝুলি এখনো ফাঁকা!", "মিশন বা ফলাফল যাচাইয়ে কোনো উত্তর ভুল হলে সেটা এখানে জমা হবে। তখন আমরা একসাথে আবার শিখে নেব।"))
		return

	_add_filters()
	var by_topic := {}
	for e in _filtered():
		var key := Analytics.topic_key(e)
		if not by_topic.has(key):
			by_topic[key] = []
		by_topic[key].append(e)
	var open_topics := _topics.filter(func(t): return t["needs_revision"] and by_topic.has(t["topic_id"]))
	var done_topics := _topics.filter(func(t): return not t["needs_revision"] and by_topic.has(t["topic_id"]))

	_add_repeats()
	if open_topics.is_empty():
		_content.add_child(_bot_card("দারুণ!", "এখানকার সব ভুল তুমি আবার শিখে নিয়েছ।" if not done_topics.is_empty() else "এই বাছাইয়ে কোনো ভুল নেই।"))
	for t in open_topics:
		_content.add_child(_topic_card(t, by_topic[t["topic_id"]]))

	if not done_topics.is_empty():
		var toggle := UI.small_link(("▾ " if _show_done else "▸ ") + "আবার শেখা হয়ে গেছে (%s)" % _bn(done_topics.size()))
		toggle.name = "DoneToggle"
		toggle.custom_minimum_size = Vector2(0, 40)
		toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
		toggle.pressed.connect(func():
			_show_done = not _show_done
			_render()
		)
		_content.add_child(toggle)
		if _show_done:
			for t in done_topics:
				_content.add_child(_topic_card(t, by_topic[t["topic_id"]]))
	_let_drags_scroll(_content)


# ---------------------------------------------------------------------------
# Filters: chapter and kind of mistake
# ---------------------------------------------------------------------------

func _filtered() -> Array:
	return _errors.filter(func(e):
		return (_chapter == "" or str(e.get("chapter_id", "")) == _chapter) \
			and (_category == "" or str(e.get("error_category", "")) == _category))


func _add_filters() -> void:
	var chapters := {}
	var categories := {}
	for e in _errors:
		var ch := str(e.get("chapter_id", ""))
		chapters[ch] = int(chapters.get(ch, 0)) + 1
		if _chapter == "" or ch == _chapter:
			var cat := str(e.get("error_category", ""))
			if cat != "":
				categories[cat] = int(categories.get(cat, 0)) + 1
	var box := VBoxContainer.new()
	box.name = "Filters"
	box.add_theme_constant_override("separation", 8)
	_content.add_child(box)

	if chapters.size() > 1:
		var row := _flow()
		box.add_child(row)
		row.add_child(_filter_btn("সব অধ্যায়", _chapter == "", func(): _set_filter("", _category)))
		var ids := chapters.keys()
		ids.sort()
		for id in ids:
			row.add_child(_filter_btn("%s (%s)" % [Analytics.chapter_short(id, ContentLoader.chapters_by_id), _bn(chapters[id])],
				_chapter == id, func(): _set_filter(id, "")))
	if categories.size() > 1 or _category != "":
		var row := _flow()
		box.add_child(row)
		row.add_child(_filter_btn("সব ধরনের ভুল", _category == "", func(): _set_filter(_chapter, "")))
		for cat in categories:
			row.add_child(_filter_btn("%s (%s)" % [HintEngine.error_label_bn(cat), _bn(categories[cat])],
				_category == cat, func(): _set_filter(_chapter, cat)))


func _set_filter(chapter: String, category: String) -> void:
	_chapter = chapter
	_category = category
	_render()


func _filter_btn(text: String, active: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", 13)
	var bg := UI.C_BAND if active else UI.C_CARD
	var border := UI.C_BAND_DEEP if active else UI.C_CARD_BORDER
	UI.plain_btn(b, bg, UI.C_INK if active else UI.C_MUTED, border)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st)
		sb.content_margin_left = 13
		sb.content_margin_right = 13
	b.pressed.connect(on_press)
	return b


# ---------------------------------------------------------------------------
# Misconceptions that keep coming back
# ---------------------------------------------------------------------------

func _add_repeats() -> void:
	var open_now := {}
	for e in _filtered():
		if int(e.get("reviewed", 0)) == 0:
			open_now[e["tag_id"]] = true
	var ids := _repeats.keys().filter(func(id): return open_now.has(id) and ContentLoader.misconceptions_by_id.has(id))
	if ids.is_empty():
		return
	var card := UI.card(UI.C_WARN_BG, BBTheme.menu_theme("amber")["border"])
	card.name = "Repeats"
	var col: VBoxContainer = card.get_child(0)
	col.add_child(_bold("যে ভুল ধারণা বারবার আসছে", 16, UI.C_WARN))
	for id in ids:
		var m: Dictionary = ContentLoader.misconceptions_by_id[id]
		col.add_child(_bold("%s (%s বার)" % [m["misconception_name_bn"], _bn(_repeats[id])], 14, UI.C_INK))
		col.add_child(UI.label("ঠিকটা হলো: " + str(m["correct_understanding_bn"]), 13, UI.C_INK))
	_content.add_child(card)


## The best-supported misconception among the tries at one question, or {}.
func _tagged(errors: Array) -> Dictionary:
	for source in ["rule", "ai", "guess"]:
		for e in errors:
			if e["tag_source"] == source and ContentLoader.misconceptions_by_id.has(e["tag_id"]):
				return e
	return {}


# ---------------------------------------------------------------------------
# Topic cards
# ---------------------------------------------------------------------------

## errors: this topic's mistakes that match the filters, newest first.
func _topic_card(t: Dictionary, errors: Array) -> PanelContainer:
	var topic_id := str(t["topic_id"])
	var done: bool = not t["needs_revision"]
	var th: Dictionary = BBTheme.menu_theme("mint" if done else "rose")
	var card := UI.card(UI.C_CARD, th["border"])
	card.name = "Topic_" + topic_id.validate_node_name()
	var col: VBoxContainer = card.get_child(0)
	col.add_theme_constant_override("separation", 10)

	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", UI.box(th["bg"], th["border"], 1, 14, 12, 8))
	col.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	head.add_child(row)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 4)
	row.add_child(names)
	names.add_child(_bold(str(t["name_bn"]), 16, th["title"]))
	var chips := _flow()
	names.add_child(chips)
	if str(t["chapter_short_bn"]) != "":
		chips.add_child(UI.chip(str(t["chapter_short_bn"]), UI.C_INFO_BG, UI.C_INFO))
	if done:
		chips.add_child(UI.chip("শিখেছি ✓", UI.C_GOOD_BG, UI.C_GOOD))
	else:
		chips.add_child(UI.chip("%s টি ভুল" % _bn(t["open"]), UI.C_CARD, UI.C_BAD))
		if t["reappeared"]:
			chips.add_child(UI.chip("আবার ভুল হয়েছে", UI.C_WARN_BG, UI.C_WARN))
	var is_open := _expanded.has(topic_id)
	var more := UI.small_link("কম দেখাও" if is_open else "দেখো")
	more.name = "More"
	more.custom_minimum_size = Vector2(44, 44)
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.pressed.connect(_toggle.bind(_expanded, topic_id))
	row.add_child(more)
	if not is_open:
		return card

	# The same question can be missed several times: show it once with every answer given.
	var by_question := {}
	for e in errors:
		var id := str(e.get("activity_id", ""))
		if not by_question.has(id):
			by_question[id] = []
		by_question[id].append(e)
	var first := true
	for id in by_question:
		if not first:
			col.add_child(UI.divider())
		first = false
		col.add_child(_mistake(id, by_question[id]))
	if errors.size() < int(t["total"]):
		col.add_child(UI.label("এই বিষয়ে আরও %s টি ভুল আছে। সব দেখতে ওপরের বাছাই তুলে দাও।" % _bn(int(t["total"]) - errors.size()), 12, UI.C_MUTED))

	var remember := _remember_text(t, errors)
	if remember != "":
		var note := PanelContainer.new()
		note.add_theme_stylebox_override("panel", UI.box(UI.C_WARN_BG, BBTheme.menu_theme("amber")["border"], 1, 12, 12, 8))
		var ncol := VBoxContainer.new()
		ncol.add_theme_constant_override("separation", 0)
		note.add_child(ncol)
		ncol.add_child(_bold("মনে রাখো", 13, UI.C_WARN))
		ncol.add_child(UI.label(remember, 13, UI.C_INK))
		col.add_child(note)
	col.add_child(_tick_btn(t, done))
	return card


func _mistake(activity_id: String, errors: Array) -> VBoxContainer:
	var latest: Dictionary = errors[0]
	var v := VBoxContainer.new()
	v.name = "Mistake_" + activity_id.validate_node_name()
	v.add_theme_constant_override("separation", 5)
	var meta := HBoxContainer.new()
	v.add_child(meta)
	var category := str(latest.get("error_category", ""))
	if category != "":
		meta.add_child(UI.chip(HintEngine.error_label_bn(category), UI.C_WARN_BG, UI.C_WARN))
	var date := UI.label(_date_bn(str(latest.get("created_at", ""))), 12, UI.C_MUTED)
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	meta.add_child(date)

	var question := _question_text(activity_id)
	if question != "":
		v.add_child(UI.label(question, 14, UI.C_INK))

	var tagged := _tagged(errors)
	if not tagged.is_empty():
		var caption: String = {"rule": "ভুল ধারণা: ", "ai": "তোমার লেখা কারণ থেকে মনে হচ্ছে, ভুল ধারণা: ", "guess": "হয়তো এই ভুল ধারণা: "}[tagged["tag_source"]]
		v.add_child(UI.label(caption + str(ContentLoader.misconceptions_by_id[tagged["tag_id"]]["misconception_name_bn"]), 13, UI.C_WARN))

	var right := str(latest.get("accepted_answer", "")).strip_edges()
	var answers: Array[String] = []
	for e in errors:
		var a := str(e.get("student_answer", "")).strip_edges()
		if a == "":
			a = "—"
		# Same digits on both lines, so 3.24 and ৩.৪২ are easy to compare.
		if right != BanglaUtils.to_latin_digits(right):
			a = BanglaUtils.to_bangla_digits(a)
		if not a in answers:
			answers.append(a)
	v.add_child(_answer_box("তোমার উত্তর", "  ·  ".join(answers), UI.C_BAD_BG, UI.C_BAD))
	if right != "":
		v.add_child(_answer_box("সঠিক উত্তর", right, UI.C_GOOD_BG, UI.C_GOOD))
	var why := str(latest.get("explanation_bn", "")).strip_edges()
	if why != "":
		v.add_child(UI.label(why, 13, UI.C_MUTED))

	var solution := _solution_text(activity_id)
	if solution != "":
		var shown := _solutions.has(activity_id)
		var link := UI.small_link("সমাধান লুকাও" if shown else "সমাধান দেখো")
		link.name = "Solution"
		link.custom_minimum_size = Vector2(0, 36)
		link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		link.pressed.connect(_toggle.bind(_solutions, activity_id))
		v.add_child(link)
		if shown:
			v.add_child(_answer_box("সমাধান", solution, UI.C_INFO_BG, UI.C_INFO))
	return v


func _answer_box(caption: String, text: String, bg: Color, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(bg, accent.lerp(bg, 0.7), 1, 12, 12, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	v.add_child(UI.label(caption, 11, accent))
	v.add_child(UI.label(text, 14, UI.C_INK))
	return p


func _tick_btn(t: Dictionary, done: bool) -> Button:
	var b := Button.new()
	b.name = "Tick"
	b.text = "টিক তুলে দাও" if done else "✓  বিষয়টা আবার শিখেছি"
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_override("font", BOLD_FONT)
	b.add_theme_font_size_override("font_size", 15)
	if done:
		UI.plain_btn(b, UI.C_CARD, UI.C_MUTED)
	else:
		UI.plain_btn(b, Color("3F8636"), Color.WHITE, Color("2F6B27"))
	b.pressed.connect(_on_tick.bind(t, not done))
	return b


## Same rule as the tick on আমার অগ্রগতি: a tick closes the topic's open mistakes, undo reopens all.
func _on_tick(t: Dictionary, make_revised: bool) -> void:
	var uuids: Array = t["open_error_uuids"] if make_revised else t["all_error_uuids"]
	if not LocalDB.set_topic_revised(str(t["topic_id"]), str(t["chapter_id"]), uuids, make_revised):
		_toast("সেভ করা গেল না, আবার চেষ্টা করো")
		return
	_expanded.erase(str(t["topic_id"]))
	_load()
	_render()
	_toast("দারুণ! বিষয়টা আবার শেখা হয়েছে ✓" if make_revised else "টিক তুলে দেওয়া হলো")
	if SupabaseClient.has_method("flush_sync_queue"):
		SupabaseClient.flush_sync_queue()


func _toggle(which: Dictionary, key: String) -> void:
	if which.has(key):
		which.erase(key)
	else:
		which[key] = true
	_render()


# ---------------------------------------------------------------------------
# Content lookups
# ---------------------------------------------------------------------------

func _activity(activity_id: String) -> Dictionary:
	return ContentLoader.questions_by_id.get(activity_id, ContentLoader.challenges_by_id.get(activity_id, {}))


func _question_text(activity_id: String) -> String:
	return str(_activity(activity_id).get("question_bn", "")).strip_edges()


func _solution_text(activity_id: String) -> String:
	var q := _activity(activity_id)
	var steps: Array = ContentLoader.verifications_by_id.get(str(q.get("verification_id", "")), {}).get("solution_steps", [])
	if not steps.is_empty():
		return "\n".join(PackedStringArray(steps))
	return str(q.get("explanation_bn", "")).strip_edges()


## The right idea for the misconception behind these mistakes, else the topic's definition.
func _remember_text(t: Dictionary, errors: Array) -> String:
	var right_idea := str(ContentLoader.misconceptions_by_id.get(str(_tagged(errors).get("tag_id", "")), {}).get("correct_understanding_bn", "")).strip_edges()
	if right_idea != "":
		return right_idea
	return str(t.get("definition_bn", "")).strip_edges()


## LocalDB stores UTC; the student sees their own date.
func _date_bn(utc: String) -> String:
	if utc.length() < 10:
		return ""
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var d := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_datetime_string(utc.trim_suffix("Z"))) + bias * 60)
	return "%s %s" % [_bn(d["day"]), MONTHS_BN[int(d["month"]) - 1]]


# ---------------------------------------------------------------------------
# Download
# ---------------------------------------------------------------------------

## Saves the mistakes now showing as a web page and a spreadsheet file.
func _save_report() -> void:
	var rows := _filtered()
	for i in rows.size():
		var e: Dictionary = rows[i].duplicate()
		e["chapter_id"] = Analytics.chapter_short(str(e["chapter_id"]), ContentLoader.chapters_by_id)
		e["error_category"] = HintEngine.error_label_bn(str(e["error_category"])) if str(e["error_category"]) != "" else ""
		e["misconception"] = str(ContentLoader.misconceptions_by_id.get(str(e["tag_id"]), {}).get("misconception_name_bn", ""))
		if e["misconception"] != "" and e["tag_source"] != "rule":
			e["misconception"] += " (সম্ভাব্য)"
		rows[i] = e
	var chapter := Analytics.chapter_short(_chapter, ContentLoader.chapters_by_id) if _chapter != "" else ""
	var category := HintEngine.error_label_bn(_category) if _category != "" else ""
	var downloads := export_dir if export_dir != "" else OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	var res := {}
	if downloads != "":
		res = AssessmentEngine.export_error_notebook_files(rows, chapter, category, downloads)
	if bool(res.get("ok", false)):
		_toast("Downloads ফোল্ডারে সেভ হয়েছে ✓")
		return
	res = AssessmentEngine.export_error_notebook_files(rows, chapter, category)
	_toast("অ্যাপের ফোল্ডারে সেভ হয়েছে ✓" if bool(res.get("ok", false)) else "সেভ করা গেল না, আবার চেষ্টা করো")


# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------

func _bn(n: Variant) -> String:
	return BanglaUtils.to_bangla_digits(int(n))


func _bold(text: String, size_px: int, color: Color) -> Label:
	var l := UI.label(text, size_px, color)
	l.add_theme_font_override("font", BOLD_FONT)
	return l


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	return f


func _bot_card(title: String, text: String) -> PanelContainer:
	var card := UI.card()
	card.name = "BotCard"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.get_child(0).add_child(row)
	var pic := TextureRect.new()
	pic.texture = BOT
	pic.custom_minimum_size = Vector2(84, 112)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	col.add_child(_bold(title, 17, UI.C_INK))
	col.add_child(UI.label(text, 14, UI.C_MUTED))
	return card


## Panels and buttons stop a finger drag by default; pass it on so the page scrolls.
func _let_drags_scroll(node: Node) -> void:
	for c in node.get_children():
		if c is Control and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		_let_drags_scroll(c)


func _toast(msg: String) -> void:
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
