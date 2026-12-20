# Biggan Bari — Physics datasets, Chapters 1–4 (v0.1, 12 Dec 2026)

Built from the NCTB SSC পদার্থবিজ্ঞান (Class 9–10) Chapters 1–4, read page by page from the scanned PDFs (126 pages).

**Status: AI-drafted and AI-checked. Not yet checked by a physics teacher.** Every row carries `review_status`; nothing is `teacher_verified` yet.

## Files

| File | Rows | What it is |
|---|---|---|
| `textbook_inventory.csv` | 131 | Every section, worked example, activity and exercise set, with `coverage_status` (what was included or left out, and why) |
| `concept_registry.csv` | 68 | Essential concepts with book definitions, simple explanations and Bangladeshi examples |
| `formula_registry.csv` | 48 | Formulas with symbols, units, dimensions, sign conventions and a machine-checkable form |
| `folafol_jachai.csv` | 119 | Question bank: all textbook MCQs, short and creative questions (split into parts), worked examples, and new reasoning questions |
| `answer_verification.json` | 123 | The single place where correct answers live: accepted forms, tolerances, solution steps, known wrong answers and why |
| `misconception_registry.csv` | 39 | Common wrong ideas, each tied to a concept, questions and a corrective hint, with its evidence level |
| `mission_scenes.json` | 21 | One Bangladesh-themed mission per chapter (entry, main and exit scenes) |
| `mission_challenges.csv` | 59 | Challenges inside the scenes, with 3 progressive hints each |
| `virtual_lab_experiments.json` | 5 | Only the textbook's অনুসন্ধান activities: ১.০১, ২.০১, ২.০২, ২.০৩, ৪.০১ (Chapter 3 has none) |
| `virtual_lab_parameters.csv` | 35 | Sliders and values for those labs, with ranges and the simulator's ground-truth rules |
| `bondhu_bot.jsonl` | 343 | Tutoring examples: student message (Bangla + Banglish), a reply that asks before it tells, 3 hints, category, and a train/validation/test split (280/35/28, no paraphrase leaks across splits) |
| `why_reasoning.json` | 447 | Sample answers to the "কেন?" box, at least 7 for each of the 59 mission challenges (right ideas behind a wrong answer and short reasons were added 20 Dec 2026): right reasons, wrong reasons (also behind right answers) and empty ones, each with feedback and the same split rule |
| `textbook_errata.csv` | 43 | Every textbook mistake found, what we changed, and why |
| `reference_tables.json` | 3 | SI base units, SI prefixes, the seven defining constants |

The column definitions, ID rules and allowed values are in `SCHEMA.md`.

## How accuracy was protected

1. **Code computes every numeric answer.** Each numeric answer has a `calc` block; `build.py` recomputes it and fails if the stated answer disagrees beyond its shown decimals. Each formula has `test_values` that must satisfy it.
2. **The checks were shown to fail.** `python3 build.py --selftest` plants five faults (½at instead of ½at², the book's 26.8 m/s, a wrong scientific-notation answer, and others) and confirms each is caught.
3. **Cross-checks:** every ID link resolves, every auto-graded question has exactly one answer entry, no value is both accepted and listed as wrong, Bangla student inputs are in Bangla script, labs come only from অনুসন্ধান activities.
4. **Independent reading:** two separate AI sessions reviewed the data against the page images (59 findings, 5 of them must-fix). Fixing sessions re-checked each finding before applying it (59 applied, 0 refuted). A further separate session then checked the fixes in the built files: 54 correct, 5 with small leftovers (a hint mentioning a field instead of a pond, a stray formula link, a "gm" symbol, an outdated explanation line, a hint repeating the previous one) plus 4 bot hints that still stated the answer. Those last fixes are in `gen/final_fixes.py`. They pass all build checks but no separate session has re-read them. These are in-project AI readings, not an outside review.
5. **Textbook errors fixed and logged** (`textbook_errata.csv`), for example: 1 mile = 1.609 km (the book's 26.8 m/s), MCQ with a missing ², "doubling KE needs 4× energy" (it's doubling the speed), friction "opposes the applied force" (it opposes relative sliding), Higgs boson 2012 not 2013, "gm" → g as the gram symbol, space-station height 100 km → 400 km. The force-strength ratios in Chapter 3 contradict each other, so the numbers were left out and only the order of the four forces kept.
6. **Provenance on every row** (`source_type`): textbook verbatim, textbook-derived, computed, teaching inference, research-cited, or creative. Mission scenes keep real facts (with source URL and how it was read) separate from invented learning values.

## What a teacher should check first

- `textbook_errata.csv` rows with `issue_type = ambiguity`: the readings we chose for unclear creative questions (Ch2 CQ1, Ch3 CQ2, Ch4 CQ2).
- Misconceptions with `evidence_source = pedagogical_inference`: these are teaching judgement, not measured student data. No Bangladesh-specific misconception study was found.
- Mission facts marked `search-summary` (e.g. Kaptai 230 MW, Padma 41 spans): the page itself wasn't read.
- Lab ground-truth rules not in the book (rolling marble a = (5/7) g sinθ).

## Student-style sentences (18 Dec 2026)

`gen/expand_student_sentences.py` added 234 `bondhu_bot` rows (6 per misconception), 7 misconceptions and the 447 `why_reasoning` rows. The sentences are **written by AI in a student's voice, not collected from students**, so a score on this test split shows how the model does on our own wording, not on real students. Replace or extend them with real (consented) student sentences after the pilot.

## Rebuild

```
python3 gen/gen_ch01.py && python3 gen/gen_ch0{1,2,3,4}_play.py   # only if you edit a generator
python3 gen/final_fixes.py    # last review fixes (safe to re-run)
python3 gen/stage0_roadmap_fixes.py      # evidence tiers etc. (run before the next line)
python3 gen/expand_student_sentences.py  # student sentences, 7 misconceptions, why_reasoning (safe to re-run)
python3 build.py --selftest   # prove the checks can fail
python3 build.py              # validate and regenerate out/
```

## Tools used

Team members planned the datasets, chose their scope, fields and rules, and decided what went into the app. Claude (Anthropic) helped with reading the textbook pages, drafting, research and checking. Research sources are listed in the research report "Bangladesh physics dataset context".
