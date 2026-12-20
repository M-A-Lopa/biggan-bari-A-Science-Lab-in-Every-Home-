extends Control
## Bondhu Bot hovering over a screen with his own speech bubble. Tap him to get `tapped`.
## Put it in any plain Control; with keep_on_screen he stays visible while the page scrolls.

signal tapped

const BBTheme := preload("res://scripts/utilities/bb_theme.gd")
const UI := preload("res://scripts/utilities/dash_ui.gd")

## Lines the bubble takes turns showing.
@export var messages: PackedStringArray = ["কিছু বুঝতে চাও?\nআমাকে জিজ্ঞেস করো!"]
@export var message_seconds := 5.0
@export var bot_height := 156.0
@export var bob_height := 6.0
@export var keep_on_screen := true
## How far keep_on_screen may raise him. The bubble hides meanwhile, so it covers nothing.
@export var max_raise := 70.0

@onready var _bubble: PanelContainer = %Bubble
@onready var _bubble_text: Label = %BubbleText
@onready var _tail: Polygon2D = %Tail
@onready var _bot: TextureRect = %Bot
@onready var _tap: Button = %TapArea

var _time := 0.0
var _message := 0
var _message_time := 0.0


func _ready() -> void:
	var sb := UI.box(BBTheme.BG_CARD, Color("99C9F0"), 1, 16, 12, 6)
	sb.border_width_bottom = 2
	sb.shadow_color = Color(0.349, 0.294, 0.239, 0.22)
	sb.shadow_size = 9
	sb.shadow_offset = Vector2(0, 6)
	_bubble.add_theme_stylebox_override("panel", sb)
	_bubble_text.add_theme_color_override("font_color", BBTheme.TEXT_PRIMARY)
	_tail.color = BBTheme.BG_CARD
	_tap.pressed.connect(_on_tap)
	_show_message(0)


func _process(delta: float) -> void:
	_time += delta
	_message_time += delta
	if messages.size() > 1 and _message_time >= message_seconds:
		_show_message((_message + 1) % messages.size())
	if keep_on_screen:
		var parent := get_parent_control()
		if parent != null:
			var room := get_viewport_rect().size.y - 8.0 - size.y - parent.global_position.y
			position.y = clampf(room, -max_raise, 0.0)
			var bubble_alpha := 1.0 if position.y > -8.0 else 0.0
			_bubble.modulate.a = move_toward(_bubble.modulate.a, bubble_alpha, delta * 5.0)
			_tail.modulate.a = _bubble.modulate.a
	_layout()


func _layout() -> void:
	var lift := (sin(_time * 1.9) * 0.5 + 0.5) * bob_height
	var bot_size := Vector2(bot_height * _bot.texture.get_width() / _bot.texture.get_height(), bot_height)
	var ground := size.y - 8.0
	_bot.size = bot_size
	_bot.pivot_offset = Vector2(bot_size.x * 0.5, bot_size.y)
	_bot.position = Vector2((size.x - bot_size.x) * 0.5, ground - 5.0 - bot_size.y - lift)
	# The bubble drifts a little behind the bot, so the two read as separate floating things.
	var bubble_lift := (sin(_time * 1.9 - 1.1) * 0.5 + 0.5) * bob_height * 0.7
	var bubble_size := _bubble.get_combined_minimum_size()
	_bubble.size = bubble_size
	_bubble.position = Vector2((size.x - bubble_size.x) * 0.5, ground - bot_height - 15.0 - bob_height - bubble_size.y - bubble_lift)
	_tail.position = _bubble.position + Vector2(bubble_size.x * 0.5, bubble_size.y - 2.0)
	var tap_top := _bubble.position.y if _bubble.visible and _bubble.modulate.a > 0.5 else _bot.position.y
	var tap_width := maxf(bubble_size.x, bot_size.x)
	_tap.position = Vector2((size.x - tap_width) * 0.5, tap_top)
	_tap.size = Vector2(tap_width, ground - tap_top)
	queue_redraw()


## Soft ground shadow: smaller and lighter as he rises.
func _draw() -> void:
	var high := sin(_time * 1.9) * 0.5 + 0.5
	draw_set_transform(Vector2(size.x * 0.5, size.y - 8.0), 0.0, Vector2(1.0, 0.16))
	for i in 4:
		draw_circle(Vector2.ZERO, (44.0 - i * 8.0) * (1.0 - high * 0.14), Color(0.349, 0.294, 0.239, 0.07 - high * 0.02), true, -1.0, true)


func _show_message(index: int) -> void:
	_message = index
	_message_time = 0.0
	if messages.is_empty():
		_bubble.hide()
		_tail.hide()
		return
	_bubble_text.text = messages[index]


func _on_tap() -> void:
	var tw := create_tween()
	tw.tween_property(_bot, "scale", Vector2(1.08, 0.94), 0.07)
	tw.tween_property(_bot, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(tapped.emit)
