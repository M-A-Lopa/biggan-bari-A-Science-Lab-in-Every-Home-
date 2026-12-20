extends Control
## A chapter's mission as full illustrated scenes. Each scene: Bondhu Bot tells its story, then
## its questions follow one at a time. A question must be answered correctly to go on. Every
## mistake brings the next hint for that kind of mistake; a mistake after the last hint
## means revision, and the scene starts over. The next scene opens only when this one is clear,
## and ফলাফল যাচাই opens after the last. All questions and answers come from the dataset.

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const ChatUI := preload("res://scripts/utilities/chat_ui.gd")
const AnswerChecker := preload("res://scripts/mission/answer_checker.gd")
const HintEngine := preload("res://scripts/mission/hint_engine.gd")
const HintLadder := preload("res://scripts/mission/hint_ladder.gd")
const Story := preload("res://scenes/chapter_missions/tea_stall_story.gd")
const MissionAid := preload("res://scenes/chapter_missions/mission_aid.gd")
const WhyBox := preload("res://scenes/components/why_box.gd")
const BONDHU_CHAT := preload("res://scenes/bondhu_bot/bondhu_chat.tscn")
const Folafol := preload("res://scenes/chapter_missions/folafol_screen.gd")
const FOLAFOL_SCENE := "res://scenes/chapter_missions/folafol_screen.tscn"
const CHAPTER_SELECT_SCENE := "res://scenes/chapter_missions/parle_thekao_screen.tscn"

const REVISION_MESSAGE := "বন্ধু, মনে হচ্ছে এই মিশনের জন্য একটু রিভিশন দরকার! চলো, আগের বিষয়গুলো ঝালিয়ে নিই। আমি আছি তোমার সাথে! 💙"
const HINTS := 3

## Picture of each scene. story_x: left edge while the story is told. feet: where Bondhu Bot
## stands, in pixels of the 390-wide picture.
const PICTURES := {
	"PHY_CH01_SC01": {"art": preload("res://assets/illustrations/mission_ch1/sc1.webp"), "story_x": -40.0, "feet": 568.0},
	"PHY_CH01_SC02": {"art": preload("res://assets/illustrations/mission_ch1/sc2.webp"), "story_x": 0.0, "feet": 460.0},
	"PHY_CH01_SC03": {"art": preload("res://assets/illustrations/mission_ch1/sc3.webp"), "story_x": -62.0, "feet": 505.0},
	"PHY_CH01_SC04": {"art": preload("res://assets/illustrations/mission_ch1/sc4.webp"), "story_x": -78.0, "feet": 549.0},
	"PHY_CH02_SC01": {"art": preload("res://assets/illustrations/mission_ch2/sc1.webp"), "story_x": 0.0, "feet": 548.0},
	"PHY_CH02_SC02": {"art": preload("res://assets/illustrations/mission_ch2/sc2.webp"), "story_x": 0.0, "feet": 535.0},
	"PHY_CH02_SC03": {"art": preload("res://assets/illustrations/mission_ch2/sc3.webp"), "story_x": -50.0, "feet": 496.0},
	"PHY_CH02_SC04": {"art": preload("res://assets/illustrations/mission_ch2/sc4.webp"), "story_x": -78.0, "feet": 555.0},
	"PHY_CH02_SC05": {"art": preload("res://assets/illustrations/mission_ch2/sc5.webp"), "story_x": -40.0, "feet": 520.0},
}
## Questions with something to try by hand (mission_aid.gd).
const AIDS := {
	"PHY_CH01_CH001": "spans", "PHY_CH01_CH004": "vernier_count", "PHY_CH01_CH005": "vernier_read",
	"PHY_CH01_CH007": "dial", "PHY_CH01_CH008": "screw_read", "PHY_CH01_CH010": "field", "PHY_CH01_CH011": "field_area",
	"PHY_CH02_CH001": "km_steps", "PHY_CH02_CH005": "speed_up", "PHY_CH02_CH006": "school_path", "PHY_CH02_CH007": "school_path",
	"PHY_CH02_CH008": "school_return", "PHY_CH02_CH010": "bridge_race", "PHY_CH02_CH013": "mango", "PHY_CH02_CH014": "ball_up",
}
const REPLIES := ["আচ্ছা! তারপর?", "বুঝেছি, বলো!", "দারুণ! এরপর?"]
const UNIT_GROUPS := [["mm", "cm", "m", "km"], ["g", "kg"], ["s", "min", "h"]]

