extends SceneTree
## Check for ভুলের ঝুলি (Error Notebook), on its own database.
## Run: godot --headless --path app -s res://tests/test_error_notebook.gd
## Pictures: add "-- --shots=<folder>" and drop --headless.

const Analytics := preload("res://scripts/progress/student_analytics.gd")
const DB_PATH := "user://test_error_notebook.db"
var _failures: Array[String] = []
var _shots := ""


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
	call_deferred("_run")


func _wrong(db: Node, id: String, answer: String, right: String, concept: String, category: String, mis: String, why: String) -> void:
	db.record_attempt({"activity_id": id, "chapter_id": id.substr(0, 8), "concept_id": concept, "is_correct": false,
		"submitted_answer": answer, "accepted_answer": right, "error_category": category, "misconception_id": mis, "explanation_bn": why})


func _open_scene(path: String) -> Control:
	var s: Control = load(path).instantiate()
	root.add_child(s)
	for i in 4:
		await process_frame
	return s


func _shot(file: String) -> void:
	if _shots == "":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots + "/" + file + ".png")


func _press(page: Control, card: String, button: String) -> void:
	(page.find_child(card, true, false).find_child(button, true, false) as Button).pressed.emit()
	await process_frame


func _text(node: Node) -> String:
	var out := str(node.get("text")) + "\n" if node is Label or node is Button else ""
	for c in node.get_children():
		out += _text(c)
	return out


