extends Control
## পারলে ঠেকাও! home: one card per chapter. An open card starts that chapter's mission.
## Locks come from chapter_progress.unlocked, which passing a chapter's ফলাফল যাচাই sets.

const AppRouter := preload("res://scripts/utilities/app_router.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const MissionScreen := preload("res://scenes/chapter_missions/mission_screen.gd")
const MISSION_SCENE := "res://scenes/chapter_missions/mission_screen.tscn"
const StoryScreen := preload("res://scenes/chapter_missions/tea_stall_story.gd")
const Folafol := preload("res://scenes/chapter_missions/folafol_screen.gd")
const FOLAFOL_SCENE := "res://scenes/chapter_missions/folafol_screen.tscn"
const STORY_SCENE := "res://scenes/chapter_missions/tea_stall_story.tscn"
## Chapters whose story Bondhu Bot tells at the tea stall. The others open on the older story page.
const STORY_CHAPTERS := ["PHY_CH01", "PHY_CH02"]
const BONDHU_CHAT := preload("res://scenes/bondhu_bot/bondhu_chat.tscn")
const BOT := preload("res://assets/illustrations/bondhu_bot/bondhu_bot.png")
const BOLD_FONT := preload("res://assets/fonts/HindSiliguri-Bold.ttf")

const CREAM := Color("FFFAEC")
const SHADOW := Color(0.349, 0.294, 0.239, 0.22)

const CHAPTERS := [
	{
		"id": "PHY_CH01", "title": "পরিমাপ",
		"bg": Color("E6F0CB"), "ink": Color("1D4A26"), "lock": Color("6C8A63"),
		"art": preload("res://assets/illustrations/parle_thekao/card_ch1.webp"),
		"leaf": preload("res://assets/illustrations/parle_thekao/leaf_ch1.webp"),
	},
	{
		"id": "PHY_CH02", "title": "গতি",
		"bg": Color("DDE8EC"), "ink": Color("1B3554"), "lock": Color("6F89A5"),
		"art": preload("res://assets/illustrations/parle_thekao/card_ch2.webp"),
		"leaf": preload("res://assets/illustrations/parle_thekao/leaf_ch2.webp"),
	},
	{
		"id": "PHY_CH03", "title": "বল",
		"bg": Color("FDDAC6"), "ink": Color("6B1A12"), "lock": Color("9A6A5F"),
		"art": preload("res://assets/illustrations/parle_thekao/card_ch3.webp"),
		"leaf": preload("res://assets/illustrations/parle_thekao/leaf_ch3.webp"),
	},
	{
		"id": "PHY_CH04", "title": "কাজ, ক্ষমতা ও শক্তি",
		"bg": Color("FDEBB8"), "ink": Color("55380A"), "lock": Color("8C7A33"),
		"art": preload("res://assets/illustrations/parle_thekao/card_ch4.webp"),
		"leaf": preload("res://assets/illustrations/parle_thekao/leaf_ch4.webp"),
	},
]

@onready var _cards: VBoxContainer = %Cards
@onready var _back_btn: Button = %BackBtn


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	%Ribbon.add_theme_stylebox_override("panel", _shadowed(UI.box(CREAM, Color("E3BE8C"), 2, 20, 20, 0)))
	for state in ["normal", "hover", "pressed", "focus"]:
		var fill := CREAM.darkened(0.08) if state == "pressed" else CREAM
		_back_btn.add_theme_stylebox_override(state, _shadowed(UI.box(fill, Color("E3C9A0"), 1, 22, 0, 0)))
	_back_btn.draw.connect(func(): _draw_arrow(_back_btn, _back_btn.size * 0.5, -9.0, Color("1F3A5F"), 3.0))
	_back_btn.pressed.connect(_on_back_pressed)
	%BondhuBot.tapped.connect(_open_bondhu_chat)
	refresh()


func refresh() -> void:
	UI.clear(_cards)
	for item in CHAPTERS:
		_cards.add_child(_build_card(item, LocalDB.get_chapter_progress(item["id"])))


func _build_card(item: Dictionary, progress: Dictionary) -> PanelContainer:
	var unlocked := int(progress.get("unlocked", 0)) == 1
	var passed := int(progress.get("folafol_passed", 0)) == 1
	var ink: Color = item["ink"]

	var card := PanelContainer.new()
	card.name = "Card_" + str(item["id"])
	card.custom_minimum_size = Vector2(0, 134)
	card.add_theme_stylebox_override("panel", _shadowed(UI.box(item["bg"], CREAM, 3, 18, 3, 3)))

	var decor := Control.new()
	decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(decor)
	var leaf := _picture(item["leaf"])
	leaf.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	leaf.offset_left = -38.0
	leaf.offset_top = -34.0
	leaf.offset_right = -6.0
	leaf.offset_bottom = -5.0
	leaf.visible = unlocked  # the lock text needs this corner
	decor.add_child(leaf)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	card.add_child(row)
	var art := _picture(item["art"])
	art.custom_minimum_size = Vector2(112, 0)
	row.add_child(art)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 2)
	pad.add_theme_constant_override("margin_bottom", 6)
	row.add_child(pad)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	pad.add_child(col)

	var title := UI.label(item["title"], 19 if str(item["title"]).length() < 12 else 16, ink)
	title.add_theme_font_override("font", BOLD_FONT)
	col.add_child(title)
	var mission := str(ContentLoader.get_chapter_meta(item["id"]).get("mission_title_bn", ""))
	var subtitle := UI.label(mission, 13, ink)
	subtitle.add_theme_constant_override("line_spacing", -7)
	col.add_child(subtitle)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 3)
	col.add_child(gap)
	if unlocked:
		col.add_child(_start_button(item["id"], passed, _exam_is_next(progress)))
	else:
		col.add_child(_lock_row(item["lock"], ink))

	if passed:
		var tick := Control.new()
		tick.name = "Tick"
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.draw.connect(func(): _draw_tick(tick))
		card.add_child(tick)
	return card


