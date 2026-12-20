extends Node
## Offline-first SQLite storage manager using godot-sqlite (user://biggan_bari.db).
## Owns tables for: profile, progress (chapter_progress, mission_progress),
## attempts, errors, and sync_queue.
## If the native GDExtension DLL is blocked by OS policy (e.g., Windows Smart App Control),
## falls back cleanly to an identical pure-GDScript persisted store so all stages run
## seamlessly on desktop while using real SQLite on Android.

const DEFAULT_DB_PATH := "user://biggan_bari.db"
const SCHEMA_VERSION := 2
const JOURNEY_SAVE := "user://scientist_journey.json"

## Progress tables and the column that, with student_id, names a row. Several students may
## share one phone, so every read and write below is for the signed-in student only.
const STUDENT_TABLES := {
	"chapter_progress": "chapter_id",
	"mission_progress": "scene_id",
	"experiment_progress": "experiment_id",
	"student_misconceptions": "misconception_id",
	"topic_revisions": "topic_id",
}

const SCHEMA_STATEMENTS := [
	"""
	CREATE TABLE IF NOT EXISTS schema_meta (
		key TEXT PRIMARY KEY,
		value TEXT NOT NULL
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS profile (
		id INTEGER PRIMARY KEY CHECK (id = 1),
		user_id TEXT NOT NULL DEFAULT '',
		full_name TEXT NOT NULL DEFAULT '',
		login_email TEXT NOT NULL DEFAULT '',
		guardian_contact TEXT NOT NULL DEFAULT '',
		school_name TEXT NOT NULL DEFAULT '',
		class_grade INTEGER NOT NULL DEFAULT 9,
		role TEXT NOT NULL DEFAULT 'student',
		consent_marked INTEGER NOT NULL DEFAULT 0,
		access_token TEXT NOT NULL DEFAULT '',
		refresh_token TEXT NOT NULL DEFAULT '',
		token_expires_at INTEGER NOT NULL DEFAULT 0,
		privacy_accepted INTEGER NOT NULL DEFAULT 0,
		created_at TEXT NOT NULL DEFAULT '',
		updated_at TEXT NOT NULL DEFAULT ''
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS chapter_progress (
		student_id TEXT NOT NULL DEFAULT '',
		chapter_id TEXT NOT NULL,
		chapter_number INTEGER NOT NULL,
		unlocked INTEGER NOT NULL DEFAULT 0,
		mission_started INTEGER NOT NULL DEFAULT 0,
		mission_completed INTEGER NOT NULL DEFAULT 0,
		current_scene_order INTEGER NOT NULL DEFAULT 1,
		folafol_passed INTEGER NOT NULL DEFAULT 0,
		best_score_pct REAL NOT NULL DEFAULT 0.0,
		mastery_pct REAL NOT NULL DEFAULT 0.0,
		updated_at TEXT NOT NULL DEFAULT '',
		PRIMARY KEY (student_id, chapter_id)
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS mission_progress (
		student_id TEXT NOT NULL DEFAULT '',
		scene_id TEXT NOT NULL,
		chapter_id TEXT NOT NULL,
		completed INTEGER NOT NULL DEFAULT 0,
		challenges_done INTEGER NOT NULL DEFAULT 0,
		total_challenges INTEGER NOT NULL DEFAULT 0,
		updated_at TEXT NOT NULL DEFAULT '',
		PRIMARY KEY (student_id, scene_id)
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS attempts (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		attempt_uuid TEXT NOT NULL UNIQUE,
		student_id TEXT NOT NULL DEFAULT '',
		source_type TEXT NOT NULL,
		activity_id TEXT NOT NULL,
		chapter_id TEXT NOT NULL,
		submitted_answer TEXT NOT NULL DEFAULT '',
		normalized_value TEXT NOT NULL DEFAULT '',
		submitted_unit TEXT NOT NULL DEFAULT '',
		is_correct INTEGER NOT NULL DEFAULT 0,
		score_awarded REAL NOT NULL DEFAULT 0.0,
		error_category TEXT NOT NULL DEFAULT '',
		misconception_id TEXT NOT NULL DEFAULT '',
		hints_used INTEGER NOT NULL DEFAULT 0,
		created_at TEXT NOT NULL,
		synced INTEGER NOT NULL DEFAULT 0
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS errors (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		error_uuid TEXT NOT NULL UNIQUE,
		attempt_uuid TEXT NOT NULL,
		student_id TEXT NOT NULL DEFAULT '',
		activity_id TEXT NOT NULL,
		chapter_id TEXT NOT NULL,
		concept_id TEXT NOT NULL DEFAULT '',
		student_answer TEXT NOT NULL DEFAULT '',
		accepted_answer TEXT NOT NULL DEFAULT '',
		error_category TEXT NOT NULL DEFAULT '',
		misconception_id TEXT NOT NULL DEFAULT '',
		explanation_bn TEXT NOT NULL DEFAULT '',
		reviewed INTEGER NOT NULL DEFAULT 0,
		created_at TEXT NOT NULL,
		synced INTEGER NOT NULL DEFAULT 0
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS sync_queue (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		event_uuid TEXT NOT NULL UNIQUE,
		student_id TEXT NOT NULL DEFAULT '',
		activity_id TEXT NOT NULL DEFAULT '',
		event_type TEXT NOT NULL,
		payload_json TEXT NOT NULL,
		sync_status TEXT NOT NULL DEFAULT 'pending',
		retry_count INTEGER NOT NULL DEFAULT 0,
		last_error TEXT NOT NULL DEFAULT '',
		server_ack_at TEXT NOT NULL DEFAULT '',
		created_at TEXT NOT NULL,
		updated_at TEXT NOT NULL
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS experiment_progress (
		student_id TEXT NOT NULL DEFAULT '',
		experiment_id TEXT NOT NULL,
		chapter_id TEXT NOT NULL DEFAULT '',
		status TEXT NOT NULL DEFAULT 'not_started',
		completed INTEGER NOT NULL DEFAULT 0,
		updated_at TEXT NOT NULL DEFAULT '',
		PRIMARY KEY (student_id, experiment_id)
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS app_cache (
		cache_key TEXT PRIMARY KEY,
		value_json TEXT NOT NULL DEFAULT 'null',
		updated_at TEXT NOT NULL DEFAULT ''
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS assessment_attempts (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		attempt_uuid TEXT NOT NULL UNIQUE,
		student_id TEXT NOT NULL DEFAULT '',
		chapter_id TEXT NOT NULL,
		score_pct REAL NOT NULL DEFAULT 0.0,
		passed INTEGER NOT NULL DEFAULT 0,
		auto_total INTEGER NOT NULL DEFAULT 0,
		auto_correct INTEGER NOT NULL DEFAULT 0,
		right_answer_wrong_reason INTEGER NOT NULL DEFAULT 0,
		report_json TEXT NOT NULL DEFAULT '{}',
		created_at TEXT NOT NULL,
		synced INTEGER NOT NULL DEFAULT 0
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS student_misconceptions (
		student_id TEXT NOT NULL DEFAULT '',
		misconception_id TEXT NOT NULL,
		status TEXT NOT NULL DEFAULT 'suspected',
		occurrence_count INTEGER NOT NULL DEFAULT 1,
		updated_at TEXT NOT NULL DEFAULT '',
		PRIMARY KEY (student_id, misconception_id)
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS topic_revisions (
		student_id TEXT NOT NULL DEFAULT '',
		topic_id TEXT NOT NULL,
		chapter_id TEXT NOT NULL DEFAULT '',
		revised INTEGER NOT NULL DEFAULT 0,
		revise_count INTEGER NOT NULL DEFAULT 0,
		revised_at TEXT NOT NULL DEFAULT '',
		updated_at TEXT NOT NULL DEFAULT '',
		PRIMARY KEY (student_id, topic_id)
	);
	""",
	"""
	CREATE TABLE IF NOT EXISTS ai_detections (
		detection_uuid TEXT PRIMARY KEY,
		student_id TEXT NOT NULL DEFAULT '',
		source TEXT NOT NULL,
		activity_id TEXT NOT NULL DEFAULT '',
		chapter_id TEXT NOT NULL DEFAULT '',
		input_text TEXT NOT NULL DEFAULT '',
		status TEXT NOT NULL,
		misconception_id TEXT NOT NULL DEFAULT '',
		error_category TEXT NOT NULL DEFAULT '',
		concept_id TEXT NOT NULL DEFAULT '',
		reasoning_label TEXT NOT NULL DEFAULT '',
		confidence REAL NOT NULL DEFAULT 0.0,
		model_version TEXT NOT NULL DEFAULT '',
		answer_correct INTEGER,
		created_at TEXT NOT NULL
	);
	""",
	"CREATE INDEX IF NOT EXISTS idx_attempts_activity ON attempts(activity_id);",
	"CREATE INDEX IF NOT EXISTS idx_errors_chapter ON errors(chapter_id, error_category);",
	"CREATE INDEX IF NOT EXISTS idx_sync_status ON sync_queue(sync_status, created_at);"
]

