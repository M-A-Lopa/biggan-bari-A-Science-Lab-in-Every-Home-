extends Node

const MIN_GOOD_SCORE: float = 0.45
const MIN_CONCEPT_SCORE: float = 0.22
const MAX_SUGGESTIONS: int = 3

const _PUNCT_CHARS: Array = [
	"।", "?", ".", ",", "!", ":", ";", "'", "\"", "(", ")", "[", "]", "{", "}",
	"-", "—", "–", "/", "\\", "*",
]

const _STOPWORDS: Array = [
	"আমি", "তুমি", "সে", "কি", "কী", "কেন", "কেমন", "কোন", "কোনটা", "কোনটি",
	"এটা", "এটি", "এই", "ওই", "সেই", "যে", "যা", "যেই",
	"আর", "ও", "এবং", "কিন্তু", "অথবা", "না", "নয়", "হয়", "হবে", "হবো", "হলো",
	"করে", "করো", "করা", "করি", "করেছি", "করতে",
	"এর", "তার", "আমার", "তোমার", "আমাদের", "তোমাদের",
	"বলে", "বলো", "কাকে",
	"থেকে", "হতে", "দিয়ে", "নিয়ে", "কাছে", "ভিতর", "উপর", "নিচে",
	"a", "an", "the", "is", "are", "was", "were", "and", "or", "but",
	"what", "why", "how", "when", "where", "which", "who",
	"i", "you", "me", "my", "your",
]

const _ENDINGS: Array = ["", "র", "ের", "এর", "কে", "টা", "টি", "ও"]

var _stop_lookup: Dictionary = {}


func ask(query_raw: String) -> Dictionary:
	var q := String(query_raw).strip_edges()
	if q == "":
		return _no_match_result("")

	var q_tokens := _tokenize(_normalize(q))
	if q_tokens.is_empty():
		return _no_match_result(q)

	var bot_match := _match_bot_examples(q, q_tokens)
	if not bot_match.is_empty() and float(bot_match.get("score", 0.0)) >= MIN_GOOD_SCORE:
		return _render_bot_match(bot_match, q)

	var concept_match := _match_concept(q, q_tokens)
	if not concept_match.is_empty() and float(concept_match.get("score", 0.0)) >= MIN_CONCEPT_SCORE:
		return _render_concept_match(concept_match, q)

	var formula_match := _match_formula(q, q_tokens)
	if not formula_match.is_empty() and float(formula_match.get("score", 0.0)) >= MIN_CONCEPT_SCORE:
		return _render_formula_match(formula_match, q)

	return _render_suggestions(q, q_tokens, bot_match, concept_match)


func _match_bot_examples(q_norm: String, q_tokens: Array) -> Dictionary:
	var best_score: float = 0.0
	var best: Dictionary = {}
	for b in ContentLoader.bot_examples:
		if not (b is Dictionary):
			continue
		var input_bn := str(b.get("student_input_bn", ""))
		var input_bg := str(b.get("student_input_banglish", ""))
		var score: float = 0.0
		if _normalize(input_bn) == q_norm.to_lower() or _normalize(input_bg) == q_norm.to_lower():
			score = 1.0
		else:
			var s_bn := _jaccard(q_tokens, _tokenize(_normalize(input_bn)))
			var s_bg := _jaccard(q_tokens, _tokenize(_normalize(input_bg)))
			score = max(s_bn, s_bg)
		if score > best_score:
			best_score = score
			best = {"example": b, "score": score}
	return best


