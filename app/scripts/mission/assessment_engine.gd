extends RefCounted

const AnswerChecker := preload("res://scripts/mission/answer_checker.gd")

const DEFAULT_PASS_PCT := 60.0
const AUTO_COUNT := 10
const OPEN_COUNT := 2


static func _tree_node(node_name: String) -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree and ml.root != null:
		return ml.root.get_node_or_null(node_name)
	return null


static func select_question_set(
	chapter_id: String,
	avoid_ids: Array = [],
	auto_limit: int = AUTO_COUNT,
	open_limit: int = OPEN_COUNT
) -> Array:
	var cl := _tree_node("ContentLoader")
	if cl == null:
		return []
	var all_q: Array = cl.get_questions_for_chapter(chapter_id)
	var auto_pool: Array = []
	var open_pool: Array = []
	for q in all_q:
		if str(q.get("grading_mode", "auto")) == "self_assessed":
			open_pool.append(q)
		else:
			auto_pool.append(q)

	var picked_auto := _pick_balanced(auto_pool, avoid_ids, auto_limit)
	var covered_concepts := {}
	for q in picked_auto:
		for cid in q.get("concept_ids", []):
			covered_concepts[str(cid)] = true

	var picked_open := _pick_balanced(open_pool, avoid_ids, open_limit, covered_concepts)
	var combined: Array = []
	combined.append_array(picked_auto)
	combined.append_array(picked_open)
	return combined


static func _pick_balanced(pool: Array, avoid_ids: Array, limit: int, prefer_concepts: Dictionary = {}) -> Array:
	if pool.is_empty() or limit <= 0:
		return []

	var fresh: Array = []
	var stale: Array = []
	for q in pool:
		if str(q.get("question_id", "")) in avoid_ids:
			stale.append(q)
		else:
			fresh.append(q)

	var candidates: Array = []
	candidates.append_array(fresh)
	if candidates.size() < limit:
		candidates.append_array(stale)

	var chosen: Array = []
	var used_ids := {}
	var covered_concepts := {}
	var diff_counts := {"basic": 0, "intermediate": 0, "advanced": 0}

	for diff_target in ["basic", "intermediate", "advanced"]:
		if chosen.size() >= limit:
			break
		var best_idx := -1
		var best_score := -999
		for i in range(candidates.size()):
			var q: Dictionary = candidates[i]
			var qid := str(q.get("question_id", ""))
			if used_ids.has(qid):
				continue
			if str(q.get("difficulty_level", "basic")) != diff_target:
				continue
			var sc := _candidate_score(q, avoid_ids, covered_concepts, prefer_concepts, diff_counts)
			if sc > best_score:
				best_score = sc
				best_idx = i
		if best_idx >= 0:
			var q_sel: Dictionary = candidates[best_idx]
			chosen.append(q_sel)
			used_ids[str(q_sel.get("question_id", ""))] = true
			diff_counts[diff_target] = int(diff_counts.get(diff_target, 0)) + 1
			for cid in q_sel.get("concept_ids", []):
				covered_concepts[str(cid)] = true

	while chosen.size() < limit and chosen.size() < candidates.size():
		var best_idx := -1
		var best_score := -999
		for i in range(candidates.size()):
			var q: Dictionary = candidates[i]
			var qid := str(q.get("question_id", ""))
			if used_ids.has(qid):
				continue
			var sc := _candidate_score(q, avoid_ids, covered_concepts, prefer_concepts, diff_counts)
			if sc > best_score:
				best_score = sc
				best_idx = i
		if best_idx < 0:
			break
		var q_sel: Dictionary = candidates[best_idx]
		chosen.append(q_sel)
		used_ids[str(q_sel.get("question_id", ""))] = true
		var df := str(q_sel.get("difficulty_level", "basic"))
		diff_counts[df] = int(diff_counts.get(df, 0)) + 1
		for cid in q_sel.get("concept_ids", []):
			covered_concepts[str(cid)] = true

	return chosen


static func _candidate_score(
	q: Dictionary,
	avoid_ids: Array,
	covered_concepts: Dictionary,
	prefer_concepts: Dictionary,
	diff_counts: Dictionary
) -> int:
	var sc := 0
	var qid := str(q.get("question_id", ""))
	if not (qid in avoid_ids):
		sc += 50
	for cid in q.get("concept_ids", []):
		var cs := str(cid)
		if not covered_concepts.has(cs):
			sc += 18
		if prefer_concepts.has(cs):
			sc += 6
	var df := str(q.get("difficulty_level", "basic"))
	sc -= int(diff_counts.get(df, 0)) * 4
	if str(q.get("appeared_in_mission", "no")) == "no":
		sc += 5
	return sc


