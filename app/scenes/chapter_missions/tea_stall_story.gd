extends Control
## বিজ্ঞানী টং: Bondhu Bot tells a chapter's storyline beat by beat. The student answers each
## beat with one tap, and the last beat offers the button that starts the mission.
## The storyline is chapters_meta.json preview_bn, which is the roadmap PDF's text.

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")
const WordReveal := preload("res://scripts/utilities/word_reveal.gd")
const ChatUI := preload("res://scripts/utilities/chat_ui.gd")
const MissionScreen := preload("res://scenes/chapter_missions/mission_screen.gd")
const MISSION_SCENE := "res://scenes/chapter_missions/mission_screen.tscn"
const ILLUSTRATED_SCENE := "res://scenes/chapter_missions/illustrated_mission.tscn"
const CHAPTER_SELECT_SCENE := "res://scenes/chapter_missions/parle_thekao_screen.tscn"

const BUBBLE_EDGE := Color("D8946A")
const BUBBLE_WIDTH := 350.0
const BUBBLE_BOTTOM := 154.0
const THINK_SECONDS := 0.7
## A sentence longer than this is told in two beats, split at its dash.
const LONG_BEAT := 110

## What the student can say after each beat except the last.
const REPLIES := {
	"PHY_CH01": ["বলো বলো, শুনছি! 👂", "ওয়াও! কোথায় কোথায় যাব?", "তারপর? কী আছে ওখানে?", "সব কি একা একা করতে হবে?", "সঙ্গে আর কী লাগবে?", "চোখ-কান খোলা রাখলাম! 👀"],
	"PHY_CH02": ["বলো বলো, শুনছি! 👂", "বাহ! আমিও মেট্রোতে চড়ব!", "ঢাকা তো সবসময়ই ব্যস্ত! 😄", "তাহলে আর কোথায়? 🤔", "তারপর? তারপর?", "আমি কোথায় কোথায় যাব?", "আমি তৈরি! 💪"],
}
const DEFAULT_REPLY := "তারপর কী হলো?"

## Glints of warm light, as in the prototype: position on the picture, phase in seconds.
const SPARKLES := [Vector3(67, 113, 0.0), Vector3(300, 230, 1.5), Vector3(60, 300, 2.2), Vector3(368, 466, 0.8), Vector3(330, 550, 2.9)]
const BULBS := [Vector3(69, 99, 74), Vector3(223, 128, 48)]

static var selected_chapter_id := "PHY_CH01"

var chapter_id := ""
var beats: PackedStringArray = []
var beat := -1
## thinking (dots) -> typing -> ready (waiting for the student)
var phase := "thinking"

var _time := 0.0
var _bubble_box := Vector2(96, 50)
var _tween: Tween
var _pulse: Tween
var _last_reply: Control
var _glow: GradientTexture2D

@onready var _bubble: PanelContainer = %Bubble
@onready var _words: Label = %Words
@onready var _dots: Control = %Dots
@onready var _tail: Polygon2D = %Tail
@onready var _lights: Control = %Lights
@onready var _reply: PanelContainer = %Reply
@onready var _steps: Control = %Steps
@onready var _action: Button = %Action
@onready var _skip_btn: Button = %SkipBtn


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	chapter_id = selected_chapter_id
	var meta: Dictionary = ContentLoader.get_chapter_meta(chapter_id)
	beats = story_beats(str(MissionScreen.KAKA_QUIPS.get(chapter_id, "")), str(meta.get("preview_bn", "")))
	%MissionTitle.text = str(meta.get("mission_title_bn", ""))
	%MissionTitle.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	_style()
	_lights.draw.connect(_draw_lights)
	_steps.draw.connect(_draw_steps)
	%BackBtn.pressed.connect(func(): get_tree().change_scene_to_file(CHAPTER_SELECT_SCENE))
	_skip_btn.pressed.connect(_skip_story)
	%SceneTap.pressed.connect(_on_scene_tap)
	_action.pressed.connect(_on_action)
	_tell(0)


## Opening line first, then one beat per sentence.
static func story_beats(opening: String, story: String) -> PackedStringArray:
	var out := PackedStringArray()
	if opening != "":
		out.append(opening)
	var sentence := ""
	for ch in story:
		sentence += ch
		if ch in "।!?":
			_add_beat(out, sentence)
			sentence = ""
	_add_beat(out, sentence)
	return out


static func _add_beat(out: PackedStringArray, sentence: String) -> void:
	sentence = sentence.strip_edges()
	if sentence == "":
		return
	var dash := sentence.find("—")
	if sentence.length() > LONG_BEAT and dash > 0:
		out.append(sentence.left(dash + 1))
		sentence = sentence.substr(dash + 1).strip_edges()
	out.append(sentence)


