extends SceneTree
## পারলে ঠেকাও chapter list: opened from the dashboard, real lock states, navigation, bot chat.
## Uses an isolated database. Pass "-- --shots=<dir>" (without --headless) to save screenshots.

const IDS := ["PHY_CH01", "PHY_CH02", "PHY_CH03", "PHY_CH04"]

var _failures := 0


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
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(shot_name))


func _click(pos: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev, true)
		await process_frame


func _settle() -> void:
	for i in 3:
		await process_frame


func _start(id: String) -> Button:
	return current_scene.find_child("Start_" + id, true, false)


func _run() -> void:
	var db := root.get_node("LocalDB")
	var path := "user://test_parle_thekao_isolated.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if not db.open_database(path):
		push_error("Could not open the isolated database")
		quit(1)
		return

	change_scene_to_file("res://scenes/dashboard/student_dashboard.tscn")
	await _settle()
	current_scene.get_node("%MissionItem").pressed.emit()
	await _settle()
	var screen := current_scene
	_assert(screen.name == "ParleThekaoScreen", "পারলে ঠেকাও on the dashboard opens the chapter list")
	_assert(screen.get_node("%Cards").get_child_count() == 4, "Four chapter cards")
	_assert(_start("PHY_CH01") != null, "Chapter 1 is open for a new student")
	for id in IDS.slice(1):
		_assert(_start(id) == null and screen.find_child("Card_" + id, true, false).find_child("Locked", true, false) != null, "%s is locked for a new student" % id)
	_assert(screen.find_child("Tick", true, false) == null, "No tick before a chapter is passed")
	_assert(screen.get_node("Scroll/Page").size.y <= root.get_visible_rect().size.y, "Everything fits without scrolling")

	var bot: Control = screen.get_node("%BondhuBot")
	var tap: Control = bot.get_node("%TapArea")
	for i in bot.messages.size():
		bot._show_message(i)
		await _settle()
		_assert(tap.get_global_rect().position.x >= screen.get_node("%Cards").get_global_rect().end.x, "Bondhu Bot line %d stays off the cards" % (i + 1))
		_assert(tap.get_global_rect().end.x <= root.get_visible_rect().size.x, "Bondhu Bot line %d stays on screen" % (i + 1))
	await _shot("parle_bot_line2.png")
	bot._show_message(0)
	await _shot("parle_new_student.png")
	var logo: Control = screen.get_node("%Logo")
	var logo_y := logo.position.y
	await create_timer(0.8).timeout
	_assert(not is_equal_approx(logo_y, logo.position.y), "The logo floats")

	await _click(tap.get_global_rect().get_center())
	await create_timer(0.4).timeout
	_assert(screen.has_node("BondhuChat"), "Tapping Bondhu Bot opens the chat")
	await _shot("parle_chat.png")
	if screen.has_node("BondhuChat"):
		screen.get_node("BondhuChat/%BackBtn").pressed.emit()
		await _settle()
	_assert(current_scene == screen and not screen.has_node("BondhuChat"), "Closing the chat returns to the chapter list")

	var order := 0
	for id in IDS:
		order += 1
		_assert(_start(id) != null, "%s can be opened" % id)
		await _click(_start(id).get_global_rect().get_center())
		await _settle()
		if id in ["PHY_CH01", "PHY_CH02"]:
			_assert(current_scene.name == "TeaStallStory" and current_scene.chapter_id == id, "%s opens the tea stall story" % id)
			current_scene.get_node("%SkipBtn").pressed.emit()
			current_scene.get_node("%Action").pressed.emit()
			await _settle()
			_assert(current_scene.scene_index == 0, "The mission starts at its first scene")
			_assert(current_scene.name == "IllustratedMission" and current_scene.chapter_id == id and current_scene.scenes.size() > 0, "%s opens its own missions" % id)
			current_scene.get_node("%BackBtn").pressed.emit()
		else:
			_assert(current_scene.has_node("ComingLater"), "%s says it will be added later" % id)
			await _click(current_scene.find_child("Ok", true, false).get_global_rect().get_center())
		await _settle()
		_assert(current_scene.name == "ParleThekaoScreen", "Back on the chapter list")
		if order == 1:
			db.save_assessment_result({"chapter_id": id, "score_pct": 40.0, "passed": false})
			current_scene.refresh()
			_assert(_start("PHY_CH02") == null, "Failing ফলাফল যাচাই keeps the next chapter locked")
		db.save_assessment_result({"chapter_id": id, "score_pct": 80.0, "passed": true})
		current_scene.refresh()
		await _settle()
		_assert(current_scene.find_child("Card_" + id, true, false).find_child("Tick", true, false) != null, "%s shows a tick once passed" % id)
		if order < 4:
			_assert((_start(IDS[order]) != null) and (order == 3 or _start(IDS[order + 1]) == null), "Passing %s unlocks only the next chapter" % id)
		if order == 1:
			await _shot("parle_ch1_passed.png")

	current_scene.get_node("%BackBtn").pressed.emit()
	await _settle()
	_assert(current_scene.scene_file_path == "res://scenes/dashboard/student_dashboard.tscn", "Back returns to the dashboard")
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
