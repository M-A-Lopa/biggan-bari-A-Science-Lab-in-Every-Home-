An in-project reading by a separate AI session. It is not an outside review.

# Review: Physics Ch 1–2 source files (phy_ch01_core/play, phy_ch02_core/play)

Date: 2026-12-12. Reviewer: separate Claude session, adversarial read. No data file was edited.

## What I did

- Read SCHEMA.md.
- Re-evaluated every `calc` block in all four files (14 + 12 + 14 + 15 verification entries) with Python. All 30 numerical `calc` blocks reproduce `expected_value` within tolerance. I checked by hand that the given values in each `calc` match the numbers in the question/challenge text. They match in every entry.
- Checked every MCQ key (Ch1 Q001–Q006, CH003, CH006, CH012; Ch2 Q001–Q005, CH002, CH004, CH008, CH015) and every `common_wrong` value I could recompute.
- Compared the book pages for: Ch1 pp. 8–12, 14–16, 18, 20–23, 25–31; Ch2 pp. 38, 39, 41–43, 47–51, 54–55, 59–61.
- Checked every mission `real_world_facts` value and access label against `research_notes/.../infrastructure_facts.md`. All 12 facts (Ch1 SC01; Ch2 SC01, SC02, SC04) match the notes in value, source and access label. I found no invented facts.
- Checked all 9 Ch2 errata and 6 Ch1 errata against the pages (except Ch2 E08, see "Not checked").
- Read all 52 Bondhu Bot rows, all 16 misconceptions, all 27 challenges, all labs and lab parameters.
- Scanned all display text for `^`/`**` and for Bangla digits used as quantities.

## Summary

| Severity | Count |
|---|---|
| must_fix | 2 |
| should_fix | 11 |
| nit | 19 |
| **Total** | **32** |

No wrong MCQ key, no wrong numerical answer and no `calc`/question mismatch was found. The physics answers are sound. Most problems are in the grading metadata, the Bondhu Bot rows, and textbook errors that were not logged.

## Findings

