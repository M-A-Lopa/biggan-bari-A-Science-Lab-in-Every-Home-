extends Control
## Student progress page (আমার অগ্রগতি). Opened from the student dashboard's Progress item.
## Same look as the teacher dashboard: cream page, gold profile band, pastel cards, no scenery.
##
## Sections
##   1. আবার শিখি            topics with open mistakes from the Error Notebook (ভুলের ঝুলি)
##   2. সম্পন্ন মিশন          chapter missions done out of all missions
##   3. এই সপ্তাহের কাজ       teacher assignments due by Friday (week = Saturday to Friday)
##   4. বিজ্ঞানীর যাত্রা       Scientist Journey milestones
##   5. পুনরায় শেখা সম্পন্ন   revision tracker: tick a topic once revised; a new mistake
##                            in that topic brings it back automatically.
## Everything reads LocalDB, so the page works offline. Assignments refresh from Supabase
## when online and fall back to the last cached copy.

const MAIL_SCENE := "res://scenes/dashboard/mailbox.tscn"
const DASHBOARD_SCENE := "res://scenes/dashboard/student_dashboard.tscn"
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const Analytics := preload("res://scripts/progress/student_analytics.gd")

const CLASS_BN := {9: "৯ম শ্রেণি", 10: "১০ম শ্রেণি"}
const TOP_REVISIT := 5

var _scroll: ScrollContainer
var _band: VBoxContainer
var _content: VBoxContainer
var _toast_holder: CenterContainer
var _toast_label: Label
var _toast_tween: Tween

var _stat_missions: PanelContainer
var _stat_week: PanelContainer
var _stat_revisit: PanelContainer

var _revisit_holder: VBoxContainer
var _tracker_holder: VBoxContainer
var _week_holder: VBoxContainer
var _expanded := {}  # topic_id -> true when its details are open
var _show_revised := false

var _topics: Array = []
var _assignments_online := false
var _assignments_loaded := false


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_build_shell()
	_build_band()
	_build_sections()
	refresh_all()
	SupabaseClient.inbox_updated.connect(_render_week)
	_refresh_assignments_online()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()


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

	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 12)
	_scroll.add_child(main)

	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", UI.band_box())
	main.add_child(band)
	_band = VBoxContainer.new()
	_band.add_theme_constant_override("separation", 10)
	band.add_child(_band)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 28)
	main.add_child(margin)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	margin.add_child(_content)

	_toast_holder = CenterContainer.new()
	_toast_holder.visible = false
	_toast_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_holder.offset_left = -170
	_toast_holder.offset_right = 170
	_toast_holder.offset_top = -90
	_toast_holder.offset_bottom = -30
	add_child(_toast_holder)
	var toast_panel := PanelContainer.new()
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", UI.box(UI.C_TOAST, UI.C_TOAST, 0, 999, 18, 10))
	_toast_holder.add_child(toast_panel)
	_toast_label = UI.fit_label("", 14, Color("FFF9EE"))
	toast_panel.add_child(_toast_label)


