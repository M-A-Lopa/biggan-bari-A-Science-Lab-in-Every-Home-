extends Node
## Loads all validated generated JSON content files from res://data/ once at startup
## and provides indexed O(1) lookups for missions, challenges, Folafol Jachai,
## formulas, concepts, misconceptions, virtual labs, and Bondhu Bot.

signal content_loaded(summary: Dictionary)

const DATA_DIR := "res://data/"
## Chapters whose missions are not made yet: পারলে ঠেকাও says they will come later.
const COMING_LATER := ["PHY_CH03", "PHY_CH04"]
## Virtual Lab experiments shown as "শীঘ্রই আসছে". Their old form pages stay in lab_screen.gd
## but cannot be opened; take an id out of this list when its experiment is ready.
const LABS_COMING_LATER := ["PHY_CH02_L01", "PHY_CH02_L02", "PHY_CH02_L03", "PHY_CH04_L01"]
## The textbook measures a matchbox here, but the lab screen uses a metal cylinder.
## Teachers assign the lab with this text; the dataset keeps the textbook's own words.
const LAB_ASSIGN_TEXT := {"PHY_CH01_L01": {
	"experiment_title_bn": "স্লাইড ক্যালিপার্স দিয়ে সিলিন্ডারের দৈর্ঘ্য ও ব্যাস মেপে আয়তন নির্ণয়",
	"objective_bn": "স্লাইড ক্যালিপার্স দিয়ে একটি ধাতব সিলিন্ডারের দৈর্ঘ্য ও ব্যাস মেপে তার আয়তন বের করা।",
}}

var is_loaded: bool = false
var manifest: Dictionary = {}
var chapters_meta: Array = []

var scenes: Array = []
var challenges: Array = []
var questions: Array = []
var verifications: Array = []
var formulas: Array = []
var concepts: Array = []
var misconceptions: Array = []
var labs: Array = []
var lab_parameters: Array = []
var bot_examples: Array = []
var why_reasons: Array = []
var hint_ladders: Array = []
var reference_tables: Array = []
var textbook_errata: Array = []
var textbook_inventory: Array = []

# Primary key indexes
var chapters_by_id: Dictionary = {}
var scenes_by_id: Dictionary = {}
var challenges_by_id: Dictionary = {}
var questions_by_id: Dictionary = {}
var verifications_by_id: Dictionary = {}
var verifications_by_target: Dictionary = {}
var formulas_by_id: Dictionary = {}
var concepts_by_id: Dictionary = {}
var misconceptions_by_id: Dictionary = {}
var labs_by_id: Dictionary = {}
var ladders_by_id: Dictionary = {}

# Grouped indexes
var scenes_by_chapter: Dictionary = {}
var challenges_by_scene: Dictionary = {}
var questions_by_chapter: Dictionary = {}
var formulas_by_chapter: Dictionary = {}
var concepts_by_chapter: Dictionary = {}
var misconceptions_by_chapter: Dictionary = {}
var lab_params_by_experiment: Dictionary = {}
var bot_by_chapter: Dictionary = {}
var why_by_id: Dictionary = {}
var why_by_challenge: Dictionary = {}


func _ready() -> void:
	load_all()


func _resolve_data_dir() -> String:
	if FileAccess.file_exists(DATA_DIR + "manifest.json"):
		return DATA_DIR
	var fallback := ProjectSettings.globalize_path("res://").path_join("../dataset/physics").simplify_path() + "/"
	if FileAccess.file_exists(fallback + "manifest.json"):
		return fallback
	return DATA_DIR


func load_all() -> Dictionary:
	var base := _resolve_data_dir()
	manifest = _read_json_dict(base + "manifest.json")
	chapters_meta = _read_json_array(base + "chapters_meta.json")
	scenes = _read_json_array(base + "mission_scenes.json")
	challenges = _read_json_array(base + "mission_challenges.json")
	questions = _read_json_array(base + "folafol_jachai.json")
	verifications = _read_json_array(base + "answer_verification.json")
	formulas = _read_json_array(base + "formula_registry.json")
	concepts = _read_json_array(base + "concept_registry.json")
	misconceptions = _read_json_array(base + "misconception_registry.json")
	labs = _read_json_array(base + "virtual_lab_experiments.json")
	lab_parameters = _read_json_array(base + "virtual_lab_parameters.json")
	bot_examples = _read_json_array(base + "bondhu_bot.json")
	why_reasons = _read_json_array(base + "why_reasoning.json")
	hint_ladders = _read_json_array(base + "hint_ladders.json")
	reference_tables = _read_json_array(base + "reference_tables.json")
	textbook_errata = _read_json_array(base + "textbook_errata.json")
	textbook_inventory = _read_json_array(base + "textbook_inventory.json")

	_rebuild_indexes()
	is_loaded = true
	var summary := get_summary_counts()
	content_loaded.emit(summary)
	return summary


