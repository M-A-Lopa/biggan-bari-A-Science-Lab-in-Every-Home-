extends RefCounted
## Pure helpers behind the student progress page (আমার অগ্রগতি).
## No UI and no autoload access here, so the logic can be tested headless.

const FREQUENT_MISTAKES := 2  # a topic with this many mistakes or more is "বারবার ভুল"
const RETEACH_PCT := 30.0  # share of a class with one misconception that calls for teaching it again
const DONE_STATUSES := ["submitted", "reviewed"]

## Scientist Journey: one scientist, four parts (roadmap section on the journey).
const JOURNEY_MILESTONES := [
	{"id": "SJ_M1", "title_bn": "ছোটবেলার কৌতূহল"},
	{"id": "SJ_M2", "title_bn": "বৈজ্ঞানিক প্রশ্ন"},
	{"id": "SJ_M3", "title_bn": "পরীক্ষা ও আবিষ্কার"},
	{"id": "SJ_M4", "title_bn": "অবদান ও উত্তরাধিকার"},
]


# ---------------------------------------------------------------------------
# Error Notebook → topics
# ---------------------------------------------------------------------------

## Which topic a mistake belongs to: its concept, else its misconception, else its chapter.
static func topic_key(e: Dictionary) -> String:
	var cid := str(e.get("concept_id", "")).strip_edges()
	if cid != "":
		return cid
	var mid := str(e.get("misconception_id", "")).strip_edges()
	if mid != "":
		return "mis:" + mid
	return "ch:" + str(e.get("chapter_id", ""))


## errors: LocalDB.get_errors() rows (newest first).
## revisions: LocalDB.get_topic_revisions().
## concepts / misconceptions / chapters: ContentLoader *_by_id dictionaries.
## Returns topics sorted: needing revision first (most open mistakes, then most recent).
static func build_topics(errors: Array, revisions: Dictionary, concepts: Dictionary, misconceptions: Dictionary, chapters: Dictionary) -> Array:
	var by_key := {}
	var order: Array = []
	for e in errors:
		var key := topic_key(e)
		if not by_key.has(key):
			by_key[key] = {
				"topic_id": key,
				"chapter_id": str(e.get("chapter_id", "")),
				"total": 0,
				"open": 0,
				"open_error_uuids": [],
				"all_error_uuids": [],
				"last_at": "",
				"recent": [],
			}
			order.append(key)
		var t: Dictionary = by_key[key]
		t["total"] = int(t["total"]) + 1
		t["all_error_uuids"].append(str(e.get("error_uuid", "")))
		if int(e.get("reviewed", 0)) == 0:
			t["open"] = int(t["open"]) + 1
			t["open_error_uuids"].append(str(e.get("error_uuid", "")))
		var at := str(e.get("created_at", ""))
		if at > str(t["last_at"]):
			t["last_at"] = at
		if t["recent"].size() < 2:
			t["recent"].append(e)

	var out: Array = []
	for key in order:
		var t: Dictionary = by_key[key]
		var rev: Dictionary = revisions.get(key, {})
		var was_revised := int(rev.get("revised", 0)) == 1
		t["name_bn"] = topic_name(key, t["chapter_id"], concepts, misconceptions, chapters)
		t["definition_bn"] = str(concepts.get(key, {}).get("definition_bn", ""))
		t["chapter_short_bn"] = chapter_short(t["chapter_id"], chapters)
		t["needs_revision"] = int(t["open"]) > 0
		t["frequent"] = int(t["total"]) >= FREQUENT_MISTAKES
		# Ticked before, then a new mistake came in: it is back on the list.
		t["reappeared"] = t["needs_revision"] and was_revised
		t["revised_at"] = str(rev.get("revised_at", ""))
		t["revise_count"] = int(rev.get("revise_count", 0))
		out.append(t)

	out.sort_custom(func(a, b):
		if a["needs_revision"] != b["needs_revision"]:
			return a["needs_revision"]
		if int(a["open"]) != int(b["open"]):
			return int(a["open"]) > int(b["open"])
		return str(a["last_at"]) > str(b["last_at"])
	)
	return out


