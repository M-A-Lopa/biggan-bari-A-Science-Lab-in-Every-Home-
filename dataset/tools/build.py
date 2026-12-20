#!/usr/bin/env python3
"""Biggan Bari dataset builder and checker.

Merges src/phy_ch0n_core.json + src/phy_ch0n_play.json into out/, and FAILS (exit 1)
on any schema, cross-reference, formula or arithmetic problem.

Usage:
  python3 build.py                 # build everything that exists, validate, write out/
  python3 build.py --check-only    # validate, do not write
  python3 build.py --chapter 2     # validate only chapter 2 sources (agents use this)
  python3 build.py --selftest      # prove the checks can fail (planted faults)
"""
import csv, json, math, re, sys, hashlib, copy, argparse, subprocess, datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SRC, OUT = ROOT / "src", ROOT.parent / "physics"

COLS = {
 "inventory": "content_id subject_id grade chapter_id chapter_number chapter_title_bn chapter_title_en section_id section_number_bn section_title_bn section_title_en content_type content_title_bn summary_bn learning_objective_bn terminology_bn terminology_en book_page pdf_page related_ids coverage_status coverage_note_bn source_type review_status",
 "concepts": "concept_id chapter_id section_id concept_name_bn concept_name_en definition_bn definition_source explanation_bn example_bn importance_bn prerequisite_concept_ids related_concept_ids related_formula_ids misconception_ids difficulty_level book_page pdf_page source_type review_status",
 "formulas": "formula_id chapter_id section_id concept_ids formula_name_bn formula_name_en expression latex machine_expression test_values symbols result_unit dimension usage_condition_bn sign_convention_bn common_error_bn derivation_in_book worked_example_ids book_page pdf_page source_type review_status",
 "folafol": "question_id chapter_id section_id concept_ids formula_ids question_type question_bn scenario_bn options_bn model_answer_bn explanation_bn misconception_ids difficulty_level marks marking_rubric_bn hint_1_bn hint_2_bn grading_mode origin errata_id appeared_in_mission verification_id book_page pdf_page source_type review_status",
 "verification": "verification_id refers_to chapter_id answer_type correct_option expected_value expected_unit answer_value_si si_unit expected_text_bn accepted_alternatives tolerance tolerance_type accepted_sign_conventions calc solution_steps stepwise_marks partial_credit_rules_bn common_wrong feedback_correct_bn formula_ids book_page source_type review_status",
 "misconceptions": "misconception_id chapter_id concept_id misconception_name_bn incorrect_belief_bn incorrect_reasoning_bn correct_understanding_bn trigger_question_ids trigger_challenge_ids incorrect_answer_pattern error_category hint_bn remediation_bn related_formula_ids evidence_source evidence_tier evidence_ref difficulty_level book_page source_type review_status",
 "mission_scenes": "scene_id mission_id chapter_id mission_title_bn scene_order scene_type scene_name_bn infrastructure_name_bn infrastructure_name_en location_bn environment_type storyline_bn scene_description_bn real_world_facts simulation_values_note_bn learning_objectives_bn concept_ids formula_ids previous_chapter_dependencies asset_requirements_bn godot_asset_ref difficulty_level book_pages source_type review_status",
 "mission_challenges": "challenge_id scene_id challenge_order challenge_type challenge_title_bn instruction_bn question_bn given_information_bn options_bn concept_ids formula_ids hint_1_bn hint_2_bn hint_3_bn verification_id misconception_ids difficulty_level book_page source_type review_status",
 "labs": "experiment_id chapter_id section_id textbook_activity_id experiment_title_bn pilot objective_bn apparatus_bn procedure_bn independent_variables dependent_variables controlled_variables observation_table_columns_bn observation_instruction_bn expected_result_bn calculation_steps_bn formula_ids concept_ids instrument_least_count common_mistakes_bn post_lab_questions implementation_complexity book_page pdf_page godot_scene_id source_type review_status",
 "lab_parameters": "parameter_id experiment_id parameter_name display_name_bn role unit default_value min_value max_value step_size editable calculation_rule validation_rule observation_type note_bn",
 "bot": "example_id chapter_id concept_ids formula_ids misconception_id category intent student_input_bn student_input_banglish context_bn expected_response_bn hints_bn explanation_bn requires_calculation difficulty_level book_page split split_group_id source_type review_status",
 "why_reasoning": "reasoning_id chapter_id challenge_id student_answer answer_correct reasoning_label reasoning_bn reasoning_banglish misconception_id error_category concept_ids feedback_bn split split_group_id source_type review_status",
 "errata": "errata_id chapter_id book_page pdf_page location_bn textbook_says correction issue_type severity action affected_ids note",
 "reference_tables": "table_id chapter_id title_bn columns_bn rows book_page pdf_page source_type review_status",
}
COLS = {k: v.split() for k, v in COLS.items()}

