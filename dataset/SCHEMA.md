# Biggan Bari — master data schema (Physics Ch 1–4, pilot)

Version 0.1 · 2026-12-11 · status: AI-drafted, not yet teacher-verified

This file is the contract. Every agent that writes data follows it exactly; `build.py` enforces it.

## 0. Ground rules

1. **Content language is Bangla.** Column names, IDs, enum values, units, symbols, formulas and numbers stay in English/Latin script.
2. **Digits.** Numeric quantities, formulas, units and calculations use Latin digits (`100 m`, `20 s`, `9.8 m/s²`) — exactly like the NCTB book. Chapter/section numbers and MCQ labels follow the book in Bangla (`২.৬`, `ক খ গ ঘ`). Page numbers are stored as integers; the app converts them to Bangla digits.
3. **Symbols.** Use real Unicode: `²` `³` `⁻¹` `⁻²` `×` `÷` `±` `≈` `°` `μ` `θ` `Δ` `→` `½` where display text needs them (e.g. `m/s²`, `ms⁻²`, `kg m s⁻¹`, `6.67 × 10⁻¹¹ N m² kg⁻²`). Never `^` or `**` in display text. Only `machine_expression` and `calc` use Python syntax.
4. **Essential only.** Include what a Class 9–10 student needs for the learning outcomes and exam questions of the chapter. Skip passing mentions, long historical lists, trivia. The inventory still lists every section, with `coverage_status` saying what was left out.
5. **Textbook errors are fixed, then logged.** Minor errors (typo, arithmetic, inconsistent constant, missing ², ambiguous wording) → write the corrected version in the dataset and add a row to `textbook_errata` with `action=corrected`. If a concept itself is seriously wrong or unsalvageable → leave it out and log `action=omitted`.
6. **Every number that is an answer is computed by code.** Numeric answers carry a `calc` block; `build.py` evaluates it and fails if the stated value disagrees. Every formula carries `test_values`; `build.py` fails if the formula's residual is not ≈ 0.
7. **Provenance on every row.** `source_type` ∈ `textbook_verbatim` (wording copied from book), `textbook_derived` (content from book, reworded/structured), `computed` (calculated by us from book data), `pedagogical_inference` (our teaching judgement, e.g. a likely misconception), `research_cited` (from an external source, with `evidence_ref`), `creative` (story/scene we invented).
8. `review_status` ∈ `ai_drafted` → `ai_checked` (independent AI reader compared it to the page) → `teacher_verified`. AI reading is not a teacher's review.
9. Lists inside CSV cells are JSON arrays, e.g. `["PHY_CH02_C005","PHY_CH02_C006"]`. Empty list = `[]`. Empty text = empty string.
10. Difficulty enum (English, UI maps to সহজ/মাঝারি/কঠিন): `basic`, `intermediate`, `advanced`.

## 1. IDs

| Thing | Pattern | Example |
|---|---|---|
| chapter | `PHY_CH0n` | `PHY_CH02` |
| section | `PHY_CH0n_Sxx` (order of appearance) | `PHY_CH02_S06` |
| inventory item | `PHY_CH0n_Ixxx` | `PHY_CH02_I014` |
| concept | `PHY_CH0n_Cxxx` | `PHY_CH02_C007` |
| formula | `PHY_CH0n_Fxxx` | `PHY_CH02_F005` |
| Folafol Jachai question | `PHY_CH0n_Qxxx` | `PHY_CH02_Q004` |
| answer verification | `PHY_CH0n_Vxxx` | `PHY_CH02_V004` |
| misconception | `PHY_CH0n_Mxxx` | `PHY_CH02_M003` |
| mission | `PHY_CH0n_MS1` (one mission per chapter) | `PHY_CH02_MS1` |
| mission scene | `PHY_CH0n_SCxx` | `PHY_CH02_SC02` |
| mission challenge | `PHY_CH0n_CHxxx` | `PHY_CH02_CH007` |
| virtual lab | `PHY_CH0n_Lxx` | `PHY_CH02_L01` |
| lab parameter | `PHY_CH0n_Lxx_Pxx` | `PHY_CH02_L01_P03` |
| Bondhu Bot example | `PHY_CH0n_Bxxx` | `PHY_CH02_B012` |
| "কেন?" reasoning sample | `PHY_CH0n_Wxxx` | `PHY_CH01_W007` |
| errata | `PHY_CH0n_Exx` | `PHY_CH02_E03` |
| reference table | `PHY_CH0n_Txx` | `PHY_CH01_T01` |

