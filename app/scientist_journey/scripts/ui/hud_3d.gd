extends CanvasLayer
## Everything on the glass: health, energy, XP, goal, compass, Bondhu Bot's words, joystick and buttons.

signal joystick_moved(direction: Vector2)
signal action_pressed(id: String)
signal notebook_pressed
signal leave_pressed

const UI := preload("res://scripts/utilities/dash_ui.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const ART := "res://scientist_journey/assets/"
const Joystick := preload("res://scientist_journey/scripts/ui/mobile_joystick.gd")
const ActionButton := preload("res://scientist_journey/scripts/ui/action_button.gd")
const SHARD_OFF := Color(0.3, 0.3, 0.36, 0.75)
## id, caption, picture, size, place from the bottom-right corner, colour
const BUTTONS := [
	["science", "রশ্মি", "props/signal_tx.png", 78, Vector2(-96, -112), "DCEEFF"],
	["explore", "দেখো", "ui/lens.png", 62, Vector2(-172, -86), "FFE0B2"],
	["pulse", "তরঙ্গ", "props/energy.png", 62, Vector2(-158, -166), "D4EBD4"],
	["dash", "ছুট", "characters/jagadish/side_body.png", 56, Vector2(-82, -196), "FCE8C5"],
]

var root := Control.new()
var joystick: Control
var buttons := {}
var _bars := {}
var _level: Label
var _goal: Label
var _count: Label
var _shard: TextureRect
var _needle := Control.new()
var _angle := INF
var _bot := PanelContainer.new()
var _bot_text: Label
var _bot_tween: Tween
var _boss := VBoxContainer.new()
var _title: Label
var _fade := ColorRect.new()


func _ready() -> void:
	layer = 10
	_full(root, self)
	BBTheme.apply_base_theme(root)
	_top()
	_thumbs()
	_bot_bubble()
	_boss_bar()
	_title = _bold("", 28, Color("FFF9EE"), true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 290
	_title.modulate.a = 0.0
	_fade.color = Color("3B2A1E")
	_full(_fade, root)


func _full(c: Control, parent: Node) -> void:
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _bold(text: String, size: int, color: Color, outlined := false) -> Label:
	var l := UI.fit_label(text, size, color)
	l.add_theme_font_override("font", BOLD)
	if outlined:
		l.add_theme_color_override("font_outline_color", Color("3B2A1E"))
		l.add_theme_constant_override("outline_size", 7)
	return l


func _picture(path: String, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ART + path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _bar(id: String, parent: Node, color: Color, height: int) -> void:
	var b := UI.bar(100, color)
	b.custom_minimum_size.y = height
	b.step = 0.1
	parent.add_child(b)
	_bars[id] = b


func _row(parent: Node, gap: int) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("separation", gap)
	parent.add_child(r)
	return r


func _panel(parent: Node, color: Color, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UI.box(color, border, 1, 16, 10, 6))
	parent.add_child(p)
	return p


func _small_button(parent: Node, id: String, label: String) -> Button:
	var b := Button.new()
	b.name = id
	b.accessibility_name = label
	b.custom_minimum_size = Vector2(44, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	UI.plain_btn(b, UI.C_CARD, UI.C_INK)
	parent.add_child(b)
	return b


func _top() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	col.offset_left = 10
	col.offset_right = -10
	col.offset_top = 34
	var row := _row(col, 8)
	var back := _small_button(row, "LeaveButton", "ফিরে যাও")
	back.text = "‹"
	back.add_theme_font_size_override("font_size", 26)
	back.pressed.connect(func(): leave_pressed.emit())
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	_panel(row, Color(1, 0.992, 0.969, 0.9), UI.C_CARD_BORDER).add_child(stats)
	var names := _row(stats, 4)
	var who := _bold("জগদীশ", 14, UI.C_INK)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(who)
	_level = _bold("লেভেল ১", 13, UI.C_WARN)
	names.add_child(_level)
	_bar("health", stats, Color("E2705A"), 11)
	_bar("energy", stats, Color("45B7C4"), 8)
	_bar("xp", stats, UI.C_BAND_DEEP, 5)
	_shard = _picture("ui/shard.png", Vector2(32, 42))
	_shard.modulate = SHARD_OFF
	row.add_child(_shard)
	var book := _small_button(row, "NotebookButton", "গবেষণার খাতা")
	book.icon = load(ART + "ui/notebook.png")
	book.expand_icon = true
	book.pressed.connect(func(): notebook_pressed.emit())

	var goal_row := _row(col, 6)
	var compass := _picture("ui/compass.png", Vector2(52, 52))
	goal_row.add_child(compass)
	_needle.position = Vector2(26, 26)
	_needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_needle.draw.connect(_draw_needle)
	compass.add_child(_needle)
	var line := _row(_panel(goal_row, Color(1, 0.95, 0.8, 0.92), UI.C_BAND_DEEP), 6)
	_goal = UI.label("", 14, UI.C_INK)
	_goal.add_theme_font_override("font", BOLD)
	line.add_child(_goal)
	_count = _bold("", 15, UI.C_WARN)
	line.add_child(_count)


func _draw_needle() -> void:
	if _angle == INF:
		return
	var d := Vector2.from_angle(_angle)
	var s := d.orthogonal() * 8.0
	_needle.draw_colored_polygon(PackedVector2Array([d * 34, d * 20 + s, d * 20 - s]), Color("E2553A"))
	_needle.draw_polyline(PackedVector2Array([d * 34, d * 20 + s, d * 20 - s, d * 34]), Color("FFF9EE"), 2.0)


func _thumbs() -> void:
	joystick = Joystick.new()
	joystick.name = "Joystick"
	root.add_child(joystick)
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 0
	joystick.offset_right = 195
	joystick.offset_top = -290
	joystick.offset_bottom = -8
	joystick.moved.connect(func(d: Vector2): joystick_moved.emit(d))
	for b in BUTTONS:
		var a := ActionButton.new()
		a.name = "Action_" + str(b[0])
		a.caption = b[1]
		a.icon = load(ART + str(b[2]))
		if b[0] == "dash":  # only his upper half, so it reads at button size
			var top := AtlasTexture.new()
			top.atlas = a.icon
			top.region = Rect2(0, 0, a.icon.get_width(), a.icon.get_width() * 1.35)
			a.icon = top
		a.tint = Color(b[5])
		a.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		a.offset_left = b[4].x
		a.offset_top = b[4].y
		a.offset_right = b[4].x + b[3]
		a.offset_bottom = b[4].y + b[3]
		a.size = Vector2(b[3], b[3])
		a.pressed.connect(func(): action_pressed.emit(b[0]))
		root.add_child(a)
		buttons[b[0]] = a


func _bot_bubble() -> void:
	_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bot.add_theme_stylebox_override("panel", UI.box(Color("FFF5CF"), UI.C_CARD_BORDER, 1, 16, 8, 6))
	root.add_child(_bot)
	_bot.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bot.offset_left = 14
	_bot.offset_right = -14
	_bot.offset_top = 188
	_bot.modulate.a = 0.0
	var row := _row(_bot, 8)
	row.add_child(_picture("characters/bondhu_bot.png", Vector2(38, 50)))
	_bot_text = UI.label("", 14, UI.C_INK)
	_bot_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_bot_text)


func _boss_bar() -> void:
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss)
	_boss.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_boss.offset_left = 50
	_boss.offset_right = -50
	_boss.offset_top = 256
	var n := _bold("বনরক্ষক", 17, Color("FFF9EE"), true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss.add_child(n)
	_bar("boss", _boss, Color("7FB34A"), 14)
	_boss.visible = false


## id: health, energy, xp or boss.
func set_bar(id: String, value: float, top: float) -> void:
	_bars[id].max_value = top
	_bars[id].value = value


func set_level(level: int) -> void:
	_level.text = "লেভেল " + BanglaUtils.to_bangla_digits(level)


func set_goal(text: String) -> void:
	_goal.text = text


func set_count(done: int, total: int) -> void:
	_count.text = "%s/%s" % [BanglaUtils.to_bangla_digits(done), BanglaUtils.to_bangla_digits(total)] if total > 1 else ""


func set_shard(on: bool) -> void:
	_shard.modulate = Color.WHITE if on else SHARD_OFF


func show_boss(on: bool) -> void:
	_boss.visible = on


## Direction to the goal in radians; INF hides the needle.
func point_compass(angle: float) -> void:
	if angle != _angle:
		_angle = angle
		_needle.queue_redraw()


func say(text: String, seconds := 5.5) -> void:
	_bot_text.text = text
	if _bot_tween != null:
		_bot_tween.kill()
	_bot_tween = create_tween()
	_bot_tween.tween_property(_bot, "modulate:a", 1.0, 0.2)
	_bot_tween.tween_interval(seconds)
	_bot_tween.tween_property(_bot, "modulate:a", 0.0, 0.4)


func show_title(text: String) -> void:
	_title.text = text
	var t := create_tween()
	t.tween_property(_title, "modulate:a", 1.0, 0.5)
	t.tween_interval(1.4)
	t.tween_property(_title, "modulate:a", 0.0, 0.6)


func fade(dark: bool) -> void:
	var t := create_tween()
	t.tween_property(_fade, "modulate:a", 1.0 if dark else 0.0, 0.35)
	await t.finished