const STORY_SHEET := 150.0
const QUESTION_SHEET := 462.0
const STORY_ZOOM := 1.2
const PICTURE := Vector2(390, 585)
const GREEN := Color("3F8636")

static var selected_chapter_id := "PHY_CH01"

var chapter_id := ""
var scenes: Array = []
var scene_index := 0
var question_index := 0
## story, question, solved, revision, scene_clear
var state := "story"
var questions: Array = []
var wrong_count := 0
var missed: Array = []
var total_attempts := 0
var total_wrong := 0
var solved := 0
var selected_option := -1
var number_text := ""
var unit_text := ""

var _beats: PackedStringArray = []
var _beat := 0
var _option_buttons: Array[Button] = []
var _unit_buttons: Array[Button] = []
var _number_label: Label
var _picture_tween: Tween
var _why := WhyBox.new()
var _ask_bot := Button.new()
var _hint_line := ""
var _ladder: HintLadder
var _sheet_height := STORY_SHEET
var _keyboard := 0.0

@onready var _picture: TextureRect = %Picture
@onready var _bubble = %Bubble
@onready var _sheet: PanelContainer = %Sheet
@onready var _progress: Label = %Progress
@onready var _scroll: ScrollContainer = %Scroll
@onready var _body: VBoxContainer = %Body
@onready var _action: Button = %Action


## True when every scene of the chapter has its own picture.
static func has_pictures(for_chapter: String) -> bool:
	var list: Array = ContentLoader.get_scenes_for_chapter(for_chapter)
	return not list.is_empty() and list.all(func(sc): return PICTURES.has(str(sc.get("scene_id", ""))))


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	theme.default_font = ChatUI.REGULAR_FONT
	_style()
	%BackBtn.pressed.connect(func(): get_tree().change_scene_to_file(CHAPTER_SELECT_SCENE))
	%SceneTap.pressed.connect(func(): _bubble.hurry())
	_action.pressed.connect(_on_action)
	_bubble.finished.connect(_refresh_action)
	_action.add_sibling(_why)
	_why.get_parent().move_child(_why, _action.get_index())
	_why.replied.connect(_on_why_replied)
	_add_ask_button()
	chapter_id = selected_chapter_id
	scenes = ContentLoader.get_scenes_for_chapter(chapter_id)
	LocalDB.update_chapter_progress(chapter_id, {"mission_started": 1})
	_start_scene(first_open_scene())


## Where the student left off; the start again once every scene is clear.
func first_open_scene() -> int:
	var clear := {}
	for row in LocalDB.get_all_mission_progress():
		if int(row.get("completed", 0)) == 1:
			clear[str(row.get("scene_id", ""))] = true
	for i in scenes.size():
		if not clear.has(str(scenes[i]["scene_id"])):
			return i
	return 0


func _start_scene(index: int) -> void:
	scene_index = index
	var sc: Dictionary = scenes[index]
	questions = ContentLoader.get_challenges_for_scene(str(sc["scene_id"]))
	question_index = 0
	missed.clear()
	_picture.texture = PICTURES[str(sc["scene_id"])]["art"]
	_set_title("দৃশ্য %s/%s · %s" % [_bn(index + 1), _bn(scenes.size()), _scene_title(sc)])
	_beats = Story.story_beats("", str(sc.get("storyline_bn", "")))
	_tell_story(0)


## The dataset marks entry and exit scenes in their names; students don't need that label.
func _scene_title(sc: Dictionary) -> String:
	return str(sc.get("scene_name_bn", "")).trim_prefix("প্রবেশ দৃশ্য: ").trim_prefix("শেষ দৃশ্য: ")


## One line, in the biggest size that fits the chip.
func _set_title(text: String) -> void:
	var room := size.x - 62.0 - 12.0 - 26.0
	var font_size := 15
	while font_size > 11 and ChatUI.BOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	%Title.text = text
	%Title.clip_text = true
	%Title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	%Title.add_theme_font_size_override("font_size", font_size)


