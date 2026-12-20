extends Control
## Teacher dashboard: the teacher's home screen after login.
## Same colours as the student dashboard (cream page, gold profile band, pastel menu
## cards) but no scenery header. Every sub-page is built in code inside this one scene.
##
## Pages: home · students · add_student · student · assign · tracking · assignment ·
##        progress · progress_student · mistakes · settings
##
## AI note: the "AI বিশ্লেষণ" card on the mistakes page is a reserved slot.
## See docs/teacher-dashboard-ai-plan.md before filling _render_ai_insights().

const WELCOME_SCENE := "res://scenes/welcome/welcome_screen.tscn"
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const TeacherApi := preload("res://scripts/sync/teacher_api.gd")
const Analytics := preload("res://scripts/progress/student_analytics.gd")
const MenuItemScene := preload("res://scenes/components/dashboard_menu_item.tscn")

# Palette taken from the student dashboard (student_dashboard.tscn / dashboard.html).
const C_PAGE := Color("FFF1DF")
const C_CARD := Color("FFFDF7")
const C_CARD_BORDER := Color("E7C987")
const C_BAND := Color("F8C67C")
const C_BAND_DEEP := Color("EAA74C")
const C_INK := Color("202A38")
const C_MUTED := Color("525D6E")
const C_AVATAR := Color("B85B43")
const C_AVATAR_TEXT := Color("6B4226")
const C_TOAST := Color("20375D")
const C_GOOD := Color("1D6B34")
const C_GOOD_BG := Color("DAF0D7")
const C_WARN := Color("A15509")
const C_WARN_BG := Color("FFF2CC")
const C_BAD := Color("B4232C")
const C_BAD_BG := Color("FDE4E2")
const C_INFO := Color("0B5A94")
const C_INFO_BG := Color("D9EEFF")
const C_AI := Color("5B2C91")
const C_AI_BG := Color("F3E8FF")
const C_TRACK := Color("EFE3CC")

const CLASS_BN := {9: "৯ম শ্রেণি", 10: "১০ম শ্রেণি"}
const STATUS_BN := {
	"assigned": "বরাদ্দ",
	"started": "শুরু করেছে",
	"submitted": "জমা দিয়েছে",
	"reviewed": "পর্যালোচিত",
}
const ERROR_CATEGORY_BN := {
	"conceptual_misconception": "ধারণাগত ভুল",
	"calculation_error": "হিসাবের ভুল",
	"unit_error": "এককের ভুল",
	"formula_error": "সূত্রের ভুল",
	"reading_error": "প্রশ্ন বোঝার ভুল",
	"sign_error": "চিহ্নের ভুল",
}
const SOURCE_BN := {"bot_question": "বন্ধু বট", "why_box": "কেন? বাক্স", "self_assessed": "ফলাফল যাচাই", "lab_question": "ভার্চুয়াল ল্যাব"}
const PREFS_KEY := "teacher_prefs"
const DEFAULT_PREFS := {"due_days": 7, "low_mastery_pct": 40, "tracking_filter": "all"}

var _api: TeacherApi
var _page: String = "home"
var _page_arg: String = ""
var _history: Array = []
var _render_token: int = 0
var _students: Array = []
var _students_loaded: bool = false
var _assignments: Array = []
var _prefs: Dictionary = {}

var _scroll: ScrollContainer
var _header_holder: VBoxContainer
var _content: VBoxContainer
var _toast_holder: CenterContainer
var _toast_label: Label
var _toast_tween: Tween
var _overlay: Control


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_api = TeacherApi.new()
	add_child(_api)
	_load_prefs()
	_build_shell()
	_open("home", "", false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# Shell, navigation
# ---------------------------------------------------------------------------

func _build_shell() -> void:
	var bg := ColorRect.new()
	bg.color = C_PAGE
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

	_header_holder = VBoxContainer.new()
	main.add_child(_header_holder)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 28)
	main.add_child(margin)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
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
	toast_panel.add_theme_stylebox_override("panel", _box(C_TOAST, C_TOAST, 0, 999, 18, 10))
	_toast_holder.add_child(toast_panel)
	_toast_label = _label("", 14, Color("FFF9EE"))
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	toast_panel.add_child(_toast_label)


func _open(page: String, arg: String = "", push: bool = true) -> void:
	if push:
		_history.append([_page, _page_arg])
	_page = page
	_page_arg = arg
	_render()


func _go_back() -> void:
	if _overlay != null:
		_close_overlay()
		return
	if _history.is_empty():
		return
	var prev: Array = _history.pop_back()
	_page = prev[0]
	_page_arg = prev[1]
	_render()


func _render() -> void:
	_render_token += 1
	_clear(_header_holder)
	_clear(_content)
	_scroll.scroll_vertical = 0
	match _page:
		"home":
			_render_home()
		"students":
			_render_students()
		"add_student":
			_render_add_student()
		"student":
			_render_student(_page_arg)
		"assign":
			_render_assign()
		"tracking":
			_render_tracking()
		"assignment":
			_render_assignment(_page_arg)
		"progress":
			_render_progress()
		"progress_student":
			_render_progress_student(_page_arg)
		"mistakes":
			_render_mistakes()
		"settings":
			_render_settings()
		_:
			_render_home()


## True if the page changed while we were waiting on the network.
func _stale(token: int) -> bool:
	return token != _render_token or not is_inside_tree()


func _page_header(title: String, subtitle: String = "") -> void:
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", _band_box())
	_header_holder.add_child(band)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	band.add_child(row)
	var back := Button.new()
	back.text = "‹"
	back.custom_minimum_size = Vector2(44, 44)
	back.add_theme_font_size_override("font_size", 26)
	_style_plain_btn(back, C_CARD, C_INK)
	back.pressed.connect(_go_back)
	row.add_child(back)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(_label(title, 19, C_INK))
	if subtitle != "":
		col.add_child(_label(subtitle, 12, C_AVATAR_TEXT))


# ---------------------------------------------------------------------------
# Home
# ---------------------------------------------------------------------------

