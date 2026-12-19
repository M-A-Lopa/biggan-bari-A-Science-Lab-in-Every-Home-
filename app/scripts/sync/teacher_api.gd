extends Node
## Supabase REST calls used by the teacher dashboard.
## Every call goes out with the signed-in teacher's JWT; row-level security on the
## server decides what the teacher may read or change (see backend/migrations).
## Needs migration 0005_teacher_dashboard.sql for: adding/removing students,
## per-student scores on assignments, and the fixed assignment policies.

const SB := preload("res://scripts/sync/supabase_client.gd")

## False once the server says assignment_students has no score_pct column (0005 not applied).
var scores_supported: bool = true


func my_id() -> String:
	return str(LocalDB.get_profile().get("user_id", ""))


# ---------------------------------------------------------------------------
# Transport
# ---------------------------------------------------------------------------

func _send(method: int, path: String, body: Variant = null, prefer: String = "", with_token: bool = true) -> Dictionary:
	var token := str(LocalDB.get_profile().get("access_token", "")) if with_token else ""
	var h: PackedStringArray = SupabaseClient._headers(token)
	if prefer != "":
		h.append("Prefer: " + prefer)
	return await SupabaseClient._http_json(method, SB.SUPABASE_URL + path, h, body)


## Sends a request; on 401 (expired JWT) refreshes the session once and retries.
func _req(method: int, path: String, body: Variant = null, prefer: String = "") -> Dictionary:
	var res := await _send(method, path, body, prefer)
	if int(res.get("code", 0)) == 401:
		var refreshed: bool = await SupabaseClient.try_refresh_session_background()
		if refreshed:
			res = await _send(method, path, body, prefer)
	return res


static func error_text(res: Dictionary) -> String:
	if int(res.get("code", 0)) == 0:
		return "ইন্টারনেট সংযোগ পাওয়া যায়নি। আবার চেষ্টা করো।"
	var raw := str(res.get("error", ""))
	var data: Variant = res.get("data", {})
	if data is Dictionary:
		raw = str(data.get("message", data.get("msg", data.get("error_description", raw))))
	if "student_not_found" in raw:
		return "এই ইমেইলে কোনো শিক্ষার্থীর অ্যাকাউন্ট পাওয়া যায়নি।"
	if "different_school" in raw:
		return "এই শিক্ষার্থী অন্য স্কুলের শিক্ষকের তালিকায় আছে। স্কুলের অ্যাডমিনের সাহায্য নাও।"
	if "not_a_student" in raw:
		return "এই অ্যাকাউন্টটি শিক্ষার্থীর নয়।"
	if "not_a_teacher" in raw:
		return "তোমার অ্যাকাউন্ট এখনো শিক্ষক হিসেবে অনুমোদিত নয়।"
	if "already registered" in raw or "already been registered" in raw:
		return "এই ইমেইলে আগে থেকেই অ্যাকাউন্ট আছে। 'ইমেইল দিয়ে যুক্ত করো' ব্যবহার করো।"
	if "teacher_link_student" in raw or "Could not find the function" in raw:
		return "সার্ভারে নতুন মাইগ্রেশন (0005) এখনো চালানো হয়নি।"
	if "row-level security" in raw or int(res.get("code", 0)) == 403:
		return "এই কাজের অনুমতি নেই।"
	if raw.length() > 140:
		raw = raw.substr(0, 140) + "…"
	return "সমস্যা হয়েছে: " + raw


static func _in_list(ids: Array) -> String:
	var parts: PackedStringArray = []
	for i in ids:
		parts.append(str(i))
	return "(" + ",".join(parts) + ")"


static func _ok_array(res: Dictionary) -> Array:
	if res.get("ok", false) and res.get("data") is Array:
		return res["data"]
	return []


# ---------------------------------------------------------------------------
# Teacher's own profile
# ---------------------------------------------------------------------------

func fetch_my_profile() -> Dictionary:
	var res := await _req(HTTPClient.METHOD_GET, "/rest/v1/profiles?id=eq." + my_id() + "&select=id,full_name,login_email,guardian_contact,school_name,role,created_at")
	var rows := _ok_array(res)
	return rows[0] if rows.size() > 0 else {}


