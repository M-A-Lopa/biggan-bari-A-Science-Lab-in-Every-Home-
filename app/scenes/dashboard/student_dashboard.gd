extends Control

const WELCOME_SCENE := "res://scenes/welcome/welcome_screen.tscn"
const MISSION_SCENE := "res://scenes/chapter_missions/parle_thekao_screen.tscn"
const LAB_SCENE := "res://scenes/virtual_lab/lab_screen.tscn"
const BONDHU_CHAT := preload("res://scenes/bondhu_bot/bondhu_chat.tscn")
const PROGRESS_SCENE := "res://scenes/dashboard/student_analytics.tscn"
const MISTAKES_SCENE := "res://scenes/dashboard/error_notebook.tscn"
const MAIL_SCENE := "res://scenes/dashboard/mailbox.tscn"
const SETTINGS_SCENE := "res://scenes/dashboard/student_settings.tscn"
const JOURNEY_SCENE := "res://scientist_journey/scenes/ui/journey_page.tscn"
const Mail := preload("res://scripts/progress/student_mail.gd")
const Analytics := preload("res://scripts/progress/student_analytics.gd")
const BBTheme := preload("res://scripts/utilities/bb_theme.gd")

const CLASS_BN := {
	9: "৯ম শ্রেণি",
	10: "১০ম শ্রেণি",
}

@onready var _name_class_label: Label = %NameClassLabel
@onready var _avatar_label: Label = %AvatarLabel
@onready var _toast_holder: CenterContainer = %ToastHolder
@onready var _toast_label: Label = %ToastLabel

@onready var _progress_item: Button = %ProgressItem
@onready var _mission_item: Button = %MissionItem
@onready var _lab_item: Button = %LabItem
@onready var _adventure_item: Button = %AdventureItem
@onready var _mailbox_item: Button = %MailboxItem
@onready var _mistakes_item: Button = %MistakesItem
@onready var _bondhu_item: Button = %BondhuItem
@onready var _settings_item: Button = %SettingsItem
@onready var _logout_item: Button = %LogoutItem

var _toast_tween: Tween


func _ready() -> void:
	BBTheme.apply_base_theme(self)
	_refresh_profile()

	_progress_item.pressed.connect(func(): get_tree().change_scene_to_file(PROGRESS_SCENE))
	_refresh_progress_badge()
	SupabaseClient.progress_downloaded.connect(_refresh_progress_badge)
	_mission_item.pressed.connect(func(): get_tree().change_scene_to_file(MISSION_SCENE))
	_lab_item.pressed.connect(func(): get_tree().change_scene_to_file(LAB_SCENE))
	_adventure_item.pressed.connect(func(): get_tree().change_scene_to_file(JOURNEY_SCENE))
	_mailbox_item.pressed.connect(func(): get_tree().change_scene_to_file(MAIL_SCENE))
	_mistakes_item.pressed.connect(func(): get_tree().change_scene_to_file(MISTAKES_SCENE))
	_bondhu_item.pressed.connect(_open_bondhu_chat)
	_settings_item.pressed.connect(func(): get_tree().change_scene_to_file(SETTINGS_SCENE))
	_logout_item.pressed.connect(_on_logout_pressed)

	SupabaseClient.inbox_updated.connect(_refresh_mail_badge)
	_refresh_mail_badge()
	SupabaseClient.sync_student()

	if SupabaseClient.has_signal("profile_synced"):
		SupabaseClient.profile_synced.connect(func(_ok, _prof): _refresh_profile())


## A new chat every time, so it always starts with the greeting.
func _open_bondhu_chat() -> void:
	if has_node("BondhuChat"):
		return
	var chat := BONDHU_CHAT.instantiate()
	add_child(chat)
	chat.closed.connect(chat.queue_free)


func _refresh_profile() -> void:
	var profile: Dictionary = LocalDB.get_profile()
	var full_name := str(profile.get("full_name", "")).strip_edges()
	var grade_val := int(profile.get("class_grade", 9))
	if full_name == "":
		full_name = "শিক্ষার্থী"

	var class_text: String = CLASS_BN.get(grade_val, str(grade_val) + " শ্রেণি")
	_name_class_label.text = "%s · %s" % [full_name, class_text]

	var first_char := full_name.substr(0, 1)
	if first_char == "":
		first_char = "শ"
	_avatar_label.text = first_char


## Badge on আমার অগ্রগতি and ভুলের ঝুলি: how many Error Notebook topics still need revising.
func _refresh_progress_badge() -> void:
	var topics := Analytics.build_topics(LocalDB.get_errors(), LocalDB.get_topic_revisions(), {}, {}, {})
	var n := Analytics.revisit_topics(topics).size()
	for item in [_progress_item, _mistakes_item]:
		item.set("badge_text", BanglaUtils.to_bangla_digits(n) if n > 0 else "")


## Badge on ডাকবাক্স: letters from the teacher not opened yet.
func _refresh_mail_badge() -> void:
	var n := Mail.unread_count()
	_mailbox_item.set("badge_text", BanglaUtils.to_bangla_digits(n) if n > 0 else "")


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_holder.visible = true
	_toast_holder.modulate = Color(1, 1, 1, 0)

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_holder, "modulate", Color(1, 1, 1, 1), 0.15)
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast_holder, "modulate", Color(1, 1, 1, 0), 0.25)
	_toast_tween.tween_callback(func(): _toast_holder.visible = false)


func _on_logout_pressed() -> void:
	if SupabaseClient.has_method("logout"):
		SupabaseClient.logout()
	elif LocalDB.has_method("clear_session_tokens"):
		LocalDB.clear_session_tokens()
	get_tree().change_scene_to_file(WELCOME_SCENE)