var db: Variant = null
var db_path: String = DEFAULT_DB_PATH
var is_open: bool = false
var storage_backend: String = "none"  # "sqlite" or "json_fallback"

var _fallback_path: String = ""
var _store: Dictionary = {}


func _ready() -> void:
	open_database(DEFAULT_DB_PATH)


func open_database(path: String = DEFAULT_DB_PATH) -> bool:
	close_database()
	db_path = path

	if ClassDB.class_exists("SQLite"):
		var inst: Variant = ClassDB.instantiate("SQLite")
		if inst != null:
			inst.set("path", db_path)
			inst.set("verbosity_level", 0)
			if inst.call("open_db"):
				db = inst
				storage_backend = "sqlite"
				is_open = true
				_migrate_sqlite_to_v2()
				_ensure_sqlite_schema()
				_seed_default_chapters()
				return true

	# Fallback store when native SQLite GDExtension is unavailable (e.g. blocked DLL on desktop)
	storage_backend = "json_fallback"
	_fallback_path = db_path + ".json"
	_load_fallback_store()
	is_open = true
	_seed_default_chapters()
	return true


func close_database() -> void:
	if storage_backend == "sqlite" and db != null and is_open:
		db.call("close_db")
	elif storage_backend == "json_fallback" and is_open:
		_save_fallback_store()
	is_open = false
	db = null


func _exit_tree() -> void:
	close_database()


func _load_fallback_store() -> void:
	if FileAccess.file_exists(_fallback_path):
		var f := FileAccess.open(_fallback_path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				_store = parsed
				if not _store.has("experiment_progress"):
					_store["experiment_progress"] = {}
				if not _store.has("app_cache"):
					_store["app_cache"] = {}
				if not _store.has("assessment_attempts"):
					_store["assessment_attempts"] = []
				if not _store.has("student_misconceptions"):
					_store["student_misconceptions"] = {}
				if not _store.has("topic_revisions"):
					_store["topic_revisions"] = {}
				if not _store.has("ai_detections"):
					_store["ai_detections"] = []
				_migrate_fallback_to_v2()
				return
	_store = {
		"schema_version": SCHEMA_VERSION,
		"profile": {},
		"chapter_progress": {},
		"mission_progress": {},
		"experiment_progress": {},
		"app_cache": {},
		"assessment_attempts": [],
		"student_misconceptions": {},
		"topic_revisions": {},
		"ai_detections": [],
		"attempts": [],
		"errors": [],
		"sync_queue": [],
		"next_id": {"attempts": 1, "errors": 1, "sync_queue": 1, "assessment_attempts": 1},
	}
	_save_fallback_store()


func _save_fallback_store() -> void:
	if _fallback_path == "":
		return
	var f := FileAccess.open(_fallback_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_store, "  "))
		f.close()


func _ensure_sqlite_schema() -> void:
	for sql in SCHEMA_STATEMENTS:
		if not db.call("query", sql):
			push_error("LocalDB: schema query failed: " + str(db.get("error_message")))
	db.call(
		"query_with_bindings",
		"INSERT OR REPLACE INTO schema_meta (key, value) VALUES (?, ?);",
		["schema_version", str(SCHEMA_VERSION)]
	)


## Version 1 kept one shared progress for the whole phone. Gives it to the student who made it.
func _migrate_sqlite_to_v2() -> void:
	var old_columns := {}
	for table in STUDENT_TABLES:
		if db.call("query", "PRAGMA table_info(%s);" % table):
			var names: Array = db.get("query_result").map(func(c): return str(c["name"]))
			if not names.is_empty() and not "student_id" in names:
				old_columns[table] = names
	if old_columns.is_empty():
		return
	var owner_id := ""
	if db.call("query", "SELECT student_id FROM (SELECT student_id FROM attempts UNION ALL SELECT student_id FROM sync_queue) WHERE student_id <> '' GROUP BY student_id ORDER BY COUNT(*) DESC LIMIT 1;"):
		var rows: Array = db.get("query_result")
		if rows.size() > 0:
			owner_id = str(rows[0]["student_id"])
	if owner_id == "" and str(get_profile().get("role", "")) == "student":
		owner_id = current_student_id()

	var ok := bool(db.call("query", "BEGIN IMMEDIATE;"))
	for table in old_columns:
		ok = ok and bool(db.call("query", "ALTER TABLE %s RENAME TO %s_v1;" % [table, table]))
	for sql in SCHEMA_STATEMENTS:
		ok = ok and bool(db.call("query", sql))
	for table in old_columns:
		var cols := ", ".join(old_columns[table])
		ok = ok and bool(db.call("query_with_bindings", "INSERT INTO %s (student_id, %s) SELECT ?, %s FROM %s_v1;" % [table, cols, cols, table], [owner_id]))
		ok = ok and bool(db.call("query", "DROP TABLE %s_v1;" % table))
	ok = ok and bool(db.call("query_with_bindings", "UPDATE app_cache SET cache_key = cache_key || '@' || ? WHERE cache_key = 'scientist_journey' OR cache_key LIKE 'last_folafol_qids_%';", [owner_id]))
	ok = ok and bool(db.call("query", "COMMIT;"))
	if not ok:
		push_error("LocalDB: could not move progress to its student: " + str(db.get("error_message")))
		db.call("query", "ROLLBACK;")
		return
	_give_journey_save_to(owner_id)


func _migrate_fallback_to_v2() -> void:
	if int(_store.get("schema_version", 1)) >= 2:
		return
	var counts := {}
	for row in _store.get("attempts", []) + _store.get("sync_queue", []):
		var sid := str(row.get("student_id", ""))
		if sid != "":
			counts[sid] = int(counts.get(sid, 0)) + 1
	var owner_id := ""
	for sid in counts:
		if owner_id == "" or counts[sid] > counts[owner_id]:
			owner_id = sid
	var saved_profile: Dictionary = _store.get("profile", {})
	if owner_id == "" and str(saved_profile.get("role", "")) == "student":
		owner_id = str(saved_profile.get("user_id", ""))
	for table in STUDENT_TABLES:
		var moved := {}
		for key in _store.get(table, {}):
			var row: Dictionary = _store[table][key]
			row["student_id"] = owner_id
			moved[owner_id + "|" + str(key)] = row
		_store[table] = moved
	var cache: Dictionary = _store.get("app_cache", {})
	for key in cache.keys():
		if str(key) == "scientist_journey" or str(key).begins_with("last_folafol_qids_"):
			cache[str(key) + "@" + owner_id] = cache[key]
			cache.erase(key)
	_store["schema_version"] = SCHEMA_VERSION
	_save_fallback_store()
	_give_journey_save_to(owner_id)