func _run() -> void:
	var db := root.get_node("LocalDB")
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(DB_PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DB_PATH + suffix))
	_assert(db.open_database(DB_PATH), "open isolated LocalDB")

	var page := await _open_scene("res://scenes/dashboard/error_notebook.tscn")
	_assert(page.find_child("BotCard", true, false) != null, "empty notebook shows the friendly card")
	_assert(not page.find_child("SaveButton", true, false).visible, "nothing to download when empty")
	await _shot("empty")
	page.free()

	_wrong(db, "PHY_CH01_Q004", "খ) 4.7 cm", "ক) 4.07 cm", "PHY_CH01_C010", "incorrect_unit_conversion", "PHY_CH01_M003", "0.7 mm-কে 0.7 cm ধরে যোগ করা হয়েছে।")
	_wrong(db, "PHY_CH02_Q001", "খ", "ক", "PHY_CH02_C001", "conceptual_misunderstanding", "", "")
	_wrong(db, "PHY_CH01_CH008", "45 mm", "৩.৪২ mm", "PHY_CH01_C011", "incorrect_substitution", "PHY_CH01_M005", "বৃত্তাকার স্কেলের দাগ সংখ্যা 42-কে সরাসরি mm ধরে যোগ করা হয়েছে।")
	_wrong(db, "PHY_CH01_CH008", "3.24 mm", "৩.৪২ mm", "PHY_CH01_C011", "calculation_error", "PHY_CH01_M005", "মানটি সঠিক হয়নি। সূত্র ও হিসাব আরেকবার মিলিয়ে দেখো।")

	page = await _open_scene("res://scenes/dashboard/error_notebook.tscn")
	var text := _text(page)
	_assert("ইস্পাতের" in text or "পাতটি আটকানোর পর" in text, "top topic is open and shows the question")
	_assert("৩.২৪ mm  ·  ৪৫ mm" in text, "both wrong answers to one question shown together in Bangla digits")
	_assert("৩.৪২ mm" in text, "right answer shown")
	_assert(not "3 mm + (42" in text, "solution hidden until asked for")
	await _shot("open")
	await _press(page, "Topic_PHY_CH01_C011", "Solution")
	_assert("3 mm + (42" in _text(page), "solution opens")
	await _shot("solution")

	page._set_filter("PHY_CH02", "")
	_assert(page.find_child("Topic_PHY_CH02_C001", true, false) != null and page.find_child("Topic_PHY_CH01_C011", true, false) == null, "chapter filter")
	page._set_filter("", "calculation_error")
	_assert(page.find_child("Topic_PHY_CH01_C011", true, false) != null and page.find_child("Topic_PHY_CH01_C010", true, false) == null, "kind-of-mistake filter")
	_assert("আরও ১ টি ভুল" in _text(page), "says when the filter hides some of a topic's mistakes")
	await _shot("filtered")

	page.export_dir = "user://"
	page._save_report()
	var html := FileAccess.get_file_as_string("user://bhuler_jhuli_report.html")
	_assert("হিসাবের ভুল" in html and "অধ্যায় ১" in html and not "একক রূপান্তরে ভুল" in html, "report has the filtered mistakes in Bangla")
	page._set_filter("", "")

	await _press(page, "Topic_PHY_CH01_C011", "Tick")
	var topics := Analytics.build_topics(db.get_errors(), db.get_topic_revisions(), {}, {}, {})
	_assert(Analytics.revised_topics(topics).size() == 1 and Analytics.revisit_topics(topics).size() == 2, "tick counts on আমার অগ্রগতি too")
	_assert(page.find_child("Topic_PHY_CH01_C011", true, false) == null, "ticked topic leaves the list")
	(page.find_child("DoneToggle", true, false) as Button).pressed.emit()
	await process_frame
	await _shot("ticked")
	await _press(page, "Topic_PHY_CH01_C011", "More")
	await _press(page, "Topic_PHY_CH01_C011", "Tick")
	topics = Analytics.build_topics(db.get_errors(), db.get_topic_revisions(), {}, {}, {})
	_assert(Analytics.revisit_topics(topics).size() == 3, "undo brings it back")
	page.free()

	var dash := await _open_scene("res://scenes/dashboard/student_dashboard.tscn")
	_assert(dash.get_node("%MistakesItem").badge_text == "৩", "dashboard badge counts topics to relearn")
	current_scene = dash
	dash.get_node("%MistakesItem").pressed.emit()
	for i in 4:
		await process_frame
	_assert(current_scene != null and current_scene.name == "ErrorNotebook", "dashboard button opens the notebook")
	(current_scene.find_child("BackButton", true, false) as Button).pressed.emit()
	for i in 4:
		await process_frame
	_assert(current_scene != null and current_scene.name == "StudentDashboard", "back returns to the dashboard")

	# --- Misconception tags and repeats ---
	var cl := root.get_node("ContentLoader")
	var known: Dictionary = cl.verifications_by_target["PHY_CH01_CH008"]["common_wrong"].filter(func(c): return c["misconception_id"] != "")[0]
	var mid := str(known["misconception_id"])
	var reason := func(activity: String, correct: bool, found_mid: String): db.record_ai_detection("কারণ", {"source": "why_box",
		"activity_id": activity, "chapter_id": activity.left(8), "answer_correct": correct}, {"status": "confident", "misconception_id": found_mid, "confidence": 0.8})
	var tags := func(activity: String) -> Array: return Analytics.tag_errors(db.get_errors(), db.get_ai_detections(), cl.verifications_by_target) \
		.filter(func(t): return t["activity_id"] == activity).map(func(t): return [t["tag_id"], t["tag_source"]])
	_assert(tags.call("PHY_CH02_Q001") == [["", ""]], "a mistake with no sign of a misconception has no tag")
	reason.call("PHY_CH02_Q001", true, "PHY_CH02_M001")
	_assert(tags.call("PHY_CH02_Q001") == [["", ""]], "the reason behind a right answer does not tag an old mistake")
	reason.call("PHY_CH02_Q001", false, "PHY_CH02_M002")
	_assert(tags.call("PHY_CH02_Q001") == [["PHY_CH02_M002", "ai"]], "the student's own reason tags the mistake")
	_wrong(db, "PHY_CH01_CH008", "45 mm", "৩.৪২ mm", "PHY_CH01_C011", "incorrect_substitution", mid, str(known["why_bn"]))
	reason.call("PHY_CH01_CH008", false, "PHY_CH01_M001")
	_assert(tags.call("PHY_CH01_CH008")[0] == [mid, "rule"], "a known wrong answer keeps its own tag")
	_assert(Analytics.repeating_misconceptions(Analytics.tag_errors(db.get_errors(), [], cl.verifications_by_target), []).filter(
		func(r): return r["misconception_id"] == mid).is_empty(), "missing one question again and again is not a repeating misconception")
	_wrong(db, "PHY_CH01_Q004", "ঘ", "ক", "PHY_CH01_C011", "conceptual_misunderstanding", mid, "")
	page = await _open_scene("res://scenes/dashboard/error_notebook.tscn")
	var repeats := page.find_child("Repeats", true, false)
	_assert(repeats != null and str(cl.misconceptions_by_id[mid]["misconception_name_bn"]) + " (২ বার)" in _text(repeats), "the same misconception in two questions is marked as repeating")
	await _shot("repeats")
	page._expanded = {"PHY_CH02_C001": true}
	page._set_filter("PHY_CH02", "")
	await _shot("from_reason")
	page._set_filter("", "")
	_assert("তোমার লেখা কারণ থেকে" in _text(page.find_child("Topic_PHY_CH02_C001", true, false)), "the page says when a tag comes from the student's own words")
	page.export_dir = "user://"
	page._save_report()
	_assert(str(cl.misconceptions_by_id[mid]["misconception_name_bn"]) in FileAccess.get_file_as_string("user://bhuler_jhuli_report.csv"), "the report names the misconception")
	page.free()

	print("RESULT: ", "ALL PASS" if _failures.is_empty() else "FAILED %s" % str(_failures))
	quit(0 if _failures.is_empty() else 1)