OUTFILE = {
 "inventory": "textbook_inventory.csv", "concepts": "concept_registry.csv", "formulas": "formula_registry.csv",
 "folafol": "folafol_jachai.csv", "verification": "answer_verification.json", "misconceptions": "misconception_registry.csv",
 "mission_scenes": "mission_scenes.json", "mission_challenges": "mission_challenges.csv", "labs": "virtual_lab_experiments.json",
 "lab_parameters": "virtual_lab_parameters.csv", "bot": "bondhu_bot.jsonl", "why_reasoning": "why_reasoning.json", "errata": "textbook_errata.csv",
 "reference_tables": "reference_tables.json",
}
IDKEY = {"inventory": "content_id", "concepts": "concept_id", "formulas": "formula_id", "folafol": "question_id",
 "verification": "verification_id", "misconceptions": "misconception_id", "mission_scenes": "scene_id",
 "mission_challenges": "challenge_id", "labs": "experiment_id", "lab_parameters": "parameter_id", "bot": "example_id", "why_reasoning": "reasoning_id",
 "errata": "errata_id", "reference_tables": "table_id"}
IDPAT = {"inventory": r"PHY_CH0[1-4]_I\d{3}", "concepts": r"PHY_CH0[1-4]_C\d{3}", "formulas": r"PHY_CH0[1-4]_F\d{3}",
 "folafol": r"PHY_CH0[1-4]_Q\d{3}", "verification": r"PHY_CH0[1-4]_V\d{3}", "misconceptions": r"PHY_CH0[1-4]_M\d{3}",
 "mission_scenes": r"PHY_CH0[1-4]_SC\d{2}", "mission_challenges": r"PHY_CH0[1-4]_CH\d{3}", "labs": r"PHY_CH0[1-4]_L\d{2}",
 "lab_parameters": r"PHY_CH0[1-4]_L\d{2}_P\d{2}", "bot": r"PHY_CH0[1-4]_B\d{3}", "why_reasoning": r"PHY_CH0[1-4]_W\d{3}", "errata": r"PHY_CH0[1-4]_E\d{2}",
 "reference_tables": r"PHY_CH0[1-4]_T\d{2}"}

