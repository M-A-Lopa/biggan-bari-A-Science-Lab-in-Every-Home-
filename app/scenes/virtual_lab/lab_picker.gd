extends ScrollContainer
## Virtual Lab home (ল্যাবের লঙ্কাকাণ্ড): classroom header with the logo, the teacher's
## open assignment, and the experiment cards. lab_screen.gd runs the chosen experiment.

signal experiment_selected(experiment_id: String)
signal back_requested
signal bot_requested

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const Analytics := preload("res://scripts/progress/student_analytics.gd")
const BONDHU_FLOAT := preload("res://scenes/components/bondhu_bot_float.tscn")

const BOLD_FONT := preload("res://assets/fonts/HindSiliguri-Bold.ttf")

const CARD_SHADOW := Color(0.349, 0.294, 0.239, 0.10)

## The three pilot experiments. The other labs in the content are deferred, so they only
## appear (under "আরও পরীক্ষা") when a teacher has assigned one.
const FEATURED := [
	{
		"id": "PHY_CH01_L01",
		"number": "পরীক্ষা ১:",
		"title": "স্লাইড ক্যালিপার্স",
		"note": "(মাত্রা ও আয়তন)",
		"image": preload("res://assets/illustrations/virtual_lab/exp_calipers.jpg"),
	},
	{
		"id": "PHY_CH02_L01",
		"number": "পরীক্ষা ২:",
		"title": "হেলানো তলে ঘূর্ণীয়মান বস্তু",
		"note": "",
		"image": preload("res://assets/illustrations/virtual_lab/exp_inclined_plane.jpg"),
	},
	{
		"id": "PHY_CH04_L01",
		"number": "পরীক্ষা ৪:",
		"title": "শারীরিক ক্ষমতা ও কাজ",
		"note": "",
		"image": preload("res://assets/illustrations/virtual_lab/exp_power.jpg"),
	},
]

@onready var _main: VBoxContainer = %Main
@onready var _back_btn: Button = %BackBtn


func _ready() -> void:
	_back_btn.pressed.connect(func(): back_requested.emit())
	_back_btn.add_theme_font_size_override("font_size", 15)
	_back_btn.add_theme_font_override("font", BOLD_FONT)
	UI.plain_btn(_back_btn, BBTheme.BG_CARD, BBTheme.TEXT_PRIMARY, Color("E8C592"))

	var ribbon: PanelContainer = %Ribbon
	ribbon.add_theme_stylebox_override("panel", _panel_box(BBTheme.BG_CARD, Color("E8C592"), 18, 16, 4))
	var ribbon_lbl: Label = ribbon.get_child(0)
	ribbon_lbl.add_theme_font_size_override("font_size", 15)
	ribbon_lbl.add_theme_font_override("font", BOLD_FONT)
	ribbon_lbl.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)


func refresh() -> void:
	UI.clear(_main)
	scroll_vertical = 0
	var assignments := _open_assignments()
	if not assignments.is_empty():
		_main.add_child(_build_assignment_banner(str(assignments[0].get("title_bn", ""))))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_main.add_child(grid)
	var featured_ids: Array = []
	for item in FEATURED:
		featured_ids.append(item["id"])
		if ContentLoader.labs_by_id.has(item["id"]):
			grid.add_child(_build_experiment_card(item))
	grid.add_child(_build_bot_slot())

	var assigned_ids: Array = assignments.map(func(a): return str(a.get("experiment_id", "")))
	var others: Array = ContentLoader.labs.filter(func(lab):
		var id := str(lab.get("experiment_id", ""))
		return id in assigned_ids and not (id in featured_ids))
	if not others.is_empty():
		_main.add_child(_bold(UI.label("আরও পরীক্ষা", 16, BBTheme.TEXT_PRIMARY)))
		for lab in others:
			_main.add_child(_build_other_row(lab))
	_main.add_child(_build_workflow_bar())


## Assignments not handed in yet that point at a lab this app has.
func _open_assignments() -> Array:
	var open: Array = []
	SupabaseClient.load_cached_inbox()
	for row in SupabaseClient.cached_assignments:
		if not (row is Dictionary) or str(row.get("status", "assigned")) in Analytics.DONE_STATUSES:
			continue
		var a: Variant = row.get("assignments", {})
		if a is Dictionary and ContentLoader.labs_by_id.has(str(a.get("experiment_id", ""))):
			open.append(a)
	return open


