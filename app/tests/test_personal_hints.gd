extends SceneTree
## Hints that depend on the student's own mistake, and Bondhu Bot remembering earlier mistakes.
## The live check needs bondhu_bot/start_service.ps1. Uses its own database.
## Pictures: add "-- --shots=<folder>" and drop --headless.

const MISSION := "res://scenes/chapter_missions/illustrated_mission.tscn"

var _failures := 0
var _db: Node
var _cl: Node


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures += 1
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run")


func _shot(file: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(file))


## A new student opens the kilometre question of the first scene.
func _student(id: String) -> Control:
	_db.upsert_profile({"user_id": id, "full_name": id, "class_grade": 9, "role": "student"})
	return await _mission()


func _mission() -> Control:
	change_scene_to_file(MISSION)
	for i in 3:
		await process_frame
	var m: Control = current_scene
	m._open_question(1)
	await _hush(m)
	return m


func _hush(m: Control) -> void:
	for i in 3:
		m.get_node("%Bubble").hurry()
	await process_frame


func _try(m: Control, number: String, unit: String) -> String:
	m.number_text = number
	m._pick_unit(unit)
	m.submit()
	await _hush(m)
	return m.get_node("%Bubble").full_text


func _hints(id: String) -> Array:
	return _cl.ladders_by_id[id]["hints_bn"]


