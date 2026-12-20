An in-project reading by a separate AI session. It is not an outside review.

# Confirmation of fixes: Physics Ch 1–4 (review_ch01_02.md, review_ch03_04.md)

Date: 2026-12-12. I read the shipped files in `out/` only. I edited no data file and did not run `build.py`. My helper scripts are in /tmp/cf and are read-only.

## How I checked

- I looked up every finding's affected row(s) in `out/` by ID and compared them with the finding, the fix log and the physics.
- I scanned all 123 verification entries for any value that is both in `accepted_alternatives` and in `common_wrong`, and listed every `%` answer to confirm one decimal policy.
- I stress-tested the new vernier M/V rule (Ch1 L01 P07/P08) on 42,603 cases (n = 10, 20, 50; true_dim 8.00–150.00 mm). There were 0 violations of 0 ≤ V < n, of M ≤ k·VC < M + S, and of |reading − true| ≤ VC/2.
- I recomputed Ch2 L01 P05/P06 defaults: t = √(2/0.7) = 1.690 s and v = 0.592 m/s. Both match.
- I grepped all `out/` files for the corrupted `m/s` + U+09BC (0 hits), for the old friction sentence (now only in errata E13 and in M007's quote of the book), for present-tense Rooppur claims (none), and for Roman-script `student_input_bn` (0 rows).
- Bot rows: I counted identical hint/response sets per group, checked that every row has exactly 3 hints and that no `student_input_bn` equals its Banglish, then spot-read 15 random rows (seed 20261212).
- Nit spot-check: the task asked for 10. I checked all 36 nits.

## Verdict counts

| verdict | must_fix | should_fix | nit | total |
|---|---|---|---|---|
| fixed correctly | 5 | 16 | 33 | 54 |
| fixed, but the fix is wrong or adds a new error | 0 | 2 | 3 | 5 |
| not fixed | 0 | 0 | 0 | 0 |

## Ch 1–2 findings

| finding id | verdict | note |
|---|---|---|
| PHY_CH01_V009 (must) | fixed correctly | "০.০৭১" was removed. 0.071 stays only in common_wrong. |
| PHY_CH01_V510 (must) | fixed correctly | "0.025" was removed from accepted. All 10 `%` answers in Ch1 and Ch4 now accept only percent forms. |
| PHY_CH02_V013 (should) | fixed correctly | "12 km/h" is accepted and the conflicting common_wrong "12" was dropped. V014 ("9 km/h") follows the same rule, and so do V503/V509/V510. |
| PHY_CH01_C016 + errata (should) | fixed correctly | C016 now says ২০১২ (4 July, CERN). E07 records that the book has 2013, with 2013 as the confirmation and Nobel year. |
| Ch1/Ch2 bot replies (B005, B008, B010, B017, B024, B026; Ch2 B009, B011, B016, B019, B021, B026) (should) | fixed correctly | Every listed row now has a reply that fits its own input, and CH01_B017 is now conceptual_misunderstanding. One row in the same group was missed: PHY_CH02_B017 still opens with "দুটো লেখাই আসলে ঠিক হতে পারে!", but the student never mentioned two forms. That reply fits B018, not B017. |
| Roman student_input_bn (11 rows) (should) | fixed correctly | 0 Roman inputs remain in any chapter, and no row has student_input_bn equal to its Banglish. CH01_B011 was also rewritten in Bangla words. |
| PHY_CH02_B017 hint 3 (should) | fixed correctly | Hint 3 now stops at "a = −1500²/(2 × 0.1) — হিসাবটা করে চিহ্নসহ লেখো". |
| PHY_CH01_CH012 hint 3 (should) | fixed, but adds a new error | Hint 3 no longer names option গ. But it says "মাঠের বাহু কয়েক মিটার লম্বা" while the question asks about a school **pond** (পুকুর), which is usually tens of metres long. Replace "মাঠের বাহু" with "পুকুরটি" and "কয়েক মিটার" with "কয়েক দশ মিটার". |
| PHY_CH01_L01_P08 (+P07) (should) | fixed correctly | Rule: k = round(true_dim/VC); M = floor(k·VC/S)·S; V = k − round(M/VC). V max is 49. It passes the 42,603-case test, including 52.97 mm. |
| PHY_CH02_C014 (should) | fixed correctly | Instantaneous speed equals the magnitude of instantaneous velocity. The averages are equal only for straight-line motion with no reversal. |
| PHY_CH01_V005 (should) | fixed correctly | why_bn now says 15 − 0.5 = 14.5, giving 3.45 % ≈ option গ 3.44 %. |
| PHY_CH02_V007 (should) | fixed correctly | "80000 s" is now explained as t = s/a. "160000" (no square root) is still right: t² = 2s/a = 160000. |
| Ch1 section "১.৮" errata (should) | fixed correctly | E08 is added (typo, corrected), and I012 has section ১.৪. |
| "1 gm" symbol (I028/C012, CH003) (nit) | fixed, but leaves a new inconsistency | E09 is added, C012/I028 contain no "gm", CH003's option is now "m, g, h" and hint 3 says "g (গ্রাম)". But PHY_CH01_V503's common_wrong for option গ still says "ভরের SI একক kg, gm নয়" while option গ now reads "g". Change it to "g নয়". |
| PHY_CH01_C014 & M008 (nit) | fixed correctly | ×2/×3 now applies only for equal relative errors per side; otherwise the errors add. |
| PHY_CH01_Q006 (nit) | fixed correctly | It is now textbook_derived. |
| PHY_CH01_C010 (nit) | fixed correctly | definition_source is now paraphrased. Small leftover: the row's source_type is still textbook_verbatim. |
| PHY_CH01_T03 (nit) | fixed correctly | It is now textbook_derived. |
| PHY_CH01_V501 (nit) | fixed correctly | 40 spans, with 42 piers and 41 spans. It uses Latin digits. |
| PHY_CH01_V508 (nit) | fixed correctly | misconception_id is cleared. |
| PHY_CH01_V010 (nit) | fixed correctly | "0.21" was removed. |
| PHY_CH01_V014 (nit) | fixed correctly | The caret form is gone. The alternatives are "2.5 × 10⁻⁴ m", "0.00025 m" and "2.5e-4". |
| PHY_CH01_L01_P11 (nit) | fixed correctly | The bound is now 1.5·VC/min_dim. "+ সামান্য ছাড়" is not machine-checkable, so give it a number. |
| PHY_CH02_L01_P05/P06 (nit) | fixed correctly | Defaults are 1.69 s and 0.59 m/s, which I confirmed. |
| PHY_CH02_F005/F006/F009/F010 (nit) | fixed correctly | Each formula has its own sign note. For F005, a comes out negative and is not substituted. |
| PHY_CH02_C019 (nit) | fixed correctly | The name is "মাধ্যাকর্ষণজনিত ত্বরণ (g)", with অভিকর্ষজ ত্বরণ as a synonym. |
| PHY_CH02_Q024 (nit) | fixed, but leaves a contradiction | model_answer_bn is right (it says the tangent, then the path curves down). But explanation_bn in the same row still lists "সরলরেখায় ছুটে যাওয়া" as the expected point. Change it to "স্পর্শক বরাবর ছুটে যাওয়া, পরে নিচে বেঁকে যাওয়া". |
| PHY_CH02_Q017 / E06 (nit) | fixed correctly | The assumption (the cow is at the bus stand, 300 m away) is in both. I re-checked the physics: t = 400 s, v = 20 m/s, stopping distance = 280 m < 300 m. |
| PHY_CH02_V011 (nit) | fixed correctly | It is now 177.15. |
| PHY_CH02_V503, B025, B026 (nit) | fixed correctly | misconception_id is cleared in all three. |
| PHY_CH02_V509 (nit) | fixed correctly | It now says "t = s/v এর বদলে s × v". |
| PHY_CH02_M008 (nit) | fixed correctly | It now covers negative a speeding up motion in the negative direction. |

## Ch 3–4 findings

| finding id | verdict | note |
|---|---|---|
| R01 (must) | fixed correctly | The sign is consistent everywhere. F002: Δp = p′ − p = −2mv, with \|Δp\| = 2mv, and test residual 0. Q021 explanation: −2, magnitude 2. V011 accepts 2 and −2 (and "−2 kg m/s", "-2 kg m/s"), and its sign conventions list both. M008: Δp = −2mv (magnitude 2mv). Bot B016/B017 hints use m(v − u) = 0.1 × (−10 − 10) without giving the result. E12 is kept_with_note. Neither 2 nor −2 appears in V011's common_wrong. CH009/V509 (the catch) also accepts ±4.8. Small wording point: F002's symbol v means speed, but its sign note uses v as final velocity in m(v − u). |
| R02 (must) | fixed correctly | C014: friction opposes relative motion or the tendency to move. It adds the walking example (friction acts forward on the foot). F012: opposes slipping or its tendency. I019's summary was updated. E13 is wrong_concept, corrected, affecting C014/F012/M007. The old sentence now survives only as the book quote in E13 and M007. |
| R03 (must) | fixed correctly | M006 reads 8.68 m/s². There are 0 U+09BC-after-"m/s" hits in all of out/. |
| R04 (should) | fixed correctly | E14 is added. Q027 errata_id = E14, origin textbook_example. |
| R05 (should) | fixed, but leaves a stale link | CH008 now uses rolling resistance (0.02 × mg), and F013 is gone from CH008/V508. calc gives (500 − 196)/1000 = 0.304. But SC03's formula_ids still list PHY_CH03_F013 (kinetic friction), and no SC03 challenge uses it. Remove F013 from SC03. |
| R06 (should) | fixed correctly | Ch4 Q006 is justification / self_assessed with no options and an empty verification_id. V006 no longer exists. The model answer explains (i) against (ii)/(iii). E06 is corrected. Small leftover: I028's summary still says every answer is in the verification table. |
| R07 (should) | fixed correctly | V029, V504 and V514 now accept only percent forms. |
| R08 (should) | fixed correctly | Hint 3 of B029, B007, B008 and B009 asks for the last step and does not state 4 m/s or "4 গুণ". |
| R09 (should) | fixed correctly | The named rows (Ch3 B005, B008, B013, B019, B024; Ch4 B005, B006, B020, B021, B024, B027) now have hints that fit. The five remaining shared pairs (Ch3 B011/12, B016/17, B023/24; Ch4 B013/14, B022/23) fit both paraphrases. |
| R10 (should) | fixed correctly | All 11 rows are in Bangla script. |
| R11 (nit) | fixed correctly | Ch3 Q006 and Ch4 Q015–Q018 are textbook_derived. |
| R12 (nit) | fixed correctly | Q016–Q018 are textbook_exercise with no errata. E09 affects only Q019/Q020. |
| R13 (nit) | fixed correctly | This is the variant: textbook_example + E02. It is acceptable. |
| R14 (nit) | fixed correctly | C014 is p. 89 / PDF 28. E01's location is 68–69. Ch4 I014 is p. 108 / PDF 11. |
| R15 (nit) | fixed correctly | E11 now has 8.17 g with its source. |
| R16 (nit) | fixed correctly | It now says "হরে M + m". |
| R17 (nit) | fixed correctly | It is now pedagogical_inference. |
| R18 (nit) | fixed correctly | No present-tense "চলছে" or "তৈরি হচ্ছে" remains for Rooppur. B012 and C014 say "পরীক্ষামূলক পর্যায়ে". |
| R19 (nit) | fixed correctly | The SC02 note says these are general highway limits, not verified for the expressway. |
| R20 (nit) | fixed, but the hints no longer progress | CH016 is fine. In CH003, hint 3 ("তৃতীয় সূত্রে দুই বলের মান নিয়ে কী বলা আছে? সেখানে কি কোনো বস্তুর ভরের কথা আছে?") nearly repeats hint 2, so hint 3 adds nothing. |
| R21 (nit) | fixed correctly | There is one "15" entry naming both causes. |
| R22 (nit) | fixed correctly | It is now `m*(u - v)` = 4.8. |
| R23 (nit) | fixed correctly | Every machine variable in F003/F004/F005/F007/F009 has its own symbol row. |
| R24 (nit) | fixed correctly | Quantities in Ch4 I004, I023, C014, Q010 and the SC04 fact use Latin digits. The remaining Bangla digits are section numbers and rubric marks, which is allowed. |
| R25 (nit) | fixed correctly | The keys are now Ch3 CH013 খ, CH014 ঘ; Ch4 CH008 গ, CH011 খ, CH016 ঘ. common_wrong no longer contains any key. 0 of 16 Ch4 play feedbacks are generic. |
| R26 (nit) | fixed correctly | It now says "বাংলাদেশ জাতীয় ইমারত নির্মাণ বিধিমালা (BNBC)". |
| R27 (nit) | fixed correctly | It uses "কন্ট্রোল রড (নিয়ন্ত্রণ দণ্ড)" throughout. |

## Bondhu Bot spot-check: 15 random rows

Rows: CH01 B002, B011, B013, B017, B021; CH02 B009, B011, B013; CH03 B011, B018, B027; CH04 B002, B003, B009, B021.

- **Does the reply fit its own student_input_bn?** Yes, in 15 of 15.
- **Does the reply give the final answer?** No, in 15 of 15. Each reply asks a guiding question.
- **Are the 3 hints progressive (idea, then step, then setup)?** Yes, in 15 of 15. In 4 rows, though, hint 3 states the answer:
  - CH01_B011 and B013 (and B012, which shares the hints): "0.01 × 0.01 = 0.0001 = 10⁻⁴". This is the answer to "is 1 cm² = 0.01 m²?".
  - CH01_B002: "মাত্রা সবসময় LT⁻¹".
  - CH03_B027: "kg m s⁻² — এর নাম নিউটন". For a pure "why" question this is borderline.

  Rewrite the CH01_B011–B013 hint 3 so it stops at "0.01 × 0.01 = ?".

## Other things I noticed (not in the review findings)

1. **The same number is both accepted and flagged, separated only by its unit** (the same pattern as finding PHY_CH02_V013):
   - PHY_CH03_V502: accepts "1.5 m/s²", common_wrong "1.5 m/s".
   - PHY_CH03_V506: accepts "0.2 m/s²", common_wrong "0.2 m/s".
   - PHY_CH04_V509: accepts "350 MWh", common_wrong "350".
   - PHY_CH02_V009: accepts "মন্দন 0.0894 m/s²", common_wrong "0.0894".

   These rows are only safe if the grader compares units and words, not just numbers. Either make that rule explicit, or move these to partial-credit rules.
2. **PHY_CH02_B017 reply** does not fit its input. See the bot row above.
3. **Ch3 still writes "100 gm"** (Q021, V011, B018, I-rows). This is the book's usage and it has the same SI-symbol issue as Ch1 E09. Optional: log it for Ch3.