func _build_assignment_banner(title: String) -> PanelContainer:
	var banner := PanelContainer.new()
	banner.name = "AssignmentBanner"
	banner.add_theme_stylebox_override("panel", _panel_box(BBTheme.BG_CARD, _soft_border(), 18, 12, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	banner.add_child(row)

	var bell := PanelContainer.new()
	bell.custom_minimum_size = Vector2(38, 38)
	bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bell.add_theme_stylebox_override("panel", UI.box(BBTheme.PASTEL_APRICOT, BBTheme.PASTEL_APRICOT, 0, 12, 4, 2))
	var bell_lbl := _centered("🔔", 18, BBTheme.TEXT_PRIMARY, false)
	bell.add_child(bell_lbl)
	row.add_child(bell)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -4)
	col.add_child(UI.label("শিক্ষকের অ্যাসাইনমেন্ট:", 12, BBTheme.TEXT_SECONDARY))
	col.add_child(_bold(UI.label(title, 16, BBTheme.TEXT_PRIMARY)))
	row.add_child(col)

	var tag := PanelContainer.new()
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.add_theme_stylebox_override("panel", UI.box(BBTheme.PASTEL_APRICOT, BBTheme.PASTEL_APRICOT, 0, 14, 9, 3))
	tag.add_child(_bold(UI.fit_label("ব্যক্তিগত ল্যাব কাজ", 12, BBTheme.TEXT_PRIMARY)))
	row.add_child(tag)

	var close := Button.new()
	close.text = "×"
	close.flat = true
	close.custom_minimum_size = Vector2(32, 40)
	close.add_theme_font_size_override("font_size", 22)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		close.add_theme_color_override(c, BBTheme.TEXT_SECONDARY)
	close.pressed.connect(banner.hide)
	row.add_child(close)
	return banner


func _build_experiment_card(item: Dictionary) -> PanelContainer:
	var exp_id: String = item["id"]
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _panel_box(BBTheme.BG_CARD, BBTheme.PASTEL_BLUE, 18, 10, 11)
	sb.border_width_top = 4
	card.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	card.add_child(col)
	col.add_child(_bold(_centered(item["number"], 17, BBTheme.TEXT_PRIMARY)))
	col.add_child(_centered(item["title"], 14, BBTheme.TEXT_SECONDARY))
	if item["note"] != "":
		col.add_child(_centered(item["note"], 13, BBTheme.TEXT_SECONDARY))

	var img := TextureRect.new()
	img.texture = item["image"]
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(0, 112)
	img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(img)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	col.add_child(_open_button(exp_id))
	return card


func _build_other_row(lab: Dictionary) -> PanelContainer:
	var row_card := PanelContainer.new()
	row_card.add_theme_stylebox_override("panel", _panel_box(BBTheme.BG_CARD, BBTheme.PASTEL_BLUE, 18, 12, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	row_card.add_child(col)
	col.add_child(UI.label(str(lab.get("experiment_title_bn", "")), 15, BBTheme.TEXT_PRIMARY))
	col.add_child(_open_button(str(lab.get("experiment_id", ""))))
	return row_card


func _open_button(exp_id: String) -> Button:
	var prog: Dictionary = LocalDB.get_experiment_progress(exp_id)
	var btn := Button.new()
	btn.name = "Open_" + exp_id
	var bg := BBTheme.PASTEL_BUTTER
	if exp_id in ContentLoader.LABS_COMING_LATER:
		btn.text = "শীঘ্রই আসছে"
		bg = BBTheme.PASTEL_BLUE
	elif prog.is_empty():
		btn.text = "প্রস্তুত - প্রবেশ করো"
	elif bool(prog.get("completed", false)):
		btn.text = "সম্পন্ন - আবার দেখো"
		bg = BBTheme.PASTEL_MINT
	else:
		btn.text = "চলতি পরীক্ষা - শুরু করো"
		bg = BBTheme.PASTEL_PEACH
	btn.custom_minimum_size = Vector2(0, 44)
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_font_override("font", BOLD_FONT)
	for state in ["normal", "hover", "pressed", "focus"]:
		var fill := bg.darkened(0.08) if state == "pressed" else bg
		var sb := UI.box(fill, _soft_border(), 1, 12, 4, 4)
		sb.border_width_bottom = 2
		btn.add_theme_stylebox_override(state, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(c, BBTheme.TEXT_PRIMARY)
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	btn.pressed.connect(func(): experiment_selected.emit(exp_id))
	return btn


## Empty grid cell that Bondhu Bot floats above.
func _build_bot_slot() -> Control:
	var slot := Control.new()
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bot := BONDHU_FLOAT.instantiate()
	bot.messages = PackedStringArray(["পরীক্ষা বেছে নাও,\nহিসাব করো নিজেই!", "কিছু বুঝতে চাও?\nআমাকে জিজ্ঞেস করো!"])
	bot.tapped.connect(func(): bot_requested.emit())
	slot.custom_minimum_size = bot.custom_minimum_size
	slot.add_child(bot)
	bot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return slot


func _build_workflow_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _panel_box(BBTheme.BG_SECONDARY, _soft_border(), 22, 12, 7))
	bar.add_child(_centered("উদ্দেশ্য → যন্ত্রপাতি ও নির্দেশিকা → সিমুলেশন → পর্যবেক্ষণ ছক → ফলাফল → কুইজ", 13, BBTheme.TEXT_SECONDARY))
	return bar


func _centered(text: String, font_size: int, color: Color, wrap: bool = true) -> Label:
	var l := UI.label(text, font_size, color, true) if wrap else UI.fit_label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _bold(l: Label) -> Label:
	l.add_theme_font_override("font", BOLD_FONT)
	return l


func _soft_border() -> Color:
	return Color(BBTheme.TEXT_PRIMARY, 0.14)


func _panel_box(bg: Color, border: Color, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := UI.box(bg, border, 1, radius, pad_x, pad_y)
	sb.shadow_color = CARD_SHADOW
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	return sb