## The Scientist Journey save is a file of its own. Test databases leave it alone.
func _give_journey_save_to(owner_id: String) -> void:
	if db_path != DEFAULT_DB_PATH or owner_id == "" or not FileAccess.file_exists(JOURNEY_SAVE):
		return
	var target := journey_save_path(owner_id)
	if not FileAccess.file_exists(target):
		DirAccess.rename_absolute(JOURNEY_SAVE, target)


# --- Who is signed in ---

func current_student_id() -> String:
	return str(get_profile().get("user_id", ""))


## Cache key for something that belongs to the signed-in person, not to the phone.
func personal_key(cache_key: String) -> String:
	return cache_key + "@" + current_student_id()


func journey_save_path(student_id: String = current_student_id()) -> String:
	return JOURNEY_SAVE if student_id == "" else JOURNEY_SAVE.replace(".json", "_" + student_id.validate_filename() + ".json")


## Fallback store: the signed-in student's rows of one progress table.
func _my_rows(table: String) -> Array:
	var sid := current_student_id()
	return _store.get(table, {}).values().filter(func(r): return str(r.get("student_id", "")) == sid).map(func(r): return r.duplicate(true))


## Every student starts with Chapter 1 open.
func _seed_default_chapters() -> void:
	var now := _now_iso()
	var sid := current_student_id()
	var defaults := [
		["PHY_CH01", 1, 1],
		["PHY_CH02", 2, 0],
		["PHY_CH03", 3, 0],
		["PHY_CH04", 4, 0],
	]
	if storage_backend == "sqlite":
		for row in defaults:
			db.call(
				"query_with_bindings",
				"INSERT OR IGNORE INTO chapter_progress (student_id, chapter_id, chapter_number, unlocked, updated_at) VALUES (?, ?, ?, ?, ?);",
				[sid, row[0], row[1], row[2], now]
			)
	else:
		var cp: Dictionary = _store["chapter_progress"]
		for row in defaults:
			var ch_id: String = row[0]
			if not cp.has(sid + "|" + ch_id):
				cp[sid + "|" + ch_id] = {
					"student_id": sid,
					"chapter_id": ch_id,
					"chapter_number": row[1],
					"unlocked": row[2],
					"mission_started": 0,
					"mission_completed": 0,
					"current_scene_order": 1,
					"folafol_passed": 0,
					"best_score_pct": 0.0,
					"mastery_pct": 0.0,
					"updated_at": now,
				}
		_save_fallback_store()


func _now_iso() -> String:
	return Time.get_datetime_string_from_system(true, true) + "Z"


func generate_uuid_v4() -> String:
	var crypto := Crypto.new()
	var bytes := crypto.generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0f) | 0x40
	bytes[8] = (bytes[8] & 0x3f) | 0x80
	var hex := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [
		hex.substr(0, 8),
		hex.substr(8, 4),
		hex.substr(12, 4),
		hex.substr(16, 4),
		hex.substr(20, 12),
	]


# --- Profile ---

func upsert_profile(data: Dictionary) -> bool:
	if not is_open:
		return false
	var now := _now_iso()
	var existing := get_profile()
	var created: String = str(existing.get("created_at", now)) if not existing.is_empty() else now
	var record := {
		"id": 1,
		"user_id": str(data.get("user_id", existing.get("user_id", ""))),
		"full_name": str(data.get("full_name", existing.get("full_name", ""))),
		"login_email": str(data.get("login_email", existing.get("login_email", ""))),
		"guardian_contact": str(data.get("guardian_contact", existing.get("guardian_contact", ""))),
		"school_name": str(data.get("school_name", existing.get("school_name", ""))),
		"class_grade": int(data.get("class_grade", existing.get("class_grade", 9))),
		"role": str(data.get("role", existing.get("role", "student"))),
		"consent_marked": int(data.get("consent_marked", existing.get("consent_marked", 0))),
		"access_token": str(data.get("access_token", existing.get("access_token", ""))),
		"refresh_token": str(data.get("refresh_token", existing.get("refresh_token", ""))),
		"token_expires_at": int(data.get("token_expires_at", existing.get("token_expires_at", 0))),
		"privacy_accepted": int(data.get("privacy_accepted", existing.get("privacy_accepted", 0))),
		"created_at": created,
		"updated_at": now,
	}
	var new_person := str(record["user_id"]) != str(existing.get("user_id", ""))
	if storage_backend == "sqlite":
		var ok := bool(db.call(
			"query_with_bindings",
			"""
			INSERT INTO profile (
				id, user_id, full_name, login_email, guardian_contact, school_name,
				class_grade, role, consent_marked, access_token, refresh_token,
				token_expires_at, privacy_accepted, created_at, updated_at
			) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
			ON CONFLICT(id) DO UPDATE SET
				user_id = excluded.user_id,
				full_name = excluded.full_name,
				login_email = excluded.login_email,
				guardian_contact = excluded.guardian_contact,
				school_name = excluded.school_name,
				class_grade = excluded.class_grade,
				role = excluded.role,
				consent_marked = excluded.consent_marked,
				access_token = excluded.access_token,
				refresh_token = excluded.refresh_token,
				token_expires_at = excluded.token_expires_at,
				privacy_accepted = excluded.privacy_accepted,
				updated_at = excluded.updated_at;
			""",
			[
				record["user_id"], record["full_name"], record["login_email"],
				record["guardian_contact"], record["school_name"], record["class_grade"],
				record["role"], record["consent_marked"], record["access_token"],
				record["refresh_token"], record["token_expires_at"], record["privacy_accepted"],
				record["created_at"], record["updated_at"],
			]
		))
		if ok and new_person:
			_seed_default_chapters()
		return ok
	_store["profile"] = record
	_save_fallback_store()
	if new_person:
		_seed_default_chapters()
	return true


func get_profile() -> Dictionary:
	if not is_open:
		return {}
	if storage_backend == "sqlite":
		if not db.call("query", "SELECT * FROM profile WHERE id = 1 LIMIT 1;"):
			return {}
		var res: Array = db.get("query_result")
		return res[0] if res.size() > 0 else {}
	var p: Dictionary = _store.get("profile", {})
	return p.duplicate(true)


func clear_session_tokens() -> bool:
	if not is_open:
		return false
	if storage_backend == "sqlite":
		return bool(db.call(
			"query_with_bindings",
			"UPDATE profile SET access_token = '', refresh_token = '', token_expires_at = 0, updated_at = ? WHERE id = 1;",
			[_now_iso()]
		))
	if not _store.get("profile", {}).is_empty():
		_store["profile"]["access_token"] = ""
		_store["profile"]["refresh_token"] = ""
		_store["profile"]["token_expires_at"] = 0
		_store["profile"]["updated_at"] = _now_iso()
		_save_fallback_store()
	return true


# --- Progress ---

func get_all_chapter_progress() -> Array:
	if not is_open:
		return []
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT * FROM chapter_progress WHERE student_id = ? ORDER BY chapter_number ASC;", [current_student_id()]):
			return []
		return db.get("query_result").duplicate(true)
	var out := _my_rows("chapter_progress")
	out.sort_custom(func(a, b): return int(a["chapter_number"]) < int(b["chapter_number"]))
	return out


func get_chapter_progress(chapter_id: String) -> Dictionary:
	if not is_open:
		return {}
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT * FROM chapter_progress WHERE student_id = ? AND chapter_id = ? LIMIT 1;", [current_student_id(), chapter_id]):
			return {}
		var res: Array = db.get("query_result")
		return res[0] if res.size() > 0 else {}
	return _store["chapter_progress"].get(current_student_id() + "|" + chapter_id, {}).duplicate(true)


