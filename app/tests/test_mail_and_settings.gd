extends SceneTree
## Check for ডাকবাক্স, আমার সেটিংস and the font choice, on its own database. Never contacts the server.
## Run: godot --headless --path app -s res://tests/test_mail_and_settings.gd
## Pictures: add "-- --shots=<folder>" and drop --headless.

const DB_PATH := "user://test_mail_settings.db"
const FONT_PREFS := "user://test_app_settings.cfg"
const FAKE_SERVER := """extends "res://scripts/sync/supabase_client.gd"
var routes := {}
var sent: Array = []
func _http_json(method: int, url: String, headers: PackedStringArray, payload: Variant = null) -> Dictionary:
	sent.append({"method": method, "url": url, "payload": payload, "headers": headers})
	for part in routes:
		if part in url:
			return routes[part]
	return {"ok": false, "code": 0, "data": {}, "error": "offline"}
"""
const SCREENS := ["scenes/dashboard/student_dashboard", "scenes/dashboard/mailbox", "scenes/dashboard/error_notebook",
	"scenes/dashboard/student_analytics", "scenes/virtual_lab/lab_screen", "scenes/virtual_lab/exp1_calipers",
	"scenes/chapter_missions/parle_thekao_screen", "scenes/chapter_missions/tea_stall_story",
	"scenes/chapter_missions/illustrated_mission", "scenes/chapter_missions/folafol_screen",
	"scenes/bondhu_bot/bondhu_chat", "scenes/welcome/welcome_screen", "scenes/authentication/auth_screen"]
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


func _open_scene(path: String) -> Control:
	var s: Control = load(path).instantiate()
	root.add_child(s)
	for i in 4:
		await process_frame
	return s


func _shot(file: String) -> void:
	if _shots == "":
		return
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots + "/" + file + ".png")


func _text(node: Node) -> String:
	var out := str(node.get("text")) + "\n" if node is Label or node is Button else ""
	for c in node.get_children():
		out += _text(c)
	return out


func _btn(page: Node, id: String) -> Button:
	return page.find_child(id, true, false) as Button


func _iso(offset_hours: float) -> String:
	return Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system() + offset_hours * 3600)) + "+00:00"


func _ok(data: Variant) -> Dictionary:
	return {"ok": true, "code": 200, "data": data, "error": ""}


func _err(code: int, error_code: String) -> Dictionary:
	return {"ok": false, "code": code, "data": {"error_code": error_code, "msg": error_code}, "error": error_code}


