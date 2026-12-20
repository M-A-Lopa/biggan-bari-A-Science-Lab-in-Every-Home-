extends SceneTree
## Chapters 1 and 2: illustrated scenes, then ফলাফল যাচাই: order, hints, revision, notebook, unlock,
## and the "comes later" note on Chapter 3.
## Uses an isolated database. Pass "-- --shots=<dir>" (without --headless) to save screenshots,
## and "--chapter=2" to check only Chapter 2.

const RIGHT := {
	"PHY_CH01_CH001": ["6150", "m"], "PHY_CH01_CH002": ["6.15", "km"], "PHY_CH01_CH003": 1,
	"PHY_CH01_CH004": ["0.1", "mm"], "PHY_CH01_CH005": ["24.7", "mm"], "PHY_CH01_CH006": 1,
	"PHY_CH01_CH007": ["0.01", "mm"], "PHY_CH01_CH008": ["3.42", "mm"], "PHY_CH01_CH009": ["0.00342", "m"],
	"PHY_CH01_CH010": ["2.5", "%"], "PHY_CH01_CH011": ["5.06", "%"], "PHY_CH01_CH012": 2,
	"PHY_CH02_CH001": ["20100", "m"], "PHY_CH02_CH002": 1,
	"PHY_CH02_CH003": ["8.38", "m/s"], "PHY_CH02_CH004": 1, "PHY_CH02_CH005": ["0.97", "m/s²"],
	"PHY_CH02_CH006": ["1", "m/s"], "PHY_CH02_CH007": ["0.5", "m/s"], "PHY_CH02_CH008": 0,
	"PHY_CH02_CH009": ["2.88", "min"], "PHY_CH02_CH010": ["11.52", "min"], "PHY_CH02_CH011": ["0.4", "m/s²"], "PHY_CH02_CH012": ["500", "m"],
	"PHY_CH02_CH013": ["9.9", "m/s"], "PHY_CH02_CH014": ["10", "m"], "PHY_CH02_CH015": 1,
}
const MISSION := "res://scenes/chapter_missions/illustrated_mission.tscn"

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


func _shot(shot_name: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await create_timer(0.45).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(shot_name))


func _settle(frames := 3) -> void:
	for i in frames:
		await process_frame


func _has_arg(prefix: String) -> bool:
	return Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with(prefix))


func _click(control: Control) -> void:
	if _has_arg("--shots=") and control is Button:
		# With a window open, the real mouse can steal a simulated tap. Taps are tested headless.
		control.pressed.emit()
		await process_frame
		return
	var pos := control.get_global_rect().get_center()
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev, true)
		await process_frame


func _hush(m: Control) -> void:
	m.get_node("%Bubble").hurry()
	m.get_node("%Bubble").hurry()
	await process_frame


func _to_question(m: Control) -> void:
	while m.state == "story":
		await _hush(m)
		m.get_node("%Action").pressed.emit()
		await process_frame


## Types or picks with real taps, then checks the answer.
func _answer(m: Control, answer: Variant) -> void:
	await _settle(2)
	if answer is int:
		await _click(m.find_child("Option%d" % answer, true, false))
	else:
		while m.number_text != "":
			await _click(m.find_child("Key_back", true, false))
		for key in str(answer[0]):
			await _click(m.find_child("Key_" + ("dot" if key == "." else key), true, false))
		if m._unit_buttons.size() > 1:
			await _click(m.find_child("Unit_" + answer[1], true, false))
	_assert(not m.get_node("%Action").disabled, "   answer %s can be checked" % [answer])
	await _click(m.get_node("%Action"))


