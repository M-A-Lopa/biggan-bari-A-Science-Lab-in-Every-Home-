#!/usr/bin/env python3
"""Apply Stage 0 roadmap fixes (Section 4.7 evidence_tier & Section 6.3 release blockers).
Idempotent: safe to re-run before tools/build.py.
"""
import json
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"


def load(name: str) -> dict:
    return json.loads((SRC / name).read_text(encoding="utf-8"))


def save(name: str, data: dict) -> None:
    (SRC / name).write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def by_id(rows: list, key: str, rid: str) -> dict:
    return next(r for r in rows if r[key] == rid)


EVIDENCE_TIER_MAP = {
    "PHY_CH01_M001": "D",
    "PHY_CH01_M002": "A",
    "PHY_CH01_M003": "D",
    "PHY_CH01_M004": "D",
    "PHY_CH01_M005": "D",
    "PHY_CH01_M006": "D",
    "PHY_CH01_M007": "B",
    "PHY_CH01_M008": "D",
    "PHY_CH02_M001": "D",
    "PHY_CH02_M002": "A",
    "PHY_CH02_M003": "A",
    "PHY_CH02_M004": "A",
    "PHY_CH02_M005": "A",
    "PHY_CH02_M006": "A",
    "PHY_CH02_M007": "D",
    "PHY_CH02_M008": "D",
    "PHY_CH03_M001": "A",
    "PHY_CH03_M002": "A",
    "PHY_CH03_M003": "A",
    "PHY_CH03_M004": "A",
    "PHY_CH03_M005": "B",
    "PHY_CH03_M006": "C",
    "PHY_CH03_M007": "D",
    "PHY_CH03_M008": "D",
    "PHY_CH04_M001": "C",
    "PHY_CH04_M002": "C",
    "PHY_CH04_M003": "A",
    "PHY_CH04_M004": "A",
    "PHY_CH04_M005": "D",
    "PHY_CH04_M006": "C",
    "PHY_CH04_M007": "D",
    "PHY_CH04_M008": "C",
}


def apply_evidence_tiers() -> None:
    for ch in range(1, 5):
        fname = f"phy_ch0{ch}_play.json"
        data = load(fname)
        for m in data["misconceptions"]:
            mid = m["misconception_id"]
            if mid not in EVIDENCE_TIER_MAP and m.get("evidence_tier"):
                continue  # set by expand_student_sentences.py
            if mid not in EVIDENCE_TIER_MAP:
                raise KeyError(f"Missing evidence_tier mapping for {mid}")
            m["evidence_tier"] = EVIDENCE_TIER_MAP[mid]
        save(fname, data)


def apply_ch02_notes() -> None:
    p2 = load("phy_ch02_play.json")
    sc2 = by_id(p2["mission_scenes"], "scene_id", "PHY_CH02_SC02")
    sc2["simulation_values_note_bn"] = (
        "40 মিনিট ও 100 km/h তথ্য টিবিএস ও উইকিপিডিয়া থেকে নেওয়া; "
        "3.5 km/h প্রতি সেকেন্ডে ত্বরণটি উইকিপিডিয়া-ভিত্তিক (DMTCL মূল সূত্র যাচাই বাকি)।"
    )
    save("phy_ch02_play.json", p2)