## Every scene is clear but ফলাফল যাচাই is not passed yet.
func _exam_is_next(progress: Dictionary) -> bool:
	return int(progress.get("mission_completed", 0)) == 1 and int(progress.get("folafol_passed", 0)) == 0


func _start_button(chapter_id: String, passed: bool, exam_next: bool) -> Button:
	var btn := Button.new()
	btn.name = "Start_" + chapter_id
	var later := chapter_id in ContentLoader.COMING_LATER
	btn.text = "শীঘ্রই আসছে" if later else ("আবার খেলো" if passed else ("ফলাফল যাচাই" if exam_next else "শুরু করো"))
	btn.custom_minimum_size = Vector2(124, 40)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.add_theme_font_override("font", BOLD_FONT)
	btn.add_theme_font_size_override("font_size", 15)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(c, Color.WHITE)
	for state in ["normal", "hover", "pressed", "focus"]:
		var fill := Color("2F6B27") if state == "pressed" else Color("3F8636")
		var sb := UI.box(fill, CREAM, 2, 14, 12, 2)
		sb.content_margin_right = 32.0
		btn.add_theme_stylebox_override(state, _shadowed(sb))
	btn.draw.connect(func(): _draw_arrow(btn, Vector2(btn.size.x - 21.0, btn.size.y * 0.5), 6.0, Color.WHITE, 2.0))
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	if later:
		btn.pressed.connect(_show_coming_later.bind(chapter_id))
	else:
		btn.pressed.connect(_open_exam.bind(chapter_id) if exam_next else _open_chapter.bind(chapter_id))
	return btn


func _lock_row(color: Color, ink: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Locked"
	row.add_theme_constant_override("separation", 6)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(30, 30)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func(): _draw_lock(icon, color))
	row.add_child(icon)
	var text := UI.fit_label("আগের অধ্যায় শেষ করো", 12, Color(ink, 0.85))
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	return row


