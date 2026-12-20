#!/usr/bin/env python3
"""Expand the dataset for the misconception-detection AI (18 Dec 2026).

Writes into src/phy_ch0n_play.json (and links in the core files):
  1. 7 misconceptions that the chapter PDFs support but the registry lacked
  2. 6 bondhu_bot examples per misconception (student_sentences_data.py)
  3. why_reasoning rows for every mission challenge (why_reasoning_data.py, why_reasoning_data_ch02_04.py),
     then right ideas behind a wrong answer and short right reasons (right_thinking_data.py)

Idempotent: rows this script owns are removed and re-added. Run before build.py.
"""
import copy
import json
from pathlib import Path

from right_thinking_data import RIGHT_THINKING, SHORT, SHORT_AGAIN, WRONG_SUM
from student_sentences_data import BOT
from why_reasoning_data import WHY as WHY_CH01
from why_reasoning_data_ch02_04 import WHY_CH02_04

WHY = {**WHY_CH01, **WHY_CH02_04}
SRC = Path(__file__).resolve().parent.parent / "src"
FIRST_NEW_BOT = {1: 27, 2: 27, 3: 29, 4: 30}      # first example number this script owns
FIRST_NEW_GROUP = {1: 12, 2: 11, 3: 13, 4: 13}


def mis(mid, concept, name, belief, reasoning, correct, pattern, cat, hint, remedy, formulas, source, tier, ref, diff, page, tq=(), tc=()):
    return {"misconception_id": mid, "chapter_id": mid[:8], "concept_id": concept, "misconception_name_bn": name,
            "incorrect_belief_bn": belief, "incorrect_reasoning_bn": reasoning, "correct_understanding_bn": correct,
            "trigger_question_ids": list(tq), "trigger_challenge_ids": list(tc), "incorrect_answer_pattern": pattern,
            "error_category": cat, "hint_bn": hint, "remediation_bn": remedy, "related_formula_ids": list(formulas),
            "evidence_source": source, "evidence_tier": tier, "evidence_ref": ref, "difficulty_level": diff,
            "book_page": page, "source_type": "pedagogical_inference", "review_status": "ai_drafted"}