## queue = false for progress that came from the server.
func update_chapter_progress(chapter_id: String, fields: Dictionary, queue: bool = true) -> bool:
	if not is_open:
		return false
	var current := get_chapter_progress(chapter_id)
	if current.is_empty():
		return false
	var sid := current_student_id()
	var updated := {
		"student_id": sid,
		"chapter_id": chapter_id,
		"chapter_number": int(current["chapter_number"]),
		"unlocked": int(fields.get("unlocked", current["unlocked"])),
		"mission_started": int(fields.get("mission_started", current["mission_started"])),
		"mission_completed": int(fields.get("mission_completed", current["mission_completed"])),
		"current_scene_order": int(fields.get("current_scene_order", current["current_scene_order"])),
		"folafol_passed": int(fields.get("folafol_passed", current["folafol_passed"])),
		"best_score_pct": float(fields.get("best_score_pct", current["best_score_pct"])),
		"mastery_pct": float(fields.get("mastery_pct", current["mastery_pct"])),
		"updated_at": _now_iso(),
	}
	if storage_backend == "sqlite":
		var ok := bool(db.call(
			"query_with_bindings",
			"""
			UPDATE chapter_progress SET
				unlocked = ?, mission_started = ?, mission_completed = ?,
				current_scene_order = ?, folafol_passed = ?, best_score_pct = ?,
				mastery_pct = ?, updated_at = ?
			WHERE student_id = ? AND chapter_id = ?;
			""",
			[
				updated["unlocked"], updated["mission_started"], updated["mission_completed"],
				updated["current_scene_order"], updated["folafol_passed"], updated["best_score_pct"],
				updated["mastery_pct"], updated["updated_at"], sid, chapter_id,
			]
		))
		if ok and queue:
			_enqueue_chapter_progress_sync(chapter_id, updated)
		return ok
	_store["chapter_progress"][sid + "|" + chapter_id] = updated
	_save_fallback_store()
	if queue:
		_enqueue_chapter_progress_sync(chapter_id, updated)
	return true


func _enqueue_chapter_progress_sync(chapter_id: String, updated: Dictionary) -> void:
	enqueue_sync_event("chapter_progress_updated", chapter_id, {
		"chapter_id": chapter_id,
		"unlocked": int(updated.get("unlocked", 0)) == 1,
		"mission_started": int(updated.get("mission_started", 0)) == 1,
		"mission_completed": int(updated.get("mission_completed", 0)) == 1,
		"folafol_passed": int(updated.get("folafol_passed", 0)) == 1,
		"best_score_pct": float(updated.get("best_score_pct", 0.0)),
		"mastery_pct": float(updated.get("mastery_pct", 0.0)),
		"client_updated_at": str(updated.get("updated_at", _now_iso())),
	})


func upsert_mission_scene_progress(scene_id: String, chapter_id: String, completed: bool, challenges_done: int, total_challenges: int, queue: bool = true) -> bool:
	if not is_open:
		return false
	var now := _now_iso()
	var sid := current_student_id()
	if storage_backend == "sqlite":
		var ok := bool(db.call(
			"query_with_bindings",
			"""
			INSERT INTO mission_progress (student_id, scene_id, chapter_id, completed, challenges_done, total_challenges, updated_at)
			VALUES (?, ?, ?, ?, ?, ?, ?)
			ON CONFLICT(student_id, scene_id) DO UPDATE SET
				completed = MAX(mission_progress.completed, excluded.completed),
				challenges_done = MAX(mission_progress.challenges_done, excluded.challenges_done),
				total_challenges = excluded.total_challenges,
				updated_at = excluded.updated_at;
			""",
			[sid, scene_id, chapter_id, 1 if completed else 0, challenges_done, total_challenges, now]
		))
		if ok and queue:
			_enqueue_mission_progress_sync(scene_id, chapter_id, completed, challenges_done, total_challenges, now)
		return ok
	var prev: Dictionary = _store["mission_progress"].get(sid + "|" + scene_id, {})
	_store["mission_progress"][sid + "|" + scene_id] = {
		"student_id": sid,
		"scene_id": scene_id,
		"chapter_id": chapter_id,
		"completed": max(int(prev.get("completed", 0)), 1 if completed else 0),
		"challenges_done": max(int(prev.get("challenges_done", 0)), challenges_done),
		"total_challenges": total_challenges,
		"updated_at": now,
	}
	_save_fallback_store()
	if queue:
		_enqueue_mission_progress_sync(scene_id, chapter_id, completed, challenges_done, total_challenges, now)
	return true


func _enqueue_mission_progress_sync(scene_id: String, chapter_id: String, completed: bool, challenges_done: int, total_challenges: int, now: String) -> void:
	enqueue_sync_event("mission_progress_updated", scene_id, {
		"scene_id": scene_id,
		"chapter_id": chapter_id,
		"completed": completed,
		"challenges_done": challenges_done,
		"total_challenges": total_challenges,
		"client_updated_at": now,
	})


# --- Attempts, Errors, and Sync Queue ---

func record_attempt(entry: Dictionary) -> String:
	if not is_open:
		return ""
	var uuid := str(entry.get("attempt_uuid", ""))
	if uuid == "":
		uuid = generate_uuid_v4()
	var now := _now_iso()
	var profile := get_profile()
	var student_id := str(entry.get("student_id", profile.get("user_id", "")))
	var is_correct := 1 if bool(entry.get("is_correct", false)) else 0
	var record := {
		"attempt_uuid": uuid,
		"student_id": student_id,
		"source_type": str(entry.get("source_type", "mission")),
		"activity_id": str(entry.get("activity_id", "")),
		"chapter_id": str(entry.get("chapter_id", "")),
		"submitted_answer": str(entry.get("submitted_answer", "")),
		"normalized_value": str(entry.get("normalized_value", "")),
		"submitted_unit": str(entry.get("submitted_unit", "")),
		"is_correct": is_correct,
		"score_awarded": float(entry.get("score_awarded", 1.0 if is_correct == 1 else 0.0)),
		"error_category": str(entry.get("error_category", "")),
		"misconception_id": str(entry.get("misconception_id", "")),
		"hints_used": int(entry.get("hints_used", 0)),
		"created_at": now,
		"synced": 0,
	}

	if storage_backend == "sqlite":
		var ok := bool(db.call(
			"query_with_bindings",
			"""
			INSERT INTO attempts (
				attempt_uuid, student_id, source_type, activity_id, chapter_id,
				submitted_answer, normalized_value, submitted_unit, is_correct,
				score_awarded, error_category, misconception_id, hints_used, created_at, synced
			) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0);
			""",
			[
				record["attempt_uuid"], record["student_id"], record["source_type"],
				record["activity_id"], record["chapter_id"], record["submitted_answer"],
				record["normalized_value"], record["submitted_unit"], record["is_correct"],
				record["score_awarded"], record["error_category"], record["misconception_id"],
				record["hints_used"], record["created_at"],
			]
		))
		if not ok:
			push_error("LocalDB: record_attempt failed: " + str(db.get("error_message")))
			return ""
	else:
		var nid: int = int(_store["next_id"]["attempts"])
		_store["next_id"]["attempts"] = nid + 1
		record["id"] = nid
		_store["attempts"].append(record)
		_save_fallback_store()

	var sync_payload := entry.duplicate(true)
	sync_payload["attempt_uuid"] = uuid
	sync_payload["student_id"] = student_id
	sync_payload["created_at"] = now
	enqueue_sync_event("attempt_recorded", record["activity_id"], sync_payload, student_id)

	if is_correct == 0:
		record_error({
			"attempt_uuid": uuid,
			"student_id": student_id,
			"activity_id": record["activity_id"],
			"chapter_id": record["chapter_id"],
			"concept_id": str(entry.get("concept_id", "")),
			"student_answer": record["submitted_answer"],
			"accepted_answer": str(entry.get("accepted_answer", "")),
			"error_category": record["error_category"],
			"misconception_id": record["misconception_id"],
			"explanation_bn": str(entry.get("explanation_bn", "")),
		})

	return uuid