func update_my_profile(fields: Dictionary) -> Dictionary:
	var res := await _req(HTTPClient.METHOD_PATCH, "/rest/v1/profiles?id=eq." + my_id(), fields, "return=minimal")
	if res["ok"]:
		LocalDB.upsert_profile(fields)
	return res


## Revokes the refresh token on the server. Local tokens are cleared by SupabaseClient.logout().
func sign_out_remote() -> void:
	if str(LocalDB.get_profile().get("access_token", "")) == "":
		return
	await _send(HTTPClient.METHOD_POST, "/auth/v1/logout?scope=local", {})


# ---------------------------------------------------------------------------
# 1. Students (roster)
# ---------------------------------------------------------------------------

## Returns the teacher's students as profile rows, sorted by name.
func fetch_roster() -> Dictionary:
	var link_res := await _req(HTTPClient.METHOD_GET, "/rest/v1/teacher_students?teacher_id=eq." + my_id() + "&select=student_id,created_at")
	if not link_res["ok"]:
		return {"ok": false, "error": error_text(link_res), "students": []}
	var ids: Array = []
	for row in link_res["data"]:
		ids.append(str(row.get("student_id", "")))
	if ids.is_empty():
		return {"ok": true, "students": []}
	var p_res := await _req(HTTPClient.METHOD_GET, "/rest/v1/profiles?id=in." + _in_list(ids) + "&select=id,full_name,login_email,guardian_contact,school_name,class_grade,consent_marked,privacy_accepted,role,created_at")
	if not p_res["ok"]:
		return {"ok": false, "error": error_text(p_res), "students": []}
	var students: Array = p_res["data"]
	students.sort_custom(func(a, b): return str(a.get("full_name", "")) < str(b.get("full_name", "")))
	return {"ok": true, "students": students}


## Creates a student account (no teacher token is sent, so the teacher stays signed in),
## then links it to this teacher. The student or guardian confirms the email if the
## project requires confirmation.
func create_student(full_name: String, school_name: String, class_grade: int, guardian_contact: String, email: String, password: String) -> Dictionary:
	var body := {
		"email": email.strip_edges(),
		"password": password,
		"data": {
			"full_name": full_name.strip_edges(),
			"school_name": school_name.strip_edges(),
			"class_grade": class_grade,
			"guardian_contact": guardian_contact.strip_edges(),
			"privacy_accepted": false,
			"requested_role": "student",
		},
	}
	var res := await _send(HTTPClient.METHOD_POST, "/auth/v1/signup", body, "", false)
	if not res["ok"]:
		return {"ok": false, "error": error_text(res)}
	var data: Dictionary = res["data"] if res["data"] is Dictionary else {}
	var u: Variant = data.get("user")
	var user_obj: Dictionary = u if u is Dictionary else data
	var new_id := str(user_obj.get("id", ""))
	if new_id == "":
		return {"ok": false, "error": "অ্যাকাউন্ট তৈরি হয়নি। আবার চেষ্টা করো।"}
	var link := await link_student(new_id)
	if not link["ok"]:
		# Supabase hides "email already used" behind a fake user id; the link then fails.
		if "পাওয়া যায়নি" in str(link["error"]):
			return {"ok": false, "error": "এই ইমেইলে আগে থেকেই অ্যাকাউন্ট থাকতে পারে। 'ইমেইল দিয়ে যুক্ত করো' ব্যবহার করো।"}
		return link
	var needs_verify := str(data.get("access_token", "")) == ""
	return {"ok": true, "student_id": new_id, "needs_email_verify": needs_verify}


func link_student(student_id: String) -> Dictionary:
	var res := await _req(HTTPClient.METHOD_POST, "/rest/v1/rpc/teacher_link_student", {"p_student_id": student_id})
	return {"ok": true} if res["ok"] else {"ok": false, "error": error_text(res)}


func link_student_by_email(email: String) -> Dictionary:
	var res := await _req(HTTPClient.METHOD_POST, "/rest/v1/rpc/teacher_link_student_by_email", {"p_email": email.strip_edges()})
	return {"ok": true} if res["ok"] else {"ok": false, "error": error_text(res)}