func _match_concept(q_norm: String, q_tokens: Array) -> Dictionary:
	var best_score: float = 0.0
	var best: Dictionary = {}
	var q_words := _normalize(q_norm)
	for c in ContentLoader.concepts:
		if not (c is Dictionary):
			continue
		var name_bn := str(c.get("concept_name_bn", ""))
		var name_en := str(c.get("concept_name_en", ""))
		var def_bn := str(c.get("definition_bn", ""))
		var score: float = 0.0
		var name_tokens: Array = _tokenize(_normalize(name_bn))
		var name_tokens_en: Array = _tokenize(_normalize(name_en))
		if _has_phrase(q_words, _normalize(name_bn)):
			# The longest name wins: "গড় দ্রুতি ও গড় বেগ" over "বেগ".
			score = max(score, 0.9 + minf(name_bn.length(), 50.0) * 0.001)
		if name_en != "" and q_norm.to_lower().find(name_en.to_lower()) != -1 and name_en.length() > 2:
			score = max(score, 0.85)
		score = max(score, _jaccard(q_tokens, name_tokens) * 0.95)
		score = max(score, _jaccard(q_tokens, name_tokens_en) * 0.85)
		var def_tokens: Array = _tokenize(_normalize(def_bn))
		score = max(score, _jaccard(q_tokens, def_tokens) * 0.5)
		if score > best_score:
			best_score = score
			best = {"concept": c, "score": score}
	return best


func _match_formula(q_norm: String, q_tokens: Array) -> Dictionary:
	var best_score: float = 0.0
	var best: Dictionary = {}
	for f in ContentLoader.formulas:
		if not (f is Dictionary):
			continue
		var name_bn := str(f.get("formula_name_bn", f.get("name_bn", "")))
		var expr := str(f.get("expression", ""))
		var score: float = 0.0
		if name_bn != "":
			score = _jaccard(q_tokens, _tokenize(_normalize(name_bn)))
		if expr != "" and q_norm.find(expr) != -1:
			score = max(score, 0.7)
		if score > best_score:
			best_score = score
			best = {"formula": f, "score": score}
	return best


func _render_bot_match(match_info: Dictionary, query: String) -> Dictionary:
	var ex: Dictionary = match_info["example"]
	var out := {
		"ok": true,
		"source_type": "bot_example",
		"source_id": str(ex.get("example_id", "")),
		"confidence": float(match_info["score"]),
		"query": query,
		"answer_bn": str(ex.get("expected_response_bn", "")),
		"hints_bn": ex.get("hints_bn", []),
		"intent": str(ex.get("intent", "")),
		"chapter_id": str(ex.get("chapter_id", "")),
		"related_concepts": _concepts_by_ids(ex.get("concept_ids", [])),
		"related_formulas": _formulas_by_ids(ex.get("formula_ids", [])),
		"related_misconceptions": _misconceptions_by_ids([ex.get("misconception_id", "")]),
	}
	return out


func _render_concept_match(match_info: Dictionary, query: String) -> Dictionary:
	var c: Dictionary = match_info["concept"]
	var parts: Array = []
	var def_bn := str(c.get("definition_bn", "")).strip_edges()
	var exp_bn := str(c.get("explanation_bn", "")).strip_edges()
	var ex_bn := str(c.get("example_bn", "")).strip_edges()
	if def_bn != "":
		parts.append(def_bn)
	if exp_bn != "":
		parts.append("\n\n" + exp_bn)
	if ex_bn != "":
		parts.append("\n\nউদাহরণ: " + ex_bn)
	var answer: String = "%s হলো — %s" % [str(c.get("concept_name_bn", "")), "\n".join(parts)] if parts.size() > 0 else str(c.get("concept_name_bn", ""))
	return {
		"ok": true,
		"source_type": "concept",
		"source_id": str(c.get("concept_id", "")),
		"confidence": float(match_info["score"]),
		"query": query,
		"answer_bn": answer,
		"hints_bn": [],
		"intent": "concept_explanation",
		"chapter_id": str(c.get("chapter_id", "")),
		"related_concepts": _concepts_by_ids(c.get("related_concept_ids", [])),
		"related_formulas": _formulas_by_ids(c.get("related_formula_ids", [])),
		"related_misconceptions": _misconceptions_by_ids(c.get("misconception_ids", [])),
	}


