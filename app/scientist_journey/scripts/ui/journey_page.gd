extends Control
## বিজ্ঞানীর অভিযাত্রা: the page before the game. Three tabs: the map with six chapters on a path, the
## research notebook, and Jagadish's powers. A chapter opens only when the one before it is cleared.

const UI := preload("res://scripts/utilities/dash_ui.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const Saver := preload("res://scientist_journey/scripts/managers/save_manager.gd")
const GREY := preload("res://scientist_journey/resources/grey.gdshader")
const ART := "res://scientist_journey/assets/"
const DATA := "res://scientist_journey/data/"
const DASHBOARD := "res://scenes/dashboard/student_dashboard.tscn"
const PER_LEVEL := 100
const TABS := [["map", "মানচিত্র", "ui/compass.png"], ["book", "খাতা", "ui/notebook.png"], ["powers", "শক্তি", "props/energy.png"]]
## Card look by state: fill, border, badge, badge fill, badge text colour
const LOOK := {
	"cleared": [Color("DAF0D7"), Color("9ECD9A"), "জয় করেছ ✓", Color("F2FBEF"), Color("1D6B34")],
	"playing": [Color("D3EBD6"), Color("9ECD9A"), "চলছে", Color("FFF2CC"), Color("7A4B09")],
	"open": [Color("FFF2CC"), Color("EBCB75"), "পরের ধাপ", Color("FFFDF7"), Color("7A4B09")],
	"soon": [Color("FFF2CC"), Color("EBCB75"), "খুলেছে · তৈরি হচ্ছে", Color("FFFDF7"), Color("7A4B09")],
	"locked": [Color("FFF8EC"), Color("EADBC2"), "বন্ধ", Color("FFF8EC"), Color("75664F")],
}

var save_path := ""  # tests use their own file
var data := {}
var save := {}
var cleared: Array = []
var states := {}
var _body: VBoxContainer
var _scroll: ScrollContainer
var _tabs := {}
var _panel: Control


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA + "chapters/journey.json"))
	var saver := Saver.new()
	if save_path != "":
		saver.path = save_path
	save = saver.load_game()
	cleared = saver.cleared()
	saver.free()
	_work_out_states()

	var bg := ColorRect.new()
	bg.color = UI.C_PAGE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_bottom = -86
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 0)
	_scroll.add_child(outer)
	_header(outer)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	outer.add_child(_margins(_body, 14, 14))
	_tab_bar()
	show_tab("map")


## The first chapter is always open. Any other needs the one before it cleared.
func _work_out_states() -> void:
	var before := true
	for c in data["chapters"]:
		var id: String = c["id"]
		if id in cleared:
			states[id] = "cleared"
		elif not before:
			states[id] = "locked"
		elif c["scene"] == "":
			states[id] = "soon"
		elif save.get("chapter", "") == id and int(save.get("goal", 0)) > 0:
			states[id] = "playing"
		else:
			states[id] = "open"
		before = id in cleared


func _bn(n: int) -> String:
	return BanglaUtils.to_bangla_digits(n)


func _bold(text: String, size_px: int, color := UI.C_INK, wrap := true) -> Label:
	var l := UI.label(text, size_px, color) if wrap else UI.fit_label(text, size_px, color)
	l.add_theme_font_override("font", BOLD)
	return l


func _picture(path: String, size_px: Vector2, cover := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ART + path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size_px
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _make_grey(t: TextureRect) -> void:
	var m := ShaderMaterial.new()
	m.shader = GREY
	t.material = m


## A picture with rounded corners; grey when the chapter is locked.
func _rounded(path: String, size_px: Vector2, radius: int, grey := false) -> Control:
	var frame := Panel.new()
	frame.custom_minimum_size = size_px
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	frame.add_theme_stylebox_override("panel", UI.box(Color.WHITE, Color.WHITE, 0, radius, 0, 0))
	var p := _picture(path, Vector2.ZERO, true)
	frame.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if grey:
		_make_grey(p)
	return frame


func _margins(inside: Control, x: int, y: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, x)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, y)
	m.add_child(inside)
	return m


func _button(id: String, text: String, variant: String) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	BBTheme.apply_pastel_btn(b, variant)
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(0, 50)
	return b


# --- Top: world picture, title and back button ---------------------------------

