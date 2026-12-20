extends SceneTree
## Virtual Lab home: header, real progress/assignment data, navigation.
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
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(shot_name))


func _run() -> void:
	var db := root.get_node("LocalDB")
	var path := "user://test_virtual_lab_isolated.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if not db.open_database(path):
		push_error("Could not open the isolated database")
		quit(1)
		return
	db.upsert_experiment_progress("PHY_CH01_L01", "PHY_CH01", "in_progress", false)

	change_scene_to_file("res://scenes/virtual_lab/lab_screen.tscn")
	await process_frame
	await process_frame
	var lab := current_scene
	var picker: Control = lab.get_node("%LabPicker")
	_assert(picker.visible and not lab.get_node("Root").visible, "Lab opens on the experiment list")
	_assert(picker.find_child("AssignmentBanner", true, false) == null, "No banner without a teacher assignment")
	for id in ["PHY_CH01_L01", "PHY_CH02_L01", "PHY_CH04_L01"]:
		_assert(picker.find_child("Open_" + id, true, false) != null, "Pilot lab %s is listed" % id)
	_assert(picker.find_child("Open_PHY_CH02_L02", true, false) == null, "Deferred lab stays hidden")
	_assert("চলতি" in picker.find_child("Open_PHY_CH01_L01", true, false).text, "Started lab shows as current")
	var logo: TextureRect = picker.get_node("%Logo/LogoRect")
	_assert(logo.texture != null and logo.size.x > 200.0, "Biggan Bari logo is in the header")
	await _shot("lab_top.png")

	root.get_node("LocalDB").set_cache_json("cached_assignments", [
		{"status": "submitted", "assignments": {"experiment_id": "PHY_CH04_L01", "title_bn": "পুরোনো কাজ"}},
		{"status": "assigned", "assignments": {"experiment_id": "PHY_CH01_L01", "title_bn": "স্লাইড ক্যালিপার্স"}},
	])
	picker.refresh()
	await process_frame
	_assert(picker.find_child("AssignmentBanner", true, false) != null, "Open teacher assignment shows the banner")
	await create_timer(0.6).timeout
	var tap: Control = picker.find_child("TapArea", true, false)
	for id in ["PHY_CH01_L01", "PHY_CH02_L01", "PHY_CH04_L01"]:
		_assert(not tap.get_global_rect().intersects(picker.find_child("Open_" + id, true, false).get_global_rect()), "Bondhu Bot does not cover the %s button" % id)
	await _shot("lab_assignment.png")
	picker.scroll_vertical = 9999
	await _shot("lab_bottom.png")
	root.get_node("LocalDB").set_cache_json("cached_assignments", [
		{"status": "assigned", "assignments": {"experiment_id": "PHY_CH02_L02", "title_bn": "গতি"}},
	])
	picker.refresh()
	await process_frame
	_assert(picker.find_child("Open_PHY_CH02_L02", true, false) != null, "Deferred lab appears once assigned")

	picker.find_child("Open_PHY_CH02_L01", true, false).pressed.emit()
	await process_frame
	_assert(lab.has_node("ComingLater") and picker.visible and not lab.get_node("Root").visible, "Experiment 2 says it is coming, its page stays closed")
	_assert(db.get_experiment_progress("PHY_CH02_L01").is_empty(), "A coming lab is not saved as started")
	await _shot("lab_coming.png")
	lab.find_child("ComingLaterOk", true, false).pressed.emit()
	await process_frame
	await process_frame
	_assert(not lab.has_node("ComingLater"), "ঠিক আছে closes the message")

	# ডাকবাক্স opens a lab by id; a coming one must not open its page either.
	load("res://scenes/virtual_lab/lab_screen.gd").selected_experiment_id = "PHY_CH04_L01"
	change_scene_to_file("res://scenes/virtual_lab/lab_screen.tscn")
	await process_frame
	await process_frame
	lab = current_scene
	picker = lab.get_node("%LabPicker")
	_assert(lab.has_node("ComingLater") and picker.visible and not lab.get_node("Root").visible, "Experiment 4 from the mailbox shows the same message")
	lab.find_child("ComingLaterOk", true, false).pressed.emit()
	await process_frame
	picker.find_child("Open_PHY_CH01_L01", true, false).pressed.emit()
	await process_frame
	_assert(not picker.visible and lab._own_screen != null, "Experiment 1 still opens")
	lab._own_screen.back_requested.emit()
	await process_frame
	_assert(picker.visible, "Back from an experiment returns to the list")
	picker.get_node("%BackBtn").pressed.emit()
	await process_frame
	await process_frame
	_assert(current_scene.scene_file_path == "res://scenes/dashboard/student_dashboard.tscn", "ফিরে যাও returns a student to the student dashboard")

	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