| id | file | field | severity | what is wrong | evidence | suggested fix |
|---|---|---|---|---|---|---|
| PHY_CH01_V009 | phy_ch01_core.json | accepted_alternatives vs common_wrong | must_fix | `accepted_alternatives` contains "০.০৭১" (= 0.071), but `common_wrong` lists "0.071" as wrong ("100 দিয়ে গুণ করা হয়নি"). The question asks for শতকরা. The same answer is both accepted and flagged as wrong. | Q019 asks "আপেক্ষিক ত্রুটি শতকরা কত?"; expected 7.14 % | Remove "০.০৭১" from accepted_alternatives. |
| PHY_CH01_V510 | phy_ch01_play.json | accepted_alternatives vs common_wrong | must_fix | `accepted_alternatives` contains "0.025", and `common_wrong` lists "0.025" ("শতকরায় রূপান্তর করা হয়নি"). Same conflict as V009. | CH010 asks "শতকরা আপেক্ষিক ত্রুটি"; expected 2.5 % | Remove "0.025" from accepted_alternatives. Use one policy for all percent questions (see also V010 accepting "0.21"). |
| PHY_CH02_V013 | phy_ch02_core.json | accepted_alternatives vs common_wrong | should_fix | Accepts "12 km/h", but `common_wrong` value "12" says "km/h এ উত্তর দেওয়া, m/s চাওয়া হয়েছে". A grader that matches the number will both accept and reject it. V014 has the same pattern ("9 km/h" accepted). | Q027 asks "গড় দ্রুতি কত?" (no unit stated in question); expected 3.33 m/s | Decide one rule. If any correct unit is fine, drop the common_wrong "12". If m/s is required, remove "12 km/h" and "9 km/h". |
| PHY_CH01_C016 (+ errata) | phy_ch01_core.json | explanation_bn; errata | should_fix | It says the Higgs boson was "২০১৩ সালে পরীক্ষাগারে শনাক্ত". CERN announced the discovery on 4 July 2012. The book's error (p. 9) is copied into student text and not logged. | Book p. 9: "2013 সালে পরীক্ষাগারে হিগস বোজনকে শনাক্ত করার…" | Write "২০১২ সালে শনাক্ত (২০১৩ সালে নিশ্চিত করা হয়)". Add errata PHY_CH01_E07 (outdated_or_unrealistic/inconsistency, minor, corrected). |
| PHY_CH01_B005, B008, B010, B017, B024, B026; PHY_CH02_B009, B011, B016, B019, B021, B026 | phy_ch01_play.json, phy_ch02_play.json | expected_response_bn | should_fix | Each `split_group_id` copies one `expected_response_bn` to all its paraphrases. Many replies then answer things the student never said. B008 ("ভার্নিয়ারের দাগ সংখ্যা কি সরাসরি যোগ করব?") gets "প্রধান স্কেল পাঠ 24 mm ঠিক ধরেছ!". B026 ("ন্যূনাঙ্ক বের করতে পারছি না") gets "পিচটা ঠিক মনে রেখেছ". B017 ("দৈর্ঘ্যে 10% ত্রুটি হলে ক্ষেত্রফলেও তো 10%") gets a reply about decimal vs শতকরা. Ch2 B011 ("gor beg ar gor druti er formula ki ek?") gets "3.33 m/s হলো গড় দ্রুতি — ওটা একদম ঠিক হিসাব!". Ch2 B021/B019 get "সূত্রটা একদম ঠিক বেছেছ". A model trained on this learns to praise steps the student did not take. | Compare student_input_bn with expected_response_bn in the listed rows | Write a reply for each row that fits its own input. Keep the shared hints if they fit. For CH01_B017, also change category to conceptual_misunderstanding. |
| PHY_CH02_B005, B008, B011, B013, B016, B018, B021, B023, B024, B026; PHY_CH01_B010 | phy_ch02_play.json, phy_ch01_play.json | student_input_bn | should_fix | `student_input_bn` is in Roman script (Banglish), the same as `student_input_banglish`. CH01_B010 is half Roman ("vernier dhrubok mane ki? S আর n…"). The Bangla-script version is missing for 11 rows. | e.g. CH02_B005 student_input_bn = "tvoron er unit ki" = student_input_banglish | Put Bangla script in student_input_bn ("ত্বরণের একক কী?") and keep the Roman text only in student_input_banglish. |
| PHY_CH02_B017 (group G_PHY_CH02_007: B017–B019) | phy_ch02_play.json | hints_bn[2] | should_fix | Hint 3 gives the final answer: "a ঋণাত্মক আসবে — মানে মন্দন 11,250,000 m/s²". This is the answer to Q020. | Spec §6.9 / schema §3.8: hints never give the final number | Stop at the setup: "a = −1500²/(2 × 0.1) — হিসাব করে চিহ্নসহ লেখো।" |
| PHY_CH01_CH012 | phy_ch01_play.json | hint_3_bn | should_fix | Hint 3 names the correct option: "বড় দূরত্বের জন্য লম্বা দাগ কাটা ফিতা" = option গ. That is the MCQ answer, not a hint. | options_bn[2] = "মিটার দাগ কাটা লম্বা ফিতা"; V512 key গ | Use something like "প্রতিটি যন্ত্র সর্বোচ্চ কত লম্বা জিনিস মাপতে পারে, তুলনা করো।" |
| PHY_CH01_L01_P08 | phy_ch01_core.json | lab_parameters calculation_rule | should_fix | `V = round((true_dim − M)/VC)` can give V = n when the fractional part is ≥ (n − 0.5)·VC. For example, true_dim = 52.97 mm and VC = 0.1 mm give V = round(9.7) = 10 = n. That breaks `validation_rule 0 ≤ V < n`, and the simulator shows a coincidence that cannot exist. M should roll over to 53, V = 0. | 52.97 − 52 = 0.97; 0.97/0.1 = 9.7 → 10 | Compute `k = round(true_dim/VC)`; `M = floor(k*VC/S)*S`; `V = k − M/VC`. Also set max_value to 49, not 50. |
| PHY_CH02_C014 | phy_ch02_core.json | explanation_bn | should_fix | "শুধু সরলরৈখিক গতিতে বেগের মান আর দ্রুতি সমান" is wrong as written. Instantaneous speed always equals the magnitude of instantaneous velocity. Only the averages differ, and even on a straight line they differ if the object turns back. | Physics: v = \|dr/dt\| always | "গড় বেগের মান আর গড় দ্রুতি সমান হয় শুধু তখন, যখন বস্তু দিক না বদলে সরলরেখায় চলে।" |
| PHY_CH01_V005 | phy_ch01_core.json | common_wrong[0].why_bn | should_fix | The explanation contradicts itself: "15 + 0.5 = 15.5 দিয়ে ভাগ করা হয়েছে (0.5/14.5 ≈ 3.45%)". Dividing by 15.5 gives 3.23 %. Option গ 3.44 % comes from 15 − 0.5 = 14.5. | 0.5/15.5 = 0.0323; 0.5/14.5 = 0.0345 | "15 − 0.5 = 14.5 দিয়ে ভাগ করা হয়েছে (0.5/14.5 ≈ 3.44%)". |
| PHY_CH02_V007 | phy_ch02_core.json | common_wrong[2] | should_fix | Value "80000 s" with why_bn "t = s/(½a) লেখা". But s/(½a) = 4000/0.025 = 160000, not 80000. 80000 = s/a. | 4000/0.025 = 160000; 4000/0.05 = 80000 | Change why_bn to "t = s/a লেখা (½ ও বর্গমূল দুটোই বাদ)". |
| PHY_CH01 (inventory I011; errata) | phy_ch01_core.json | errata (missing) | should_fix | The book prints the section as "১.৮ পদার্থবিজ্ঞানের উদ্দেশ্য" (after ১.৩.৫), but its subsections are ১.৪.১, ১.৪.২. The inventory silently stores ১.৪ with no errata row. Rule 5 requires every correction to be logged. | Book p. 11 heading "১.৮"; p. 12 "১.৪.১", "১.৪.২" | Add errata (figure_numbering/typo, minor, corrected, affected I011–I015). |
| PHY_CH01_I028 / C012 (errata) | phy_ch01_core.json | errata (missing) | nit | Book p. 23 uses "1 gm" as the gram symbol (SI symbol is g). The same non-SI symbol appears in CH003 options/hint 3 ("gm"). | Book p. 23 "1 gm বা 1 kg"; CH003 hint_3 "km, gm, minute" | Log a minor errata. In hint_3 write "g (গ্রাম)", or say that "gm" is not the correct symbol. |
| PHY_CH01_C014 & PHY_CH01_M008 | phy_ch01_core.json, phy_ch01_play.json | explanation_bn / correct_understanding_bn | nit | "দৈর্ঘ্যে ত্রুটি থাকলে ক্ষেত্রফলে তা প্রায় দ্বিগুণ এবং আয়তনে প্রায় তিন গুণ" holds only when each dimension has the same relative error. In the book's own box example (Q021), the lengths have 5 %, 10 % and 12.5 % error and the volume error is about 30 %, not 3 × 5 %. | p. 28 example; 0.5/10, 0.5/5, 0.5/4 | Add "প্রতিটি বাহুর আপেক্ষিক ত্রুটি সমান হলে". |
| PHY_CH01_Q006 | phy_ch01_core.json | source_type / question_bn | nit | Marked textbook_verbatim, but the stem adds "(আয়তাকার ব্লক: 7 cm × 4 cm × 6 cm) ও খ (গোলক, r = 3 cm)". The book's stem is "ক ও খ চিত্রের আয়তনের অনুপাত:" with a figure. | Book p. 30 | Set source_type = textbook_derived. |
| PHY_CH01_C010 | phy_ch01_core.json | definition_source | nit | Marked verbatim, but the text joins and rewords two sentences from p. 25. | Book p. 25 | Set definition_source = paraphrased, or copy the exact sentences. |
| PHY_CH01_T03 | phy_ch01_core.json | title_bn, rows | nit | Marked textbook_verbatim, but the book uses "ধ্রুব" (title "সাতটি ধ্রুবের…", "প্ল্যাঙ্কের ধ্রুব", "বোল্টজম্যান ধ্রুব", "এভোগাড্রোর ধ্রুব"). The dataset writes "ধ্রুবক". | Book p. 16 | Copy the book's words, or mark the table textbook_derived. |
| PHY_CH01_V501 | phy_ch01_play.json | common_wrong[1].why_bn | nit | 6000 = 40 spans × 150 m, but why_bn says "খুঁটির সংখ্যা ৪০ ধরে নেওয়া হয়েছে" (there are 42 piers). It also uses Bangla digits for quantities while the question uses Latin digits. | 40 × 150 = 6000 | "স্প্যান 40টি ধরা হয়েছে (খুঁটি 42টি, স্প্যান 41টি)". |
| PHY_CH01_V508 | phy_ch01_play.json | common_wrong[0].misconception_id | nit | A screw-gauge error ("42-কে সরাসরি mm") is linked to PHY_CH01_M003, which is about vernier coincidence. | M003 name "সমপাতন সংখ্যা সরাসরি যোগ করা" | Leave it empty or create a screw-gauge misconception. |
| PHY_CH01_V010 | phy_ch01_core.json | accepted_alternatives | nit | Accepts "0.21" for a শতকরা question. This is inconsistent with the V009/V510 policy above. | Q020 | Use one rule for decimal answers to percent questions. |
| PHY_CH01_V014 | phy_ch01_core.json | accepted_alternatives | nit | Contains "2.5×10^-4 m" (caret). This is fine as an input pattern, but rule 3 bans ^ in text, and this field may be shown as a model answer. | — | Keep it in a hidden input-match list, or write it as "2.5 × 10⁻⁴ m". |
| PHY_CH01_L01_P04–P11 | phy_ch01_core.json | lab_parameters | nit | P11's volume validation "relative error ≤ 3*VC/min_dim" is about twice as loose as the rounding bound (≤ 1.5·VC/min_dim). | Each reading has ±VC/2 error | Optional: use 1.5*VC/min_dim plus a margin for averaging. |
| PHY_CH02_L01_P05/P06 | phy_ch02_core.json | default_value | nit | Default t = 2.0 s and v_avg = 0.5 m/s do not match the parameter's own rule at the default L = 100 cm, h = 10 cm: t = √(2·1/((5/7)·9.8·0.1)) = 1.69 s, v_avg = 0.59 m/s. | Computation | Set defaults to 1.69 and 0.59, or note that they are placeholders. |
| PHY_CH02_F005, F006, F009, F010 | phy_ch02_core.json | sign_convention_bn | nit | The same boilerplate is pasted into every formula ("বই কখনো v² = u² − 2as লেখে…"), even into a = (v − u)/t, where a is computed, not substituted ("a ঋণাত্মক বসাও" makes no sense there). | — | Write a convention note for each formula. For F005: "বেগ কমলে হিসাবে a ঋণাত্মক আসবে।" |
| PHY_CH02_C019 | phy_ch02_core.json | concept_name_bn | nit | The book's term in Ch 2 is "মাধ্যাকর্ষণজনিত ত্বরণ" (pp. 48–50), and the definition quotes it. The concept name uses "অভিকর্ষজ ত্বরণ". | Book pp. 48–50 | Name it "মাধ্যাকর্ষণজনিত ত্বরণ (g)", with "অভিকর্ষজ ত্বরণ" as a synonym in the explanation. |
| PHY_CH02_Q024 | phy_ch02_core.json | model_answer_bn | nit | "সুতা ছেড়ে দিলে পাথরটি … সরলরেখায় ছুটে যাবে". With gravity the path curves downward. Only the horizontal motion is along the tangent. The bracketed caveat comes after the claim. | Book p. 42 says only "একটি নির্দিষ্ট দিকে ছুটে যাবে" | "ঐ মুহূর্তের গতির দিকে (স্পর্শক বরাবর) ছুটে যাবে; মাধ্যাকর্ষণের জন্য পথ নিচে বেঁকে যাবে।" |
| PHY_CH02_Q017 / E06 | phy_ch02_core.json | question_bn / errata correction | nit | The model answer assumes the cow is 300 m away (at the bus stand). The stem gives no distance, and neither the question's added assumption nor E06 states it. | Book p. 61 stem | Add "(ধরে নাও গরুটি বাসস্ট্যান্ডে ছিল)" to question_bn and to E06. |
| PHY_CH02_V011 | phy_ch02_core.json | common_wrong[1].value | nit | "177.17" for u²/g. The exact value is 41.667²/9.8 = 177.15 (177.17 = 2 × 88.585). This is within tolerance, but it is not what the stated error produces. | 1736.11/9.8 = 177.15 | Use 177.15. |
| PHY_CH02_V503, B025, B026 | phy_ch02_play.json | misconception_id | nit | These are linked to PHY_CH02_M004 ("দ্রুত চলা মানেই বেশি ত্বরণ"), but the error is mixing up maximum speed with average speed. That is a different idea. | M004 belief text | Leave misconception_id empty, or add a misconception "সর্বোচ্চ বেগ = গড় দ্রুতি". |
| PHY_CH02_V509 | phy_ch02_play.json | common_wrong[1].why_bn | nit | "v/s এর বদলে s × v বা উল্টো ভাগ করা হয়েছে" is garbled. The formula is t = s/v, and 480 = s × v. | 4.8 × 100 = 480 | "s/v এর বদলে s × v করা হয়েছে।" |
| PHY_CH02_M008 | phy_ch02_play.json | correct_understanding_bn | nit | incorrect_belief includes "ঋণাত্মক ত্বরণ মানেই সবসময় গতি কমা", but correct_understanding never addresses it (if the object moves in the negative direction, negative a means speeding up). | — | Add one sentence on this case or drop that part of the belief. |

