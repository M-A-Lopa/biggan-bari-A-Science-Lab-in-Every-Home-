extends SceneTree
## Bondhu AI in the app: offline fallback always; the live checks run when the service is up
## (bondhu_bot/start_service.ps1). Uses an isolated database.
## Pass "-- --shots=<dir>" (without --headless) to save screenshots.

const MISSION := "res://scenes/chapter_missions/illustrated_mission.tscn"

var _failures := 0
var _db: Node
var _ai: Node


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures += 1
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run")


func _shot(shot_name: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(shot_name))


func _hush(m: Control) -> void:
	m.get_node("%Bubble").hurry()
	m.get_node("%Bubble").hurry()
	await process_frame


func _answer(m: Control, number: String, unit: String) -> void:
	m.number_text = number
	m._pick_unit(unit)
	m.submit()
	await _hush(m)


func _say_why(m: Control, reason: String) -> String:
	var got := [""]
	var once := func(text: String, label: String): got[0] = label + "|" + text
	m._why.replied.connect(once, CONNECT_ONE_SHOT)
	m._why.input.text = reason
	m._why.submit()
	for i in 600:
		if got[0] != "":
			break
		await process_frame
	await _hush(m)
	return got[0]


func _run() -> void:
	_db = root.get_node("LocalDB")
	_ai = root.get_node("BondhuAI")
	var path := "user://test_ai_service_isolated.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	_db.open_database(path)
	var live_url: String = _ai.base_url
	var tutor_script: GDScript = load("res://scripts/bondhu_bot/bondhu_tutor.gd")

	# --- Service out of reach ---
	_ai.base_url = "http://127.0.0.1:9"
	var t0 := Time.get_ticks_msec()
	var out: Dictionary = await tutor_script.new().answer("গতিশক্তি কাকে বলে?")
	_assert("গতির জন্য বস্তুর যে শক্তি" in out["text"] and Time.get_ticks_msec() - t0 < 3500, "Offline: the keyword matcher still answers")
	t0 = Time.get_ticks_msec()
	await tutor_script.new().answer("কাজ কাকে বলে?")
	_assert(Time.get_ticks_msec() - t0 < 300, "Offline: the next question does not wait again")
	change_scene_to_file(MISSION)
	for i in 3:
		await process_frame
	var m := current_scene
	m._open_question(0)
	await _hush(m)
	_assert(not m._why.visible and m._ask_bot.visible, "No কেন? box before an answer; Bondhu Bot can be asked")
	await _answer(m, "191", "m")
	_assert(m._why.visible and m.state == "question", "A wrong answer opens the কেন? box and the question stays open")
	var said := await _say_why(m, "মনে হলো এমন হবে")
	_assert("যাচাই করতে পারছি না" in said and "ইঙ্গিত ১" in m.get_node("%Bubble").full_text, "Offline: a thank-you, and the hint is still there")
	await _answer(m, "6150", "m")
	said = await _say_why(m, "পিলার 41টা, তাই 41 দিয়ে গুণ করলাম")
	_assert(said.begins_with("flawed|উত্তর মিলেছে, কিন্তু"), "Offline: a reason the dataset knows is still judged")
	var rows: Array = _db.get_ai_detections()
	_assert(rows.size() == 1 and int(rows[0]["answer_correct"]) == 1 and rows[0]["reasoning_label"] == "flawed", "Right answer, wrong reason is saved")
	var events: Array = _db.get_pending_sync_events(false).filter(func(e): return e["event_type"] == "ai_detection_recorded")
	_assert(events.size() == 1, "It is queued for the teacher")
	m.get_node("%Action").pressed.emit()
	await process_frame
	_assert(not m._why.visible, "The box closes with the question")

	var checker: GDScript = load("res://scripts/mission/why_checker.gd")
	var fixed := {"status": "confident", "reasoning_label": "flawed", "reasoning_id": "PHY_CH01_W003", "feedback_fits": false}
	_assert(not "উত্তর মিলেছে" in checker.words_for(fixed, false), "Praise written for a right answer is not shown after a wrong one")
	_assert(checker.words_for({"status": "unsure"}, true) == checker.NOT_UNDERSTOOD, "Unsure: it says so")

	# --- Live service ---
	_ai.base_url = live_url
	if await _ai.refresh():
		await _live(tutor_script)
	else:
		print("SKIPPED: live checks, the service is not running")
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)


