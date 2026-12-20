extends SceneTree
## The chapter page: locks, unlocking after Chapter 1, tabs, panel and the way in from the dashboard.
## Run: godot --headless --path app -s res://tests/test_journey_page.gd   (pictures: -- --shots=<folder>, no --headless)

const SAVE := "user://test_journey_page.json"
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


func _shot(file: String) -> void:
	for i in 6:
		await process_frame
	if _shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shots + "/" + file + ".png")


func _open(save: Dictionary) -> Control:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(save))
	f.close()
	var p: Control = load("res://scientist_journey/scenes/ui/journey_page.tscn").instantiate()
	p.save_path = SAVE
	root.add_child(p)
	await process_frame
	await process_frame
	return p


func _tap(p: Control, id: String) -> void:
	(p.find_child("Chapter_" + id, true, false) as Button).pressed.emit()
	await process_frame


func _run() -> void:
	var p := await _open({})
	_assert(p.states["SJ_C1"] == "open" and p.states["SJ_C2"] == "locked" and p.states["SJ_C6"] == "locked", "a new student can open only Chapter 1")
	await _shot("1_new")
	await _tap(p, "SJ_C2")
	_assert(p.find_child("PlayButton", true, false) == null, "locked Chapter 2 has no play button")
	await _shot("2_locked")
	p.close_panel()
	await process_frame
	await _tap(p, "SJ_C1")
	_assert(p.find_child("PlayButton", true, false) != null, "Chapter 1 can be started")
	await _shot("3_chapter1")
	p.free()

	p = await _open({"chapter": "SJ_C1", "goal": 5, "xp": 145, "finished": false, "found": ["OBS_SUN"]})
	_assert(p.states["SJ_C1"] == "playing" and p.states["SJ_C2"] == "locked", "half way through, Chapter 2 is still locked")
	p.free()

	p = await _open({"chapter": "SJ_C1", "goal": 9, "xp": 405, "finished": true, "found": ["OBS_SUN", "EXP_TOUCH"], "items": {"toolkit": 1}})
	_assert(p.states["SJ_C1"] == "cleared" and p.states["SJ_C2"] == "soon" and p.states["SJ_C3"] == "locked", "clearing Chapter 1 opens Chapter 2 only")
	await _shot("4_cleared")
	p._scroll.scroll_vertical = 420
	await _shot("5_path")
	await _tap(p, "SJ_C2")
	await _shot("6_chapter2")
	p.close_panel()
	p.show_tab("book")
	await _shot("7_book")
	p.show_tab("powers")
	await _shot("8_powers")
	p.free()

	p = await _open({"chapter": "SJ_C1", "goal": 2, "xp": 20, "finished": false, "cleared": ["SJ_C1"], "best": {"xp": 405, "found": ["OBS_SUN"]}})
	_assert(p.states["SJ_C1"] == "cleared" and p.states["SJ_C2"] == "soon" and p.xp() == 405, "replaying Chapter 1 never locks Chapter 2 or loses XP")
	p.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

	var dash: Control = load("res://scenes/dashboard/student_dashboard.tscn").instantiate()
	root.add_child(dash)
	current_scene = dash
	dash.get_node("%AdventureItem").pressed.emit()
	for i in 5:
		await process_frame
	_assert(current_scene != null and current_scene.name == "JourneyPage", "the dashboard opens the chapter page")
	(current_scene.find_child("BackButton", true, false) as Button).pressed.emit()
	for i in 5:
		await process_frame
	_assert(current_scene != null and current_scene.name == "StudentDashboard", "back returns to the dashboard")
	print("RESULT: ", "ALL PASS" if _failures.is_empty() else "FAILED %s" % str(_failures))
	quit(0 if _failures.is_empty() else 1)