ENUM = {
 "source_type": {"textbook_verbatim", "textbook_derived", "computed", "pedagogical_inference", "research_cited", "creative"},
 "review_status": {"ai_drafted", "ai_checked", "teacher_verified"},
 "difficulty_level": {"basic", "intermediate", "advanced"},
 "content_type": {"chapter_intro", "learning_outcomes", "theory", "worked_example", "activity", "investigation", "exercise_set", "table", "figure", "history"},
 "coverage_status": {"included", "omitted_nonessential", "omitted_major_issue"},
 "definition_source": {"verbatim", "paraphrased"},
 "derivation_in_book": {"yes", "no"},
 "question_type": {"mcq", "numerical", "short_answer", "prediction", "what_if", "scientific_reasoning", "error_identification", "justification", "experimental_outcome"},
 "grading_mode": {"auto", "self_assessed"},
 "origin": {"textbook_exercise", "textbook_exercise_corrected", "textbook_example", "new"},
 "appeared_in_mission": {"yes", "no"},
 "answer_type": {"mcq", "numerical", "text_exact"},
 "tolerance_type": {"absolute", "relative"},
 "error_category": {"curiosity", "incorrect_formula_selection", "incorrect_unit_conversion", "calculation_error", "incorrect_substitution", "conceptual_misunderstanding", "incorrect_question_interpretation"},
 "evidence_source": {"education_research", "textbook_error_induced", "textbook_stated", "pedagogical_inference"},
 "evidence_tier": {"A", "B", "C", "D"},
 "scene_type": {"entry", "main", "exit"},
 "challenge_type": {"numerical", "mcq", "conceptual", "prediction", "decision"},
 "implementation_complexity": {"low", "medium", "high"},
 "role": {"independent", "dependent", "controlled", "measured", "constant"},
 "intent": {"concept_explanation", "calculation_help", "hint_request", "misconception_correction", "unit_explanation", "real_world_connection", "step_by_step_solution"},
 "issue_type": {"typo", "calculation", "inconsistency", "ambiguity", "outdated_or_unrealistic", "wrong_concept", "figure_numbering"},
 "severity": {"minor", "major"},
 "action": {"corrected", "omitted", "kept_with_note"},
 "reasoning_label": {"sound", "flawed", "vague"},
 "split": {"train", "validation", "test", ""},
}
ENUM["category"] = ENUM["error_category"]
OPTION = {"ক", "খ", "গ", "ঘ"}
PAGE_OFFSET = {"PHY_CH01": 0, "PHY_CH02": 31, "PHY_CH03": 61, "PHY_CH04": 97}
PDF_PAGES = {"PHY_CH01": 31, "PHY_CH02": 30, "PHY_CH03": 36, "PHY_CH04": 29}
SAFE = {"sqrt": math.sqrt, "sin": math.sin, "cos": math.cos, "tan": math.tan, "pi": math.pi, "log10": math.log10,
        "atan": math.atan, "degrees": math.degrees, "radians": math.radians, "abs": abs, "round": round}
# display unit -> (factor to SI, SI unit)
UNIT_SI = {"km": (1000, "m"), "cm": (0.01, "m"), "mm": (0.001, "m"), "g": (0.001, "kg"), "gm": (0.001, "kg"),
 "km/h": (1000/3600, "m/s"), "kJ": (1000, "J"), "MJ": (1e6, "J"), "kW": (1000, "W"), "MW": (1e6, "W"),
 "cm²": (1e-4, "m²"), "cm³": (1e-6, "m³"), "min": (60, "s"), "minute": (60, "s"), "h": (3600, "s")}
LIST_FIELD_SUFFIX = ("_ids",)
BAD_DISPLAY = re.compile(r"\^|\*\*")

class Errors(list):
    def add(self, where, msg): self.append(f"{where}: {msg}")

def load_sources(only_chapter=None):
    data = {k: [] for k in COLS}
    files = sorted(SRC.glob("phy_ch0*_*.json"))
    for f in files:
        ch = int(f.name[6:8])
        if only_chapter and ch != only_chapter: continue
        obj = json.loads(f.read_text(encoding="utf-8"))
        for k, rows in obj.items():
            if k not in COLS: raise SystemExit(f"{f.name}: unknown key {k}")
            for r in rows: r["_file"] = f.name
            data[k].extend(rows)
    return data

def safe_eval(expr, names):
    code = compile(expr, "<calc>", "eval")
    for n in code.co_names:
        if n not in names and n not in SAFE: raise ValueError(f"unknown name {n!r}")
    return eval(code, {"__builtins__": {}}, {**SAFE, **names})

def answer_is_correct(answer, v):
    """Grade a why_reasoning student_answer against its answer_verification record. None = cannot tell."""
    a = str(answer).strip()
    if v.get("answer_type") == "mcq": return a == v.get("correct_option") if a in OPTION else None
    m = re.match(r"-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?", a)
    if v.get("answer_type") != "numerical" or not m: return None
    exp, tol = v["expected_value"], v.get("tolerance") or 0
    return abs(float(m.group()) - exp) <= (tol if v.get("tolerance_type") == "absolute" else tol * abs(exp)) + 1e-12

def check_split_leaks(rows, E):
    """Nearly the same student text in two different split groups could land in train AND test."""
    seen = []
    for where, gid, *texts in rows:
        sets = [{w.strip(".,?!।;:") for w in t.lower().split()} for t in texts]
        for where2, gid2, sets2 in seen:
            if gid == gid2: continue
            for a, b in zip(sets, sets2):
                if len(a | b) and len(a & b) / len(a | b) >= 0.7:
                    E.add(where, f"nearly the same text as {where2} but a different split_group_id"); break
        seen.append((where, gid, sets))