func _header(parent: Node) -> void:
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 250)
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(top)
	var map := _picture("ui/map.webp", Vector2.ZERO, true)
	top.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()
	g.set_color(0, Color(UI.C_PAGE, 0.0))
	g.set_color(1, UI.C_PAGE)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	var mist := TextureRect.new()
	mist.texture = gt
	mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(mist)
	mist.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	mist.offset_top = -120
	var back := Button.new()
	back.name = "BackButton"
	back.text = "‹"
	back.accessibility_name = "ফিরে যাও"
	back.add_theme_font_size_override("font_size", 26)
	UI.plain_btn(back, UI.C_CARD, UI.C_INK)
	back.pressed.connect(go_back)
	top.add_child(back)
	back.position = Vector2(14, 40)
	back.size = Vector2(44, 44)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -4)
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(titles)
	titles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	titles.offset_left = 18
	titles.offset_top = -74
	titles.offset_bottom = -2
	for t in [[data["title_bn"], 30, Color("3B2A1E")], [data["subtitle_bn"], 14, UI.C_AVATAR_TEXT]]:
		var l := _bold(t[0], t[1], t[2])
		l.add_theme_color_override("font_outline_color", Color("FFF9EE"))
		l.add_theme_constant_override("outline_size", 8)
		titles.add_child(l)


# --- Bottom tabs -----------------------------------------------------------------

func _tab_bar() -> void:
	var bar := PanelContainer.new()
	bar.name = "TabBar"
	var sb := UI.box(UI.C_CARD, UI.C_CARD_BORDER, 2, 22, 6, 5)
	sb.shadow_color = Color(0.35, 0.27, 0.18, 0.16)
	sb.shadow_size = 8
	bar.add_theme_stylebox_override("panel", sb)
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 14
	bar.offset_right = -14
	bar.offset_top = -80
	bar.offset_bottom = -12
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	for t in TABS:
		var b := Button.new()
		b.name = "Tab_" + str(t[0])
		b.accessibility_name = t[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 54)
		b.pressed.connect(show_tab.bind(t[0]))
		row.add_child(b)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", -2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.add_child(_picture(t[2], Vector2(0, 30)))
		var l := _bold(t[1], 13)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		_tabs[t[0]] = b


func show_tab(id: String) -> void:
	for k in _tabs:
		for st in ["normal", "hover", "pressed", "focus"]:
			var c := UI.C_CARD
			if k == id:
				c = Color("D9EEFF")
			elif st == "hover" or st == "pressed":
				c = Color("FFF1DF")
			_tabs[k].add_theme_stylebox_override(st, UI.box(c, c, 0, 16, 4, 2))
	UI.clear(_body)
	_scroll.scroll_vertical = 0
	match id:
		"map":
			_gem_card()
			_path()
		"book":
			_notebook()
		"powers":
			_powers()


# --- Map tab -----------------------------------------------------------------------

func xp() -> int:
	return maxi(int(save.get("xp", 0)), int(save.get("best", {}).get("xp", 0)))


func _pieces(n: int) -> String:
	return ["", "একটি", "দুটি", "তিনটি", "চারটি", "পাঁচটি", "ছয়টি"][n] + " টুকরো"