func _render_home() -> void:
	var token := _render_token
	var profile: Dictionary = LocalDB.get_profile()
	var t_name := str(profile.get("full_name", "")).strip_edges()
	if t_name == "":
		t_name = "শিক্ষক"
	var school := str(profile.get("school_name", "")).strip_edges()
	var role_bn := "অ্যাডমিন" if str(profile.get("role", "")) == "admin" else "শিক্ষক"

	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", _band_box())
	_header_holder.add_child(band)
	var band_col := VBoxContainer.new()
	band_col.add_theme_constant_override("separation", 10)
	band.add_child(band_col)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(C_CARD, C_CARD_BORDER, 1, 18, 14, 10))
	band_col.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(_avatar(t_name.substr(0, 1)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	info.add_child(_label(t_name, 19, C_INK))
	info.add_child(_label(role_bn + (" · " + school if school != "" else ""), 13, C_MUTED))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	band_col.add_child(stats)
	var s_students := _stat_tile("শিক্ষার্থী", "…")
	var s_active := _stat_tile("চলমান কাজ", "…")
	var s_review := _stat_tile("দেখা বাকি", "…")
	stats.add_child(s_students)
	stats.add_child(s_active)
	stats.add_child(s_review)

	var items := [
		["amber", "শিক্ষার্থী যোগ করো", "নিবন্ধন, প্রোফাইল ও অ্যাকাউন্ট", "👥", "students"],
		["sky", "ভার্চুয়াল ল্যাবের কাজ দাও", "পাঠ্যবইয়ের পরীক্ষণ বরাদ্দ করো", "🧪", "assign"],
		["peach", "কাজের হিসাব", "বাকি, জমা ও স্কোর দেখো", "📋", "tracking"],
		["mint", "শিক্ষার্থীর অগ্রগতি", "অধ্যায়, মিশন, মূল্যায়ন ও দক্ষতা", "📊", "progress"],
		["rose", "ভুলের খাতা: ক্লাসের চিত্র", "ভুল ধারণা ও শেখার ঘাটতি", "📓", "mistakes"],
		["sand", "সেটিংস", "প্রোফাইল, অ্যাকাউন্ট ও পছন্দ", "⚙", "settings"],
	]
	var tracking_item: Control = null
	for it in items:
		var mi := _menu_item(it[0], it[1], it[2], it[3])
		var target: String = it[4]
		mi.pressed.connect(func(): _open(target))
		_content.add_child(mi)
		if target == "tracking":
			tracking_item = mi
	var logout := _menu_item("logout", "লগআউট", "", "⎋")
	logout.pressed.connect(_confirm_logout)
	_content.add_child(logout)

	await _ensure_students()
	if _stale(token):
		return
	_set_stat(s_students, BanglaUtils.to_bangla_digits(_students.size()))
	var res: Dictionary = await _api.fetch_assignments()
	if _stale(token):
		return
	if not res["ok"]:
		_set_stat(s_active, "—")
		_set_stat(s_review, "—")
		return
	_assignments = res["assignments"]
	var active := 0
	var to_review := 0
	for a in _assignments:
		var open := false
		for ast in a.get("assignment_students", []):
			var st := str(ast.get("status", ""))
			if st == "submitted":
				to_review += 1
			if st != "reviewed":
				open = true
		if open:
			active += 1
	_set_stat(s_active, BanglaUtils.to_bangla_digits(active))
	_set_stat(s_review, BanglaUtils.to_bangla_digits(to_review))
	if tracking_item != null and to_review > 0:
		tracking_item.set("badge_text", BanglaUtils.to_bangla_digits(to_review))


func _stat_tile(caption: String, value: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _box(Color(1, 0.992, 0.969, 0.9), C_CARD_BORDER, 1, 14, 8, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var val := _label(value, 20, C_INK)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.name = "Value"
	v.add_child(val)
	var cap := _label(caption, 11, C_MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	return p


func _set_stat(tile: PanelContainer, value: String) -> void:
	var lbl := tile.find_child("Value", true, false) as Label
	if lbl != null:
		lbl.text = value


# ---------------------------------------------------------------------------
# 1. Students: roster, add, manage
# ---------------------------------------------------------------------------

func _ensure_students(force: bool = false) -> bool:
	if _students_loaded and not force:
		return true
	var res: Dictionary = await _api.fetch_roster()
	if res["ok"]:
		_students = res["students"]
		_students_loaded = true
		return true
	_toast(str(res.get("error", "")))
	return false


func _student_by_id(sid: String) -> Dictionary:
	for s in _students:
		if str(s.get("id", "")) == sid:
			return s
	return {}


func _student_name(sid: String) -> String:
	var s := _student_by_id(sid)
	var n := str(s.get("full_name", "")).strip_edges()
	return n if n != "" else "নামহীন শিক্ষার্থী"


func _render_students() -> void:
	var token := _render_token
	_page_header("শিক্ষার্থী যোগ করো", "নিবন্ধন, প্রোফাইল ও অ্যাকাউন্ট")

	var add_card := _card()
	var add_col: VBoxContainer = add_card.get_child(0)
	var new_btn := _button("＋ নতুন শিক্ষার্থী নিবন্ধন করো", "peach")
	new_btn.pressed.connect(func(): _open("add_student"))
	add_col.add_child(new_btn)
	add_col.add_child(_label("যে শিক্ষার্থী নিজে অ্যাপে নিবন্ধন করেছে, তাকে তার লগইন ইমেইল দিয়ে তোমার তালিকায় যুক্ত করো:", 13, C_MUTED))
	var link_row := HBoxContainer.new()
	link_row.add_theme_constant_override("separation", 8)
	add_col.add_child(link_row)
	var email_edit := _line_edit("শিক্ষার্থীর লগইন ইমেইল")
	email_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link_row.add_child(email_edit)
	var link_btn := _button("যুক্ত করো", "mint")
	link_row.add_child(link_btn)
	link_btn.pressed.connect(func():
		var em := email_edit.text.strip_edges()
		if not ("@" in em):
			_toast("সঠিক ইমেইল লেখো।")
			return
		link_btn.disabled = true
		var r: Dictionary = await _api.link_student_by_email(em)
		link_btn.disabled = false
		if r["ok"]:
			_toast("শিক্ষার্থী তালিকায় যুক্ত হয়েছে।")
			_students_loaded = false
			_render()
		else:
			_toast(str(r["error"]))
	)
	_content.add_child(add_card)

	var search := _line_edit("নাম, স্কুল বা ইমেইল দিয়ে খোঁজো…")
	_content.add_child(search)
	var count_lbl := _label("লোড হচ্ছে…", 13, C_MUTED)
	_content.add_child(count_lbl)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	_content.add_child(list)

	await _ensure_students()
	if _stale(token):
		return
	var draw := func(q: String) -> void:
		_clear(list)
		var shown := 0
		for s in _students:
			var hay := (str(s.get("full_name", "")) + " " + str(s.get("school_name", "")) + " " + str(s.get("login_email", ""))).to_lower()
			if q != "" and not (q.to_lower() in hay):
				continue
			shown += 1
			list.add_child(_student_row(s))
		count_lbl.text = "মোট %s জন শিক্ষার্থী" % BanglaUtils.to_bangla_digits(shown)
		if _students.is_empty():
			count_lbl.text = "এখনো কোনো শিক্ষার্থী যুক্ত হয়নি। ওপরের বোতাম দিয়ে যোগ করো।"
	draw.call("")
	search.text_changed.connect(func(t: String): draw.call(t.strip_edges()))


func _student_row(s: Dictionary) -> Button:
	var sid := str(s.get("id", ""))
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 64)
	_style_card_btn(btn)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -12
	row.add_theme_constant_override("separation", 10)
	btn.add_child(row)
	var nm := str(s.get("full_name", "")).strip_edges()
	row.add_child(_avatar(nm.substr(0, 1) if nm != "" else "শ", 38))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(_label(nm if nm != "" else "নামহীন শিক্ষার্থী", 16, C_INK, false))
	col.add_child(_label("%s · %s" % [CLASS_BN.get(int(s.get("class_grade", 9)), ""), str(s.get("school_name", ""))], 12, C_MUTED, false))
	var consent := bool(s.get("consent_marked", false))
	var chip := _chip("সম্মতি আছে" if consent else "সম্মতি বাকি", C_GOOD_BG if consent else C_WARN_BG, C_GOOD if consent else C_WARN)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	btn.pressed.connect(func(): _open("student", sid))
	return btn


func _render_add_student() -> void:
	_page_header("নতুন শিক্ষার্থী নিবন্ধন", "অ্যাকাউন্ট তৈরি হলে শিক্ষার্থী তোমার তালিকায় চলে আসবে")
	var profile: Dictionary = LocalDB.get_profile()
	var card := _card()
	var col: VBoxContainer = card.get_child(0)
	_content.add_child(card)

	var f_name := _line_edit("যেমন: নুসরাত জাহান")
	_field(col, "শিক্ষার্থীর পূর্ণ নাম", f_name)
	var f_school := _line_edit("স্কুলের নাম", str(profile.get("school_name", "")))
	_field(col, "স্কুলের নাম", f_school)
	var f_class := OptionButton.new()
	f_class.add_item("৯ম শ্রেণি", 9)
	f_class.add_item("১০ম শ্রেণি", 10)
	_field(col, "শ্রেণি", f_class)
	var f_guardian := _line_edit("অভিভাবকের নাম ও ফোন")
	_field(col, "অভিভাবকের যোগাযোগ", f_guardian)
	var f_email := _line_edit("example@gmail.com")
	_field(col, "লগইন ইমেইল (শিক্ষার্থী বা অভিভাবকের)", f_email)
	var pw_row := HBoxContainer.new()
	pw_row.add_theme_constant_override("separation", 8)
	var f_pass := _line_edit("কমপক্ষে ৬ অক্ষর", _suggest_password())
	f_pass.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pw_row.add_child(f_pass)
	var gen := _button("নতুন", "butter")
	gen.pressed.connect(func(): f_pass.text = _suggest_password())
	pw_row.add_child(gen)
	_field(col, "প্রথমবারের পাসওয়ার্ড", pw_row)

	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel", _box(C_INFO_BG, Color("99C9F0"), 1, 12, 10, 8))
	note.add_child(_label("শিক্ষার্থী প্রথম লগইনে গোপনীয়তা নোটে সম্মতি দেবে। অভিভাবকের লিখিত সম্মতি পেলে শিক্ষার্থীর পাতায় \"সম্মতি চিহ্নিত করো\" চাপো, তার আগে শেখার তথ্য ক্লাউডে যাবে না।", 12, C_INFO))
	col.add_child(note)

	var status := _label("", 13, C_BAD)
	col.add_child(status)
	var submit := _button("অ্যাকাউন্ট তৈরি করো", "peach")
	col.add_child(submit)
	var result_box := VBoxContainer.new()
	_content.add_child(result_box)

	submit.pressed.connect(func():
		var nm := f_name.text.strip_edges()
		var sc := f_school.text.strip_edges()
		var gd := f_guardian.text.strip_edges()
		var em := f_email.text.strip_edges()
		var pw := f_pass.text
		if nm.length() < 2 or sc.length() < 2:
			status.text = "নাম ও স্কুলের নাম লেখো।"
			return
		if gd.length() < 3:
			status.text = "অভিভাবকের যোগাযোগ লেখো।"
			return
		if not ("@" in em and "." in em):
			status.text = "সঠিক ইমেইল লেখো।"
			return
		if pw.length() < 6:
			status.text = "পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।"
			return
		status.add_theme_color_override("font_color", C_MUTED)
		status.text = "অ্যাকাউন্ট তৈরি হচ্ছে…"
		submit.disabled = true
		var r: Dictionary = await _api.create_student(nm, sc, f_class.get_selected_id(), gd, em, pw)
		submit.disabled = false
		if not r["ok"]:
			status.add_theme_color_override("font_color", C_BAD)
			status.text = str(r["error"])
			return
		status.text = ""
		_students_loaded = false
		_clear(result_box)
		var done := _card(C_GOOD_BG, Color("9ECD9A"))
		var dc: VBoxContainer = done.get_child(0)
		dc.add_child(_label("✓ %s তোমার তালিকায় যুক্ত হয়েছে" % nm, 16, C_GOOD))
		dc.add_child(_label("শিক্ষার্থীকে এই তথ্য দাও:\nইমেইল: %s\nপাসওয়ার্ড: %s" % [em, pw], 14, C_INK))
		if r.get("needs_email_verify", false):
			dc.add_child(_label("এই ইমেইলে একটি যাচাই লিংক গেছে। লিংকে চাপ দেওয়ার পরই লগইন করা যাবে।", 12, C_MUTED))
		dc.add_child(_label("প্রথম লগইনের পর পাসওয়ার্ড বদলে নিতে বলো।", 12, C_MUTED))
		result_box.add_child(done)
		f_name.text = ""
		f_guardian.text = ""
		f_email.text = ""
		f_pass.text = _suggest_password()
	)


func _render_student(sid: String) -> void:
	var token := _render_token
	await _ensure_students()
	if _stale(token):
		return
	var s := _student_by_id(sid)
	if s.is_empty():
		_page_header("শিক্ষার্থী")
		_content.add_child(_label("এই শিক্ষার্থী আর তোমার তালিকায় নেই।", 14, C_MUTED))
		return
	_page_header(_student_name(sid), str(s.get("login_email", "")))

	var card := _card()
	var col: VBoxContainer = card.get_child(0)
	_content.add_child(card)
	col.add_child(_section("প্রোফাইল"))
	var f_name := _line_edit("", str(s.get("full_name", "")))
	_field(col, "পূর্ণ নাম", f_name)
	var f_school := _line_edit("", str(s.get("school_name", "")))
	_field(col, "স্কুল", f_school)
	var f_class := OptionButton.new()
	f_class.add_item("৯ম শ্রেণি", 9)
	f_class.add_item("১০ম শ্রেণি", 10)
	f_class.select(1 if int(s.get("class_grade", 9)) == 10 else 0)
	_field(col, "শ্রেণি", f_class)
	var f_guardian := _line_edit("", str(s.get("guardian_contact", "")))
	_field(col, "অভিভাবকের যোগাযোগ", f_guardian)
	var save := _button("প্রোফাইল সংরক্ষণ করো", "peach")
	col.add_child(save)
	save.pressed.connect(func():
		var fields := {
			"full_name": f_name.text.strip_edges(),
			"school_name": f_school.text.strip_edges(),
			"class_grade": f_class.get_selected_id(),
			"guardian_contact": f_guardian.text.strip_edges(),
		}
		if str(fields["full_name"]).length() < 2:
			_toast("নাম লেখো।")
			return
		save.disabled = true
		var r: Dictionary = await _api.update_student(sid, fields)
		save.disabled = false
		if r["ok"]:
			s.merge(fields, true)
			_toast("সংরক্ষিত হয়েছে।")
		else:
			_toast(str(r["error"]))
	)

	var acc := _card()
	var ac: VBoxContainer = acc.get_child(0)
	_content.add_child(acc)
	ac.add_child(_section("অ্যাকাউন্ট"))
	var consent := bool(s.get("consent_marked", false))
	ac.add_child(_label("অভিভাবকের সম্মতি: " + ("চিহ্নিত করা আছে" if consent else "এখনো চিহ্নিত হয়নি"), 14, C_GOOD if consent else C_WARN))
	var consent_btn := _button("সম্মতি তুলে নাও" if consent else "সম্মতি চিহ্নিত করো", "butter" if consent else "mint")
	ac.add_child(consent_btn)
	consent_btn.pressed.connect(func():
		consent_btn.disabled = true
		var r: Dictionary = await _api.set_consent(sid, not consent)
		if r["ok"]:
			s["consent_marked"] = not consent
			_toast("আপডেট হয়েছে।")
			_render()
		else:
			consent_btn.disabled = false
			_toast(str(r["error"]))
	)
	var reset := _button("পাসওয়ার্ড রিসেট ইমেইল পাঠাও", "blue")
	ac.add_child(reset)
	reset.pressed.connect(func():
		reset.disabled = true
		var r: Dictionary = await _api.send_password_reset(str(s.get("login_email", "")))
		reset.disabled = false
		_toast(str(r.get("message_bn", "")))
	)
	var prog := _button("অগ্রগতি দেখো", "apricot")
	ac.add_child(prog)
	prog.pressed.connect(func(): _open("progress_student", sid))
	var remove := _button("আমার তালিকা থেকে সরাও", "coral")
	ac.add_child(remove)
	remove.pressed.connect(func():
		_confirm("%s কে তোমার তালিকা থেকে সরাবে? অ্যাকাউন্ট ও শেখার তথ্য মুছবে না।" % _student_name(sid), "সরাও", func():
			var r: Dictionary = await _api.unlink_student(sid)
			if r["ok"]:
				_students_loaded = false
				_toast("তালিকা থেকে সরানো হয়েছে।")
				_go_back()
			else:
				_toast(str(r["error"]))
		)
	)


func _suggest_password() -> String:
	var words := ["Atom", "Lens", "Volt", "Wave", "Mass", "Gati", "Alo", "Shakti"]
	return "%s%d%d" % [words[randi() % words.size()], randi_range(10, 99), randi_range(10, 99)]


# ---------------------------------------------------------------------------
# 2. Assign virtual lab experiments
# ---------------------------------------------------------------------------

func _render_assign() -> void:
	var token := _render_token
	_page_header("ভার্চুয়াল ল্যাবের কাজ দাও", "পাঠ্যবইয়ের পরীক্ষণ, নির্দিষ্ট শিক্ষার্থীর জন্য")
	var labs: Array = ContentLoader.get_assignable_labs()
	if labs.is_empty():
		_content.add_child(_label("কোনো ভার্চুয়াল ল্যাব পরীক্ষণ পাওয়া যায়নি।", 14, C_MUTED))
		return

	var card := _card()
	var col: VBoxContainer = card.get_child(0)
	_content.add_child(card)

	var f_exp := OptionButton.new()
	f_exp.fit_to_longest_item = false
	f_exp.clip_text = true
	for i in labs.size():
		var lab: Dictionary = labs[i]
		f_exp.add_item("%s · %s" % [str(lab.get("textbook_activity_id", "")), str(lab.get("experiment_title_bn", ""))], i)
	_field(col, "পরীক্ষণ", f_exp)
	var objective := _label("", 12, C_MUTED)
	col.add_child(objective)
	var f_title := _line_edit("শিরোনাম")
	_field(col, "কাজের শিরোনাম", f_title)
	var f_instr := TextEdit.new()
	f_instr.custom_minimum_size = Vector2(0, 96)
	f_instr.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	f_instr.placeholder_text = "কী করতে হবে, কোন পর্যবেক্ষণ লিখতে হবে…"
	f_instr.add_theme_stylebox_override("normal", BBTheme.style_box(BBTheme.INPUT_BG, BBTheme.INK, 2, 3, 10, 10, 8))
	f_instr.add_theme_color_override("font_color", BBTheme.INK)
	_field(col, "নির্দেশনা", f_instr)
	var due_default := _date_plus_days(int(_prefs.get("due_days", 7)))
	var f_due := _line_edit("YYYY-MM-DD", due_default)
	_field(col, "জমার শেষ তারিখ (বছর-মাস-দিন, ফাঁকা রাখা যায়)", f_due)

	var on_exp := func(idx: int) -> void:
		var lab: Dictionary = labs[idx]
		f_title.text = str(lab.get("experiment_title_bn", ""))
		var obj := str(lab.get("objective_bn", ""))
		objective.text = "লক্ষ্য: " + obj if obj != "" else ""
		if f_instr.text.strip_edges() == "":
			f_instr.text = "ভার্চুয়াল ল্যাবে \"%s\" পরীক্ষণটি করো, পর্যবেক্ষণের ছক পূরণ করো, হিসাব লেখো এবং জমা দাও।" % str(lab.get("experiment_title_bn", ""))
	f_exp.item_selected.connect(on_exp)
	on_exp.call(0)

	var who := _card()
	var wc: VBoxContainer = who.get_child(0)
	_content.add_child(who)
	var head := HBoxContainer.new()
	wc.add_child(head)
	var head_lbl := _section("কাকে দেবে")
	head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_lbl)
	var all_btn := _small_link("সবাই")
	var none_btn := _small_link("কেউ না")
	head.add_child(all_btn)
	head.add_child(none_btn)
	var checks := VBoxContainer.new()
	wc.add_child(checks)
	checks.add_child(_label("লোড হচ্ছে…", 13, C_MUTED))

	var status := _label("", 13, C_BAD)
	_content.add_child(status)
	var send := _button("কাজ পাঠাও", "peach")
	_content.add_child(send)

	await _ensure_students()
	if _stale(token):
		return
	_clear(checks)
	var boxes: Array = []
	for s in _students:
		var cb := CheckBox.new()
		cb.text = "%s · %s" % [_student_name(str(s.get("id", ""))), CLASS_BN.get(int(s.get("class_grade", 9)), "")]
		cb.set_meta("sid", str(s.get("id", "")))
		cb.add_theme_font_size_override("font_size", 14)
		checks.add_child(cb)
		boxes.append(cb)
	if boxes.is_empty():
		checks.add_child(_label("তোমার তালিকায় এখনো শিক্ষার্থী নেই। আগে শিক্ষার্থী যোগ করো।", 13, C_MUTED))
	all_btn.pressed.connect(func():
		for b in boxes:
			(b as CheckBox).button_pressed = true
	)
	none_btn.pressed.connect(func():
		for b in boxes:
			(b as CheckBox).button_pressed = false
	)

	send.pressed.connect(func():
		var ids: Array = []
		for b in boxes:
			if (b as CheckBox).button_pressed:
				ids.append(str((b as CheckBox).get_meta("sid")))
		var title := f_title.text.strip_edges()
		var instr := f_instr.text.strip_edges()
		if ids.is_empty():
			status.text = "অন্তত একজন শিক্ষার্থী বাছাই করো।"
			return
		if title == "" or instr == "":
			status.text = "শিরোনাম ও নির্দেশনা লেখো।"
			return
		var due_iso := ""
		var due_raw := BanglaUtils.to_latin_digits(f_due.text.strip_edges())
		if due_raw != "":
			due_iso = _due_iso(due_raw)
			if due_iso == "":
				status.text = "তারিখ এভাবে লেখো: ২০২৬-১২-৩১"
				return
		var lab: Dictionary = labs[f_exp.get_selected_id()]
		status.add_theme_color_override("font_color", C_MUTED)
		status.text = "পাঠানো হচ্ছে…"
		send.disabled = true
		var r: Dictionary = await _api.create_assignment(str(lab.get("experiment_id", "")), title, instr, due_iso, ids)
		send.disabled = false
		if r["ok"]:
			status.text = ""
			_toast("%s জন শিক্ষার্থীকে কাজ পাঠানো হয়েছে।" % BanglaUtils.to_bangla_digits(ids.size()))
			_open("tracking")
		else:
			status.add_theme_color_override("font_color", C_BAD)
			status.text = str(r["error"])
	)


func _date_plus_days(days: int) -> String:
	var t := int(Time.get_unix_time_from_system()) + days * 86400
	return Time.get_date_string_from_unix_time(t)


## "2026-12-31" -> end of that day in Bangladesh time, or "" if the text is not a date.
func _due_iso(text: String) -> String:
	var re := RegEx.new()
	re.compile("^(\\d{4})-(\\d{1,2})-(\\d{1,2})$")
	var m := re.search(text)
	if m == null:
		return ""
	var y := int(m.get_string(1))
	var mo := int(m.get_string(2))
	var d := int(m.get_string(3))
	if mo < 1 or mo > 12 or d < 1 or d > 31 or y < 2024:
		return ""
	return "%04d-%02d-%02dT23:59:00+06:00" % [y, mo, d]


# ---------------------------------------------------------------------------
# 3. Assignment tracking
# ---------------------------------------------------------------------------

func _render_tracking() -> void:
	var token := _render_token
	_page_header("কাজের হিসাব", "বরাদ্দ, বাকি ও জমা দেওয়া পরীক্ষণ")
	var loading := _label("লোড হচ্ছে…", 13, C_MUTED)
	_content.add_child(loading)
	await _ensure_students()
	var res: Dictionary = await _api.fetch_assignments()
	if _stale(token):
		return
	loading.queue_free()
	if not res["ok"]:
		_content.add_child(_label(str(res["error"]), 14, C_BAD))
		return
	_assignments = res["assignments"]

	var n_total := 0
	var n_pending := 0
	var n_submitted := 0
	var n_reviewed := 0
	var score_sum := 0.0
	var score_n := 0
	for a in _assignments:
		for ast in a.get("assignment_students", []):
			n_total += 1
			match str(ast.get("status", "")):
				"submitted":
					n_submitted += 1
				"reviewed":
					n_reviewed += 1
				_:
					n_pending += 1
			if ast.get("score_pct") != null:
				score_sum += float(ast["score_pct"])
				score_n += 1

	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 6)
	_content.add_child(tiles)
	tiles.add_child(_kpi("মোট", n_total, C_INK))
	tiles.add_child(_kpi("বাকি", n_pending, C_WARN))
	tiles.add_child(_kpi("জমা", n_submitted, C_INFO))
	tiles.add_child(_kpi("পর্যালোচিত", n_reviewed, C_GOOD))
	if score_n > 0:
		_content.add_child(_label("গড় স্কোর: %s%%" % BanglaUtils.to_bangla_digits(roundi(score_sum / score_n)), 14, C_INK))
	if not _api.scores_supported:
		_content.add_child(_label("স্কোর দেওয়ার ঘর চালু করতে সার্ভারে মাইগ্রেশন 0005 চালাও।", 12, C_WARN))

	var filter := OptionButton.new()
	var filters := [["all", "সব কাজ"], ["pending", "যেগুলোতে কেউ বাকি"], ["submitted", "দেখা বাকি আছে"], ["done", "সব পর্যালোচিত"]]
	for i in filters.size():
		filter.add_item(filters[i][1], i)
		if filters[i][0] == str(_prefs.get("tracking_filter", "all")):
			filter.select(i)
	_content.add_child(filter)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	_content.add_child(list)

	var draw := func(key: String) -> void:
		_clear(list)
		var shown := 0
		for a in _assignments:
			var counts := _status_counts(a)
			var keep := true
			match key:
				"pending":
					keep = counts["pending"] > 0
				"submitted":
					keep = counts["submitted"] > 0
				"done":
					keep = counts["total"] > 0 and counts["reviewed"] == counts["total"]
			if keep:
				shown += 1
				list.add_child(_assignment_row(a, counts))
		if shown == 0:
			list.add_child(_label("এখানে দেখানোর মতো কোনো কাজ নেই।" if not _assignments.is_empty() else "এখনো কোনো কাজ দেওয়া হয়নি।", 14, C_MUTED))
	draw.call(filters[filter.selected][0])
	filter.item_selected.connect(func(i: int): draw.call(filters[i][0]))


func _status_counts(a: Dictionary) -> Dictionary:
	var c := {"total": 0, "pending": 0, "submitted": 0, "reviewed": 0}
	for ast in a.get("assignment_students", []):
		c["total"] += 1
		match str(ast.get("status", "")):
			"submitted":
				c["submitted"] += 1
			"reviewed":
				c["reviewed"] += 1
			_:
				c["pending"] += 1
	return c


func _assignment_row(a: Dictionary, counts: Dictionary) -> Button:
	var aid := str(a.get("id", ""))
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 104)
	_style_card_btn(btn)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12
	col.offset_right = -12
	col.offset_top = 8
	col.offset_bottom = -8
	col.add_theme_constant_override("separation", 4)
	btn.add_child(col)
	col.add_child(_label(str(a.get("title_bn", "")), 15, C_INK, false))
	var lab: Dictionary = ContentLoader.labs_by_id.get(str(a.get("experiment_id", "")), {})
	var meta := str(lab.get("textbook_activity_id", a.get("experiment_id", "")))
	var due := str(a.get("due_at", "")) if a.get("due_at") != null else ""
	if due != "":
		meta += " · শেষ তারিখ " + _date_bn(due)
		if _is_past(due) and counts["pending"] > 0:
			meta += " · সময় পেরিয়েছে"
	col.add_child(_label(meta, 12, C_MUTED, false))
	col.add_child(_stacked_bar([
		[counts["reviewed"], C_GOOD],
		[counts["submitted"], C_INFO],
		[counts["pending"], C_BAND_DEEP],
	], counts["total"]))
	col.add_child(_label("বাকি %s · জমা %s · পর্যালোচিত %s" % [
		BanglaUtils.to_bangla_digits(counts["pending"]),
		BanglaUtils.to_bangla_digits(counts["submitted"]),
		BanglaUtils.to_bangla_digits(counts["reviewed"]),
	], 12, C_MUTED, false))
	btn.pressed.connect(func(): _open("assignment", aid))
	return btn


func _render_assignment(aid: String) -> void:
	var token := _render_token
	var a: Dictionary = {}
	for x in _assignments:
		if str(x.get("id", "")) == aid:
			a = x
	if a.is_empty():
		_page_header("কাজ")
		_content.add_child(_label("কাজটি পাওয়া যায়নি।", 14, C_MUTED))
		return
	_page_header(str(a.get("title_bn", "")), str(a.get("experiment_id", "")))
	var info := _card()
	var ic: VBoxContainer = info.get_child(0)
	_content.add_child(info)
	ic.add_child(_label(str(a.get("instructions_bn", "")), 13, C_INK))
	var due := str(a.get("due_at", "")) if a.get("due_at") != null else ""
	ic.add_child(_label("দেওয়া হয়েছে " + _date_bn(str(a.get("created_at", ""))) + (" · শেষ তারিখ " + _date_bn(due) if due != "" else ""), 12, C_MUTED))

	var loading := _label("জমা লোড হচ্ছে…", 13, C_MUTED)
	_content.add_child(loading)
	var subs: Array = await _api.fetch_submissions_for([aid])
	if _stale(token):
		return
	loading.queue_free()
	var latest_sub := {}
	for sub in subs:
		var sid := str(sub.get("student_id", ""))
		if not latest_sub.has(sid):
			latest_sub[sid] = sub

	var rows: Array = a.get("assignment_students", [])
	var order := {"submitted": 0, "started": 1, "assigned": 2, "reviewed": 3}
	rows.sort_custom(func(x, y): return int(order.get(str(x.get("status", "")), 9)) < int(order.get(str(y.get("status", "")), 9)))
	for ast in rows:
		_content.add_child(_assignment_student_card(aid, ast, latest_sub.get(str(ast.get("student_id", "")), {})))

	var del := _button("এই কাজটি মুছে ফেলো", "coral")
	_content.add_child(del)
	del.pressed.connect(func():
		_confirm("কাজটি মুছলে শিক্ষার্থীদের তালিকা থেকেও সরে যাবে। মুছবে?", "মুছে ফেলো", func():
			var r: Dictionary = await _api.delete_assignment(aid)
			if r["ok"]:
				_toast("কাজটি মুছে ফেলা হয়েছে।")
				_go_back()
			else:
				_toast(str(r["error"]))
		)
	)


func _assignment_student_card(aid: String, ast: Dictionary, sub: Dictionary) -> PanelContainer:
	var sid := str(ast.get("student_id", ""))
	var status := str(ast.get("status", "assigned"))
	var card := _card()
	var col: VBoxContainer = card.get_child(0)
	var head := HBoxContainer.new()
	col.add_child(head)
	var nm := _label(_student_name(sid), 15, C_INK, false)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	var colors := {"submitted": [C_INFO_BG, C_INFO], "reviewed": [C_GOOD_BG, C_GOOD]}
	var cc: Array = colors.get(status, [C_WARN_BG, C_WARN])
	head.add_child(_chip(STATUS_BN.get(status, status), cc[0], cc[1]))

	if not sub.is_empty():
		var obs: Variant = sub.get("observations_json", [])
		var calc: Variant = sub.get("calculations_json", {})
		var n_obs: int = (obs as Array).size() if obs is Array else 0
		var n_calc := 0
		if calc is Dictionary and (calc as Dictionary).get("student_calculations") is Dictionary:
			n_calc = ((calc as Dictionary)["student_calculations"] as Dictionary).size()
		col.add_child(_label("জমা: %s · পর্যবেক্ষণ %s সারি · হিসাব %sটি" % [
			_date_bn(str(sub.get("submitted_at", ""))),
			BanglaUtils.to_bangla_digits(n_obs),
			BanglaUtils.to_bangla_digits(n_calc),
		], 12, C_MUTED))
		if calc is Dictionary and (calc as Dictionary).get("student_calculations") is Dictionary:
			var sc: Dictionary = (calc as Dictionary)["student_calculations"]
			for k in sc.keys():
				col.add_child(_label("• %s = %s" % [str(k), str(sc[k])], 12, C_INK))

	if ast.get("score_pct") != null:
		col.add_child(_label("স্কোর: %s%%" % BanglaUtils.to_bangla_digits(roundi(float(ast["score_pct"]))), 14, C_GOOD))
	var fb := str(ast.get("teacher_feedback", ""))
	if fb != "":
		col.add_child(_label("তোমার মন্তব্য: " + fb, 13, C_MUTED))

	if status == "submitted" or status == "reviewed":
		var fb_edit := _line_edit("মন্তব্য লেখো…", fb)
		col.add_child(fb_edit)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var score := SpinBox.new()
		score.min_value = 0
		score.max_value = 100
		score.step = 1
		score.suffix = "%"
		score.value = float(ast.get("score_pct", 0)) if ast.get("score_pct") != null else 0.0
		score.visible = _api.scores_supported
		row.add_child(score)
		var save := _button("পর্যালোচিত চিহ্নিত করো" if status == "submitted" else "আপডেট করো", "mint")
		save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(save)
		save.pressed.connect(func():
			save.disabled = true
			var sc_val: Variant = null
			if _api.scores_supported:
				sc_val = score.value
			var r: Dictionary = await _api.review_assignment(aid, sid, fb_edit.text.strip_edges(), sc_val)
			save.disabled = false
			if r["ok"]:
				ast["status"] = "reviewed"
				ast["teacher_feedback"] = fb_edit.text.strip_edges()
				if sc_val != null:
					ast["score_pct"] = sc_val
				_toast("সংরক্ষিত হয়েছে।")
				_render()
			else:
				_toast(str(r["error"]))
		)
	else:
		col.add_child(_label("এখনো জমা দেয়নি।", 12, C_MUTED))
	return card


# ---------------------------------------------------------------------------
# 4. Student progress
# ---------------------------------------------------------------------------

static func mastery_level(pct: float) -> Array:
	if pct <= 0.0:
		return ["শুরু হয়নি", Color("EDE6DA"), C_MUTED]
	if pct < 40.0:
		return ["শিখছে", C_BAD_BG, C_BAD]
	if pct < 70.0:
		return ["উন্নতি হচ্ছে", C_WARN_BG, C_WARN]
	if pct < 90.0:
		return ["দক্ষ", C_INFO_BG, C_INFO]
	return ["পারদর্শী", C_GOOD_BG, C_GOOD]


func _render_progress() -> void:
	var token := _render_token
	_page_header("শিক্ষার্থীর অগ্রগতি", "অধ্যায়ভিত্তিক দক্ষতা, মিশন ও মূল্যায়ন")
	var loading := _label("লোড হচ্ছে…", 13, C_MUTED)
	_content.add_child(loading)
	await _ensure_students()
	var ids := _student_ids()
	var data: Dictionary = await _api.fetch_progress(ids)
	if _stale(token):
		return
	loading.queue_free()
	if not data["ok"]:
		_content.add_child(_label(str(data["error"]), 14, C_BAD))
		return
	if ids.is_empty():
		_content.add_child(_label("তালিকায় শিক্ষার্থী যোগ করলে এখানে অগ্রগতি দেখা যাবে।", 14, C_MUTED))
		return

	# Class average per chapter
	var by_student := _index_chapters(data["chapters"])
	var class_card := _card()
	var cc: VBoxContainer = class_card.get_child(0)
	_content.add_child(class_card)
	cc.add_child(_section("ক্লাসের গড় দক্ষতা"))
	for ch in ContentLoader.chapters_meta:
		var ch_id := str(ch.get("chapter_id", ""))
		var total := 0.0
		var passed := 0
		for sid in ids:
			var row: Dictionary = by_student.get(sid, {}).get(ch_id, {})
			total += float(row.get("mastery_pct", 0))
			if bool(row.get("folafol_passed", false)):
				passed += 1
		var avg := total / maxi(1, ids.size())
		cc.add_child(_bar_row("অধ্যায় %s" % str(ch.get("chapter_number_bn", "")), str(ch.get("title_bn", "")), avg,
			"ফলাফল যাচাইয়ে পাস %s/%s" % [BanglaUtils.to_bangla_digits(passed), BanglaUtils.to_bangla_digits(ids.size())]))

	# Per student
	var low := float(_prefs.get("low_mastery_pct", 40))
	_content.add_child(_section("প্রতি শিক্ষার্থী"))
	var missions_done := {}
	for m in data["missions"]:
		if bool(m.get("completed", false)):
			var sid := str(m.get("student_id", ""))
			missions_done[sid] = int(missions_done.get(sid, 0)) + 1
	var total_scenes := ContentLoader.scenes.size()
	var rows: Array = []
	for s in _students:
		var sid := str(s.get("id", ""))
		var chs: Dictionary = by_student.get(sid, {})
		var sum := 0.0
		for ch in ContentLoader.chapters_meta:
			sum += float(chs.get(str(ch.get("chapter_id", "")), {}).get("mastery_pct", 0))
		var overall := sum / maxi(1, ContentLoader.chapters_meta.size())
		rows.append([sid, overall])
	rows.sort_custom(func(x, y): return x[1] < y[1])
	for r in rows:
		var sid: String = r[0]
		var overall: float = r[1]
		var lvl := mastery_level(overall)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 78)
		_style_card_btn(btn, C_BAD if overall > 0.0 and overall < low else C_CARD_BORDER)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 12
		col.offset_right = -12
		col.offset_top = 8
		col.offset_bottom = -8
		col.add_theme_constant_override("separation", 4)
		btn.add_child(col)
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(head)
		var nm := _label(_student_name(sid), 15, C_INK, false)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nm)
		if bool(_student_by_id(sid).get("consent_marked", false)):
			head.add_child(_chip(lvl[0], lvl[1], lvl[2]))
		else:
			head.add_child(_chip("সম্মতি বাকি", C_WARN_BG, C_WARN))
		col.add_child(_bar(overall, lvl[2]))
		col.add_child(_label("গড় দক্ষতা %s%% · মিশনের দৃশ্য %s/%s" % [
			BanglaUtils.to_bangla_digits(roundi(overall)),
			BanglaUtils.to_bangla_digits(int(missions_done.get(sid, 0))),
			BanglaUtils.to_bangla_digits(total_scenes),
		], 12, C_MUTED, false))
		btn.pressed.connect(func(): _open("progress_student", sid))
		_content.add_child(btn)