static func grade_assessment(
	chapter_id: String,
	questions: Array,
	responses: Dictionary,
	pass_threshold_pct: float = DEFAULT_PASS_PCT
) -> Dictionary:
	var cl := _tree_node("ContentLoader")
	var auto_total_q := 0
	var auto_correct_q := 0
	var auto_total_marks := 0.0
	var auto_earned_marks := 0.0

	var correct_items: Array = []
	var incorrect_items: Array = []
	var open_items: Array = []
	var related_concepts := {}
	var weak_concepts := {}
	var correct_concepts := {}
	var weak_formulas := {}
	var detected_misconceptions := {}
	var answers_payload: Array = []

	for q in questions:
		var qid := str(q.get("question_id", ""))
		var gmode := str(q.get("grading_mode", "auto"))
		var marks := float(q.get("marks", 1))
		var resp: Dictionary = responses.get(qid, {})
		var raw_in := str(resp.get("raw_input", ""))
		var sel_idx := int(resp.get("selected_idx", -1))
		var unit_str := str(resp.get("unit", ""))

		for cid in q.get("concept_ids", []):
			related_concepts[str(cid)] = true

		if gmode == "self_assessed":
			open_items.append({
				"question": q,
				"question_id": qid,
				"student_answer": raw_in.strip_edges(),
				"model_answer_bn": str(q.get("model_answer_bn", "")),
				"marking_rubric_bn": str(q.get("marking_rubric_bn", "")),
				"explanation_bn": str(q.get("explanation_bn", "")),
				"marks": marks,
				"self_score": -1.0,
			})
			answers_payload.append({
				"question_id": qid,
				"grading_mode": "self_assessed",
				"submitted_answer": raw_in.strip_edges(),
				"is_correct": null,
			})
			continue

		auto_total_q += 1
		auto_total_marks += marks
		var ver: Dictionary = cl.get_verification_for(qid) if cl != null else {}
		var pseudo_challenge := {
			"challenge_id": qid,
			"challenge_type": _map_qtype_to_checker(str(q.get("question_type", "mcq"))),
			"options_bn": q.get("options_bn", []),
			"misconception_ids": q.get("misconception_ids", []),
		}
		var res := AnswerChecker.check_challenge_answer(pseudo_challenge, ver, raw_in, sel_idx, unit_str)
		var ok := bool(res["is_correct"])

		if ok:
			auto_correct_q += 1
			auto_earned_marks += marks
			correct_items.append({
				"question": q,
				"question_id": qid,
				"result": res,
				"marks": marks,
			})
			for cid in q.get("concept_ids", []):
				correct_concepts[str(cid)] = true
		else:
			incorrect_items.append({
				"question": q,
				"question_id": qid,
				"result": res,
				"marks": marks,
				"solution_steps": ver.get("solution_steps", []),
			})
			for cid in q.get("concept_ids", []):
				weak_concepts[str(cid)] = true
			for fid in q.get("formula_ids", []):
				weak_formulas[str(fid)] = true
			var mis_id := str(res.get("misconception_id", ""))
			if mis_id != "":
				detected_misconceptions[mis_id] = true
			else:
				for qm in q.get("misconception_ids", []):
					if str(qm) != "":
						detected_misconceptions[str(qm)] = true

		answers_payload.append({
			"question_id": qid,
			"grading_mode": "auto",
			"submitted_answer": str(res.get("submitted_answer", "")),
			"is_correct": ok,
			"error_category": str(res.get("error_category", "")),
			"misconception_id": str(res.get("misconception_id", "")),
		})

	var score_pct := (auto_earned_marks / auto_total_marks * 100.0) if auto_total_marks > 0.0 else 0.0
	var passed := score_pct >= pass_threshold_pct

	var rawr_concepts: Array = []
	for cid in correct_concepts.keys():
		if weak_concepts.has(cid):
			rawr_concepts.append(cid)
	var right_answer_wrong_reason := rawr_concepts.size() > 0

	var practice_suggestions: Array[String] = []
	if cl != null:
		for cid in weak_concepts.keys():
			var c_obj: Dictionary = cl.concepts_by_id.get(str(cid), {})
			if not c_obj.is_empty():
				practice_suggestions.append("ধারণা ঝালাই করো: %s" % str(c_obj.get("concept_name_bn", "")))
		for fid in weak_formulas.keys():
			var f_obj: Dictionary = cl.formulas_by_id.get(str(fid), {})
			if not f_obj.is_empty():
				practice_suggestions.append("সূত্র অনুশীলন: %s (%s)" % [
					str(f_obj.get("formula_name_bn", "")),
					str(f_obj.get("expression", "")),
				])

	return {
		"chapter_id": chapter_id,
		"score_pct": snappedf(score_pct, 0.1),
		"pass_threshold_pct": pass_threshold_pct,
		"passed": passed,
		"auto_total_q": auto_total_q,
		"auto_correct_q": auto_correct_q,
		"auto_total_marks": auto_total_marks,
		"auto_earned_marks": auto_earned_marks,
		"correct_items": correct_items,
		"incorrect_items": incorrect_items,
		"open_items": open_items,
		"related_concept_ids": related_concepts.keys(),
		"weak_concept_ids": weak_concepts.keys(),
		"weak_formula_ids": weak_formulas.keys(),
		"misconception_ids": detected_misconceptions.keys(),
		"suggested_practice": practice_suggestions,
		"right_answer_wrong_reason": right_answer_wrong_reason,
		"right_answer_wrong_reason_concepts": rawr_concepts,
		"answers_payload": answers_payload,
	}


