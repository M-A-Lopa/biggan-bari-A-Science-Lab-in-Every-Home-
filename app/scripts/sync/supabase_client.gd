extends Node
## Supabase REST & Auth client using Godot HTTPRequest (no third-party SDK needed).
## Security rule: only the public publishable key + authenticated user JWT are used here;
## service_role is NEVER shipped in Godot or React.

const SUPABASE_URL := "https://phsipwlhuvueybryqxnv.supabase.co"
const SUPABASE_KEY := "sb_publishable_QNXpO49aqwCgQOm0Rv6D1Q_Ym0hmqxl"

signal auth_completed(ok: bool, message_bn: String, needs_email_verify: bool)
signal profile_synced(ok: bool, profile: Dictionary)
signal online_state_changed(is_online: bool)
signal session_expired
signal sync_batch_completed(pushed: int, failed: int, remaining: int)
## Teacher mail or assignments changed (new copy from the server, or read marks).
signal inbox_updated
## Work done on another phone has been saved on this one.
signal progress_downloaded
signal _refresh_finished

const ProgressDownload := preload("res://scripts/sync/progress_download.gd")
const SYNC_MAX_RETRIES := 10
## How often a signed-in student's app sends waiting work and looks for teacher mail.
const STUDENT_SYNC_SECONDS := 120.0

var is_online: bool = false
var cached_notifications: Array = []
var cached_assignments: Array = []
## The student's own lab reports that a teacher has reviewed.
var cached_lab_reviews: Array = []

var _flushing: bool = false
var _refreshing: bool = false
var _student_syncing: bool = false
var _downloading: bool = false
## Students whose saved work was already brought here since the app was last opened.
var _downloaded: Dictionary = {}


func _ready() -> void:
	load_cached_inbox()
	var timer := Timer.new()
	timer.wait_time = STUDENT_SYNC_SECONDS
	timer.autostart = true
	timer.timeout.connect(sync_student)
	add_child(timer)


func _notification(what: int) -> void:
	# Back from another app: new mail may be waiting.
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_downloaded.clear()
		sync_student()


## Sends the student's waiting work, then brings teacher mail and assignments up to date.
func sync_student() -> void:
	if _student_syncing or not has_saved_session() or str(LocalDB.get_profile().get("role", "student")) != "student":
		return
	_student_syncing = true
	if await ensure_fresh_session():
		# The teacher may have marked (or taken back) guardian consent since the last login.
		await fetch_my_profile()
		await download_progress()
		await flush_sync_queue()
		await fetch_my_mail_and_assignments()
	_student_syncing = false


## Brings the student's saved work to this phone, once per login or app start.
func download_progress() -> void:
	var p: Dictionary = LocalDB.get_profile()
	var user_id := str(p.get("user_id", ""))
	if _downloading or _downloaded.has(user_id) or str(p.get("access_token", "")) == "" or str(p.get("role", "student")) != "student":
		return
	_downloading = true
	if await ProgressDownload.new(self, user_id, str(p["access_token"])).run():
		_downloaded[user_id] = true
	_downloading = false
	progress_downloaded.emit()


## Access tokens last about an hour. Renews one that has run out or is about to.
func ensure_fresh_session() -> bool:
	var p: Dictionary = LocalDB.get_profile()
	var now := int(Time.get_unix_time_from_system())
	if str(p.get("access_token", "")) != "" and int(p.get("token_expires_at", 0)) > now + 60:
		return true
	if str(p.get("refresh_token", "")) == "":
		return str(p.get("access_token", "")) != ""
	return await try_refresh_session_background()


func load_cached_inbox() -> void:
	var n: Variant = LocalDB.get_cache_json("cached_notifications", [])
	var a: Variant = LocalDB.get_cache_json("cached_assignments", [])
	cached_notifications = n if n is Array else []
	cached_assignments = a if a is Array else []
	var r: Variant = LocalDB.get_cache_json("cached_lab_reviews", [])
	cached_lab_reviews = r if r is Array else []


func _clear_inbox() -> void:
	cached_notifications = []
	cached_assignments = []
	cached_lab_reviews = []
	for key in ["cached_notifications", "cached_assignments", "cached_lab_reviews"]:
		LocalDB.set_cache_json(key, [])
	inbox_updated.emit()


func _headers(access_token: String = "") -> PackedStringArray:
	var h := PackedStringArray([
		"apikey: " + SUPABASE_KEY,
		"Content-Type: application/json",
		"Accept: application/json",
	])
	if access_token != "":
		h.append("Authorization: Bearer " + access_token)
	return h


func has_saved_session() -> bool:
	var p: Dictionary = LocalDB.get_profile()
	if p.is_empty():
		return false
	return str(p.get("user_id", "")) != "" and (
		str(p.get("access_token", "")) != "" or str(p.get("refresh_token", "")) != ""
	)


func sign_up_teacher(
	full_name: String,
	email: String,
	school_name: String,
	mobile_number: String,
	password: String,
	privacy_accepted: bool
) -> Dictionary:
	return await _sign_up_internal(
		full_name,
		email,
		school_name,
		0,
		mobile_number,
		password,
		privacy_accepted,
		"teacher"
	)


