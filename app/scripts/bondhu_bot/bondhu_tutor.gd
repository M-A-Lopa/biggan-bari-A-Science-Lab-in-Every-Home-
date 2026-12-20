extends RefCounted
## One tutoring conversation with Bondhu Bot. Make a new one for every chat, so nothing is
## carried over from the last time. Sits on top of the BondhuBot keyword matcher and remembers
## the current topic, so "উদাহরণ দাও", "ইঙ্গিত দাও" and "বুঝিয়ে দাও" work.
##
## answer() is the one place the chat screen gets answers from: hand-written rules first, then
## the AI service (BondhuAI), then the keyword matcher. reply() is the same without the AI.

const Talk := preload("res://scripts/bondhu_bot/tutor_talk.gd")
const HintEngine := preload("res://scripts/mission/hint_engine.gd")
const Analytics := preload("res://scripts/progress/student_analytics.gd")

const QUESTION_WORDS := [
	"কি", "কী", "কেন", "কেমন", "কীভাবে", "কিভাবে", "কেমনে", "কোন", "কোনটা", "কাকে", "কত",
	"কোথায়", "কখন", "নাকি", "মানে", "ki", "keno", "kivabe", "kake", "koto", "what", "why", "how",
]

var _example := ""
var _hints: Array = []
var _explanation := ""
## True while the bot's last message was a question for the student to think about.
var _waiting_for_student := false
var _last_example_id := ""

## Where the chat was opened: source, chapter_id, activity_id. Helps the AI look in the right place.
var context := {"source": "bot_question", "chapter_id": "", "activity_id": ""}


## The student's earlier mistakes, read once, so this chat's own messages are not "earlier".
var _errors: Array = []
var _detections: Array = []


func _init() -> void:
	_detections = LocalDB.get_ai_detections()
	_errors = Analytics.tag_errors(LocalDB.get_errors(), _detections, ContentLoader.verifications_by_target)


## Like reply(), but asks the AI service what the student means. Falls back to reply() when the
## service cannot be reached or is not sure.
func answer(question: String) -> Dictionary:
	var known := _known_reply(question)
	if not known.is_empty():
		return known
	var found: Dictionary = await BondhuAI.detect(question, context)
	if str(found.get("status", "")) == "confident":
		var out := _from_detection(found)
		if not out.is_empty():
			return out
	return _matched_reply(question)


## Returns {text: String, chips: Array of suggested questions}.
func reply(question: String) -> Dictionary:
	var known := _known_reply(question)
	return known if not known.is_empty() else _matched_reply(question)


## Guards, follow-ups, small talk and hand-written topics: these never need the AI.
func _known_reply(question: String) -> Dictionary:
	var q := _norm(question)
	var words := q.split(" ", false)
	if words.is_empty():
		return _out("তোমার প্রশ্নটা লিখে পাঠাও, আমি শুনছি! 😊")
	if _wants_direct_answer(q, words):
		return _out(HintEngine.REPLY_NO_DIRECT_ANSWER, _follow_ups())

	var follow := _follow_up_reply(q, words.size())
	if not follow.is_empty():
		return follow
	if words.size() <= 4:
		for talk in Talk.SMALL_TALK:
			for w in talk["words"]:
				if _norm(w) in words:
					return _out(talk["reply"], Talk.STARTERS)
	# A sentence the content bank already has is answered from there, not from a general topic.
	var bank: Dictionary = BondhuBot.ask(question)
	var in_bank := str(bank.get("source_type", "")) == "bot_example" and float(bank.get("confidence", 0.0)) >= 0.75
	if not in_bank and (not _waiting_for_student or _is_question(question, words)):
		var topic := _find_topic(q, words.size())
		if not topic.is_empty():
			_remember(topic["example"], [], "")
			return _out(topic["reply"], [Talk.ASK_EXAMPLE] + topic["next"])
	return {}