func record_error(entry: Dictionary) -> String:
	if not is_open:
		return ""
	var uuid := str(entry.get("error_uuid", ""))
	if uuid == "":
		uuid = generate_uuid_v4()
	var now := _now_iso()
	var profile := get_profile()
	var student_id := str(entry.get("student_id", profile.get("user_id", "")))
	var record := {
		"error_uuid": uuid,
		"attempt_uuid": str(entry.get("attempt_uuid", "")),
		"student_id": student_id,
		"activity_id": str(entry.get("activity_id", "")),
		"chapter_id": str(entry.get("chapter_id", "")),
		"concept_id": str(entry.get("concept_id", "")),
		"student_answer": str(entry.get("student_answer", "")),
		"accepted_answer": str(entry.get("accepted_answer", "")),
		"error_category": str(entry.get("error_category", "")),
		"misconception_id": str(entry.get("misconception_id", "")),
		"explanation_bn": str(entry.get("explanation_bn", "")),
		"reviewed": 0,
		"created_at": now,
		"synced": 0,
	}

	if storage_backend == "sqlite":
		var ok := bool(db.call(
			"query_with_bindings",
			"""
			INSERT INTO errors (
				error_uuid, attempt_uuid, student_id, activity_id, chapter_id, concept_id,
				student_answer, accepted_answer, error_category, misconception_id,
				explanation_bn, reviewed, created_at, synced
			) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, 0);
			""",
			[
				record["error_uuid"], record["attempt_uuid"], record["student_id"],
				record["activity_id"], record["chapter_id"], record["concept_id"],
				record["student_answer"], record["accepted_answer"], record["error_category"],
				record["misconception_id"], record["explanation_bn"], record["created_at"],
			]
		))
		if not ok:
			push_error("LocalDB: record_error failed: " + str(db.get("error_message")))
			return ""
	else:
		var nid: int = int(_store["next_id"]["errors"])
		_store["next_id"]["errors"] = nid + 1
		record["id"] = nid
		_store["errors"].append(record)
		_save_fallback_store()

	var sync_payload := entry.duplicate(true)
	sync_payload["error_uuid"] = uuid
	sync_payload["student_id"] = student_id
	sync_payload["created_at"] = now
	enqueue_sync_event("error_logged", record["activity_id"], sync_payload, student_id)
	return uuid


func get_errors(chapter_id: String = "", error_category: String = "") -> Array:
	if not is_open:
		return []
	var sid := current_student_id()
	if storage_backend == "sqlite":
		var clauses: Array[String] = ["student_id = ?"]
		var bindings: Array = [sid]
		if chapter_id != "":
			clauses.append("chapter_id = ?")
			bindings.append(chapter_id)
		if error_category != "":
			clauses.append("error_category = ?")
			bindings.append(error_category)
		var where_sql := " WHERE " + " AND ".join(clauses)
		var sql := "SELECT * FROM errors" + where_sql + " ORDER BY created_at DESC, id DESC;"
		if not db.call("query_with_bindings", sql, bindings):
			return []
		return db.get("query_result").duplicate(true)

	var out: Array = []
	for e in _store["errors"]:
		if str(e.get("student_id", "")) != sid:
			continue
		if chapter_id != "" and str(e["chapter_id"]) != chapter_id:
			continue
		if error_category != "" and str(e["error_category"]) != error_category:
			continue
		out.append(e.duplicate(true))
	out.sort_custom(func(a, b): return [str(a["created_at"]), int(a["id"])] > [str(b["created_at"]), int(b["id"])])
	return out


func mark_error_reviewed(error_uuid: String, reviewed: bool = true) -> bool:
	if not is_open:
		return false
	if storage_backend == "sqlite":
		return bool(db.call(
			"query_with_bindings",
			"UPDATE errors SET reviewed = ? WHERE error_uuid = ?;",
			[1 if reviewed else 0, error_uuid]
		))
	for e in _store["errors"]:
		if str(e["error_uuid"]) == error_uuid:
			e["reviewed"] = 1 if reviewed else 0
			_save_fallback_store()
			return true
	return false


func enqueue_sync_event(event_type: String, activity_id: String, payload: Dictionary, student_id: String = "") -> String:
	if not is_open:
		return ""
	var uuid := generate_uuid_v4()
	var now := _now_iso()
	if student_id == "":
		student_id = str(get_profile().get("user_id", ""))
	var payload_str := JSON.stringify(payload)

	if storage_backend == "sqlite":
		var ok := bool(db.call(
			"query_with_bindings",
			"""
			INSERT INTO sync_queue (
				event_uuid, student_id, activity_id, event_type, payload_json,
				sync_status, retry_count, last_error, server_ack_at, created_at, updated_at
			) VALUES (?, ?, ?, ?, ?, 'pending', 0, '', '', ?, ?);
			""",
			[uuid, student_id, activity_id, event_type, payload_str, now, now]
		))
		return uuid if ok else ""

	var nid: int = int(_store["next_id"]["sync_queue"])
	_store["next_id"]["sync_queue"] = nid + 1
	_store["sync_queue"].append({
		"id": nid,
		"event_uuid": uuid,
		"student_id": student_id,
		"activity_id": activity_id,
		"event_type": event_type,
		"payload_json": payload_str,
		"sync_status": "pending",
		"retry_count": 0,
		"last_error": "",
		"server_ack_at": "",
		"created_at": now,
		"updated_at": now,
	})
	_save_fallback_store()
	return uuid


## Only the signed-in student's waiting work. Everyone else's stays until they sign in again.
func get_pending_sync_events(require_consent: bool = true) -> Array:
	if not is_open:
		return []
	if require_consent:
		var profile := get_profile()
		if int(profile.get("consent_marked", 0)) != 1:
			return []
	var sid := current_student_id()
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT * FROM sync_queue WHERE student_id = ? AND sync_status IN ('pending', 'failed') ORDER BY id ASC;", [sid]):
			return []
		return db.get("query_result").duplicate(true)
	var out: Array = []
	for s in _store["sync_queue"]:
		if str(s.get("student_id", "")) == sid and str(s["sync_status"]) in ["pending", "failed"]:
			out.append(s.duplicate(true))
	return out


func get_sync_queue_counts() -> Dictionary:
	if not is_open:
		return {"pending": 0, "acked": 0, "failed": 0}
	var counts := {"pending": 0, "acked": 0, "failed": 0}
	if storage_backend == "sqlite":
		if db.call("query", "SELECT sync_status, COUNT(*) AS cnt FROM sync_queue GROUP BY sync_status;"):
			for row in db.get("query_result"):
				counts[str(row["sync_status"])] = int(row["cnt"])
		return counts
	for s in _store["sync_queue"]:
		var st := str(s["sync_status"])
		counts[st] = int(counts.get(st, 0)) + 1
	return counts


func mark_sync_acked(event_uuid: String) -> bool:
	if not is_open:
		return false
	var now := _now_iso()
	if storage_backend == "sqlite":
		return bool(db.call(
			"query_with_bindings",
			"UPDATE sync_queue SET sync_status = 'acked', server_ack_at = ?, updated_at = ? WHERE event_uuid = ?;",
			[now, now, event_uuid]
		))
	for s in _store["sync_queue"]:
		if str(s["event_uuid"]) == event_uuid:
			s["sync_status"] = "acked"
			s["server_ack_at"] = now
			s["updated_at"] = now
			_save_fallback_store()
			return true
	return false