func sign_up_student(
	full_name: String,
	email: String,
	school_name: String,
	class_grade: int,
	guardian_contact: String,
	password: String,
	privacy_accepted: bool
) -> Dictionary:
	return await _sign_up_internal(
		full_name,
		email,
		school_name,
		class_grade,
		guardian_contact,
		password,
		privacy_accepted,
		"student"
	)


func _sign_up_internal(
	full_name: String,
	email: String,
	school_name: String,
	class_grade: int,
	guardian_contact: String,
	password: String,
	privacy_accepted: bool,
	requested_role: String
) -> Dictionary:
	var body := {
		"email": email.strip_edges(),
		"password": password,
		"data": {
			"full_name": full_name.strip_edges(),
			"school_name": school_name.strip_edges(),
			"class_grade": class_grade,
			"guardian_contact": guardian_contact.strip_edges(),
			"privacy_accepted": privacy_accepted,
			"requested_role": requested_role,
		}
	}
	var res := await _http_json(
		HTTPClient.METHOD_POST,
		SUPABASE_URL + "/auth/v1/signup",
		_headers(),
		body
	)
	if not res["ok"]:
		var err_msg := _translate_auth_error(res)
		auth_completed.emit(false, err_msg, false)
		return {"ok": false, "message_bn": err_msg, "needs_email_verify": false}

	var data: Dictionary = res["data"]
	var user_obj: Dictionary = data.get("user", data) if data.has("user") else data
	var user_id := str(user_obj.get("id", ""))
	var access_token := str(data.get("access_token", ""))
	var refresh_token := str(data.get("refresh_token", ""))
	var expires_at := int(data.get("expires_at", 0))
	if expires_at == 0 and data.has("expires_in"):
		expires_at = int(Time.get_unix_time_from_system()) + int(data.get("expires_in", 3600))

	if user_id != "":
		_clear_inbox()
		LocalDB.upsert_profile({
			"user_id": user_id,
			"full_name": full_name.strip_edges(),
			"login_email": email.strip_edges(),
			"guardian_contact": guardian_contact.strip_edges(),
			"school_name": school_name.strip_edges(),
			"class_grade": class_grade,
			"role": "student" if requested_role == "student" else "pending",
			"requested_role": requested_role,
			"consent_marked": 0,
			"access_token": access_token,
			"refresh_token": refresh_token,
			"token_expires_at": expires_at,
			"privacy_accepted": 1 if privacy_accepted else 0,
		})

	var needs_verify := access_token == ""
	var teacher_approval_msg := "শিক্ষক/অভিভাবক নিবন্ধন সফল! অ্যাডমিন অনুমোদনের পর তুমি ড্যাশবোর্ড ব্যবহার করতে পারবে। ইমেইল যাচাই করো।"
	var student_msg := (
		"অ্যাকাউন্ট তৈরি হয়েছে! ইমেইলে পাঠানো ভেরিফিকেশন লিংক নিশ্চিত করে লগইন করো।"
		if needs_verify else
		"নিবন্ধন সফল হয়েছে! স্বাগতম বিজ্ঞান বাড়িতে।"
	)
	var msg: String = teacher_approval_msg if requested_role == "teacher" else student_msg
	is_online = true
	online_state_changed.emit(true)
	if not needs_verify:
		await fetch_my_profile()
	auth_completed.emit(true, msg, needs_verify)
	return {"ok": true, "message_bn": msg, "needs_email_verify": needs_verify}


func sign_in_student(email: String, password: String) -> Dictionary:
	var body := {
		"email": email.strip_edges(),
		"password": password,
	}
	var res := await _http_json(
		HTTPClient.METHOD_POST,
		SUPABASE_URL + "/auth/v1/token?grant_type=password",
		_headers(),
		body
	)
	if not res["ok"]:
		var err_msg := _translate_auth_error(res)
		auth_completed.emit(false, err_msg, false)
		return {"ok": false, "message_bn": err_msg}

	var data: Dictionary = res["data"]
	var user_obj: Dictionary = data.get("user", {})
	var user_id := str(user_obj.get("id", ""))
	var access_token := str(data.get("access_token", ""))
	var refresh_token := str(data.get("refresh_token", ""))
	var expires_at := int(Time.get_unix_time_from_system()) + int(data.get("expires_in", 3600))
	var meta: Dictionary = user_obj.get("user_metadata", {})

	# Another student signing in on this phone must not see the last one's mail.
	# Nor may they inherit that student's details or guardian consent.
	var known: Dictionary = LocalDB.get_profile()
	if str(known.get("user_id", "")) != user_id:
		_clear_inbox()
		known = {}
	LocalDB.upsert_profile({
		"user_id": user_id,
		"full_name": str(meta.get("full_name", known.get("full_name", ""))),
		"login_email": email.strip_edges(),
		"guardian_contact": str(meta.get("guardian_contact", known.get("guardian_contact", ""))),
		"school_name": str(meta.get("school_name", known.get("school_name", ""))),
		"class_grade": int(meta.get("class_grade", known.get("class_grade", 9))),
		"role": "student",
		"consent_marked": int(known.get("consent_marked", 0)),
		"access_token": access_token,
		"refresh_token": refresh_token,
		"token_expires_at": expires_at,
		"privacy_accepted": 1,
	})

	is_online = true
	online_state_changed.emit(true)
	await fetch_my_profile()
	_downloaded.erase(user_id)
	await download_progress()
	auth_completed.emit(true, "লগইন সফল হয়েছে!", false)
	sync_student.call_deferred()
	_schedule_background_flush()
	return {"ok": true, "message_bn": "লগইন সফল হয়েছে!"}