def validate(data):
    E = Errors()
    ids = {}
    for k, rows in data.items():
        seen = set()
        for r in rows:
            rid = r.get(IDKEY[k], "?"); where = f"{k}:{rid}"
            missing = [c for c in COLS[k] if c not in r]
            extra = [c for c in r if c not in COLS[k] and c != "_file"]
            if missing: E.add(where, f"missing columns {missing}")
            if extra: E.add(where, f"unknown columns {extra}")
            if not re.fullmatch(IDPAT[k], str(rid)): E.add(where, "bad id format")
            if rid in seen: E.add(where, "duplicate id")
            seen.add(rid); ids[rid] = (k, r)
            for c, allowed in ENUM.items():
                if c in r and r[c] not in (None, "") and r[c] not in allowed:
                    if not (c == "role" and k != "lab_parameters"):
                        E.add(where, f"{c}={r[c]!r} not in enum")
            for c in COLS[k]:
                if c.endswith("_ids") and c in r and not isinstance(r[c], list): E.add(where, f"{c} must be a list")
            ch = r.get("chapter_id") or (rid[:8] if str(rid).startswith("PHY_CH0") else None)
            if ch in PAGE_OFFSET and isinstance(r.get("book_page"), int) and isinstance(r.get("pdf_page"), int):
                if r["book_page"] - r["pdf_page"] != PAGE_OFFSET[ch]: E.add(where, f"book_page {r['book_page']} vs pdf_page {r['pdf_page']} offset wrong")
                if not 1 <= r["pdf_page"] <= PDF_PAGES[ch]: E.add(where, "pdf_page out of range")
            for c in ("expression", "result_unit", "expected_unit", "unit", "dimension"):
                if isinstance(r.get(c), str) and BAD_DISPLAY.search(r[c]): E.add(where, f"{c} uses ^ or ** in display text")
    def must(where, ref, kinds=None):
        if ref in ("", None): return
        if ref not in ids: E.add(where, f"dangling reference {ref}")
        elif kinds and ids[ref][0] not in kinds: E.add(where, f"{ref} is a {ids[ref][0]}, expected {kinds}")
    refkinds = {"concept_ids": {"concepts"}, "formula_ids": {"formulas"}, "related_formula_ids": {"formulas"},
      "prerequisite_concept_ids": {"concepts"}, "related_concept_ids": {"concepts"}, "misconception_ids": {"misconceptions"},
      "trigger_question_ids": {"folafol"}, "trigger_challenge_ids": {"mission_challenges"}, "worked_example_ids": {"folafol"},
      "affected_ids": None, "related_ids": None, "previous_chapter_dependencies": {"concepts", "formulas"}}
    for k, rows in data.items():
        for r in rows:
            where = f"{k}:{r.get(IDKEY[k])}"
            for c, kinds in refkinds.items():
                if isinstance(r.get(c), list):
                    for ref in r[c]: must(where, ref, kinds)
            for c, kinds in (("verification_id", {"verification"}), ("errata_id", {"errata"}), ("concept_id", {"concepts"}),
                             ("misconception_id", {"misconceptions"}), ("scene_id", {"mission_scenes"}), ("experiment_id", {"labs"}),
                             ("challenge_id", {"mission_challenges"}), ("section_id", None)):
                if c == "section_id": continue
                if c in r and k != {"verification_id": "verification", "errata_id": "errata", "concept_id": "concepts",
                        "misconception_id": "misconceptions", "scene_id": "mission_scenes", "experiment_id": "labs", "challenge_id": "mission_challenges"}[c]:
                    must(where, r[c], kinds)
    # formulas: residual check
    for r in data["formulas"]:
        where = f"formulas:{r['formula_id']}"
        try:
            tv = r["test_values"]; res = safe_eval(r["machine_expression"], tv)
            scale = max([abs(v) for v in tv.values() if isinstance(v, (int, float))] + [1])
            if abs(res) > 1e-6 * scale ** 2: E.add(where, f"test_values do not satisfy formula (residual {res:.4g})")
        except Exception as e: E.add(where, f"formula check error: {e}")
        if isinstance(r.get("symbols"), list):
            names = set(re.findall(r"[A-Za-z_][A-Za-z_0-9]*", r["machine_expression"])) - set(SAFE)
            syms = {s.get("symbol_var", s.get("symbol")) for s in r["symbols"]}
            if not names <= set(r["test_values"]): E.add(where, f"test_values missing {names - set(r['test_values'])}")
    # verification
    vref = {}
    for r in data["verification"]:
        where = f"verification:{r['verification_id']}"; t = r.get("answer_type")
        tgt = r.get("refers_to")
        if tgt not in ids or ids[tgt][0] not in ("folafol", "mission_challenges"): E.add(where, f"refers_to {tgt} not a question/challenge")
        else:
            back = ids[tgt][1].get("verification_id")
            if back != r["verification_id"]: E.add(where, f"{tgt}.verification_id is {back!r}, not this entry")
        vref[tgt] = vref.get(tgt, 0) + 1
        if t == "mcq":
            if r.get("correct_option") not in OPTION: E.add(where, "mcq needs correct_option ক/খ/গ/ঘ")
            if tgt in ids and len(ids[tgt][1].get("options_bn") or []) != 4: E.add(where, "target mcq must have 4 options")
        elif t == "numerical":
            c = r.get("calc")
            if not c: E.add(where, "numerical needs calc"); continue
            try:
                val = safe_eval(c["expr"], c["given"]); exp = r["expected_value"]
                if not isinstance(exp, (int, float)): E.add(where, "expected_value must be a number")
                else:
                    # strict: expected_value must equal calc rounded to the decimals it shows
                    from decimal import Decimal
                    e10 = Decimal(repr(exp)).normalize().as_tuple().exponent if not isinstance(exp, int) else 0
                    lim = 0.5 * 10 ** e10 + 1e-12 * abs(val)
                    if abs(val - exp) > lim: E.add(where, f"calc gives {val:.6g} but expected_value is {exp}")
                u = r.get("expected_unit", "")
                if u in UNIT_SI and r.get("answer_value_si") in (None, ""):
                    f, su = UNIT_SI[u]; r["answer_value_si"] = round(exp * f, 10); r["si_unit"] = su
                elif r.get("answer_value_si") in (None, ""): r["answer_value_si"] = exp; r["si_unit"] = u
            except Exception as e: E.add(where, f"calc error: {e}")
        elif t == "text_exact":
            if not r.get("expected_text_bn"): E.add(where, "text_exact needs expected_text_bn")
        norm = lambda s: re.sub(r"\s+", "", str(s)).lower()
        acc = {norm(a) for a in (r.get("accepted_alternatives") or [])}
        if r.get("expected_value") not in (None, ""): acc.add(norm(r["expected_value"]))
        for cw in r.get("common_wrong") or []:
            if norm(cw.get("value", "")) in acc: E.add(where, f"value {cw.get('value')!r} is both accepted and listed as wrong")
        for cw in r.get("common_wrong") or []:
            if cw.get("error_category") and cw["error_category"] not in ENUM["error_category"]: E.add(where, f"common_wrong category {cw['error_category']}")
            if cw.get("misconception_id"): must(where, cw["misconception_id"], {"misconceptions"})
        for f_ in r.get("formula_ids") or []: must(where, f_, {"formulas"})
    for k in ("folafol", "mission_challenges"):
        for r in data[k]:
            rid = r[IDKEY[k]]; where = f"{k}:{rid}"
            needs = (r.get("grading_mode") == "auto") if k == "folafol" else (r.get("challenge_type") in ("numerical", "mcq") or bool(r.get("verification_id")))
            if needs and vref.get(rid, 0) != 1: E.add(where, f"needs exactly one verification entry, has {vref.get(rid, 0)}")
            if k == "folafol":
                if r.get("grading_mode") == "self_assessed" and not r.get("model_answer_bn"): E.add(where, "self_assessed needs model_answer_bn")
                if r.get("question_type") == "mcq" and len(r.get("options_bn") or []) != 4: E.add(where, "mcq needs 4 options")
                if r.get("origin") == "textbook_exercise_corrected" and not r.get("errata_id"): E.add(where, "corrected question needs errata_id")
            if k == "mission_challenges":
                if not all(r.get(h) for h in ("hint_1_bn", "hint_2_bn", "hint_3_bn")): E.add(where, "needs 3 hints")
    for r in data["bot"]:
        where = f"bot:{r['example_id']}"
        if not (isinstance(r.get("hints_bn"), list) and len(r["hints_bn"]) == 3): E.add(where, "hints_bn must be 3 items")
        if not r.get("split_group_id"): E.add(where, "split_group_id required")
        s = r.get("student_input_bn", "")
        latin = len(re.findall(r"[A-Za-z]", s)); beng = len(re.findall(r"[ঀ-৿]", s))
        if latin > beng: E.add(where, "student_input_bn is mostly Roman script (belongs in student_input_banglish)")
    vby = {v.get("refers_to"): v for v in data["verification"]}
    for r in data["why_reasoning"]:
        where = f"why_reasoning:{r['reasoning_id']}"
        for c in ("reasoning_bn", "reasoning_banglish", "feedback_bn", "split_group_id"):
            if not r.get(c): E.add(where, f"{c} required")
        if len(re.findall(r"[A-Za-z]", r.get("reasoning_bn", ""))) > len(re.findall(r"[ঀ-৿]", r.get("reasoning_bn", ""))): E.add(where, "reasoning_bn is mostly Roman script")
        r["answer_correct"] = answer_is_correct(r.get("student_answer"), vby.get(r.get("challenge_id"), {}))
        if r["answer_correct"] is None: E.add(where, f"student_answer {r.get('student_answer')!r} cannot be graded")
        if r.get("reasoning_label") == "flawed":
            if not r.get("error_category"): E.add(where, "flawed reasoning needs an error_category")
        elif r.get("misconception_id") or r.get("error_category"): E.add(where, f"{r.get('reasoning_label')} reasoning must not carry a misconception or error_category")
    check_split_leaks([(f"bot:{r['example_id']}", r.get("split_group_id"), r.get("student_input_bn", ""), r.get("student_input_banglish", "")) for r in data["bot"]]
                      + [(f"why_reasoning:{r['reasoning_id']}", r.get("split_group_id"), r.get("reasoning_bn", ""), r.get("reasoning_banglish", "")) for r in data["why_reasoning"]], E)
    # final hint must not contain the numeric answer (warning-level -> reported as error to force a look)
    vmap = {v["refers_to"]: v for v in data["verification"]}
    for r in data["mission_challenges"]:
        v = vmap.get(r["challenge_id"])
        if v and v.get("answer_type") == "numerical" and isinstance(v.get("expected_value"), (int, float)):
            ev = v["expected_value"]; txt = str(r.get("hint_3_bn", ""))
            pat = re.escape(f"{ev:g}") if not float(ev).is_integer() or abs(ev) >= 10 else None
            if pat and re.search(r"(?<![\d.])" + pat + r"(?![\d])", txt) and "=" in txt.split(f"{ev:g}")[0][-6:]:
                E.add(f"mission_challenges:{r['challenge_id']}", f"hint_3 appears to state the answer {ev:g}")
    for r in data["labs"]:
        if not str(r.get("textbook_activity_id", "")).startswith("অনুসন্ধান"): E.add(f"labs:{r['experiment_id']}", "only অনুসন্ধান activities allowed")
    return E