func _student_ids() -> Array:
	var ids: Array = []
	for s in _students:
		ids.append(str(s.get("id", "")))
	return ids


func _index_chapters(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		var sid := str(r.get("student_id", ""))
		if not out.has(sid):
			out[sid] = {}
		out[sid][str(r.get("chapter_id", ""))] = r
	return out


func _render_progress_student(sid: String) -> void:
	var token := _render_token
	await _ensure_students()
	if _stale(token):
		return
	_page_header(_student_name(sid), "অধ্যায়ভিত্তিক অগ্রগতি")
	var loading := _label("লোড হচ্ছে…", 13, C_MUTED)
	_content.add_child(loading)
	var data: Dictionary = await _api.fetch_progress([sid])
	var mistakes: Dictionary = await _api.fetch_mistakes([sid], 200)
	if _stale(token):
		return
	loading.queue_free()
	if not data["ok"]:
		_content.add_child(_label(str(data["error"]), 14, C_BAD))
		return
	var chs: Dictionary = _index_chapters(data["chapters"]).get(sid, {})
	var best := {}
	var tries := {}
	for a in data["assessments"]:
		var ch_id := str(a.get("chapter_id", ""))
		best[ch_id] = max(float(best.get(ch_id, 0.0)), float(a.get("score_pct", 0)))
		tries[ch_id] = int(tries.get(ch_id, 0)) + 1
	var done_by_ch := {}
	for m in data["missions"]:
		if bool(m.get("completed", false)):
			var ch_id := str(m.get("chapter_id", ""))
			done_by_ch[ch_id] = int(done_by_ch.get(ch_id, 0)) + 1
	var err_by_ch := {}
	for e in mistakes.get("errors", []):
		var ch_id := str(e.get("chapter_id", ""))
		err_by_ch[ch_id] = int(err_by_ch.get(ch_id, 0)) + 1

	if not bool(_student_by_id(sid).get("consent_marked", false)):
		var note := _card(C_WARN_BG, C_WARN.lerp(C_WARN_BG, 0.6))
		var nc: VBoxContainer = note.get_child(0)
		_content.add_child(note)
		nc.add_child(_label("অভিভাবকের সম্মতি এখনো চিহ্নিত হয়নি। তাই এই শিক্ষার্থীর কাজ তার ফোনেই জমা আছে, এখানে আসেনি। সম্মতি পেলে তা চিহ্নিত করো, তারপর শিক্ষার্থী ইন্টারনেটসহ অ্যাপ খুললে অগ্রগতি চলে আসবে।", 14, C_WARN))
		var go := _button("সম্মতির পাতায় যাও", "butter")
		go.name = "GoToConsent"
		go.pressed.connect(func(): _open("student", sid))
		nc.add_child(go)

	for ch in ContentLoader.chapters_meta:
		var ch_id := str(ch.get("chapter_id", ""))
		var row: Dictionary = chs.get(ch_id, {})
		var mastery := float(row.get("mastery_pct", 0))
		var lvl := mastery_level(mastery)
		var card := _card()
		var col: VBoxContainer = card.get_child(0)
		_content.add_child(card)
		var head := HBoxContainer.new()
		col.add_child(head)
		var t := _label("অধ্যায় %s · %s" % [str(ch.get("chapter_number_bn", "")), str(ch.get("title_bn", ""))], 15, C_INK)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		head.add_child(_chip(lvl[0], lvl[1], lvl[2]))
		if not bool(row.get("unlocked", false)) and mastery <= 0.0:
			col.add_child(_label("এখনো খোলা হয়নি", 12, C_MUTED))
		col.add_child(_bar(mastery, lvl[2]))
		var scenes_total: int = (ContentLoader.scenes_by_chapter.get(ch_id, []) as Array).size()
		var mission_txt := "মিশন শেষ" if bool(row.get("mission_completed", false)) else ("মিশন চলছে" if bool(row.get("mission_started", false)) else "মিশন শুরু হয়নি")
		col.add_child(_label("দক্ষতা %s%% · %s (%s/%s দৃশ্য)" % [
			BanglaUtils.to_bangla_digits(roundi(mastery)), mission_txt,
			BanglaUtils.to_bangla_digits(int(done_by_ch.get(ch_id, 0))), BanglaUtils.to_bangla_digits(scenes_total),
		], 12, C_MUTED))
		var assess := "মূল্যায়ন দেয়নি"
		if tries.has(ch_id):
			assess = "সেরা মূল্যায়ন স্কোর %s%% · %s বার চেষ্টা" % [BanglaUtils.to_bangla_digits(roundi(float(best[ch_id]))), BanglaUtils.to_bangla_digits(int(tries[ch_id]))]
		if bool(row.get("folafol_passed", false)):
			assess += " · ফলাফল যাচাইয়ে পাস"
		col.add_child(_label(assess, 12, C_MUTED))
		if int(err_by_ch.get(ch_id, 0)) > 0:
			col.add_child(_label("ভুলের খাতায় %sটি ভুল" % BanglaUtils.to_bangla_digits(int(err_by_ch[ch_id])), 12, C_WARN))


# ---------------------------------------------------------------------------
# 5. Mistake notebook overview
# ---------------------------------------------------------------------------

func _render_mistakes() -> void:
	var token := _render_token
	_page_header("ভুলের খাতা: ক্লাসের চিত্র", "ভুল ধারণা, বারবার হওয়া ভুল ও শেখার ঘাটতি")

	var ai_card := _card(C_AI_BG, Color("C9B0EB"))
	var ai_col: VBoxContainer = ai_card.get_child(0)
	_content.add_child(ai_card)

	var loading := _label("লোড হচ্ছে…", 13, C_MUTED)
	_content.add_child(loading)
	await _ensure_students()
	var ids := _student_ids()
	var data: Dictionary = await _api.fetch_mistakes(ids)
	if _stale(token):
		return
	loading.queue_free()
	_render_ai_insights(ai_col, data, ids.size())
	if not data["ok"]:
		_content.add_child(_label(str(data["error"]), 14, C_BAD))
		return
	var errors: Array = data["errors"]
	if errors.is_empty():
		_content.add_child(_label("এখনো কোনো ভুল জমা হয়নি। শিক্ষার্থীরা মিশন ও মূল্যায়ন করলে এখানে দেখা যাবে।", 14, C_MUTED))
		return

	var class_size: int = maxi(1, ids.size())
	var students_with_err := {}
	var mis_count := {}
	var mis_students := {}
	var concept_count := {}
	var concept_students := {}
	var ch_students := {}
	var cat_count := {}
	for e in errors:
		var sid := str(e.get("student_id", ""))
		students_with_err[sid] = true
		var mid := str(e.get("misconception_id", ""))
		if mid != "":
			mis_count[mid] = int(mis_count.get(mid, 0)) + 1
			if not mis_students.has(mid):
				mis_students[mid] = {}
			mis_students[mid][sid] = true
		var cid := str(e.get("concept_id", ""))
		if cid != "":
			concept_count[cid] = int(concept_count.get(cid, 0)) + 1
			if not concept_students.has(cid):
				concept_students[cid] = {}
			concept_students[cid][sid] = true
		var ch := str(e.get("chapter_id", ""))
		if not ch_students.has(ch):
			ch_students[ch] = {}
		ch_students[ch][sid] = true
		var cat := str(e.get("error_category", ""))
		if cat != "":
			cat_count[cat] = int(cat_count.get(cat, 0)) + 1

	# Same rule as the student's ভুলের ঝুলি: seen in two questions, or on two days.
	var recurring: Array = []
	for sid in ids:
		var mine := func(row): return str(row.get("student_id", "")) == sid
		var detections: Array = data["detections"].filter(mine)
		for rep in Analytics.repeating_misconceptions(Analytics.tag_errors(errors.filter(mine), detections, ContentLoader.verifications_by_target), detections):
			recurring.append({"student_id": sid, "misconception_id": rep["misconception_id"], "times": rep["times"]})
	recurring.sort_custom(func(x, y): return int(x["times"]) > int(y["times"]))

	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 6)
	_content.add_child(tiles)
	tiles.add_child(_kpi("ভুল", errors.size(), C_INK))
	tiles.add_child(_kpi("শিক্ষার্থী", students_with_err.size(), C_WARN))
	tiles.add_child(_kpi("বারবার", recurring.size(), C_BAD))

	# Most common misconceptions (tagged on each mistake by the answer checker)
	var mc := _card()
	var mcc: VBoxContainer = mc.get_child(0)
	_content.add_child(mc)
	mcc.add_child(_section("সবচেয়ে বেশি দেখা ভুল ধারণা"))
	var mis_keys := mis_count.keys()
	mis_keys.sort_custom(func(x, y): return (mis_students[x] as Dictionary).size() > (mis_students[y] as Dictionary).size())
	if mis_keys.is_empty():
		mcc.add_child(_label("কোনো ভুলে এখনো ভুল ধারণা চিহ্নিত হয়নি।", 13, C_MUTED))
	for mid in mis_keys.slice(0, 6):
		var reg: Dictionary = ContentLoader.misconceptions_by_id.get(mid, {})
		var n_stu: int = (mis_students[mid] as Dictionary).size()
		var pct := 100.0 * n_stu / class_size
		mcc.add_child(_bar_row(str(reg.get("misconception_name_bn", mid)), _chapter_short(str(reg.get("chapter_id", ""))), pct,
			"%s জন শিক্ষার্থী · %s বার" % [BanglaUtils.to_bangla_digits(n_stu), BanglaUtils.to_bangla_digits(int(mis_count[mid]))], C_BAD))
		var fix := str(reg.get("correct_understanding_bn", ""))
		if fix != "":
			mcc.add_child(_label("সঠিক ধারণা: " + _clip(fix, 140), 12, C_GOOD))

	# Frequently misunderstood concepts
	var cc := _card()
	var ccc: VBoxContainer = cc.get_child(0)
	_content.add_child(cc)
	ccc.add_child(_section("বারবার ভুল বোঝা বিষয়"))
	var c_keys := concept_count.keys()
	c_keys.sort_custom(func(x, y): return int(concept_count[x]) > int(concept_count[y]))
	if c_keys.is_empty():
		ccc.add_child(_label("কোনো বিষয় চিহ্নিত হয়নি।", 13, C_MUTED))
	for cid in c_keys.slice(0, 6):
		var reg: Dictionary = ContentLoader.concepts_by_id.get(cid, {})
		var n_stu: int = (concept_students[cid] as Dictionary).size()
		ccc.add_child(_bar_row(str(reg.get("concept_name_bn", cid)), _chapter_short(str(reg.get("chapter_id", ""))), 100.0 * n_stu / class_size,
			"%s জন · %s বার" % [BanglaUtils.to_bangla_digits(n_stu), BanglaUtils.to_bangla_digits(int(concept_count[cid]))], C_WARN))

	# Recurring mistakes per student
	var rc := _card()
	var rcc: VBoxContainer = rc.get_child(0)
	_content.add_child(rc)
	rcc.add_child(_section("বারবার হওয়া ভুল"))
	if recurring.is_empty():
		rcc.add_child(_label("কোনো শিক্ষার্থী একই ভুল বারবার করেনি।", 13, C_MUTED))
	for sm in recurring.slice(0, 10):
		var reg: Dictionary = ContentLoader.misconceptions_by_id.get(str(sm.get("misconception_id", "")), {})
		rcc.add_child(_label("• %s: %s (%s বার)" % [
			_student_name(str(sm.get("student_id", ""))),
			str(reg.get("misconception_name_bn", sm.get("misconception_id", ""))),
			BanglaUtils.to_bangla_digits(int(sm["times"])),
		], 13, C_INK))

	# Class-wide learning gaps by chapter + mistake type
	var gc := _card()
	var gcc: VBoxContainer = gc.get_child(0)
	_content.add_child(gc)
	gcc.add_child(_section("ক্লাসের শেখার ঘাটতি"))
	for ch in ContentLoader.chapters_meta:
		var ch_id := str(ch.get("chapter_id", ""))
		var n: int = (ch_students.get(ch_id, {}) as Dictionary).size()
		gcc.add_child(_bar_row("অধ্যায় %s" % str(ch.get("chapter_number_bn", "")), str(ch.get("title_bn", "")), 100.0 * n / class_size,
			"%s জনের এই অধ্যায়ে ভুল আছে" % BanglaUtils.to_bangla_digits(n), C_WARN))
	if not cat_count.is_empty():
		gcc.add_child(_label("ভুলের ধরন", 14, C_INK))
		var cat_keys := cat_count.keys()
		cat_keys.sort_custom(func(x, y): return int(cat_count[x]) > int(cat_count[y]))
		for cat in cat_keys:
			gcc.add_child(_label("• %s: %sটি" % [ERROR_CATEGORY_BN.get(cat, cat), BanglaUtils.to_bangla_digits(int(cat_count[cat]))], 13, C_MUTED))