func send_password_reset(email: String) -> Dictionary:
	var res := await _http_json(
		HTTPClient.METHOD_POST,
		SUPABASE_URL + "/auth/v1/recover",
		_headers(),
		{"email": email.strip_edges()}
	)
	if res["ok"]:
		return {"ok": true, "message_bn": "পাসওয়ার্ড রিসেট ইমেইল পাঠানো হয়েছে (ইমেইল ঠিকানাটি অভিভাবকের হলে সেখানেই যাবে)।"}
	return {"ok": false, "message_bn": _translate_auth_error(res)}


## Checks the current password by signing in with it, then sets the new one.
## The fresh sign-in also satisfies Supabase's "recent login" rule for password changes.
func change_password(current_password: String, new_password: String) -> Dictionary:
	var p: Dictionary = LocalDB.get_profile()
	var email := str(p.get("login_email", ""))
	if email == "" or str(p.get("user_id", "")) == "":
		return {"ok": false, "field": "", "message_bn": "আগে লগইন করো, তারপর পাসওয়ার্ড বদলাও।"}
	var check := await _http_json(
		HTTPClient.METHOD_POST,
		SUPABASE_URL + "/auth/v1/token?grant_type=password",
		_headers(),
		{"email": email, "password": current_password}
	)
	if not check["ok"]:
		var wrong := _auth_error_code(check) == "invalid_credentials"
		return {"ok": false, "field": "current" if wrong else "", "message_bn": _password_error_bn(check)}
	var session: Dictionary = check["data"]
	var token := str(session.get("access_token", ""))
	if token == "" or str((session.get("user", {}) as Dictionary).get("id", "")) != str(p["user_id"]):
		return {"ok": false, "field": "", "message_bn": "অ্যাকাউন্ট মেলেনি। বের হয়ে আবার লগইন করো।"}
	LocalDB.upsert_profile({
		"access_token": token,
		"refresh_token": str(session.get("refresh_token", "")),
		"token_expires_at": int(Time.get_unix_time_from_system()) + int(session.get("expires_in", 3600)),
	})
	var res := await _http_json(
		HTTPClient.METHOD_PUT,
		SUPABASE_URL + "/auth/v1/user",
		_headers(token),
		{"password": new_password, "current_password": current_password}
	)
	if not res["ok"]:
		return {"ok": false, "field": "new", "message_bn": _password_error_bn(res)}
	return {"ok": true, "field": "", "message_bn": "পাসওয়ার্ড বদলে গেছে। পরের বার নতুন পাসওয়ার্ড দিয়ে লগইন করো।"}


func _auth_error_code(res: Dictionary) -> String:
	var data: Variant = res.get("data", {})
	if not (data is Dictionary):
		return ""
	var code := str(data.get("error_code", data.get("code", "")))
	var msg := str(data.get("msg", data.get("error_description", data.get("message", "")))).to_lower()
	if "invalid login" in msg:
		return "invalid_credentials"
	return code


func _password_error_bn(res: Dictionary) -> String:
	var http := int(res.get("code", 0))
	if http == 0:
		return "ইন্টারনেট সংযোগ নেই। পাসওয়ার্ড বদলাতে ইন্টারনেট লাগবে।"
	if http == 429:
		return "অনেকবার চেষ্টা হয়েছে। একটু পরে আবার চেষ্টা করো।"
	match _auth_error_code(res):
		"invalid_credentials":
			return "বর্তমান পাসওয়ার্ড ঠিক হয়নি। আবার লেখো।"
		"same_password":
			return "নতুন পাসওয়ার্ড আগেরটার মতোই। অন্য একটা দাও।"
		"weak_password":
			return "পাসওয়ার্ডটি সহজ। আরও বড় করো, অক্ষর ও সংখ্যা মিলিয়ে দাও।"
	return "পাসওয়ার্ড বদলানো যায়নি (%d)। আবার চেষ্টা করো।" % http


## Only one refresh runs at a time; other callers wait for its result.
func try_refresh_session_background() -> bool:
	if _refreshing:
		await _refresh_finished
		return int(LocalDB.get_profile().get("token_expires_at", 0)) > int(Time.get_unix_time_from_system())
	_refreshing = true
	var ok := await _refresh_session()
	_refreshing = false
	_refresh_finished.emit()
	return ok