func unlink_student(student_id: String) -> Dictionary:
	var res := await _req(HTTPClient.METHOD_DELETE, "/rest/v1/teacher_students?teacher_id=eq." + my_id() + "&student_id=eq." + student_id, null, "return=representation")
	if res["ok"] and res["data"] is Array and (res["data"] as Array).is_empty():
		return {"ok": false, "error": "সরানো যায়নি। সার্ভারে মাইগ্রেশন 0005 চালানো আছে কি না দেখো।"}
	return {"ok": true} if res["ok"] else {"ok": false, "error": error_text(res)}


func update_student(student_id: String, fields: Dictionary) -> Dictionary:
	var res := await _req(HTTPClient.METHOD_PATCH, "/rest/v1/profiles?id=eq." + student_id, fields, "return=minimal")
	return {"ok": true} if res["ok"] else {"ok": false, "error": error_text(res)}


func set_consent(student_id: String, marked: bool) -> Dictionary:
	var fields := {"consent_marked": marked, "consent_marked_by": null, "consent_marked_at": null}
	if marked:
		fields["consent_marked_by"] = my_id()
		fields["consent_marked_at"] = Time.get_datetime_string_from_system(true) + "Z"
	return await update_student(student_id, fields)


func send_password_reset(email: String) -> Dictionary:
	return await SupabaseClient.send_password_reset(email)


# ---------------------------------------------------------------------------
# 2-3. Assignments
# ---------------------------------------------------------------------------

func create_assignment(experiment_id: String, title_bn: String, instructions_bn: String, due_at_iso: String, student_ids: Array) -> Dictionary:
	var payload := {
		"teacher_id": my_id(),
		"experiment_id": experiment_id,
		"title_bn": title_bn,
		"instructions_bn": instructions_bn,
	}
	if due_at_iso != "":
		payload["due_at"] = due_at_iso
	var a_res := await _req(HTTPClient.METHOD_POST, "/rest/v1/assignments?select=id", payload, "return=representation")
	var rows := _ok_array(a_res)
	if rows.is_empty():
		return {"ok": false, "error": error_text(a_res)}
	var assignment_id := str(rows[0].get("id", ""))

	var links: Array = []
	var notes: Array = []
	for sid in student_ids:
		links.append({"assignment_id": assignment_id, "student_id": sid})
		notes.append({
			"student_id": sid,
			"teacher_id": my_id(),
			"kind": "assignment",
			"title_bn": "নতুন ল্যাব কাজ: " + title_bn,
			"body_bn": instructions_bn,
			"assignment_id": assignment_id,
		})
	var l_res := await _req(HTTPClient.METHOD_POST, "/rest/v1/assignment_students", links, "return=minimal")
	if not l_res["ok"]:
		# Roll back the empty assignment so it does not show up with nobody on it.
		await _req(HTTPClient.METHOD_DELETE, "/rest/v1/assignments?id=eq." + assignment_id)
		return {"ok": false, "error": error_text(l_res)}
	var n_res := await _req(HTTPClient.METHOD_POST, "/rest/v1/notifications", notes, "return=minimal")
	return {"ok": true, "assignment_id": assignment_id, "notified": n_res["ok"]}


func fetch_assignments() -> Dictionary:
	var cols := "id,student_id,status,teacher_feedback,reviewed_at,created_at"
	var base := "/rest/v1/assignments?teacher_id=eq." + my_id() + "&order=created_at.desc&select=id,experiment_id,title_bn,instructions_bn,due_at,created_at,assignment_students("
	var res: Dictionary
	if scores_supported:
		res = await _req(HTTPClient.METHOD_GET, base + cols + ",score_pct)")
		if not res["ok"] and "score_pct" in str(res.get("error", "")):
			scores_supported = false
	if not scores_supported:
		res = await _req(HTTPClient.METHOD_GET, base + cols + ")")
	if not res["ok"]:
		return {"ok": false, "error": error_text(res), "assignments": []}
	return {"ok": true, "assignments": res["data"]}


func fetch_submissions_for(assignment_ids: Array) -> Array:
	if assignment_ids.is_empty():
		return []
	var res := await _req(HTTPClient.METHOD_GET, "/rest/v1/experiment_submissions?assignment_id=in." + _in_list(assignment_ids) + "&select=submission_uuid,student_id,experiment_id,assignment_id,observations_json,calculations_json,post_lab_answers_json,teacher_feedback,reviewed,submitted_at&order=submitted_at.desc")
	return _ok_array(res)