func _tell_story(index: int) -> void:
	state = "story"
	_beat = index
	_why.close()
	UI.clear(_body)
	_set_sheet(STORY_SHEET, index > 0)
	_progress.text = str(ContentLoader.get_chapter_meta(chapter_id).get("mission_title_bn", ""))
	_say(_beats[index])


func _open_question(index: int) -> void:
	state = "question"
	question_index = index
	wrong_count = 0
	_ladder = HintLadder.new(_question())
	_why.close()
	selected_option = -1
	number_text = ""
	unit_text = ""
	_set_sheet(QUESTION_SHEET)
	_build_question()
	_say(str(_question().get("instruction_bn", "")))


func _question() -> Dictionary:
	return questions[question_index]


func _say(text: String, ink: Color = BBTheme.TEXT_PRIMARY) -> void:
	_bubble.say(text, ink)
	_refresh_action()


func _refresh_action() -> void:
	var telling: bool = _bubble.phase != "done"
	_ask_bot.visible = state in ["question", "solved", "revision"]
	match state:
		"story":
			var last := _beat >= _beats.size() - 1
			_set_action("চলো, শুরু করি!" if last else REPLIES[_beat % REPLIES.size()], "green" if last else "blue", telling)
		"question":
			_set_action("উত্তর যাচাই করো", "green", not _has_answer())
		"solved":
			_set_action("পরের প্রশ্ন  ➜" if question_index + 1 < questions.size() else "দৃশ্য শেষ করো  ➜", "green", telling)
		"revision":
			_set_action("ঝালিয়ে নিয়েছি, আবার চেষ্টা করি", "blue", telling)
		"scene_clear":
			_set_action("পরের দৃশ্যে চলো  ➜" if scene_index + 1 < scenes.size() else "ফলাফল যাচাই শুরু করো  ➜", "green", telling)


func _on_action() -> void:
	match state:
		"story":
			if _beat + 1 < _beats.size():
				_tell_story(_beat + 1)
			else:
				_open_question(0)
		"question":
			submit()
		"solved":
			if question_index + 1 < questions.size():
				_open_question(question_index + 1)
			else:
				_clear_scene()
		"revision":
			missed.clear()
			_open_question(0)
		"scene_clear":
			if scene_index + 1 < scenes.size():
				_start_scene(scene_index + 1)
			else:
				Folafol.selected_chapter_id = chapter_id
				get_tree().change_scene_to_file(FOLAFOL_SCENE)


# --- Answering ---

func _has_answer() -> bool:
	if not _option_buttons.is_empty():
		return selected_option >= 0
	return number_text.is_valid_float() and unit_text != ""


func submit() -> Dictionary:
	if state != "question" or not _has_answer():
		return {}
	var ch := _question()
	var ch_id := str(ch["challenge_id"])
	var check := AnswerChecker.check_challenge_answer(ch, ContentLoader.get_verification_for(ch_id), number_text, selected_option, unit_text)
	var correct := bool(check["is_correct"])
	var category := str(check["error_category"])
	var misconception := str(check["misconception_id"])
	total_attempts += 1
	if not correct:
		total_wrong += 1
		wrong_count += 1
		if ch_id not in missed:
			missed.append(ch_id)
	var concepts: Array = ch.get("concept_ids", [])
	# LocalDB also writes a wrong attempt to the Error Notebook (ভুলের ঝুলি).
	LocalDB.record_attempt({
		"source_type": "mission",
		"activity_id": ch_id,
		"chapter_id": chapter_id,
		"concept_id": str(concepts[0]) if not concepts.is_empty() else "",
		"submitted_answer": str(check["submitted_answer"]),
		"normalized_value": str(check["normalized_value"]),
		"submitted_unit": str(check["submitted_unit"]),
		"accepted_answer": str(check["accepted_answer"]),
		"is_correct": correct,
		"error_category": category,
		"misconception_id": misconception,
		"hints_used": mini(wrong_count, HINTS),
		"explanation_bn": str(check["feedback_bn"]),
	})
	_mark_answer(correct)
	if correct:
		solved += 1
		state = "solved"
		LocalDB.upsert_mission_scene_progress(str(scenes[scene_index]["scene_id"]), chapter_id, false, question_index + 1, questions.size())
		_lock_answers()
		_why.open(ch_id, chapter_id, true)
		_say(str(check["feedback_bn"]), UI.C_GOOD)
	elif wrong_count > HINTS:
		_open_revision()
	else:
		_set_hint(_ladder.after_wrong(str(check.get("common_wrong", "")), wrong_count))
		_why.open(ch_id, chapter_id, false)
		_say(str(check["feedback_bn"]) + _hint_line, UI.C_BAD)
	return check