func _is_last() -> bool:
	return beat >= beats.size() - 1


func _tell(index: int) -> void:
	beat = index
	phase = "thinking"
	_action.disabled = true
	_action.modulate.a = 0.0
	_skip_btn.visible = not _is_last()
	_steps.queue_redraw()
	_words.hide()
	_dots.show()
	_place_bubble()
	_restart_tween()
	_bubble.scale = Vector2(0.7, 0.7)
	_tween.tween_property(_bubble, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(THINK_SECONDS)
	_tween.tween_callback(_start_typing)


func _start_typing() -> void:
	phase = "typing"
	_dots.hide()
	_words.text = beats[beat]
	_words.visible_characters = 0
	_words.show()
	_place_bubble()
	_restart_tween()
	_bubble.scale = Vector2(0.94, 0.94)
	_tween.tween_property(_bubble, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	WordReveal.play(_tween.parallel(), _words, beats[beat])
	_tween.tween_callback(_finish_beat)


func _finish_beat() -> void:
	phase = "ready"
	_restart_tween()
	_bubble.scale = Vector2.ONE
	WordReveal.show_all(_words)
	if _is_last():
		_action.text = "মিশন শুরু করো  ➜"
		_style_button(_action, Color("3F8636"), Color("2B6324"), Color.WHITE, 20)
		_pulse = create_tween().set_loops()
		_action.pivot_offset = _action.size * 0.5
		_pulse.tween_property(_action, "scale", Vector2(1.03, 1.03), 0.6).set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(_action, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	else:
		var replies: Array = REPLIES.get(chapter_id, [])
		_action.text = str(replies[beat]) if beat < replies.size() else DEFAULT_REPLY
		_style_button(_action, BBTheme.PASTEL_BLUE, ChatUI.STUDENT_EDGE, Color("163B5C"), 17)
	_action.disabled = false
	_tween.tween_property(_action, "modulate:a", 1.0, 0.2)


func _restart_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()


func _on_action() -> void:
	if phase != "ready":
		return
	if _is_last():
		# Loaded here, not preloaded: that screen uses this script to split its stories.
		var illustrated: GDScript = load("res://scenes/chapter_missions/illustrated_mission.gd")
		if illustrated.has_pictures(chapter_id):
			illustrated.selected_chapter_id = chapter_id
			get_tree().change_scene_to_file(ILLUSTRATED_SCENE)
			return
		MissionScreen.selected_chapter_id = chapter_id
		MissionScreen.story_already_told = true
		get_tree().change_scene_to_file(MISSION_SCENE)
		return
	_show_reply(_action.text)
	_tell(beat + 1)


## Tapping the scene finishes the line being told, or moves on. It never starts the mission.
func _on_scene_tap() -> void:
	if phase == "thinking":
		_start_typing()
	elif phase == "typing":
		_finish_beat()
	elif not _is_last():
		_on_action()


func _skip_story() -> void:
	beat = beats.size() - 1
	_skip_btn.hide()
	_steps.queue_redraw()
	_start_typing()
	_finish_beat()


## The student's answer rises from the button as a chat bubble, then fades.
func _show_reply(text: String) -> void:
	if is_instance_valid(_last_reply):
		_last_reply.queue_free()
	var bubble: PanelContainer = _reply.duplicate()
	_last_reply = bubble
	bubble.get_child(0).text = text
	add_child(bubble)
	move_child(bubble, _reply.get_index())
	bubble.show()
	var box := bubble.get_combined_minimum_size()
	bubble.size = box
	bubble.position = Vector2(size.x - box.x - 14.0, %Panel.position.y - 8.0)
	var tw := bubble.create_tween()
	tw.tween_property(bubble, "position:y", %Panel.position.y - box.y - 14.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.3)
	tw.tween_callback(bubble.queue_free)


## Sized for the whole line at once, so the bubble does not jump while the words appear.
func _place_bubble() -> void:
	var box := Vector2(96, 50)
	if _words.visible:
		# Measured from the font: the label's own wrapped height is only right a frame later.
		var font := _words.get_theme_font("font")
		var font_size := _words.get_theme_font_size("font_size")
		var text_height := font.get_multiline_string_size(_words.text, HORIZONTAL_ALIGNMENT_CENTER, BUBBLE_WIDTH - 36.0, font_size).y
		var lines := roundf(text_height / font.get_height(font_size))
		box = Vector2(BUBBLE_WIDTH, text_height + (lines - 1.0) * _words.get_theme_constant("line_spacing") + 24.0)
	_words.custom_minimum_size = Vector2(box.x - 36.0, 0)
	_words.size.x = box.x - 36.0
	_bubble_box = box
	_bubble.size = box
	_bubble.position = Vector2(clampf(138.0 - box.x * 0.5, 20.0, 390.0), BUBBLE_BOTTOM - box.y)
	_bubble.pivot_offset = Vector2(138.0 - _bubble.position.x, box.y)


func _process(delta: float) -> void:
	_time += delta
	var drift := sin(_time * 1.7) * 2.0
	_bubble.size = _bubble_box
	_bubble.position.y = BUBBLE_BOTTOM - _bubble.size.y + drift
	_tail.position = Vector2(138.0, BUBBLE_BOTTOM - 3.0 + drift)
	_lights.queue_redraw()


func _draw_lights() -> void:
	for b in BULBS:
		var r: float = b.z * (1.0 + sin(_time * 1.15 + b.x) * 0.08)
		_lights.draw_texture_rect(_glow, Rect2(b.x - r, b.y - r, r * 2.0, r * 2.0), false, Color(1, 1, 1, 0.75 + sin(_time * 1.15 + b.x) * 0.2))
	for s in SPARKLES:
		var wave := sin((_time + s.z) * 0.9) * 0.5 + 0.5
		var at := Vector2(s.x, s.y - wave * 12.0)
		_lights.draw_circle(at, 5.0, Color(1, 0.85, 0.49, 0.10 + wave * 0.22), true, -1.0, true)
		_lights.draw_circle(at, 1.8, Color(1, 0.97, 0.84, 0.28 + wave * 0.6), true, -1.0, true)


func _draw_steps() -> void:
	var gap := 16.0
	var x := (_steps.size.x - gap * (beats.size() - 1)) * 0.5
	for i in beats.size():
		var done := i <= beat
		_steps.draw_circle(Vector2(x + i * gap, 4.0), 4.0 if i == beat else 3.0, Color("3F8636") if done else Color("E2CFAF"), true, -1.0, true)


func _style() -> void:
	var sb := UI.box(Color("FFF9EE"), BUBBLE_EDGE, 2, 26, 18, 10)
	sb.shadow_color = Color(0.349, 0.294, 0.239, 0.25)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	_bubble.add_theme_stylebox_override("panel", sb)
	_words.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	_tail.color = Color("FFF9EE")
	var edge: Line2D = _tail.get_child(0)
	edge.default_color = BUBBLE_EDGE
	move_child(_tail, _bubble.get_index())

	_reply.add_theme_stylebox_override("panel", ChatUI.raised_box(ChatUI.STUDENT_BG, ChatUI.STUDENT_EDGE, 18, 14, 6))
	%ReplyText.add_theme_color_override("font_color", Color("163B5C"))

	var panel := UI.box(BBTheme.BG_SECONDARY, Color("E3BE8C"), 0, 0, 18, 10)
	panel.border_width_top = 2
	panel.corner_radius_top_left = 24
	panel.corner_radius_top_right = 24
	panel.shadow_color = Color(0.349, 0.294, 0.239, 0.25)
	panel.shadow_size = 8
	%Panel.add_theme_stylebox_override("panel", panel)

	for st in ["normal", "hover", "pressed", "focus"]:
		%SceneTap.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_style_button(%BackBtn, Color("FFFAEC"), Color("E3C9A0"), BBTheme.TEXT_PRIMARY, 16)
	%BackBtn.draw.connect(func():
		var c: Vector2 = %BackBtn.size * 0.5
		%BackBtn.draw_line(c + Vector2(9, 0), c - Vector2(9, 0), Color("1F3A5F"), 3.0, true)
		%BackBtn.draw_polyline(PackedVector2Array([c + Vector2(-2, -7), c - Vector2(9, 0), c + Vector2(-2, 7)]), Color("1F3A5F"), 3.0, true))
	_style_button(_skip_btn, Color("FFFAEC"), Color("E3C9A0"), BBTheme.TEXT_PRIMARY, 14)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(1, 0.89, 0.58, 0.42), Color(1, 0.77, 0.4, 0.13), Color(1, 0.77, 0.4, 0.0)])
	_glow = GradientTexture2D.new()
	_glow.gradient = grad
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)


func _style_button(btn: Button, bg: Color, edge: Color, ink: Color, font_size: int) -> void:
	btn.add_theme_font_override("font", ChatUI.BOLD_FONT)
	btn.add_theme_font_size_override("font_size", font_size)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(st, ChatUI.raised_box(bg.darkened(0.08) if st == "pressed" else bg, edge, 22, 8, 2))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(c, ink)