def assign_splits(bot, fixed=None):
    """fixed: {group: split} already decided elsewhere; those groups keep it. Returns every group's split."""
    # per chapter: groups ordered by a stable hash; ~10% test, ~10% validation (at least 1 group each), rest train.
    # A group stays in train if moving it would leave one of its misconceptions with no training group.
    by_ch, mis_of, train_groups = {}, {}, {}
    for r in bot:
        if r["split_group_id"] in (fixed or {}): continue
        g = r["split_group_id"]   # a why_reasoning row may share a group of another chapter: use the group's own chapter
        by_ch.setdefault(g[2:10] if g.startswith("G_PHY_CH0") else r["chapter_id"], set()).add(g)
        if r.get("misconception_id"):
            mis_of.setdefault(r["split_group_id"], set()).add(r["misconception_id"])
            train_groups.setdefault(r["misconception_id"], set()).add(r["split_group_id"])
    split_of = {}
    for ch, gs in by_ch.items():
        order = sorted(gs, key=lambda g: hashlib.sha256(g.encode()).hexdigest())
        k = max(1, round(len(order) * 0.1))
        taken = 0
        for g in order:
            mine = mis_of.get(g, set())
            if taken >= 2 * k or any(train_groups[m] <= {g} for m in mine): split_of[g] = "train"; continue
            split_of[g] = "test" if taken < k else "validation"; taken += 1
            for m in mine: train_groups[m].discard(g)
    split_of.update(fixed or {})
    for r in bot: r["split"] = split_of[r["split_group_id"]]
    return split_of