## Bondhu Bot on the student's reason. While the question is still open, the hint stays too.
func _on_why_replied(text: String, label: String) -> void:
	if state == "question":
		# The reason can show which misconception it is: then the hint changes to that one.
		var better := _ladder.after_reason(_why.misconception_id, wrong_count)
		if better != "":
			_set_hint(better)
		_say(text + _hint_line)
	elif state == "solved":
		_say(text, UI.C_GOOD if label == "sound" else BBTheme.TEXT_PRIMARY)


## A reminder of an earlier mistake, when there is one, comes as a first line of its own.
func _set_hint(hint: String) -> void:
	var lines := hint.rsplit("\n", true, 1)
	var note := "\n" + lines[0] if lines.size() > 1 else ""
	_hint_line = "%s\n💡 ইঙ্গিত %s: %s" % [note, _bn(wrong_count), lines[-1]]


func _clear_scene() -> void:
	state = "scene_clear"
	_why.close()
	LocalDB.upsert_mission_scene_progress(str(scenes[scene_index]["scene_id"]), chapter_id, true, questions.size(), questions.size())
	LocalDB.update_chapter_progress(chapter_id, {"mission_started": 1, "current_scene_order": mini(scene_index + 2, scenes.size())})
	UI.clear(_body)
	_set_sheet(STORY_SHEET)
	_progress.text = "দৃশ্য %s/%s সম্পন্ন ✓" % [_bn(scene_index + 1), _bn(scenes.size())]
	if scene_index + 1 >= scenes.size():
		_finish_mission()
		var next := "PHY_CH%02d" % (int(ContentLoader.get_chapter_meta(chapter_id).get("chapter_number", 0)) + 1)
		_say("অভিনন্দন বন্ধু! সব দৃশ্য শেষ। এবার ফলাফল যাচাই দিয়ে %s! 🎉" % ("অধ্যায়টা শেষ করো" if next in ContentLoader.COMING_LATER else "পরের অধ্যায় খুলে ফেলো"))
	else:
		_say("দারুণ! এই দৃশ্য শেষ। এবার চলো: %s! 🎉" % _scene_title(scenes[scene_index + 1]))


func _finish_mission() -> void:
	var prev: Dictionary = LocalDB.get_chapter_progress(chapter_id)
	LocalDB.update_chapter_progress(chapter_id, {
		"mission_started": 1,
		"mission_completed": 1,
		"current_scene_order": scenes.size(),
		# The mission is half of a chapter's mastery; ফলাফল যাচাই gives the rest.
		"mastery_pct": maxf(float(prev.get("mastery_pct", 0.0)), 50.0),
	})
	LocalDB.enqueue_sync_event("mission_completed", str(ContentLoader.get_chapter_meta(chapter_id).get("mission_id", chapter_id)), {
		"chapter_id": chapter_id,
		"scenes_completed": scenes.size(),
		"solved_challenges": solved,
		"total_attempts": total_attempts,
		"wrong_attempts": total_wrong,
	})