NO_STUDY = "No research source opened; teaching-judgement item based on the book's treatment of the topic."
NEW_MIS = [
 mis("PHY_CH01_M009", "PHY_CH01_C011", "বৃত্তাকার স্কেলের দাগ সরাসরি মিলিমিটার ধরা",
     "স্ক্রু-গেইজের পাঠ = রৈখিক স্কেল পাঠ + বৃত্তাকার স্কেলের দাগ সংখ্যা (যেমন 3 mm + 42 = 45 mm)।",
     "বৃত্তাকার স্কেলের দাগের সংখ্যাটাকেই শিক্ষার্থী মিলিমিটার ধরে নেয়; ন্যূনাঙ্ক দিয়ে গুণ করার ধাপ বাদ পড়ে।",
     "বৃত্তাকার স্কেলের সংখ্যা শুধু দাগের ক্রমিক সংখ্যা। প্রতি ঘরে স্ক্রু এগোয় মাত্র ন্যূনাঙ্কের সমান (যেমন 0.01 mm), তাই পাঠ = রৈখিক স্কেল পাঠ + (বৃত্তাকার স্কেল পাঠ × ন্যূনাঙ্ক)।",
     "answer == linear reading + circular division count (least count not applied)", "incorrect_substitution",
     "বৃত্তাকার স্কেল এক ঘর ঘুরলে স্ক্রু কত mm এগোয়?",
     "আগে এক ঘরের মান লেখো (ন্যূনাঙ্ক), তারপর কত ঘর ঘুরেছে তা দিয়ে গুণ করো, সবশেষে রৈখিক স্কেলের পাঠের সাথে যোগ করো।",
     ["PHY_CH01_F003"], "pedagogical_inference", "D", NO_STUDY, "basic", 22, tc=["PHY_CH01_CH008"]),
 mis("PHY_CH01_M010", "PHY_CH01_C006", "একক বদলের সময় গুণ আর ভাগ উল্টে ফেলা",
     "ছোট একক থেকে বড় এককে যেতে গুণ করতে হয়, কারণ একক বড় হলে সংখ্যাও বড় হবে (যেমন 6150 m = 6150000 km)।",
     "'বড় একক' কথাটা শুনে শিক্ষার্থী ভাবে সংখ্যাও বড় হবে; একই দৈর্ঘ্যে বড় একক যে কমবার বসে, তা খেয়াল করে না।",
     "দৈর্ঘ্য একই থাকে, শুধু একক বদলায়। একক যত বড়, সংখ্যা তত ছোট। m থেকে km এ যেতে 1000 দিয়ে ভাগ, আর km থেকে m এ যেতে 1000 দিয়ে গুণ করতে হয়। একইভাবে mm থেকে m এ যেতে 1000 দিয়ে ভাগ।",
     "value off by x10^6 (multiplied by 1000 instead of divided, or the reverse)", "incorrect_unit_conversion",
     "একই রাস্তা মাপতে কোনটা বেশিবার বসাতে হবে — 1 m এর কাঠি, নাকি 1 km এর ফিতা?",
     "উত্তর লেখার আগে মিলিয়ে দেখো: বড় এককে সংখ্যা ছোট হয়েছে তো? না হলে গুণ-ভাগ উল্টে গেছে।",
     ["PHY_CH01_F007"], "pedagogical_inference", "D", NO_STUDY, "basic", 18, tq=["PHY_CH01_Q026"], tc=["PHY_CH01_CH002", "PHY_CH01_CH009"]),
 mis("PHY_CH02_M009", "PHY_CH02_C003", "স্থিতি ও গতিকে পরম ভাবা",
     "কোনো বস্তু হয় সত্যিই স্থির, না হয় সত্যিই গতিশীল; কে দেখছে তার ওপর এটা নির্ভর করে না।",
     "আমরা মাটিকে সবসময় স্থির ধরে কথা বলি, তাই প্রসঙ্গ বিন্দুর কথা আলাদা করে মনে আসে না।",
     "স্থিতি ও গতি সবসময় কোনো প্রসঙ্গ বিন্দুর সাপেক্ষে বলতে হয়। চলন্ত ট্রেনে পাশে বসা বন্ধু তোমার সাপেক্ষে স্থির, কিন্তু স্টেশনে দাঁড়ানো মানুষের সাপেক্ষে গতিশীল — দুজনের কথাই সত্যি। সব গতিই আপেক্ষিক।",
     "says an object is simply at rest or moving without naming a reference point", "conceptual_misunderstanding",
     "ট্রেনে তোমার পাশে বসা বন্ধুর অবস্থান তোমার তুলনায় বদলাচ্ছে কি? আর স্টেশনের মানুষটার তুলনায়?",
     "প্রতিবার 'স্থির' বা 'গতিশীল' বলার পরে 'কার সাপেক্ষে' কথাটা যোগ করার অভ্যাস করো।",
     [], "textbook_stated", "C", "NCTB Physics 9-10, Ch 2, p. 34-35: the train example and 'সব গতিই আপেক্ষিক'.", "basic", 35, tq=["PHY_CH02_Q007"]),
 mis("PHY_CH02_M010", "PHY_CH02_C015", "গড় দ্রুতি মানে দুই দ্রুতির গড়",
     "গড় দ্রুতি বের করতে দ্রুতিগুলো যোগ করে 2 দিয়ে ভাগ করলেই হয়।",
     "গণিতের 'গড়' শব্দটা মনে পড়ে; কোন দ্রুতিতে কত সময় চলেছে, তা হিসাবে আসে না। সমত্বরণের (u + v)/2 সূত্রটাও সব জায়গায় খাটানো হয়।",
     "গড় দ্রুতি = মোট অতিক্রান্ত দূরত্ব ÷ মোট সময়। (u + v)/2 খাটে সমত্বরণে চলার সময়, সব যাত্রায় নয়। যেমন অর্ধেক পথ 20 km/h আর বাকি অর্ধেক 30 km/h এ গেলে গড় দ্রুতি 25 নয়, 24 km/h।",
     "answer == arithmetic mean of the two speeds", "incorrect_formula_selection",
     "মোট কত পথ গেলে আর মোট কত সময় লাগল — এই দুটো কি বের করেছ?",
     "যাত্রাটা ভাগে ভাগে লেখো, প্রতি ভাগের দূরত্ব আর সময় আলাদা করে বের করো, তারপর মোট দূরত্বকে মোট সময় দিয়ে ভাগ করো।",
     ["PHY_CH02_F003"], "pedagogical_inference", "D", NO_STUDY + " Book: p. 41 defines average speed; p. 46 gives (u+v)/2 for uniform acceleration.", "intermediate", 41),
 mis("PHY_CH03_M009", "PHY_CH03_C015", "স্থিতি ঘর্ষণের মান সবসময় μsN",
     "স্থির বস্তুর ওপর ঘর্ষণ বল সবসময় μsN এর সমান, যত কম বলেই ঠেলি না কেন।",
     "সূত্র fs = μsN মুখস্থ থাকে; এটা যে শুধু সর্বোচ্চ মান, তা বাদ পড়ে যায়।",
     "স্থিতি ঘর্ষণের মান নির্দিষ্ট নয়। বস্তু না নড়া পর্যন্ত ঘর্ষণ ঠিক প্রয়োগ করা বলের সমান থাকে, আর না ঠেললে শূন্য। μsN হলো এর সর্বোচ্চ মান; তার চেয়ে বেশি বলে ঠেললে তবেই বস্তু নড়ে।",
     "gives mu_s*N as friction although the applied force is smaller", "conceptual_misunderstanding",
     "মেঝেতে রাখা বাক্সে কেউ হাত না দিলে ঘর্ষণ যদি থাকত, বাক্সটা কোন দিকে যেত?",
     "আগে দেখো বস্তু নড়ছে কি না। না নড়লে ঘর্ষণ = প্রয়োগ করা বল। নড়ার ঠিক আগের মুহূর্তে ঘর্ষণ = μsN।",
     ["PHY_CH03_F012"], "textbook_stated", "C", "NCTB Physics 9-10, Ch 3, p. 89: 'স্থিতি ঘর্ষণ বলের পরিমাণ নির্দিষ্ট নয়'; the formula is for the maximum.", "advanced", 89),
 mis("PHY_CH04_M009", "PHY_CH04_C002", "কাজ কখনো ঋণাত্মক হতে পারে না",
     "কাজ মানেই ধনাত্মক; বলের উল্টো দিকে সরলে কাজ হয় না, অথবা চিহ্ন লেখার দরকার নেই।",
     "দৈনন্দিন কথায় 'ঋণাত্মক কাজ' বলে কিছু নেই, তাই বিয়োগ চিহ্নটা হিসাবের ভুল মনে হয়।",
     "সরণ বলের বিপরীত দিকে হলে সেই বলের কাজ ঋণাত্মক: W = −Fs। যেমন মেঝেতে পিছলে চলা বাক্সে ঘর্ষণ বল চলার উল্টো দিকে কাজ করে, তাই ঘর্ষণের কাজ ঋণাত্মক।",
     "drops the minus sign for work done by an opposing force, or answers 0", "conceptual_misunderstanding",
     "বলটা কোন দিকে, আর বস্তুটা সরছে কোন দিকে — একই দিকে, নাকি উল্টো?",
     "একটা ছবিতে বলের তীর আর সরণের তীর আঁকো। একই দিকে হলে কাজ ধনাত্মক, উল্টো দিকে হলে ঋণাত্মক।",
     ["PHY_CH04_F001"], "pedagogical_inference", "D", NO_STUDY + " Book: p. 101 derives W = -Fs.", "intermediate", 101, tq=["PHY_CH04_Q021"]),
 mis("PHY_CH04_M010", "PHY_CH04_C012", "নবায়নযোগ্য শক্তি পরিবেশের কোনো ক্ষতি করে না",
     "শক্তি নবায়নযোগ্য হলেই সেটা পরিবেশের একদম কোনো ক্ষতি করে না।",
     "'ফুরিয়ে যায় না' আর 'ক্ষতি করে না' — এই দুটো আলাদা কথা এক হয়ে যায়।",
     "নবায়নযোগ্য মানে উৎসটা ফুরিয়ে যায় না; ক্ষতি একেবারে নেই, তা নয়। তুলনায় ক্ষতি কম, কিন্তু জলবিদ্যুতের জন্য নদীতে বাঁধ দিলে বড় এলাকা ডুবে যায়, আর বাঁধের পরের এলাকায় খরা হতে পারে।",
     "equates renewable with zero environmental harm", "conceptual_misunderstanding",
     "'নবায়নযোগ্য' কথাটা উৎস ফুরানো নিয়ে বলে, নাকি পরিবেশের ক্ষতি নিয়ে?",
     "প্রতিটি উৎসের জন্য দুটো প্রশ্ন আলাদা করে করো: এটা কি ফুরিয়ে যাবে? এটা ব্যবহারে পরিবেশের কী হয়?",
     [], "textbook_stated", "C", "NCTB Physics 9-10, Ch 4, p. 111 (dams) and p. 113 (flooding and drought from hydropower).", "basic", 111),
]
# wrong answers already in the verification records that the new misconceptions explain
COMMON_WRONG_LINKS = {("PHY_CH01_CH008", "45"): "PHY_CH01_M009", ("PHY_CH01_CH002", "6150000"): "PHY_CH01_M010",
    ("PHY_CH01_CH009", "3420"): "PHY_CH01_M010", ("PHY_CH01_Q026", "250"): "PHY_CH01_M010", ("PHY_CH04_Q021", "100"): "PHY_CH04_M009"}