func _render_formula_match(match_info: Dictionary, query: String) -> Dictionary:
	var f: Dictionary = match_info["formula"]
	var name := str(f.get("formula_name_bn", f.get("name_bn", "")))
	var expr := str(f.get("expression", ""))
	var desc := str(f.get("description_bn", ""))
	var answer: String = "%s: %s" % [name, expr] if name != "" or expr != "" else desc
	if desc != "" and desc != answer:
		answer += "\n" + desc
	return {
		"ok": true,
		"source_type": "formula",
		"source_id": str(f.get("formula_id", "")),
		"confidence": float(match_info["score"]),
		"query": query,
		"answer_bn": answer,
		"hints_bn": [],
		"intent": "formula_lookup",
		"chapter_id": str(f.get("chapter_id", "")),
		"related_concepts": [],
		"related_formulas": [],
		"related_misconceptions": [],
	}


func _render_suggestions(query: String, q_tokens: Array, bot_match: Dictionary, concept_match: Dictionary) -> Dictionary:
	var suggestions: Array = []
	if not concept_match.is_empty():
		var c: Dictionary = concept_match["concept"]
		suggestions.append({
			"kind": "concept",
			"id": str(c.get("concept_id", "")),
			"title_bn": str(c.get("concept_name_bn", "")),
		})
	for b in _top_bot_examples(q_tokens, MAX_SUGGESTIONS):
		suggestions.append({
			"kind": "bot_example",
			"id": str(b.get("example_id", "")),
			"title_bn": str(b.get("student_input_bn", "")),
		})
	for c in _top_concepts(q_tokens, MAX_SUGGESTIONS):
		if suggestions.any(func(s): return s.get("kind") == "concept" and s.get("id") == str(c.get("concept_id", ""))):
			continue
		suggestions.append({
			"kind": "concept",
			"id": str(c.get("concept_id", "")),
			"title_bn": str(c.get("concept_name_bn", "")),
		})
	return {
		"ok": false,
		"source_type": "suggestions" if suggestions.size() > 0 else "no_match",
		"source_id": "",
		"confidence": 0.0,
		"query": query,
		"answer_bn": "তোমার প্রশ্নটা ঠিক বুঝতে পারলাম না। নিচের যেকোনো একটা বিষয়ে প্রশ্ন করে দেখো, নয়তো প্রশ্নটা অন্যভাবে লিখে দেখো।" if suggestions.size() > 0 else "তোমার প্রশ্নটা বুঝতে পারলাম না। আরও সহজ করে, ছোট বাক্যে লেখো।",
		"hints_bn": [],
		"intent": "no_match",
		"suggestions": suggestions,
		"related_concepts": [],
		"related_formulas": [],
		"related_misconceptions": [],
	}


func _no_match_result(query: String) -> Dictionary:
	return _render_suggestions(query, [], {}, {})


func _top_bot_examples(q_tokens: Array, k: int) -> Array:
	var scored: Array = []
	for b in ContentLoader.bot_examples:
		if not (b is Dictionary):
			continue
		var s_bn: float = _jaccard(q_tokens, _tokenize(_normalize(str(b.get("student_input_bn", "")))))
		var s_bg: float = _jaccard(q_tokens, _tokenize(_normalize(str(b.get("student_input_banglish", "")))))
		var s: float = max(s_bn, s_bg)
		if s > 0.0:
			scored.append({"item": b, "score": s})
	scored.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	var out: Array = []
	for i in range(min(k, scored.size())):
		out.append(scored[i]["item"])
	return out


func _top_concepts(q_tokens: Array, k: int) -> Array:
	var scored: Array = []
	for c in ContentLoader.concepts:
		if not (c is Dictionary):
			continue
		var s: float = _jaccard(q_tokens, _tokenize(_normalize(str(c.get("concept_name_bn", "")))))
		var s_def: float = _jaccard(q_tokens, _tokenize(_normalize(str(c.get("definition_bn", ""))))) * 0.6
		var top: float = max(s, s_def)
		if top > 0.0:
			scored.append({"item": c, "score": top})
	scored.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	var out: Array = []
	for i in range(min(k, scored.size())):
		out.append(scored[i]["item"])
	return out