## What the AI read in students' own words (Bondhu Bot, "কেন?" box, written ফলাফল যাচাই answers).
## Counting only: the names and right ideas come from the misconception registry.
func _render_ai_insights(col: VBoxContainer, data: Dictionary, class_size: int) -> void:
	_clear(col)
	col.add_child(_label("🤖 AI বিশ্লেষণ", 16, C_AI))
	if str(data.get("detections_error", "")) != "":
		col.add_child(_label(str(data["detections_error"]), 13, C_WARN))
		return
	var found := Analytics.class_insights(data.get("detections", []), class_size)
	if found["misconceptions"].is_empty() and found["right_but"] == 0:
		col.add_child(_label("AI শুধু শিক্ষার্থীদের নিজের হাতে লেখা কথা পড়ে: “কেন?” ঘর, বন্ধু বটের প্রশ্ন আর ফলাফল যাচাইয়ের লিখিত উত্তর। সেখান থেকে এখনো কোনো ভুল ধারণা জমা হয়নি। অন্য সব ভুল এই পাতাতেই আলাদা করে দেখানো হয়।", 13, C_MUTED))
		return
	col.add_child(_label("শিক্ষার্থীদের নিজের লেখা থেকে পাওয়া সম্ভাব্য ভুল ধারণা। AI ভুল করতে পারে, তাই লেখাটা নিজে দেখে নাও। এতে কারো নম্বর বদলায় না।", 12, C_MUTED))
	if found["right_but"] > 0:
		col.add_child(_label("উত্তর ঠিক কিন্তু কারণ ভুল: %s বার" % BanglaUtils.to_bangla_digits(found["right_but"]), 13, C_WARN))
	for row in found["misconceptions"].slice(0, 5):
		var reg: Dictionary = ContentLoader.misconceptions_by_id.get(row["misconception_id"], {})
		col.add_child(_bar_row(str(reg.get("misconception_name_bn", row["misconception_id"])), _chapter_short(str(reg.get("chapter_id", ""))),
			100.0 * row["students"] / maxi(1, class_size),
			"%s জন শিক্ষার্থী · %s বার" % [BanglaUtils.to_bangla_digits(row["students"]), BanglaUtils.to_bangla_digits(row["times"])], C_AI))
		if row["reteach"]:
			col.add_child(_label("ক্লাসে আবার পড়াও: " + str(reg.get("correct_understanding_bn", "")), 12, C_GOOD))
	if not found["quotes"].is_empty():
		col.add_child(_label("শিক্ষার্থীরা যা লিখেছে", 14, C_AI))
	for q in found["quotes"].slice(0, 8):
		col.add_child(_quote(q))


