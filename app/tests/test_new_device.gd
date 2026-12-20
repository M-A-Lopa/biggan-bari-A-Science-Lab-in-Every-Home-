extends SceneTree
## A student's saved work follows them to another phone, and an older phone never lowers it.
## Own databases, stand-in server that keeps what it is sent.
## Run: godot --headless --path app -s res://tests/test_new_device.gd

const FAKE_SERVER := """extends "res://scripts/sync/supabase_client.gd"
var tables := {}
var online := true
var clock := 0
const KEYS := {"chapter_progress": "chapter_id", "mission_progress": "scene_id"}
func _http_json(method: int, url: String, _headers: PackedStringArray, payload: Variant = null) -> Dictionary:
	if not online:
		return {"ok": false, "code": 0, "data": {}, "error": "offline"}
	if "/auth/" in url:
		return {"ok": true, "code": 200, "data": {"access_token": "t", "refresh_token": "r", "expires_in": 3600, "user": {"id": "lopa-net", "user_metadata": {"full_name": "লোপা"}}}, "error": ""}
	var table := url.get_slice("/rest/v1/", 1).get_slice("?", 0)
	if table == "profiles":
		return {"ok": true, "code": 200, "data": [{"full_name": "লোপা", "role": "student", "consent_marked": true}], "error": ""}
	if table == "ai_detections" and method == HTTPClient.METHOD_GET and not tables.has(table):
		return {"ok": false, "code": 404, "data": {}, "error": "no table"}
	if not tables.has(table):
		tables[table] = []
	if method == HTTPClient.METHOD_POST:
		for row in (payload if payload is Array else [payload]):
			clock += 1
			row = JSON.parse_string(JSON.stringify(row))
			row["received_at"] = clock
			if row.has("created_at"):  # Postgres writes times its own way
				row["created_at"] = str(row["created_at"]).replace(" ", "T").trim_suffix("Z") + "+00:00"
			if KEYS.has(table):
				tables[table] = tables[table].filter(func(r): return r[KEYS[table]] != row[KEYS[table]])
			tables[table].append(row)
		return {"ok": true, "code": 201, "data": {}, "error": ""}
	var out: Array = tables[table].duplicate(true)
	if "event_type=eq." in url:
		var kind := url.get_slice("event_type=eq.", 1).get_slice("&", 0)
		out = out.filter(func(r): return r["event_type"] == kind)
	if ".desc" in url:
		out.reverse()
	var offset := int(url.get_slice("&offset=", 1)) if "&offset=" in url else 0
	var limit := int(url.get_slice("&limit=", 1).get_slice("&", 0)) if "&limit=" in url else 1000
	return {"ok": true, "code": 200, "data": out.slice(offset, offset + limit), "error": ""}
"""
const Analytics := preload("res://scripts/progress/student_analytics.gd")
var Saver: GDScript
const PHONE_A := "user://test_phone_a.db"
const PHONE_B := "user://test_phone_b.db"
var _failures := 0
var _db: Node
var _server_script: GDScript


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures += 1
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run")


