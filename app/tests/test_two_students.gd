extends SceneTree
## Two students share one phone: each sees, changes and uploads only their own work.
## Also checks that progress saved before this rule goes to the student who made it.
## Own databases, stand-in server. Run: godot --headless --path app -s res://tests/test_two_students.gd

const FAKE_SERVER := """extends "res://scripts/sync/supabase_client.gd"
var posts: Array = []
var sign_in_id := ""
func _http_json(method: int, url: String, _headers: PackedStringArray, payload: Variant = null) -> Dictionary:
	if "grant_type=password" in url:
		return {"ok": true, "code": 200, "data": {"access_token": "t", "refresh_token": "r", "expires_in": 3600, "user": {"id": sign_in_id, "user_metadata": {}}}, "error": ""}
	if "/profiles?" in url and method == HTTPClient.METHOD_GET:
		return {"ok": false, "code": 0, "data": {}, "error": "offline"}
	if method == HTTPClient.METHOD_GET:
		return {"ok": true, "code": 200, "data": [], "error": ""}
	posts.append([url, payload])
	return {"ok": true, "code": 201, "data": {}, "error": ""}
"""
const V1_TABLES := [
	"CREATE TABLE chapter_progress (chapter_id TEXT PRIMARY KEY, chapter_number INTEGER NOT NULL, unlocked INTEGER NOT NULL DEFAULT 0, mission_started INTEGER NOT NULL DEFAULT 0, mission_completed INTEGER NOT NULL DEFAULT 0, current_scene_order INTEGER NOT NULL DEFAULT 1, folafol_passed INTEGER NOT NULL DEFAULT 0, best_score_pct REAL NOT NULL DEFAULT 0.0, mastery_pct REAL NOT NULL DEFAULT 0.0, updated_at TEXT NOT NULL DEFAULT '');",
	"CREATE TABLE topic_revisions (topic_id TEXT PRIMARY KEY, chapter_id TEXT NOT NULL DEFAULT '', revised INTEGER NOT NULL DEFAULT 0, revise_count INTEGER NOT NULL DEFAULT 0, revised_at TEXT NOT NULL DEFAULT '', updated_at TEXT NOT NULL DEFAULT '');",
	"CREATE TABLE app_cache (cache_key TEXT PRIMARY KEY, value_json TEXT NOT NULL DEFAULT 'null', updated_at TEXT NOT NULL DEFAULT '');",
	"CREATE TABLE attempts (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id TEXT NOT NULL DEFAULT '', activity_id TEXT);",
	"CREATE TABLE sync_queue (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id TEXT NOT NULL DEFAULT '', sync_status TEXT, created_at TEXT);",
	"INSERT INTO chapter_progress VALUES ('PHY_CH01', 1, 1, 1, 1, 4, 1, 80.0, 80.0, 't');",
	"INSERT INTO topic_revisions VALUES ('C011', 'PHY_CH01', 1, 1, 't', 't');",
	"INSERT INTO app_cache VALUES ('scientist_journey', '{\"completed\":[\"m1\"]}', 't');",
	"INSERT INTO attempts (student_id, activity_id) VALUES ('lopa', 'q1'), ('lopa', 'q2');",
]
var _failures := 0
var _db: Node


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures += 1
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run")