func mark_sync_failed(event_uuid: String, error_msg: String) -> bool:
	if not is_open:
		return false
	var now := _now_iso()
	var trimmed := error_msg.substr(0, 400)
	if storage_backend == "sqlite":
		return bool(db.call(
			"query_with_bindings",
			"UPDATE sync_queue SET sync_status = 'failed', retry_count = retry_count + 1, last_error = ?, updated_at = ? WHERE event_uuid = ?;",
			[trimmed, now, event_uuid]
		))
	for s in _store["sync_queue"]:
		if str(s["event_uuid"]) == event_uuid:
			s["sync_status"] = "failed"
			s["retry_count"] = int(s.get("retry_count", 0)) + 1
			s["last_error"] = trimmed
			s["updated_at"] = now
			_save_fallback_store()
			return true
	return false


func retry_failed_sync_events() -> int:
	if not is_open:
		return 0
	var now := _now_iso()
	if storage_backend == "sqlite":
		if not db.call("query", "SELECT COUNT(*) AS cnt FROM sync_queue WHERE sync_status = 'failed';"):
			return 0
		var cnt := int(db.get("query_result")[0]["cnt"])
		db.call("query_with_bindings", "UPDATE sync_queue SET sync_status = 'pending', retry_count = 0, last_error = '', updated_at = ? WHERE sync_status = 'failed';", [now])
		return cnt
	var cnt_f := 0
	for s in _store["sync_queue"]:
		if str(s["sync_status"]) == "failed":
			s["sync_status"] = "pending"
			s["retry_count"] = 0
			s["last_error"] = ""
			s["updated_at"] = now
			cnt_f += 1
	if cnt_f > 0:
		_save_fallback_store()
	return cnt_f


func set_cache_json(cache_key: String, value: Variant) -> bool:
	if not is_open:
		return false
	var now := _now_iso()
	var json_str := JSON.stringify(value)
	if storage_backend == "sqlite":
		return bool(db.call(
			"query_with_bindings",
			"INSERT INTO app_cache (cache_key, value_json, updated_at) VALUES (?, ?, ?) ON CONFLICT(cache_key) DO UPDATE SET value_json = excluded.value_json, updated_at = excluded.updated_at;",
			[cache_key, json_str, now]
		))
	if not _store.has("app_cache"):
		_store["app_cache"] = {}
	_store["app_cache"][cache_key] = {"value_json": json_str, "updated_at": now}
	_save_fallback_store()
	return true


func get_cache_json(cache_key: String, default_val: Variant = null) -> Variant:
	if not is_open:
		return default_val
	var raw_str := ""
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT value_json FROM app_cache WHERE cache_key = ? LIMIT 1;", [cache_key]):
			return default_val
		var res: Array = db.get("query_result")
		if res.is_empty():
			return default_val
		raw_str = str(res[0].get("value_json", ""))
	else:
		var cache_map: Dictionary = _store.get("app_cache", {})
		if not cache_map.has(cache_key):
			return default_val
		raw_str = str(cache_map[cache_key].get("value_json", ""))
	if raw_str == "":
		return default_val
	var parsed: Variant = JSON.parse_string(raw_str)
	return parsed if parsed != null else default_val


func upsert_experiment_progress(experiment_id: String, chapter_id: String, status: String, completed: bool) -> bool:
	if not is_open:
		return false
	var now := _now_iso()
	var comp_int := 1 if completed else 0
	var sid := current_student_id()
	if storage_backend == "sqlite":
		return bool(db.call(
			"query_with_bindings",
			"INSERT INTO experiment_progress (student_id, experiment_id, chapter_id, status, completed, updated_at) VALUES (?, ?, ?, ?, ?, ?) ON CONFLICT(student_id, experiment_id) DO UPDATE SET status = excluded.status, completed = MAX(experiment_progress.completed, excluded.completed), updated_at = excluded.updated_at;",
			[sid, experiment_id, chapter_id, status, comp_int, now]
		))
	if not _store.has("experiment_progress"):
		_store["experiment_progress"] = {}
	var prev: Dictionary = _store["experiment_progress"].get(sid + "|" + experiment_id, {})
	_store["experiment_progress"][sid + "|" + experiment_id] = {
		"student_id": sid,
		"experiment_id": experiment_id,
		"chapter_id": chapter_id,
		"status": status,
		"completed": max(int(prev.get("completed", 0)), comp_int),
		"updated_at": now,
	}
	_save_fallback_store()
	return true


func get_experiment_progress(experiment_id: String) -> Dictionary:
	if not is_open:
		return {}
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT experiment_id, chapter_id, status, completed, updated_at FROM experiment_progress WHERE student_id = ? AND experiment_id = ? LIMIT 1;", [current_student_id(), experiment_id]):
			return {}
		var rows: Array = db.get("query_result")
		if rows.is_empty():
			return {}
		var r: Dictionary = rows[0]
		r["completed"] = bool(int(r.get("completed", 0)))
		return r
	return _store.get("experiment_progress", {}).get(current_student_id() + "|" + experiment_id, {}).duplicate(true)


func get_completed_experiments_count() -> int:
	if not is_open:
		return 0
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT COUNT(*) AS cnt FROM experiment_progress WHERE student_id = ? AND completed = 1;", [current_student_id()]):
			return 0
		var res: Array = db.get("query_result")
		return int(res[0].get("cnt", 0)) if res.size() > 0 else 0
	var count := 0
	for row in _my_rows("experiment_progress"):
		if int(row.get("completed", 0)) == 1:
			count += 1
	return count


func get_dashboard_snapshot() -> Dictionary:
	var profile := get_profile()
	var chapters := get_all_chapter_progress()
	var current_ch: Dictionary = {}
	var completed_missions := 0
	var passed_chapters := 0
	for ch in chapters:
		if int(ch.get("mission_completed", 0)) == 1:
			completed_missions += 1
		if int(ch.get("folafol_passed", 0)) == 1:
			passed_chapters += 1
		if current_ch.is_empty() and int(ch.get("unlocked", 0)) == 1 and int(ch.get("folafol_passed", 0)) == 0:
			current_ch = ch
	if current_ch.is_empty() and chapters.size() > 0:
		current_ch = chapters[chapters.size() - 1]

	var errs := get_errors()
	var recent_errs: Array = []
	for i in range(mini(3, errs.size())):
		recent_errs.append(errs[i])

	return {
		"profile": profile,
		"chapters": chapters,
		"current_chapter": current_ch,
		"completed_missions": completed_missions,
		"passed_chapters": passed_chapters,
		"completed_experiments": get_completed_experiments_count(),
		"error_count": errs.size(),
		"recent_errors": recent_errs,
		"sync_counts": get_sync_queue_counts(),
	}