## All hints used and still wrong: go over the ideas behind the missed questions, then redo the scene.
func _open_revision() -> void:
	state = "revision"
	_why.close()
	UI.clear(_body)
	_option_buttons.clear()
	_unit_buttons.clear()
	_number_label = null
	_scroll.scroll_vertical = 0
	_progress.text = "📖 ঝালিয়ে নাও"
	var seen := {}
	for ch_id in missed:
		var info := HintEngine.get_concept_and_solution(ContentLoader.challenges_by_id.get(ch_id, {}), {})
		for f in info["formulas"]:
			if not seen.has(f["name_bn"]):
				seen[f["name_bn"]] = true
				_body.add_child(_note_card(str(f["name_bn"]), str(f["expression"]), BBTheme.PASTEL_BUTTER))
		for c in info["concepts"]:
			if not seen.has(c["name_bn"]):
				seen[c["name_bn"]] = true
				_body.add_child(_note_card(str(c["name_bn"]), str(c["explanation_bn"]), BBTheme.PASTEL_BLUE))
	_say(REVISION_MESSAGE)


func _note_card(heading: String, text: String, bg: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(bg, bg.darkened(0.12), 1, 14, 12, 6))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	card.add_child(col)
	col.add_child(_text(heading, 15, true))
	col.add_child(_text(text, 14))
	return card


# --- Question sheet ---

func _build_question() -> void:
	UI.clear(_body)
	_option_buttons.clear()
	_unit_buttons.clear()
	_number_label = null
	_scroll.scroll_vertical = 0
	var ch := _question()
	_progress.text = "প্রশ্ন %s/%s · %s" % [_bn(question_index + 1), _bn(questions.size()), str(ch.get("challenge_title_bn", ""))]
	_body.add_child(_text(str(ch.get("question_bn", "")), 15, true))

	if AIDS.has(str(ch["challenge_id"])):
		var aid := MissionAid.new()
		aid.name = "Aid"
		aid.setup(AIDS[str(ch["challenge_id"])])
		_body.add_child(aid)
	elif str(ch.get("given_information_bn", "")) != "":
		var given := PanelContainer.new()
		given.add_theme_stylebox_override("panel", UI.box(BBTheme.PASTEL_MINT, Color("9ECD9A"), 1, 12, 10, 4))
		given.add_child(_text("দেওয়া আছে: " + str(ch["given_information_bn"]), 14))
		_body.add_child(given)

	var options: Array = ch.get("options_bn", [])
	if options.is_empty():
		_build_number_entry()
		return
	for i in options.size():
		var btn := Button.new()
		btn.name = "Option%d" % i
		btn.text = "%s)  %s" % [AnswerChecker.OPTION_LETTERS[i], str(options[i])]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, 42 if _body.has_node("Aid") else 46)
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		_style_choice(btn, "plain")
		btn.pressed.connect(_pick_option.bind(i))
		_option_buttons.append(btn)
		_body.add_child(btn)


func _build_number_entry() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_body.add_child(row)
	var box := PanelContainer.new()
	box.name = "NumberBox"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(0, 42)
	_number_label = _text("", 18, true)
	_number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(_number_label)
	row.add_child(box)
	for unit in _units():
		var chip := Button.new()
		chip.name = "Unit_" + str(unit).validate_node_name()
		chip.text = unit
		chip.custom_minimum_size = Vector2(44, 42)
		chip.set_meta("unit", unit)
		_style_choice(chip, "plain")
		chip.pressed.connect(_pick_unit.bind(unit))
		_unit_buttons.append(chip)
		row.add_child(chip)
	if _unit_buttons.size() == 1:
		_pick_unit(str(_unit_buttons[0].get_meta("unit")))

	var pad := GridContainer.new()
	pad.columns = 6
	pad.add_theme_constant_override("h_separation", 6)
	pad.add_theme_constant_override("v_separation", 6)
	_body.add_child(pad)
	for key in ["1", "2", "3", "4", "5", "⌫", "6", "7", "8", "9", "0", "."]:
		var b := Button.new()
		b.name = "Key_" + ("dot" if key == "." else ("back" if key == "⌫" else key))
		b.text = key
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 42)
		_style_choice(b, "key")
		b.pressed.connect(_type_key.bind(key))
		pad.add_child(b)
	_show_number()


func _units() -> Array:
	var expected := str(ContentLoader.get_verification_for(str(_question()["challenge_id"])).get("expected_unit", ""))
	for group in UNIT_GROUPS:
		if expected in group:
			return group
	return [expected]


