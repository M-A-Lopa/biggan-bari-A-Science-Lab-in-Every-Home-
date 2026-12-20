extends SceneTree
## Headless Stage 2 automated verification script:
## - AuthScreen registration validation (Bangla error messages, privacy check, guardian contact)
## - Offline session restore via LocalDB + SupabaseClient.has_saved_session()
## - StudentDashboard renders real LocalDB data (profile, Ch1 open / Ch2-4 locked, errors count)
## - Student profile update (name & school only; role stays student)
## - Logout clears tokens so auto-restore does not trigger

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)
	else:
		print("PASS: ", msg)


func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var db := root.get_node("LocalDB")
	var supa := root.get_node("SupabaseClient")

	var test_db_path := "user://test_stage2_isolated.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(test_db_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_db_path + suffix))
	_assert(db.open_database(test_db_path), "Open isolated Stage 2 LocalDB")

	# 1. Auth screen validation checks
	var auth_scene: PackedScene = load("res://scenes/authentication/auth_screen.tscn")
	var auth: Control = auth_scene.instantiate()
	root.add_child(auth)
	await process_frame

	_assert(not supa.has_saved_session(), "No saved session initially")
	var v1: Dictionary = auth.validate_registration_inputs()
	_assert(not v1["ok"], "Empty registration form fails validation")

	auth.get_node("%FullNameEdit").text = "তানহা ইসলাম"
	auth.get_node("%SchoolEdit").text = "উদয়ন উচ্চ মাধ্যমিক বিদ্যালয়"
	auth.get_node("%GuardianEdit").text = "কামরুল ইসলাম · 01711000000"
	auth.get_node("%EmailEdit").text = "tanha@example.com"
	auth.get_node("%PasswordEdit").text = "secret12"
	auth.get_node("%ConfirmPasswordEdit").text = "secret12"
	auth.get_node("%PrivacyCheck").button_pressed = false
	var v2: Dictionary = auth.validate_registration_inputs()
	_assert(not v2["ok"] and "গোপনীয়তা" in v2["error"], "Privacy checkbox required for registration")

	auth.get_node("%PrivacyCheck").button_pressed = true
	var v3: Dictionary = auth.validate_registration_inputs()
	_assert(v3["ok"], "Complete registration form passes validation")
	auth.queue_free()
	await process_frame

	# 2. Simulate first-login saved session in LocalDB -> offline restore check
	db.upsert_profile({
		"user_id": "11111111-1111-1111-1111-111111111111",
		"full_name": "তানহা ইসলাম",
		"login_email": "tanha@example.com",
		"guardian_contact": "কামরুল ইসলাম · 01711000000",
		"school_name": "উদয়ন উচ্চ মাধ্যমিক বিদ্যালয়",
		"class_grade": 9,
		"role": "student",
		"consent_marked": 0,
		"access_token": "offline-cached-jwt",
		"refresh_token": "offline-cached-refresh",
		"privacy_accepted": 1,
	})
	_assert(supa.has_saved_session(), "Session restore detects saved session offline")

	# Record a sample error to confirm dashboard reads real LocalDB counts
	db.record_attempt({
		"source_type": "mission",
		"activity_id": "PHY_CH01_CH001",
		"chapter_id": "PHY_CH01",
		"submitted_answer": "50",
		"accepted_answer": "150 m",
		"is_correct": false,
		"error_category": "calculation_error",
		"explanation_bn": "উদাহরণ ব্যাখ্যা",
	})

	# 3. Dashboard renders real LocalDB data
	var dash_scene: PackedScene = load("res://scenes/dashboard/student_dashboard.tscn")
	var dash: Control = dash_scene.instantiate()
	root.add_child(dash)
	await process_frame

	_assert(dash.get_node("%StudentNameLabel").text == "তানহা ইসলাম", "Dashboard shows student name from LocalDB")
	_assert("উদয়ন" in dash.get_node("%StudentSchoolLabel").text, "Dashboard shows school from LocalDB")
	_assert("ভুলের ঝুলি (১)" == dash.get_node("%HotbarErrors").text, "Dashboard error badge uses Section 6.4 name + real count")
	_assert("পারলে ঠেকাও!" == dash.get_node("%HotbarMissions").text, "Hotbar missions uses Section 6.4 name")
	_assert("ল্যাবের লঙ্কাকাণ্ড" == dash.get_node("%HotbarLab").text, "Hotbar lab uses Section 6.4 name")
	_assert("ডাকবাক্স" in dash.get_node("%HotbarMail").text, "Hotbar mail uses Section 6.4 name")
	_assert("অপেক্ষমাণ" in dash.get_node("%ConsentChipLabel").text, "Dashboard shows guardian consent pending")
	_assert("অধ্যায় ১" in dash.get_node("%CurrentChapterLabel").text, "Dashboard shows current chapter from LocalDB")

	db.set_cache_json("cached_assignments", [{"id": "a1", "status": "assigned", "assignments": {"experiment_id": "PHY_CH01_L01", "title_bn": "স্লাইড ক্যালিপার্স"}}])
	db.upsert_experiment_progress("PHY_CH01_L01", "PHY_CH01", "completed", true)
	supa.load_cached_inbox()
	dash._refresh_all()
	_assert("ল্যাব: ১/৩" in dash.get_node("%LiveStatsLabel").text and "বাকি কাজ: ১" in dash.get_node("%LiveStatsLabel").text, "LiveStatsLabel shows real experiment and assignment counts")

	var content_vbox: VBoxContainer = dash.get_node("%ContentVBox")
	_assert(content_vbox.get_child_count() == 4, "Dashboard renders 4 chapter cards")
	var ch1_btn: Button = content_vbox.get_child(0).get_child(0).get_child(3)
	var ch2_btn: Button = content_vbox.get_child(1).get_child(0).get_child(3)
	_assert(not ch1_btn.disabled and ch2_btn.disabled, "Ch1 unlocked and Ch2 locked on dashboard")

	var upd: Dictionary = await supa.update_student_name_and_school("তানহা রহমান", "ভিকারুননিসা নূন স্কুল")
	_assert(upd["ok"], "Offline profile update succeeds locally")
	var prof_after: Dictionary = db.get_profile()
	_assert(prof_after["full_name"] == "তানহা রহমান" and prof_after["role"] == "student", "Name updated, role remains student")
	var pending_events: Array = db.get_pending_sync_events(false)
	var has_prof_sync := false
	for ev in pending_events:
		if str(ev.get("event_type", "")) == "profile_updated":
			has_prof_sync = true
	_assert(has_prof_sync, "Offline profile update queued for sync")

	supa.logout()
	_assert(not supa.has_saved_session(), "Logout clears session tokens")
	_assert(supa.cached_assignments.is_empty(), "Logout clears cached assignments")
	dash.queue_free()
	await process_frame

	db.close_database()
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(test_db_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_db_path + suffix))

	if _failures.size() > 0:
		push_error("STAGE 2 TESTS FAILED: " + str(_failures.size()))
		quit(1)
	else:
		print("ALL STAGE 2 GODOT TESTS PASSED!")
		quit(0)
