extends RefCounted
## Turns what the AI found in a student's "কেন?" reason into Bondhu Bot's words. Feedback comes
## from why_reasoning.json and the misconception registry; only the short frames are written here.

const THANKS_OFFLINE := "কারণটা লিখেছ, দারুণ অভ্যাস! 👏 এখন সার্ভারের সাথে যোগাযোগ নেই, তাই কারণটা যাচাই করতে পারছি না। নিয়মটার সাথে নিজেই একবার মিলিয়ে দেখো।"
const NOT_UNDERSTOOD := "তোমার কারণটা আমি ঠিক ধরতে পারিনি। 🤔 কোন নিয়মটা ভেবেছিলে, আরেকটু খুলে লিখবে?"
const RIGHT_BUT := "উত্তর মিলেছে! তবে কারণটা আরেকবার ভাবো। "
const WRONG_WHY := "তোমার কারণটা থেকেই বোঝা যাচ্ছে কোথায় আটকেছে। "
const GOOD_THINKING := "তোমার ভাবনাটা ঠিক পথে আছে! 👍 এবার উত্তরটা আরেকবার মিলিয়ে দেখো।"
const LOOK_AGAIN := "প্রশ্নে কী দেওয়া আছে আর কী চাওয়া হয়েছে, দুটো আবার মিলিয়ে দেখো।"
## Offline, a reason must be close to an authored one, word for word, to be judged.
const OFFLINE_MATCH := 0.5
## After a wrong answer, "your thinking is right" needs nearly the same words.
const OFFLINE_RIGHT_THINKING := 0.8
## Word overlap puts "add them" next to "multiply them", so the sums must agree too.
const SUMS := ["গুণ", "ভাগ", "যোগ", "বিয়োগ", "gun", "vag", "jog", "biyog"]


## Returns {text, label, misconception_id}. label: sound, flawed, vague or "" (not judged).
static func check(reason: String, challenge_id: String, chapter_id: String, answer_correct: bool) -> Dictionary:
	var context := {"source": "why_box", "chapter_id": chapter_id, "activity_id": challenge_id, "answer_correct": answer_correct}
	var found: Dictionary = await BondhuAI.detect(reason, context)
	if found.is_empty():
		found = _offline_match(reason, challenge_id, answer_correct)
		if found.is_empty():
			return {"text": THANKS_OFFLINE, "label": "", "misconception_id": ""}
		LocalDB.record_ai_detection(reason, context, found)
	return {"text": words_for(found, answer_correct), "label": str(found.get("reasoning_label", "")), "misconception_id": str(found.get("misconception_id", ""))}


static func words_for(found: Dictionary, answer_correct: bool) -> String:
	var label := str(found.get("reasoning_label", ""))
	if str(found.get("status", "")) != "confident" or label == "":
		return NOT_UNDERSTOOD
	var authored := str(ContentLoader.why_by_id.get(str(found.get("reasoning_id", "")), {}).get("feedback_bn", ""))
	if authored != "" and bool(found.get("feedback_fits", false)):
		return authored
	if label == "vague":
		return NOT_UNDERSTOOD
	if label == "sound":
		return "হ্যাঁ, তোমার যুক্তিটা ঠিক আছে! 👏" if answer_correct else GOOD_THINKING
	var hint := str(ContentLoader.misconceptions_by_id.get(str(found.get("misconception_id", "")), {}).get("hint_bn", ""))
	return (RIGHT_BUT if answer_correct else WRONG_WHY) + (hint if hint != "" else LOOK_AGAIN)


static func _same_sums(reason: String, authored: String) -> bool:
	var said := SUMS.filter(func(s): return s in reason.to_lower())
	return said.is_empty() or said.all(func(s): return s in authored.to_lower())


static func _offline_match(reason: String, challenge_id: String, answer_correct: bool) -> Dictionary:
	var best: Dictionary = {}
	var best_score := OFFLINE_MATCH
	for w in ContentLoader.why_by_challenge.get(challenge_id, []):
		var score: float = maxf(BondhuBot.word_overlap(reason, str(w["reasoning_bn"])), BondhuBot.word_overlap(reason, str(w["reasoning_banglish"])))
		if str(w["reasoning_label"]) == "sound" and not answer_correct and score < OFFLINE_RIGHT_THINKING:
			continue
		if score >= best_score and _same_sums(reason, str(w["reasoning_bn"]) + " " + str(w["reasoning_banglish"])):
			best_score = score
			best = w
	if best.is_empty():
		return {}
	return {
		"status": "confident",
		"reasoning_label": best["reasoning_label"],
		"reasoning_id": best["reasoning_id"],
		"feedback_fits": bool(best["answer_correct"]) == answer_correct,
		"misconception_id": best["misconception_id"],
		"error_category": best["error_category"],
		"concept_ids": best["concept_ids"],
		"confidence": best_score,
		"model_version": "offline-keyword",
	}