def cell(v):
    if isinstance(v, (list, dict)): return json.dumps(v, ensure_ascii=False)
    if isinstance(v, bool): return "true" if v else "false"
    return "" if v is None else v

def _git_sha():
    try:
        r = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True, timeout=5)
        return r.stdout.strip() if r.returncode == 0 else None
    except Exception:
        return None

def _content_hash(files):
    h = hashlib.sha256()
    for name in sorted(files):
        p = OUT / name
        if p.is_file():
            h.update(name.encode("utf-8")); h.update(b"\0"); h.update(p.read_bytes()); h.update(b"\0")
    return h.hexdigest()

def _per_chapter(data):
    out = {}
    for k, rows in data.items():
        for r in rows:
            ch = r.get("chapter_id") or (str(r.get(IDKEY[k], ""))[:8] if str(r.get(IDKEY[k], "")).startswith("PHY_CH0") else None)
            if not ch: continue
            out.setdefault(ch, {}).setdefault(k, 0)
            out[ch][k] += 1
    return {ch: dict(sorted(out[ch].items())) for ch in sorted(out)}

def _per_review_status(data):
    out = {}
    for k, rows in data.items():
        for r in rows:
            s = r.get("review_status")
            if not s: continue
            out.setdefault(s, 0)
            out[s] += 1
    return dict(sorted(out.items()))

