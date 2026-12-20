extends Node
## Autoload "BondhuAI": talks to the Bondhu AI service (bondhu_bot/ in the repository).
## The service returns dataset ids, never sentences; callers show the authored Bangla for them.
## Every function gives up quickly, so callers can always fall back to the offline rules.
##
## The address is the project setting biggan_bari/ai_service_url. For a phone, set it to this
## PC's Wi-Fi address (http://192.168.x.x:8000) and start the service with -Lan.

const URL_SETTING := "biggan_bari/ai_service_url"
const DEFAULT_URL := "http://127.0.0.1:8000"
const DETECT_SECONDS := 3.0
const HEALTH_SECONDS := 1.5
## After a failed try, stay offline this long instead of making every reply wait.
const RETRY_AFTER_MS := 20000
const MAX_TEXT := 500
const MAX_WRITTEN := 2000  # a written ফলাফল যাচাই answer can be long

signal _health_checked

var base_url := DEFAULT_URL
var available := false

var _last_try_ms := -RETRY_AFTER_MS
var _checking := false


func _ready() -> void:
	base_url = str(ProjectSettings.get_setting(URL_SETTING, DEFAULT_URL)).trim_suffix("/")


## Call when a screen that uses the AI opens, so the first question does not wait.
func refresh() -> bool:
	if _checking:
		await _health_checked
		return available
	_checking = true
	_last_try_ms = Time.get_ticks_msec()
	var data := await _call("/v1/health", HTTPClient.METHOD_GET, "", HEALTH_SECONDS)
	available = data.get("ok", false) == true
	_checking = false
	_health_checked.emit()
	return available


## What the AI sees in a sentence, or {} when the service cannot be reached.
## context: source, chapter_id, activity_id, and answer_correct (bool) for the "কেন?" box.
func detect(text: String, context: Dictionary) -> Dictionary:
	var written := str(context.get("source", "")) == "self_assessed"
	var clean := text.strip_edges().left(MAX_WRITTEN if written else MAX_TEXT)
	if clean == "":
		return {}
	if not available:
		if Time.get_ticks_msec() - _last_try_ms < RETRY_AFTER_MS and not _checking:
			return {}
		if not await refresh():
			return {}
	# Only the sentence and content ids leave the app: no name, email or account id.
	var found := await _call("/v1/detect", HTTPClient.METHOD_POST, JSON.stringify({
		"text": clean,
		"source": str(context.get("source", "bot_question")),
		"chapter_id": str(context.get("chapter_id", "")),
		"activity_id": str(context.get("activity_id", "")),
		"answer_correct": bool(context.get("answer_correct", false)),
	}), DETECT_SECONDS)
	if not found.has("status"):
		available = false
		_last_try_ms = Time.get_ticks_msec()
		return {}
	# For a long answer, keep the sentence that raised the flag; the full answer is saved with the result.
	LocalDB.record_ai_detection(str(found.get("matched_text", clean)).left(MAX_TEXT), context, found)
	return found


## Reads the open answers of a finished ফলাফল যাচাই and saves likely misconceptions for the teacher.
## The score is not touched and the student is not told. Offline, nothing happens.
## open_items: grade_assessment()["open_items"]. Lives here so it finishes if the student leaves the screen.
func check_written_answers(open_items: Array, chapter_id: String) -> void:
	for item in open_items:
		var found := await detect(str(item["student_answer"]), {
			"source": "self_assessed", "chapter_id": chapter_id, "activity_id": str(item["question_id"]),
		})
		if found.is_empty() and not available:
			return


func _call(path: String, method: HTTPClient.Method, body: String, seconds: float) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = seconds
	add_child(http)
	if http.request(base_url + path, ["Content-Type: application/json"], method, body) != OK:
		http.queue_free()
		return {}
	var res: Array = await http.request_completed
	http.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return {}
	var data: Variant = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	return data if data is Dictionary else {}
