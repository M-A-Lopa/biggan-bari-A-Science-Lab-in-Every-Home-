extends SceneTree
## Headless check for the student progress page (আমার অগ্রগতি).
## Run: godot --headless --path app -s res://tests/test_student_analytics.gd

const Analytics := preload("res://scripts/progress/student_analytics.gd")
var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)
	else:
		print("PASS: ", msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var db := root.get_node("LocalDB")
	var path := "user://test_student_analytics.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	_assert(db.open_database(path), "open isolated LocalDB (" + db.storage_backend + ")")
	db.upsert_profile({"user_id": "u1", "full_name": "মেহরিন", "class_grade": 9, "role": "student"})

	# --- Error Notebook -> topics ---
	var concept_a := str(root.get_node("ContentLoader").concepts[0]["concept_id"])
	var concept_b := str(root.get_node("ContentLoader").concepts[1]["concept_id"])
	for i in 3:
		db.record_attempt({"activity_id": "X%d" % i, "chapter_id": "PHY_CH01", "concept_id": concept_a, "is_correct": false, "submitted_answer": "5"})
	db.record_attempt({"activity_id": "Y", "chapter_id": "PHY_CH01", "concept_id": concept_b, "is_correct": false})
	db.record_attempt({"activity_id": "Z", "chapter_id": "PHY_CH01", "concept_id": concept_b, "is_correct": true})
	var cl := root.get_node("ContentLoader")
	var topics := Analytics.build_topics(db.get_errors(), db.get_topic_revisions(), cl.concepts_by_id, cl.misconceptions_by_id, cl.chapters_by_id)
	_assert(topics.size() == 2, "two topics from four mistakes")
	_assert(topics[0]["topic_id"] == concept_a and int(topics[0]["open"]) == 3, "most-mistaken topic first")
	_assert(topics[0]["frequent"] and not topics[1]["frequent"], "frequent flag at 2+ mistakes")
	_assert(str(topics[0]["name_bn"]) != concept_a, "topic shows Bangla concept name")

	# --- Tick: topic leaves the revisit list ---
	_assert(db.set_topic_revised(concept_a, "PHY_CH01", topics[0]["open_error_uuids"], true), "tick saved")
	topics = Analytics.build_topics(db.get_errors(), db.get_topic_revisions(), {}, {}, {})
	_assert(Analytics.revisit_topics(topics).size() == 1, "ticked topic left revisit list")
	_assert(Analytics.revised_topics(topics).size() == 1, "ticked topic counted as revised")

	# --- New mistake in the same topic: it comes back ---
	db.record_attempt({"activity_id": "X9", "chapter_id": "PHY_CH01", "concept_id": concept_a, "is_correct": false})
	topics = Analytics.build_topics(db.get_errors(), db.get_topic_revisions(), {}, {}, {})
	var a_topic: Dictionary = topics.filter(func(t): return t["topic_id"] == concept_a)[0]
	_assert(a_topic["needs_revision"] and a_topic["reappeared"] and int(a_topic["open"]) == 1, "new mistake reopens ticked topic")

	# --- Undo tick ---
	db.set_topic_revised(concept_b, "PHY_CH01", topics.filter(func(t): return t["topic_id"] == concept_b)[0]["open_error_uuids"], true)
	topics = Analytics.build_topics(db.get_errors(), db.get_topic_revisions(), {}, {}, {})
	var b_topic: Dictionary = topics.filter(func(t): return t["topic_id"] == concept_b)[0]
	db.set_topic_revised(concept_b, "PHY_CH01", b_topic["all_error_uuids"], false)
	topics = Analytics.build_topics(db.get_errors(), db.get_topic_revisions(), {}, {}, {})
	b_topic = topics.filter(func(t): return t["topic_id"] == concept_b)[0]
	_assert(b_topic["needs_revision"] and not b_topic["reappeared"], "undo puts topic back without 'again' flag")
	var q: Array = db.get_pending_sync_events(false).filter(func(e): return e["event_type"] == "topic_revised")
	_assert(q.size() == 3, "each tick/untick queued for sync")

	# --- Missions ---
	db.update_chapter_progress("PHY_CH01", {"mission_completed": 1, "mission_started": 1})
	db.upsert_mission_scene_progress("PHY_CH02_SC01", "PHY_CH02", true, 3, 3)
	var ms := Analytics.mission_summary(cl.chapters_meta, db.get_all_chapter_progress(), db.get_all_mission_progress(), cl.scenes_by_chapter)
	_assert(int(ms["completed"]) == 1 and int(ms["total"]) == 4, "missions 1/4")
	_assert(ms["chapters"][1]["state"] == "in_progress" and int(ms["chapters"][1]["scenes_done"]) == 1, "chapter 2 in progress 1 scene")
	_assert(ms["chapters"][2]["state"] == "locked", "chapter 3 locked")

	# --- Weekly assignments (Bangladesh week Sat-Fri, UTC+6) ---
	# 2026-12-18 is a Friday. Week = Sat 12-12 .. Fri 12-18.
	var now := int(Time.get_unix_time_from_datetime_string("2026-12-17T22:50:00"))
	var wb := Analytics.week_bounds(now + 360 * 60)
	_assert(wb[0] == "2026-12-12" and wb[1] == "2026-12-18", "week bounds Sat-Fri: " + str(wb))
	var rows := [
		{"status": "assigned", "assignments": {"id": "a1", "title_bn": "সরল দোলক", "due_at": "2026-12-18T17:00:00+00:00"}},
		{"status": "submitted", "assignments": {"id": "a2", "title_bn": "ঘর্ষণ", "due_at": "2026-12-16T10:00:00+06:00"}},
		{"status": "assigned", "assignments": {"id": "a3", "title_bn": "পুরনো", "due_at": "2026-12-10T10:00:00Z"}},
		{"status": "reviewed", "assignments": {"id": "a4", "title_bn": "পুরনো জমা", "due_at": "2026-12-10T10:00:00Z"}},
		{"status": "assigned", "assignments": {"id": "a5", "title_bn": "পরের সপ্তাহ", "due_at": "2026-12-18T19:00:00Z"}},
		{"status": "assigned", "assignments": {"id": "a6", "title_bn": "no date", "due_at": null}},
	]
	var w := Analytics.weekly_assignments(rows, now, 360)
	var ids: Array = w["items"].map(func(i): return i["assignment_id"])
	_assert(ids == ["a3", "a2", "a1", "a6"], "weekly list keeps this week + overdue + open work with no due date: " + str(ids))
	_assert(w["items"][0]["state"] == "late" and w["items"][1]["state"] == "submitted" and w["items"][2]["state"] == "pending", "assignment states")
	_assert(int(w["done"]) == 1, "one done this week")

	# --- Journey ---
	_assert(int(Analytics.journey_summary(db.get_journey_completed())["completed"]) == 0, "journey 0/4")
	db.mark_journey_milestone("SJ_M1")
	_assert(int(Analytics.journey_summary(db.get_journey_completed())["completed"]) == 1, "journey milestone saved")

	# --- Scene renders ---
	var scene: Control = load("res://scenes/dashboard/student_analytics.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var ticks := scene.find_children("Tick", "Button", true, false)
	_assert(ticks.size() == 2, "tracker shows two tick buttons, got %d" % ticks.size())
	(ticks[0] as Button).emit_signal("pressed")
	await process_frame
	_assert(scene.find_children("Tick", "Button", true, false).size() == 1, "tick removes topic from open list")
	var toggle := scene.find_child("RevisedToggle", true, false) as Button
	_assert(toggle != null, "revised section toggle shown")
	scene.queue_free()

	var dash: Control = load("res://scenes/dashboard/student_dashboard.tscn").instantiate()
	root.add_child(dash)
	await process_frame
	_assert(str(dash.get_node("%ProgressItem").get("badge_text")) != "", "progress item shows revisit badge")
	dash.queue_free()
	await process_frame

	if _failures.is_empty():
		print("ALL STUDENT ANALYTICS TESTS PASSED")
		quit(0)
	else:
		print("FAILED: ", _failures)
		quit(1)
