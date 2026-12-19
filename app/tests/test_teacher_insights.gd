extends SceneTree
## The teacher's mistakes page with AI results, on made-up rows (no server needed).
## Run: godot --headless --path app -s res://tests/test_teacher_insights.gd
## Pictures: add "-- --shots=<folder>" and drop --headless.

## Compiled when the test runs: the real API script needs the autoloads, which load after this file.
const FAKE_API := """
extends "res://scripts/sync/teacher_api.gd"
var mistakes := {}

func fetch_roster() -> Dictionary:
	return {"ok": true, "students": [{"id": "s1", "full_name": "মেহরিন"}, {"id": "s2", "full_name": "রাফি"}, {"id": "s3", "full_name": "তানিয়া"}, {"id": "s4", "full_name": "সাদ"}]}

func fetch_mistakes(_ids: Array, _limit: int = 800) -> Dictionary:
	return mistakes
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


func _text(node: Node) -> String:
	var out := str(node.get("text")) + "\n" if node is Label or node is Button else ""
	for c in node.get_children():
		out += _text(c)
	return out


func _show(page: Control, mistakes: Dictionary, shot: String, scroll: int = 0) -> String:
	page._api.mistakes = mistakes
	page._open("mistakes")
	for i in 6:
		await process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			page._scroll.scroll_vertical = scroll
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(shot))
	return _text(page._content)


func _found(student: String, source: String, activity: String, mid: String, words: String, day: String, correct: Variant = null) -> Dictionary:
	return {"student_id": student, "source": source, "activity_id": activity, "chapter_id": activity.left(8), "input_text": words, "misconception_id": mid,
		"reasoning_label": "flawed" if source == "why_box" else "", "confidence": 0.9, "answer_correct": correct, "created_at": day + "T10:00:00+00:00"}


func _run() -> void:
	var db := root.get_node("LocalDB")
	db.open_database("user://test_teacher_insights.db")
	var page: Control = load("res://scenes/dashboard/teacher_dashboard.tscn").instantiate()
	root.add_child(page)
	var fake := GDScript.new()
	fake.source_code = FAKE_API
	fake.reload()
	var api: Node = fake.new()
	page.add_child(api)
	page._api = api
	page._students_loaded = false

	var text: String = await _show(page, {"ok": true, "errors": [], "detections": [], "detections_error": "মাইগ্রেশন 0006"}, "teacher_missing.png")
	_assert("মাইগ্রেশন 0006" in text, "says when the server has no AI table yet")
	text = await _show(page, {"ok": true, "errors": [], "detections": [], "detections_error": ""}, "teacher_empty.png")
	_assert("এখনো কোনো ভুল ধারণা জমা হয়নি" in text and "নিজের হাতে লেখা" in text, "an empty AI card says what the AI reads")

	var detections := [
		_found("s1", "self_assessed", "PHY_CH01_Q016", "PHY_CH01_M002", "ভর আর ওজন একই রাশি, দুটোই কেজিতে মাপা হয়", "2026-12-18"),
		_found("s2", "bot_question", "", "PHY_CH01_M002", "ভর আর ওজন তো একই", "2026-12-18"),
		_found("s1", "why_box", "PHY_CH01_CH002", "PHY_CH01_M010", "কিলোমিটার তো মিটারের থেকে ছোট একক, তাই সংখ্যা ছোট হলো", "2026-12-17", true),
		_found("s1", "why_box", "PHY_CH01_CH004", "PHY_CH01_M002", "ওজনও কেজি, ভরও কেজি", "2026-12-16", false),
	]
	var errors := [{"student_id": "s1", "activity_id": "PHY_CH01_CH004", "chapter_id": "PHY_CH01", "concept_id": "PHY_CH01_C012", "error_category": "conceptual_misunderstanding",
		"misconception_id": "", "explanation_bn": "", "created_at": "2026-12-16T09:59:00+00:00"}]
	var full := {"ok": true, "errors": errors, "detections": detections, "detections_error": ""}
	text = await _show(page, full, "teacher_ai.png")
	_assert("২ জন শিক্ষার্থী · ৩ বার" in text, "counts students and times for a misconception")
	_assert(text.count("ক্লাসে আবার পড়াও") == 1, "only a misconception shared by 30% of the class asks for re-teaching")
	_assert("উত্তর ঠিক কিন্তু কারণ ভুল: ১ বার" in text, "counts right answers with wrong reasons")
	_assert("“ভর আর ওজন তো একই”" in text and "রাফি · বন্ধু বট" in text, "shows the student's words, name and where they wrote them")
	_assert("মেহরিন: ভর ও ওজন একই রাশি (২ বার)" in text and not "রাফি: ভর" in text, "repeating means two questions or two days, per student")
	await _show(page, full, "teacher_ai_2.png", 620)
	await _show(page, full, "teacher_ai_3.png", 1500)
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