func save_assessment_result(summary: Dictionary) -> Dictionary:
	if not is_open:
		return {"ok": false, "unlocked_next_chapter": ""}
	var uuid := str(summary.get("attempt_uuid", ""))
	if uuid == "":
		uuid = generate_uuid_v4()
	var now := _now_iso()
	var profile := get_profile()
	var student_id := str(summary.get("student_id", profile.get("user_id", "")))
	var chapter_id := str(summary.get("chapter_id", ""))
	var score_pct := float(summary.get("score_pct", 0.0))
	var passed := bool(summary.get("passed", false))
	var auto_total := int(summary.get("auto_total", 0))
	var auto_correct := int(summary.get("auto_correct", 0))
	var rawr := 1 if bool(summary.get("right_answer_wrong_reason", false)) else 0
	var report_str := JSON.stringify(summary.get("report", {}))

	if storage_backend == "sqlite":
		db.call(
			"query_with_bindings",
			"INSERT INTO assessment_attempts (attempt_uuid, student_id, chapter_id, score_pct, passed, auto_total, auto_correct, right_answer_wrong_reason, report_json, created_at, synced) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0);",
			[uuid, student_id, chapter_id, score_pct, 1 if passed else 0, auto_total, auto_correct, rawr, report_str, now]
		)
	else:
		if not _store.has("assessment_attempts"):
			_store["assessment_attempts"] = []
		if not _store.has("next_id"):
			_store["next_id"] = {}
		var nid := int(_store["next_id"].get("assessment_attempts", 1))
		_store["next_id"]["assessment_attempts"] = nid + 1
		_store["assessment_attempts"].append({
			"id": nid,
			"attempt_uuid": uuid,
			"student_id": student_id,
			"chapter_id": chapter_id,
			"score_pct": score_pct,
			"passed": 1 if passed else 0,
			"auto_total": auto_total,
			"auto_correct": auto_correct,
			"right_answer_wrong_reason": rawr,
			"report_json": report_str,
			"created_at": now,
			"synced": 0,
		})
		_save_fallback_store()

	var ch_cur := get_chapter_progress(chapter_id)
	var prev_best := float(ch_cur.get("best_score_pct", 0.0))
	var prev_passed := int(ch_cur.get("folafol_passed", 0)) == 1
	var prev_mastery := float(ch_cur.get("mastery_pct", 0.0))
	var best_score := maxf(prev_best, score_pct)
	var now_passed := prev_passed or passed
	var mastery := maxf(prev_mastery, best_score)

	update_chapter_progress(chapter_id, {
		"folafol_passed": 1 if now_passed else 0,
		"best_score_pct": best_score,
		"mastery_pct": mastery,
	})

	var unlocked_next := ""
	if passed:
		var ch_num := int(ch_cur.get("chapter_number", 0))
		if ch_num >= 1 and ch_num < 4:
			var next_id := "PHY_CH0%d" % (ch_num + 1)
			var next_row := get_chapter_progress(next_id)
			if not next_row.is_empty() and int(next_row.get("unlocked", 0)) == 0:
				update_chapter_progress(next_id, {"unlocked": 1})
				unlocked_next = next_id

	enqueue_sync_event("assessment_completed", chapter_id, {
		"attempt_uuid": uuid,
		"chapter_id": chapter_id,
		"score_pct": score_pct,
		"passed": passed,
		"auto_total": auto_total,
		"auto_correct": auto_correct,
		"right_answer_wrong_reason": rawr == 1,
		"unlocked_next_chapter": unlocked_next,
		"answers": summary.get("answers_payload", []),
		"created_at": now,
	}, student_id)

	return {"ok": true, "attempt_uuid": uuid, "unlocked_next_chapter": unlocked_next, "best_score_pct": best_score}


func get_assessment_attempts(chapter_id: String = "") -> Array:
	if not is_open:
		return []
	var sid := current_student_id()
	if storage_backend == "sqlite":
		if chapter_id != "":
			if not db.call("query_with_bindings", "SELECT * FROM assessment_attempts WHERE student_id = ? AND chapter_id = ? ORDER BY id DESC;", [sid, chapter_id]):
				return []
		elif not db.call("query_with_bindings", "SELECT * FROM assessment_attempts WHERE student_id = ? ORDER BY id DESC;", [sid]):
			return []
		return db.get("query_result").duplicate(true)
	var out: Array = []
	for row in _store.get("assessment_attempts", []):
		if str(row.get("student_id", "")) != sid:
			continue
		if chapter_id != "" and str(row.get("chapter_id", "")) != chapter_id:
			continue
		out.append(row.duplicate(true))
	out.reverse()
	return out


func record_misconception_observation(misconception_id: String, resolved: bool = false) -> String:
	if not is_open or misconception_id == "":
		return ""
	var now := _now_iso()
	var sid := current_student_id()
	var prev_status := ""
	var prev_count := 0
	if storage_backend == "sqlite":
		if db.call("query_with_bindings", "SELECT status, occurrence_count FROM student_misconceptions WHERE student_id = ? AND misconception_id = ? LIMIT 1;", [sid, misconception_id]):
			var res: Array = db.get("query_result")
			if res.size() > 0:
				prev_status = str(res[0].get("status", ""))
				prev_count = int(res[0].get("occurrence_count", 0))
	else:
		var m_map: Dictionary = _store.get("student_misconceptions", {})
		var prev: Dictionary = m_map.get(sid + "|" + misconception_id, {})
		prev_status = str(prev.get("status", ""))
		prev_count = int(prev.get("occurrence_count", 0))

	var new_count := prev_count if resolved else (prev_count + 1)
	var new_status := prev_status
	if resolved:
		if prev_status == "":
			return ""
		new_status = "resolved"
	elif prev_status == "teacher_confirmed":
		new_status = "teacher_confirmed"
	elif new_count >= 2:
		new_status = "recurring"
	else:
		new_status = "suspected"

	if storage_backend == "sqlite":
		db.call(
			"query_with_bindings",
			"INSERT INTO student_misconceptions (student_id, misconception_id, status, occurrence_count, updated_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT(student_id, misconception_id) DO UPDATE SET status = excluded.status, occurrence_count = excluded.occurrence_count, updated_at = excluded.updated_at;",
			[sid, misconception_id, new_status, new_count, now]
		)
	else:
		if not _store.has("student_misconceptions"):
			_store["student_misconceptions"] = {}
		_store["student_misconceptions"][sid + "|" + misconception_id] = {
			"student_id": sid,
			"misconception_id": misconception_id,
			"status": new_status,
			"occurrence_count": new_count,
			"updated_at": now,
		}
		_save_fallback_store()
	return new_status


## Saves what the AI (or the offline match) found in a sentence and queues it for the teacher.
## context: source, chapter_id, activity_id and, for the "কেন?" box, answer_correct.
func record_ai_detection(text: String, context: Dictionary, found: Dictionary) -> String:
	if not is_open:
		return ""
	var source := str(context.get("source", "bot_question"))
	var sure := str(found.get("status", "")) == "confident"
	var concepts: Array = found.get("concept_ids", [])
	var misconception := str(found.get("misconception_id", ""))
	var row := {
		"detection_uuid": generate_uuid_v4(),
		"student_id": str(get_profile().get("user_id", "")),
		"source": source,
		"activity_id": str(context.get("activity_id", "")),
		"chapter_id": str(context.get("chapter_id", "")),
		# A chat message that shows no misconception may be private, so its words are not kept.
		"input_text": text if source == "why_box" or misconception != "" else "",
		"status": "confident" if sure else "unsure",
		"misconception_id": misconception,
		"error_category": str(found.get("error_category", "")),
		"concept_id": str(concepts[0]) if sure and not concepts.is_empty() else "",
		"reasoning_label": str(found.get("reasoning_label", "")),
		"confidence": float(found.get("confidence", 0.0)),
		"model_version": str(found.get("model_version", "")),
		"answer_correct": (1 if context["answer_correct"] else 0) if context.has("answer_correct") else null,
		"created_at": _now_iso(),
	}
	if row["chapter_id"] == "" and row["concept_id"] != "":
		row["chapter_id"] = row["concept_id"].substr(0, 8)
	if storage_backend == "sqlite":
		if not db.call("insert_row", "ai_detections", row):
			push_error("LocalDB: record_ai_detection failed: " + str(db.get("error_message")))
			return ""
	else:
		_store["ai_detections"].append(row)
		_save_fallback_store()
	if misconception != "":
		record_misconception_observation(misconception)
	enqueue_sync_event("ai_detection_recorded", row["activity_id"], row, row["student_id"])
	return row["detection_uuid"]