func _build_band() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_band.add_child(top)
	var back := Button.new()
	back.name = "BackButton"
	back.text = "‹"
	back.custom_minimum_size = Vector2(44, 44)
	back.add_theme_font_size_override("font_size", 26)
	UI.plain_btn(back, UI.C_CARD, UI.C_INK)
	back.pressed.connect(_go_back)
	top.add_child(back)
	var tcol := VBoxContainer.new()
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tcol.add_theme_constant_override("separation", 0)
	top.add_child(tcol)
	tcol.add_child(UI.label("আমার অগ্রগতি", 19, UI.C_INK))
	tcol.add_child(UI.label("তোমার শেখার হিসাব এক জায়গায়", 12, UI.C_AVATAR_TEXT))

	var profile: Dictionary = LocalDB.get_profile()
	var full_name := str(profile.get("full_name", "")).strip_edges()
	if full_name == "":
		full_name = "শিক্ষার্থী"
	var grade := int(profile.get("class_grade", 9))
	var class_text: String = CLASS_BN.get(grade, str(grade) + " শ্রেণি")
	var school := str(profile.get("school_name", "")).strip_edges()

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(UI.C_CARD, UI.C_CARD_BORDER, 1, 18, 14, 10))
	_band.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(UI.avatar(full_name.substr(0, 1)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	info.add_child(UI.label(full_name, 19, UI.C_INK))
	info.add_child(UI.label(class_text + (" · " + school if school != "" else ""), 13, UI.C_MUTED))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	_band.add_child(stats)
	_stat_missions = UI.stat_tile("সম্পন্ন মিশন", "…")
	_stat_week = UI.stat_tile("এই সপ্তাহের কাজ", "…")
	_stat_revisit = UI.stat_tile("আবার শিখি", "…")
	stats.add_child(_stat_missions)
	stats.add_child(_stat_week)
	stats.add_child(_stat_revisit)


func _build_sections() -> void:
	_revisit_holder = VBoxContainer.new()
	_content.add_child(_revisit_holder)
	var missions_holder := VBoxContainer.new()
	missions_holder.name = "MissionsHolder"
	_content.add_child(missions_holder)
	_week_holder = VBoxContainer.new()
	_content.add_child(_week_holder)
	var journey_holder := VBoxContainer.new()
	journey_holder.name = "JourneyHolder"
	_content.add_child(journey_holder)
	_tracker_holder = VBoxContainer.new()
	_content.add_child(_tracker_holder)


## Re-reads LocalDB and redraws every section. Called on open and after each tick.
func refresh_all() -> void:
	_topics = Analytics.build_topics(
		LocalDB.get_errors(),
		LocalDB.get_topic_revisions(),
		ContentLoader.concepts_by_id,
		ContentLoader.misconceptions_by_id,
		ContentLoader.chapters_by_id
	)
	_render_revisit()
	_render_missions()
	_render_week()
	_render_journey()
	_render_tracker()


# ---------------------------------------------------------------------------
# 1. আবার শিখি: Topics to Revisit
# ---------------------------------------------------------------------------

func _render_revisit() -> void:
	UI.clear(_revisit_holder)
	var open_topics := Analytics.revisit_topics(_topics)
	UI.set_stat(_stat_revisit, BanglaUtils.to_bangla_digits(open_topics.size()))
	var parts := UI.section_card("rose", "📓", "আবার শিখি", "ভুলের ঝুলি থেকে তোমার দুর্বল বিষয়গুলো")
	_revisit_holder.add_child(parts[0])
	var body: VBoxContainer = parts[1]
	(parts[2] as Label).text = BanglaUtils.to_bangla_digits(open_topics.size())

	if _topics.is_empty():
		body.add_child(UI.label("এখনো কোনো ভুল জমা হয়নি। মিশন বা ফলাফল যাচাইয়ে ভুল হলে সেই বিষয় এখানে চলে আসবে।", 13, UI.C_MUTED))
		return
	if open_topics.is_empty():
		body.add_child(UI.label("দারুণ! আবার শেখার মতো কোনো বিষয় বাকি নেই। নতুন ভুল হলে বিষয়টা আবার এখানে আসবে।", 13, UI.C_GOOD))
		return

	var open_mistakes := 0
	for t in open_topics:
		open_mistakes += int(t["open"])
	body.add_child(UI.label("%s টি বিষয়ে %s টি ভুল এখনো আবার দেখা হয়নি। সবচেয়ে বেশি ভুল যেখানে, সেগুলো ওপরে।" % [
		BanglaUtils.to_bangla_digits(open_topics.size()), BanglaUtils.to_bangla_digits(open_mistakes)], 13, UI.C_MUTED))

	var shown := 0
	for t in open_topics:
		if shown >= TOP_REVISIT:
			break
		shown += 1
		if shown > 1:
			body.add_child(UI.divider())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		body.add_child(row)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)
		col.add_child(UI.label(str(t["name_bn"]), 15, UI.C_INK))
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 6)
		chips.add_theme_constant_override("v_separation", 4)
		col.add_child(chips)
		if str(t["chapter_short_bn"]) != "":
			chips.add_child(UI.chip(str(t["chapter_short_bn"]), UI.C_INFO_BG, UI.C_INFO))
		if t["frequent"]:
			chips.add_child(UI.chip("বারবার ভুল", UI.C_BAD_BG, UI.C_BAD))
		if t["reappeared"]:
			chips.add_child(UI.chip("আবার ভুল হয়েছে", UI.C_WARN_BG, UI.C_WARN))
		var count := UI.chip(BanglaUtils.to_bangla_digits(int(t["open"])) + " ভুল", UI.C_BAD_BG if t["frequent"] else UI.C_WARN_BG, UI.C_BAD if t["frequent"] else UI.C_WARN)
		row.add_child(count)
	if open_topics.size() > TOP_REVISIT:
		body.add_child(UI.label("আরও %s টি বিষয় নিচের তালিকায় আছে।" % BanglaUtils.to_bangla_digits(open_topics.size() - TOP_REVISIT), 12, UI.C_MUTED))


