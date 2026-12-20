extends RefCounted
## Brings a student's saved work from Supabase into this phone's LocalDB, so it follows them
## to a new phone. Nothing here lowers local progress: chapters and scenes keep the better of
## the two, mistakes are matched by their id, and the newer revision tick wins.

const Analytics := preload("res://scripts/progress/student_analytics.gd")
const Saver := preload("res://scientist_journey/scripts/managers/save_manager.gd")
const PAGE := 1000
const JOURNEY_EVENTS := 20

var _client: Node
var _user_id: String
var _token: String


func _init(client: Node, user_id: String, token: String) -> void:
	_client = client
	_user_id = user_id
	_token = token


## True when everything arrived. Each part is saved by itself, so one failing part does not stop the rest.
func run() -> bool:
	var ok := await pull_chapters()
	var errors: Variant = await _rows("error_logs", "error_uuid,attempt_uuid,activity_id,chapter_id,concept_id,student_answer,accepted_answer,error_category,misconception_id,explanation_bn,created_at", "created_at.asc,error_uuid.asc")
	var ticks: Variant = await _rows("sync_events", "payload", "received_at.asc,event_uuid.asc", "&event_type=eq.topic_revised")
	var labs: Variant = await _rows("experiment_submissions", "experiment_id", "submitted_at.asc,submission_uuid.asc")
	var detections: Variant = await _rows("ai_detections", "*", "created_at.asc,detection_uuid.asc")
	var journey: Variant = await _fetch("sync_events", "payload", "received_at.desc", "&event_type=eq.journey_saved&limit=%d" % JOURNEY_EVENTS)
	if not _same_student():
		return false
	if errors != null and ticks != null:
		_save_mistakes(errors, ticks)
	if labs != null:
		for id in labs.map(func(l): return str(l["experiment_id"])):
			if not bool(LocalDB.get_experiment_progress(id).get("completed", false)):
				LocalDB.upsert_experiment_progress(id, id.substr(0, 8), "completed", true)
	if detections != null:
		LocalDB.add_server_detections(detections)
	if journey != null:
		_merge_journey(journey.map(func(r): return r["payload"]))
	return ok and errors != null and ticks != null and labs != null and detections != null and journey != null


## Also runs before every chapter upload, so an older phone cannot overwrite newer progress.
func pull_chapters() -> bool:
	var chapters: Variant = await _rows("chapter_progress", "chapter_id,unlocked,mission_started,mission_completed,folafol_passed,best_score_pct,mastery_pct", "chapter_id.asc")
	var scenes: Variant = await _rows("mission_progress", "scene_id,chapter_id,completed,challenges_done,total_challenges", "scene_id.asc")
	if chapters == null or scenes == null or not _same_student():
		return false
	for c in chapters:
		var mine: Dictionary = LocalDB.get_chapter_progress(str(c["chapter_id"]))
		if mine.is_empty():
			continue
		var better := {}
		for key in ["unlocked", "mission_started", "mission_completed", "folafol_passed"]:
			if c[key] and int(mine[key]) == 0:
				better[key] = 1
		for key in ["best_score_pct", "mastery_pct"]:
			if float(c[key]) > float(mine[key]):
				better[key] = float(c[key])
		if not better.is_empty():
			LocalDB.update_chapter_progress(str(c["chapter_id"]), better, false)
	for s in scenes:
		LocalDB.upsert_mission_scene_progress(str(s["scene_id"]), str(s["chapter_id"]), bool(s["completed"]), int(s["challenges_done"]), int(s["total_challenges"]), false)
	return true


func _save_mistakes(errors: Array, ticks: Array) -> void:
	var added: Array = LocalDB.add_server_errors(errors)
	var newest := {}
	for row in ticks:
		var p: Dictionary = row["payload"]
		var topic := str(p.get("topic_id", ""))
		if topic != "" and str(p.get("client_updated_at", "")) >= str(newest.get(topic, {}).get("client_updated_at", "")):
			newest[topic] = p
	var mine: Dictionary = LocalDB.get_topic_revisions()
	var changed := {}
	for topic in newest:
		if str(newest[topic]["client_updated_at"]) > str(mine.get(topic, {}).get("updated_at", "")):
			LocalDB.save_server_topic(newest[topic])
			changed[topic] = true
	# A tick covers the mistakes made before it.
	mine = LocalDB.get_topic_revisions()
	for e in LocalDB.get_errors():
		var topic := Analytics.topic_key(e)
		if changed.has(topic) or (mine.has(topic) and str(e["error_uuid"]) in added):
			var t: Dictionary = mine[topic]
			LocalDB.mark_error_reviewed(str(e["error_uuid"]), int(t["revised"]) == 1 and str(e["created_at"]) <= str(t["revised_at"]))