func get_ai_detections() -> Array:
	if not is_open:
		return []
	var sid := current_student_id()
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT * FROM ai_detections WHERE student_id = ? ORDER BY created_at DESC, rowid DESC;", [sid]):
			return []
		return db.get("query_result").duplicate(true)
	var out: Array = _store["ai_detections"].filter(func(d): return str(d.get("student_id", "")) == sid).duplicate(true)
	out.reverse()
	return out


func get_student_misconceptions() -> Array:
	if not is_open:
		return []
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT * FROM student_misconceptions WHERE student_id = ? ORDER BY updated_at DESC;", [current_student_id()]):
			return []
		return db.get("query_result").duplicate(true)
	return _my_rows("student_misconceptions")


# --- Work that came from the server (see progress_download.gd) ---

## Server times ("2026-12-18T12:39:46.1+00:00") in the form this database uses.
static func _local_time(server_time: String) -> String:
	return server_time.left(19).replace("T", " ") + "Z"


## Adds mistakes this phone does not have yet. Returns the ids of the new ones.
func add_server_errors(rows: Array) -> Array:
	return _add_server_rows("errors", "error_uuid", rows, ["error_uuid", "attempt_uuid", "activity_id", "chapter_id",
		"concept_id", "student_answer", "accepted_answer", "error_category", "misconception_id", "explanation_bn"], {"reviewed": 0, "synced": 1})


func add_server_detections(rows: Array) -> Array:
	return _add_server_rows("ai_detections", "detection_uuid", rows, ["detection_uuid", "source", "activity_id", "chapter_id",
		"input_text", "status", "misconception_id", "error_category", "concept_id", "reasoning_label", "confidence", "model_version", "answer_correct"], {})


func _add_server_rows(table: String, id_column: String, rows: Array, columns: Array, extra: Dictionary) -> Array:
	var added: Array = []
	if not is_open or rows.is_empty():
		return added
	var known := {}
	var sid := current_student_id()
	if storage_backend == "sqlite":
		db.call("query", "SELECT %s FROM %s;" % [id_column, table])
		for r in db.get("query_result"):
			known[str(r[id_column])] = true
	else:
		for r in _store[table]:
			known[str(r[id_column])] = true
	for server_row in rows:
		var id := str(server_row[id_column])
		if known.has(id):
			continue
		var row := extra.duplicate()
		for c in columns:
			var v: Variant = server_row.get(c)
			row[c] = v if v != null or c == "answer_correct" else ""
		if row.get("answer_correct") is bool:
			row["answer_correct"] = 1 if row["answer_correct"] else 0
		row["student_id"] = sid
		row["created_at"] = _local_time(str(server_row["created_at"]))
		if storage_backend == "sqlite":
			if not db.call("insert_row", table, row):
				push_error("LocalDB: could not save a downloaded row: " + str(db.get("error_message")))
				continue
		else:
			if _store["next_id"].has(table):
				row["id"] = int(_store["next_id"][table])
				_store["next_id"][table] = row["id"] + 1
			_store[table].append(row)
		known[id] = true
		added.append(id)
	if storage_backend != "sqlite":
		_save_fallback_store()
	return added


## p: the payload of a "topic_revised" event.
func save_server_topic(p: Dictionary) -> void:
	var at := str(p.get("client_updated_at", ""))
	var revised := bool(p.get("revised", false))
	_save_topic_row({
		"student_id": current_student_id(),
		"topic_id": str(p["topic_id"]),
		"chapter_id": str(p.get("chapter_id", "")),
		"revised": 1 if revised else 0,
		"revise_count": int(p.get("revise_count", 0)),
		"revised_at": at if revised else "",
		"updated_at": at,
	})


# --- Mission scene progress (read) ---

func get_all_mission_progress() -> Array:
	if not is_open:
		return []
	if storage_backend == "sqlite":
		if not db.call("query_with_bindings", "SELECT * FROM mission_progress WHERE student_id = ?;", [current_student_id()]):
			return []
		return db.get("query_result").duplicate(true)
	return _my_rows("mission_progress")


# --- Revision tracker (পুনরায় শেখা) ---
## A topic is a concept (or misconception) from the Error Notebook. Ticking it as revised
## marks every current mistake in that topic as reviewed. A new mistake arrives with
## reviewed = 0, so the topic shows up in the revision list again by itself.

func get_topic_revisions() -> Dictionary:
	var out := {}
	if not is_open:
		return out
	if storage_backend == "sqlite":
		if db.call("query_with_bindings", "SELECT * FROM topic_revisions WHERE student_id = ?;", [current_student_id()]):
			for row in db.get("query_result"):
				out[str(row["topic_id"])] = row.duplicate(true)
		return out
	for row in _my_rows("topic_revisions"):
		out[str(row["topic_id"])] = row
	return out


## revised=true: tick. revised=false: undo the tick (the mistakes come back as open).
## error_uuids: the topic's mistakes to mark reviewed / un-reviewed.
func set_topic_revised(topic_id: String, chapter_id: String, error_uuids: Array, revised: bool) -> bool:
	if not is_open or topic_id == "":
		return false
	var now := _now_iso()
	var prev: Dictionary = get_topic_revisions().get(topic_id, {})
	var count := int(prev.get("revise_count", 0))
	if revised:
		count += 1
	else:
		count = maxi(0, count - 1)
	var sid := current_student_id()
	var row := {
		"student_id": sid,
		"topic_id": topic_id,
		"chapter_id": chapter_id,
		"revised": 1 if revised else 0,
		"revise_count": count,
		"revised_at": now if revised else "",
		"updated_at": now,
	}
	for uuid in error_uuids:
		mark_error_reviewed(str(uuid), revised)
	if not _save_topic_row(row):
		return false
	# No table needed on Supabase: unknown event types go to sync_events (jsonb payload).
	enqueue_sync_event("topic_revised", topic_id, {
		"topic_id": topic_id,
		"chapter_id": chapter_id,
		"revised": revised,
		"mistakes_covered": error_uuids.size(),
		"revise_count": count,
		"client_updated_at": now,
	})
	return true


func _save_topic_row(row: Dictionary) -> bool:
	if storage_backend == "sqlite":
		return bool(db.call(
			"query_with_bindings",
			"INSERT INTO topic_revisions (student_id, topic_id, chapter_id, revised, revise_count, revised_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?) ON CONFLICT(student_id, topic_id) DO UPDATE SET chapter_id = excluded.chapter_id, revised = excluded.revised, revise_count = excluded.revise_count, revised_at = excluded.revised_at, updated_at = excluded.updated_at;",
			[row["student_id"], row["topic_id"], row["chapter_id"], row["revised"], row["revise_count"], row["revised_at"], row["updated_at"]]
		))
	if not _store.has("topic_revisions"):
		_store["topic_revisions"] = {}
	_store["topic_revisions"][row["student_id"] + "|" + row["topic_id"]] = row
	_save_fallback_store()
	return true


# --- Scientist Journey milestones ---
## The journey itself is not built yet (roadmap step 12). Its scenes should call
## mark_journey_milestone() when a part is finished; the progress page reads this.

func get_journey_completed() -> Array:
	var v: Variant = get_cache_json(personal_key("scientist_journey"), {})
	if v is Dictionary:
		var done: Variant = v.get("completed", [])
		if done is Array:
			return done
	return []


func mark_journey_milestone(milestone_id: String) -> bool:
	var done := get_journey_completed()
	if milestone_id in done:
		return true
	done.append(milestone_id)
	return set_cache_json(personal_key("scientist_journey"), {"completed": done, "updated_at": _now_iso()})