func get_example_by_id(example_id: String) -> Dictionary:
	for b in ContentLoader.bot_examples:
		if b is Dictionary and str(b.get("example_id", "")) == example_id:
			return b
	return {}


func _concepts_by_ids(ids: Variant) -> Array:
	var out: Array = []
	if not (ids is Array):
		return out
	for i in ids:
		var s: String = str(i)
		if s == "":
			continue
		var c: Dictionary = ContentLoader.concepts_by_id.get(s, {})
		if not c.is_empty():
			out.append({"concept_id": s, "title_bn": str(c.get("concept_name_bn", s))})
	return out


func _formulas_by_ids(ids: Variant) -> Array:
	var out: Array = []
	if not (ids is Array):
		return out
	for i in ids:
		var s: String = str(i)
		if s == "":
			continue
		var f: Dictionary = ContentLoader.formulas_by_id.get(s, {})
		if not f.is_empty():
			out.append({
				"formula_id": s,
				"title_bn": str(f.get("formula_name_bn", f.get("name_bn", s))),
				"expression": str(f.get("expression", "")),
			})
	return out


func _misconceptions_by_ids(ids: Variant) -> Array:
	var out: Array = []
	if not (ids is Array):
		return out
	for i in ids:
		var s: String = str(i)
		if s == "":
			continue
		var m: Dictionary = ContentLoader.misconceptions_by_id.get(s, {})
		if not m.is_empty():
			out.append({
				"misconception_id": s,
				"wrong_bn": str(m.get("misconception_bn", m.get("wrong_belief_bn", ""))),
				"correct_bn": str(m.get("correct_bn", m.get("correct_concept_bn", ""))),
			})
	return out


## True when the phrase stands as whole words in the text, with or without a common Bangla
## ending. A plain find() matched বল (force) inside "কাকে বলে" and "বলতে কী বোঝায়".
func _has_phrase(text: String, phrase: String) -> bool:
	if phrase == "":
		return false
	for ending in _ENDINGS:
		if (" " + phrase + ending + " ") in (" " + text + " "):
			return true
	return false


func normalize_text(s: String) -> String:
	return _normalize(s)


## Share of words two sentences have in common, 0 to 1.
func word_overlap(a: String, b: String) -> float:
	return _jaccard(_tokenize(_normalize(a)), _tokenize(_normalize(b)))


func _normalize(s: String) -> String:
	var out := s.strip_edges().to_lower()
	# Keyboards type ড়, ঢ় and য় in two ways; keep one.
	out = out.replace("\u09DC", "\u09A1\u09BC").replace("\u09DD", "\u09A2\u09BC").replace("\u09DF", "\u09AF\u09BC")
	for ch in _PUNCT_CHARS:
		out = out.replace(ch, " ")
	while "  " in out:
		out = out.replace("  ", " ")
	return out.strip_edges()


func _tokenize(s: String) -> Array:
	if s == "":
		return []
	if _stop_lookup.is_empty():
		for w in _STOPWORDS:
			_stop_lookup[_normalize(w)] = true
	var raw: PackedStringArray = s.split(" ", false)
	var out: Array = []
	for t in raw:
		var tok := String(t).strip_edges()
		if tok == "" or _stop_lookup.has(tok):
			continue
		if tok.length() < 2 and tok.is_valid_int() == false:
			continue
		out.append(tok)
	return out


func _jaccard(a: Array, b: Array) -> float:
	if a.is_empty() or b.is_empty():
		return 0.0
	var sa: Dictionary = {}
	for x in a:
		sa[x] = true
	var sb: Dictionary = {}
	for x in b:
		sb[x] = true
	var inter: int = 0
	for k in sa.keys():
		if sb.has(k):
			inter += 1
	var uni: int = sa.size() + sb.size() - inter
	if uni <= 0:
		return 0.0
	return float(inter) / float(uni)
