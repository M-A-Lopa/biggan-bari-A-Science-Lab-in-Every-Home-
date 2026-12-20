extends SceneTree
## Tea stall story for Chapters 1 and 2: full storyline in order, taps, layout, start button.
## Uses an isolated database. Pass "-- --shots=<dir>" (without --headless) to save screenshots.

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


func _wait_phase(story: Control, phase: String) -> bool:
	for i in 600:
		if story.phase == phase:
			return true
		await create_timer(0.02).timeout
	return false


func _run() -> void:
	var db := root.get_node("LocalDB")
	var path := "user://test_tea_stall_isolated.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if not db.open_database(path):
		push_error("Could not open the isolated database")
		quit(1)
		return
	change_scene_to_file("res://scenes/chapter_missions/tea_stall_story.tscn")
	await process_frame
	await process_frame
	var story := current_scene
	var preview: String = root.get_node("ContentLoader").get_chapter_meta("PHY_CH01")["preview_bn"]
	_assert("".join(story.beats.slice(1)).replace(" ", "") == preview.replace(" ", ""), "Every word of the storyline is told, in order")
	_assert(story.REPLIES["PHY_CH01"].size() == story.beats.size() - 1, "One student reply for each beat before the last")
	_assert(story.phase == "thinking" and story.get_node("%Dots").visible, "Typing dots show first")
	await create_timer(0.35).timeout
	await _shot("tea_dots.png")

	var action: Button = story.get_node("%Action")
	_assert(await _wait_phase(story, "typing"), "Then the words appear")
	await create_timer(0.8).timeout
	_assert(story.get_node("%Words").visible_ratio < 1.0 and story.get_node("%Words").visible_characters in story.WordReveal.word_ends(story.beats[0]) and action.disabled, "Whole words arrive one by one; the reply waits")
	await _shot("tea_typing.png")
	_assert(await _wait_phase(story, "ready") and not action.disabled, "The reply button appears when the line is done")

	for i in story.beats.size():
		_assert(story.beat == i, "Beat %d" % (i + 1))
		var bubble: Rect2 = story.get_node("%Bubble").get_global_rect()
		_assert(bubble.position.y >= 54.0 and bubble.position.x >= 0.0 and bubble.end.x <= root.get_visible_rect().size.x, "   bubble fits (top %d)" % bubble.position.y)
		if i == story.beats.size() - 1:
			break
		_assert("মিশন" not in action.text, "   no start button yet")
		await _click(action.get_global_rect().get_center())
		if i == 2:
			await create_timer(0.4).timeout
			await _shot("tea_reply.png")
		await _click(Vector2(200, 350))
		_assert(story.phase == "typing", "   a tap on the scene skips the dots")
		await _click(Vector2(200, 350))
		_assert(story.phase == "ready" and story.get_node("%Words").visible_ratio == 1.0, "   another tap shows the whole line")
		await create_timer(0.3).timeout
		if i == 3:
			await _shot("tea_long.png")
	_assert("মিশন শুরু" in action.text and not story.get_node("%SkipBtn").visible, "The story ends with the start button")
	await create_timer(2.0).timeout
	await _shot("tea_start.png")
	await _click(Vector2(200, 350))
	_assert(current_scene == story, "Tapping the scene does not start the mission")
	await _click(action.get_global_rect().get_center())
	for i in 3:
		await process_frame
	_assert(current_scene.name == "IllustratedMission" and current_scene.chapter_id == "PHY_CH01" and current_scene.scene_index == 0, "Start opens the mission's first scene")
	_assert(int(db.get_chapter_progress("PHY_CH01").get("mission_started", 0)) == 1, "The mission is recorded as started")
	change_scene_to_file("res://scenes/chapter_missions/tea_stall_story.tscn")
	for i in 3:
		await process_frame
	current_scene.get_node("%BackBtn").pressed.emit()
	for i in 3:
		await process_frame
	_assert(current_scene.name == "ParleThekaoScreen", "Back returns to the chapter list")
	await _check_chapter_two()
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check_chapter_two() -> void:
	load("res://scenes/chapter_missions/tea_stall_story.gd").selected_chapter_id = "PHY_CH02"
	change_scene_to_file("res://scenes/chapter_missions/tea_stall_story.tscn")
	for i in 3:
		await process_frame
	var story := current_scene
	var preview: String = root.get_node("ContentLoader").get_chapter_meta("PHY_CH02")["preview_bn"]
	_assert("".join(story.beats.slice(1)).replace(" ", "") == preview.replace(" ", ""), "Chapter 2: every word of its storyline is told, in order")
	_assert(story.beats[1].begins_with("রুমানা আজ প্রথমবারের মতো"), "Chapter 2: it starts with Rumana")
	_assert(story.REPLIES["PHY_CH02"].size() == story.beats.size() - 1, "Chapter 2: one student reply for each beat before the last")
	for i in story.beats.size():
		story._on_scene_tap()
		story._on_scene_tap()
		await create_timer(0.25).timeout
		var bubble: Rect2 = story.get_node("%Bubble").get_global_rect()
		_assert(story.beat == i and story.phase == "ready" and bubble.position.y >= 54.0, "Chapter 2: beat %d fits (top %d)" % [i + 1, bubble.position.y])
		if i == 4:
			await _shot("tea_ch2.png")
		if i < story.beats.size() - 1:
			story.get_node("%Action").pressed.emit()
	await create_timer(0.3).timeout
	await _shot("tea_ch2_start.png")
	story.get_node("%Action").pressed.emit()
	for i in 3:
		await process_frame
	_assert(current_scene.name == "IllustratedMission" and current_scene.chapter_id == "PHY_CH02" and current_scene.scene_index == 0, "Chapter 2: the button starts its mission at the first scene")