func _run() -> void:
	_db = root.get_node("LocalDB")
	_cl = root.get_node("ContentLoader")
	var ai := root.get_node("BondhuAI")
	var path := "user://test_personal_hints.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	_db.open_database(path)

	# --- The data ---
	for m in _cl.misconceptions:
		_assert(_cl.ladders_by_id.get(m["misconception_id"], {}).get("hints_bn", []).size() == 2, "%s has its two hints" % m["misconception_id"])
	var no_hint := []
	var same := []
	for ch in _cl.challenges:
		var firsts := {}
		for cw in _cl.get_verification_for(ch["challenge_id"]).get("common_wrong", []):
			var l: Dictionary = _cl.ladders_by_id.get("%s_%s" % [ch["challenge_id"], cw["value"]], {})
			if l.is_empty():
				no_hint.append([ch["challenge_id"], cw["value"]])
			elif firsts.has(l["hints_bn"][0]):
				same.append(ch["challenge_id"])
			else:
				firsts[l["hints_bn"][0]] = true
	_assert(no_hint.is_empty() and same.is_empty(), "Every known wrong answer has a hint of its own %s %s" % [no_hint, same])

	# --- Two students, two mistakes, one question ---
	var live_url: String = ai.base_url
	ai.base_url = "http://127.0.0.1:9"
	ai.available = false
	var m := await _student("a")
	var said_a := await _try(m, "6150000", "km")
	await _shot("hint_student_a.png")
	_assert(_hints("PHY_CH01_CH002_6150000")[0] in said_a, "Student A multiplied: a hint about that")
	_assert(_hints("PHY_CH01_M010")[0] in await _try(m, "6150000", "km"), "Same mistake again: the misconception's hint")
	var q: Dictionary = _cl.challenges_by_id["PHY_CH01_CH002"]
	_assert(str(q["hint_3_bn"]) in await _try(m, "6150000", "km"), "Third try: the question's own third hint")
	m = await _student("b")
	var said_b := await _try(m, "61.5", "km")
	await _shot("hint_student_b.png")
	_assert(_hints("PHY_CH01_CH002_61.5")[0] in said_b and said_a != said_b, "Student B divided by 100: a different hint")
	_assert(not "📌" in said_a + said_b, "No reminder on a first mistake, and none from another student's history")
	m = await _student("c")
	var said_c := await _try(m, "7", "km")
	_assert(str(q["hint_1_bn"]) in said_c, "An unknown wrong answer gets the general hint, not a guessed misconception")
	m._why.misconception_id = "PHY_CH01_M010"
	m._on_why_replied("কারণটা দেখলাম।", "flawed")
	_assert(_hints("PHY_CH01_M010")[0] in m.get_node("%Bubble").full_text and "ইঙ্গিত ১" in m.get_node("%Bubble").full_text, "The reason shows the misconception: the hint changes to it")

	# --- Memory ---
	_db.upsert_profile({"user_id": "a"})
	var ladder: GDScript = load("res://scripts/mission/hint_ladder.gd")
	var later: String = ladder.new(_cl.challenges_by_id["PHY_CH01_CH009"]).after_wrong("3420", 1)
	_assert("আগের একটা প্রশ্নেও" in later and _hints("PHY_CH01_M010")[1] in later, "Student A repeats it in another question: reminded, and the sharper hint first. " + later)
	var same_question: String = ladder.new(q).after_wrong("6150000", 1)
	_assert(not "📌" in same_question, "Trying one question again is not a repeat")
	_db.record_ai_detection("x", {"source": "why_box", "activity_id": "PHY_CH01_CH004", "chapter_id": "PHY_CH01", "answer_correct": false}, {"status": "confident", "misconception_id": "PHY_CH02_M007"})
	_assert("আগের মিশনেও" in ladder.new(_cl.challenges_by_id["PHY_CH02_CH005"]).after_wrong("3.5", 1), "From an earlier chapter: আগের মিশনেও")
	var tutor: GDScript = load("res://scripts/bondhu_bot/bondhu_tutor.gd")
	var ex: Dictionary = _cl.bot_examples.filter(func(b): return b["misconception_id"] == "PHY_CH01_M010")[0]
	var told: Dictionary = tutor.new()._from_example(str(ex["example_id"]))
	_assert("📌" in told["text"] and str(ex["expected_response_bn"]) in told["text"] and _hints("PHY_CH01_M010")[1] in told["text"], "Bondhu Bot remembers student A's mistake and gives the sharper hint")
	_assert("📌" in tutor.new()._from_concept(str(_cl.misconceptions_by_id["PHY_CH01_M010"]["concept_id"]))["text"], "It also warns when A asks about that concept")
	_db.upsert_profile({"user_id": "b"})
	_db.record_ai_detection("x", {"source": "self_assessed", "activity_id": "PHY_CH01_Q016", "chapter_id": "PHY_CH01"}, {"status": "confident", "misconception_id": "PHY_CH01_M010"})
	_assert(not "📌" in tutor.new()._from_example(str(ex["example_id"]))["text"], "Student B gets no reminder: not of A's mistake, nor of a flag meant for the teacher")

	# --- Live: the AI finds the misconception in the student's words ---
	await create_timer(2.0).timeout  # let the last try at the dead address finish
	ai.base_url = live_url
	if await ai.refresh():
		m = await _student("d")
		await _try(m, "7", "km")
		m._why.input.text = "কিলোমিটার বড় একক, তাই সংখ্যাও বড় হবে, গুণ করেছি"
		m._why.submit()
		for i in 400:
			if m._why.input.editable:
				break
			await process_frame
		await _hush(m)
		var said: String = m.get_node("%Bubble").full_text
		await _shot("hint_from_reason.png")
		_assert(m._why.misconception_id == "PHY_CH01_M010" and _hints("PHY_CH01_M010")[0] in said, "AI: the reason picks the hint. " + said.replace("\n", " "))
		_db.upsert_profile({"user_id": "a"})
		_db.record_ai_detection("x", {"source": "why_box", "activity_id": "PHY_CH01_CH004", "chapter_id": "PHY_CH01", "answer_correct": false}, {"status": "confident", "misconception_id": "PHY_CH01_M002"})
		for asked in ["ভর আর ওজন তো একই", "দোকানে ওজন কেজিতে মাপে, তাহলে ভর আর ওজন একই জিনিস"]:
			var out: Dictionary = await tutor.new().answer(asked)
			_assert("📌" in out["text"], "AI chat remembers: " + asked + " -> " + str(out["text"]).replace("\n", " "))
		m = await _mission()
		m._open_question(2)
		m._ask_bot.pressed.emit()
		await process_frame
		m.get_node("BondhuChat")._ask("ভর আর ওজন তো একই")
		await create_timer(3.5).timeout
		await _shot("chat_remembers.png")
		m = await _mission()
		# a repeat on screen: the mistake first made in another question
		_db.record_ai_detection("x", {"source": "why_box", "activity_id": "PHY_CH01_CH009", "chapter_id": "PHY_CH01", "answer_correct": false}, {"status": "confident", "misconception_id": "PHY_CH01_M010"})
		m._open_question(1)
		await _hush(m)
		_assert("📌" in await _try(m, "6150000", "km"), "The reminder shows in the mission")
		await _shot("hint_repeat.png")
	else:
		print("SKIPPED: live checks, the service is not running")
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