func _gem_card() -> void:
	var card := UI.card()
	card.name = "GemCard"
	_body.add_child(card)
	var v: VBoxContainer = card.get_child(0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	row.add_child(_picture("ui/shard.png", Vector2(62, 76)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	info.add_child(_bold("অন্বেষণ মণি", 19))
	var got := cleared.size()
	var msg := "%s ফিরেছে, বাকি %s লুকিয়ে আছে।" % [_pieces(got), _pieces(6 - got)]
	if got == 0:
		msg = "ছয়টি টুকরোই লুকিয়ে আছে। প্রথমটি খোঁজো।"
	elif got == 6:
		msg = "ছয়টি টুকরোই ফিরে এসেছে!"
	info.add_child(UI.label(msg, 13, UI.C_MUTED))
	var shards := HBoxContainer.new()
	shards.name = "Shards"
	shards.add_theme_constant_override("separation", 4)
	info.add_child(shards)
	for i in 6:
		var s := _picture("ui/shard_%d.png" % (i + 1), Vector2(28, 38))
		if data["chapters"][i]["id"] not in cleared:
			_make_grey(s)
			s.modulate = Color(1, 1, 1, 0.55)
		shards.add_child(s)
	var level := 1 + floori(xp() / float(PER_LEVEL))
	var names: Array = data["levels"]
	var line := HBoxContainer.new()
	v.add_child(line)
	line.add_child(_bold("লেভেল %s · %s" % [_bn(level), names[mini(level, names.size()) - 1]], 14))
	line.add_child(_bold("XP %s/%s" % [_bn(xp() % PER_LEVEL), _bn(PER_LEVEL)], 14, UI.C_WARN, false))
	v.add_child(UI.bar(xp() % PER_LEVEL, UI.C_BAND_DEEP))
	v.add_child(UI.divider())
	v.add_child(UI.label(data["story_bn"], 13, UI.C_INK))


func _path() -> void:
	var head := HBoxContainer.new()
	_body.add_child(head)
	head.add_child(_bold("অভিযানের পথ", 19))
	var sub := _bold("শৈশব থেকে বসু বিজ্ঞান মন্দির", 12, UI.C_MUTED, false)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(sub)
	var list := VBoxContainer.new()
	list.name = "Path"
	list.add_theme_constant_override("separation", 34)
	_body.add_child(_margins(list, 0, 8))
	list.draw.connect(_draw_trail.bind(list))
	for i in data["chapters"].size():
		list.add_child(_chapter_card(i))
	list.sort_children.connect(list.queue_redraw)
	_body.add_child(UI.label(data["note_bn"], 12, UI.C_MUTED))


## Dotted trail joining the cards, drawn behind them. Green once a chapter is cleared.
func _draw_trail(list: VBoxContainer) -> void:
	for i in list.get_child_count() - 1:
		var here: Control = list.get_child(i)
		var next: Control = list.get_child(i + 1)
		var a: Control = here.get_child(0)
		var b: Control = next.get_child(0)
		var from := here.position + a.position + Vector2(a.size.x * 0.5, a.size.y - 6)
		var to := next.position + b.position + Vector2(b.size.x * 0.5, 6)
		var color := Color("7DBE74") if data["chapters"][i]["id"] in cleared else Color("E3C79A")
		for k in 7:
			var t := k / 6.0
			list.draw_circle(from.lerp(to, t) + Vector2(sin(t * PI) * (12 if i % 2 else -12), 0), 3.6, color)


func _chapter_card(i: int) -> Control:
	var c: Dictionary = data["chapters"][i]
	var state: String = states[c["id"]]
	var look: Array = LOOK[state]
	var locked := state == "locked"
	var slot := MarginContainer.new()
	slot.add_theme_constant_override("margin_left", 0 if i % 2 == 0 else 46)
	slot.add_theme_constant_override("margin_right", 46 if i % 2 == 0 else 0)
	var b := Button.new()
	b.name = "Chapter_" + str(c["id"])
	b.accessibility_name = "%s। %s" % [c["title_bn"], look[2]]
	b.custom_minimum_size = Vector2(0, 94)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	for st in ["normal", "hover", "pressed", "focus"]:
		var fill: Color = look[0]
		var sb := UI.box(fill.darkened(0.04) if st in ["hover", "pressed"] else fill, look[1], 2, 22, 10, 8)
		sb.border_width_bottom = 3 if st == "pressed" else 6
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(_on_chapter.bind(i))
	slot.add_child(b)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	var m := _margins(row, 10, 9)
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pic := _rounded("ui/%s.webp" % c["art"], Vector2(70, 70), 16, locked)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	if locked:
		pic.add_child(_lock())
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(_bold("%s. %s" % [_bn(i + 1), c["title_bn"]], 17, Color("75664F") if locked else UI.C_INK))
	text.add_child(UI.label(c["era_bn"], 12, Color("75664F") if locked else UI.C_MUTED))
	var badge := UI.chip(look[2], look[3], look[4])
	b.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = -14
	badge.offset_left = -14
	badge.offset_top = -16
	badge.offset_bottom = -16
	if state in ["open", "playing"]:  # Jagadish stands on the chapter to play next
		var ring := PanelContainer.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_theme_stylebox_override("panel", UI.box(Color("FFF2CC"), UI.C_BAND_DEEP, 2, 99, 2, 2))
		ring.add_child(_rounded("ui/jagadish_face.png", Vector2(46, 46), 23))
		b.add_child(ring)
		ring.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		ring.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		ring.grow_vertical = Control.GROW_DIRECTION_BEGIN
		ring.offset_left = 10
		ring.offset_right = 10
		ring.offset_top = 14
		ring.offset_bottom = 14
	return slot


## A small padlock, drawn.
func _lock() -> Control:
	var l := Control.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.draw.connect(func():
		var c := l.size * 0.5
		l.draw_circle(c, 18, Color(1, 0.98, 0.93, 0.9))
		l.draw_arc(c - Vector2(0, 4), 6, PI, TAU, 16, Color("8A5A16"), 3.0, true)
		l.draw_rect(Rect2(c + Vector2(-9, -4), Vector2(18, 13)), Color("EBA93B"))
		l.draw_circle(c + Vector2(0, 2), 2.2, Color("5A3A10")))
	return l


# --- Chapter panel --------------------------------------------------------------------

func _on_chapter(i: int) -> void:
	if _panel != null:
		return
	var c: Dictionary = data["chapters"][i]
	var state: String = states[c["id"]]
	_panel = Control.new()
	_panel.name = "ChapterPanel"
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil := ColorRect.new()
	veil.color = Color(0.2, 0.14, 0.08, 0.55)
	_panel.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close_panel())
	var card := UI.card()
	_panel.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_left = 14
	card.offset_right = -14
	card.offset_top = -16
	card.offset_bottom = -16
	var v: VBoxContainer = card.get_child(0)
	v.add_theme_constant_override("separation", 10)
	v.add_child(_rounded("ui/%s.webp" % c["art"], Vector2(0, 170), 16, state == "locked"))
	v.add_child(_bold("অধ্যায় %s: %s" % [_bn(i + 1), c["title_bn"]], 21))
	v.add_child(_bold(c["era_bn"], 13, UI.C_WARN))
	v.add_child(UI.label(c["goal_bn"], 15))
	var prize := HBoxContainer.new()
	prize.add_theme_constant_override("separation", 8)
	prize.add_child(_picture("ui/shard_%d.png" % (i + 1), Vector2(26, 36)))
	prize.add_child(_bold("পুরস্কার: " + str(c["shard_bn"]), 14, UI.C_GOOD))
	v.add_child(prize)
	match state:
		"locked":
			v.add_child(_bold("আগে “%s” জয় করো, তাহলে এটি খুলবে।" % data["chapters"][i - 1]["title_bn"], 14, UI.C_BAD))
		"soon":
			v.add_child(_bold("অধ্যায়টি খুলে গেছে! গল্পটি এখনো তৈরি হচ্ছে, তৈরি হলেই খেলতে পারবে।", 14, UI.C_INFO))
		_:
			var words := {"open": "অভিযান শুরু করো", "playing": "যেখানে ছিলে, সেখান থেকে চলো", "cleared": "আবার খেলো"}
			var go := _button("PlayButton", words[state], "mint")
			go.pressed.connect(func(): get_tree().change_scene_to_file(c["scene"]))
			v.add_child(go)
	var close := _button("CloseButton", "মানচিত্রে ফেরো", "peach")
	close.pressed.connect(close_panel)
	v.add_child(close)


func close_panel() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null


# --- Notebook and powers tabs ---------------------------------------------------------

func _entry(icon: String, title: String, text: String, side := "") -> void:
	var card := UI.card()
	_body.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.get_child(0).add_child(row)
	row.add_child(_picture(icon, Vector2(58, 62)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var line := HBoxContainer.new()
	v.add_child(line)
	line.add_child(_bold(title, 17))
	if side != "":
		line.add_child(UI.chip(side, Color("D9EEFF"), UI.C_INFO))
	v.add_child(UI.label(text, 14, UI.C_MUTED))


func _notebook() -> void:
	_body.add_child(_bold("জগদীশের গবেষণার খাতা", 19))
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA + "discoveries/discoveries.json"))
	var found: Array = save.get("best", {}).get("found", save.get("found", []))
	_body.add_child(UI.label("%sটির মধ্যে %sটি আবিষ্কার লেখা হয়েছে" % [_bn(all.size()), _bn(found.size())], 13, UI.C_MUTED))
	for id in all:
		if id in found:
			_entry("props/%s.png" % all[id]["icon"], all[id]["title_bn"], all[id]["text_bn"])
	if found.is_empty():
		_entry("ui/lens.png", "খাতা এখনো ফাঁকা", "অভিযানে গিয়ে লেন্স দিয়ে লুকানো সূত্র খোঁজো। যা পাবে, এখানে লেখা থাকবে।")


func _powers() -> void:
	_body.add_child(_bold("জগদীশের শক্তি", 19))
	for p in data["powers"]:
		_entry(p["icon"], p["name_bn"], p["text_bn"], "কীবোর্ড: " + str(p["key"]))
	if int(save.get("items", {}).get("toolkit", 0)) > 0:
		_entry("props/toolkit.png", "উদ্ভাবকের বাক্স", "রশ্মি আরও জোরালো হয়।", "পেয়েছ")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	if _panel != null:
		close_panel()
	else:
		get_tree().change_scene_to_file(DASHBOARD)