# ---------------------------------------------------------------------------
# 2. সম্পন্ন মিশন: Total Missions Completed
# ---------------------------------------------------------------------------

func _render_missions() -> void:
	var holder: VBoxContainer = _content.get_node("MissionsHolder")
	UI.clear(holder)
	var s := Analytics.mission_summary(
		ContentLoader.chapters_meta,
		LocalDB.get_all_chapter_progress(),
		LocalDB.get_all_mission_progress(),
		ContentLoader.scenes_by_chapter
	)
	var frac := "%s/%s" % [BanglaUtils.to_bangla_digits(int(s["completed"])), BanglaUtils.to_bangla_digits(int(s["total"]))]
	UI.set_stat(_stat_missions, frac)
	var parts := UI.section_card("peach", "🔖", "সম্পন্ন মিশন", "পারলে ঠেকাও! অধ্যায়ের মিশন")
	holder.add_child(parts[0])
	var body: VBoxContainer = parts[1]
	(parts[2] as Label).text = frac
	var pct := 0.0 if int(s["total"]) == 0 else 100.0 * float(s["completed"]) / float(s["total"])
	body.add_child(UI.bar(pct, Color("E58A57")))
	body.add_child(UI.label("মোট %s টি মিশনের মধ্যে %s টি শেষ করেছ।" % [
		BanglaUtils.to_bangla_digits(int(s["total"])), BanglaUtils.to_bangla_digits(int(s["completed"]))], 13, UI.C_MUTED))

	for ch in s["chapters"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		body.add_child(row)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		col.add_child(UI.label("অধ্যায় %s · %s" % [str(ch["chapter_number_bn"]), str(ch["title_bn"])], 13, UI.C_INK))
		if int(ch["scenes_total"]) > 0 and str(ch["state"]) in ["in_progress", "open"]:
			col.add_child(UI.label("দৃশ্য %s/%s" % [
				BanglaUtils.to_bangla_digits(int(ch["scenes_done"])), BanglaUtils.to_bangla_digits(int(ch["scenes_total"]))], 11, UI.C_MUTED))
		match str(ch["state"]):
			"done":
				row.add_child(UI.chip("সম্পন্ন ✓", UI.C_GOOD_BG, UI.C_GOOD))
			"in_progress":
				row.add_child(UI.chip("চলছে", UI.C_WARN_BG, UI.C_WARN))
			"open":
				row.add_child(UI.chip("শুরু করো", UI.C_INFO_BG, UI.C_INFO))
			_:
				row.add_child(UI.chip("🔒 বন্ধ", Color("EDE6DA"), UI.C_MUTED))


# ---------------------------------------------------------------------------
# 3. এই সপ্তাহের কাজ: Weekly Assignments
# ---------------------------------------------------------------------------

func _render_week() -> void:
	UI.clear(_week_holder)
	var rows: Array = SupabaseClient.cached_assignments if "cached_assignments" in SupabaseClient else []
	var tz_bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var w := Analytics.weekly_assignments(rows, int(Time.get_unix_time_from_system()), tz_bias)
	UI.set_stat(_stat_week, BanglaUtils.to_bangla_digits(int(w["total"])))

	var range_bn := "শনি %s – শুক্র %s" % [UI.date_bn(str(w["week_start"])), UI.date_bn(str(w["week_end"]))]
	var parts := UI.section_card("sky", "📋", "এই সপ্তাহের কাজ", range_bn)
	_week_holder.add_child(parts[0])
	var body: VBoxContainer = parts[1]
	(parts[2] as Label).text = BanglaUtils.to_bangla_digits(int(w["total"]))

	var items: Array = w["items"]
	if items.is_empty():
		var msg := "এই সপ্তাহে জমা দেওয়ার মতো কোনো কাজ নেই।"
		if not _assignments_loaded:
			msg = "শিক্ষকের দেওয়া কাজ খোঁজা হচ্ছে…"
		body.add_child(UI.label(msg, 13, UI.C_MUTED))
	else:
		body.add_child(UI.label("%s টি কাজের মধ্যে %s টি জমা দিয়েছ।" % [
			BanglaUtils.to_bangla_digits(int(w["total"])), BanglaUtils.to_bangla_digits(int(w["done"]))], 13, UI.C_MUTED))
		var first := true
		for it in items:
			if not first:
				body.add_child(UI.divider())
			first = false
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			body.add_child(row)
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 0)
			row.add_child(col)
			var title := str(it["title_bn"])
			col.add_child(UI.label(title if title != "" else "ভার্চুয়াল ল্যাবের কাজ", 14, UI.C_INK))
			var due := str(it["due_local"])
			var due_text := "শেষ সময় দেওয়া নেই"
			if due != "":
				due_text = "শেষ সময়: %s, %s" % [UI.date_bn(due), BanglaUtils.to_bangla_digits(due.substr(11, 5))]
			col.add_child(UI.label(due_text, 12, UI.C_MUTED))
			var fb := str(it["feedback"]).strip_edges()
			if fb != "":
				col.add_child(UI.label("শিক্ষকের মন্তব্য: " + fb, 12, UI.C_GOOD))
			row.add_child(_assignment_chip(str(it["state"])))

	var mail_btn := Button.new()
	mail_btn.name = "OpenMail"
	mail_btn.text = "ডাকবাক্সে শিক্ষকের চিঠি দেখো"
	mail_btn.custom_minimum_size = Vector2(0, 44)
	mail_btn.add_theme_font_size_override("font_size", 14)
	BBTheme.apply_pastel_btn(mail_btn, "blue")
	mail_btn.pressed.connect(func(): get_tree().change_scene_to_file(MAIL_SCENE))
	body.add_child(mail_btn)

	if _assignments_loaded and not _assignments_online:
		body.add_child(UI.label("ইন্টারনেট নেই, তাই শেষবার সিঙ্ক করা তালিকা দেখানো হচ্ছে।", 11, UI.C_WARN))


