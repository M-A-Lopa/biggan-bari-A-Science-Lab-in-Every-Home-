extends Control

const WELCOME_SCENE := "res://scenes/welcome/welcome_screen.tscn"
const AppRouter := preload("res://scripts/utilities/app_router.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")

const PENDING_TEACHER_MSG := "এই অ্যাকাউন্টটি এখনো শিক্ষক হিসেবে অনুমোদিত হয়নি। অ্যাডমিন অনুমোদন দিলে আবার লগইন করো।"

static var skip_auto_restore_once: bool = false
static var initial_mode: String = ""
static var initial_role: String = ""

var _mode: String = "login"
var _role: String = "student"
var _busy: bool = false

var _pointer_target: Vector2 = Vector2(0.5, 0.5)
var _pointer_current: Vector2 = Vector2(0.5, 0.5)
var _shader_mat: ShaderMaterial

@onready var _backdrop: TextureRect = %Backdrop
@onready var _role_student_btn: Button = %RoleStudentBtn
@onready var _role_teacher_btn: Button = %RoleTeacherBtn
@onready var _tab_login_btn: Button = %TabLoginBtn
@onready var _tab_reg_btn: Button = %TabRegisterBtn
@onready var _reg_fields: VBoxContainer = %RegisterFields
@onready var _confirm_wrap: VBoxContainer = %ConfirmWrap
@onready var _privacy_box: PanelContainer = %PrivacyBox
@onready var _full_name_edit: LineEdit = %FullNameEdit
@onready var _school_edit: LineEdit = %SchoolEdit
@onready var _class_wrap: VBoxContainer = %ClassWrap
@onready var _class_option: OptionButton = %ClassOption
@onready var _guardian_label: Label = %GuardianLabel
@onready var _guardian_edit: LineEdit = %GuardianEdit
@onready var _email_hint: Label = %EmailHint
@onready var _email_edit: LineEdit = %EmailEdit
@onready var _password_edit: LineEdit = %PasswordEdit
@onready var _confirm_edit: LineEdit = %ConfirmPasswordEdit
@onready var _privacy_check: CheckBox = %PrivacyCheck
@onready var _status_label: Label = %StatusLabel
@onready var _submit_btn: Button = %SubmitBtn
@onready var _reset_btn: Button = %ResetBtn
@onready var _back_link: Button = %BackLink


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_shader_mat = _backdrop.material as ShaderMaterial

	_privacy_box.add_theme_stylebox_override(
		"panel",
		BBTheme.style_box(BBTheme.PASTEL_BLUE, BBTheme.BORDER_SOFT, 1, 2, 10, 10, 8)
	)

	_class_option.clear()
	_class_option.add_item("৯ম শ্রেণি", 9)
	_class_option.add_item("১০ম শ্রেণি", 10)
	_class_option.select(0)

	_role_student_btn.pressed.connect(func(): _set_role("student"))
	_role_teacher_btn.pressed.connect(func(): _set_role("teacher"))
	_tab_login_btn.pressed.connect(func(): _set_mode("login"))
	_tab_reg_btn.pressed.connect(func(): _set_mode("register"))
	_submit_btn.pressed.connect(_on_submit_pressed)
	_reset_btn.pressed.connect(_on_reset_pressed)
	_back_link.pressed.connect(_on_back_pressed)

	set_process(true)
	set_process_input(true)

	var start_mode := initial_mode if initial_mode != "" else "login"
	var start_role := initial_role if initial_role != "" else "student"
	initial_mode = ""
	initial_role = ""
	_set_role(start_role)
	_set_mode(start_mode)

	if skip_auto_restore_once:
		skip_auto_restore_once = false
	elif SupabaseClient.has_saved_session() and AppRouter.current_dashboard() != "":
		_go_to_dashboard_deferred()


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
	_pointer_current = _pointer_current.lerp(_pointer_target, clamp(delta * 5.0, 0.0, 1.0))
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pointer", _pointer_current)


func _go_to_dashboard_deferred() -> void:
	call_deferred("_navigate_to_dashboard")


func _navigate_to_dashboard() -> void:
	var target := AppRouter.current_dashboard()
	if target == "":
		_show_status(PENDING_TEACHER_MSG, true)
		return
	get_tree().change_scene_to_file(target)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(WELCOME_SCENE)


func _set_role(role: String) -> void:
	_role = role
	var is_teacher := (role == "teacher")

	_class_wrap.visible = not is_teacher
	_privacy_box.visible = not is_teacher
	_privacy_check.visible = not is_teacher

	if is_teacher:
		_guardian_label.text = "মোবাইল নম্বর"
		_guardian_edit.placeholder_text = "০১XXXXXXXXX"
		_email_hint.text = "অ্যাকাউন্ট যাচাই ও অ্যাডমিন অনুমোদনের বার্তা এই ইমেইলে যাবে।"
	else:
		_guardian_label.text = "অভিভাবকের যোগাযোগ (লগইন ইমেইল থেকে আলাদা)"
		_guardian_edit.placeholder_text = "অভিভাবকের নাম ও ফোন/ইমেইল"
		_email_hint.text = "সতর্কতা: অ্যাকাউন্ট যাচাই ও পাসওয়ার্ড রিসেটের মেইল এই ইমেইলেই যাবে।"

	_apply_role_styles()


func _apply_role_styles() -> void:
	var is_teacher := (_role == "teacher")
	BBTheme.apply_pastel_btn(_role_student_btn, "mint" if not is_teacher else "butter")
	BBTheme.apply_pastel_btn(_role_teacher_btn, "mint" if is_teacher else "butter")