Page offsets (printed = PDF + offset): Ch1 +0, Ch2 +31, Ch3 +61, Ch4 +97. Store both `book_page` (printed) and `pdf_page` (page in the chapter PDF).

## 2. Source files (what agents write)

One JSON file per chapter per round in `src/`:

- `src/phy_ch0n_core.json` — keys: `inventory`, `concepts`, `formulas`, `folafol`, `verification`, `errata`, `labs`, `lab_parameters`
- `src/phy_ch0n_play.json` — keys: `misconceptions`, `mission_scenes`, `mission_challenges`, `bot`, plus `verification` (extra entries for mission challenges only)

Each key holds a list of objects whose fields are exactly the columns below (lists as real JSON lists in source; `build.py` serialises them for CSV). `build.py` merges all chapters into `out/`.

## 3. Output files and columns

### 3.1 `textbook_inventory.csv` — coverage checklist
`content_id, subject_id(PHY), grade(9-10), chapter_id, chapter_number, chapter_title_bn, chapter_title_en, section_id, section_number_bn, section_title_bn, section_title_en, content_type, content_title_bn, summary_bn, learning_objective_bn, terminology_bn, terminology_en, book_page, pdf_page, related_ids, coverage_status, coverage_note_bn, source_type, review_status`

- `content_type` ∈ `chapter_intro, learning_outcomes, theory, worked_example, activity` (নিজে করো/দলীয় কাজ), `investigation` (অনুসন্ধান), `exercise_set` (নমুনা প্রশ্ন), `table, figure, history`
- `coverage_status` ∈ `included, omitted_nonessential, omitted_major_issue`
- One row per section/subsection, plus rows for each worked example, investigation, activity, key table, exercise set. `related_ids` = concept/formula/question/lab IDs built from it.

### 3.2 `concept_registry.csv`
`concept_id, chapter_id, section_id, concept_name_bn, concept_name_en, definition_bn, definition_source, explanation_bn, example_bn, importance_bn, prerequisite_concept_ids, related_concept_ids, related_formula_ids, misconception_ids, difficulty_level, book_page, pdf_page, source_type, review_status`

- `definition_source` ∈ `verbatim` (book wording), `paraphrased` (book idea, our wording — only if book gives no crisp definition)
- `example_bn` should use Bangladeshi everyday life (রিকশা, নৌকা, ফুটবল, বাস, ক্রিকেট, মেট্রোরেল…)
- `misconception_ids` filled in round 2 (may be `[]` in round 1)

### 3.3 `formula_registry.csv`
`formula_id, chapter_id, section_id, concept_ids, formula_name_bn, formula_name_en, expression, latex, machine_expression, test_values, symbols, result_unit, dimension, usage_condition_bn, sign_convention_bn, common_error_bn, derivation_in_book, worked_example_ids, book_page, pdf_page, source_type, review_status`

- `expression`: display, Unicode (`s = ut + ½at²`)
- `machine_expression`: Python residual that equals 0 when the formula holds, using symbol names as variables: `s - (u*t + 0.5*a*t**2)`
- `test_values`: JSON object of numbers for every symbol in `machine_expression` that satisfy the formula, e.g. `{"s": 28, "u": 2, "t": 4, "a": 2.5}`. build.py fails if |residual| > 1e-6 × scale.
- `symbols`: JSON list of `{"symbol":"u","meaning_bn":"আদিবেগ","unit":"m/s","dimension":"LT⁻¹"}`; optional `"symbol_var"` = the Python variable name used in `machine_expression` when the display symbol differs (e.g. `μs` → `mu_s`)
- `dimension`: of the result (`LT⁻²`) or `dimensionless`
- `derivation_in_book` ∈ `yes, no`
- Dimensions-only "formulas" (e.g. `[v] = LT⁻¹`) are NOT formulas; put them in the concept's explanation or the formula's `dimension` field.