func _delete(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Opens a phone's database. fallback: the JSON store used when SQLite is blocked.
func _phone(path: String, fallback: bool = false) -> void:
	_db.close_database()
	if not fallback:
		_db.open_database(path)
		return
	_db.db_path = path
	_db.storage_backend = "json_fallback"
	_db._fallback_path = path + ".json"
	_db._load_fallback_store()
	_db.is_open = true
	_db._seed_default_chapters()


func _client(server: Node) -> Node:
	var c: Node = _server_script.new()
	c.tables = server.tables
	c.clock = server.clock
	root.add_child(c)
	return c


func _save_journey(game: Dictionary) -> void:
	var saver: Node = Saver.new()
	saver.save_game(game)
	saver.free()


func _open_topics() -> int:
	return Analytics.revisit_topics(Analytics.build_topics(_db.get_errors(), _db.get_topic_revisions(), {}, {}, {})).size()


func _run() -> void:
	_db = root.get_node("LocalDB")
	root.get_node("SupabaseClient").set_process(false)
	for p in [PHONE_A, PHONE_B, PHONE_A + ".json", PHONE_B + ".json"]:
		_delete(p)
	Saver = load("res://scientist_journey/scripts/managers/save_manager.gd")  # needs the autoloads
	_server_script = GDScript.new()
	_server_script.source_code = FAKE_SERVER
	_server_script.reload()

	# Phone A: real work, sent to the server.
	_phone(PHONE_A)
	var a := _client(_server_script.new())
	await a.sign_in_student("lopa@example.test", "secret1")
	var journey_file: String = _db.journey_save_path()
	_delete(journey_file)
	for q in ["C1", "C2", "C3"]:
		_db.record_attempt({"activity_id": "q_" + q, "chapter_id": "PHY_CH01", "concept_id": q, "is_correct": false})
	_db.set_topic_revised("C1", "PHY_CH01", [str(_db.get_errors()[2]["error_uuid"])], true)
	_db.save_assessment_result({"chapter_id": "PHY_CH01", "score_pct": 80.0, "passed": true})
	_db.update_chapter_progress("PHY_CH01", {"mission_started": 1, "mission_completed": 1})
	_db.upsert_mission_scene_progress("SC1", "PHY_CH01", true, 3, 3)
	_db.upsert_mission_scene_progress("SC1", "PHY_CH01", false, 1, 3)  # a replay
	_db.enqueue_sync_event("experiment_submitted", "PHY_CH01_L01", {"submission_uuid": "s1", "experiment_id": "PHY_CH01_L01"})
	_db.mark_journey_milestone("SJ_M1")
	_save_journey({"chapter": "SJ_C1", "finished": true, "cleared": ["SJ_C1"], "xp": 90, "found": ["leaf"], "best": {"xp": 90, "found": ["leaf"]}})
	var topics_a := _open_topics()
	await a.flush_sync_queue()
	_assert(_db.get_pending_sync_events().is_empty(), "phone A sends everything")
	_assert(a.tables["mission_progress"][0]["completed"] == true and a.tables["mission_progress"][0]["challenges_done"] == 3, "replaying a scene does not undo it for the teacher")
	var journeys: int = a.tables["sync_events"].filter(func(e): return e["event_type"] == "journey_saved").size()
	await a.flush_sync_queue()
	_assert(journeys == 1 and a.tables["sync_events"].filter(func(e): return e["event_type"] == "journey_saved").size() == 1, "an unchanged journey is sent once")
	_db.close_database()

	# Phone B: empty, with each kind of storage.
	for fallback in [false, true]:
		var label := "JSON store: " if fallback else "new phone: "
		_delete(PHONE_B)
		_delete(journey_file)
		_phone(PHONE_B, fallback)
		var b := _client(a)
		await b.sign_in_student("lopa@example.test", "secret1")
		_assert(topics_a == 2 and _open_topics() == 2 and _db.get_errors().size() == 3, label + "the mistakes and the revision tick are back")
		var ch: Dictionary = _db.get_chapter_progress("PHY_CH01")
		_assert(float(ch["mastery_pct"]) == 80.0 and int(ch["folafol_passed"]) == 1 and int(_db.get_chapter_progress("PHY_CH02")["unlocked"]) == 1, label + "80% in Chapter 1 and Chapter 2 open")
		_assert(_db.get_all_mission_progress().size() == 1 and int(_db.get_all_mission_progress()[0]["completed"]) == 1 and bool(_db.get_experiment_progress("PHY_CH01_L01").get("completed", false)), label + "missions and labs are back")
		var saver: Node = Saver.new()
		_assert(saver.cleared() == ["SJ_C1"] and int(saver.load_game().get("best", {}).get("xp", 0)) == 90 and _db.get_journey_completed() == ["SJ_M1"], label + "Scientist Journey is back")
		saver.free()
		_assert(_db.get_pending_sync_events().is_empty(), label + "downloaded work does not queue for upload")
		b._downloaded.clear()
		await b.download_progress()
		_assert(_db.get_errors().size() == 3, label + "a second download adds no copies")
		b.queue_free()

	# Phone B gets ahead; phone A was offline and then opens a chapter.
	_phone(PHONE_B, true)
	var b2 := _client(a)
	_db.update_chapter_progress("PHY_CH02", {"mission_completed": 1, "mastery_pct": 70.0, "best_score_pct": 70.0})
	await b2.flush_sync_queue()
	_phone(PHONE_A)
	a.tables = b2.tables
	a.clock = b2.clock
	_db.update_chapter_progress("PHY_CH02", {"mission_started": 1})
	a.online = false
	await a.flush_sync_queue()
	_assert(not _db.get_pending_sync_events().is_empty(), "without internet the work keeps waiting")
	a.online = true
	await a.flush_sync_queue()
	var sent: Dictionary = a.tables["chapter_progress"].filter(func(r): return r["chapter_id"] == "PHY_CH02")[0]
	_assert(float(sent["mastery_pct"]) == 70.0 and sent["mission_completed"] and sent["mission_started"], "the older phone does not lower the newer progress")
	_assert(float(_db.get_chapter_progress("PHY_CH02")["mastery_pct"]) == 70.0, "and it catches up itself")

	# More than one page of mistakes.
	for i in 1500:
		a.tables["error_logs"].append({"error_uuid": "e%d" % i, "activity_id": "q", "chapter_id": "PHY_CH03", "concept_id": "C7", "created_at": "2026-12-01T00:00:00+00:00"})
	a._downloaded.clear()
	await a.download_progress()
	_assert(_db.get_errors().size() == 1503 and str(_db.get_errors()[0]["chapter_id"]) == "PHY_CH01", "long lists arrive whole, newest first")

	_db.close_database()
	for p in [PHONE_A, PHONE_B, PHONE_B + ".json", journey_file]:
		_delete(p)
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