func _refresh_session() -> bool:
	var p: Dictionary = LocalDB.get_profile()
	var refresh_token := str(p.get("refresh_token", ""))
	if refresh_token == "":
		is_online = false
		online_state_changed.emit(false)
		return false

	var res := await _http_json(
		HTTPClient.METHOD_POST,
		SUPABASE_URL + "/auth/v1/token?grant_type=refresh_token",
		_headers(),
		{"refresh_token": refresh_token}
	)
	if str(LocalDB.get_profile().get("refresh_token", "")) != refresh_token:
		return false  # signed out or switched account while waiting: drop the answer
	if not res["ok"]:
		var code := int(res.get("code", 0))
		if code in [400, 401, 403]:
			LocalDB.clear_session_tokens()
			session_expired.emit()
		else:
			is_online = false
			online_state_changed.emit(false)
		return false

	var data: Dictionary = res["data"]
	var new_access := str(data.get("access_token", ""))
	var new_refresh := str(data.get("refresh_token", refresh_token))
	var expires_at := int(Time.get_unix_time_from_system()) + int(data.get("expires_in", 3600))
	LocalDB.upsert_profile({
		"access_token": new_access,
		"refresh_token": new_refresh,
		"token_expires_at": expires_at,
	})
	is_online = true
	online_state_changed.emit(true)
	await flush_pending_profile_updates()
	await fetch_my_profile()
	_schedule_background_flush()
	return true


func fetch_my_profile() -> Dictionary:
	var p: Dictionary = LocalDB.get_profile()
	var user_id := str(p.get("user_id", ""))
	var token := str(p.get("access_token", ""))
	if user_id == "" or token == "":
		return p
	var url := SUPABASE_URL + "/rest/v1/profiles?id=eq." + user_id + "&select=id,full_name,login_email,guardian_contact,school_name,class_grade,role,consent_marked,privacy_accepted"
	var res := await _http_json(HTTPClient.METHOD_GET, url, _headers(token))
	if LocalDB.current_student_id() != user_id:
		return LocalDB.get_profile()  # switched account while waiting: drop the answer
	if res["ok"] and res["data"] is Array and res["data"].size() > 0:
		var remote: Dictionary = res["data"][0]
		LocalDB.upsert_profile({
			"full_name": str(remote.get("full_name", p.get("full_name", ""))),
			"school_name": str(remote.get("school_name", p.get("school_name", ""))),
			"guardian_contact": str(remote.get("guardian_contact", p.get("guardian_contact", ""))),
			"class_grade": int(remote.get("class_grade", p.get("class_grade", 9))),
			"role": str(remote.get("role", "student")),
			"consent_marked": 1 if bool(remote.get("consent_marked", false)) else 0,
			"privacy_accepted": 1 if bool(remote.get("privacy_accepted", false)) else 0,
		})
		var updated := LocalDB.get_profile()
		profile_synced.emit(true, updated)
		return updated
	return p


func update_student_name_and_school(full_name: String, school_name: String) -> Dictionary:
	var clean_name := full_name.strip_edges()
	var clean_school := school_name.strip_edges()
	if clean_name.length() < 2 or clean_school.length() < 2:
		return {"ok": false, "offline": false, "message_bn": "পূর্ণ নাম ও স্কুলের নাম সঠিকভাবে লেখো।"}

	LocalDB.upsert_profile({
		"full_name": clean_name,
		"school_name": clean_school,
	})
	var p: Dictionary = LocalDB.get_profile()
	var user_id := str(p.get("user_id", ""))
	var token := str(p.get("access_token", ""))
	if user_id == "" or token == "":
		LocalDB.enqueue_sync_event("profile_updated", "profile", {"full_name": clean_name, "school_name": clean_school}, user_id)
		return {"ok": true, "offline": true, "message_bn": "ফোনে প্রোফাইল সংরক্ষিত হয়েছে (ইন্টারনেট পেলে সিঙ্ক হবে)।"}

	var url := SUPABASE_URL + "/rest/v1/profiles?id=eq." + user_id
	var h := _headers(token)
	h.append("Prefer: return=representation")
	var res := await _http_json(
		HTTPClient.METHOD_PATCH,
		url,
		h,
		{"full_name": clean_name, "school_name": clean_school}
	)
	if res["ok"]:
		is_online = true
		online_state_changed.emit(true)
		_ack_profile_sync_events()
		return {"ok": true, "offline": false, "message_bn": "প্রোফাইল আপডেট হয়েছে।"}
	LocalDB.enqueue_sync_event("profile_updated", "profile", {"full_name": clean_name, "school_name": clean_school}, user_id)
	return {"ok": true, "offline": true, "message_bn": "ফোনে সংরক্ষিত হয়েছে (ইন্টারনেট পেলে সিঙ্ক হবে)।"}