## Copies of the mistakes with the misconception behind each one:
##   tag_id          misconception id, "" when none is known
##   tag_source      "rule": a known wrong answer. "ai": read from the student's "কেন?" reason.
##                   "guess": only the question's usual misconception.
##   tag_confidence  how sure the AI was; 1 for a rule, 0 for a guess
## detections: LocalDB.get_ai_detections(). verifications: ContentLoader.verifications_by_target.
static func tag_errors(errors: Array, detections: Array, verifications: Dictionary) -> Array:
	var out: Array = []
	for e in errors:
		var t: Dictionary = e.duplicate()
		var mid := str(e.get("misconception_id", ""))
		var known := false
		for cw in verifications.get(str(e.get("activity_id", "")), {}).get("common_wrong", []):
			if mid != "" and str(cw.get("misconception_id", "")) == mid and str(cw.get("why_bn", "")) == str(e.get("explanation_bn", "")):
				known = true
		t["tag_id"] = mid
		t["tag_source"] = "" if mid == "" else ("rule" if known else "guess")
		t["tag_confidence"] = 1.0 if known else 0.0
		out.append(t)
	for d in detections:
		if str(d.get("source", "")) != "why_box" or str(d.get("misconception_id", "")) == "" or d.get("answer_correct") == null or int(d["answer_correct"]) == 1:
			continue
		# The reason is asked right after the answer, so it belongs to the latest mistake before it.
		for t in out:
			if str(t.get("activity_id", "")) == str(d.get("activity_id", "")) and str(t.get("created_at", "")) <= str(d.get("created_at", "")):
				if t["tag_source"] in ["", "guess"]:
					t["tag_id"] = str(d["misconception_id"])
					t["tag_source"] = "ai"
					t["tag_confidence"] = float(d.get("confidence", 0.0))
				break
	return out


## Misconceptions seen in two questions, or on two days, most often first. Trying one question
## again and again is one time. Guesses count only next to a rule or AI finding.
## tagged: tag_errors(). Returns rows of {misconception_id, times}.
static func repeating_misconceptions(tagged: Array, detections: Array) -> Array:
	var seen := {}
	var sure := {}
	for t in tagged:
		_note_misconception(seen, sure, str(t["tag_id"]), t, t["tag_source"] != "guess")
	for d in detections:
		_note_misconception(seen, sure, str(d.get("misconception_id", "")), d, true)
	var out: Array = []
	for mid in seen:
		if seen[mid].size() >= FREQUENT_MISTAKES and sure.has(mid):
			out.append({"misconception_id": mid, "times": seen[mid].size()})
	out.sort_custom(func(a, b): return int(a["times"]) > int(b["times"]))
	return out


## For a teacher: what the AI read in a class's own words, most students first.
## detections: confident ai_detections rows. Returns
##   misconceptions  rows of {misconception_id, students, times, reteach}
##   right_but       how many right answers had a wrong reason
##   quotes          rows with a misconception and the student's words, newest first
static func class_insights(detections: Array, class_size: int) -> Dictionary:
	var students := {}
	var times := {}
	var right_but := 0
	var quotes: Array = []
	for d in detections:
		if str(d.get("reasoning_label", "")) == "flawed" and d.get("answer_correct") != null and bool(d["answer_correct"]):
			right_but += 1
		var mid := str(d.get("misconception_id", ""))
		if mid == "":
			continue
		if not students.has(mid):
			students[mid] = {}
		students[mid][str(d.get("student_id", ""))] = true
		times[mid] = int(times.get(mid, 0)) + 1
		if str(d.get("input_text", "")) != "":
			quotes.append(d)
	var rows: Array = []
	for mid in students:
		var n: int = students[mid].size()
		rows.append({"misconception_id": mid, "students": n, "times": times[mid], "reteach": n >= 2 and 100.0 * n / maxi(1, class_size) >= RETEACH_PCT})
	rows.sort_custom(func(a, b): return a["times"] > b["times"] if a["students"] == b["students"] else a["students"] > b["students"])
	return {"misconceptions": rows, "right_but": right_but, "quotes": quotes}


## The latest time this misconception showed in another question, or {}. Guesses do not count.
## Flags on written ফলাফল যাচাই answers are for the teacher, so they are never brought up here.
## tagged: tag_errors(). skip_activity: the question the student is on now.
static func past_mistake(mid: String, skip_activity: String, tagged: Array, detections: Array) -> Dictionary:
	var latest := {}
	if mid == "":
		return latest
	for row in tagged.filter(func(t): return t["tag_id"] == mid and t["tag_source"] != "guess") \
			+ detections.filter(func(d): return str(d.get("misconception_id", "")) == mid and str(d.get("source", "")) != "self_assessed"):
		if str(row.get("activity_id", "")) == skip_activity and skip_activity != "":
			continue
		if latest.is_empty() or str(row.get("created_at", "")) > str(latest["created_at"]):
			latest = row
	return latest


