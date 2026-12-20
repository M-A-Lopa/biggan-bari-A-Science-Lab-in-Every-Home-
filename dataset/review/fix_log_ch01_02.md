# Fix log — review of Physics Ch 1–2 (review_ch01_02.md)

Applied by the drafting project (a worker session), 2026-12-12. Each finding was re-checked against the data, the page image or by calculation before applying. Page checks done here: Ch1 p. 9 (Higgs "2013"), p. 11 (heading "১.৮"), p. 23 ("1 gm"). Changed rows stay `ai_drafted`. These fixes have not yet been re-read by a further session.

| finding | result | what changed / why |
|---|---|---|
| PHY_CH01_V009 | applied | Removed "০.০৭১" from accepted_alternatives; decimal stays a common_wrong. Policy for percent questions: the decimal form is not accepted. |
| PHY_CH01_V510 | applied | Removed "0.025" from accepted_alternatives (same policy). |
| PHY_CH01_V010 | applied | Removed "0.21" from accepted_alternatives (same policy). |
| PHY_CH02_V013 | applied | Question names no unit, so any correct unit is accepted: kept "12 km/h" as accepted and dropped the conflicting common_wrong "12". V014 had no conflict. |
| PHY_CH01_C016 + errata | applied | "২০১৩" → "২০১২ সালে (৪ জুলাই, CERN)". Book p. 9 confirmed says 2013. Added PHY_CH01_E07. |
| Ch1 bot responses (B005, B008, B010, B017, B024, B026) | applied | Generator now supports per-row overrides; each listed row got its own reply that fits its input (and its own hints where the shared ones did not fit: B008, B010, B017). B017 category → conceptual_misunderstanding (plus its own explanation); B010 → curiosity / concept_explanation. |
| Ch2 bot responses (B009, B011, B016, B019, B021, B026) | applied | Same override approach. Also B018 and B023, whose shared reply mentioned things the student did not say. B011 → conceptual_misunderstanding. |
| student_input_bn in Roman script (Ch2 B005, B008, B011, B013, B016, B018, B021, B023, B024, B026; Ch1 B010) | applied | Bangla-script text written in student_input_bn; the Roman text stays only in student_input_banglish. build.py's new script check also flagged Ch1 B011 ("1 cm² = 0.01 m² তো?", mostly symbols) → rewritten in Bangla words. |
| PHY_CH02_B017 hint 3 | applied | Hint 3 now stops at the setup: "a = −1500²/(2 × 0.1) — হিসাবটা করে চিহ্নসহ লেখো।" B018/B019 got their own hints. |
| PHY_CH01_CH012 hint 3 | applied | No longer names the answer: "প্রতিটি যন্ত্র সর্বোচ্চ কত লম্বা জিনিস মাপতে পারে তুলনা করো — মাঠের বাহু কয়েক মিটার লম্বা।" |
| PHY_CH01_L01_P08 (and P07) | applied | Confirmed the overflow (52.97 mm, VC 0.1 → V = 10). Rules now: k = round(true_dim/VC); M = floor(k·VC/S)·S; V = k − round(M/VC); V max_value 49. |
| PHY_CH02_C014 | applied | Instantaneous speed = magnitude of instantaneous velocity; only the averages differ, and they are equal only for straight-line motion with no reversal. |
| PHY_CH01_V005 | applied | why_bn now "15 − 0.5 = 14.5 দিয়ে ভাগ (0.5/14.5 ≈ 3.45%, বিকল্প গ-এর 3.44%)". |
| PHY_CH02_V007 | applied | 4000/0.05 = 80000 confirmed; why_bn now "t = s/a লেখা — ½ ও বর্গমূল দুটোই বাদ". |
| Ch1 section "১.৮" errata | applied | Confirmed on p. 11; added PHY_CH01_E08 (typo, corrected). |
| "1 gm" symbol (I028/C012, CH003) | applied | Confirmed on p. 23; added PHY_CH01_E09. CH003 option "m, gm, h" → "m, g, h"; hint 3 says "g (গ্রাম)". |
| PHY_CH01_C014 & M008 | applied | The ×2 / ×3 rule is now stated only for equal relative errors per side; otherwise the relative errors add. |
| PHY_CH01_Q006 | applied | source_type → textbook_derived. |
| PHY_CH01_C010 | applied | definition_source → paraphrased. |
| PHY_CH01_T03 | applied | source_type → textbook_derived (book says "ধ্রুব"; I did not reconstruct the exact wording). |
| PHY_CH01_V501 | applied | why_bn "স্প্যান 40টি ধরা হয়েছে (খুঁটি 42টি, স্প্যান 41টি)", Latin digits. |
| PHY_CH01_V508 | applied | misconception_id cleared (M003 is a vernier misconception). |
| PHY_CH01_V014 | applied | Removed the caret form "2.5×10^-4 m"; "2.5e-4" kept as an input pattern. |
| PHY_CH01_L01_P11 | applied | Volume tolerance now 1.5·VC/min_dim (±VC/2 per reading) plus a small allowance for averaging. |
| PHY_CH02_L01_P05/P06 | applied | Defaults recomputed from the rule at L = 100 cm, h = 10 cm: t = 1.69 s, v_avg = 0.59 m/s. |
| PHY_CH02_F005, F006, F009, F010 | applied | A separate sign-convention note for each formula (F005: a comes out negative; F006: substitute negative a, or v = u − gt; F009: s is a displacement; F010 keeps the ± note). |
| PHY_CH02_C019 | applied | Name → "মাধ্যাকর্ষণজনিত ত্বরণ (g)"; explanation notes it is also called অভিকর্ষজ ত্বরণ. |
| PHY_CH02_Q024 | applied | Model answer: moves off along the tangent, and gravity curves the path downward. |
| PHY_CH02_Q017 / E06 | applied | Assumption added to the question and to E06: the cow is at the bus stand, 300 m from where the brakes are applied. |
| PHY_CH02_V011 | applied | 41.667²/9.8 = 177.15 confirmed; value 177.17 → 177.15. |
| PHY_CH02_V503, B025, B026 | applied | misconception_id cleared (M004 is about acceleration, not maximum vs average speed). B026 given its own reply and hints. |
| PHY_CH02_V509 | applied | why_bn "t = s/v এর বদলে s × v করা হয়েছে।" |
| PHY_CH02_M008 | applied | correct_understanding now covers negative a speeding up an object that moves in the negative direction. |
| p. 12 "অষ্টাদশ শতাব্দী … বিদ্যুৎ চৌম্বকীয় বল" (extra remark) | not applied | Optional: the section is omitted_nonessential, so the claim is not in any student-facing row. |

Totals: 32 numbered findings + 1 extra remark. Applied 32, refuted 0, not applied 1 (optional, out of the data).

Files changed: gen/gen_ch01.py, gen/gen_ch01_play.py, gen/gen_ch02_play.py (generators), regenerated src/phy_ch01_core.json, src/phy_ch01_play.json, src/phy_ch02_play.json; src/phy_ch02_core.json edited directly (backup /tmp/phy_ch02_core.before_fix.json). `python3 build.py --chapter 1` and `--chapter 2` both print OK.