## Marks one student's assignment reviewed, with feedback and (if supported) a score.
func review_assignment(assignment_id: String, student_id: String, feedback: String, score_pct: Variant) -> Dictionary:
	var fields := {
		"status": "reviewed",
		"teacher_feedback": feedback,
		"reviewed_at": Time.get_datetime_string_from_system(true) + "Z",
	}
	if scores_supported and score_pct != null:
		fields["score_pct"] = score_pct
	var res := await _req(HTTPClient.METHOD_PATCH, "/rest/v1/assignment_students?assignment_id=eq." + assignment_id + "&student_id=eq." + student_id, fields, "return=minimal")
	if not res["ok"]:
		return {"ok": false, "error": error_text(res)}
	await _req(HTTPClient.METHOD_PATCH, "/rest/v1/experiment_submissions?assignment_id=eq." + assignment_id + "&student_id=eq." + student_id, {"reviewed": true, "teacher_feedback": feedback}, "return=minimal")
	return {"ok": true}


func delete_assignment(assignment_id: String) -> Dictionary:
	var res := await _req(HTTPClient.METHOD_DELETE, "/rest/v1/assignments?id=eq." + assignment_id, null, "return=minimal")
	return {"ok": true} if res["ok"] else {"ok": false, "error": error_text(res)}


# ---------------------------------------------------------------------------
# 4. Progress
# ---------------------------------------------------------------------------

func fetch_progress(student_ids: Array) -> Dictionary:
	if student_ids.is_empty():
		return {"ok": true, "chapters": [], "missions": [], "assessments": []}
	var ids := _in_list(student_ids)
	var c := await _req(HTTPClient.METHOD_GET, "/rest/v1/chapter_progress?student_id=in." + ids + "&select=student_id,chapter_id,unlocked,mission_started,mission_completed,folafol_passed,best_score_pct,mastery_pct,updated_at")
	var m := await _req(HTTPClient.METHOD_GET, "/rest/v1/mission_progress?student_id=in." + ids + "&select=student_id,scene_id,chapter_id,completed,challenges_done,total_challenges,updated_at")
	var a := await _req(HTTPClient.METHOD_GET, "/rest/v1/assessment_attempts?student_id=in." + ids + "&select=student_id,chapter_id,score_pct,passed,created_at&order=created_at.desc&limit=1000")
	return {
		"ok": c["ok"],
		"error": "" if c["ok"] else error_text(c),
		"chapters": _ok_array(c),
		"missions": _ok_array(m),
		"assessments": _ok_array(a),
	}


# ---------------------------------------------------------------------------
# 5. Mistake notebook
# ---------------------------------------------------------------------------

func fetch_mistakes(student_ids: Array, limit: int = 800) -> Dictionary:
	if student_ids.is_empty():
		return {"ok": true, "errors": [], "detections": [], "detections_error": ""}
	var ids := _in_list(student_ids)
	var e := await _req(HTTPClient.METHOD_GET, "/rest/v1/error_logs?student_id=in." + ids + "&select=student_id,activity_id,chapter_id,concept_id,error_category,misconception_id,explanation_bn,created_at&order=created_at.desc&limit=" + str(limit))
	# Needs migration 0006. Without it the page still works, only without the AI results.
	var d := await _req(HTTPClient.METHOD_GET, "/rest/v1/ai_detections?student_id=in." + ids + "&status=eq.confident&select=student_id,source,activity_id,chapter_id,input_text,misconception_id,reasoning_label,confidence,answer_correct,created_at&order=created_at.desc&limit=" + str(limit))
	var d_error := ""
	if not d["ok"]:
		d_error = "AI-এর ফলাফল রাখার জায়গা সার্ভারে এখনো তৈরি হয়নি (মাইগ্রেশন 0006 চালাতে হবে)।" if int(d.get("code", 0)) == 404 else error_text(d)
	return {
		"ok": e["ok"],
		"error": "" if e["ok"] else error_text(e),
		"errors": _ok_array(e),
		"detections": _ok_array(d),
		"detections_error": d_error,
	}