# --- Scientist Journey ---
## The game saves to a file. Its state travels as a "journey_saved" event.

static func journey_state() -> Dictionary:
	var saver := Saver.new()
	var game: Dictionary = saver.load_game()
	saver.free()
	var milestones: Array = LocalDB.get_journey_completed()
	return {} if game.is_empty() and milestones.is_empty() else {"game": game, "milestones": milestones}


## Queues the journey when it changed since it was last queued or downloaded.
static func queue_journey() -> void:
	var state := journey_state()
	var key: String = LocalDB.personal_key("journey_sent")
	if state.is_empty() or str(LocalDB.get_cache_json(key, "")) == JSON.stringify(state):
		return
	var path: String = LocalDB.journey_save_path()
	var payload := state.duplicate(true)
	payload["saved_at"] = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0
	if LocalDB.enqueue_sync_event("journey_saved", "scientist_journey", payload) != "":
		LocalDB.set_cache_json(key, JSON.stringify(state))


## Chapters cleared, best results and milestones add up. The unfinished game is the latest one played.
func _merge_journey(saved: Array) -> void:
	if saved.is_empty():
		return
	var path: String = LocalDB.journey_save_path()
	var before := journey_state()
	var all := saved.duplicate()
	if not before.is_empty():
		all.append(before.merged({"saved_at": FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0}))
	var latest := {}
	var latest_at := -1
	var cleared: Array = []
	var found: Array = []
	var best_xp := 0
	for s in all:
		for m in s.get("milestones", []):
			LocalDB.mark_journey_milestone(str(m))
		var game: Dictionary = s.get("game", {})
		if game.is_empty():
			continue
		if int(s.get("saved_at", 0)) > latest_at:
			latest_at = int(s.get("saved_at", 0))
			latest = game
		var best: Dictionary = game.get("best", {})
		best_xp = maxi(best_xp, maxi(int(best.get("xp", 0)), int(game.get("xp", 0))))
		_add_new(found, best.get("found", []) + game.get("found", []))
		_add_new(cleared, game.get("cleared", []) + ([game.get("chapter", "")] if game.get("finished", false) else []))
	if not latest.is_empty():
		var merged := latest.duplicate(true)
		merged["cleared"] = cleared
		merged["best"] = {"xp": best_xp, "found": found}
		var saver := Saver.new()
		if JSON.stringify(JSON.parse_string(JSON.stringify(merged))) != JSON.stringify(saver.load_game()):
			saver.save_game(merged)
		saver.free()
	var after := journey_state()
	var newest: Dictionary = saved[0]
	if JSON.stringify(after) == JSON.stringify({"game": newest.get("game", {}), "milestones": newest.get("milestones", [])}):
		LocalDB.set_cache_json(LocalDB.personal_key("journey_sent"), JSON.stringify(after))


func _add_new(list: Array, more: Array) -> void:
	for x in more:
		if x not in list:
			list.append(x)


# --- Server ---

func _same_student() -> bool:
	return LocalDB.current_student_id() == _user_id


## Every row of a table for this student; null when the server did not answer.
func _rows(table: String, columns: String, order: String, filter: String = "") -> Variant:
	var out: Array = []
	while true:
		var page: Variant = await _fetch(table, columns, order, filter + "&limit=%d&offset=%d" % [PAGE, out.size()])
		if page == null:
			return null
		out.append_array(page)
		if page.size() < PAGE:
			break
	return out


func _fetch(table: String, columns: String, order: String, filter: String) -> Variant:
	if not _same_student():
		return null
	var res: Dictionary = await _client._http_json(HTTPClient.METHOD_GET,
		"%s/rest/v1/%s?student_id=eq.%s&select=%s&order=%s%s" % [_client.SUPABASE_URL, table, _user_id, columns, order, filter], _client._headers(_token))
	if res["ok"] and res["data"] is Array:
		return res["data"]
	# Migration 0006 may not have been run yet.
	return [] if int(res["code"]) == 404 and table == "ai_detections" else null