func _assignment_chip(state: String) -> PanelContainer:
	match state:
		"reviewed":
			return UI.chip("দেখা হয়েছে ✓", UI.C_GOOD_BG, UI.C_GOOD)
		"submitted":
			return UI.chip("জমা দিয়েছ ✓", UI.C_GOOD_BG, UI.C_GOOD)
		"late":
			return UI.chip("সময় পেরিয়েছে", UI.C_BAD_BG, UI.C_BAD)
		"started":
			return UI.chip("শুরু করেছ", UI.C_WARN_BG, UI.C_WARN)
		_:
			return UI.chip("বাকি", UI.C_INFO_BG, UI.C_INFO)


func _refresh_assignments_online() -> void:
	if not SupabaseClient.has_method("fetch_my_mail_and_assignments"):
		_assignments_loaded = true
		_render_week()
		return
	var res: Dictionary = await SupabaseClient.fetch_my_mail_and_assignments()
	if not is_inside_tree():
		return
	_assignments_loaded = true
	_assignments_online = bool(res.get("ok", false))
	_render_week()


# ---------------------------------------------------------------------------
# 4. বিজ্ঞানীর যাত্রা: Scientist Journey
# ---------------------------------------------------------------------------

func _render_journey() -> void:
	var holder: VBoxContainer = _content.get_node("JourneyHolder")
	UI.clear(holder)
	var j := Analytics.journey_summary(LocalDB.get_journey_completed())
	var frac := "%s/%s" % [BanglaUtils.to_bangla_digits(int(j["completed"])), BanglaUtils.to_bangla_digits(int(j["total"]))]
	var parts := UI.section_card("indigo", "🧭", "বিজ্ঞানীর যাত্রা", "একজন বিজ্ঞানীর গল্প, চার ধাপে")
	holder.add_child(parts[0])
	var body: VBoxContainer = parts[1]
	(parts[2] as Label).text = frac
	var pct := 0.0 if int(j["total"]) == 0 else 100.0 * float(j["completed"]) / float(j["total"])
	body.add_child(UI.bar(pct, Color("6F86D6")))
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 6)
	body.add_child(steps)
	var n := 0
	for m in j["milestones"]:
		n += 1
		var done: bool = m["done"]
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var th: Dictionary = BBTheme.menu_theme("indigo")
		p.add_theme_stylebox_override("panel", UI.box(th["bg"] if done else UI.C_CARD, th["border"], 1, 12, 4, 6))
		steps.add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		p.add_child(v)
		var mark := UI.fit_label("✓" if done else BanglaUtils.to_bangla_digits(n), 16, th["icon_fg"] if done else UI.C_MUTED)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(mark)
		var cap := UI.label(str(m["title_bn"]), 10, UI.C_INK)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(cap)
	if int(j["completed"]) == 0:
		body.add_child(UI.chip("শীঘ্রই আসছে", UI.C_WARN_BG, UI.C_WARN))