def write(data):
    OUT.mkdir(exist_ok=True)
    # bot first, so adding why_reasoning rows never moves a bot row; a shared group gets one split in both files
    assign_splits(data["why_reasoning"], fixed=assign_splits(data["bot"]))
    for k, rows in data.items():
        rows = [{c: r.get(c) for c in COLS[k]} for r in rows]
        rows.sort(key=lambda r: r[IDKEY[k]])
        p = OUT / OUTFILE[k]
        if p.suffix == ".csv":
            with p.open("w", newline="", encoding="utf-8-sig") as fh:
                w = csv.DictWriter(fh, fieldnames=COLS[k]); w.writeheader()
                for r in rows: w.writerow({c: cell(r[c]) for c in COLS[k]})
        elif p.suffix == ".jsonl":
            p.write_text("".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows), encoding="utf-8")
        else:
            p.write_text(json.dumps(rows, ensure_ascii=False, indent=2), encoding="utf-8")
    counts = {OUTFILE[k]: len(v) for k, v in data.items()}
    report = {
        "counts": counts,
        "total_rows": sum(counts.values()),
        "content_hash": _content_hash(counts.keys()),
        "generated_at_utc": datetime.datetime.now(datetime.timezone.utc).replace(microsecond=0).isoformat(),
        "git_sha": _git_sha(),
        "per_chapter": _per_chapter(data),
        "review_status": _per_review_status(data),
    }
    (OUT / "build_report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    return report

def selftest():
    """Planted faults: each must be caught. Prints PASS/FAIL per control; exits 1 if any control is not caught."""
    base = {
     "formulas": [{"formula_id": "PHY_CH02_F001", "machine_expression": "s - (u*t + 0.5*a*t**2)", "test_values": {"s": 28, "u": 2, "t": 4, "a": 2.5}}],
     "verification": [{"verification_id": "PHY_CH02_V001", "answer_type": "numerical", "expected_value": 5, "tolerance": 0.01, "tolerance_type": "relative", "calc": {"given": {"d": 100, "t": 20}, "expr": "d/t"}}],
    }
    def run(fs, vs):
        d = {k: [] for k in COLS}
        for f in fs: d["formulas"].append({**{c: "" for c in COLS["formulas"]}, "chapter_id": "PHY_CH02", **f, "book_page": None, "pdf_page": None})
        for v in vs: d["verification"].append({**{c: "" for c in COLS["verification"]}, "chapter_id": "PHY_CH02", "refers_to": "", **v})
        errs = validate(d)
        return [e for e in errs if "residual" in e or "calc gives" in e]
    ok = True
    clean = run(base["formulas"], base["verification"])
    print("clean case ->", "PASS (no arithmetic errors)" if not clean else f"FAIL {clean}"); ok &= not clean
    f1 = copy.deepcopy(base["formulas"]); f1[0]["machine_expression"] = "s - (u*t + 0.5*a*t)"   # missing square (Ch2 MCQ4 typo)
    c1 = run(f1, []); print("planted: ½at instead of ½at² ->", "CAUGHT" if c1 else "MISSED"); ok &= bool(c1)
    v1 = copy.deepcopy(base["verification"]); v1[0]["expected_value"] = 5.5
    c2 = run([], v1); print("planted: wrong expected 5.5 for 100/20 ->", "CAUGHT" if c2 else "MISSED"); ok &= bool(c2)
    v2 = copy.deepcopy(base["verification"]); v2[0]["calc"]["given"]["d"] = 1600*60/1000*1.0; v2[0]["calc"]["expr"] = "d*1000/3600"; v2[0]["expected_value"] = 26.8
    c3 = run([], v2); print("planted: 60 mph with 1.6 km gives 26.67 not 26.8 ->", "CAUGHT" if c3 else "MISSED"); ok &= bool(c3)
    v3 = copy.deepcopy(base["verification"]); v3[0]["calc"] = {"given": {"m": 1, "M": 5.98e24, "g": 9.8}, "expr": "m/M*g"}; v3[0]["expected_value"] = 2.6e-24
    c4 = run([], v3); print("planted: 2.6e-24 for (1/5.98e24)*9.8 = 1.64e-24 ->", "CAUGHT" if c4 else "MISSED"); ok &= bool(c4)
    v4 = copy.deepcopy(v3); v4[0]["expected_value"] = 1.64e-24
    c5 = run([], v4); print("clean: 1.64e-24 ->", "PASS" if not c5 else f"FAIL {c5}"); ok &= not c5
    e6 = Errors(); check_split_leaks([("a", "G1", "ভর আর ওজন একই জিনিস", "vor ar ojon eki jinis"), ("b", "G2", "ভর আর ওজন তো একই জিনিস", "vor ar ojon to eki jinis")], e6)
    print("planted: paraphrases in two split groups ->", "CAUGHT" if e6 else "MISSED"); ok &= bool(e6)
    v7 = {"answer_type": "numerical", "expected_value": 6.15, "tolerance": 0.01, "tolerance_type": "relative"}
    c7 = answer_is_correct("6.15 km", v7) is True and answer_is_correct("6150000", v7) is False
    print("planted: 6150000 graded against 6.15 ->", "CAUGHT" if c7 else "MISSED"); ok &= c7
    b8 = [{"chapter_id": "PHY_CH01", "split_group_id": f"G{i}", "misconception_id": f"M{i // 2}"} for i in range(20)]
    assign_splits(b8); c8 = {r["misconception_id"] for r in b8} == {r["misconception_id"] for r in b8 if r["split"] == "train"} and {r["split"] for r in b8} == {"train", "validation", "test"}
    print("every misconception keeps a training group ->", "PASS" if c8 else "FAIL"); ok &= c8
    print("SELFTEST", "OK" if ok else "FAILED"); return ok

if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("--check-only", action="store_true"); ap.add_argument("--chapter", type=int); ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest: sys.exit(0 if selftest() else 1)
    data = load_sources(a.chapter)
    errs = validate(data)
    if a.chapter:  # cross-chapter refs (entry scenes, prerequisites) may point to other chapters
        errs = [e for e in errs if not (e.split("dangling reference ")[-1][:8] != f"PHY_CH0{a.chapter}" and "dangling reference" in e)]
    if errs:
        print(f"FAILED with {len(errs)} problem(s):"); print("\n".join(errs[:300])); sys.exit(1)
    print("OK: all checks passed.", {k: len(v) for k, v in data.items() if v})
    if not a.check_only and not a.chapter: print(write(data))