## Answers by word overlap with the content bank.
func _matched_reply(question: String) -> Dictionary:
	var words := _norm(question).split(" ", false)
	if _waiting_for_student and not _is_question(question, words):
		var check := _explanation
		_remember("", [], "")
		return _out("ভেবে উত্তর দিয়েছ, এটাই আসল কাজ! 👏 এবার এটার সাথে মিলিয়ে দেখো তো:\n\n" + check)

	var ans: Dictionary = BondhuBot.ask(question)
	var source := str(ans.get("source_type", ""))
	match source:
		"bot_example":
			return _from_example(str(ans.get("source_id", "")))
		"concept":
			return _from_concept(str(ans.get("source_id", "")))
		"formula":
			return _from_formula(str(ans.get("source_id", "")))
	_remember("", [], "")
	var titles: Array = []
	for s in ans.get("suggestions", []):
		titles.append(str(s.get("title_bn", "")))
	if titles.is_empty():
		return _out("উমম, এটা আমি এখনও ঠিক জানি না। 🤔 আমি অধ্যায় ১ থেকে ৪ পর্যন্ত পদার্থবিজ্ঞান জানি। একটু ছোট করে, অন্যভাবে লিখে দেখবে?", Talk.STARTERS)
	return _out("প্রশ্নটা আমি ঠিক ধরতে পারিনি। 🤔 তুমি কি নিচের কোনোটার কথা বলছ? না হলে একটু অন্যভাবে লিখে দেখো।", titles)


## Short messages about the current topic. Longer ones name a topic of their own.
func _follow_up_reply(q: String, word_count: int) -> Dictionary:
	if word_count > 3:
		return {}
	if _has_any(q, ["উদাহরণ", "example", "udahoron"]):
		if _example != "":
			return _out("চলো, একটা উদাহরণ দেখি!\n\n" + _example, _follow_ups(true))
		if _explanation != "":
			return _explain()
		return _out("অবশ্যই দেব! 😊 আগে বলো, কোন বিষয়ের উদাহরণ চাও?", Talk.STARTERS)
	if _has_any(q, ["ইঙ্গিত", "hint"]) and not _hints.is_empty():
		_waiting_for_student = true
		return _out("💡 " + str(_hints.pop_front()), _follow_ups())
	if _has_any(q, ["বুঝিয়ে", "বুঝিনি", "বুঝি নি", "বুঝি না", "বুঝলাম না", "পারছি না", "bujhi na", "bujhini"]):
		if _explanation != "":
			return _explain()
		if _example != "":
			return _out("কোনো চিন্তা নেই, অন্যভাবে দেখি! 😊\n\n" + _example, _follow_ups(true))
		return _out("কোনো চিন্তা নেই! 😊 কোন জায়গাটা কঠিন লাগছে, সেটার নাম লিখে দাও।", Talk.STARTERS)
	return {}


func _explain() -> Dictionary:
	var text := "চলো, সহজ করে দেখি!\n\n" + _explanation
	_remember(_example, [], "")
	return _out(text, _follow_ups())


## Authored words for what the AI matched. {} when the rules should answer instead.
func _from_detection(found: Dictionary) -> Dictionary:
	var id := str(found.get("matched_id", ""))
	match str(found.get("matched_kind", "")):
		"example":
			if _waiting_for_student and id == _last_example_id:
				return {}  # same idea again: show the explanation to compare with
			return _from_example(id)
		"concept":
			return _from_concept(id)
		"belief":
			var m: Dictionary = ContentLoader.misconceptions_by_id.get(id, {})
			_remember("", [], str(m.get("correct_understanding_bn", "")))
			_waiting_for_student = true
			var known := _reminder(id)
			if known != "":
				return _out(known + "\n\n" + _sharp_hint(id, str(m.get("hint_bn", ""))), _follow_ups())
			return _out("অনেকেই এভাবে ভাবে! 😊 একটু ভেবে দেখো তো:\n\n" + str(m.get("hint_bn", "")), _follow_ups())
		"correct":
			# Never praise here: the AI can mistake a wrong statement for the right one.
			var m: Dictionary = ContentLoader.misconceptions_by_id.get(id, {})
			_remember("", [], "")
			return _out("চলো, এটার সাথে মিলিয়ে দেখি! 😊\n\n" + str(m.get("correct_understanding_bn", "")), Talk.STARTERS)
	return {}


func _from_example(id: String) -> Dictionary:
	var ex: Dictionary = BondhuBot.get_example_by_id(id)
	_last_example_id = id
	_remember("", ex.get("hints_bn", []), str(ex.get("explanation_bn", "")))
	_waiting_for_student = _explanation != ""
	var mid := str(ex.get("misconception_id", ""))
	var known := _reminder(mid)
	if known == "":
		return _out(str(ex.get("expected_response_bn", "")), _follow_ups())
	# Seen before: answer, then go straight to the sharper hint instead of the first easy one.
	_hints.pop_front()
	return _out("%s\n\n%s\n\n💡 %s" % [known, str(ex.get("expected_response_bn", "")), _sharp_hint(mid, "")], _follow_ups())


