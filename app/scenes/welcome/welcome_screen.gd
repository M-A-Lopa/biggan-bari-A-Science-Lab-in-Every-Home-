extends Control

const AUTH_SCENE := "res://scenes/authentication/auth_screen.tscn"
const AppRouter := preload("res://scripts/utilities/app_router.gd")
const AUTH_SCRIPT := preload("res://scenes/authentication/auth_screen.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")

@onready var _backdrop: TextureRect = %Backdrop
@onready var _register_btn: Button = %RegisterBtn
@onready var _login_btn: Button = %LoginBtn
@onready var _teacher_link: Button = %TeacherLink
@onready var _continue_btn: Button = %ContinueBtn

var _pointer_target: Vector2 = Vector2(0.5, 0.5)
var _pointer_current: Vector2 = Vector2(0.5, 0.5)
var _shader_mat: ShaderMaterial


func _ready() -> void:
	set_process(true)
	set_process_input(true)

	_shader_mat = _backdrop.material as ShaderMaterial

	BBTheme.apply_base_theme(self)

	_register_btn.pressed.connect(func(): _go_to_auth("register", "student"))
	_login_btn.pressed.connect(func(): _go_to_auth("login", "student"))
	_teacher_link.pressed.connect(func(): _go_to_auth("login", "teacher"))
	_continue_btn.pressed.connect(_on_continue_pressed)

	var has_session: bool = SupabaseClient.has_saved_session() and AppRouter.current_dashboard() != ""
	_continue_btn.visible = has_session
	if has_session:
		BBTheme.apply_pastel_btn(_continue_btn, "peach")
		BBTheme.apply_pastel_btn(_register_btn, "butter")
		BBTheme.apply_pastel_btn(_login_btn, "butter")
	else:
		BBTheme.apply_pastel_btn(_register_btn, "peach")
		BBTheme.apply_pastel_btn(_login_btn, "blue")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_pointer_from_screen(event.position)
	elif event is InputEventScreenDrag:
		_update_pointer_from_screen(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_update_pointer_from_screen(event.position)


func _update_pointer_from_screen(pos: Vector2) -> void:
	var sz := size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	_pointer_target = Vector2(
		clamp(pos.x / sz.x, 0.0, 1.0),
		clamp(pos.y / sz.y, 0.0, 1.0)
	)


func _process(delta: float) -> void:
	_pointer_current = _pointer_current.lerp(_pointer_target, clamp(delta * 6.0, 0.0, 1.0))
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pointer", _pointer_current)


func _go_to_auth(mode: String, role: String = "student") -> void:
	AUTH_SCRIPT.initial_mode = mode
	AUTH_SCRIPT.initial_role = role
	AUTH_SCRIPT.skip_auto_restore_once = true
	get_tree().change_scene_to_file(AUTH_SCENE)


func _on_continue_pressed() -> void:
	var target := AppRouter.current_dashboard()
	if target != "":
		get_tree().change_scene_to_file(target)