func _quote(d: Dictionary) -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box(C_CARD, Color("C9B0EB"), 1, 12, 12, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	box.add_child(v)
	v.add_child(_label("%s · %s · %s" % [_student_name(str(d.get("student_id", ""))),
		SOURCE_BN.get(str(d.get("source", "")), ""), _date_bn(str(d.get("created_at", "")))], 12, C_MUTED))
	var aid := str(d.get("activity_id", ""))
	var question := str(ContentLoader.questions_by_id.get(aid, ContentLoader.challenges_by_id.get(aid, {})).get("question_bn", ""))
	if question != "":
		v.add_child(_label("প্রশ্ন: " + _clip(question, 110), 12, C_MUTED))
	v.add_child(_label("“%s”" % str(d["input_text"]), 14, C_INK))
	v.add_child(_label("সম্ভাব্য ভুল ধারণা: " + str(ContentLoader.misconceptions_by_id.get(str(d["misconception_id"]), {}).get("misconception_name_bn", "")), 12, C_BAD))
	return box


func _chapter_short(ch_id: String) -> String:
	var ch: Dictionary = ContentLoader.chapters_by_id.get(ch_id, {})
	if ch.is_empty():
		return ""
	return "অধ্যায় " + str(ch.get("chapter_number_bn", ""))


# ---------------------------------------------------------------------------
# 6. Settings
# ---------------------------------------------------------------------------

func _render_settings() -> void:
	var token := _render_token
	_page_header("সেটিংস", "প্রোফাইল, অ্যাকাউন্ট ও পছন্দ")
	var local: Dictionary = LocalDB.get_profile()

	var pc := _card()
	var pcc: VBoxContainer = pc.get_child(0)
	_content.add_child(pc)
	pcc.add_child(_section("আমার প্রোফাইল"))
	var f_name := _line_edit("", str(local.get("full_name", "")))
	_field(pcc, "পূর্ণ নাম", f_name)
	var f_school := _line_edit("", str(local.get("school_name", "")))
	_field(pcc, "স্কুল", f_school)
	var f_phone := _line_edit("০১XXXXXXXXX", str(local.get("guardian_contact", "")))
	_field(pcc, "মোবাইল নম্বর", f_phone)
	var save := _button("প্রোফাইল সংরক্ষণ করো", "peach")
	pcc.add_child(save)
	save.pressed.connect(func():
		var fields := {
			"full_name": f_name.text.strip_edges(),
			"school_name": f_school.text.strip_edges(),
			"guardian_contact": f_phone.text.strip_edges(),
		}
		if str(fields["full_name"]).length() < 2 or str(fields["school_name"]).length() < 2:
			_toast("নাম ও স্কুলের নাম লেখো।")
			return
		save.disabled = true
		var r: Dictionary = await _api.update_my_profile(fields)
		save.disabled = false
		_toast("সংরক্ষিত হয়েছে।" if r["ok"] else TeacherApi.error_text(r))
	)

	var ac := _card()
	var acc: VBoxContainer = ac.get_child(0)
	_content.add_child(ac)
	acc.add_child(_section("অ্যাকাউন্টের তথ্য"))
	var email := str(local.get("login_email", ""))
	acc.add_child(_label("লগইন ইমেইল: " + email, 13, C_INK))
	acc.add_child(_label("ভূমিকা: " + ("অ্যাডমিন" if str(local.get("role", "")) == "admin" else "শিক্ষক (অনুমোদিত)"), 13, C_INK))
	var joined := _label("", 13, C_MUTED)
	acc.add_child(joined)
	var pw := _button("পাসওয়ার্ড বদলাও (ইমেইলে লিংক যাবে)", "blue")
	acc.add_child(pw)
	pw.pressed.connect(func():
		pw.disabled = true
		var r: Dictionary = await _api.send_password_reset(email)
		pw.disabled = false
		_toast(str(r.get("message_bn", "")))
	)

	var prc := _card()
	var prcc: VBoxContainer = prc.get_child(0)
	_content.add_child(prc)
	prcc.add_child(_section("পছন্দ"))
	var due := SpinBox.new()
	due.min_value = 1
	due.max_value = 60
	due.value = int(_prefs.get("due_days", 7))
	due.suffix = "দিন"
	_field(prcc, "নতুন কাজের স্বাভাবিক সময়সীমা", due)
	var low := SpinBox.new()
	low.min_value = 10
	low.max_value = 90
	low.step = 5
	low.value = int(_prefs.get("low_mastery_pct", 40))
	low.suffix = "%"
	_field(prcc, "এর কম দক্ষতা হলে লাল দাগ দাও", low)
	var filt := OptionButton.new()
	var keys := ["all", "pending", "submitted", "done"]
	var names := ["সব কাজ", "যেগুলোতে কেউ বাকি", "দেখা বাকি আছে", "সব পর্যালোচিত"]
	for i in keys.size():
		filt.add_item(names[i], i)
		if keys[i] == str(_prefs.get("tracking_filter", "all")):
			filt.select(i)
	_field(prcc, "কাজের হিসাবে শুরুতে দেখাও", filt)
	var save_p := _button("পছন্দ সংরক্ষণ করো", "mint")
	prcc.add_child(save_p)
	save_p.pressed.connect(func():
		_prefs["due_days"] = int(due.value)
		_prefs["low_mastery_pct"] = int(low.value)
		_prefs["tracking_filter"] = keys[filt.selected]
		LocalDB.set_cache_json(LocalDB.personal_key(PREFS_KEY), _prefs)
		_toast("পছন্দ সংরক্ষিত হয়েছে।")
	)

	var remote: Dictionary = await _api.fetch_my_profile()
	if _stale(token):
		return
	if not remote.is_empty():
		joined.text = "অ্যাকাউন্ট খোলা হয়েছে: " + _date_bn(str(remote.get("created_at", "")))


func _load_prefs() -> void:
	_prefs = DEFAULT_PREFS.duplicate()
	var saved: Variant = LocalDB.get_cache_json(LocalDB.personal_key(PREFS_KEY), {})
	if saved is Dictionary:
		_prefs.merge(saved, true)


# ---------------------------------------------------------------------------
# 7. Logout
# ---------------------------------------------------------------------------

func _confirm_logout() -> void:
	_confirm("লগআউট করবে? আবার ঢুকতে ইমেইল ও পাসওয়ার্ড লাগবে।", "লগআউট", func():
		await _api.sign_out_remote()
		SupabaseClient.logout()
		get_tree().change_scene_to_file(WELCOME_SCENE)
	)


# ---------------------------------------------------------------------------
# Overlay confirm, toast
# ---------------------------------------------------------------------------

func _confirm(message: String, ok_text: String, on_ok: Callable) -> void:
	_close_overlay()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.125, 0.165, 0.22, 0.45)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	panel.add_theme_stylebox_override("panel", _box(C_CARD, C_CARD_BORDER, 2, 20, 18, 16))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	col.add_child(_label(message, 15, C_INK))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var cancel := _button("না", "butter")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel)
	var ok := _button(ok_text, "coral")
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok)
	cancel.pressed.connect(_close_overlay)
	ok.pressed.connect(func():
		_close_overlay()
		await on_ok.call()
	)


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func _toast(msg: String) -> void:
	if msg == "":
		return
	_toast_label.text = msg
	_toast_holder.visible = true
	_toast_holder.modulate = Color(1, 1, 1, 0)
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_holder, "modulate", Color(1, 1, 1, 1), 0.15)
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast_holder, "modulate", Color(1, 1, 1, 0), 0.25)
	_toast_tween.tween_callback(func(): _toast_holder.visible = false)