EXTRA_CONCEPT_LINKS = {"PHY_CH02_C002": "PHY_CH02_M009", "PHY_CH04_C013": "PHY_CH04_M010"}


def load(name): return json.loads((SRC / name).read_text(encoding="utf-8"))
def save(name, d): (SRC / name).write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")


def add(lst, x):
    if x not in lst: lst.append(x)


def add_misconceptions(ch, core, play, concepts, items):
    new_ids = {m["misconception_id"] for m in NEW_MIS}
    mine = [m for m in NEW_MIS if m["chapter_id"] == ch]
    play["misconceptions"] = [m for m in play["misconceptions"] if m["misconception_id"] not in new_ids] + mine
    for m in mine:
        add(concepts[m["concept_id"]]["misconception_ids"], m["misconception_id"])
        for t in m["trigger_question_ids"] + m["trigger_challenge_ids"]: add(items[t]["misconception_ids"], m["misconception_id"])
    for cid, mid in EXTRA_CONCEPT_LINKS.items():
        if cid in concepts: add(concepts[cid]["misconception_ids"], mid)
    for v in core["verification"] + play["verification"]:
        for w in v["common_wrong"]:
            mid = COMMON_WRONG_LINKS.get((v["refers_to"], str(w["value"])))
            if mid: w["misconception_id"] = mid