# ---------------------------------------------------------------------------
# 5. পুনরায় শেখা সম্পন্ন: Interactive Revision Tracker
# ---------------------------------------------------------------------------

func _render_tracker() -> void:
	UI.clear(_tracker_holder)
	var open_topics := Analytics.revisit_topics(_topics)
	var done_topics := Analytics.revised_topics(_topics)
	var all_count := open_topics.size() + done_topics.size()
	var parts := UI.section_card("mint", "✅", "পুনরায় শেখা সম্পন্ন", "বিষয়টা আবার পড়ে নিলে টিক দাও")
	_tracker_holder.add_child(parts[0])
	var body: VBoxContainer = parts[1]
	(parts[2] as Label).text = "%s/%s" % [BanglaUtils.to_bangla_digits(done_topics.size()), BanglaUtils.to_bangla_digits(all_count)]

	if all_count == 0:
		body.add_child(UI.label("ভুলের ঝুলিতে কোনো বিষয় নেই, তাই আবার শেখার তালিকাও খালি।", 13, UI.C_MUTED))
		return
	var pct := 100.0 * float(done_topics.size()) / float(all_count)
	body.add_child(UI.bar(pct, UI.C_FILL))
	body.add_child(UI.label("টিক দেওয়া বিষয়ে আবার ভুল হলে সেটা নিজে থেকেই তালিকায় ফিরে আসবে।", 12, UI.C_MUTED))

	for t in open_topics:
		body.add_child(_tracker_row(t, false))

	if not done_topics.is_empty():
		var toggle := UI.small_link(("▾ " if _show_revised else "▸ ") + "আবার শেখা হয়ে গেছে (%s)" % BanglaUtils.to_bangla_digits(done_topics.size()))
		toggle.name = "RevisedToggle"
		toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
		toggle.pressed.connect(func():
			_show_revised = not _show_revised
			_render_tracker()
		)
		body.add_child(toggle)
		if _show_revised:
			for t in done_topics:
				body.add_child(_tracker_row(t, true))