static func _map_qtype_to_checker(qtype: String) -> String:
	if qtype == "numerical":
		return "numerical"
	if qtype == "mcq":
		return "mcq"
	return "conceptual"


static func export_error_notebook_files(
	errors: Array,
	chapter_filter: String = "",
	category_filter: String = "",
	out_dir: String = "user://"
) -> Dictionary:
	var cl := _tree_node("ContentLoader")
	var bu := _tree_node("BanglaUtils")
	var dir_clean := out_dir if out_dir.ends_with("/") else (out_dir + "/")
	var html_path := dir_clean + "bhuler_jhuli_report.html"
	var csv_path := dir_clean + "bhuler_jhuli_report.csv"

	var html_rows := ""
	var csv_lines: Array[String] = ["date,chapter_id,activity_id,concept_id,error_category,misconception,student_answer,accepted_answer,explanation_bn,reviewed"]

	for e in errors:
		var ch_id := str(e.get("chapter_id", ""))
		var act_id := str(e.get("activity_id", ""))
		var cid := str(e.get("concept_id", ""))
		var cname := cid
		if cl != null and cl.concepts_by_id.has(cid):
			cname = str(cl.concepts_by_id[cid].get("concept_name_bn", cid))
		var cat := str(e.get("error_category", ""))
		var mis := str(e.get("misconception", ""))
		var stu_ans := str(e.get("student_answer", ""))
		var acc_ans := str(e.get("accepted_answer", ""))
		var exp_bn := str(e.get("explanation_bn", ""))
		var dt := str(e.get("created_at", ""))
		var rev := "হ্যাঁ" if int(e.get("reviewed", 0)) == 1 else "না"

		html_rows += "<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>\n" % [
			dt.xml_escape(), ch_id.xml_escape(), cname.xml_escape(), cat.xml_escape(), mis.xml_escape(),
			stu_ans.xml_escape(), acc_ans.xml_escape(), exp_bn.xml_escape(), rev.xml_escape()
		]
		csv_lines.append("\"%s\",\"%s\",\"%s\",\"%s\",\"%s\",\"%s\",\"%s\",\"%s\",\"%s\",\"%s\"" % [
			dt.replace("\"", "\"\""),
			ch_id.replace("\"", "\"\""),
			act_id.replace("\"", "\"\""),
			cname.replace("\"", "\"\""),
			cat.replace("\"", "\"\""),
			mis.replace("\"", "\"\""),
			stu_ans.replace("\"", "\"\""),
			acc_ans.replace("\"", "\"\""),
			exp_bn.replace("\"", "\"\""),
			rev,
		])

	var count_bn := str(bu.to_bangla_digits(errors.size())) if bu != null else str(errors.size())
	var html_doc := """<!doctype html>
<html lang="bn">
<head><meta charset="utf-8"><title>ভুলের ঝুলি · বিজ্ঞান বাড়ি</title>
<style>body{font-family:sans-serif;background:#FFFDF5;color:#3B2A1E;padding:18px;}h1{color:#B4441F;}table{width:100%%;border-collapse:collapse;}th,td{border:1px solid #3B2A1E;padding:8px;text-align:left;font-size:13px;}th{background:#F7E7C4;}</style>
</head>
<body>
<h1>ভুলের ঝুলি (অফলাইন প্রতিবেদন)</h1>
<p>মোট ভুল: %s | অধ্যায় ফিল্টার: %s | ধরন ফিল্টার: %s</p>
<table>
<thead><tr><th>তারিখ</th><th>অধ্যায়</th><th>ধারণা</th><th>ভুলের ধরন</th><th>ভুল ধারণা</th><th>আমার উত্তর</th><th>সঠিক উত্তর</th><th>ব্যাখ্যা</th><th>দেখা হয়েছে</th></tr></thead>
<tbody>%s</tbody>
</table>
</body>
</html>""" % [
		count_bn,
		(chapter_filter if chapter_filter != "" else "সব"),
		(category_filter if category_filter != "" else "সব"),
		html_rows,
	]

	var hf := FileAccess.open(html_path, FileAccess.WRITE)
	if hf == null:
		return {"ok": false, "error": "cannot_write_html"}
	hf.store_string(html_doc)
	hf.close()

	var cf := FileAccess.open(csv_path, FileAccess.WRITE)
	if cf == null:
		return {"ok": false, "error": "cannot_write_csv"}
	cf.store_string("\n".join(csv_lines))
	cf.close()

	return {
		"ok": true,
		"html_path": ProjectSettings.globalize_path(html_path),
		"csv_path": ProjectSettings.globalize_path(csv_path),
		"html_user_path": html_path,
		"csv_user_path": csv_path,
		"count": errors.size(),
	}