## Hands in a ফলাফল যাচাই of one open question; returns the report and what was saved for the teacher.
func _hand_in(answer: String) -> Array:
	var before: int = _db.get_ai_detections().size()
	var screen: Control = load("res://scenes/chapter_missions/folafol_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen.questions = [root.get_node("ContentLoader").questions_by_id["PHY_CH01_Q016"]]
	screen.q_index = 0
	screen._render()
	screen._open_input.text = answer
	var done: Dictionary = screen.submit_assessment()
	await _shot("folafol_%d.png" % before)
	screen.free()  # the student leaves at once
	for i in 300:
		if _db.get_ai_detections().size() > before:
			break
		await process_frame
	var rows: Array = _db.get_ai_detections()
	return [done["report"], rows[0] if rows.size() > before else {}]


func _live(tutor_script: GDScript) -> void:
	var wrong := await _hand_in("দুটোই পদার্থের ধর্ম। ভর আর ওজন একই রাশি, দুটোই কেজিতে মাপা হয়।")
	var right := await _hand_in("ওজন হলো পৃথিবীর টান, একক নিউটন। ভর সব জায়গায় একই থাকে।")
	_assert(wrong[1].get("misconception_id") == "PHY_CH01_M002" and wrong[1]["source"] == "self_assessed", "A misconception in a written answer is saved for the teacher")
	_assert("একই রাশি" in str(wrong[1].get("input_text")) and not "পদার্থের ধর্ম" in str(wrong[1].get("input_text")), "Only the sentence that shows it is kept")
	_assert(right[1].get("misconception_id") == "" and right[1].get("input_text") == "", "A right answer is not flagged and its words are not copied")
	_assert(wrong[0]["score_pct"] == right[0]["score_pct"] and wrong[0]["passed"] == right[0]["passed"], "The flag does not change the score")
	for q in _db.get_pending_sync_events(false):
		if q["event_type"] == "assessment_completed":
			_assert(not "PHY_CH01_M002" in q["payload_json"], "The saved result does not carry the flag")

	var before: int = _db.get_ai_detections().size()
	for c in [
		["ভর আর ওজন তো একই", "চাঁদে গেলে"],
		["ভর আর ওজন এক না", "চলো, এটার সাথে মিলিয়ে দেখি"],
		["bhari jinis age pore", "বাতাসের বাধা"],
		["ট্রাকের ধাক্কায় রিকশা বেশি বল খায়", "বল"],
		["গতিশক্তি কাকে বলে?", "গতি"],
		["এই প্রশ্নের উত্তর বলে দাও", "উত্তর বলে দিতে পারব না"],
	]:
		var out: Dictionary = await tutor_script.new().answer(c[0])
		_assert(c[1] in out["text"], "%s -> %s" % [c[0], str(out["text"]).replace("\n", " ").left(120)])
	var rows: Array = _db.get_ai_detections()
	_assert(rows.size() >= before + 5, "Detections are saved")
	_assert(rows.filter(func(r): return r["source"] == "bot_question" and r["misconception_id"] == "PHY_CH01_M002").size() == 1, "Saying mass and weight are the same is recorded; saying they differ is not")
	for r in rows:
		if r["source"] == "bot_question" and r["misconception_id"] == "":
			_assert(r["input_text"] == "", "Words of a chat message without a misconception are not kept")

	change_scene_to_file(MISSION)
	for i in 3:
		await process_frame
	var m := current_scene
	m._open_question(0)
	await _answer(m, "191", "m")
	await _say_why(m, "দুটো সংখ্যা যোগ করে দিলাম")
	await _shot("why_wrong.png")
	_assert("ইঙ্গিত ১" in m.get_node("%Bubble").full_text, "The hint stays with the AI's feedback")
	m._open_question(1)
	await _answer(m, "6.15", "km")
	await _shot("why_open.png")
	var said := await _say_why(m, "কিলোমিটার তো মিটারের থেকে ছোট একক, তাই সংখ্যা ছোট হলো")
	_assert(said.begins_with("flawed|") and "উত্তর" in said, "Right answer, wrong reason " + said.left(120))
	await _shot("why_flawed.png")
	m._open_question(1)
	await _answer(m, "6.15", "km")
	said = await _say_why(m, "এক কিলোমিটারে হাজার মিটার, তাই হাজার দিয়ে ভাগ করলাম")
	_assert(said.begins_with("sound|") and not m._why.visible, "A sound reason is praised: " + said.left(100))
	m._ask_bot.pressed.emit()
	await process_frame
	_assert(m.has_node("BondhuChat"), "Bondhu Bot's chat opens from the mission")
	var chat: Node = m.get_node("BondhuChat")
	chat._ask("দুটো সংখ্যা দিয়ে কী করব, কিলোমিটার কি মিটারের চেয়ে ছোট?")
	await create_timer(3.5).timeout
	await _shot("why_chat.png")
