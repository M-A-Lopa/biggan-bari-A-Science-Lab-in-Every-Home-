extends PanelContainer
## The one-line "কেন?" box shown after a mission answer. The student may say why they chose it;
## Bondhu Bot then says whether the reason holds up. Never required to go on.
##   box.open(challenge_id, chapter_id, answer_correct)   box.close()   signal replied

signal replied(text: String, label: String)

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const ChatUI := preload("res://scripts/utilities/chat_ui.gd")
const WhyChecker := preload("res://scripts/mission/why_checker.gd")

const ASK := "কেন? কারণটা এক লাইনে লেখো"
const ASK_AGAIN := "আরেকবার কারণটা লিখবে?"
const MAX_LETTERS := 200

## The misconception in the last reason, or "". Set before replied is emitted.
var misconception_id := ""
var input: LineEdit
var send: Button

var _challenge_id := ""
var _chapter_id := ""
var _correct := false
## Goes up whenever the box moves on, so a late reply for an old question is dropped.
var _turn := 0


func _init() -> void:
	name = "WhyBox"
	hide()
	add_theme_stylebox_override("panel", UI.box(BBTheme.PASTEL_BUTTER, Color("EBCB75"), 1, 14, 6, 5))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	input = LineEdit.new()
	input.name = "WhyInput"
	input.max_length = MAX_LETTERS
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, 40)
	input.add_theme_font_override("font", ChatUI.REGULAR_FONT)
	input.add_theme_font_size_override("font_size", 15)
	input.add_theme_stylebox_override("normal", UI.box(Color.WHITE, Color("E3C9A0"), 1, 10, 10, 2))
	input.add_theme_stylebox_override("focus", UI.box(Color.WHITE, BBTheme.TEAL, 2, 10, 10, 2))
	input.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	input.add_theme_color_override("caret_color", BBTheme.TEXT_PRIMARY)
	input.add_theme_color_override("font_placeholder_color", BBTheme.TEXT_SECONDARY)
	input.text_submitted.connect(func(_t): submit())
	row.add_child(input)
	send = Button.new()
	send.name = "WhySend"
	send.text = "পাঠাও"
	send.focus_mode = Control.FOCUS_NONE
	send.custom_minimum_size = Vector2(66, 40)
	send.add_theme_font_override("font", ChatUI.BOLD_FONT)
	send.add_theme_font_size_override("font_size", 15)
	UI.plain_btn(send, BBTheme.TEAL, Color.WHITE, BBTheme.TEAL.darkened(0.22))
	send.pressed.connect(submit)
	row.add_child(send)


func open(challenge_id: String, chapter_id: String, answer_correct: bool) -> void:
	_turn += 1
	_challenge_id = challenge_id
	_chapter_id = chapter_id
	_correct = answer_correct
	_ready_for(ASK)
	show()
	BondhuAI.refresh()


func close() -> void:
	_turn += 1
	input.release_focus()
	hide()


func submit() -> void:
	var reason := input.text.strip_edges()
	if reason == "" or send.disabled:
		return
	var turn := _turn
	send.disabled = true
	input.editable = false
	var result: Dictionary = await WhyChecker.check(reason, _challenge_id, _chapter_id, _correct)
	if turn != _turn or not is_inside_tree():
		return
	if result["label"] == "sound":
		close()
	else:
		_ready_for(ASK_AGAIN)
	misconception_id = str(result["misconception_id"])
	replied.emit(str(result["text"]), str(result["label"]))


func _ready_for(prompt: String) -> void:
	input.clear()
	input.editable = true
	input.placeholder_text = prompt
	send.disabled = false