func flush_pending_profile_updates() -> void:
	var p: Dictionary = LocalDB.get_profile()
	var user_id := str(p.get("user_id", ""))
	var token := str(p.get("access_token", ""))
	if user_id == "" or token == "":
		return
	var pending := LocalDB.get_pending_sync_events(false)
	var latest_profile_ev: Dictionary = {}
	for ev in pending:
		if str(ev.get("event_type", "")) == "profile_updated":
			latest_profile_ev = ev
	if latest_profile_ev.is_empty():
		return
	var payload: Variant = JSON.parse_string(str(latest_profile_ev.get("payload_json", "{}")))
	if not (payload is Dictionary):
		return
	var url := SUPABASE_URL + "/rest/v1/profiles?id=eq." + user_id
	var res := await _http_json(
		HTTPClient.METHOD_PATCH,
		url,
		_headers(token),
		{
			"full_name": str(payload.get("full_name", p.get("full_name", ""))),
			"school_name": str(payload.get("school_name", p.get("school_name", ""))),
		}
	)
	if res["ok"]:
		_ack_profile_sync_events()


func _ack_profile_sync_events() -> void:
	for ev in LocalDB.get_pending_sync_events(false):
		if str(ev.get("event_type", "")) == "profile_updated":
			LocalDB.mark_sync_acked(str(ev.get("event_uuid", "")))


## Downloads teacher notes, assignments and lab reviews. Keeps the last copy when offline.
func fetch_my_mail_and_assignments() -> Dictionary:
	var user_id := str(LocalDB.get_profile().get("user_id", ""))
	if user_id == "" or not await ensure_fresh_session():
		load_cached_inbox()
		return _inbox_result(false)
	var token := str(LocalDB.get_profile().get("access_token", ""))

	var n_res := await _http_json(HTTPClient.METHOD_GET, SUPABASE_URL + "/rest/v1/notifications?student_id=eq." + user_id
		+ "&order=created_at.desc&limit=50", _headers(token))
	var a_res := await _http_json(HTTPClient.METHOD_GET, SUPABASE_URL + "/rest/v1/assignment_students?student_id=eq." + user_id
		+ "&select=id,status,teacher_feedback,score_pct,reviewed_at,created_at,assignments(id,experiment_id,title_bn,instructions_bn,due_at)", _headers(token))
	var r_res := await _http_json(HTTPClient.METHOD_GET, SUPABASE_URL + "/rest/v1/experiment_submissions?student_id=eq." + user_id
		+ "&reviewed=eq.true&select=submission_uuid,experiment_id,assignment_id,teacher_feedback,submitted_at&order=submitted_at.desc&limit=50", _headers(token))

	# Signed out or switched account while waiting: drop the answer.
	var now_profile: Dictionary = LocalDB.get_profile()
	if str(now_profile.get("user_id", "")) != user_id or str(now_profile.get("access_token", "")) == "":
		return _inbox_result(false)

	if n_res["ok"] and n_res["data"] is Array:
		cached_notifications = n_res["data"]
		LocalDB.set_cache_json("cached_notifications", cached_notifications)
		is_online = true
		online_state_changed.emit(true)
	if a_res["ok"] and a_res["data"] is Array:
		cached_assignments = a_res["data"]
		LocalDB.set_cache_json("cached_assignments", cached_assignments)
	if r_res["ok"] and r_res["data"] is Array:
		cached_lab_reviews = r_res["data"]
		LocalDB.set_cache_json("cached_lab_reviews", cached_lab_reviews)
	inbox_updated.emit()
	return _inbox_result(n_res["ok"] and a_res["ok"] and r_res["ok"])


func _inbox_result(ok: bool) -> Dictionary:
	return {"ok": ok, "notifications": cached_notifications, "assignments": cached_assignments, "lab_reviews": cached_lab_reviews}


## Tells the server a teacher note was opened, so it stays read on another phone too.
func mark_notification_read(notification_id: String) -> void:
	for n in cached_notifications:
		if str(n.get("id", "")) == notification_id:
			n["is_read"] = true
	LocalDB.set_cache_json("cached_notifications", cached_notifications)
	if not await ensure_fresh_session():
		return
	var h := _headers(str(LocalDB.get_profile().get("access_token", "")))
	h.append("Prefer: return=minimal")
	await _http_json(HTTPClient.METHOD_PATCH, SUPABASE_URL + "/rest/v1/notifications?id=eq." + notification_id, h, {"is_read": true})


func logout() -> void:
	_clear_inbox()
	LocalDB.clear_session_tokens()


