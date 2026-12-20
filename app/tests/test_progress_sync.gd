extends SceneTree
## A student's finished chapter reaches the teacher's progress page once consent is marked.
## Own database, stand-in server. Run: godot --headless --path app -s res://tests/test_progress_sync.gd
## Pictures: add "-- --shots=<folder>" and drop --headless.

const FAKE_SERVER := """extends "res://scripts/sync/supabase_client.gd"
var consent := false
var online := true
var posts: Array = []
func _http_json(method: int, url: String, _headers: PackedStringArray, payload: Variant = null) -> Dictionary:
	if not online:
		return {"ok": false, "code": 0, "data": {}, "error": "offline"}
	if method == HTTPClient.METHOD_POST:
		posts.append([url, payload])
		return {"ok": true, "code": 201, "data": {}, "error": ""}
	if "/profiles?" in url:
		return {"ok": true, "code": 200, "data": [{"full_name": "মেহরিন", "role": "student", "consent_marked": consent, "privacy_accepted": true}], "error": ""}
	return {"ok": true, "code": 200, "data": [], "error": ""}
"""
const FAKE_API := """extends "res://scripts/sync/teacher_api.gd"
var consent := false
var rows: Array = []
func fetch_roster() -> Dictionary:
	return {"ok": true, "students": [{"id": "mehrin", "full_name": "মেহরিন", "consent_marked": consent}]}
func fetch_progress(_ids: Array) -> Dictionary:
	return {"ok": true, "chapters": rows, "missions": [], "assessments": []}
func fetch_mistakes(_ids: Array, _limit: int = 800) -> Dictionary:
	return {"ok": true, "errors": [], "detections": []}
"""
var _failures := 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures += 1
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run")


func _make(source: String) -> Node:
	var script := GDScript.new()
	script.source_code = source
	script.reload()
	return script.new()


func _text(node: Node) -> String:
	var out := str(node.get("text")) + "\n" if node is Label or node is Button else ""
	for c in node.get_children():
		out += _text(c)
	return out


func _teacher_page(page: Control, name: String, arg: String, shot: String) -> String:
	page._students_loaded = false
	page._open(name, arg)
	for i in 6:
		await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a.trim_prefix("--shots=").path_join(shot))
	return _text(page._content)


func _run() -> void:
	var db := root.get_node("LocalDB")
	var path := "user://test_progress_sync.db"
	db.close_database()
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if not db.open_database(path):
		push_error("Could not open the isolated database")
		quit(1)
		return
	var later := int(Time.get_unix_time_from_system()) + 3000
	db.upsert_profile({"user_id": "mehrin", "role": "student", "access_token": "t", "refresh_token": "r", "token_expires_at": later, "consent_marked": 0})
	for i in 60:
		db.enqueue_sync_event("self_assessment_recorded", "q%d" % i, {})
	db.enqueue_sync_event("assessment_completed", "PHY_CH01", {"attempt_uuid": "a1", "chapter_id": "PHY_CH01", "score_pct": 80.0, "passed": true, "answers": [
		{"question_id": "q1", "grading_mode": "auto", "is_correct": true, "submitted_answer": "ক"},
		{"question_id": "q2", "grading_mode": "self", "is_correct": null, "self_assessed_score": 1.0, "submitted_answer": "লেখা"}]})
	db.update_chapter_progress("PHY_CH01", {"mission_started": 1, "mission_completed": 1, "folafol_passed": 1, "best_score_pct": 80.0, "mastery_pct": 80.0})
	var waiting: int = db.get_sync_queue_counts()["pending"]

	var server := _make(FAKE_SERVER)
	root.add_child(server)
	await server.sync_student()
	_assert(server.posts.is_empty() and db.get_sync_queue_counts()["pending"] == waiting, "nothing leaves the phone without consent")

	# Another student signs in on the same phone, with consent.
	server.consent = true
	db.upsert_profile({"user_id": "rafi", "consent_marked": 1})
	await server.sync_student()
	_assert(server.posts.is_empty() and db.get_sync_queue_counts()["pending"] == waiting, "another student's login does not send or lose the waiting work")

	db.upsert_profile({"user_id": "mehrin", "consent_marked": 0})
	db.upsert_profile({"consent_marked": 1})
	server.online = false
	for i in 12:
		await server.flush_sync_queue()
	_assert(db.get_pending_sync_events(true).all(func(e): return int(e["retry_count"]) == 0), "being offline does not use up the retries")

	server.online = true
	db.upsert_profile({"consent_marked": 0})
	await server.sync_student()
	_assert(int(db.get_profile()["consent_marked"]) == 1, "the app notices new consent without a new login")
	_assert(db.get_pending_sync_events(true).is_empty(), "all the waiting work is sent in one go")
	var sent: Array = server.posts.filter(func(p): return "/chapter_progress?" in p[0] and p[1]["chapter_id"] == "PHY_CH01")
	_assert(not sent.is_empty() and sent[-1][1]["student_id"] == "mehrin" and sent[-1][1]["mastery_pct"] == 80.0, "Chapter 1 is sent with 80%")

	var answers: Array = server.posts.filter(func(p): return "/assessment_answers" in p[0])[0][1]
	_assert(answers[0].keys() == answers[1].keys(), "every answer row has the same keys, as the server demands")
	_assert(answers[0]["is_correct"] == true and answers[1]["is_correct"] == null and answers[1]["self_assessed_score"] == 1.0, "a written answer is not marked right or wrong")

	var page: Control = load("res://scenes/dashboard/teacher_dashboard.tscn").instantiate()
	root.add_child(page)
	var api := _make(FAKE_API)
	page.add_child(api)
	page._api = api
	var text: String = await _teacher_page(page, "progress_student", "mehrin", "progress_no_consent.png")
	_assert("সম্মতি এখনো চিহ্নিত হয়নি" in text and page._content.find_child("GoToConsent", true, false) != null, "the progress page says why it is empty")
	text = await _teacher_page(page, "progress", "", "progress_list.png")
	_assert("সম্মতি বাকি" in text, "the class list marks missing consent")
	api.consent = true
	api.rows = [sent[-1][1]] if not sent.is_empty() else []
	text = await _teacher_page(page, "progress_student", "mehrin", "progress_after.png")
	_assert("৮০%" in text and "ফলাফল যাচাইয়ে পাস" in text and not ("সম্মতি" in text), "after syncing the teacher sees Chapter 1 at 80% and passed")

	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