func _run() -> void:
	_db = root.get_node("LocalDB")
	var path := "user://test_illustrated_mission%s_isolated.db" % ("_ch2" if _has_arg("--chapter=2") else "")
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if not _db.open_database(path):
		push_error("Could not open the isolated database")
		quit(1)
		return
	if _has_arg("--chapter=2"):
		_db.save_assessment_result({"chapter_id": "PHY_CH01", "score_pct": 80.0, "passed": true})
		load("res://scenes/chapter_missions/illustrated_mission.gd").selected_chapter_id = "PHY_CH02"
		change_scene_to_file(MISSION)
		await _settle()
		await _check_chapter_two()
		print("FAILURES: ", _failures)
		quit(1 if _failures > 0 else 0)
		return
	change_scene_to_file(MISSION)
	await _settle()
	var m := current_scene
	_assert(m.scenes.map(func(s): return s["scene_name_bn"]) == ["পদ্মা সেতুর স্প্যান গোনা", "মেঘনার পাড়ে নৌকার তক্তা", "জাহাজ কারখানার ইস্পাতের পাত", "স্কুলমাঠের মাপ ও ত্রুটি"], "The four scenes are in the PDF's order")
	_assert(m.get_node("%Bubble").phase == "thinking" and m.get_node("%Action").disabled, "Bondhu Bot starts with typing dots")
	var words: Label = m.get_node("%Bubble").find_child("Words", true, false)
	m.get_node("%Bubble").hurry()
	await create_timer(0.5).timeout
	_assert(words.visible_characters in m._bubble.WordReveal.word_ends(words.text) and words.visible_ratio < 1.0, "The words come one by one")
	await _shot("m1_story.png")

	# Fail scene 1 on purpose: three hints, then the revision message, then the scene again.
	await _to_question(m)
	var question_one := str(m._question()["challenge_id"])
	_assert(question_one == "PHY_CH01_CH001", "The first question follows the dataset")
	var said: Array = []
	for value in ["191", "6000", "50"]:
		await _answer(m, [value, "m"])
		await _hush(m)
		said.append(m.get_node("%Bubble").full_text)
		_assert(m.state == "question", "   wrong answer %s: the same question stays open" % value)
		if value == "191":
			await _shot("m1_hint.png")
	_assert("যোগ করা হয়েছে" in said[0] and "40টি" in said[1], "Feedback names the mistake the student made")
	_assert("ইঙ্গিত ১" in said[0] and "ইঙ্গিত ২" in said[1] and "ইঙ্গিত ৩" in said[2], "Each mistake brings the next hint")
	await _answer(m, ["70", "m"])
	_assert(m.state == "revision" and m.get_node("%Bubble").full_text == m.REVISION_MESSAGE, "After the last hint Bondhu Bot asks for revision")
	_assert(m.get_node("%Body").get_child_count() > 0, "Revision shows the ideas behind the missed question")
	await _hush(m)
	await _shot("m1_revision.png")
	_assert(_db.get_errors("PHY_CH01").size() == 4, "All four mistakes are in the Error Notebook")
	m.get_node("%Action").pressed.emit()
	await _settle()
	_assert(m.state == "question" and m.question_index == 0 and m.scene_index == 0, "Then the scene starts again")

	for s in 4:
		_assert(m.scene_index == s, "Scene %d is open" % (s + 1))
		if m.state == "story":
			await _hush(m)
			await _settle()
			var bubble: Control = m.get_node("%Bubble")
			_assert(bubble.modulate.a == 1.0 and bubble.size.y < 140.0, "   the bubble hugs its line (%d tall)" % bubble.size.y)
			await _shot("m%d_story.png" % (s + 1))
			await _to_question(m)
		for q in 3:
			var id := str(m._question()["challenge_id"])
			await _hush(m)
			await create_timer(0.4).timeout
			var scroll: ScrollContainer = m.get_node("%Scroll")
			_assert(m.get_node("%Body").size.y <= scroll.size.y + 1.0, "   %s fits without scrolling (%d of %d)" % [id, m.get_node("%Body").size.y, scroll.size.y])
			var aid: Node = m.find_child("Aid", true, false)
			if aid != null:
				aid.pull(-400.0)
				await _settle()
			await _shot("%s.png" % id)
			await _answer(m, RIGHT[id])
			_assert(m.state == "solved", "   %s accepts the right answer" % id)
			await _hush(m)
			m.get_node("%Action").pressed.emit()
			await _settle()
		_assert(m.state == "scene_clear", "Scene %d is clear" % (s + 1))
		await _hush(m)
		if s == 1:
			# Leave and come back: the mission goes on at the next scene.
			change_scene_to_file(MISSION)
			await _settle()
			m = current_scene
			_assert(m.scene_index == 2, "Coming back continues at the next scene")
		elif s < 3:
			m.get_node("%Action").pressed.emit()
			await _settle()
	_assert(int(_db.get_chapter_progress("PHY_CH01")["mission_completed"]) == 1, "The mission is complete")
	_assert(int(_db.get_chapter_progress("PHY_CH02")["unlocked"]) == 0, "Chapter 2 is still locked")
	m.get_node("%Action").pressed.emit()
	await _settle()
	_assert(current_scene.name == "FolafolScreen" and current_scene.chapter_id == "PHY_CH01", "ফলাফল যাচাই follows the last scene")
	await _check_folafol()
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)