### 3.4 `folafol_jachai.csv` — question bank
`question_id, chapter_id, section_id, concept_ids, formula_ids, question_type, question_bn, scenario_bn, options_bn, model_answer_bn, explanation_bn, misconception_ids, difficulty_level, marks, marking_rubric_bn, hint_1_bn, hint_2_bn, grading_mode, origin, errata_id, appeared_in_mission, verification_id, book_page, pdf_page, source_type, review_status`

- `question_type` ∈ `mcq, numerical, short_answer, prediction, what_if, scientific_reasoning, error_identification, justification, experimental_outcome`
- `options_bn`: JSON list of 4 strings for MCQ in order ক, খ, গ, ঘ (text only, no label); `[]` otherwise
- `grading_mode` ∈ `auto` (mcq, numerical, short exact) → must have `verification_id`, `model_answer_bn` may be empty; `self_assessed` (free text; app shows model answer, student self-grades) → `model_answer_bn` required, `verification_id` empty
- The correct answer of an `auto` question lives ONLY in `answer_verification` (single source of truth).
- `origin` ∈ `textbook_exercise` (নমুনা প্রশ্ন, unchanged), `textbook_exercise_corrected` (fixed; set `errata_id`), `textbook_example` (worked example turned into a question), `new`
- `appeared_in_mission` ∈ `yes, no` (round 2 may update)
- Creative (সৃজনশীল) questions: split into their parts; part ক/খ usually `short_answer`/`scientific_reasoning` self-assessed; part গ often `numerical` auto; part ঘ `justification` self-assessed. Keep the stem in `scenario_bn` on each part.

### 3.5 `answer_verification.json` — list of objects
`verification_id, refers_to, chapter_id, answer_type, correct_option, expected_value, expected_unit, answer_value_si, si_unit, expected_text_bn, accepted_alternatives, tolerance, tolerance_type, accepted_sign_conventions, calc, solution_steps, stepwise_marks, partial_credit_rules_bn, common_wrong, feedback_correct_bn, formula_ids, book_page, source_type, review_status`

- `refers_to`: a `question_id` or `challenge_id`
- `answer_type` ∈ `mcq, numerical, text_exact`
- mcq: `correct_option` ∈ `ক খ গ ঘ`; numerical: `expected_value` (number), `expected_unit` (display, Unicode), `calc` required; text_exact: `expected_text_bn` + `accepted_alternatives`
- `calc`: `{"given": {"d": 100, "t": 20}, "expr": "d/t", "unit": "m/s"}` — Python expression over `given`; `math` functions allowed as `sqrt, sin, cos, tan, pi, log10`. build.py checks `|eval − expected_value| ≤ tolerance` (absolute) or `≤ tolerance×|value|` (relative).
- `answer_value_si` + `si_unit`: build.py fills when `expected_unit` is a known non-SI unit; agents may leave null.
- `tolerance_type` ∈ `absolute, relative`. Default: relative 0.01 for computed decimals, absolute 0 for exact integers.
- `accepted_sign_conventions`: e.g. `["a = -0.089 m/s²", "মন্দন 0.089 m/s²"]` when sign is convention-dependent; else `[]`
- `solution_steps`: JSON list of strings, Bangla words + Latin math (`"a = (v − u)/t"`, `"= (0 − 26.67)/300"`)
- `common_wrong`: JSON list of `{"value": "...", "why_bn": "...", "misconception_id": "PHY_CH02_M00x or empty", "error_category": "<bot category>"}`
- `error_category` and Bondhu Bot `category` use the same enum: `curiosity, incorrect_formula_selection, incorrect_unit_conversion, calculation_error, incorrect_substitution, conceptual_misunderstanding, incorrect_question_interpretation`