func _type_key(key: String) -> void:
	if state != "question" or _number_label == null:
		return
	if key == "⌫":
		number_text = number_text.left(-1)
	elif number_text.length() < 10 and not (key == "." and "." in number_text):
		number_text += "0." if key == "." and number_text == "" else key
	_show_number()
	_refresh_action()


func _show_number() -> void:
	_number_label.text = number_text if number_text != "" else "উত্তর লেখো"
	_number_label.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY if number_text != "" else BBTheme.TEXT_MUTED)
	_paint_number_box(Color.WHITE, Color("99C9F0"))


func _paint_number_box(bg: Color, edge: Color) -> void:
	(_number_label.get_parent() as Control).add_theme_stylebox_override("panel", UI.box(bg, edge, 2, 12, 10, 0))


func _pick_unit(unit: String) -> void:
	if state != "question":
		return
	unit_text = unit
	for b in _unit_buttons:
		_style_choice(b, "picked" if b.get_meta("unit") == unit else "plain")
	_refresh_action()


func _pick_option(index: int) -> void:
	if state != "question":
		return
	selected_option = index
	for i in _option_buttons.size():
		_style_choice(_option_buttons[i], "picked" if i == index else "plain")
	_refresh_action()


func _mark_answer(correct: bool) -> void:
	if not _option_buttons.is_empty():
		_style_choice(_option_buttons[selected_option], "right" if correct else "wrong")
	elif correct:
		_paint_number_box(UI.C_GOOD_BG, UI.C_GOOD)
	else:
		_paint_number_box(UI.C_BAD_BG, UI.C_BAD)


func _lock_answers() -> void:
	for b in _body.find_children("*", "Button", true, false):
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or state != "question":
		return
	var key := event as InputEventKey
	if key.keycode == KEY_BACKSPACE:
		_type_key("⌫")
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		submit()
	elif key.unicode > 0:
		var typed: String = BanglaUtils.to_latin_digits(String.chr(key.unicode))
		if typed in "0123456789.":
			_type_key(typed)


# --- Look ---

func _bn(n: int) -> String:
	return BanglaUtils.to_bangla_digits(n)


## Bondhu Bot's face beside the question number opens his chat.
func _add_ask_button() -> void:
	_ask_bot.name = "AskBot"
	_ask_bot.accessibility_name = "বন্ধু বটকে জিজ্ঞেস করো"
	_ask_bot.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		_ask_bot.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_ask_bot.add_child(ChatUI.avatar(36))
	_progress.add_child(_ask_bot)
	_ask_bot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_ask_bot.offset_left = -40
	_ask_bot.offset_right = 0
	_ask_bot.offset_top = -18
	_ask_bot.offset_bottom = 18
	_ask_bot.pressed.connect(_open_bondhu_chat)


## A new chat every time, so it always starts with the greeting.
func _open_bondhu_chat() -> void:
	if has_node("BondhuChat"):
		return
	var chat := BONDHU_CHAT.instantiate()
	add_child(chat)
	chat.set_context("bot_question", chapter_id, str(_question()["challenge_id"]))
	chat.closed.connect(chat.queue_free)


## Keeps the "কেন?" box above the phone keyboard.
func _process(_delta: float) -> void:
	if not _why.visible or not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return
	var up := float(DisplayServer.virtual_keyboard_get_height()) / maxf(get_window().size.y, 1.0) * size.y
	if not _why.input.has_focus():
		up = 0.0
	if not is_equal_approx(up, _keyboard):
		_keyboard = up
		_place_sheet()


func _place_sheet() -> void:
	if not _why.visible:
		_keyboard = 0.0
	_sheet.offset_top = -_sheet_height - _keyboard
	_sheet.offset_bottom = -_keyboard


## Story: the picture fills the screen. Question: it slides so Bondhu Bot stands above the sheet.
func _set_sheet(height: float, animate := true) -> void:
	_sheet_height = height
	_place_sheet()
	_scroll.visible = height > STORY_SHEET
	var spot: Dictionary = PICTURES[str(scenes[scene_index]["scene_id"])]
	var zoom := STORY_ZOOM if height <= STORY_SHEET else 1.0
	var at := Vector2(spot["story_x"], 0)
	if height > STORY_SHEET:
		at = Vector2(0, minf(0.0, size.y - height + 8.0 - float(spot["feet"])))
	_picture.size = PICTURE
	if _picture_tween != null and _picture_tween.is_valid():
		_picture_tween.kill()
	if not animate:
		_picture.scale = Vector2(zoom, zoom)
		_picture.position = at
		return
	_picture_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_picture_tween.tween_property(_picture, "scale", Vector2(zoom, zoom), 0.35)
	_picture_tween.tween_property(_picture, "position", at, 0.35)