## Bondhu Bot's line about a mistake it remembers. now: the question the student is on, or "".
static func reminder(mid: String, past: Dictionary, now: String, misconceptions: Dictionary) -> String:
	var then := str(past.get("activity_id", ""))
	var place := "আগেও"
	if "_Q" in then:
		place = "ফলাফল যাচাইয়েও"
	elif "_CH0" in then.substr(8):
		place = "আগের একটা প্রশ্নেও" if then.left(8) == now.left(8) else "আগের মিশনেও"
	return "📌 %s তুমি এই ভুলটা করেছিলে: “%s”। চলো, এবার এটা ঠিক করে ফেলি!" % [place, str(misconceptions.get(mid, {}).get("misconception_name_bn", ""))]


static func _note_misconception(seen: Dictionary, sure: Dictionary, mid: String, row: Dictionary, is_sure: bool) -> void:
	if mid == "":
		return
	if not seen.has(mid):
		seen[mid] = {}
	seen[mid][str(row.get("activity_id", "")) + "|" + str(row.get("created_at", "")).left(10)] = true
	if is_sure:
		sure[mid] = true


static func topic_name(key: String, chapter_id: String, concepts: Dictionary, misconceptions: Dictionary, chapters: Dictionary) -> String:
	if key.begins_with("mis:"):
		var m: Dictionary = misconceptions.get(key.substr(4), {})
		var mn := str(m.get("misconception_name_bn", ""))
		return mn if mn != "" else "ভুল ধারণা " + key.substr(4)
	if key.begins_with("ch:"):
		var ch: Dictionary = chapters.get(chapter_id, {})
		var title := str(ch.get("title_bn", ""))
		return (title + ": অন্যান্য প্রশ্ন") if title != "" else "অন্যান্য প্রশ্ন"
	var c: Dictionary = concepts.get(key, {})
	var cn := str(c.get("concept_name_bn", ""))
	return cn if cn != "" else key


static func chapter_short(chapter_id: String, chapters: Dictionary) -> String:
	var ch: Dictionary = chapters.get(chapter_id, {})
	var num := str(ch.get("chapter_number_bn", ""))
	if num == "" and chapter_id.length() >= 2:
		num = chapter_id.right(1)
	return "অধ্যায় " + num if num != "" else ""


static func revisit_topics(topics: Array) -> Array:
	return topics.filter(func(t): return t["needs_revision"])


static func revised_topics(topics: Array) -> Array:
	return topics.filter(func(t): return not t["needs_revision"] and t["revise_count"] > 0)


# ---------------------------------------------------------------------------
# Chapter missions
# ---------------------------------------------------------------------------

## chapters_meta: ContentLoader.chapters_meta. chapter_rows: LocalDB.get_all_chapter_progress().
## scene_rows: LocalDB.get_all_mission_progress(). scenes_by_chapter: ContentLoader.scenes_by_chapter.
static func mission_summary(chapters_meta: Array, chapter_rows: Array, scene_rows: Array, scenes_by_chapter: Dictionary) -> Dictionary:
	var progress := {}
	for r in chapter_rows:
		progress[str(r.get("chapter_id", ""))] = r
	var scenes_done := {}
	for r in scene_rows:
		if int(r.get("completed", 0)) == 1:
			var cid := str(r.get("chapter_id", ""))
			scenes_done[cid] = int(scenes_done.get(cid, 0)) + 1
	var rows: Array = []
	var completed := 0
	for meta in chapters_meta:
		var cid := str(meta.get("chapter_id", ""))
		var p: Dictionary = progress.get(cid, {})
		var done := int(p.get("mission_completed", 0)) == 1
		if done:
			completed += 1
		var state := "locked"
		if done:
			state = "done"
		elif int(p.get("mission_started", 0)) == 1 or int(scenes_done.get(cid, 0)) > 0:
			state = "in_progress"
		elif int(p.get("unlocked", 0)) == 1:
			state = "open"
		rows.append({
			"chapter_id": cid,
			"chapter_number_bn": str(meta.get("chapter_number_bn", "")),
			"title_bn": str(meta.get("mission_title_bn", meta.get("title_bn", ""))),
			"state": state,
			"scenes_done": int(scenes_done.get(cid, 0)),
			"scenes_total": (scenes_by_chapter.get(cid, []) as Array).size(),
		})
	return {"completed": completed, "total": chapters_meta.size(), "chapters": rows}