### 3.6 `misconception_registry.csv`
`misconception_id, chapter_id, concept_id, misconception_name_bn, incorrect_belief_bn, incorrect_reasoning_bn, correct_understanding_bn, trigger_question_ids, trigger_challenge_ids, incorrect_answer_pattern, error_category, hint_bn, remediation_bn, related_formula_ids, evidence_source, evidence_ref, difficulty_level, book_page, source_type, review_status`

- `evidence_source` ∈ `education_research` (cite in `evidence_ref`), `textbook_error_induced` (the book's own mistake could plant it; cite errata_id), `textbook_stated` (book itself warns), `pedagogical_inference`
- `incorrect_answer_pattern`: machine-friendly hint for detection, e.g. `answer == distance when displacement asked` or `value off by ×3.6`

### 3.7 `mission_scenes.json` — list of objects
`scene_id, mission_id, chapter_id, mission_title_bn, scene_order, scene_type, scene_name_bn, infrastructure_name_bn, infrastructure_name_en, location_bn, environment_type, storyline_bn, scene_description_bn, real_world_facts, simulation_values_note_bn, learning_objectives_bn, concept_ids, formula_ids, previous_chapter_dependencies, asset_requirements_bn, godot_asset_ref, difficulty_level, book_pages, source_type, review_status`

- `scene_type` ∈ `entry` (revision of previous chapters; Ch2–4 only), `main`, `exit`
- `real_world_facts`: list of `{"fact_bn": "...", "value": "6.15", "unit": "km", "source": "<url>", "access": "read-directly|search-summary"}` — only facts from the research notes; never invent. Use `[]` if none.
- `simulation_values_note_bn`: say which numbers in the challenges are invented for learning (`এই দৃশ্যের সময় ও দূরত্বের মানগুলো শেখার জন্য বানানো, বাস্তব মাপ নয়।`)
- `source_type` = `creative`

### 3.8 `mission_challenges.csv`
`challenge_id, scene_id, challenge_order, challenge_type, challenge_title_bn, instruction_bn, question_bn, given_information_bn, options_bn, concept_ids, formula_ids, hint_1_bn, hint_2_bn, hint_3_bn, verification_id, misconception_ids, difficulty_level, book_page, source_type, review_status`

- `challenge_type` ∈ `numerical, mcq, conceptual, prediction, decision`
- Three progressive hints always (spec §6.6). Hint 1 = which idea; hint 2 = which formula/step; hint 3 = nearly the full setup, never the final number.
- `numerical` and `mcq` need `verification_id` (entry goes in the play file's `verification` list, `refers_to` = challenge_id). `conceptual/prediction/decision` may be mcq-style with `options_bn` + verification, or open with `verification_id` empty.
- No reward points (project spec: no gamified scoring).

### 3.9 `virtual_lab_experiments.json` — list; ONLY textbook অনুসন্ধান activities
`experiment_id, chapter_id, section_id, textbook_activity_id, experiment_title_bn, pilot, objective_bn, apparatus_bn, procedure_bn, independent_variables, dependent_variables, controlled_variables, observation_table_columns_bn, observation_instruction_bn, expected_result_bn, calculation_steps_bn, formula_ids, concept_ids, instrument_least_count, common_mistakes_bn, post_lab_questions, implementation_complexity, book_page, pdf_page, godot_scene_id, source_type, review_status`

- `textbook_activity_id`: exactly as printed, e.g. `অনুসন্ধান ১.০১`
- `pilot`: true/false (true = ship in v1)
- `post_lab_questions`: list of `{"q_bn": "...", "a_bn": "..."}`
- `implementation_complexity` ∈ `low, medium, high`
- The app must not auto-compute what the student should compute (spec §6.8).

### 3.10 `virtual_lab_parameters.csv`
`parameter_id, experiment_id, parameter_name, display_name_bn, role, unit, default_value, min_value, max_value, step_size, editable, calculation_rule, validation_rule, observation_type, note_bn`

- `role` ∈ `independent, dependent, controlled, measured, constant`
- `editable` ∈ `true, false`
- `calculation_rule`: Python expression over other `parameter_name`s (for the simulator's ground truth), or a `formula_id`, or empty

### 3.11 `bondhu_bot.jsonl` — one master file, one JSON object per line
`example_id, chapter_id, concept_ids, formula_ids, misconception_id, category, intent, student_input_bn, student_input_banglish, context_bn, expected_response_bn, hints_bn, explanation_bn, requires_calculation, difficulty_level, book_page, split, split_group_id, source_type, review_status`

- `category`: same enum as `error_category` (§3.5)
- `intent` ∈ `concept_explanation, calculation_help, hint_request, misconception_correction, unit_explanation, real_world_connection, step_by_step_solution`
- `expected_response_bn`: asks before it tells — a guiding question or redirect, never the final answer (spec §6.9)
- `hints_bn`: list of exactly 3 progressive hints
- `student_input_banglish`: the same message as a student would type it in Roman script (`durotto ar soron ki ek?`)
- `split` ∈ `train, validation, test` — assigned by build.py from `split_group_id` (agents leave empty)
- `split_group_id`: same id for paraphrases of the same underlying question (`G_PHY_CH02_001`), so they never land in different splits
- build.py also fails when two different groups hold nearly the same text, and keeps at least one training group for every misconception

### 3.11b `why_reasoning.json` — list; sample answers to the "কেন?" box (all mission challenges)
`reasoning_id, chapter_id, challenge_id, student_answer, answer_correct, reasoning_label, reasoning_bn, reasoning_banglish, misconception_id, error_category, concept_ids, feedback_bn, split, split_group_id, source_type, review_status`

- `student_answer`: what the student submitted (a number with or without unit, or ক/খ/গ/ঘ)
- `answer_correct`: computed by build.py from `answer_verification`; leave it null in the source
- `reasoning_label` ∈ `sound` (right reason), `flawed` (wrong reason; the answer can still be right), `vague` (no reason given)
- Only `flawed` rows carry an `error_category`; `misconception_id` is empty when no registered misconception fits
- `feedback_bn`: what Bondhu Bot could reply; for a flawed reason it asks, it does not tell
- `split_group_id` is shared with `bondhu_bot` when both express the same idea, so one idea gets one split across both files; the group (and the `misconception_id`) may belong to another chapter
- Splits are decided from `bondhu_bot` first, so adding rows here never moves a bot row

### 3.11c `hint_ladders.json` — list; mission hints for one student's mistake
`ladder_id, chapter_id, challenge_id, wrong_value, misconception_id, hints_bn, source_type, review_status`

- For a known wrong answer: `ladder_id` = `<challenge_id>_<wrong_value>`, one hint about that exact mistake
- For a misconception: `ladder_id` = `<misconception_id>`, two hints, a gentle one and a sharper one that states the rule. Any question may show them, so they carry no numbers from one question
- The third hint always comes from the question itself (`hint_3_bn`). No hint gives the final answer
- Edit this file by hand, then run `export_app_json.py --sync-app`

### 3.12 `textbook_errata.csv` (new)
`errata_id, chapter_id, book_page, pdf_page, location_bn, textbook_says, correction, issue_type, severity, action, affected_ids, note`

- `issue_type` ∈ `typo, calculation, inconsistency, ambiguity, outdated_or_unrealistic, wrong_concept, figure_numbering`
- `severity` ∈ `minor, major`; `action` ∈ `corrected, omitted, kept_with_note`

### 3.13 `reference_tables.json` (new, small)
`table_id, chapter_id, title_bn, columns_bn, rows, book_page, pdf_page, source_type, review_status` — SI base units, SI prefixes, defining constants (Ch 1).

## 4. Cross-reference rules (enforced)

Every ID in any `*_ids` / `refers_to` / `verification_id` / `errata_id` field must exist. Every `auto` question and every numerical/mcq challenge has exactly one verification entry pointing back to it. Every formula's `test_values` satisfies `machine_expression`. Every numerical verification's `calc` reproduces `expected_value`.