func _fresh(path: String) -> void:
	_db.close_database()
	for f in [path, path + ".json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _open_fallback(path: String) -> void:
	_db.close_database()
	_db.db_path = path
	_db.storage_backend = "json_fallback"
	_db._fallback_path = path + ".json"
	_db._load_fallback_store()
	_db.is_open = true
	_db._seed_default_chapters()


func _work() -> void:
	_db.record_attempt({"activity_id": "q1", "chapter_id": "PHY_CH01", "concept_id": "C1", "is_correct": false})
	_db.save_assessment_result({"chapter_id": "PHY_CH01", "score_pct": 80.0, "passed": true})
	_db.update_chapter_progress("PHY_CH01", {"mission_started": 1, "mission_completed": 1})
	_db.upsert_mission_scene_progress("SC1", "PHY_CH01", true, 3, 3)
	_db.upsert_experiment_progress("L1", "PHY_CH01", "completed", true)
	_db.record_ai_detection("কারণ", {"source": "why_box"}, {"status": "confident", "misconception_id": "M1"})
	_db.set_topic_revised("C9", "PHY_CH01", [], true)
	_db.mark_journey_milestone("m1")


func _is_new(label: String) -> void:
	_assert(_db.get_errors().is_empty() and _db.get_ai_detections().is_empty() and _db.get_assessment_attempts().is_empty(), label + ": no mistakes or results")
	_assert(_db.get_topic_revisions().is_empty() and _db.get_student_misconceptions().is_empty(), label + ": no revision ticks or misconceptions")
	_assert(_db.get_all_mission_progress().is_empty() and _db.get_experiment_progress("L1").is_empty() and _db.get_completed_experiments_count() == 0, label + ": no missions or labs")
	_assert(_db.get_journey_completed().is_empty(), label + ": no journey milestones")
	var chapters: Array = _db.get_all_chapter_progress()
	_assert(chapters.size() == 4 and chapters.map(func(c): return int(c["unlocked"])) == [1, 0, 0, 0] and int(chapters[0]["folafol_passed"]) == 0, label + ": only Chapter 1 is open, with no score")


func _has_work(label: String) -> void:
	_assert(_db.get_errors().size() == 1 and _db.get_ai_detections().size() == 1 and _db.get_assessment_attempts().size() == 1, label + ": mistakes and results are back")
	_assert(_db.get_topic_revisions().has("C9") and _db.get_student_misconceptions().size() == 1 and _db.get_journey_completed() == ["m1"], label + ": ticks, misconceptions and journey are back")
	_assert(_db.get_all_mission_progress().size() == 1 and _db.get_completed_experiments_count() == 1, label + ": missions and labs are back")
	_assert(int(_db.get_chapter_progress("PHY_CH01")["folafol_passed"]) == 1 and int(_db.get_chapter_progress("PHY_CH02")["unlocked"]) == 1, label + ": chapters are back")


func _two_students(store: String) -> void:
	_db.upsert_profile({"user_id": "lopa", "role": "student", "consent_marked": 1})
	_work()
	var lopa_journey: String = _db.journey_save_path()
	_db.upsert_profile({"user_id": "alom", "role": "student", "consent_marked": 1})
	_is_new(store + ", second student")
	_assert(_db.journey_save_path() != lopa_journey, store + ": each student has a journey save of their own")
	_assert(_db.get_pending_sync_events(true).is_empty(), store + ": the first student's work does not wait under the second")
	_db.update_chapter_progress("PHY_CH01", {"mission_started": 1})
	var sent: Dictionary = JSON.parse_string(str(_db.get_pending_sync_events(true)[0]["payload_json"]))
	_assert(sent["mastery_pct"] == 0.0 and not sent["folafol_passed"] and not sent["mission_completed"], store + ": opening a chapter uploads no borrowed scores")
	_db.upsert_profile({"user_id": "lopa"})
	_has_work(store + ", first student again")


func _run() -> void:
	_db = root.get_node("LocalDB")
	var path := "user://test_two_students.db"
	_fresh(path)
	_db.open_database(path)
	_two_students(_db.storage_backend)

	# Signing in as someone else: a waiting name change and consent stay with their owner.
	var server := GDScript.new()
	server.source_code = FAKE_SERVER
	server.reload()
	var client: Node = server.new()
	root.add_child(client)
	_db.upsert_profile({"user_id": "lopa", "full_name": "লোপা", "school_name": "ক", "consent_marked": 1})
	_db.enqueue_sync_event("profile_updated", "profile", {"full_name": "লোপা", "school_name": "ক"})
	client.sign_in_id = "alom"
	await client.sign_in_student("alom@example.test", "secret1")
	await client.flush_pending_profile_updates()
	_assert(client.posts.is_empty(), "the first student's new name is not sent to the second's account")
	_assert(int(_db.get_profile()["consent_marked"]) == 0 and str(_db.get_profile()["full_name"]) == "", "consent and name are not inherited at sign-in")
	client.queue_free()

	_fresh(path)
	_open_fallback(path)
	_two_students("json_fallback")

	# Version 1 file: everything belongs to the student who did the work, whoever is signed in now.
	_fresh(path)
	if ClassDB.class_exists("SQLite"):
		var old: Variant = ClassDB.instantiate("SQLite")
		old.set("path", path)
		old.call("open_db")
		for sql in V1_TABLES:
			old.call("query", sql)
		old.call("close_db")
		for i in 2:  # the second opening must change nothing
			_db.open_database(path)
			_db.upsert_profile({"user_id": "alom", "role": "student"})
			_is_new("old SQLite file, opening %d" % (i + 1))
			_db.upsert_profile({"user_id": "lopa"})
			_assert(_db.get_chapter_progress("PHY_CH01")["mastery_pct"] == 80.0 and _db.get_topic_revisions().has("C011") and _db.get_journey_completed() == ["m1"], "old SQLite file: the progress went to its owner")
	_fresh(path)
	var f := FileAccess.open(path + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema_version": 1, "profile": {"user_id": "lopa", "role": "student"}, "chapter_progress": {"PHY_CH01": {"chapter_id": "PHY_CH01", "chapter_number": 1, "unlocked": 1, "mission_started": 1, "mission_completed": 1, "current_scene_order": 4, "folafol_passed": 1, "best_score_pct": 80.0, "mastery_pct": 80.0, "updated_at": "t"}}, "mission_progress": {}, "attempts": [], "errors": [], "sync_queue": [], "next_id": {"attempts": 1, "errors": 1, "sync_queue": 1}}))
	f.close()
	_open_fallback(path)
	_assert(_db.get_chapter_progress("PHY_CH01")["mastery_pct"] == 80.0, "old JSON file: the progress went to its owner")
	_db.upsert_profile({"user_id": "alom"})
	_is_new("old JSON file")

	_fresh(path)
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
