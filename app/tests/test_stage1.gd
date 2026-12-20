extends SceneTree
## Headless Stage 1 automated verification script.
## Run: godot_console --headless --path app --script res://tests/test_stage1.gd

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
	var bangla := root.get_node("BanglaUtils")
	var loader := root.get_node("ContentLoader")
	var db := root.get_node("LocalDB")

	# 1. ContentLoader checks
	var counts: Dictionary = loader.get_summary_counts()
	_assert(counts["chapters"] == 4, "4 chapters metadata loaded")
	_assert(counts["scenes"] == 21, "21 mission scenes loaded")
	_assert(counts["challenges"] == 59, "59 mission challenges loaded")
	_assert(counts["questions"] == 119, "119 folafol questions loaded")
	_assert(counts["verifications"] == 123, "123 verifications loaded")
	_assert(counts["formulas"] == 48, "48 formulas loaded")
	_assert(counts["concepts"] == 68, "68 concepts loaded")
	_assert(counts["misconceptions"] == 39, "39 misconceptions loaded")
	_assert(counts["labs"] == 5, "5 labs loaded")
	_assert(counts["lab_parameters"] == 35, "35 lab parameters loaded")
	_assert(counts["bot_examples"] == 343, "343 bot examples loaded")

	var ch1_scenes: Array = loader.get_scenes_for_chapter("PHY_CH01")
	_assert(ch1_scenes.size() == 4, "Chapter 1 has 4 scenes")
	var sc1_challenges: Array = loader.get_challenges_for_scene("PHY_CH01_SC01")
	_assert(sc1_challenges.size() > 0, "PHY_CH01_SC01 has challenges")
	var first_ch_id: String = sc1_challenges[0]["challenge_id"]
	var hints: Array = loader.get_hints_for_challenge(first_ch_id)
	_assert(hints.size() == 3 and hints[0] != "" and hints[2] != "", "Challenge has 3 non-empty hints")
	var ver: Dictionary = loader.get_verification_for(first_ch_id)
	_assert(not ver.is_empty(), "Verification lookup works for challenge")

	# Check Stage 0 Ch3 Gazipur Satellite-1 exit scene loaded
	var sc6: Dictionary = loader.scenes_by_id.get("PHY_CH03_SC06", {})
	_assert(sc6.get("environment_type", "") == "satellite_ground_station", "Ch3 exit scene is Gazipur satellite ground station")

	# 2. Bangla display & number conversion checks
	_assert(bangla.to_bangla_digits(3400) == "৩৪০০", "3400 -> ৩৪০০")
	_assert(bangla.to_latin_digits("৩৪০০") == "3400", "৩৪০০ -> 3400")
	_assert(bangla.format_quantity_bn(3400, "মিটার", -1, true) == "৩,৪০০ মিটার", "3400 m -> ৩,৪০০ মিটার")
	var parsed: Dictionary = bangla.parse_student_number_and_unit("৯.৮ m/s²")
	_assert(parsed["ok"] and is_equal_approx(parsed["value"], 9.8) and parsed["unit"] == "m/s²", "Parse Bangla float + Latin unit")
	var neg_parsed: Dictionary = bangla.parse_student_number_and_unit("−৫.৫ m/s")
	_assert(neg_parsed["ok"] and is_equal_approx(neg_parsed["value"], -5.5), "Parse Bangla Unicode minus float")
	_assert(bangla.get_bangla_font() != null, "Bangla font (Baloo Da 2 + Hind Siliguri fallback) loads")

	# 3. LocalDB SQLite tests on isolated test DB
	var test_db_path := "user://test_stage1_isolated.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(test_db_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_db_path + suffix))

	_assert(db.open_database(test_db_path), "Open isolated test LocalDB (" + db.storage_backend + ")")
	var chs: Array = db.get_all_chapter_progress()
	_assert(chs.size() == 4, "Seeded 4 chapter_progress rows")
	_assert(int(chs[0]["unlocked"]) == 1 and int(chs[1]["unlocked"]) == 0, "Ch1 unlocked, Ch2 locked by default")

	var ok_prof: bool = db.upsert_profile({
		"user_id": "stu-001",
		"full_name": "নুসরাত জাহান",
		"login_email": "guardian@example.com",
		"guardian_contact": "01700000000",
		"school_name": "মিরপুর সরকারি উচ্চ বিদ্যালয়",
		"class_grade": 9,
		"role": "student",
		"consent_marked": 0,
		"privacy_accepted": 1,
	})
	_assert(ok_prof, "Upsert student profile in SQLite")

	var att_uuid: String = db.record_attempt({
		"source_type": "mission",
		"activity_id": first_ch_id,
		"chapter_id": "PHY_CH01",
		"concept_id": "PHY_CH01_C001",
		"submitted_answer": "999",
		"normalized_value": "999",
		"submitted_unit": "m",
		"accepted_answer": "150 m",
		"is_correct": false,
		"error_category": "calculation_error",
		"explanation_bn": "স্প্যানের সংখ্যা ও দৈর্ঘ্য আবার দেখো।",
		"hints_used": 2,
	})
	_assert(att_uuid.length() == 36, "Wrong attempt saved with UUIDv4")

	var errs: Array = db.get_errors("PHY_CH01")
	_assert(errs.size() == 1 and errs[0]["activity_id"] == first_ch_id, "Wrong attempt auto-logged to errors table")

	# Consent not marked -> uploadable sync queue should return empty!
	_assert(db.get_pending_sync_events(true).size() == 0, "Sync queue blocks upload before consent_marked=1")
	# Mark consent = 1 -> uploadable sync queue returns queued events!
	db.upsert_profile({"consent_marked": 1})
	var pending: Array = db.get_pending_sync_events(true)
	_assert(pending.size() == 2, "Sync queue exposes 2 events (attempt + error) after consent_marked=1")
	db.mark_sync_acked(pending[0]["event_uuid"])
	_assert(db.get_pending_sync_events(true).size() == 1, "mark_sync_acked marks only acked event")

	# Reopen DB to verify persistence
	_assert(db.open_database(test_db_path), "Reopen SQLite DB cleanly")
	_assert(db.get_profile().get("full_name", "") == "নুসরাত জাহান", "Bangla profile persists across reopen")
	_assert(db.get_errors("PHY_CH01").size() == 1, "Errors persist across reopen")

	db.close_database()
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(test_db_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_db_path + suffix))

	if _failures.size() > 0:
		push_error("STAGE 1 TESTS FAILED: " + str(_failures.size()) + " failure(s)")
		quit(1)
	else:
		print("ALL STAGE 1 TESTS PASSED!")
		quit(0)