func flush_sync_queue() -> Dictionary:
	if _flushing:
		return {"ok": false, "pushed": 0, "failed": 0, "remaining": 0, "reason": "already_flushing"}
	var p: Dictionary = LocalDB.get_profile()
	var user_id := str(p.get("user_id", ""))
	var token := str(p.get("access_token", ""))
	if user_id == "" or token == "":
		return {"ok": false, "pushed": 0, "failed": 0, "remaining": 0, "reason": "not_signed_in"}
	if int(p.get("consent_marked", 0)) != 1:
		return {"ok": false, "pushed": 0, "failed": 0, "remaining": 0, "reason": "consent_not_marked"}

	_flushing = true
	if str(p.get("role", "student")) == "student":
		ProgressDownload.queue_journey()
	var events: Array = LocalDB.get_pending_sync_events(true)
	if events.any(func(e): return str(e["event_type"]) in ["chapter_progress_updated", "mission_progress_updated"]):
		if not await ProgressDownload.new(self, user_id, token).pull_chapters():
			_flushing = false
			return {"ok": false, "pushed": 0, "failed": 0, "remaining": events.size(), "reason": "offline"}
	var pushed := 0
	var failed := 0
	var session_bad := false
	for ev in events:
		if int(ev.get("retry_count", 0)) >= SYNC_MAX_RETRIES:
			continue
		if LocalDB.current_student_id() != user_id:
			break  # switched account while sending
		var res := await _dispatch_sync_event(ev, user_id, token)
		var code := int(res.get("code", 0))
		if res["ok"]:
			LocalDB.mark_sync_acked(str(ev["event_uuid"]))
			pushed += 1
		elif code in [401, 403]:
			session_bad = true
			break
		elif code == 0:
			break  # no internet: stop without using up the retries
		elif code == 404 and str(ev.get("event_type", "")) == "ai_detection_recorded":
			continue  # migration 0006 has not been run yet: keep the row waiting
		else:
			LocalDB.mark_sync_failed(str(ev["event_uuid"]), str(res.get("error", "http " + str(code))))
			failed += 1
	_flushing = false

	if session_bad:
		is_online = false
		online_state_changed.emit(false)
		session_expired.emit()

	var remaining_counts := LocalDB.get_sync_queue_counts()
	var remaining := int(remaining_counts.get("pending", 0)) + int(remaining_counts.get("failed", 0))
	sync_batch_completed.emit(pushed, failed, remaining)
	return {"ok": not session_bad, "pushed": pushed, "failed": failed, "remaining": remaining}


func _dispatch_sync_event(ev: Dictionary, user_id: String, token: String) -> Dictionary:
	var event_type := str(ev.get("event_type", ""))
	var payload_raw: Variant = JSON.parse_string(str(ev.get("payload_json", "{}")))
	var payload: Dictionary = payload_raw if payload_raw is Dictionary else {}

	match event_type:
		"attempt_recorded":
			return await _push_activity_attempt(payload, user_id, token)
		"error_logged":
			return await _push_error_log(payload, user_id, token)
		"assessment_completed":
			return await _push_assessment(payload, user_id, token)
		"profile_updated":
			return await _push_profile_update(payload, user_id, token)
		"experiment_submitted":
			return await _push_experiment_submission(payload, user_id, token)
		"experiment_post_lab_answered":
			return await _push_experiment_post_lab_answers(payload, token)
		"chapter_progress_updated":
			return await _push_chapter_progress(payload, user_id, token)
		"mission_progress_updated":
			return await _push_mission_progress(payload, user_id, token)
		"ai_detection_recorded":
			return await _push_ai_detection(payload, user_id, token)
		_:
			return await _push_generic_event(ev, payload, user_id, token)


func _as_bool(v: Variant) -> bool:
	if v is bool: return v
	if v is int: return v != 0
	if v is float: return v != 0.0
	if v is String: return v in ["1", "true", "True"]
	return false


func _only(src: Dictionary, keys: Array) -> Dictionary:
	var out := {}
	for k in keys:
		if src.has(k):
			out[k] = src[k]
	return out


func _rest_post(path: String, token: String, body: Variant) -> Dictionary:
	var h := _headers(token)
	h.append("Prefer: return=minimal")
	return await _http_json(HTTPClient.METHOD_POST, SUPABASE_URL + path, h, body)