func _tracker_row(t: Dictionary, revised: bool) -> PanelContainer:
	var topic_id := str(t["topic_id"])
	var th: Dictionary = BBTheme.menu_theme("mint")
	var p := PanelContainer.new()
	p.name = "Topic_" + topic_id.validate_node_name()
	p.add_theme_stylebox_override("panel", UI.box(th["bg"] if revised else UI.C_CARD, th["border"] if revised else UI.C_CARD_BORDER, 1, 14, 10, 8))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)

	var tick := Button.new()
	tick.name = "Tick"
	tick.custom_minimum_size = Vector2(40, 40)
	tick.text = "✓" if revised else ""
	tick.tooltip_text = "টিক তুলে দাও" if revised else "আবার শেখা হয়েছে"
	tick.add_theme_font_size_override("font_size", 20)
	var tick_bg: Color = th["icon_bg"] if revised else UI.C_CARD
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := UI.box(tick_bg if st != "pressed" else tick_bg.darkened(0.08), th["icon_fg"], 2, 10, 4, 0)
		tick.add_theme_stylebox_override(st, sb)
	tick.add_theme_color_override("font_color", th["icon_fg"])
	tick.add_theme_color_override("font_hover_color", th["icon_fg"])
	tick.add_theme_color_override("font_pressed_color", th["icon_fg"])
	tick.pressed.connect(func(): _on_tick(t, not revised))
	row.add_child(tick)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)
	info.add_child(UI.label(str(t["name_bn"]), 14, UI.C_INK))
	var sub := ""
	if revised:
		sub = "আবার শেখা হয়েছে %s" % UI.date_bn(str(t["revised_at"]))
		if int(t["revise_count"]) > 1:
			sub += " · %s বার" % BanglaUtils.to_bangla_digits(int(t["revise_count"]))
	else:
		sub = "%s · %s টি ভুল" % [str(t["chapter_short_bn"]), BanglaUtils.to_bangla_digits(int(t["open"]))]
		if t["reappeared"]:
			sub += " · টিক দেওয়ার পরে আবার ভুল"
	info.add_child(UI.label(sub, 11, UI.C_WARN if t["reappeared"] else UI.C_MUTED))

	if not revised:
		var more := UI.small_link("কম দেখাও" if _expanded.has(topic_id) else "দেখো")
		more.name = "More"
		more.pressed.connect(func():
			if _expanded.has(topic_id):
				_expanded.erase(topic_id)
			else:
				_expanded[topic_id] = true
			_render_tracker()
		)
		row.add_child(more)
		if _expanded.has(topic_id):
			col.add_child(_topic_details(t))
	return p


## What to look at before ticking: the concept's definition and the last mistakes.
func _topic_details(t: Dictionary) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var def := str(t.get("definition_bn", "")).strip_edges()
	if def != "":
		v.add_child(UI.label("মনে রাখো: " + def, 12, UI.C_INK))
	for e in t["recent"]:
		var ans := str(e.get("student_answer", "")).strip_edges()
		var ok := str(e.get("accepted_answer", "")).strip_edges()
		var line := "তোমার উত্তর: %s" % (ans if ans != "" else "—")
		if ok != "":
			line += "  ·  সঠিক: " + ok
		v.add_child(UI.label(line, 12, UI.C_MUTED))
		var why := str(e.get("explanation_bn", "")).strip_edges()
		if why != "":
			v.add_child(UI.label(why, 12, UI.C_MUTED))
	return v


func _on_tick(t: Dictionary, make_revised: bool) -> void:
	# Tick closes the open mistakes; undo reopens all of the topic's mistakes.
	var uuids: Array = t["open_error_uuids"] if make_revised else t["all_error_uuids"]
	if LocalDB.set_topic_revised(str(t["topic_id"]), str(t["chapter_id"]), uuids, make_revised):
		_expanded.erase(str(t["topic_id"]))
		refresh_all()
		_toast("দারুণ! বিষয়টা আবার শেখা হয়েছে ✓" if make_revised else "টিক তুলে দেওয়া হলো")
		if SupabaseClient.has_method("flush_sync_queue"):
			SupabaseClient.flush_sync_queue()
	else:
		_toast("সেভ করা গেল না, আবার চেষ্টা করো")


func _toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_holder.visible = true
	_toast_holder.modulate = Color(1, 1, 1, 0)
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_holder, "modulate", Color(1, 1, 1, 1), 0.15)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast_holder, "modulate", Color(1, 1, 1, 0), 0.25)
	_toast_tween.tween_callback(func(): _toast_holder.visible = false)