def apply_ch03_satellite_exit_scene() -> None:
    p3 = load("phy_ch03_play.json")

    sc6 = by_id(p3["mission_scenes"], "scene_id", "PHY_CH03_SC06")
    sc6.update({
        "scene_name_bn": "গাজীপুরে মহাকাশ সংযোগ: রকেটের ধাক্কা",
        "infrastructure_name_bn": "বাংলাদেশ স্যাটেলাইট-১ গ্রাউন্ড স্টেশন, গাজীপুর",
        "infrastructure_name_en": "Bangladesh Satellite-1 Ground Station, Gazipur",
        "location_bn": "গাজীপুর (উৎক্ষেপণ ফুটেজ: কেনেডি স্পেস সেন্টার, ফ্লোরিডা)",
        "environment_type": "satellite_ground_station",
        "storyline_bn": (
            "অভিযানের শেষে রিমা আর তুহিন গাজীপুরের বাংলাদেশ স্যাটেলাইট-১ গ্রাউন্ড স্টেশনের "
            "কন্ট্রোল রুমে আসে। বড় পর্দায় তারা ২০১৮ সালের মে মাসে যুক্তরাষ্ট্রের কেনেডি স্পেস "
            "সেন্টার থেকে ফ্যালকন-৯ রকেটে স্যাটেলাইটটি উৎক্ষেপণের রেকর্ড করা ভিডিও দেখে। "
            "তুহিন অবাক হয়ে বলে, 'মহাকাশে তো বাতাস নেই, তাহলে রকেট নিচের দিকে ধাক্কা দিয়ে ওপরে উঠল কীভাবে?'"
        ),
        "scene_description_bn": (
            "গাজীপুর গ্রাউন্ড স্টেশনের কন্ট্রোল রুম, অ্যান্টেনা ট্র্যাকিং মনিটর ও বড় পর্দায় "
            "২০১৮ সালের উৎক্ষেপণের রেকর্ড করা ভিডিও (বইয়ের নিউটনের তৃতীয় সূত্র ও ভরবেগের সংরক্ষণ)।"
        ),
        "real_world_facts": [
            {
                "fact_bn": "বাংলাদেশ স্যাটেলাইট-১ (মার্চ ২০২৫-এ নামকরণ) পরিচালনাকারী সংস্থা",
                "value": "BSCL",
                "unit": "প্রাথমিক গ্রাউন্ড স্টেশন: গাজীপুর",
                "source": "https://bscl.gov.bd/",
                "access": "read-directly",
            },
            {
                "fact_bn": "উৎক্ষেপণ তারিখ ও রকেট (কেনেডি স্পেস সেন্টার LC-39A, ফ্লোরিডা)",
                "value": "১২ মে ২০১৮ (UTC)",
                "unit": "Falcon 9 Block 5",
                "source": "https://www.spacex.com/launches/bangabandhu-satellite-1/",
                "access": "read-directly",
            },
        ],
        "simulation_values_note_bn": (
            "রকেটের ভর ও নির্গত গ্যাসের বেগের মানগুলো শেখার অঙ্কের জন্য বানানো; "
            "গ্রাউন্ড স্টেশন ও উৎক্ষেপণের তারিখ-স্থান বাস্তব তথ্য।"
        ),
        "learning_objectives_bn": [
            "নিউটনের তৃতীয় সূত্র দিয়ে রকেটের ধাক্কা ব্যাখ্যা করা",
            "ভরবেগের সংরক্ষণ সূত্র থেকে রকেটের বেগ নির্ণয় করা",
        ],
        "concept_ids": ["PHY_CH03_C013", "PHY_CH03_C006", "PHY_CH03_C007"],
        "formula_ids": ["PHY_CH03_F001", "PHY_CH03_F003"],
        "asset_requirements_bn": [
            "গাজীপুর গ্রাউন্ড স্টেশনের কন্ট্রোল রুম",
            "বড় পর্দায় ২০১৮ উৎক্ষেপণের রেকর্ড করা ফুটেজ",
            "রকেটের গ্যাস নির্গমন ও প্রতিক্রিয়া বলের তীরচিহ্ন",
            "অ্যান্টেনা ও টেলিমেট্রি স্ক্রিন",
        ],
        "book_pages": [67, 72, 75],
    })

    ch15 = by_id(p3["mission_challenges"], "challenge_id", "PHY_CH03_CH015")
    ch15.update({
        "challenge_title_bn": "রকেটের ধাক্কা ও ভরবেগ",
        "instruction_bn": "ভরবেগের সংরক্ষণ সূত্র ব্যবহার করে রকেটের বেগ নির্ণয় করো।",
        "question_bn": (
            "একটি মডেল রকেট স্থির অবস্থা থেকে নিচের দিকে 2 kg গ্যাস 300 m/s বেগে ছুড়ে দেয়। "
            "রকেটটির অবশিষ্ট ভর 120 kg হলে, গ্যাস ছোড়ার ঠিক পর রকেটটি কত বেগে ওপরে উঠবে?"
        ),
        "given_information_bn": "m₁ = 120 kg, u₁ = 0 m/s, m₂ = 2 kg, u₂ = 0 m/s, v₂ = −300 m/s",
        "options_bn": [],
        "concept_ids": ["PHY_CH03_C007", "PHY_CH03_C013"],
        "formula_ids": ["PHY_CH03_F003"],
        "hint_1_bn": "শুরুতে রকেট ও গ্যাস স্থির থাকায় মোট আদি ভরবেগ শূন্য — শেষ ভরবেগের যোগফল কী হবে?",
        "hint_2_bn": "ভরবেগের সংরক্ষণ সূত্র m₁v₁ + m₂v₂ = 0 বসাও; গ্যাস নিচে (−) গেলে রকেট ওপরে (+) যাবে।",
        "hint_3_bn": "120 × v₁ + 2 × (−300) = 0; এখান থেকে v₁ এর মান বের করো।",
        "misconception_ids": ["PHY_CH03_M003", "PHY_CH03_M004"],
        "book_page": 75,
    })

    v515 = by_id(p3["verification"], "verification_id", "PHY_CH03_V515")
    v515.update({
        "expected_value": 5,
        "expected_unit": "m/s",
        "answer_value_si": 5,
        "si_unit": "m/s",
        "accepted_alternatives": ["5 m/s", "5.0 m/s", "5.0"],
        "tolerance": 0.01,
        "tolerance_type": "relative",
        "calc": {
            "given": {"m1": 120, "m2": 2, "v2": 300},
            "expr": "m2*v2/m1",
            "unit": "m/s",
        },
        "solution_steps": [
            "আদি মোট ভরবেগ = 0 (উভয়ই স্থির)",
            "ভরবেগের সংরক্ষণ সূত্র: m₁v₁ + m₂v₂ = 0",
            "120 × v₁ + 2 × (−300) = 0",
            "v₁ = 600 / 120 = 5 m/s (ওপরের দিকে)",
        ],
        "common_wrong": [
            {
                "value": "-5",
                "why_bn": "গ্যাস নিচে (−) গেলে বিপরীত দিকে রকেট ওপরের দিকে (+) ধাক্কা পাবে",
                "misconception_id": "",
                "error_category": "calculation_error",
            },
            {
                "value": "600",
                "why_bn": "এটি শুধু গ্যাসের ভরবেগের মান (kg m/s); রকেটের ভর 120 kg দিয়ে ভাগ করতে হবে",
                "misconception_id": "",
                "error_category": "conceptual_misunderstanding",
            },
        ],
        "feedback_correct_bn": "ঠিক! v₁ = 5 m/s। নিচের দিকে গ্যাসের ভরবেগের সমান ও বিপরীত ভরবেগ রকেটকে ওপরে তোলে।",
        "formula_ids": ["PHY_CH03_F003"],
        "book_page": 75,
    })

    ch16 = by_id(p3["mission_challenges"], "challenge_id", "PHY_CH03_CH016")
    ch16.update({
        "challenge_title_bn": "শূন্যস্থানে রকেট চলে কীভাবে?",
        "instruction_bn": "তুহিনের প্রশ্নের সঠিক বৈজ্ঞানিক ব্যাখ্যা বেছে নাও।",
        "question_bn": "মহাকাশের প্রায় শূন্যস্থানে কোনো বাতাস না থাকলেও রকেট ওপরে উঠতে পারে কেন?",
        "given_information_bn": "",
        "options_bn": [
            "রকেটের আগুন আশপাশের বাতাসকে ঠেলে ওপর দিকে ওঠে",
            "রকেট নিজের গ্যাসকে নিচে ধাক্কা দেয় (ক্রিয়া), আর গ্যাস রকেটকে সমান বিপরীত বলে ওপরে ধাক্কা দেয় (প্রতিক্রিয়া)",
            "পৃথিবীর মহাকর্ষ মহাকাশে শূন্য হয়ে যায়",
            "রকেটের ভেতরের বাতাস রকেটকে ভাসিয়ে রাখে",
        ],
        "concept_ids": ["PHY_CH03_C013", "PHY_CH03_C007"],
        "formula_ids": [],
        "hint_1_bn": "নিউটনের তৃতীয় সূত্র অনুযায়ী ক্রিয়া ও প্রতিক্রিয়া কোন দুটি বস্তুর মধ্যে কাজ করে ভাবো।",
        "hint_2_bn": "রকেট কি বাইরের বাতাসকে ধাক্কা দেয়, নাকি নিজের ভেতরে তৈরি গ্যাসকে?",
        "hint_3_bn": "রকেট গ্যাসকে নিচে ধাক্কা দিলে গ্যাসও রকেটকে ওপরে সমান প্রতিক্রিয়া বল দেয় — বাতাসের দরকার নেই।",
        "misconception_ids": ["PHY_CH03_M004"],
        "book_page": 67,
    })

    v516 = by_id(p3["verification"], "verification_id", "PHY_CH03_V516")
    v516.update({
        "correct_option": "খ",
        "common_wrong": [
            {
                "value": "ক",
                "why_bn": "রকেট বাতাসকে নয়, নিজের নির্গত গ্যাসকেই ধাক্কা দেয়; তাই শূন্যস্থানেও চলে",
                "misconception_id": "PHY_CH03_M004",
                "error_category": "conceptual_misunderstanding",
            },
            {
                "value": "গ",
                "why_bn": "মহাকাশে মহাকর্ষ শূন্য নয়; রকেট চলার মূল কারণ নিউটনের তৃতীয় সূত্র ও ভরবেগের সংরক্ষণ",
                "misconception_id": "PHY_CH03_M006",
                "error_category": "conceptual_misunderstanding",
            },
        ],
        "feedback_correct_bn": "অসাধারণ! ক্রিয়া-প্রতিক্রিয়া ও ভরবেগের সংরক্ষণ থেকেই মহাকাশে রকেট চলে। অভিযান সম্পূর্ণ!",
        "book_page": 67,
    })

    m6 = by_id(p3["misconceptions"], "misconception_id", "PHY_CH03_M006")
    m6["trigger_challenge_ids"] = []
    m4 = by_id(p3["misconceptions"], "misconception_id", "PHY_CH03_M004")
    if "PHY_CH03_CH016" not in m4["trigger_challenge_ids"]:
        m4["trigger_challenge_ids"].append("PHY_CH03_CH016")

    save("phy_ch03_play.json", p3)


def apply_ch04_kaptai_fix() -> None:
    p4 = load("phy_ch04_play.json")
    sc3 = by_id(p4["mission_scenes"], "scene_id", "PHY_CH04_SC03")
    # Roadmap 6.3: Kaptai 230 MW source not read directly; remove from student-facing facts until checked.
    sc3["real_world_facts"] = []
    sc3["simulation_values_note_bn"] = (
        "পানি পড়ার উচ্চতা (30 m) ও ভর শেখার জন্য বানানো; "
        "কাপ্তাই কেন্দ্রের ক্ষমতা ও উচ্চতার যাচাইকৃত মূল উৎস এখনো সংযুক্ত হয়নি বলে ছাত্র-তথ্য থেকে বাদ রাখা হয়েছে।"
    )
    save("phy_ch04_play.json", p4)


if __name__ == "__main__":
    apply_evidence_tiers()
    apply_ch02_notes()
    apply_ch03_satellite_exit_scene()
    apply_ch04_kaptai_fix()
    print("Stage 0 roadmap fixes applied successfully.")