# ---------------------------------------------------------------------------
# Weekly assignments
# ---------------------------------------------------------------------------

## Bangladesh school week: Saturday to Friday. local_unix = UTC unix + time-zone bias.
## Returns [start "YYYY-MM-DD", end "YYYY-MM-DD"].
static func week_bounds(local_unix: int) -> Array:
	var d := Time.get_date_dict_from_unix_time(local_unix)
	var weekday := int(d["weekday"])  # 0 = Sunday … 6 = Saturday
	var since_sat := (weekday - 6 + 7) % 7
	var day_start := local_unix - local_unix % 86400
	var start := day_start - since_sat * 86400
	return [Time.get_date_string_from_unix_time(start), Time.get_date_string_from_unix_time(start + 6 * 86400)]


## Parses an ISO timestamp with or without "Z" / "+06:00" into UTC unix seconds. -1 if empty.
static func iso_to_utc_unix(iso: String) -> int:
	var s := iso.strip_edges()
	if s.length() < 10:
		return -1
	var offset_sec := 0
	var body := s
	if s.ends_with("Z"):
		body = s.left(s.length() - 1)
	elif s.length() > 19:
		var tail := s.substr(19)
		var sign_at := maxi(tail.find("+"), tail.find("-"))
		if sign_at >= 0:
			var tz := tail.substr(sign_at)
			body = s.left(19 + sign_at)
			var sign := -1 if tz.begins_with("-") else 1
			var hm := tz.substr(1).replace(":", "")
			if hm.length() >= 4:
				offset_sec = sign * (int(hm.substr(0, 2)) * 3600 + int(hm.substr(2, 2)) * 60)
	var dot := body.find(".")
	if dot > 0:
		body = body.left(dot)
	if body.length() == 10:
		body += "T00:00:00"
	return int(Time.get_unix_time_from_datetime_string(body)) - offset_sec


## rows: SupabaseClient.cached_assignments (assignment_students rows with nested assignments).
## Keeps work due this week, plus any work still not handed in that is older or has no due date.
static func weekly_assignments(rows: Array, now_utc: int, tz_bias_min: int) -> Dictionary:
	var bias := tz_bias_min * 60
	var week := week_bounds(now_utc + bias)
	var items: Array = []
	var done_count := 0
	for r in rows:
		if not (r is Dictionary):
			continue
		var a: Variant = r.get("assignments", {})
		if not (a is Dictionary):
			continue
		var due_utc := iso_to_utc_unix(str(a.get("due_at", "")))
		var has_due := due_utc >= 0
		var due_date := Time.get_date_string_from_unix_time(due_utc + bias) if has_due else ""
		var status := str(r.get("status", "assigned"))
		var done := status in DONE_STATUSES
		if due_date > week[1]:
			continue
		if due_date < week[0] and done:
			continue
		var state := status
		if not done:
			state = "late" if has_due and due_utc < now_utc else ("started" if status == "started" else "pending")
		if done:
			done_count += 1
		items.append({
			"assignment_id": str(a.get("id", "")),
			"title_bn": str(a.get("title_bn", "")),
			"experiment_id": str(a.get("experiment_id", "")),
			"due_unix": due_utc if has_due else 1 << 62,  # no due date sorts last
			"due_local": Time.get_datetime_string_from_unix_time(due_utc + bias, true) if has_due else "",
			"state": state,
			"done": done,
			"feedback": str(r.get("teacher_feedback", "")),
		})
	items.sort_custom(func(x, y): return int(x["due_unix"]) < int(y["due_unix"]))
	return {"week_start": week[0], "week_end": week[1], "items": items, "done": done_count, "total": items.size()}


# ---------------------------------------------------------------------------
# Scientist Journey
# ---------------------------------------------------------------------------

static func journey_summary(completed_ids: Array) -> Dictionary:
	var rows: Array = []
	var done := 0
	for m in JOURNEY_MILESTONES:
		var is_done: bool = m["id"] in completed_ids
		if is_done:
			done += 1
		rows.append({"id": m["id"], "title_bn": m["title_bn"], "done": is_done})
	return {"completed": done, "total": JOURNEY_MILESTONES.size(), "milestones": rows}