## Errata check (claimed textbook errors)

| errata | real? | correction right? |
|---|---|---|
| CH01_E01 (10 মিলিমিটার → 10 mL) | Yes (p. 18) | Yes |
| CH01_E02 (Acceleretor) | Yes (p. 9) | Yes |
| CH01_E03 (MCQ 4 options ক = গ) | Yes (p. 30) | Yes; the new গ "0.47 cm" is a sensible distractor |
| CH01_E04 (চিত্র ১.০৮ → ১.০৯) | Yes (p. 23) | Yes |
| CH01_E05 (CQ2 ঘ ambiguity) | Reasonable judgement; kept_with_note | Model answer handles both sides correctly |
| CH01_E06 (mixed digits in figure/table numbers) | Yes (pp. 16, 21, 25) | OK |
| CH02_E01 (26.8 m/s with 1.6 km) | Yes (p. 47): 60 × 1.6 × 1000/3600 = 26.67 | Yes; 1.609 km gives 26.82 m/s, −0.0894 m/s² |
| CH02_E02 (sign convention p. 46 vs 48/50) | Yes (p. 48 writes "v² = u² − 2as; যেখানে a = ত্বরণ") | OK |
| CH02_E03 (MCQ 4: ½at without ², "স্থির অবস্থান থেকে" with u) | Yes (p. 60) | OK; it is right that as printed only (i) is correct |
| CH02_E04 (37 °C = 98.4 °F) | Yes (p. 38) | Yes, 98.6 °F |
| CH02_E05 (CQ1 গ initial speed unstated) | Yes (p. 61) | Assumption (u = 0 → 18 km/h at 5 min) is the standard reading; 0.75 km correct |
| CH02_E06 (CQ2 uniform acceleration/deceleration unstated) | Yes (p. 61) | 400 s and 280 m correct; see Q017 nit about the cow's position |
| CH02_E07 (পর্যাবৃত্ত) | Yes (p. 59) | Yes |
| CH02_E09 (88.59 vs 88.58) | Yes (p. 50) | Yes |
| CH02_E08 (figure digit mix) | Not checked | — |