## The student has reached a chapter that is not made yet.
func _show_coming_later(chapter_id: String) -> void:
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
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(310, 0)
	card.add_theme_stylebox_override("panel", _shadowed(UI.box(CREAM, Color("E3BE8C"), 2, 24, 20, 18)))
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var bot := _picture(BOT)
	bot.custom_minimum_size = Vector2(0, 130)
	bot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	col.add_child(bot)
	var meta: Dictionary = ContentLoader.get_chapter_meta(chapter_id)
	for line in [
		["অধ্যায় %s · %s" % [str(meta.get("chapter_number_bn", "")), str(meta.get("title_bn", ""))], 20],
		["এই অধ্যায়ের মিশন ভবিষ্যতে যোগ করা হবে! ততদিন আগের মিশনগুলো আবার খেলতে পারো। 💙", 16],
	]:
		var text := UI.label(line[0], line[1], BBTheme.TEXT_PRIMARY)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_font_override("font", BOLD_FONT)
		text.add_theme_constant_override("line_spacing", -2)
		col.add_child(text)
	var ok := Button.new()
	ok.name = "Ok"
	ok.text = "ঠিক আছে"
	ok.custom_minimum_size = Vector2(0, 46)
	ok.add_theme_font_override("font", BOLD_FONT)
	ok.add_theme_font_size_override("font_size", 17)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		ok.add_theme_color_override(c, Color.WHITE)
	for state in ["normal", "hover", "pressed", "focus"]:
		ok.add_theme_stylebox_override(state, UI.box(Color("2F6B27") if state == "pressed" else Color("3F8636"), CREAM, 0, 16, 12, 2))
	ok.pressed.connect(shade.queue_free)
	col.add_child(ok)


func _open_exam(chapter_id: String) -> void:
	Folafol.selected_chapter_id = chapter_id
	get_tree().change_scene_to_file(FOLAFOL_SCENE)


func _open_chapter(chapter_id: String) -> void:
	if chapter_id in STORY_CHAPTERS:
		StoryScreen.selected_chapter_id = chapter_id
		get_tree().change_scene_to_file(STORY_SCENE)
		return
	MissionScreen.selected_chapter_id = chapter_id
	get_tree().change_scene_to_file(MISSION_SCENE)


## A new chat every time, so it always starts with the greeting.
func _open_bondhu_chat() -> void:
	if has_node("BondhuChat"):
		return
	var chat := BONDHU_CHAT.instantiate()
	add_child(chat)
	chat.closed.connect(chat.queue_free)


func _on_back_pressed() -> void:
	var target := AppRouter.current_dashboard()
	get_tree().change_scene_to_file(target if target != "" else AppRouter.STUDENT_DASHBOARD)


func _picture(texture: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = texture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


func _shadowed(sb: StyleBoxFlat) -> StyleBoxFlat:
	sb.shadow_color = SHADOW
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb


## Arrow along x: positive half_length points right, negative points left.
func _draw_arrow(on: Control, center: Vector2, half_length: float, color: Color, width: float) -> void:
	var tip := center + Vector2(half_length, 0)
	var wing := half_length * 0.75
	on.draw_line(center - Vector2(half_length, 0), tip, color, width, true)
	on.draw_polyline(PackedVector2Array([tip + Vector2(-wing, -absf(wing)), tip, tip + Vector2(-wing, absf(wing))]), color, width, true)


func _draw_lock(on: Control, color: Color) -> void:
	var c := on.size * 0.5
	on.draw_circle(c, 15.0, color, true, -1.0, true)
	on.draw_arc(c + Vector2(0, -2), 4.0, PI, TAU, 16, Color.WHITE, 2.0, true)
	on.draw_rect(Rect2(c + Vector2(-6, -2), Vector2(12, 9)), Color.WHITE)
	on.draw_circle(c + Vector2(0, 2.5), 1.6, color, true, -1.0, true)


func _draw_tick(on: Control) -> void:
	var c := Vector2(on.size.x - 17.0, 17.0)
	on.draw_circle(c, 12.0, Color("3F8636"), true, -1.0, true)
	on.draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 4), c + Vector2(5.5, -4)]), Color.WHITE, 2.5, true)