func _fill(f: Control, right: int) -> void:
	var loader := root.get_node("ContentLoader")
	var given := 0
	for q in f.questions:
		var id := str(q["question_id"])
		var v: Dictionary = loader.get_verification_for(id)
		var good := given < right
		if str(q["grading_mode"]) == "self_assessed":
			f.responses[id] = {"raw_input": "আমার উত্তর", "selected_idx": -1, "unit": ""}
			continue
		given += 1
		if q["options_bn"].is_empty():
			f.responses[id] = {"raw_input": str(v["expected_value"]) if good else "987654", "selected_idx": -1, "unit": str(v["expected_unit"])}
		else:
			var idx: int = f.AnswerChecker.OPTION_LETTERS.find(str(v["correct_option"]))
			f.responses[id] = {"raw_input": "", "selected_idx": idx if good else (idx + 1) % 4, "unit": ""}


func _check_folafol() -> void:
	var f := current_scene
	_assert(not f.get_node("%BackBtn").visible, "No way back before the verdict")
	await _shot("f_question.png")
	_fill(f, 3)
	f._render()
	var before: int = _db.get_errors("PHY_CH01").size()
	f.submit_assessment()
	await _settle()
	_assert(f.state == "result" and f.get_node("%BackBtn").visible and f.get_node("%PrimaryBtn").text == "ফিরে যাও", "ফিরে যাও appears with the verdict")
	var wrong: int = f.report["incorrect_items"].size()
	_assert(f.find_children("Verdict_*", "", true, false).size() == int(f.report["auto_total_q"]) and wrong > 0, "Every checked question shows right or wrong")
	_assert(_db.get_errors("PHY_CH01").size() == before + wrong, "ফলাফল যাচাই mistakes are in the Error Notebook")
	_assert(int(_db.get_chapter_progress("PHY_CH02")["unlocked"]) == 0, "Failing keeps Chapter 2 locked")
	await _shot("f_result_top.png")
	f.get_node("MainVBox/BodyScroll").scroll_vertical = 420
	await _shot("f_result_list.png")
	f.get_node("%PrimaryBtn").pressed.emit()
	await _settle()
	_assert(current_scene.name == "ParleThekaoScreen", "ফিরে যাও returns to পারলে ঠেকাও")
	var start: Button = current_scene.find_child("Start_PHY_CH01", true, false)
	_assert(start.text == "ফলাফল যাচাই", "Chapter 1's button now goes straight to ফলাফল যাচাই")
	start.pressed.emit()
	await _settle()
	f = current_scene
	_assert(f.name == "FolafolScreen", "It opens ফলাফল যাচাই")
	_fill(f, 99)
	f._render()
	f.submit_assessment()
	await _settle()
	_assert(int(_db.get_chapter_progress("PHY_CH02")["unlocked"]) == 1, "Passing unlocks Chapter 2")
	f.get_node("%BackBtn").pressed.emit()
	await _settle()
	_assert(current_scene.find_child("Start_PHY_CH02", true, false) != null, "Chapter 2 can be opened on পারলে ঠেকাও")
	current_scene.find_child("Start_PHY_CH02", true, false).pressed.emit()
	await _settle()
	_assert(current_scene.name == "TeaStallStory" and current_scene.chapter_id == "PHY_CH02", "Chapter 2 opens with its own tea stall story")
	current_scene.get_node("%SkipBtn").pressed.emit()
	current_scene.get_node("%Action").pressed.emit()
	await _settle()
	await _check_chapter_two()