# ---------------------------------------------------------------------------
# Small UI builders
# ---------------------------------------------------------------------------

func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _box(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _band_box() -> StyleBoxFlat:
	var sb := _box(C_BAND, C_BAND_DEEP, 0, 0, 16, 14)
	sb.border_width_bottom = 2
	sb.corner_radius_bottom_left = 22
	sb.corner_radius_bottom_right = 22
	return sb


## wrap=true: wraps to the container width. wrap=false: one line, trimmed with "…".
func _label(text: String, size: int = 14, color: Color = C_INK, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _fit_label(text: String, size: int, color: Color) -> Label:
	var l := _label(text, size, color, false)
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	return l


func _section(text: String) -> Label:
	return _label(text, 16, C_INK)


func _clip(text: String, n: int) -> String:
	return text if text.length() <= n else text.substr(0, n) + "…"


func _card(bg: Color = C_CARD, border: Color = C_CARD_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(bg, border, 1, 18, 14, 12)
	sb.border_width_bottom = 2
	sb.shadow_color = Color(0.137, 0.169, 0.22, 0.08)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return p


func _menu_item(theme_name: String, title: String, subtitle: String, icon: String) -> Button:
	var mi: Button = MenuItemScene.instantiate()
	mi.set("menu_theme", theme_name)
	mi.set("title_text", title)
	mi.set("subtitle_text", subtitle)
	mi.set("icon_text", icon)
	return mi


func _button(text: String, variant: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 15)
	BBTheme.apply_pastel_btn(b, variant)
	return b


func _small_link(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", C_INFO)
	b.add_theme_color_override("font_hover_color", C_INFO.darkened(0.2))
	return b


func _style_plain_btn(b: Button, bg: Color, fg: Color) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var col := bg if st != "pressed" else bg.darkened(0.08)
		b.add_theme_stylebox_override(st, _box(col, C_CARD_BORDER, 1, 999, 6, 0))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)


func _style_card_btn(b: Button, border: Color = C_CARD_BORDER) -> void:
	var normal := _box(C_CARD, border, 1, 16, 12, 8)
	normal.border_width_bottom = 2
	var hover := _box(Color("FFF9EE"), border, 1, 16, 12, 8)
	hover.border_width_bottom = 2
	var pressed := _box(Color("FBF1DD"), border, 1, 16, 12, 8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", normal)


func _line_edit(placeholder: String, value: String = "") -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.text = value
	e.custom_minimum_size = Vector2(0, 42)
	e.add_theme_font_size_override("font_size", 15)
	return e


## Adds "caption + control" to col.
func _field(col: VBoxContainer, caption: String, ctrl: Control) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.add_child(_label(caption, 12, C_MUTED))
	box.add_child(ctrl)
	col.add_child(box)


func _avatar(letter: String, size_px: int = 52) -> PanelContainer:
	var ring := PanelContainer.new()
	ring.custom_minimum_size = Vector2(size_px, size_px)
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", _box(C_AVATAR, C_AVATAR, 0, 999, 3, 3))
	var inner := PanelContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", _box(Color("FFF9EE"), Color("FFF9EE"), 0, 999, 2, 2))
	ring.add_child(inner)
	var l := _fit_label(letter if letter != "" else "শ", int(size_px * 0.42), C_AVATAR_TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inner.add_child(l)
	return ring


func _chip(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _box(bg, fg.lerp(bg, 0.6), 1, 999, 9, 2))
	p.add_child(_fit_label(text, 12, fg))
	return p


func _kpi(caption: String, value: int, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _box(C_CARD, C_CARD_BORDER, 1, 14, 6, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var val := _fit_label(BanglaUtils.to_bangla_digits(value), 20, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	var cap := _fit_label(caption, 11, C_MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	return p


func _bar(pct: float, fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = clampf(pct, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _box(C_TRACK, C_TRACK, 0, 6, 0, 0))
	bar.add_theme_stylebox_override("fill", _box(fill, fill, 0, 6, 0, 0))
	return bar


func _stacked_bar(parts: Array, total: int) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size = Vector2(0, 10)
	row.add_theme_constant_override("separation", 2)
	if total <= 0:
		var empty := ColorRect.new()
		empty.color = C_TRACK
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(empty)
		return row
	for p in parts:
		if int(p[0]) <= 0:
			continue
		var seg := ColorRect.new()
		seg.color = p[1]
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.size_flags_stretch_ratio = float(p[0])
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(seg)
	return row


func _bar_row(title: String, subtitle: String, pct: float, note: String, fill: Color = Color("5DBB46")) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := _label(title + (" · " + subtitle if subtitle != "" else ""), 13, C_INK)
	head.add_child(t)
	var p := _fit_label(BanglaUtils.to_bangla_digits(roundi(pct)) + "%", 13, C_INK)
	head.add_child(p)
	v.add_child(_bar(pct, fill))
	if note != "":
		v.add_child(_label(note, 11, C_MUTED))
	return v


func _date_bn(iso: String) -> String:
	if iso.length() < 10:
		return "—"
	var y := iso.substr(0, 4)
	var m := iso.substr(5, 2)
	var d := iso.substr(8, 2)
	return BanglaUtils.to_bangla_digits("%s/%s/%s" % [d, m, y])


func _is_past(iso: String) -> bool:
	if iso.length() < 10:
		return false
	return iso.substr(0, 10) < Time.get_date_string_from_system()