func _push_activity_attempt(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	var row := _only(payload, [
		"attempt_uuid", "source_type", "activity_id", "chapter_id",
		"submitted_answer", "normalized_value", "submitted_unit",
		"error_category", "misconception_id", "created_at",
	])
	row["student_id"] = user_id
	row["is_correct"] = _as_bool(payload.get("is_correct", false))
	row["score_awarded"] = float(payload.get("score_awarded", 1.0 if row["is_correct"] else 0.0))
	row["hints_used"] = int(payload.get("hints_used", 0))
	var res := await _rest_post("/rest/v1/activity_attempts", token, row)
	return _normalize_insert_result(res)


func _push_error_log(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	var row := _only(payload, [
		"error_uuid", "attempt_uuid", "activity_id", "chapter_id",
		"concept_id", "student_answer", "accepted_answer",
		"error_category", "misconception_id", "explanation_bn", "created_at",
	])
	row["student_id"] = user_id
	var res := await _rest_post("/rest/v1/error_logs", token, row)
	return _normalize_insert_result(res)


func _push_ai_detection(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	var row := _only(payload, [
		"detection_uuid", "source", "activity_id", "chapter_id", "input_text", "status",
		"misconception_id", "error_category", "concept_id", "reasoning_label",
		"confidence", "model_version", "created_at",
	])
	row["student_id"] = user_id
	if payload.get("answer_correct") != null:
		row["answer_correct"] = _as_bool(payload["answer_correct"])
	return _normalize_insert_result(await _rest_post("/rest/v1/ai_detections", token, row))


func _push_assessment(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	var parent := {
		"attempt_uuid": str(payload.get("attempt_uuid", "")),
		"student_id": user_id,
		"chapter_id": str(payload.get("chapter_id", "")),
		"score_pct": float(payload.get("score_pct", 0.0)),
		"passed": _as_bool(payload.get("passed", false)),
		"auto_total": int(payload.get("auto_total", 0)),
		"auto_correct": int(payload.get("auto_correct", 0)),
		"created_at": str(payload.get("created_at", _now_iso())),
	}
	var parent_res := await _rest_post("/rest/v1/assessment_attempts", token, parent)
	var parent_norm := _normalize_insert_result(parent_res)
	if not parent_norm["ok"]:
		return parent_norm

	var answers: Array = payload.get("answers", [])
	if answers.is_empty():
		return parent_norm

	var rows: Array = []
	for a in answers:
		if not (a is Dictionary):
			continue
		var r := {
			"attempt_uuid": parent["attempt_uuid"],
			"student_id": user_id,
			"question_id": str(a.get("question_id", "")),
			"grading_mode": str(a.get("grading_mode", "")),
			"submitted_answer": str(a.get("submitted_answer", "")),
			"teacher_feedback": "",
			# The server only takes a list when every row has the same keys.
			"is_correct": null,
			"self_assessed_score": null,
		}
		if a.has("is_correct") and a.get("is_correct") != null:
			r["is_correct"] = _as_bool(a["is_correct"])
		if a.has("self_assessed_score") and a.get("self_assessed_score") != null:
			r["self_assessed_score"] = float(a["self_assessed_score"])
		rows.append(r)
	if rows.is_empty():
		return parent_norm

	var ans_res := await _rest_post("/rest/v1/assessment_answers", token, rows)
	return _normalize_insert_result(ans_res)


## Sends the progress as it is now, not as it was when the event was queued.
func _push_chapter_progress(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	payload = payload.merged(LocalDB.get_chapter_progress(str(payload.get("chapter_id", ""))), true)
	var row := {
		"student_id": user_id,
		"chapter_id": str(payload.get("chapter_id", "")),
		"unlocked": _as_bool(payload.get("unlocked", false)),
		"mission_started": _as_bool(payload.get("mission_started", false)),
		"mission_completed": _as_bool(payload.get("mission_completed", false)),
		"folafol_passed": _as_bool(payload.get("folafol_passed", false)),
		"best_score_pct": float(payload.get("best_score_pct", 0.0)),
		"mastery_pct": float(payload.get("mastery_pct", 0.0)),
		"updated_at": str(payload.get("client_updated_at", _now_iso())),
	}
	if row["chapter_id"] == "":
		return {"ok": true, "code": 200, "error": ""}
	var h := _headers(token)
	h.append("Prefer: return=minimal,resolution=merge-duplicates")
	var url := SUPABASE_URL + "/rest/v1/chapter_progress?on_conflict=student_id,chapter_id"
	var res := await _http_json(HTTPClient.METHOD_POST, url, h, row)
	return _normalize_insert_result(res)


func _push_mission_progress(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	for row in LocalDB.get_all_mission_progress():
		if str(row["scene_id"]) == str(payload.get("scene_id", "")):
			payload = payload.merged(row, true)
	var row := {
		"student_id": user_id,
		"scene_id": str(payload.get("scene_id", "")),
		"chapter_id": str(payload.get("chapter_id", "")),
		"completed": _as_bool(payload.get("completed", false)),
		"challenges_done": int(payload.get("challenges_done", 0)),
		"total_challenges": int(payload.get("total_challenges", 0)),
		"updated_at": str(payload.get("client_updated_at", _now_iso())),
	}
	if row["scene_id"] == "":
		return {"ok": true, "code": 200, "error": ""}
	var h := _headers(token)
	h.append("Prefer: return=minimal,resolution=merge-duplicates")
	var url := SUPABASE_URL + "/rest/v1/mission_progress?on_conflict=student_id,scene_id"
	var res := await _http_json(HTTPClient.METHOD_POST, url, h, row)
	return _normalize_insert_result(res)


func _push_experiment_submission(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	var row := {
		"submission_uuid": str(payload.get("submission_uuid", "")),
		"student_id": user_id,
		"experiment_id": str(payload.get("experiment_id", "")),
		"observations_json": payload.get("observations", []),
		"calculations_json": {
			"param_values": payload.get("param_values", {}),
			"student_calculations": payload.get("student_calculations", {}),
		},
		"post_lab_answers_json": payload.get("post_lab_answers", []),
		"submitted_at": str(payload.get("client_recorded_at", _now_iso())),
	}
	var assignment_id: String = str(payload.get("assignment_id", ""))
	if assignment_id != "":
		row["assignment_id"] = assignment_id
	var res := await _rest_post("/rest/v1/experiment_submissions", token, row)
	var norm := _normalize_insert_result(res)
	if norm["ok"] and assignment_id != "":
		await _mark_assignment_submitted(assignment_id, user_id, token)
	return norm


func _push_experiment_post_lab_answers(payload: Dictionary, token: String) -> Dictionary:
	var submission_uuid := str(payload.get("submission_uuid", ""))
	if submission_uuid == "":
		return {"ok": true, "code": 200, "error": ""}
	var url := SUPABASE_URL + "/rest/v1/experiment_submissions?submission_uuid=eq." + submission_uuid
	var body := {"post_lab_answers_json": payload.get("answers", {})}
	var res := await _http_json(HTTPClient.METHOD_PATCH, url, _headers(token), body)
	return _normalize_insert_result(res)


func _mark_assignment_submitted(assignment_id: String, user_id: String, token: String) -> void:
	var url := SUPABASE_URL + "/rest/v1/assignment_students?assignment_id=eq." + assignment_id + "&student_id=eq." + user_id
	await _http_json(HTTPClient.METHOD_PATCH, url, _headers(token), {"status": "submitted"})


func _push_profile_update(payload: Dictionary, user_id: String, token: String) -> Dictionary:
	var allowed := _only(payload, ["full_name", "school_name", "guardian_contact"])
	if allowed.is_empty():
		return {"ok": true, "code": 200, "error": ""}
	var url := SUPABASE_URL + "/rest/v1/profiles?id=eq." + user_id
	var res := await _http_json(HTTPClient.METHOD_PATCH, url, _headers(token), allowed)
	return _normalize_insert_result(res)


func _push_generic_event(ev: Dictionary, payload: Dictionary, user_id: String, token: String) -> Dictionary:
	var row := {
		"event_uuid": str(ev.get("event_uuid", "")),
		"student_id": user_id,
		"activity_id": str(ev.get("activity_id", "")),
		"event_type": str(ev.get("event_type", "")),
		"payload": payload,
	}
	var res := await _rest_post("/rest/v1/sync_events", token, row)
	return _normalize_insert_result(res)


func _normalize_insert_result(res: Dictionary) -> Dictionary:
	var code := int(res.get("code", 0))
	if res.get("ok", false) or code == 201 or code == 204:
		return {"ok": true, "code": code, "error": ""}
	if code == 409:
		return {"ok": true, "code": 409, "error": ""}
	return {"ok": false, "code": code, "error": str(res.get("error", ""))}


func _now_iso() -> String:
	return Time.get_datetime_string_from_system(true, true) + "Z"


func _schedule_background_flush() -> void:
	call_deferred("_run_background_flush")


func _run_background_flush() -> void:
	await flush_sync_queue()


func _http_json(method: int, url: String, headers: PackedStringArray, payload: Variant = null) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = 12.0
	add_child(req)

	var body_str := ""
	if payload != null:
		body_str = JSON.stringify(payload)

	var err := req.request(url, headers, method, body_str)
	if err != OK:
		req.queue_free()
		is_online = false
		online_state_changed.emit(false)
		return {"ok": false, "code": 0, "data": {}, "error": "network_request_failed"}

	var result: Array = await req.request_completed
	req.queue_free()

	var transport_result: int = result[0]
	var http_code: int = result[1]
	var resp_body: PackedByteArray = result[3]
	var text := resp_body.get_string_from_utf8()

	if transport_result != HTTPRequest.RESULT_SUCCESS or http_code == 0:
		is_online = false
		online_state_changed.emit(false)
		return {"ok": false, "code": 0, "data": {}, "error": "offline_or_timeout"}

	var parsed: Variant = JSON.parse_string(text) if text.strip_edges() != "" else {}
	if parsed == null:
		parsed = {"raw": text}

	return {
		"ok": http_code >= 200 and http_code < 300,
		"code": http_code,
		"data": parsed,
		"error": "" if (http_code >= 200 and http_code < 300) else str(parsed),
	}


func _translate_auth_error(res: Dictionary) -> String:
	if int(res.get("code", 0)) == 0:
		return "ইন্টারনেট সংযোগ নেই। নিবন্ধন ও প্রথম লগইনের জন্য ইন্টারনেট প্রয়োজন।"
	var data: Variant = res.get("data", {})
	var msg := ""
	if data is Dictionary:
		msg = str(data.get("msg", data.get("error_description", data.get("message", "")))).to_lower()
	if "invalid login" in msg or "invalid_credentials" in msg:
		return "ইমেইল বা পাসওয়ার্ড সঠিক নয়।"
	if "already registered" in msg or "user_already_exists" in msg:
		return "এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট খোলা হয়েছে। লগইন করো।"
	if "email not confirmed" in msg:
		return "আগে ইমেইলে পাঠানো ভেরিফিকেশন লিংকে ক্লিক করে নিশ্চিত করো।"
	if "password" in msg and "6" in msg:
		return "পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।"
	return "সংযোগে সমস্যা হয়েছে (%s)। আবার চেষ্টা করো।" % str(res.get("code", 0))
