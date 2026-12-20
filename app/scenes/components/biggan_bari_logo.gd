extends Control

@export var float_amplitude: float = 6.0
@export var float_duration: float = 2.0
@export var autoplay: bool = true

@onready var _texture_rect: TextureRect = $LogoRect

var _tween: Tween


func _ready() -> void:
	if autoplay:
		start_float()


func start_float() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_loops()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "position:y", -float_amplitude, float_duration).as_relative()
	_tween.tween_property(self, "position:y", float_amplitude, float_duration).as_relative()


func stop_float() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func set_logo_size(target: Vector2) -> void:
	if _texture_rect == null:
		return
	_texture_rect.custom_minimum_size = target
	_texture_rect.size = target
	_texture_rect.position = -target * 0.5