def add_bot(n, ch, play, concepts):
    """Returns {"<misconception>/<block index>": split group}."""
    mis_by = {m["misconception_id"]: m for m in play["misconceptions"]}
    play["bot"] = [b for b in play["bot"] if int(b["example_id"][-3:]) < FIRST_NEW_BOT[n]]
    bot_by = {b["example_id"]: b for b in play["bot"]}
    num, grp, groups = FIRST_NEW_BOT[n], FIRST_NEW_GROUP[n], {}
    copied = ("concept_ids", "formula_ids", "context_bn", "expected_response_bn", "hints_bn", "explanation_bn",
              "requires_calculation", "difficulty_level", "book_page")
    for mid, blocks in BOT.items():
        if not mid.startswith(ch): continue
        m = mis_by[mid]
        for i, (kind, meta, sentences) in enumerate(blocks):
            if kind == "old":
                t = bot_by[meta]
                assert t["misconception_id"] == mid, f"{meta} is not an example of {mid}"
                gid, shared = t["split_group_id"], {k: t[k] for k in copied}
            else:
                gid = f"G_{ch}_{grp:03d}"; grp += 1
                reply, h1, h3 = meta
                shared = {"concept_ids": [m["concept_id"]], "formula_ids": m["related_formula_ids"],
                          "context_bn": f"সূত্র ও ধারণা — {concepts[m['concept_id']]['concept_name_bn']}", "expected_response_bn": reply,
                          "hints_bn": [h1, m["hint_bn"], h3], "explanation_bn": m["correct_understanding_bn"],
                          "requires_calculation": False, "difficulty_level": m["difficulty_level"], "book_page": m["book_page"]}
            groups[f"{mid}/{i}"] = gid
            for bn, bg in sentences:
                play["bot"].append({"example_id": f"{ch}_B{num:03d}", "chapter_id": ch, **copy.deepcopy(shared),
                    "misconception_id": mid, "category": m["error_category"], "intent": "misconception_correction",
                    "student_input_bn": bn, "student_input_banglish": bg, "split": "", "split_group_id": gid,
                    "source_type": "pedagogical_inference", "review_status": "ai_drafted"})
                num += 1
    for ex in bot_by.values(): groups[ex["example_id"]] = ex["split_group_id"]
    return groups


