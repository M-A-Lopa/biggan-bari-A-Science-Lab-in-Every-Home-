extends RefCounted
## ডাকবাক্স: turns the downloaded teacher notes, assignments and lab reviews into one list of mail.
## Reads the same cached assignments as এই সপ্তাহের কাজ, so the two can never disagree.
##
## Kinds: "assignment" (a lab the teacher set), "feedback" (the teacher reviewed the student's
## lab), "message" (any other note the teacher wrote).

const Analytics := preload("res://scripts/progress/student_analytics.gd")
const SEEN_KEY := "mail_seen"


## Pure: no database or network. seen: mail key -> true for opened mail.
static func build(notifications: Array, assignments: Array, lab_reviews: Array, seen: Dictionary, now_utc: int) -> Array:
	var items: Array = []
	var notes_by_assignment := {}
	for n in notifications:
		if n is Dictionary and str(n.get("kind", "")) == "assignment" and _id(n.get("assignment_id")) != "":
			notes_by_assignment[_id(n["assignment_id"])] = n

	var experiment_by_assignment := {}
	for row in assignments:
		if not (row is Dictionary and row.get("assignments") is Dictionary):
			continue
		var a: Dictionary = row["assignments"]
		var aid := _id(a.get("id"))
		experiment_by_assignment[aid] = str(a.get("experiment_id", ""))
		var note: Dictionary = notes_by_assignment.get(aid, {})
		var status := str(row.get("status", "assigned"))
		var done := status in Analytics.DONE_STATUSES
		var due := Analytics.iso_to_utc_unix(str(a.get("due_at", "")))
		var state := status
		if not done:
			state = "late" if due >= 0 and due < now_utc else ("started" if status == "started" else "pending")
		var key := "a:" + aid
		items.append({
			"key": key, "kind": "assignment",
			"title": str(a.get("title_bn", "")), "body": str(a.get("instructions_bn", "")),
			"when": Analytics.iso_to_utc_unix(str(note.get("created_at", row.get("created_at", "")))),
			"unread": not (done or seen.has(key) or bool(note.get("is_read", false))),
			"experiment_id": str(a.get("experiment_id", "")), "state": state, "done": done, "due": due,
			"score": null, "notification_id": _id(note.get("id")),
		})
		var comment := str(row.get("teacher_feedback", "")).strip_edges()
		if status == "reviewed" or comment != "":
			items.append(_feedback("f:" + aid, str(a.get("title_bn", "")), comment, row.get("score_pct"),
				str(row.get("reviewed_at", "")), str(a.get("experiment_id", "")), seen))

	# Labs reviewed without an assignment. Assigned ones are already in the list above.
	for r in lab_reviews:
		if r is Dictionary and not experiment_by_assignment.has(_id(r.get("assignment_id"))):
			items.append(_feedback("s:" + _id(r.get("submission_uuid")), "", str(r.get("teacher_feedback", "")).strip_edges(), null,
				str(r.get("submitted_at", "")), str(r.get("experiment_id", "")), seen))

	for n in notifications:
		# An assignment note with no assignment behind it was withdrawn by the teacher.
		if not (n is Dictionary) or str(n.get("kind", "")) == "assignment":
			continue
		var key := "n:" + _id(n.get("id"))
		items.append({
			"key": key, "kind": "message",
			"title": str(n.get("title_bn", "")), "body": str(n.get("body_bn", "")),
			"when": Analytics.iso_to_utc_unix(str(n.get("created_at", ""))),
			"unread": not (seen.has(key) or bool(n.get("is_read", false))),
			"experiment_id": str(experiment_by_assignment.get(_id(n.get("assignment_id")), "")),
			"state": "", "done": false, "due": -1, "score": null, "notification_id": _id(n.get("id")),
		})
	items.sort_custom(func(x, y): return int(x["when"]) > int(y["when"]))
	return items


## The key carries the comment and score, so feedback the teacher edits shows as new again.
static func _feedback(id: String, title: String, comment: String, score: Variant, when_iso: String, experiment_id: String, seen: Dictionary) -> Dictionary:
	var score_text := "" if score == null else str(roundi(float(score)))
	var key := "%s:%d" % [id, (comment + "|" + score_text).hash()]
	return {
		"key": key, "kind": "feedback", "title": title, "body": comment,
		"when": Analytics.iso_to_utc_unix(when_iso), "unread": not seen.has(key),
		"experiment_id": experiment_id, "state": "", "done": true, "due": -1,
		"score": score, "notification_id": "",
	}


static func _id(v: Variant) -> String:
	return "" if v == null else str(v)


static func load_items() -> Array:
	return build(SupabaseClient.cached_notifications, SupabaseClient.cached_assignments, SupabaseClient.cached_lab_reviews,
		_seen(), int(Time.get_unix_time_from_system()))


static func unread_count() -> int:
	return load_items().filter(func(m): return m["unread"]).size()


static func mark_read(item: Dictionary) -> void:
	if not item["unread"]:
		return
	item["unread"] = false
	var seen := _seen()
	seen[item["key"]] = true
	LocalDB.set_cache_json(SEEN_KEY, {"user_id": str(LocalDB.get_profile().get("user_id", "")), "keys": seen})
	if str(item["notification_id"]) != "":
		SupabaseClient.mark_notification_read(str(item["notification_id"]))


static func _seen() -> Dictionary:
	var saved: Variant = LocalDB.get_cache_json(SEEN_KEY, {})
	if saved is Dictionary and str(saved.get("user_id", "")) == str(LocalDB.get_profile().get("user_id", "")) and saved.get("keys") is Dictionary:
		return saved["keys"]
	return {}