## "You made this mistake before", or "" when this student has not.
func _reminder(mid: String) -> String:
	var now := str(context.get("activity_id", ""))
	var past := Analytics.past_mistake(mid, now, _errors, _detections)
	return "" if past.is_empty() else Analytics.reminder(mid, past, now, ContentLoader.misconceptions_by_id)


func _sharp_hint(mid: String, otherwise: String) -> String:
	var hints: Array = ContentLoader.ladders_by_id.get(mid, {}).get("hints_bn", [])
	return str(hints[1]) if hints.size() > 1 else otherwise


func _from_concept(id: String) -> Dictionary:
	var c: Dictionary = ContentLoader.concepts_by_id.get(id, {})
	_remember(str(c.get("example_bn", "")), [], str(c.get("explanation_bn", "")))
	var text := "%s নিয়ে বলছি! 😊\n\n%s" % [str(c.get("concept_name_bn", "")), str(c.get("definition_bn", ""))]
	# A mistake this student made on the same concept is worth a warning while they read about it.
	for m in ContentLoader.misconceptions:
		if str(m["concept_id"]) == id and not Analytics.past_mistake(str(m["misconception_id"]), "", _errors, _detections).is_empty():
			text += "\n\n📌 আগে এখানে তোমার একটা ভুল হয়েছিল: “%s”। ঠিকটা হলো: %s" % [str(m["misconception_name_bn"]), str(m["correct_understanding_bn"])]
			break
	var chips := _follow_ups()
	for rid in c.get("related_concept_ids", []):
		var r: Dictionary = ContentLoader.concepts_by_id.get(str(rid), {})
		if not r.is_empty():
			chips.append("%s কী?" % str(r.get("concept_name_bn", "")))
	return _out(text, chips)


func _from_formula(id: String) -> Dictionary:
	var f: Dictionary = ContentLoader.formulas_by_id.get(id, {})
	var expression: String = BanglaUtils.format_formula_latin(str(f.get("expression", "")))
	var lines: Array = ["%s সূত্রটা হলো:\n\n%s\n" % [str(f.get("formula_name_bn", "")), expression]]
	for s in f.get("symbols", []):
		var unit := str(s.get("unit", ""))
		lines.append("%s = %s%s" % [str(s.get("symbol", "")), str(s.get("meaning_bn", "")), " (%s)" % unit if unit != "" else ""])
	_remember("", [], str(f.get("usage_condition_bn", "")))
	return _out("\n".join(lines), _follow_ups())


func _find_topic(q: String, word_count: int) -> Dictionary:
	for t in Talk.TOPICS:
		if int(t["max_words"]) > 0 and word_count > int(t["max_words"]):
			continue
		if _has_any(q, t["not"]):
			continue
		for group in t["any"]:
			if group.all(func(k): return _norm(k) in q):
				return t
	return {}


func _wants_direct_answer(q: String, words: PackedStringArray) -> bool:
	for pat in HintEngine.DIRECT_ANSWER_PATTERNS:
		var p := _norm(pat)
		# Single words must stand alone: "ans" is also inside "transfer".
		if p in words or (" " in p and p in q):
			return true
	return false


func _is_question(raw: String, words: PackedStringArray) -> bool:
	if "?" in raw:
		return true
	for w in QUESTION_WORDS:
		if _norm(w) in words:
			return true
	return false


func _remember(example: String, hints: Array, explanation: String) -> void:
	_example = example
	_hints = hints.duplicate()
	_explanation = explanation
	_waiting_for_student = false


func _follow_ups(example_shown: bool = false) -> Array:
	var chips: Array = []
	if not _hints.is_empty():
		chips.append(Talk.ASK_HINT)
	if _example != "" and not example_shown:
		chips.append(Talk.ASK_EXAMPLE)
	if _explanation != "":
		chips.append(Talk.ASK_EXPLAIN)
	return chips


func _out(text: String, chips: Array = []) -> Dictionary:
	var unique: Array = []
	for c in (chips if not chips.is_empty() else Talk.STARTERS):
		if str(c) != "" and not (c in unique) and unique.size() < 4:
			unique.append(c)
	return {"text": text, "chips": unique}


func _has_any(q: String, keys: Array) -> bool:
	return keys.any(func(k): return _norm(k) in q)


func _norm(s: String) -> String:
	return BondhuBot.normalize_text(s)