def right_thinking(cid):
    """Same shape as a WHY entry. A short reason shared by many challenges has one split group."""
    for i, (ans, *rest) in enumerate(RIGHT_THINKING[cid]):
        bn, bg, fb = SHORT[rest[0]] if len(rest) == 1 else rest
        yield ans, "sound", "", "", bn, bg, fb, f"G_PHY_CH01_S_{rest[0]}" if len(rest) == 1 else 11 + i
        if len(rest) == 1:
            yield ans, "sound", "", "", *SHORT_AGAIN[rest[0]], fb, f"G_PHY_CH01_S_{rest[0]}"
    for ans, cat, bn, bg, fb, group in WRONG_SUM.get(cid, []):
        yield ans, "flawed", "", cat, bn, bg, fb, group


def add_why(ch, play, items, groups):
    rows = []
    # New kinds of reasons go last, so the ids of the older rows stay the same.
    for cid, entries in list(WHY.items()) + [(c, right_thinking(c)) for c in RIGHT_THINKING]:
        if not cid.startswith(ch): continue
        for ans, label, mid, cat, bn, bg, fb, g in entries:
            rows.append({"reasoning_id": f"{ch}_W{len(rows) + 1:03d}", "chapter_id": ch, "challenge_id": cid, "student_answer": ans,
                "answer_correct": None, "reasoning_label": label, "reasoning_bn": bn, "reasoning_banglish": bg,
                "misconception_id": mid, "error_category": cat, "concept_ids": list(items[cid]["concept_ids"]), "feedback_bn": fb,
                "split": "", "split_group_id": f"G_{ch}_W{cid[-3:]}_{g}" if isinstance(g, int) else groups.get(g, g),
                "source_type": "pedagogical_inference", "review_status": "ai_drafted"})
    if rows: play["why_reasoning"] = rows
    return len(rows)


def main():
    groups, loaded = {}, []
    for n in (1, 2, 3, 4):
        ch = f"PHY_CH0{n}"
        core, play = load(f"phy_ch0{n}_core.json"), load(f"phy_ch0{n}_play.json")
        concepts = {c["concept_id"]: c for c in core["concepts"]}
        items = {**{q["question_id"]: q for q in core["folafol"]}, **{c["challenge_id"]: c for c in play["mission_challenges"]}}
        add_misconceptions(ch, core, play, concepts, items)
        groups.update(add_bot(n, ch, play, concepts))
        loaded.append((n, ch, core, play, items))
    for n, ch, core, play, items in loaded:   # second pass: a reason may share a bot group of any chapter
        why = add_why(ch, play, items, groups)
        save(f"phy_ch0{n}_core.json", core); save(f"phy_ch0{n}_play.json", play)
        print(ch, "bot", len(play["bot"]), "misconceptions", len(play["misconceptions"]), "why", why)


if __name__ == "__main__":
    main()
