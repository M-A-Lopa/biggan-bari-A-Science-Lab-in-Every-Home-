extends "res://scripts/utilities/dash_page.gd"
## ডাকবাক্স (My Mail): assignments from the teacher, the teacher's feedback on labs, and other notes.
## Tap a letter to open it. Works offline from the last downloaded copy.

const Mail := preload("res://scripts/progress/student_mail.gd")
const LAB_SCENE := "res://scenes/virtual_lab/lab_screen.tscn"
const PROGRESS_SCENE := "res://scenes/dashboard/student_analytics.tscn"
const MONTHS := ["জানুয়ারি", "ফেব্রুয়ারি", "মার্চ", "এপ্রিল", "মে", "জুন", "জুলাই", "আগস্ট", "সেপ্টেম্বর", "অক্টোবর", "নভেম্বর", "ডিসেম্বর"]
const FILTERS := [["all", "সব"], ["assignment", "কাজ"], ["feedback", "ফিডব্যাক"], ["message", "বার্তা"]]
const LOOK := {
	"assignment": ["sky", "📋", "শিক্ষকের দেওয়া কাজ"],
	"feedback": ["mint", "💬", "ল্যাবের ফিডব্যাক"],
	"message": ["amber", "✉", "শিক্ষকের বার্তা"],
}
const STATES := {
	"reviewed": ["দেখা হয়েছে ✓", UI.C_GOOD_BG, UI.C_GOOD],
	"submitted": ["জমা দিয়েছ ✓", UI.C_GOOD_BG, UI.C_GOOD],
	"late": ["সময় পেরিয়েছে", UI.C_BAD_BG, UI.C_BAD],
	"started": ["শুরু করেছ", UI.C_WARN_BG, UI.C_WARN],
	"pending": ["বাকি", UI.C_INFO_BG, UI.C_INFO],
}

var _items: Array = []
var _filter := "all"
var _open_key := ""
var _status := ""  # "", "loading", "offline" or "signed_out"
var _stats: Array = []
var _tabs := {}
var _list: VBoxContainer
var _refresh_btn: Button


