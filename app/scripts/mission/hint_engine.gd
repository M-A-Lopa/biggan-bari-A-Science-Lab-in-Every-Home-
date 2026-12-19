extends RefCounted

const ERROR_TITLE_BN := {
	"incorrect_formula_selection": "ভুল সূত্র নির্বাচন",
	"incorrect_unit_conversion": "একক রূপান্তরে ভুল",
	"calculation_error": "হিসাবের ভুল",
	"incorrect_substitution": "মান বসানোয় ভুল",
	"conceptual_misunderstanding": "ধারণাগত ভুল",
	"incorrect_question_interpretation": "প্রশ্ন বুঝতে ভুল",
	"curiosity": "ধারণা অনুসন্ধান",
}

const DIRECT_ANSWER_PATTERNS := [
	"উত্তর বল", "উত্তর কী", "উত্তর কি", "সঠিক উত্তর", "সমাধান দাও",
	"answer", "ans", "uttor", "solution dao", "koto hobe", "কি হবে উত্তর",
]

const REPLY_NO_DIRECT_ANSWER := "দুঃখিত বন্ধু! 😊 এখনই মিশন বা পরীক্ষার উত্তর বলে দিতে পারব না। আগে নিজে একটু চেষ্টা করে দেখো। কোথাও বুঝতে সমস্যা হলে আমি তোমাকে ধাপে ধাপে ইঙ্গিত দিয়ে সাহায্য করব! 💙"
const REPLY_OFFLINE_CONCEPT := "ইশ! ইন্টারনেট নেই তো! 😅 তাই এখন উত্তর দিতে পারছি না। নেট এলে আবার জিজ্ঞেস করো, কেমন?"


static func _tree_node(node_name: String) -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree and ml.root != null:
		return ml.root.get_node_or_null(node_name)
	return null


static func error_label_bn(error_category: String) -> String:
	return ERROR_TITLE_BN.get(error_category, "পুনরায় চেষ্টা করো")


static func get_progressive_hints(challenge: Dictionary, error_category: String, misconception_id: String = "") -> Array[String]:
	var cl := _tree_node("ContentLoader")
	var ch_id := str(challenge.get("challenge_id", ""))
	var scene_id := str(challenge.get("scene_id", ""))
	var chapter_id := ch_id.substr(0, 8) if ch_id.length() >= 8 else scene_id.substr(0, 8)

	if cl != null and misconception_id != "" and error_category != "":
		for b in cl.bot_by_chapter.get(chapter_id, []):
			if str(b.get("misconception_id", "")) == misconception_id and str(b.get("category", "")) == error_category:
				var b_hints: Array = b.get("hints_bn", [])
				if b_hints.size() == 3:
					return [str(b_hints[0]), str(b_hints[1]), str(b_hints[2])]

	if cl != null:
		var base_hints: Array[String] = cl.get_hints_for_challenge(ch_id)
		if base_hints.size() == 3:
			return base_hints

	return [
		str(challenge.get("hint_1_bn", "প্রশ্নে কী দেওয়া আছে এবং কী বের করতে হবে তা আলাদা করে দেখো।")),
		str(challenge.get("hint_2_bn", "সংশ্লিষ্ট সূত্র ও এককগুলো মিলিয়ে নাও।")),
		str(challenge.get("hint_3_bn", "একক ঠিক রেখে মানগুলো সূত্রে বসাও।")),
	]


static func get_concept_and_solution(challenge: Dictionary, verification: Dictionary) -> Dictionary:
	var cl := _tree_node("ContentLoader")
	var bu := _tree_node("BanglaUtils")
	var concepts_out: Array = []
	if cl != null:
		for cid in challenge.get("concept_ids", []):
			var c: Dictionary = cl.concepts_by_id.get(str(cid), {})
			if not c.is_empty():
				concepts_out.append({
					"name_bn": str(c.get("concept_name_bn", "")),
					"definition_bn": str(c.get("definition_bn", "")),
					"explanation_bn": str(c.get("explanation_bn", "")),
				})

	var formulas_out: Array = []
	if cl != null:
		for fid in challenge.get("formula_ids", []):
			var f: Dictionary = cl.formulas_by_id.get(str(fid), {})
			if not f.is_empty():
				var expr := str(f.get("expression", ""))
				formulas_out.append({
					"name_bn": str(f.get("formula_name_bn", "")),
					"expression": bu.format_formula_latin(expr) if bu != null else expr,
					"result_unit": str(f.get("result_unit", "")),
				})

	var steps_out: Array[String] = []
	for st in verification.get("solution_steps", []):
		steps_out.append(str(st))

	return {
		"concepts": concepts_out,
		"formulas": formulas_out,
		"solution_steps": steps_out,
	}


static func handle_student_bot_query(query_text: String, challenge: Dictionary, is_online: bool) -> Dictionary:
	var cl := _tree_node("ContentLoader")
	var q := query_text.strip_edges().to_lower()
	if q == "":
		return {"ok": false, "reply_bn": "তোমার প্রশ্নটি লিখে পাঠাও, অথবা নিচের ধারণা কার্ড দেখো।", "show_local_concepts": true}

	for pat in DIRECT_ANSWER_PATTERNS:
		if pat in q:
			return {"ok": true, "reply_bn": REPLY_NO_DIRECT_ANSWER, "show_local_concepts": false}

	if not is_online:
		return {"ok": true, "reply_bn": REPLY_OFFLINE_CONCEPT, "show_local_concepts": true}

	var ch_id := str(challenge.get("challenge_id", ""))
	var chapter_id := ch_id.substr(0, 8) if ch_id.length() >= 8 else ""
	var cids: Array = challenge.get("concept_ids", [])
	if cl != null:
		for b in cl.bot_by_chapter.get(chapter_id, []):
			for bcid in b.get("concept_ids", []):
				if bcid in cids and str(b.get("explanation_bn", "")) != "":
					return {"ok": true, "reply_bn": str(b.get("explanation_bn", "")), "show_local_concepts": true}

	return {
		"ok": true,
		"reply_bn": "নিচের মূল ধারণাগুলো পড়লে এই প্রশ্নের নিয়ম বুঝতে পারবে।",
		"show_local_concepts": true,
	}