func _read_json_raw(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("ContentLoader: missing file " + path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("ContentLoader: cannot open " + path)
		return null
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("ContentLoader: JSON parse failed for " + path)
	return parsed


func _read_json_array(path: String) -> Array:
	var data: Variant = _read_json_raw(path)
	return data if data is Array else []


func _read_json_dict(path: String) -> Dictionary:
	var data: Variant = _read_json_raw(path)
	return data if data is Dictionary else {}


func _rebuild_indexes() -> void:
	chapters_by_id.clear()
	scenes_by_id.clear()
	challenges_by_id.clear()
	questions_by_id.clear()
	verifications_by_id.clear()
	verifications_by_target.clear()
	formulas_by_id.clear()
	concepts_by_id.clear()
	misconceptions_by_id.clear()
	labs_by_id.clear()

	scenes_by_chapter.clear()
	challenges_by_scene.clear()
	questions_by_chapter.clear()
	formulas_by_chapter.clear()
	concepts_by_chapter.clear()
	misconceptions_by_chapter.clear()
	lab_params_by_experiment.clear()
	bot_by_chapter.clear()
	why_by_id.clear()
	why_by_challenge.clear()

	for c in chapters_meta:
		chapters_by_id[c["chapter_id"]] = c

	for s in scenes:
		scenes_by_id[s["scene_id"]] = s
		var ch_id: String = s["chapter_id"]
		if not scenes_by_chapter.has(ch_id):
			scenes_by_chapter[ch_id] = []
		scenes_by_chapter[ch_id].append(s)

	for ch_id in scenes_by_chapter:
		scenes_by_chapter[ch_id].sort_custom(func(a, b): return int(a["scene_order"]) < int(b["scene_order"]))

	for ch in challenges:
		challenges_by_id[ch["challenge_id"]] = ch
		var sc_id: String = ch["scene_id"]
		if not challenges_by_scene.has(sc_id):
			challenges_by_scene[sc_id] = []
		challenges_by_scene[sc_id].append(ch)

	for sc_id in challenges_by_scene:
		challenges_by_scene[sc_id].sort_custom(func(a, b): return int(a["challenge_order"]) < int(b["challenge_order"]))

	for q in questions:
		questions_by_id[q["question_id"]] = q
		var ch_id: String = q["chapter_id"]
		if not questions_by_chapter.has(ch_id):
			questions_by_chapter[ch_id] = []
		questions_by_chapter[ch_id].append(q)

	for v in verifications:
		verifications_by_id[v["verification_id"]] = v
		var ref_id: String = str(v.get("refers_to", ""))
		if ref_id != "":
			verifications_by_target[ref_id] = v

	for f in formulas:
		formulas_by_id[f["formula_id"]] = f
		var ch_id: String = f["chapter_id"]
		if not formulas_by_chapter.has(ch_id):
			formulas_by_chapter[ch_id] = []
		formulas_by_chapter[ch_id].append(f)

	for c in concepts:
		concepts_by_id[c["concept_id"]] = c
		var ch_id: String = c["chapter_id"]
		if not concepts_by_chapter.has(ch_id):
			concepts_by_chapter[ch_id] = []
		concepts_by_chapter[ch_id].append(c)

	for m in misconceptions:
		misconceptions_by_id[m["misconception_id"]] = m
		var ch_id: String = m["chapter_id"]
		if not misconceptions_by_chapter.has(ch_id):
			misconceptions_by_chapter[ch_id] = []
		misconceptions_by_chapter[ch_id].append(m)

	ladders_by_id.clear()
	for l in hint_ladders:
		ladders_by_id[l["ladder_id"]] = l

	for lab in labs:
		labs_by_id[lab["experiment_id"]] = lab

	for lp in lab_parameters:
		var exp_id: String = lp["experiment_id"]
		if not lab_params_by_experiment.has(exp_id):
			lab_params_by_experiment[exp_id] = []
		lab_params_by_experiment[exp_id].append(lp)

	for b in bot_examples:
		var ch_id: String = b["chapter_id"]
		if not bot_by_chapter.has(ch_id):
			bot_by_chapter[ch_id] = []
		bot_by_chapter[ch_id].append(b)

	for w in why_reasons:
		why_by_id[w["reasoning_id"]] = w
		var target: String = w["challenge_id"]
		if not why_by_challenge.has(target):
			why_by_challenge[target] = []
		why_by_challenge[target].append(w)


func get_summary_counts() -> Dictionary:
	return {
		"chapters": chapters_meta.size(),
		"scenes": scenes.size(),
		"challenges": challenges.size(),
		"questions": questions.size(),
		"verifications": verifications.size(),
		"formulas": formulas.size(),
		"concepts": concepts.size(),
		"misconceptions": misconceptions.size(),
		"labs": labs.size(),
		"lab_parameters": lab_parameters.size(),
		"bot_examples": bot_examples.size(),
		"reference_tables": reference_tables.size(),
		"errata": textbook_errata.size(),
	}


func get_chapter_meta(chapter_id: String) -> Dictionary:
	return chapters_by_id.get(chapter_id, {})


func get_scenes_for_chapter(chapter_id: String) -> Array:
	return scenes_by_chapter.get(chapter_id, [])


func get_challenges_for_scene(scene_id: String) -> Array:
	return challenges_by_scene.get(scene_id, [])


## The labs a teacher can assign: only those a student can open.
func get_assignable_labs() -> Array:
	var out: Array = []
	for lab: Dictionary in labs:
		var id := str(lab.get("experiment_id", ""))
		if not id in LABS_COMING_LATER:
			out.append(lab.merged(LAB_ASSIGN_TEXT.get(id, {}), true))
	return out


func get_verification_for(target_id: String) -> Dictionary:
	if verifications_by_target.has(target_id):
		return verifications_by_target[target_id]
	return {}


func get_hints_for_challenge(challenge_id: String) -> Array[String]:
	var ch: Dictionary = challenges_by_id.get(challenge_id, {})
	if ch.is_empty():
		return []
	return [
		str(ch.get("hint_1_bn", "")),
		str(ch.get("hint_2_bn", "")),
		str(ch.get("hint_3_bn", "")),
	]


func get_questions_for_chapter(chapter_id: String) -> Array:
	return questions_by_chapter.get(chapter_id, [])


func get_formulas_for_chapter(chapter_id: String) -> Array:
	return formulas_by_chapter.get(chapter_id, [])


func get_concepts_for_chapter(chapter_id: String) -> Array:
	return concepts_by_chapter.get(chapter_id, [])