func _set_mode(mode: String) -> void:
	_mode = mode
	var is_reg := (mode == "register")
	_reg_fields.visible = is_reg
	_confirm_wrap.visible = is_reg
	_reset_btn.visible = not is_reg
	_submit_btn.text = "নিবন্ধন করো" if is_reg else "লগইন করো"
	_status_label.text = ""
	BBTheme.apply_pastel_btn(_tab_login_btn, "peach" if not is_reg else "butter")
	BBTheme.apply_pastel_btn(_tab_reg_btn, "peach" if is_reg else "butter")
	BBTheme.apply_pastel_btn(_submit_btn, "peach")


func _validate_mobile(s: String) -> bool:
	var trimmed := s.strip_edges()
	if trimmed.length() < 10:
		return false
	var digit_count := 0
	for ch in trimmed:
		if ch >= "0" and ch <= "9":
			digit_count += 1
		elif ch == "+" or ch == "-" or ch == " ":
			continue
		else:
			return false
	return digit_count >= 10


func validate_registration_inputs() -> Dictionary:
	var full_name := _full_name_edit.text.strip_edges()
	var school_name := _school_edit.text.strip_edges()
	var contact := _guardian_edit.text.strip_edges()
	var email := _email_edit.text.strip_edges()
	var pass1 := _password_edit.text
	var pass2 := _confirm_edit.text

	if full_name.length() < 2:
		return {"ok": false, "error": "তোমার পূর্ণ নাম লেখো।"}
	if school_name.length() < 2:
		return {"ok": false, "error": "স্কুলের নাম লেখো।"}

	if _role == "teacher":
		if not _validate_mobile(contact):
			return {"ok": false, "error": "সঠিক মোবাইল নম্বর দাও (১১ অঙ্ক)।"}
	else:
		if contact.length() < 3:
			return {"ok": false, "error": "অভিভাবকের নাম ও ফোন/ইমেইল আলাদাভাবে লেখো।"}

	if not ("@" in email and "." in email):
		return {"ok": false, "error": "সঠিক ইমেইল ঠিকানা দাও।"}
	if pass1.length() < 6:
		return {"ok": false, "error": "পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।"}
	if pass1 != pass2:
		return {"ok": false, "error": "দুটি পাসওয়ার্ড মেলেনি।"}
	if _role != "teacher" and not _privacy_check.button_pressed:
		return {"ok": false, "error": "এগিয়ে যেতে গোপনীয়তা নীতিতে টিক দাও।"}

	return {"ok": true}


func _on_submit_pressed() -> void:
	if _busy:
		return
	if _mode == "register":
		var v := validate_registration_inputs()
		if not v["ok"]:
			_show_status(v["error"], true)
			return
		_set_busy(true, "অ্যাকাউন্ট তৈরি হচ্ছে...")
		var res: Dictionary
		if _role == "teacher":
			res = await SupabaseClient.sign_up_teacher(
				_full_name_edit.text,
				_email_edit.text,
				_school_edit.text,
				_guardian_edit.text,
				_password_edit.text,
				true
			)
		else:
			var grade := _class_option.get_selected_id()
			res = await SupabaseClient.sign_up_student(
				_full_name_edit.text,
				_email_edit.text,
				_school_edit.text,
				grade,
				_guardian_edit.text,
				_password_edit.text,
				_privacy_check.button_pressed
			)
		_set_busy(false)
		if res["ok"]:
			if _role == "teacher":
				SupabaseClient.logout()
			if res.get("needs_email_verify", false) or _role == "teacher":
				_show_status(res["message_bn"], false)
				_set_mode("login")
				_status_label.text = res["message_bn"]
			else:
				_navigate_to_dashboard()
		else:
			_show_status(res["message_bn"], true)
	else:
		var email := _email_edit.text.strip_edges()
		var pwd := _password_edit.text
		if not ("@" in email) or pwd.length() < 6:
			_show_status("সঠিক ইমেইল এবং কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দাও।", true)
			return
		_set_busy(true, "লগইন হচ্ছে...")
		var res: Dictionary = await SupabaseClient.sign_in_student(email, pwd)
		_set_busy(false)
		if res["ok"]:
			var role := str(LocalDB.get_profile().get("role", "student"))
			if _role == "teacher" and not AppRouter.is_teacher_role(role):
				SupabaseClient.logout()
				_show_status(PENDING_TEACHER_MSG, true)
				return
			_navigate_to_dashboard()
		else:
			_show_status(res["message_bn"], true)


func _on_reset_pressed() -> void:
	if _busy:
		return
	var email := _email_edit.text.strip_edges()
	if not ("@" in email and "." in email):
		_show_status("আগে ওপরে তোমার লগইন ইমেইল ঠিকানাটি লেখো।", true)
		return
	_set_busy(true, "রিসেট ইমেইল পাঠানো হচ্ছে...")
	var res: Dictionary = await SupabaseClient.send_password_reset(email)
	_set_busy(false)
	_show_status(res["message_bn"], not res["ok"])


func _set_busy(busy: bool, msg: String = "") -> void:
	_busy = busy
	_submit_btn.disabled = busy
	if msg != "":
		_show_status(msg, false)


func _show_status(msg: String, is_error: bool) -> void:
	_status_label.text = msg
	_status_label.add_theme_color_override(
		"font_color",
		Color("B4441F") if is_error else Color("2E7D32")
	)
