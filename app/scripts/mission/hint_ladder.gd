extends RefCounted
## Hints for one mission question, chosen by what this student got wrong. Make one per question.
##   attempt 1 and 2: the student's own mistake first, then their misconception (hint_ladders.json)
##   attempt 3:       the question's own third hint
## The misconception comes from a known wrong answer, else from the "কেন?" reason. With neither,
## the question's general hints are used: nothing is guessed.
## A misconception seen before in another question brings a reminder and starts at its sharper hint.

const Analytics := preload("res://scripts/progress/student_analytics.gd")
const LAST := 3

var misconception := ""

var _challenge: Dictionary
var _own := ""
var _from_answer := false
var _shown: Array[String] = []
var _reminded := false
var _errors: Array = []
var _detections: Array = []


func _init(challenge: Dictionary) -> void:
	_challenge = challenge
	_detections = LocalDB.get_ai_detections()
	_errors = Analytics.tag_errors(LocalDB.get_errors(), _detections, ContentLoader.verifications_by_target)


## common_wrong: AnswerChecker's "common_wrong", the known wrong answer that matched, or "".
func after_wrong(common_wrong: String, attempt: int) -> String:
	var id := str(_challenge.get("challenge_id", ""))
	_own = _hint(id + "_" + common_wrong, 0) if common_wrong != "" else ""
	for cw in ContentLoader.get_verification_for(id).get("common_wrong", []):
		if common_wrong != "" and str(cw.get("value", "")) == common_wrong and str(cw.get("misconception_id", "")) != "":
			misconception = str(cw["misconception_id"])
			_from_answer = true
	return next(attempt)


## The misconception in the student's reason. Returns a better hint for this attempt, or "" to keep the one shown.
func after_reason(found: String, attempt: int) -> String:
	if found == "" or _from_answer or found == misconception:
		return ""
	misconception = found
	return next(attempt) if attempt < LAST and _hint(found, 0) != "" else ""


func next(attempt: int) -> String:
	if attempt >= LAST:
		return str(_challenge.get("hint_3_bn", ""))
	var past := Analytics.past_mistake(misconception, str(_challenge.get("challenge_id", "")), _errors, _detections)
	var soft := _hint(misconception, 0)
	var sharp := _hint(misconception, 1)
	var pool := [sharp, _own, soft] if not past.is_empty() else [_own, soft, sharp]
	if _own == "" and soft == "":
		pool.append(str(_challenge.get("hint_1_bn", "")))
	pool.append(str(_challenge.get("hint_2_bn", "")))
	var hint := str(_challenge.get("hint_2_bn", ""))
	for h in pool:
		if h != "" and h not in _shown:
			hint = h
			break
	_shown.append(hint)
	if past.is_empty() or _reminded:
		return hint
	_reminded = true
	return Analytics.reminder(misconception, past, str(_challenge.get("challenge_id", "")), ContentLoader.misconceptions_by_id) + "\n" + hint


func _hint(ladder_id: String, step: int) -> String:
	var hints: Array = ContentLoader.ladders_by_id.get(ladder_id, {}).get("hints_bn", [])
	return str(hints[step]) if step < hints.size() else ""
