# Fix log — review_ch03_04.md

Applied by the drafting side, 2026-12-12. Each finding was re-checked against the data, the page images, or by calculation before it was applied. These are AI fixes and have not yet been read by another session.

Where the fixes live:
- Core edits: `review/apply_core_fixes_ch03_04.py`. It has already been run once and must not be run again.
- Play edits: `gen/fix_ch03_play.py` and `gen/fix_ch04_play.py`. The generators `gen/gen_ch03_play.py` and `gen/gen_ch04_play.py` call them, and small string fixes were made in the generators directly.
- `build.py --chapter 3/4`, the full check and the selftest all pass.

| finding | decision | what changed / why |
|---|---|---|
| R01 | applied | F002 now reads Δp = p′ − p = −2mv, with magnitude 2mv (test_values dp = −2). V011 accepts both conventions: accepted_sign_conventions holds "−2 kg m/s (Δp = m(v − u), ফেরার দিক ঋণাত্মক ধরলে)" and "2 kg m/s (মান)", and alternatives include −2. I rewrote the Q021 explanation and hint 2. M008 now gives "Δp = −2mv (মান 2mv)". New errata E12 (kept_with_note) records the book's p − p′ order. Bot rows B016–B018 were already consistent. |
| R02 | applied | C014 definition replaced with "ঘর্ষণ বল দুটি তলের মধ্যে আপেক্ষিক গতি বা গতির প্রবণতার বিপরীতে ক্রিয়া করে।" (paraphrased, textbook_derived), plus a sentence on walking. F012 sign_convention fixed. The inventory summary is fixed too. New errata E13 (wrong_concept, minor, corrected). I confirmed the book's own wording on p.৮৯ (PDF 28). |
| R03 | applied | `m/s়` replaced with `m/s²` in M006 (in the generator). |
| R04 | applied | Confirmed on p.৮৭ (PDF 26): "তোমার ওজন 50 kg". New errata E14 (typo, corrected). Q027.errata_id is set to E14. |
| R05 | applied | I kept the wheeled trolley and treated 0.02 as rolling resistance (আবর্ত ঘর্ষণ = 0.02 × mg). F013 (kinetic friction) is removed from CH008/V508. The question text, hints, steps, feedback and SC03 storyline/description are updated. The answer, 0.304 m/s², is unchanged and recomputed by calc. |
| R06 | applied | Ch4 Q006 is now `justification`, `self_assessed`, with no options. The book's question and options sit in scenario_bn, and the model answer explains (i) against (ii)/(iii). V006 is removed. E06 action is set to corrected. |
| R07 | applied | Fraction alternatives removed from V029 (0.6561) and from V504 and V514 (0.15, 0.7). |
| R08 | applied | B029, B007 and B008 hint 3 no longer give the final value. B009 got new, fitting hints. |
| R09 | applied | Row-specific hints, and where needed explanations, written for Ch3 B002, B004, B005, B007, B008, B009, B010, B013, B015, B018, B019, B022, B026, B028 and Ch4 B001, B002, B003, B005, B006, B007, B008, B009, B010, B011, B012, B016, B018, B020, B021, B024, B025, B027, B029. Five pairs still share hints because the hints genuinely fit both paraphrases: Ch3 B011/B012, B016/B017, B023/B024; Ch4 B013/B014, B022/B023. |
| R10 | applied | All 11 Roman `student_input_bn` rows (Ch3 B024; Ch4 B003, B006, B009, B014, B016, B018, B021, B023, B027, B029) rewritten in Bangla script. A check now finds 0 Roman inputs. |
| R11 | applied | Ch3 Q006 and Ch4 Q015–Q018 source_type changed to textbook_derived. |
| R12 | applied | Ch3 Q016–Q018 origin changed to textbook_exercise with errata_id cleared, and E09's affected_ids narrowed to Q019 and Q020. |
| R13 | applied (variant) | Q026 origin set to `textbook_example` with errata_id E02, not `new`, because it is still the book's worked example, corrected. |
| R14 | applied | C014 page changed to 89/28. E01 location now says pages ৬৮–৬৯. Ch4 I014 page changed to 108/11. |
| R15 | applied | E11 now records 8.17 g (Numista/Wikipedia, read-directly) and that the book's 8 g is about 2% low. |
| R16 | applied | F011 common_error now says "হরে M + m না নিয়ে শুধু m নেওয়া।" |
| R17 | applied | M005 evidence_source changed to pedagogical_inference, and evidence_ref reworded. |
| R18 | applied | Ch4 C011 and C014 examples, CH011 hint 3 and B012 explanation now say "প্রথম ইউনিট পরীক্ষামূলক পর্যায়ে; 10 মাসের ট্রায়ালের পর পূর্ণ ক্ষমতা". No row claims the plant is running now or at full power. |
| R19 | applied | SC02 simulation_values_note_bn now says the limits are BRTA 2024 general highway limits and were not verified for this expressway. |
| R20 | applied | CH003 and CH016 hint 3 rewritten so they don't name the keyed option. |
| R21 | applied | V013 now has one "15" entry naming both causes. "15 J" removed. |
| R22 | applied (not a defect) | build.py's SAFE list already allows abs, so the check worked. Changed to `m*(u - v)` anyway for schema conformity. |
| R23 | applied | F003, F004, F005, F007 and F009 now have one symbol per entry, with symbol_var (m1, m2, u1, u2, v1, v2, G, M). |
| R24 | applied | Latin digits for quantities in Ch4 I004 (10 তলা), I023, C014, Q010 (3টি) and SC04 fact (10 মাসের). |
| R25 | applied | MCQ keys spread out: Ch3 CH013 → খ, CH014 → ঘ; Ch4 CH008 → গ, CH011 → খ, CH016 → ঘ. common_wrong letters were remapped to match. Every Ch4 play feedback now names the answer or the final step. |
| R26 | applied | Name changed to "বাংলাদেশ জাতীয় ইমারত নির্মাণ বিধিমালা (BNBC)" in the generator's lab note. |
| R27 | applied | B024 uses "কন্ট্রোল রড (নিয়ন্ত্রণ দণ্ড)" throughout. |

**Totals:** 27 applied (2 as variants) and 0 refuted.

**Not done:** no second session has read these fixes. Chapter 1–2 files were not touched.