func _check_chapter_two() -> void:
	var m := current_scene
	_assert(m.name == "IllustratedMission" and m.chapter_id == "PHY_CH02" and m.scene_index == 0, "Chapter 2's story leads to its first illustrated scene")
	_assert(m.scenes.map(func(s): return str(s["scene_type"])) == ["entry", "main", "main", "main", "exit"], "Five scenes: entry, three main scenes, exit")
	for s in 5:
		_assert(m.scene_index == s and m.state == "story", "Chapter 2 scene %d opens with its story" % (s + 1))
		await _hush(m)
		await _settle()
		var chip: Rect2 = m.get_node("%TitleChip").get_global_rect()
		_assert(chip.position.x >= 60.0 and chip.end.x <= root.get_visible_rect().size.x, "   its title fits beside the back button")
		await _shot("n%d_story.png" % (s + 1))
		await _to_question(m)
		if s == 2:
			await _answer(m, ["0.5", "m/s"])
			_assert("সরণ" in m.get_node("%Bubble").full_text and "ইঙ্গিত ১" in m.get_node("%Bubble").full_text, "   a Chapter 2 mistake gets its own feedback and hint")
		for q in m.questions.size():
			var id := str(m._question()["challenge_id"])
			await _hush(m)
			var aid: Control = m.find_child("Aid", true, false)
			if aid != null:
				await create_timer(0.05).timeout
				var was: String = aid.caption()
				for tap in 3:
					await _click(aid)
				_assert(aid.caption() != was or id in ["PHY_CH02_CH008"], "   the drawing for %s answers taps" % id)
			await create_timer(0.4).timeout
			var scroll: ScrollContainer = m.get_node("%Scroll")
			# After a mistake the "কেন?" box shares the sheet, so a little scrolling is fine then.
			_assert(m.wrong_count > 0 or m.get_node("%Body").size.y <= scroll.size.y + 1.0, "   %s fits without scrolling (%d of %d)" % [id, m.get_node("%Body").size.y, scroll.size.y])
			await _shot("%s.png" % id)
			await _answer(m, RIGHT[id])
			_assert(m.state == "solved", "   %s accepts the right answer" % id)
			await _hush(m)
			m.get_node("%Action").pressed.emit()
			await _settle()
		_assert(m.state == "scene_clear", "Chapter 2 scene %d is clear" % (s + 1))
		await _hush(m)
		if s < 4:
			m.get_node("%Action").pressed.emit()
			await _settle()
	_assert("পরের অধ্যায় খুলে" not in m.get_node("%Bubble").full_text, "The last scene does not promise a chapter that is not made yet")
	_assert(int(_db.get_chapter_progress("PHY_CH03")["unlocked"]) == 0, "Chapter 3 is still locked")
	m.get_node("%Action").pressed.emit()
	await _settle()
	var f := current_scene
	_assert(f.name == "FolafolScreen" and f.chapter_id == "PHY_CH02", "Chapter 2's ফলাফল যাচাই follows its last scene")
	_fill(f, 99)
	f._render()
	f.submit_assessment()
	await _settle()
	var said := "".join(f.find_children("*", "Label", true, false).map(func(l): return l.text))
	_assert("ভবিষ্যতে যোগ করা হবে" in said and "নতুন অধ্যায় খুলে গেছে" not in said, "The result says Chapter 3 comes later")
	f.get_node("%BackBtn").pressed.emit()
	await _settle()
	var later: Button = current_scene.find_child("Start_PHY_CH03", true, false)
	_assert(later != null and later.text == "শীঘ্রই আসছে", "Chapter 3's button says it is coming")
	await _click(later)
	_assert(current_scene.has_node("ComingLater") and current_scene.name == "ParleThekaoScreen", "Tapping it explains that Chapter 3 will be added in the future")
	await _shot("later.png")
	await _click(current_scene.find_child("Ok", true, false))
	await _settle()
	_assert(not current_scene.has_node("ComingLater"), "ঠিক আছে closes the note")