func _run() -> void:
	var db := root.get_node("LocalDB")
	var supa := root.get_node("SupabaseClient")
	var fonts := root.get_node("AppFont")
	fonts.prefs_path = FONT_PREFS
	fonts._apply("default")
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(DB_PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DB_PATH + suffix))
	_assert(db.open_database(DB_PATH), "open isolated LocalDB")
	# No tokens: the app's own client stays off the network.
	db.upsert_profile({"user_id": "u1", "full_name": "মেহরিন আক্তার", "login_email": "student@example.test", "class_grade": 9, "role": "student"})

	var notes := [
		{"id": "n1", "kind": "assignment", "title_bn": "নতুন ল্যাব কাজ", "body_bn": "x", "assignment_id": "a1", "is_read": false, "created_at": _iso(-2)},
		{"id": "n2", "kind": "info", "title_bn": "কালকের ক্লাস", "body_bn": "কাল ল্যাব খাতা সঙ্গে আনবে।", "assignment_id": null, "is_read": false, "created_at": _iso(-30)},
		{"id": "n3", "kind": "assignment", "title_bn": "মুছে ফেলা কাজ", "body_bn": "", "assignment_id": null, "is_read": false, "created_at": _iso(-40)},
	]
	var rows := [
		{"id": "r1", "status": "assigned", "teacher_feedback": "", "score_pct": null, "reviewed_at": null, "created_at": _iso(-2),
			"assignments": {"id": "a1", "experiment_id": "PHY_CH01_L01", "title_bn": "স্লাইড ক্যালিপার্স দিয়ে আয়তন মাপো", "instructions_bn": "সিলিন্ডার A-এর দৈর্ঘ্য ও ব্যাস তিনবার মেপে গড় নাও। তারপর আয়তন বের করে রিপোর্ট জমা দাও।", "due_at": null}},
		{"id": "r2", "status": "reviewed", "teacher_feedback": "খুব ভালো হয়েছে! শূন্য ত্রুটি বাদ দিতে ভুলো না।", "score_pct": 85, "reviewed_at": _iso(-5), "created_at": _iso(-90),
			"assignments": {"id": "a2", "experiment_id": "PHY_CH01_L01", "title_bn": "ব্যাস মাপার অনুশীলন", "instructions_bn": "ব্যাস মাপো", "due_at": _iso(-300)}},
	]
	var reviews := [
		{"submission_uuid": "s1", "experiment_id": "PHY_CH01_L01", "assignment_id": "a2", "teacher_feedback": "dup", "submitted_at": _iso(-80)},
		{"submission_uuid": "s2", "experiment_id": "PHY_CH01_L01", "assignment_id": null, "teacher_feedback": "নিজে থেকে করেছ, দারুণ!", "submitted_at": _iso(-60)},
	]

	# --- The real client code, against a fake server ---
	var src := GDScript.new()
	src.source_code = FAKE_SERVER
	src.reload()
	var fake: Node = src.new()
	root.add_child(fake)
	db.upsert_profile({"access_token": "old", "refresh_token": "ref", "token_expires_at": 5})
	fake.routes = {
		"grant_type=refresh_token": _ok({"access_token": "fresh", "refresh_token": "ref2", "expires_in": 3600}),
		"/notifications?": _ok(notes), "/assignment_students?": _ok(rows), "/experiment_submissions?": _ok(reviews), "/profiles?": _ok([]),
	}
	var got: Dictionary = await fake.fetch_my_mail_and_assignments()
	_assert(got["ok"] and got["assignments"].size() == 2, "mail downloaded")
	_assert(db.get_profile()["access_token"] == "fresh", "an expired login is renewed first")
	_assert(fake.sent.filter(func(q): return "/notifications?" in q["url"])[0]["headers"].has("Authorization: Bearer fresh"), "download uses the renewed login")
	fake.routes = {}
	got = await fake.fetch_my_mail_and_assignments()
	_assert(not got["ok"] and got["notifications"].size() == 3, "offline keeps the last copy")

	# --- Password change ---
	var session := {"access_token": "t2", "refresh_token": "r2", "expires_in": 3600, "user": {"id": "u1"}}
	fake.routes = {"grant_type=password": _err(400, "invalid_credentials")}
	fake.sent.clear()
	var r: Dictionary = await fake.change_password("wrong1", "newpass1")
	_assert(not r["ok"] and r["field"] == "current" and fake.sent.size() == 1, "wrong current password is refused and nothing is changed")
	fake.routes = {"grant_type=password": _ok(session), "/auth/v1/user": _ok({"id": "u1"})}
	fake.sent.clear()
	r = await fake.change_password("oldpass1", "newpass1")
	var put: Dictionary = fake.sent[-1]
	_assert(r["ok"] and put["method"] == HTTPClient.METHOD_PUT and put["payload"]["password"] == "newpass1", "right password sends the change")
	_assert(put["headers"].has("Authorization: Bearer t2") and db.get_profile()["refresh_token"] == "r2", "change uses and keeps the new login")
	fake.routes["/auth/v1/user"] = _err(422, "weak_password")
	r = await fake.change_password("oldpass1", "newpass1")
	_assert(not r["ok"] and "সহজ" in r["message_bn"], "weak password explained in Bangla")
	fake.routes = {}
	r = await fake.change_password("oldpass1", "newpass1")
	_assert(not r["ok"] and "ইন্টারনেট" in r["message_bn"], "offline explained")
	fake.queue_free()

	db.clear_session_tokens()
	supa.load_cached_inbox()
	var mail: GDScript = load("res://scripts/progress/student_mail.gd")

	# --- Dashboard badge ---
	var dash := await _open_scene("res://scenes/dashboard/student_dashboard.tscn")
	_assert(dash.get_node("%MailboxItem").get("badge_text") == "৪", "dashboard badge counts new letters: " + str(dash.get_node("%MailboxItem").get("badge_text")))
	await _shot("1_dashboard")
	dash.free()

	# --- ডাকবাক্স ---
	var page := await _open_scene("res://scenes/dashboard/mailbox.tscn")
	var text := _text(page)
	_assert("স্লাইড ক্যালিপার্স দিয়ে আয়তন মাপো" in text and "কালকের ক্লাস" in text, "assignment and message listed")
	_assert("স্কোর ৮৫%" in text and "নিজে থেকে করেছ" in text, "feedback on assigned and own labs listed")
	_assert(not ("dup" in text) and not ("মুছে ফেলা" in text), "no doubles, withdrawn work hidden")
	await _shot("2_mail")
	_btn(page.find_child("Letter_" + "a:a1".validate_node_name(), true, false), "Open").pressed.emit()
	await process_frame
	_assert(_btn(page, "GoToLab") != null and _btn(page, "GoToWeek") != null, "opened assignment offers the lab and this week's work")
	_assert("তিনবার মেপে" in _text(page) and (page._stats[0].find_child("Value", true, false) as Label).text == "৩", "opening shows the instructions and marks it read")
	await _shot("3_mail_assignment_open")
	_btn(page, "Tab_feedback").pressed.emit()
	await process_frame
	_assert("ব্যাস মাপার" in _text(page._list) and not ("কালকের ক্লাস" in _text(page._list)), "feedback tab filters")
	for n in page._list.get_children():
		if n.name.begins_with("Letter_f"):
			_btn(n, "Open").pressed.emit()
	await process_frame
	_assert("শূন্য ত্রুটি বাদ" in _text(page._list), "feedback opens")
	await _shot("4_mail_feedback_open")
	page.free()
	_assert(mail.unread_count() == 2, "read marks survive reopening")
	supa.cached_assignments[1]["teacher_feedback"] = "আবার দেখো"
	_assert(mail.unread_count() == 3, "edited feedback is new again")

	# --- আমার অগ্রগতি follows the same data ---
	var prog := await _open_scene("res://scenes/dashboard/student_analytics.tscn")
	_assert("স্লাইড ক্যালিপার্স দিয়ে আয়তন মাপো" in _text(prog._week_holder) and "শেষ সময় দেওয়া নেই" in _text(prog._week_holder), "this week's work shows the assignment")
	supa.cached_assignments[0]["status"] = "submitted"
	supa.inbox_updated.emit()
	await process_frame
	_assert(not ("স্লাইড ক্যালিপার্স দিয়ে আয়তন মাপো" in _text(prog._week_holder)), "this week's work updates while open")
	supa.cached_assignments[0]["status"] = "assigned"
	supa.cached_assignments[0]["assignments"]["due_at"] = _iso(0.01)
	supa.inbox_updated.emit()
	await process_frame
	await process_frame
	prog._scroll.ensure_control_visible(_btn(prog, "OpenMail"))
	await _shot("5_this_week")
	prog.free()

	# --- আমার সেটিংস ---
	var st := await _open_scene("res://scenes/dashboard/student_settings.tscn")
	await _shot("6_settings")
	_btn(st, "SavePassword").pressed.emit()
	_assert("বর্তমান পাসওয়ার্ড লেখো" in st._message.text, "empty form explained")
	st._fields["current"].text = "oldpass1"
	st._fields["new"].text = "abc"
	st._on_save()
	_assert("৬ অক্ষর" in st._message.text, "short password refused")
	st._fields["new"].text = "newpass1"
	st._fields["again"].text = "newpass2"
	st._on_save()
	_assert("মেলেনি" in st._message.text, "mismatch refused")
	(st.find_child("ShowPassword", true, false) as CheckBox).button_pressed = true
	_assert(not st._fields["new"].secret, "show password works")

	# --- Font choice ---
	var baloo: FontFile = load("res://assets/fonts/BalooDa2-Variable.ttf")
	var hind: FontFile = load("res://assets/fonts/HindSiliguri-Regular.ttf")
	var bold: FontFile = load("res://assets/fonts/HindSiliguri-Bold.ttf")
	var width := func(f: FontFile) -> float: return f.get_string_size("ডাকবাক্সে শিক্ষকের চিঠি", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var before: Array = [baloo, hind, bold].map(width)
	for id in ["hind", "baloo", "default"]:
		_btn(st, "Font_" + id).pressed.emit()
		for i in 3:
			await process_frame
		_assert(fonts.current == id and _btn(st, "Font_" + id).text.begins_with("✓"), "font choice: " + id)
		match id:
			"hind":
				_assert(width.call(baloo) == before[1], "all letters become Hind Siliguri")
			"baloo":
				_assert(width.call(hind) == before[0], "all letters become Baloo")
				_assert(width.call(bold) > width.call(hind), "Baloo titles are still bold")
			"default":
				_assert([baloo, hind, bold].map(width) == before, "going back restores the original look")
		st.scroll.scroll_vertical = 9999
		await _shot("7_settings_font_" + id)
	var cfg := ConfigFile.new()
	_assert(cfg.load(FONT_PREFS) == OK and cfg.get_value("look", "font") == "default", "choice saved on the phone")
	st.free()

	# Pictures of the other screens in each font, to look for broken layouts.
	if _shots != "":
		for id in ["default", "hind", "baloo"]:
			fonts.choose(id)
			for s in SCREENS:
				var v := await _open_scene("res://%s.tscn" % s)
				for i in 40:
					await process_frame
				await _shot("font_%s_%s" % [s.get_file(), id])
				v.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FONT_PREFS))

	if _failures.is_empty():
		print("ALL MAIL AND SETTINGS TESTS PASSED")
		quit(0)
	else:
		print("FAILED: ", _failures)
		quit(1)