func _text(text: String, font_size: int, bold := false) -> Label:
	var l := UI.label(text, font_size, BBTheme.TEXT_PRIMARY)
	l.add_theme_font_override("font", ChatUI.BOLD_FONT if bold else ChatUI.REGULAR_FONT)
	l.add_theme_constant_override("line_spacing", -3)
	return l


func _set_action(text: String, look: String, off: bool) -> void:
	_action.text = text
	_action.disabled = off
	if look == "green":
		_style_button(_action, GREEN, Color("2B6324"), Color.WHITE, 18)
	else:
		_style_button(_action, BBTheme.PASTEL_BLUE, ChatUI.STUDENT_EDGE, Color("163B5C"), 17)


func _style_choice(btn: Button, look: String) -> void:
	var looks := {
		"plain": [BBTheme.BG_CARD, Color("E3C9A0"), BBTheme.TEXT_PRIMARY],
		"key": [BBTheme.PASTEL_BUTTER, Color("EBCB75"), BBTheme.TEXT_PRIMARY],
		"picked": [BBTheme.PASTEL_BLUE, Color("5FA8DE"), Color("163B5C")],
		"right": [UI.C_GOOD_BG, UI.C_GOOD, UI.C_GOOD],
		"wrong": [UI.C_BAD_BG, UI.C_BAD, UI.C_BAD],
	}
	_style_button(btn, looks[look][0], looks[look][1], looks[look][2], 17 if look == "key" else 15, 12, 10)


func _style_button(btn: Button, bg: Color, edge: Color, ink: Color, font_size: int, radius := 20, pad := 8) -> void:
	btn.add_theme_font_override("font", ChatUI.BOLD_FONT)
	btn.add_theme_font_size_override("font_size", font_size)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var fill := bg
		if st == "pressed":
			fill = bg.darkened(0.08)
		elif st == "disabled":
			fill = Color("EFE6D6")
		btn.add_theme_stylebox_override(st, ChatUI.raised_box(fill, Color("DDCFB8") if st == "disabled" else edge, radius, pad, 2))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(c, ink)
	btn.add_theme_color_override("font_disabled_color", BBTheme.TEXT_MUTED)


func _style() -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		%SceneTap.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var panel := UI.box(BBTheme.BG_SECONDARY, Color("E3BE8C"), 0, 0, 14, 10)
	panel.border_width_top = 2
	panel.corner_radius_top_left = 22
	panel.corner_radius_top_right = 22
	panel.shadow_color = Color(0.349, 0.294, 0.239, 0.25)
	panel.shadow_size = 8
	_sheet.add_theme_stylebox_override("panel", panel)
	_progress.add_theme_font_override("font", ChatUI.BOLD_FONT)
	_progress.add_theme_font_size_override("font_size", 14)
	_progress.add_theme_color_override("font_color", UI.C_INFO)
	%TitleChip.add_theme_stylebox_override("panel", ChatUI.raised_box(Color("FFFAEC"), Color("E3C9A0"), 20, 12, 2))
	%Title.add_theme_font_override("font", ChatUI.BOLD_FONT)
	%Title.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	_style_button(%BackBtn, Color("FFFAEC"), Color("E3C9A0"), BBTheme.TEXT_PRIMARY, 16)
	%BackBtn.draw.connect(func():
		var c: Vector2 = %BackBtn.size * 0.5
		%BackBtn.draw_line(c + Vector2(9, 0), c - Vector2(9, 0), Color("1F3A5F"), 3.0, true)
		%BackBtn.draw_polyline(PackedVector2Array([c + Vector2(-2, -7), c - Vector2(9, 0), c + Vector2(-2, 7)]), Color("1F3A5F"), 3.0, true))