Textbook errors I found that are not logged: Higgs year (p. 9, used in C016); section "১.৮" vs subsections "১.৪.x" (p. 11); "gm" symbol (p. 23). I also saw p. 12 "অষ্টাদশ শতাব্দীতে … বিদ্যুৎ চৌম্বকীয় বল" (the unification was 19th-century work). The section is omitted_nonessential, so it is not in the data, but it could be logged for the record.

## Not checked

- Book pages not opened: Ch1 pp. 1–7, 13, 17, 19, 24; Ch2 pp. 32–37, 40, 44–46, 52–53, 56–58. I did not compare to the page the verbatim definitions on those pages: CH01_C001 (p. 3), CH01_C006 (p. 17), CH02_C001–C008 (pp. 34–37), C019 (p. 45), and CH02_E08.
- I read the inventory rows (`summary_bn`, `learning_objective_bn`, `terminology_*`) only by title and page. I did not check their full text.
- I did not judge the quality of the Banglish transliterations beyond the script mix-up above.
- I did not open the external URLs. I checked mission facts only against the research notes, as asked.
- I did not run `build.py` and did not check the `out/` files. I did not check Ch 3–4.
- I spot-read the Bangla grammar and naturalness. Apart from the rows listed, I saw no clear errors, but a native-speaker teacher should read the student-facing text.