func _ready() -> void:
	build_page("ডাকবাক্স", "শিক্ষকের কাজ, বার্তা ও ল্যাবের ফিডব্যাক")
	_refresh_btn = Button.new()
	_refresh_btn.name = "RefreshButton"
	_refresh_btn.text = "নতুন দেখো"
	_refresh_btn.custom_minimum_size = Vector2(96, 40)
	_refresh_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_refresh_btn.add_theme_font_override("font", BOLD_FONT)
	_refresh_btn.add_theme_font_size_override("font_size", 13)
	UI.plain_btn(_refresh_btn, UI.C_CARD, UI.C_AVATAR_TEXT)
	_refresh_btn.pressed.connect(_refresh.bind(true))
	top_row.add_child(_refresh_btn)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	band.add_child(stats)
	for caption in ["নতুন চিঠি", "বাকি কাজ", "ফিডব্যাক"]:
		var tile := UI.stat_tile(caption, "০")
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		stats.add_child(tile)
		_stats.append(tile)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	content.add_child(tabs)
	for f in FILTERS:
		var b := Button.new()
		b.name = "Tab_" + f[0]
		b.text = f[1]
		b.custom_minimum_size = Vector2(0, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", BOLD_FONT)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_set_filter.bind(f[0]))
		tabs.add_child(b)
		_tabs[f[0]] = b
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	content.add_child(_list)

	SupabaseClient.inbox_updated.connect(_reload)
	_reload()
	_refresh(false)


func _reload() -> void:
	_items = Mail.load_items()
	_render()


func _refresh(say_result: bool) -> void:
	if _status == "loading":
		return
	_status = "loading"
	_refresh_btn.disabled = true
	_render()
	var res: Dictionary = await SupabaseClient.fetch_my_mail_and_assignments()
	if not is_inside_tree():
		return
	_refresh_btn.disabled = false
	_status = "" if res["ok"] else ("offline" if SupabaseClient.has_saved_session() else "signed_out")
	_reload()
	if say_result:
		toast("ডাকবাক্স হালনাগাদ হয়েছে" if res["ok"] else "এখন নতুন চিঠি আনা গেল না")


func _set_filter(id: String) -> void:
	_filter = id
	_open_key = ""
	_render()


func _render() -> void:
	var unread := _items.filter(func(m): return m["unread"]).size()
	var todo := _items.filter(func(m): return m["kind"] == "assignment" and not m["done"]).size()
	var feedback := _items.filter(func(m): return m["kind"] == "feedback").size()
	var counts := [unread, todo, feedback]
	for i in 3:
		UI.set_stat(_stats[i], BanglaUtils.to_bangla_digits(counts[i]))
	for id in _tabs:
		var on: bool = id == _filter
		UI.plain_btn(_tabs[id], UI.C_BAND if on else UI.C_CARD, UI.C_INK, UI.C_BAND_DEEP if on else UI.C_CARD_BORDER)

	UI.clear(_list)
	if _status == "offline":
		_list.add_child(UI.label("এখন সার্ভারে পৌঁছানো যাচ্ছে না। শেষবার আনা চিঠিগুলো দেখানো হচ্ছে।", 12, UI.C_WARN))
	elif _status == "signed_out":
		_list.add_child(UI.label("নতুন চিঠি পেতে বের হয়ে আবার লগইন করো।", 12, UI.C_WARN))
	var shown := _items.filter(func(m): return _filter == "all" or m["kind"] == _filter)
	if shown.is_empty():
		var empty := UI.card()
		var msg := "এখানে এখনো কোনো চিঠি নেই। শিক্ষক কাজ দিলে বা তোমার ল্যাব দেখে মন্তব্য করলে এখানে পাবে।"
		if _status == "loading":
			msg = "চিঠি খোঁজা হচ্ছে…"
		empty.get_child(0).add_child(UI.label(msg, 14, UI.C_MUTED))
		_list.add_child(empty)
	for m in shown:
		_list.add_child(_letter(m))


func _letter(m: Dictionary) -> PanelContainer:
	var look: Array = LOOK[m["kind"]]
	var th: Dictionary = BBTheme.menu_theme(look[0])
	var is_open: bool = m["key"] == _open_key
	var p := PanelContainer.new()
	p.name = "Letter_" + str(m["key"]).validate_node_name()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	# The whole letter is a button, dressed like the dashboard's menu buttons.
	var tap := Button.new()
	tap.name = "Open"
	tap.accessibility_name = _title(m)
	tap.mouse_filter = Control.MOUSE_FILTER_PASS
	BBTheme.apply_dashboard_menu_item(tap, look[0])
	tap.pressed.connect(_on_letter.bind(m))
	p.add_child(tap)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 11)
	p.add_child(pad)
	var col := _column(8)
	pad.add_child(col)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var icon := PanelContainer.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(44, 44)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.add_theme_stylebox_override("panel", UI.box(th["icon_bg"], th["icon_bg"], 0, 12, 4, 2))
	var glyph := UI.fit_label(look[1], 20, th["icon_fg"])
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_child(glyph)
	row.add_child(icon)
	var info := _column(1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UI.label("%s · %s" % [look[2], _date(int(m["when"]))], 11, UI.C_MUTED))
	info.add_child(bold(_title(m), 16, th["title"]))
	var body := str(m["body"]).strip_edges()
	if body == "" and m["kind"] == "feedback":
		body = "শিক্ষক তোমার পরীক্ষাটি দেখেছেন। আলাদা কোনো মন্তব্য লেখেননি।"
	if not is_open:
		info.add_child(UI.label(body.replace("\n", " "), 13, UI.C_MUTED, false))
	var arrow := UI.fit_label("▾" if is_open else "›", 20, th["icon_fg"])
	arrow.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(arrow)

	var chips := HFlowContainer.new()
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 4)
	if m["unread"]:
		chips.add_child(UI.chip("নতুন", UI.C_AVATAR, Color("FFF9EE")))
	if STATES.has(m["state"]):
		var s: Array = STATES[m["state"]]
		chips.add_child(UI.chip(s[0], s[1], s[2]))
	if int(m["due"]) >= 0:
		chips.add_child(UI.chip("শেষ সময় " + _date(int(m["due"])), UI.C_CARD, UI.C_MUTED))
	if m["score"] != null:
		chips.add_child(UI.chip("স্কোর %s%%" % BanglaUtils.to_bangla_digits(roundi(float(m["score"]))), UI.C_GOOD_BG, UI.C_GOOD))
	col.add_child(chips)
	chips.visible = chips.get_child_count() > 0

	if is_open:
		var paper := PanelContainer.new()
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paper.add_theme_stylebox_override("panel", UI.box(UI.C_CARD, th["border"], 1, 12, 12, 10))
		paper.add_child(UI.label(body if body != "" else "কোনো লেখা নেই।", 15, UI.C_INK))
		col.add_child(paper)
		if ContentLoader.labs_by_id.has(m["experiment_id"]):
			var go := action_btn("পরীক্ষাটি আবার করো" if m["done"] else "ল্যাবে গিয়ে কাজটি করো", "blue" if m["done"] else "peach")
			go.name = "GoToLab"
			go.pressed.connect(_go_to_lab.bind(str(m["experiment_id"])))
			col.add_child(go)
		if m["kind"] == "assignment":
			var week := action_btn("এই সপ্তাহের কাজ দেখো", "butter")
			week.name = "GoToWeek"
			week.pressed.connect(func(): get_tree().change_scene_to_file(PROGRESS_SCENE))
			col.add_child(week)
	return p


func _on_letter(m: Dictionary) -> void:
	_open_key = "" if _open_key == m["key"] else str(m["key"])
	Mail.mark_read(m)
	_render()


func _go_to_lab(experiment_id: String) -> void:
	load("res://scenes/virtual_lab/lab_screen.gd").selected_experiment_id = experiment_id
	get_tree().change_scene_to_file(LAB_SCENE)


func _title(m: Dictionary) -> String:
	if str(m["title"]).strip_edges() != "":
		return str(m["title"])
	var lab: Dictionary = ContentLoader.labs_by_id.get(m["experiment_id"], {})
	return str(lab.get("title_bn", LOOK[m["kind"]][2]))


func _column(gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", gap)
	return v


func _date(utc: int) -> String:
	if utc < 0:
		return "তারিখ নেই"
	var d := Time.get_date_dict_from_unix_time(utc + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%s %s" % [BanglaUtils.to_bangla_digits(d["day"]), MONTHS[int(d["month"]) - 1]]
