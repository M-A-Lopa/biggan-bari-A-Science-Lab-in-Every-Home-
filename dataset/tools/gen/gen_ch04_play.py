#!/usr/bin/env python3
"""Generate src/phy_ch04_play.json and link misconceptions into src/phy_ch04_core.json (Chapter 4, round 2)."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CH = "PHY_CH04"
RS = "ai_drafted"
NOTES = "research_notes/Bangladesh physics dataset context"
TIAIE = "TESS-India/The Open University, 'TI-AIE: Probing understanding: work and energy' (teacher-education unit for India Class IX), https://www.open.edu/openlearncreate/mod/oucontent/view.php?id=64825&printable=1 — read-directly (teacher resource, not a prevalence study)"
FCI = "Hestenes, Wells & Swackhamer (1992), 'Force Concept Inventory', The Physics Teacher 30, 141 — read-directly: commonsense use of 'force', 'energy', 'power' interchangeably"
SABO = "Sabo et al. (2016), PRPER 12, 010126 — search-summary only"
PRPER23 = "PRPER 19, 010127 (2023), 'Assessment of student knowledge integration in learning work and mechanical energy' — search-summary only"

# ---------------- misconceptions ----------------
def M(n, concept, name, belief, reasoning, correct, tq, tc, pattern, cat, hint, remed, formulas, ev, ref, diff, page, st):
    return {"misconception_id": f"{CH}_M{n:03d}", "chapter_id": CH, "concept_id": concept, "misconception_name_bn": name,
            "incorrect_belief_bn": belief, "incorrect_reasoning_bn": reasoning, "correct_understanding_bn": correct,
            "trigger_question_ids": tq, "trigger_challenge_ids": tc, "incorrect_answer_pattern": pattern, "error_category": cat,
            "hint_bn": hint, "remediation_bn": remed, "related_formula_ids": formulas, "evidence_source": ev, "evidence_ref": ref,
            "difficulty_level": diff, "book_page": page, "source_type": st, "review_status": RS}

misconceptions = [
 M(1, f"{CH}_C001", "বল প্রয়োগ করলেই কাজ হয়",
   "কোনো কিছুর উপর বল প্রয়োগ করলেই কাজ হয়, বস্তু না সরলেও।",
   "দেয়াল ঠেললে বা ভারী ব্যাগ ধরে দাঁড়িয়ে থাকলে আমরা ক্লান্ত হই, তাই মনে হয় অনেক কাজ করেছি।",
   "পদার্থবিজ্ঞানে কাজ W = Fs; বলের দিকে সরণ s না হলে কাজ শূন্য। ক্লান্তি আসে শরীরের ভেতরের পেশির কারণে, বস্তুর উপর কাজের কারণে নয়।",
   [f"{CH}_Q031", f"{CH}_Q007"], [], "answer says work > 0 when displacement s = 0", "conceptual_misunderstanding",
   "বস্তুটি কি বলের দিকে একটুও সরেছে? সরণ কত?",
   "W = F × s সূত্রে s = 0 বসিয়ে দেখো। দারোয়ান সারাদিন বসে থাকলে টুলের উপর তার ওজনের বল আছে, কিন্তু সরণ নেই — তাই কাজ শূন্য। তুমি দেয়াল ঠেললে ক্লান্ত হও কারণ পেশি ভেতরে শক্তি খরচ করে তাপ বানায়।",
   [f"{CH}_F001"], "education_research", TIAIE, "basic", 100, "research_cited"),
 M(2, f"{CH}_C010", "শক্তি খরচ হয়ে শেষ হয়ে যায়",
   "কোনো কাজ শেষ হলে শক্তি 'খরচ হয়ে' বা 'শেষ হয়ে' যায়, আর থাকে না।",
   "দৈনন্দিন কথায় আমরা বলি 'ব্যাটারির শক্তি শেষ', 'শক্তি ফুরিয়ে গেছে'।",
   "শক্তির সৃষ্টি বা বিনাশ নেই; শুধু এক রূপ থেকে অন্য রূপে বদলায়। পাথর মাটিতে পড়ে থামলে তার গতিশক্তি শব্দ ও তাপশক্তিতে রূপান্তরিত হয়।",
   [f"{CH}_Q032", f"{CH}_Q006", f"{CH}_Q016"], [f"{CH}_CH011"], "explanation says energy 'disappeared'/'used up' without naming a new form", "conceptual_misunderstanding",
   "পাথরটা থামার পর আশপাশে কী শুনলে বা কী অনুভব করলে? সেটাও কি শক্তির কোনো রূপ?",
   "শক্তির নিত্যতার সূত্র (পৃষ্ঠা ১১৫) পড়ো। প্রতিটি ঘটনায় জিজ্ঞেস করো: শুরুতে শক্তি কোন রূপে ছিল, শেষে কোন রূপে গেল? 'শেষ হয়ে গেল' না বলে বলো 'তাপ ও শব্দে রূপান্তরিত হলো'।",
   [], "education_research", f"{TIAIE}; {SABO}", "basic", 115, "research_cited"),
 M(3, f"{CH}_C003", "বল, কাজ আর শক্তি একই জিনিস",
   "বল, কাজ, শক্তি (আর ক্ষমতা) — সবই একই জিনিস, শুধু নাম আলাদা।",
   "সাধারণ কথায় 'গায়ে শক্তি আছে', 'জোর দিয়ে কাজ করো' — এগুলো মিশিয়ে ব্যবহার করা হয়।",
   "বল হলো ধাক্কা বা টান (একক N); কাজ হলো বল × বলের দিকে সরণ (একক J); শক্তি হলো কাজ করার সামর্থ্য (একক J); ক্ষমতা হলো কাজ করার হার (একক W = J/s)।",
   [f"{CH}_Q012", f"{CH}_Q001"], [], "uses N for work/energy or J for force", "conceptual_misunderstanding",
   "প্রতিটি রাশির একক কী? N আর J কি একই একক?",
   "চারটি রাশির একটি ছক বানাও: নাম, সংজ্ঞা, একক, উদাহরণ। একক মেলালেই বোঝা যায় এরা আলাদা।",
   [f"{CH}_F001", f"{CH}_F009"], "education_research", f"{FCI}; {TIAIE}", "basic", 102, "research_cited"),
 M(4, f"{CH}_C015", "ক্ষমতা আর শক্তি একই (ওয়াটকে কাজের পরিমাণ ভাবা)",
   "1 W মানে 1 ওয়াট পরিমাণ কাজ; ক্ষমতা যত বেশি, মোট শক্তিও তত বেশি।",
   "বই নিজেই এক জায়গায় লিখেছে '1 ওয়াট (W) কাজ করা হয়েছে' (পৃষ্ঠা ১২০), তাই ওয়াটকে কাজের একক মনে হতে পারে।",
   "ক্ষমতা হলো কাজ করার হার: P = W/t। 1 W মানে প্রতি সেকেন্ডে 1 J কাজ। মোট শক্তি = ক্ষমতা × সময়। 1,200 MW কেন্দ্র এক ঘণ্টায় 1,200 MWh শক্তি দেয়।",
   [f"{CH}_Q014", f"{CH}_Q001"], [f"{CH}_CH014"], "picks watt as unit of work; multiplies/ignores time when power asked", "conceptual_misunderstanding",
   "ক্ষমতার সংজ্ঞায় 'হার' শব্দটা আছে — হার মানে কিসের সাপেক্ষে?",
   "P = W/t থেকে W = P × t। একই 100 J কাজ 1 s এ করলে ক্ষমতা 100 W, 10 s এ করলে 10 W — কাজ একই, ক্ষমতা আলাদা।",
   [f"{CH}_F009"], "textbook_error_induced", f"{CH}_E02; {FCI}", "intermediate", 120, "pedagogical_inference"),
 M(5, f"{CH}_C005", "বেগ দ্বিগুণ হলে গতিশক্তিও দ্বিগুণ",
   "বেগ দ্বিগুণ করলে গতিশক্তিও দ্বিগুণ হয় (গতিশক্তি বেগের সমানুপাতিক)।",
   "অনেক রাশি সরল সমানুপাতিক হয়, তাই বর্গের কথা খেয়াল থাকে না। বইয়ের পৃষ্ঠা ১০৪ এ লেখা আছে 'গতিশক্তিকে দ্বিগুণ বাড়াতে চার গুণ শক্তি দিতে হয়' — যা ভুল এবং বিভ্রান্তি বাড়ায়।",
   "Eₖ = ½mv²; বেগ দ্বিগুণ হলে গতিশক্তি 2² = 4 গুণ হয়। আর গতিশক্তি দ্বিগুণ করতে দ্বিগুণ শক্তিই লাগে।",
   [f"{CH}_Q030", f"{CH}_Q009"], [], "KE ratio = 2 when v doubles; or KE computed with v instead of v²", "conceptual_misunderstanding",
   "সূত্রে v এর মাথায় কোনো ঘাত আছে কি? 2 এর বর্গ কত?",
   "একই অটোরিকশার জন্য v = 5 m/s আর v = 10 m/s এ গতিশক্তি হিসাব করে তুলনা করো। অনুপাত 4 আসবে। এজন্যই দ্রুত গাড়ির দুর্ঘটনা অনেক বেশি ভয়াবহ।",
   [f"{CH}_F002"], "textbook_error_induced", f"{CH}_E01; related: {PRPER23}", "intermediate", 104, "pedagogical_inference"),
 M(6, f"{CH}_C006", "শুধু চলমান বস্তুরই শক্তি থাকে",
   "স্থির বস্তুর কোনো শক্তি নেই; শক্তি থাকে শুধু যা চলছে তার।",
   "শক্তি বলতে আমরা সাধারণত গতি বা কাজ চলতে দেখাকেই বুঝি।",
   "উঁচুতে রাখা বস্তু বা সংকুচিত স্প্রিং স্থির থাকলেও তার বিভব শক্তি আছে (mgh, ½kx²)। ছেড়ে দিলে সেটি গতিশক্তিতে বদলায়।",
   [f"{CH}_Q003"], [], "says object at rest at height has zero energy", "conceptual_misunderstanding",
   "তাকের উপর রাখা বইটা ছেড়ে দিলে কী হবে? তখন গতিশক্তি কোথা থেকে এল?",
   "বিভব শক্তির অংশ (পৃষ্ঠা ১০৬–১০৮) দেখো। কাপ্তাই হ্রদের উঁচুতে জমা পানি স্থির, কিন্তু নিচে নামলে টারবাইন ঘোরায় — শক্তি আগেই জমা ছিল।",
   [f"{CH}_F004", f"{CH}_F006"], "education_research", TIAIE, "basic", 106, "research_cited"),
 M(7, f"{CH}_C016", "কর্মদক্ষতা 100% এর বেশি হতে পারে / চিরস্থায়ী যন্ত্র সম্ভব",
   "ভালো যন্ত্র দেওয়া শক্তির চেয়ে বেশি কাজ দিতে পারে, অথবা মোটর-জেনারেটর জুড়ে চিরকাল চালানো যায়।",
   "সূত্রে ভাগ উল্টো করলে 100% এর বেশি মান আসে, আর 'বিনা খরচে বিদ্যুৎ' ধারণাটা আকর্ষণীয় লাগে।",
   "শক্তির নিত্যতা অনুযায়ী প্রাপ্ত কাজ কখনো প্রদত্ত শক্তির চেয়ে বেশি হতে পারে না; প্রতিটি রূপান্তরে কিছু শক্তি তাপে অপচয় হয়। তাই কর্মদক্ষতা সবসময় 100% এর কম।",
   [f"{CH}_Q033", f"{CH}_Q028", f"{CH}_Q029", f"{CH}_Q008", f"{CH}_Q018"], [f"{CH}_CH004", f"{CH}_CH008"], "efficiency > 100 (input/output inverted)", "incorrect_formula_selection",
   "কর্মদক্ষতা কি কখনো 100% এর বেশি হওয়া সম্ভব? ভাগের উপরে কোনটা, নিচে কোনটা রেখেছ?",
   "কর্মদক্ষতা = (প্রাপ্ত কাজ / প্রদত্ত শক্তি) × 100%। প্রাপ্ত কাজ সবসময় ছোট সংখ্যা। উত্তর 100% এর বেশি এলে বুঝবে ভাগ উল্টো হয়েছে।",
   [f"{CH}_F010", f"{CH}_F011"], "pedagogical_inference", "", "intermediate", 121, "pedagogical_inference"),
 M(8, f"{CH}_C006", "ভারী বস্তু একই বেগে ছুড়লে কম/বেশি উঁচুতে ওঠে",
   "একই বেগে উপরে ছুড়লে ভারী বস্তু কম উঁচুতে ওঠে (বা বেশি উঁচুতে ওঠে) — উচ্চতা ভরের উপর নির্ভর করে।",
   "ভারী জিনিস তুলতে বেশি কষ্ট হয়, তাই মনে হয় সেটা কম উঠবে।",
   "½mv² = mgh থেকে m কেটে যায়: h = v²/2g। একই বেগে ছুড়লে বাতাসের বাধা না থাকলে সব বস্তু একই উচ্চতায় ওঠে।",
   [f"{CH}_Q026", f"{CH}_Q027"], [f"{CH}_CH010"], "different h computed for different m at same u", "conceptual_misunderstanding",
   "সমীকরণ ½mv² = mgh এর দুই পাশে কোন রাশি একই আছে?",
   "দুই পাশে m কেটে দিয়ে দেখো কী বাকি থাকে। বই নিজেও বলেছে উত্তরটি ভরের উপর নির্ভর করে না (পৃষ্ঠা ১০৯)।",
   [f"{CH}_F007", f"{CH}_F006"], "textbook_stated", "Textbook p.১০৯: 'এটা কিন্তু ভরের উপর নির্ভর করে না'", "intermediate", 109, "textbook_derived"),
]

# ---------------- mission scenes ----------------
MS = f"{CH}_MS1"
TITLE = "মিতুর বিদ্যুৎ-যাত্রা: শক্তি আসে কোথা থেকে?"
INVENT = "এই দৃশ্যের চ্যালেঞ্জে ব্যবহৃত ভর, উচ্চতা, সময় ও ক্ষমতার মানগুলো শেখার জন্য বানানো, বাস্তব মাপ নয়।"

def S(n, order, stype, name, infra_bn, infra_en, loc, env, story, desc, facts, note, objs, concepts, formulas, prev, assets, diff, pages):
    return {"scene_id": f"{CH}_SC{n:02d}", "mission_id": MS, "chapter_id": CH, "mission_title_bn": TITLE, "scene_order": order,
            "scene_type": stype, "scene_name_bn": name, "infrastructure_name_bn": infra_bn, "infrastructure_name_en": infra_en,
            "location_bn": loc, "environment_type": env, "storyline_bn": story, "scene_description_bn": desc, "real_world_facts": facts,
            "simulation_values_note_bn": note, "learning_objectives_bn": objs, "concept_ids": concepts, "formula_ids": formulas,
            "previous_chapter_dependencies": prev, "asset_requirements_bn": assets, "godot_asset_ref": f"res://missions/physics/ch04/sc{n:02d}",
            "difficulty_level": diff, "book_pages": pages, "source_type": "creative", "review_status": RS}

WNN = "https://www.world-nuclear-news.org/articles/bangladeshs-rooppur-1-nuclear-supplies-countrys-first-nuclear-energy"
DS4 = "https://www.thedailystar.net/news/environment/natural-resources/energy/news/berc-withdraws-electricity-price-hike-low-use-residential-consumers-4190646"
SSRN = "https://papers.ssrn.com/sol3/Delivery.cfm?abstractid=4709543"

mission_scenes = [
 S(1, 1, "entry", "চিলমারী ঘাটে বস্তা তোলা", "চিলমারী নৌঘাট", "Chilmari river ghat", "কুড়িগ্রামের চিলমারী, ব্রহ্মপুত্রের পাড়", "river_ghat",
   "কুড়িগ্রামের চরে থাকে মিতু। তাদের বাড়িতে সৌর প্যানেলের বাতি জ্বলে, কিন্তু শহরের বিদ্যুৎ কোথা থেকে আসে সে জানে না। চাচার সাথে নৌকায় শহরে যাওয়ার আগে ঘাটে চাল-ডালের বস্তা তোলার সময় তাকে আগের অধ্যায়ের দুটো হিসাব মনে করতে হয়।",
   "নদীর ঘাট, কাঠের নৌকা, মাঝি বস্তা টেনে তুলছে, পাশে নৌকার গতি লেখা একটা বোর্ড।",
   [], INVENT, ["বল = ভর × ত্বরণ (৩য় অধ্যায়) মনে করা", "km/h থেকে m/s এ রূপান্তর (২য় অধ্যায়) মনে করা"],
   [f"{CH}_C001"], [], ["PHY_CH03_C010", "PHY_CH03_F006", "PHY_CH02_C013", "PHY_CH01_C006"],
   ["নদীর ঘাটের পটভূমি", "কাঠের নৌকা", "চালের বস্তা", "মিতু ও চাচার চরিত্র"], "basic", [76, 41]),
 S(2, 2, "main", "চরের সৌরঘর", "সোলার হোম সিস্টেম", "Solar home system", "কুড়িগ্রামের একটি চর", "village_home",
   "মিতুর বাড়ির চালে একটা সৌর প্যানেল। রাতে একটা LED বাতি জ্বলে, মিতু পড়ে। মা জানতে চান, একই বিদ্যুৎ গ্রিড থেকে কিনলে মাসে কত টাকা লাগত। মিতু শক্তি, কর্মদক্ষতা আর বিলের হিসাব শুরু করে।",
   "টিনের চালে সৌর প্যানেল, ঘরে একটি LED বাতি, ব্যাটারি বাক্স, বইখাতা খোলা একটা চৌকি।",
   [{"fact_bn": "জুন 2026 থেকে আবাসিক প্রথম ধাপের (0–75 ইউনিট) বিদ্যুতের দাম প্রতি কিলোওয়াট-ঘণ্টা", "value": "5.26", "unit": "টাকা/kWh", "source": DS4, "access": "read-directly"}],
   "বাতির ক্ষমতা, সময় ও প্যানেলে পড়া সূর্যালোকের মান শেখার জন্য বানানো; বিদ্যুতের দাম বাস্তব (সূত্র দেওয়া আছে)।",
   ["ক্ষমতা ও সময় থেকে শক্তি (J ও kWh) হিসাব করা", "কর্মদক্ষতা নির্ণয় করা", "শক্তির হিসাবকে টাকায় রূপান্তর করা"],
   [f"{CH}_C015", f"{CH}_C016", f"{CH}_C012", f"{CH}_C009"], [f"{CH}_F009", f"{CH}_F010"], [],
   ["টিনের ঘর ও চর", "সৌর প্যানেল", "LED বাতি", "ব্যাটারি বাক্স"], "intermediate", [112, 120, 121]),
 S(3, 3, "main", "কাপ্তাই হ্রদের পানির শক্তি", "কাপ্তাই জলবিদ্যুৎ কেন্দ্র", "Kaptai Hydroelectric Power Station", "রাঙামাটি, কর্ণফুলী নদী", "hydro_power_plant",
   "শহরে যাওয়ার পথে মিতু টিভিতে কাপ্তাই জলবিদ্যুৎ কেন্দ্রের খবর দেখে। উঁচু হ্রদের পানি নিচে নেমে টারবাইন ঘোরায়। মিতু ভাবে, স্থির পানিতে শক্তি আসে কোথা থেকে?",
   "বাঁধ, উঁচু হ্রদ, নিচে নেমে আসা পানির নল, ঘুরন্ত টারবাইন, জেনারেটর ঘর।",
   [{"fact_bn": "কাপ্তাই জলবিদ্যুৎ কেন্দ্রের স্থাপিত ক্ষমতা", "value": "230", "unit": "MW", "source": SSRN, "access": "search-summary"}],
   "পানি পড়ার উচ্চতা (30 m) ও ভর শেখার জন্য বানানো; কেন্দ্রের আসল উচ্চতা আমাদের যাচাই করা উৎসে পাওয়া যায়নি।",
   ["বিভব শক্তি mgh হিসাব করা", "বিভব শক্তি থেকে গতিশক্তিতে রূপান্তর দেখা", "জলবিদ্যুৎ কেন্দ্রে শক্তির রূপান্তরের ধাপ চেনা"],
   [f"{CH}_C006", f"{CH}_C005", f"{CH}_C009", f"{CH}_C010", f"{CH}_C012"], [f"{CH}_F006", f"{CH}_F007"], [],
   ["বাঁধ ও হ্রদ", "পানির নল", "টারবাইন", "জেনারেটর"], "intermediate", [108, 111, 115]),
 S(4, 4, "main", "রূপপুরের প্রথম বিদ্যুৎ", "রূপপুর পারমাণবিক বিদ্যুৎকেন্দ্র", "Rooppur Nuclear Power Plant", "ঈশ্বরদী, পাবনা, পদ্মা নদীর পাড়", "nuclear_power_plant",
   "17 নভেম্বর 2026 তারিখে রূপপুরের প্রথম ইউনিট পরীক্ষামূলকভাবে জাতীয় গ্রিডে বিদ্যুৎ দিয়েছে — খবরটা শুনে মিতু অবাক। খুব অল্প ভর থেকে কীভাবে এত শক্তি আসে, আর 'মেগাওয়াট' কথাটার আসল মানে কী — সে বের করতে চায়।",
   "কুলিং টাওয়ার, রিঅ্যাক্টর ভবন, টারবাইন হল, পদ্মা নদী, গ্রিডের বিদ্যুৎ লাইন।",
   [{"fact_bn": "রূপপুরের প্রতিটি ইউনিটের ক্ষমতা", "value": "1200", "unit": "MWe", "source": WNN, "access": "read-directly"},
    {"fact_bn": "প্রথম ইউনিটের প্রথম পরীক্ষামূলক গ্রিড সংযোগ, 17 নভেম্বর 2026, উৎপাদন", "value": "350", "unit": "MWe", "source": WNN, "access": "read-directly"},
    {"fact_bn": "১০ মাসের পরীক্ষামূলক চালনার পর পূর্ণ ক্ষমতায় নিয়মিত বাণিজ্যিক সরবরাহ শুরু হবে", "value": "10", "unit": "মাস", "source": WNN, "access": "read-directly"}],
   "350 MW ও 1,200 MW বাস্তব মান (সূত্র দেওয়া আছে); 1 ঘণ্টা সময় আর 1 g ভর শেখার জন্য বানানো। কেন্দ্রটি এখনো পূর্ণ ক্ষমতায় চলছে না।",
   ["ক্ষমতা ও সময় থেকে মোট শক্তি হিসাব করা", "E = mc² দিয়ে ভর থেকে শক্তির পরিমাণ বোঝা", "ক্ষমতা (হার) আর শক্তি (পরিমাণ) আলাদা করা"],
   [f"{CH}_C014", f"{CH}_C015", f"{CH}_C011", f"{CH}_C013"], [f"{CH}_F008", f"{CH}_F009"], [],
   ["কুলিং টাওয়ার ও রিঅ্যাক্টর ভবন", "পদ্মা নদী", "গ্রিড লাইন", "খবরের টিভি পর্দা"], "advanced", [117, 118, 119, 120]),
 S(5, 5, "main", "খালার বাসার পানির পাম্প", "আবাসিক ভবনের পানির পাম্প", "Apartment water pump", "ঢাকার মিরপুরের একটি ছয়তলা বাসা", "apartment_building",
   "ঢাকায় খালার বাসায় পৌঁছে মিতু দেখে, নিচের ট্যাংক থেকে মোটর দিয়ে পানি ছাদের ট্যাংকে তোলা হয়। মোটর কতটা কাজ করে, কত দ্রুত করে, আর কতটা বিদ্যুৎ অপচয় হয় — খালু হিসাব করতে বলেন।",
   "ছয়তলা ভবন, নিচে পাম্প ঘর, পাইপ দিয়ে ছাদের ট্যাংকে পানি উঠছে, পাম্পের গায়ে '1000 W' লেখা।",
   [], INVENT,
   ["পানি তুলতে করা কাজ (mgh) নির্ণয়", "প্রাপ্ত ক্ষমতা নির্ণয় (P = W/t)", "মোটরের কর্মদক্ষতা নির্ণয়"],
   [f"{CH}_C001", f"{CH}_C006", f"{CH}_C015", f"{CH}_C016"], [f"{CH}_F006", f"{CH}_F009", f"{CH}_F010"], [],
   ["ছয়তলা ভবন", "পাম্প ঘর ও মোটর", "পাইপ", "ছাদের ট্যাংক"], "intermediate", [108, 120, 121]),
 S(6, 6, "exit", "স্কুলের সিঁড়িতে ক্ষমতা মাপা", "স্কুলের সিঁড়ি", "School staircase", "মিতুর চরের মাধ্যমিক বিদ্যালয়", "school",
   "চরে ফিরে মিতু ক্লাসের বন্ধুদের নিয়ে সিঁড়ি বেয়ে দোতলায় ওঠার প্রতিযোগিতা নয়, মাপজোখ করে — কে কত ক্ষমতা ব্যবহার করল। নিজের ভর নিজে মেপে নিতে হবে।",
   "দোতলা স্কুল ভবন, সিঁড়ি, মিটার স্কেল হাতে মিতু, থামা ঘড়ি।",
   [], "বন্ধুর ভর, উচ্চতা ও সময় শেখার জন্য বানানো; ভার্চুয়াল ল্যাবে নিজের ভর ও মাপা উচ্চতা ব্যবহার করবে।",
   ["শারীরিক ক্ষমতা P = mgh/t নির্ণয়", "একই কাজ দ্রুত করলে ক্ষমতা বেশি — বোঝা"],
   [f"{CH}_C015", f"{CH}_C001"], [f"{CH}_F012"], [],
   ["স্কুল ভবন ও সিঁড়ি", "থামা ঘড়ি", "বন্ধুদের চরিত্র"], "basic", [120, 122]),
]

# ---------------- challenges + verification ----------------
challenges, verification = [], []
vnum = [500]
def C(n, scene, order, ctype, title, instr, q, given, options, concepts, formulas, hints, miscon, diff, page, ver=None):
    cid = f"{CH}_CH{n:03d}"
    vid = ""
    if ver:
        vnum[0] += 1; vid = f"{CH}_V{vnum[0]:03d}"
        v = {"verification_id": vid, "refers_to": cid, "chapter_id": CH, "answer_type": ver["type"],
             "correct_option": ver.get("option", ""), "expected_value": ver.get("value"), "expected_unit": ver.get("unit", ""),
             "answer_value_si": None, "si_unit": "", "expected_text_bn": ver.get("text", ""), "accepted_alternatives": ver.get("alts", []),
             "tolerance": ver.get("tol", 0.01 if ver["type"] == "numerical" else 0), "tolerance_type": ver.get("tol_type", "relative" if ver["type"] == "numerical" else "absolute"),
             "accepted_sign_conventions": [], "calc": ver.get("calc"), "solution_steps": ver.get("steps", []),
             "stepwise_marks": ver.get("marks", []), "partial_credit_rules_bn": ver.get("partial", ""), "common_wrong": ver.get("wrong", []),
             "feedback_correct_bn": ver.get("fb", "ঠিক হয়েছে!"), "formula_ids": formulas, "book_page": page,
             "source_type": "computed" if ver["type"] == "numerical" else "creative", "review_status": RS}
        verification.append(v)
    challenges.append({"challenge_id": cid, "scene_id": f"{CH}_SC{scene:02d}", "challenge_order": order, "challenge_type": ctype,
        "challenge_title_bn": title, "instruction_bn": instr, "question_bn": q, "given_information_bn": given, "options_bn": options,
        "concept_ids": concepts, "formula_ids": formulas, "hint_1_bn": hints[0], "hint_2_bn": hints[1], "hint_3_bn": hints[2],
        "verification_id": vid, "misconception_ids": miscon, "difficulty_level": diff, "book_page": page, "source_type": "creative", "review_status": RS})

def W(value, why, cat, mis=""):
    return {"value": value, "why_bn": why, "misconception_id": mis, "error_category": cat}

# SC01 entry
C(1, 1, 1, "numerical", "বস্তা টানার বল", "আগের অধ্যায়ের সূত্র মনে করে হিসাব করো।",
  "মাঝি 50 kg ভরের একটি চালের বস্তাকে মসৃণ পাটাতনের উপর 2 m/s² ত্বরণে টেনে নিচ্ছেন। বস্তার উপর লব্ধি বল কত?",
  "ভর m = 50 kg, ত্বরণ a = 2 m/s²", [], ["PHY_CH03_C010"], ["PHY_CH03_F006"],
  ["বল, ভর আর ত্বরণ — এই তিনটিকে কোন সূত্র যুক্ত করে? নিউটনের কোন সূত্র?",
   "নিউটনের দ্বিতীয় সূত্র: F = ma। মানগুলো বসাও।",
   "F = 50 kg × 2 m/s² — গুণ করে একক N লেখো।"],
  [], "basic", 76,
  {"type": "numerical", "value": 100, "unit": "N", "alts": ["100 N", "১০০ N", "100 নিউটন"], "calc": {"given": {"m": 50, "a": 2}, "expr": "m*a", "unit": "N"},
   "steps": ["F = ma", "= 50 × 2", "= 100 N"], "wrong": [W("25", "ভরকে ত্বরণ দিয়ে ভাগ করা হয়েছে", "incorrect_formula_selection"), W("490", "ওজন mg হিসাব করা হয়েছে, লব্ধি বল নয়", "incorrect_question_interpretation")]})
C(2, 1, 2, "numerical", "নৌকার বেগ m/s এ", "এককটি বদলাও।",
  "নৌকার বোর্ডে লেখা: বেগ 18 km/h। এই বেগ m/s এ কত?",
  "বেগ = 18 km/h; 1 km = 1000 m, 1 h = 3600 s", [], ["PHY_CH02_C013"], [],
  ["km কে m এ আর ঘণ্টাকে সেকেন্ডে বদলাতে হবে।",
   "18 km = 18 × 1000 m, আর 1 h = 3600 s।",
   "বেগ = (18 × 1000)/3600 m/s — ভাগ করো।"],
  [], "basic", 47,
  {"type": "numerical", "value": 5, "unit": "m/s", "alts": ["5 m/s", "৫ m/s"], "calc": {"given": {"v_kmh": 18}, "expr": "v_kmh*1000/3600", "unit": "m/s"},
   "steps": ["v = 18 km/h", "= (18 × 1000 m)/(3600 s)", "= 5 m/s"],
   "wrong": [W("64800", "3600 দিয়ে ভাগ না করে গুণ করা হয়েছে", "incorrect_unit_conversion"), W("18000", "শুধু km কে m এ বদলানো হয়েছে, ঘণ্টা বদলানো হয়নি", "incorrect_unit_conversion")]})
# SC02 solar
C(3, 2, 1, "numerical", "বাতির এক রাতের শক্তি", "শক্তি = ক্ষমতা × সময়।",
  "মিতুর 10 W এর LED বাতিটি এক রাতে 5 ঘণ্টা জ্বলে। এক রাতে বাতিটি কত জুল বিদ্যুৎশক্তি ব্যবহার করে?",
  "ক্ষমতা P = 10 W, সময় t = 5 h", [], [f"{CH}_C015"], [f"{CH}_F009"],
  ["1 W মানে প্রতি সেকেন্ডে কত জুল?",
   "W = P × t, কিন্তু t কে সেকেন্ডে নিতে হবে: 5 h = 5 × 3600 s।",
   "W = 10 × 5 × 3600 J — গুণ করো।"],
  [f"{CH}_M004"], "intermediate", 120,
  {"type": "numerical", "value": 180000, "unit": "J", "alts": ["180000 J", "1.8 × 10⁵ J", "180 kJ", "0.05 kWh"], "calc": {"given": {"P": 10, "t": 5*3600}, "expr": "P*t", "unit": "J"},
   "steps": ["W = P × t", "t = 5 h = 5 × 3600 s = 18000 s", "W = 10 × 18000 = 180000 J (= 0.05 kWh)"],
   "wrong": [W("50", "সময় সেকেন্ডে না বদলিয়ে 10 × 5 করা হয়েছে", "incorrect_unit_conversion"), W("2", "ক্ষমতাকে সময় দিয়ে ভাগ করা হয়েছে", "incorrect_formula_selection", f"{CH}_M004")]})
C(4, 2, 2, "numerical", "সৌর প্যানেলের কর্মদক্ষতা", "কর্মদক্ষতা = প্রাপ্ত শক্তি / প্রদত্ত শক্তি × 100%।",
  "দুপুরে প্রতি সেকেন্ডে প্যানেলের উপর 500 J সূর্যালোক পড়ে, আর প্যানেল প্রতি সেকেন্ডে 75 J বিদ্যুৎশক্তি দেয়। প্যানেলের কর্মদক্ষতা কত শতাংশ?",
  "প্রদত্ত শক্তি প্রতি সেকেন্ডে 500 J, প্রাপ্ত বিদ্যুৎশক্তি প্রতি সেকেন্ডে 75 J", [], [f"{CH}_C016", f"{CH}_C012"], [f"{CH}_F010"],
  ["কোনটা প্রদত্ত শক্তি আর কোনটা কাজে লাগা (প্রাপ্ত) শক্তি?",
   "কর্মদক্ষতা = (প্রাপ্ত ÷ প্রদত্ত) × 100%। প্রাপ্তটা ছোট সংখ্যা।",
   "(75 ÷ 500) × 100% — হিসাব করো।"],
  [f"{CH}_M007"], "intermediate", 121,
  {"type": "numerical", "value": 15, "unit": "%", "alts": ["15%", "১৫%", "0.15"], "calc": {"given": {"out": 75, "inp": 500}, "expr": "out/inp*100", "unit": "%"},
   "steps": ["কর্মদক্ষতা = (প্রাপ্ত শক্তি / প্রদত্ত শক্তি) × 100%", "= (75/500) × 100%", "= 15%"],
   "wrong": [W("666.67", "ভাগ উল্টো করা হয়েছে (প্রদত্ত/প্রাপ্ত); কর্মদক্ষতা 100% এর বেশি হতে পারে না", "incorrect_formula_selection", f"{CH}_M007"), W("85", "অপচয়ের শতাংশ বের করা হয়েছে", "incorrect_question_interpretation")]})
C(5, 2, 3, "numerical", "গ্রিড থেকে কিনলে মাসের বিল", "kWh × দাম = টাকা।",
  "বাতিটি প্রতি রাতে 0.05 kWh শক্তি ব্যবহার করে। একই শক্তি 30 দিন গ্রিড থেকে কিনলে, প্রতি kWh 5.26 টাকা দরে মোট কত টাকা লাগবে?",
  "প্রতি রাতে 0.05 kWh, 30 দিন, দাম 5.26 টাকা/kWh (জুন 2026 থেকে প্রথম ধাপ)", [], [f"{CH}_C015", f"{CH}_C012"], [f"{CH}_F009"],
  ["প্রথমে 30 দিনে মোট কত kWh লাগল বের করো।",
   "মোট শক্তি = 0.05 × 30 kWh। তারপর দাম দিয়ে গুণ করো।",
   "মোট খরচ = 0.05 × 30 × 5.26 টাকা।"],
  [], "basic", 120,
  {"type": "numerical", "value": 7.89, "unit": "টাকা", "alts": ["7.89 টাকা", "৭.৮৯ টাকা", "৳7.89"], "calc": {"given": {"e": 0.05, "d": 30, "rate": 5.26}, "expr": "e*d*rate", "unit": "taka"},
   "steps": ["মোট শক্তি = 0.05 × 30 = 1.5 kWh", "খরচ = 1.5 × 5.26", "= 7.89 টাকা"],
   "wrong": [W("0.26", "30 দিন দিয়ে গুণ করা হয়নি", "incorrect_question_interpretation"), W("1.5", "শুধু শক্তি বের করা হয়েছে, দাম দিয়ে গুণ করা হয়নি", "incorrect_question_interpretation")]})
# SC03 Kaptai
C(6, 3, 1, "numerical", "পড়ন্ত পানির বিভব শক্তি", "বিভব শক্তি = mgh।",
  "ধরো হ্রদের 1 kg পানি 30 m নিচে টারবাইনে নেমে আসে। পানির বিভব শক্তি কত কমে? (g = 9.8 m/s²)",
  "m = 1 kg, h = 30 m, g = 9.8 m/s²", [], [f"{CH}_C006"], [f"{CH}_F006"],
  ["উঁচুতে থাকা পানির কোন শক্তি জমা থাকে?",
   "বিভব শক্তি = mgh।",
   "1 × 9.8 × 30 J — গুণ করো।"],
  [f"{CH}_M006"], "basic", 108,
  {"type": "numerical", "value": 294, "unit": "J", "alts": ["294 J", "২৯৪ J"], "calc": {"given": {"m": 1, "g": 9.8, "h": 30}, "expr": "m*g*h", "unit": "J"},
   "steps": ["বিভব শক্তি = mgh", "= 1 × 9.8 × 30", "= 294 J"],
   "wrong": [W("30", "g দিয়ে গুণ করা হয়নি (ভরকেই ওজন ধরা হয়েছে)", "incorrect_substitution"), W("3.06", "9.8 দিয়ে গুণ না করে 30 কে 9.8 দিয়ে ভাগ করা হয়েছে", "calculation_error")]})
C(7, 3, 2, "numerical", "টারবাইনে পৌঁছানোর বেগ", "শক্তির নিত্যতা: mgh = ½mv²।",
  "ঘর্ষণ ও বাধা না থাকলে 30 m নিচে নামার পর পানির বেগ কত হবে? (g = 9.8 m/s²)",
  "h = 30 m, g = 9.8 m/s², শুরুতে বেগ শূন্য ধরো", [], [f"{CH}_C005", f"{CH}_C010"], [f"{CH}_F007"],
  ["নামার সময় বিভব শক্তি কোন শক্তিতে বদলায়?",
   "½mv² = mgh থেকে v² = 2gh — ভর কেটে যায়।",
   "v = √(2 × 9.8 × 30) — বর্গমূল নাও।"],
  [f"{CH}_M008"], "intermediate", 108,
  {"type": "numerical", "value": 24.25, "unit": "m/s", "alts": ["24.25 m/s", "24.2 m/s", "২৪.২৫ m/s"], "calc": {"given": {"g": 9.8, "h": 30}, "expr": "sqrt(2*g*h)", "unit": "m/s"},
   "steps": ["½mv² = mgh ⇒ v² = 2gh", "v² = 2 × 9.8 × 30 = 588", "v = √588 ≈ 24.25 m/s"],
   "wrong": [W("588", "বর্গমূল নেওয়া হয়নি", "calculation_error"), W("17.15", "2 দিয়ে গুণ করা হয়নি (v² = gh ধরা হয়েছে)", "incorrect_formula_selection")]})
C(8, 3, 3, "mcq", "শক্তির রূপান্তরের ধাপ", "সঠিক ক্রমটি বেছে নাও।",
  "কাপ্তাই জলবিদ্যুৎ কেন্দ্রে শক্তির রূপান্তরের সঠিক ক্রম কোনটি?",
  "", ["পানির বিভব শক্তি → পানির গতিশক্তি → টারবাইনের যান্ত্রিক শক্তি → বিদ্যুৎশক্তি",
       "বিদ্যুৎশক্তি → পানির গতিশক্তি → টারবাইনের যান্ত্রিক শক্তি → বিভব শক্তি",
       "পানির রাসায়নিক শক্তি → তাপশক্তি → বিদ্যুৎশক্তি",
       "পানির গতিশক্তি → বিভব শক্তি → বিদ্যুৎশক্তি, কোনো অপচয় ছাড়া"],
  [f"{CH}_C009", f"{CH}_C010"], [],
  ["পানি শুরুতে কোথায় আছে — উঁচুতে না নিচে? সেখানে কোন শক্তি জমা?",
   "নামার সময় পানির বেগ বাড়ে, তারপর পানি টারবাইন ঘোরায়।",
   "ঘুরন্ত টারবাইন জেনারেটর ঘোরায় — শেষে কোন শক্তি পাওয়া যায়?"],
  [f"{CH}_M002"], "basic", 115,
  {"type": "mcq", "option": "ক", "steps": ["উঁচুতে পানির বিভব শক্তি", "নামার সময় গতিশক্তি", "টারবাইন ঘোরে: যান্ত্রিক শক্তি", "জেনারেটরে বিদ্যুৎশক্তি; প্রতিটি ধাপে কিছু তাপ অপচয়"],
   "wrong": [W("ঘ", "রূপান্তরে কোনো অপচয় হয় না — এটি ভুল; প্রতিটি ধাপে কিছু শক্তি তাপে যায়", "conceptual_misunderstanding", f"{CH}_M007"), W("গ", "জলবিদ্যুতে জ্বালানি পোড়ানো হয় না", "conceptual_misunderstanding")]})
# SC04 Rooppur
C(9, 4, 1, "numerical", "এক ঘণ্টায় কত শক্তি?", "শক্তি = ক্ষমতা × সময়, সময় সেকেন্ডে।",
  "প্রথম পরীক্ষামূলক সংযোগে রূপপুরের প্রথম ইউনিট 350 MW ক্ষমতায় বিদ্যুৎ দিয়েছিল। এই ক্ষমতায় 1 ঘণ্টা চললে কত জুল বিদ্যুৎশক্তি পাওয়া যায়?",
  "P = 350 MW = 350 × 10⁶ W, t = 1 h = 3600 s", [], [f"{CH}_C015"], [f"{CH}_F009"],
  ["MW কে W এ বদলাও: 1 MW = 10⁶ W।",
   "W = P × t, আর t = 3600 s।",
   "W = 350 × 10⁶ × 3600 J।"],
  [f"{CH}_M004"], "advanced", 120,
  {"type": "numerical", "value": 1.26e12, "unit": "J", "alts": ["1.26 × 10¹² J", "1260000000000 J", "350 MWh"], "calc": {"given": {"P": 350e6, "t": 3600}, "expr": "P*t", "unit": "J"},
   "steps": ["P = 350 MW = 3.5 × 10⁸ W", "t = 1 h = 3600 s", "W = P × t = 3.5 × 10⁸ × 3600 = 1.26 × 10¹² J (= 350 MWh)"],
   "wrong": [W("350", "সময় দিয়ে গুণ করা হয়নি — ক্ষমতা আর শক্তি এক করা হয়েছে", "conceptual_misunderstanding", f"{CH}_M004"), W("1.26e6", "MW কে W এ বদলানো হয়নি", "incorrect_unit_conversion")]})
C(10, 4, 2, "numerical", "1 g ভরে কত শক্তি?", "E = mc²।",
  "ধরো কোনো নিউক্লীয় বিক্রিয়ায় মোট 1 g ভর পুরোপুরি শক্তিতে রূপান্তরিত হলো। কত শক্তি পাওয়া যাবে? (c = 3 × 10⁸ m/s)",
  "m = 1 g = 0.001 kg (শেখার জন্য বানানো মান), c = 3 × 10⁸ m/s", [], [f"{CH}_C014"], [f"{CH}_F008"],
  ["ভরকে kg এ নিতে হবে।",
   "E = mc², c এর বর্গ নিতে ভুলবে না।",
   "E = 0.001 × (3 × 10⁸)² J।"],
  [], "advanced", 118,
  {"type": "numerical", "value": 9e13, "unit": "J", "alts": ["9 × 10¹³ J", "90000000000000 J"], "calc": {"given": {"m": 0.001, "c": 3e8}, "expr": "m*c**2", "unit": "J"},
   "steps": ["m = 1 g = 0.001 kg", "E = mc² = 0.001 × (3 × 10⁸)²", "= 0.001 × 9 × 10¹⁶ = 9 × 10¹³ J"],
   "wrong": [W("3e5", "c এর বর্গ নেওয়া হয়নি", "calculation_error"), W("9e16", "ভর g থেকে kg এ বদলানো হয়নি", "incorrect_unit_conversion")]})
C(11, 4, 3, "mcq", "'1,200 MW' কথাটার মানে", "সঠিক ব্যাখ্যাটি বেছে নাও।",
  "রূপপুরের প্রতিটি ইউনিটের ক্ষমতা 1,200 MWe। এর সঠিক অর্থ কোনটি?",
  "", ["পূর্ণ ক্ষমতায় চললে ইউনিটটি প্রতি সেকেন্ডে 1,200 × 10⁶ J বিদ্যুৎশক্তি সরবরাহ করতে পারে",
       "ইউনিটটি সারা জীবনে মোট 1,200 MJ শক্তি দেবে",
       "ইউনিটটি এখন প্রতিদিন 1,200 MW কাজ করছে",
       "ইউনিটটির রিঅ্যাক্টরে 1,200 kg জ্বালানি আছে"],
  [f"{CH}_C015"], [f"{CH}_F009"],
  ["ক্ষমতা কোন রাশির 'হার'?",
   "1 W = প্রতি সেকেন্ডে 1 J। তাহলে 1 MW = প্রতি সেকেন্ডে কত J?",
   "ক্ষমতা মোট শক্তির পরিমাণ নয়; মনে রাখো, প্রথম ইউনিট এখনো পরীক্ষামূলকভাবে কম ক্ষমতায় চলছে।"],
  [f"{CH}_M004"], "intermediate", 120,
  {"type": "mcq", "option": "ক", "steps": ["ক্ষমতা = কাজ/সময় = শক্তি রূপান্তরের হার", "1 MW = 10⁶ J/s", "1,200 MW = প্রতি সেকেন্ডে 1.2 × 10⁹ J (পূর্ণ ক্ষমতায়)"],
   "wrong": [W("খ", "ক্ষমতাকে মোট শক্তি ভাবা হয়েছে", "conceptual_misunderstanding", f"{CH}_M004"), W("গ", "'MW কাজ' বলা ভুল; ওয়াট কাজের একক নয়, আর কেন্দ্রটি এখনো পূর্ণ ক্ষমতায় চলছে না", "conceptual_misunderstanding", f"{CH}_M004")]})
# SC05 pump
C(12, 5, 1, "numerical", "ছাদে পানি তোলার কাজ", "কাজ = mgh।",
  "পাম্প 500 L পানি (ভর 500 kg) 20 m উঁচু ছাদের ট্যাংকে তোলে। পানির উপর কত কাজ করা হলো? (g = 9.8 m/s²)",
  "m = 500 kg, h = 20 m, g = 9.8 m/s²", [], [f"{CH}_C001", f"{CH}_C006"], [f"{CH}_F006"],
  ["পানি তুলতে কোন বলের বিরুদ্ধে কাজ করতে হয়?",
   "ওজন = mg, আর কাজ = ওজন × উচ্চতা = mgh।",
   "W = 500 × 9.8 × 20 J।"],
  [], "basic", 108,
  {"type": "numerical", "value": 98000, "unit": "J", "alts": ["98000 J", "98 kJ", "9.8 × 10⁴ J"], "calc": {"given": {"m": 500, "g": 9.8, "h": 20}, "expr": "m*g*h", "unit": "J"},
   "steps": ["W = mgh", "= 500 × 9.8 × 20", "= 98000 J"],
   "wrong": [W("10000", "g দিয়ে গুণ করা হয়নি", "incorrect_substitution"), W("4900", "উচ্চতা দিয়ে গুণ করা হয়নি — শুধু ওজন বের হয়েছে", "incorrect_question_interpretation")]})
C(13, 5, 2, "numerical", "পাম্পের প্রাপ্ত ক্ষমতা", "ক্ষমতা = কাজ/সময়।",
  "এই 98000 J কাজ করতে পাম্পের 140 s লাগে। পানি তোলায় পাম্পের প্রাপ্ত ক্ষমতা কত?",
  "W = 98000 J, t = 140 s", [], [f"{CH}_C015"], [f"{CH}_F009"],
  ["ক্ষমতা মানে প্রতি সেকেন্ডে কত কাজ।",
   "P = W/t।",
   "P = 98000 ÷ 140 W।"],
  [f"{CH}_M004"], "basic", 120,
  {"type": "numerical", "value": 700, "unit": "W", "alts": ["700 W", "0.7 kW", "৭০০ W"], "calc": {"given": {"W": 98000, "t": 140}, "expr": "W/t", "unit": "W"},
   "steps": ["P = W/t", "= 98000/140", "= 700 W"],
   "wrong": [W("13720000", "ভাগ না করে গুণ করা হয়েছে", "incorrect_formula_selection", f"{CH}_M004"), W("11.67", "সময়কে মিনিট ধরে 140 s কে 8400 s বানানো হয়েছে", "incorrect_unit_conversion")]})
C(14, 5, 3, "numerical", "মোটরের কর্মদক্ষতা", "কর্মদক্ষতা = প্রাপ্ত ক্ষমতা / প্রদত্ত ক্ষমতা × 100%।",
  "পাম্পের গায়ে লেখা: বৈদ্যুতিক ক্ষমতা 1000 W। প্রাপ্ত ক্ষমতা 700 W হলে মোটরের কর্মদক্ষতা কত?",
  "প্রদত্ত ক্ষমতা = 1000 W, প্রাপ্ত ক্ষমতা = 700 W", [], [f"{CH}_C016"], [f"{CH}_F010"],
  ["কোনটা মোটরে দেওয়া হয়, আর কোনটা পানি তোলায় কাজে লাগে?",
   "একই সময়ের জন্য কর্মদক্ষতা = (প্রাপ্ত ক্ষমতা ÷ প্রদত্ত ক্ষমতা) × 100%।",
   "(700 ÷ 1000) × 100%।"],
  [f"{CH}_M007"], "intermediate", 121,
  {"type": "numerical", "value": 70, "unit": "%", "alts": ["70%", "৭০%", "0.7"], "calc": {"given": {"out": 700, "inp": 1000}, "expr": "out/inp*100", "unit": "%"},
   "steps": ["কর্মদক্ষতা = (প্রাপ্ত / প্রদত্ত) × 100%", "= (700/1000) × 100%", "= 70%; বাকি 300 W তাপ ও শব্দে অপচয়"],
   "wrong": [W("142.86", "ভাগ উল্টো হয়েছে; কর্মদক্ষতা 100% এর বেশি হতে পারে না", "incorrect_formula_selection", f"{CH}_M007"), W("30", "অপচয়ের শতাংশ বের করা হয়েছে", "incorrect_question_interpretation")]})
# SC06 exit
C(15, 6, 1, "numerical", "বন্ধুর শারীরিক ক্ষমতা", "P = mgh/t।",
  "মিতুর বন্ধু রনির ভর 40 kg। সে 3 m উঁচু দোতলায় সিঁড়ি বেয়ে 6 s এ উঠল। তার ক্ষমতা কত? (g = 9.8 m/s²)",
  "m = 40 kg, h = 3 m, t = 6 s, g = 9.8 m/s²", [], [f"{CH}_C015"], [f"{CH}_F012"],
  ["উঠতে কত কাজ হলো, আগে সেটা ভাবো।",
   "কাজ = mgh, ক্ষমতা = কাজ/সময়।",
   "P = (40 × 9.8 × 3) ÷ 6 W।"],
  [], "basic", 122,
  {"type": "numerical", "value": 196, "unit": "W", "alts": ["196 W", "১৯৬ W"], "calc": {"given": {"m": 40, "g": 9.8, "h": 3, "t": 6}, "expr": "m*g*h/t", "unit": "W"},
   "steps": ["কাজ = mgh = 40 × 9.8 × 3 = 1176 J", "P = কাজ/সময় = 1176/6", "= 196 W"],
   "wrong": [W("1176", "সময় দিয়ে ভাগ করা হয়নি — কাজকে ক্ষমতা ধরা হয়েছে", "conceptual_misunderstanding", f"{CH}_M004"), W("20", "g দিয়ে গুণ করা হয়নি", "incorrect_substitution")]})
C(16, 6, 2, "prediction", "কে বেশি ক্ষমতা ব্যবহার করল?", "অনুমান করো, তারপর যুক্তি দাও।",
  "মিতু আর রনির ভর সমান। দুজনেই একই সিঁড়ি বেয়ে দোতলায় উঠল, কিন্তু মিতু দৌড়ে 4 s এ, রনি হেঁটে 8 s এ। কোনটি সঠিক?",
  "", ["দুজনের কাজ সমান, কিন্তু মিতুর ক্ষমতা রনির দ্বিগুণ",
       "মিতুর কাজ রনির দ্বিগুণ, ক্ষমতা সমান",
       "দুজনের কাজ ও ক্ষমতা দুটোই সমান",
       "রনির কাজ বেশি কারণ সে বেশি সময় ধরে উঠেছে"],
  [f"{CH}_C015", f"{CH}_C001"], [f"{CH}_F012"],
  ["কাজ কোন কোন রাশির উপর নির্ভর করে — ভর, উচ্চতা, নাকি সময়ও?",
   "কাজ = mgh — এখানে সময় নেই। ক্ষমতা = কাজ/সময়।",
   "একই কাজ অর্ধেক সময়ে করলে ক্ষমতা কত গুণ হয়?"],
  [f"{CH}_M004"], "basic", 120,
  {"type": "mcq", "option": "ক", "steps": ["কাজ = mgh; m ও h সমান ⇒ কাজ সমান", "P = W/t; মিতুর t = 4 s, রনির t = 8 s", "মিতুর ক্ষমতা = 2 × রনির ক্ষমতা"],
   "wrong": [W("ঘ", "বেশি সময় লাগলে কাজ বেশি — এটি ভুল; কাজ সময়ের উপর নির্ভর করে না", "conceptual_misunderstanding", f"{CH}_M004"), W("খ", "কাজ আর ক্ষমতা গুলিয়ে ফেলা হয়েছে", "conceptual_misunderstanding", f"{CH}_M003")]})

# ---------------- Bondhu Bot ----------------
bot = []
bn = [0]
def B(group, concepts, formulas, mis, cat, intent, text, bangl, ctx, resp, hints, expl, calc, diff, page):
    bn[0] += 1
    bot.append({"example_id": f"{CH}_B{bn[0]:03d}", "chapter_id": CH, "concept_ids": concepts, "formula_ids": formulas,
                "misconception_id": mis, "category": cat, "intent": intent, "student_input_bn": text, "student_input_banglish": bangl,
                "context_bn": ctx, "expected_response_bn": resp, "hints_bn": hints, "explanation_bn": expl, "requires_calculation": calc,
                "difficulty_level": diff, "book_page": page, "split": "", "split_group_id": f"G_{CH}_{group:03d}",
                "source_type": "pedagogical_inference", "review_status": RS})

g1h = ["প্রতিটির একক কী? N আর J কি একই?", "কাজ = বল × সরণ — তাহলে কাজে বল ছাড়াও আর কী লাগে?", "শক্তি হলো কাজ করার সামর্থ্য — যার শক্তি আছে সে কাজ করতে পারে, কিন্তু সবসময় করছে না।"]
g1e = "বল হলো ধাক্কা বা টান (N)। কাজ হলো বল × বলের দিকে সরণ (J)। শক্তি হলো কাজ করার সামর্থ্য (J)। কাজ আর শক্তির একক এক, কিন্তু অর্থ আলাদা।"
B(1, [f"{CH}_C001", f"{CH}_C003"], [f"{CH}_F001"], f"{CH}_M003", "conceptual_misunderstanding", "concept_explanation",
  "কাজ আর শক্তি কি একই জিনিস?", "kaj ar shokti ki ek?", "", "দারুণ প্রশ্ন! আগে বলো তো — দুটোর একক কী কী? একক মিললেই কি জিনিস দুটো এক হয়ে যায়?", g1h, g1e, False, "basic", 102)
B(1, [f"{CH}_C001", f"{CH}_C003"], [f"{CH}_F001"], f"{CH}_M003", "conceptual_misunderstanding", "concept_explanation",
  "বল আর শক্তি তো একি, তাইনা? গায়ে জোর মানেই শক্তি", "bol ar shokti to eki tai na? gaye jor manei shokti", "", "দৈনন্দিন কথায় আমরা এভাবে বলি ঠিকই। কিন্তু পদার্থবিজ্ঞানে বলের একক N আর শক্তির একক J। বলো তো, কোনো দেয়ালে জোরে ঠেললে দেয়াল না সরলে কি দেয়ালের শক্তি বাড়ে?", g1h, g1e, False, "basic", 102)
B(1, [f"{CH}_C001", f"{CH}_C003", f"{CH}_C015"], [f"{CH}_F001", f"{CH}_F009"], f"{CH}_M003", "conceptual_misunderstanding", "concept_explanation",
  "kaj shokti khomota sob gulay jacche, parthokko ki", "kaj shokti khomota sob gulay jacche, parthokko ki", "", "চলো তিনটা আলাদা করি। তুমি কি প্রত্যেকটার একক বলতে পারবে? একক দিয়ে শুরু করলেই পার্থক্য সহজ হয়ে যাবে।", g1h, g1e + " ক্ষমতা হলো কাজ করার হার (W = J/s)।", False, "basic", 120)

g2h = ["দেয়ালটি কি একটুও সরেছে?", "W = F × s সূত্রে s = 0 বসালে কাজ কত হয়?", "তুমি ক্লান্ত হও কারণ তোমার পেশি ভেতরে শক্তি খরচ করে তাপ বানায় — দেয়ালের উপর কাজ হয় না।"]
g2e = "পদার্থবিজ্ঞানে কাজ হতে হলে বলের দিকে সরণ লাগে: W = Fs। দেয়াল না সরলে s = 0, তাই দেয়ালের উপর কাজ শূন্য। ক্লান্তি আসে শরীরের ভেতরের প্রক্রিয়া থেকে।"
B(2, [f"{CH}_C001"], [f"{CH}_F001"], f"{CH}_M001", "conceptual_misunderstanding", "misconception_correction",
  "আমি অনেক্ষন দেয়াল ঠেলে ক্লান্ত হয়ে গেছি, তাহলে তো অনেক কাজ করেছি?", "ami onekkhon deyal thele klanto hoye gechi, taile to onek kaj korechi?", "", "ক্লান্ত হয়েছ, সেটা সত্যি! কিন্তু একটা প্রশ্ন — দেয়ালটা কি এক ইঞ্চিও সরেছে? পদার্থবিজ্ঞানে কাজের সূত্রে আর কী লাগে মনে আছে?", g2h, g2e, False, "basic", 100)
B(2, [f"{CH}_C001"], [f"{CH}_F001"], f"{CH}_M001", "conceptual_misunderstanding", "misconception_correction",
  "দারোয়ান সারাদিন বসে পাহারা দেয়, সে কি কাজ করে না?", "daroan saradin bose pahara dey, se ki kaj kore na?", "", "সমাজের চোখে সে অবশ্যই অনেক দায়িত্বের কাজ করে। কিন্তু পদার্থবিজ্ঞানের 'কাজ' এর জন্য কী কী লাগে — বল আর তার দিকে কী?", g2h, g2e, False, "basic", 100)
B(2, [f"{CH}_C001"], [f"{CH}_F001"], f"{CH}_M001", "conceptual_misunderstanding", "misconception_correction",
  "bag hate niye dariye achi 10 minute, kaj hocche?", "bag hate niye dariye achi 10 minute, kaj hocche?", "", "ব্যাগটা কি উপরে বা নিচে সরছে, নাকি একই জায়গায় আছে? সরণ না থাকলে W = F × s এ কী দাঁড়ায়?", g2h, g2e, False, "basic", 100)

g3h = ["গতিশক্তির সূত্রে v এর ঘাত কত?", "v কে 2v বসাও: ½m(2v)² = ? × ½mv²", "2² = 4 — তাই গতিশক্তি 4 গুণ।"]
g3e = "Eₖ = ½mv²। বেগ দ্বিগুণ হলে গতিশক্তি 2² = 4 গুণ হয়। তবে গতিশক্তি দ্বিগুণ করতে দ্বিগুণ শক্তিই লাগে (বইয়ের পৃষ্ঠা ১০৪ এর বাক্যটি এখানে ভুল ছাপা)।"
B(3, [f"{CH}_C005"], [f"{CH}_F002"], f"{CH}_M005", "conceptual_misunderstanding", "misconception_correction",
  "বেগ ডাবল হলে গতিশক্তিও ডাবল হবে, তাই না?", "beg double hole gotishokti o double hobe, tai na?", "", "চলো সূত্রটা দেখি: Eₖ = ½mv²। v এর মাথায় ছোট্ট একটা '2' আছে — সেটা কী বোঝায় বলো তো?", g3h, g3e, True, "intermediate", 104)
B(3, [f"{CH}_C005"], [f"{CH}_F002"], f"{CH}_M005", "calculation_error", "calculation_help",
  "রিকশার বেগ 5 থেকে 10 m/s হলো, আমি গতিশক্তি 2 গুণ পেলাম, ঠিক আছে?", "rickshaw er beg 5 theke 10 m/s holo, ami gotishokti 2 gun pelam, thik ache?", "রিকশা ও যাত্রীর মোট ভর ধরো একই।", "দুটো বেগের জন্য আলাদা করে v² বের করো তো — 5² কত আর 10² কত? তারপর অনুপাতটা দেখো।", g3h, g3e, True, "intermediate", 104)
B(3, [f"{CH}_C005", "PHY_CH03_C009"], [f"{CH}_F002"], f"{CH}_M005", "curiosity", "real_world_connection",
  "gari beshi jore chalale accident e beshi khoti hoy keno?", "gari beshi jore chalale accident e beshi khoti hoy keno?", "", "চমৎকার প্রশ্ন! দুর্ঘটনার সময় গাড়ির কোন শক্তি ক্ষতি করে বলে তোমার মনে হয়? আর সেই শক্তি বেগের সাথে কীভাবে বাড়ে?", g3h, g3e + " তাই বেগ সামান্য বাড়ালেও দুর্ঘটনার শক্তি অনেক বেশি বাড়ে।", False, "basic", 104)

g4h = ["ক্ষমতার সংজ্ঞায় 'হার' শব্দটা কেন আছে?", "P = W/t — ভাগে নিচে সময়।", "1 W = প্রতি সেকেন্ডে 1 J কাজ। 100 W বাতি প্রতি সেকেন্ডে 100 J শক্তি নেয়।"]
g4e = "ক্ষমতা হলো কাজ করার বা শক্তি রূপান্তরের হার, একক ওয়াট (W) = J/s। ওয়াট কাজের একক নয়; কাজের একক জুল।"
B(4, [f"{CH}_C015"], [f"{CH}_F009"], f"{CH}_M004", "curiosity", "unit_explanation",
  "ক্ষমতার একক কি?", "khomota er ekok ki", "", "ক্ষমতা মানে কাজ কত দ্রুত হচ্ছে। তাহলে কাজের একককে কোন এককের সাথে ভাগ করলে ক্ষমতার একক পাবে বলে মনে হয়?", g4h, g4e, False, "basic", 120)
B(4, [f"{CH}_C015"], [f"{CH}_F009"], f"{CH}_M004", "conceptual_misunderstanding", "misconception_correction",
  "100 W এর বাতি মানে বাতিটা 100 ওয়াট কাজ করে?", "100 W er bati mane batita 100 watt kaj kore?", "", "কাছাকাছি গেছ! কিন্তু কাজ মাপা হয় জুলে। 1 W মানে প্রতি সেকেন্ডে কত জুল — মনে করতে পারো?", g4h, g4e, False, "basic", 120)
B(4, [f"{CH}_C015", f"{CH}_C014"], [f"{CH}_F009"], f"{CH}_M004", "curiosity", "real_world_connection",
  "রুপপুর 1200 মেগাওয়াট মানে কতো বিদ্যুৎ?", "rooppur 1200 megawatt mane koto biddut?", "রূপপুরের প্রতিটি ইউনিটের ক্ষমতা 1,200 MWe; প্রথম ইউনিট 17 নভেম্বর 2026 এ পরীক্ষামূলকভাবে 350 MWe এ গ্রিডে যুক্ত হয়েছে।", "1,200 MW হলো একটা 'হার'। বলো তো, 1 MW মানে প্রতি সেকেন্ডে কত জুল? তাহলে এক ঘণ্টায় কত হবে, বের করতে পারবে?", g4h, g4e + " পূর্ণ ক্ষমতায় এক ঘণ্টায় একটি ইউনিট 1,200 MWh শক্তি দিতে পারে; এখন এটি পরীক্ষামূলক পর্যায়ে কম ক্ষমতায় চলছে।", True, "intermediate", 120)

g5h = ["সময় কোন এককে আছে? SI এককে সময় কী?", "1 মিনিট = 60 s, 1 ঘণ্টা = 3600 s।", "আগে সময়কে সেকেন্ডে বদলাও, তারপর P = W/t বসাও।"]
g5e = "P = W/t সূত্রে W জুলে আর t সেকেন্ডে হলে উত্তর ওয়াটে আসে। মিনিট বা ঘণ্টা সরাসরি বসালে উত্তর 60 বা 3600 গুণ ভুল হয়।"
B(5, [f"{CH}_C015"], [f"{CH}_F009"], "", "incorrect_unit_conversion", "calculation_help",
  "মোটর 2 মিনিটে 12000 J কাজ করে, ক্ষমতা 6000 W পেলাম", "motor 2 minute e 12000 J kaj kore, khomota 6000 W pelam", "", "ভাগটা ঠিকই করেছ! একটু থামো — 2 মিনিটকে কি সেকেন্ডে বদলেছিলে? ওয়াট মানে প্রতি সেকেন্ডে জুল।", g5h, g5e, True, "basic", 120)
B(5, [f"{CH}_C015"], [f"{CH}_F012"], "", "incorrect_unit_conversion", "calculation_help",
  "siri te uthte 1 minute laglo, power ber korte minute ta 1 boshalam", "siri te uthte 1 minute laglo, power ber korte minute ta 1 boshalam", "", "সূত্রে সময় কোন এককে বসাতে হয় মনে আছে? 1 মিনিটে কত সেকেন্ড?", g5h, g5e, True, "basic", 122)

g6h = ["কোনো জিনিস উপরে তুলতে কোন বলের বিপরীতে কাজ করতে হয়?", "ওজন = mg, শুধু m নয়।", "কাজ = mgh — g = 9.8 m/s² বসাতে ভুলো না।"]
g6e = "উপরে তোলার কাজ = ওজন × উচ্চতা = mgh। ভর (kg) আর ওজন (N) আলাদা; g দিয়ে গুণ না করলে উত্তর প্রায় 10 গুণ কম আসে।"
B(6, [f"{CH}_C001", f"{CH}_C006", "PHY_CH01_C012"], [f"{CH}_F006"], "", "incorrect_substitution", "step_by_step_solution",
  "50 kg × 30 m = 1500 J, এটাই কি সিড়ি বেয়ে ওঠার কাজ?", "50 kg x 30 m = 1500 J, etai ki siri beye uthar kaj?", "", "প্রায় ঠিক পথে আছ! কিন্তু একটা জিনিস বাদ পড়েছে। কাজের সূত্রে বল লাগে — 50 kg কি বল, নাকি ভর?", g6h, g6e, True, "basic", 101)
B(6, [f"{CH}_C006"], [f"{CH}_F006"], "", "incorrect_substitution", "calculation_help",
  "bivob shokti te g ki dorkar? m h gun korle hoy na?", "bivob shokti te g ki dorkar? m h gun korle hoy na?", "", "ভালো প্রশ্ন! জিনিসটা উপরে তুলতে তুমি কোন বলের বিরুদ্ধে কাজ করছ? সেই বলের মান কী দিয়ে বের হয়?", g6h, g6e, True, "basic", 108)

g7h = ["কর্মদক্ষতা কি কখনো 100% এর বেশি হতে পারে?", "উপরে প্রাপ্ত কাজ (ছোট), নিচে প্রদত্ত শক্তি (বড়)।", "কর্মদক্ষতা = (প্রাপ্ত ÷ প্রদত্ত) × 100%।"]
g7e = "কর্মদক্ষতা = (প্রাপ্ত কাজ / প্রদত্ত শক্তি) × 100%। শক্তির নিত্যতার কারণে প্রাপ্ত কাজ কখনো প্রদত্ত শক্তির বেশি হয় না, তাই কর্মদক্ষতা 100% এর কম।"
B(7, [f"{CH}_C016"], [f"{CH}_F010"], f"{CH}_M007", "incorrect_formula_selection", "calculation_help",
  "15000 কে 9800 দিয়ে ভাগ করে কর্মদক্ষতা 153% পেলাম", "15000 ke 9800 diye vag kore kormodokkhota 153% pelam", "100 kg বস্তু 10 m তুলতে 1000 W মোটর 15 s চলেছে।", "153% — একটু থামো! কোনো মোটর কি দেওয়া শক্তির চেয়ে বেশি কাজ দিতে পারে? ভাগের উপরে আর নিচে কোনটা রেখেছ দেখো তো।", g7h, g7e, True, "intermediate", 121)
B(7, [f"{CH}_C016", f"{CH}_C010"], [f"{CH}_F010"], f"{CH}_M007", "conceptual_misunderstanding", "misconception_correction",
  "motor diye generator ghurale ar oi biddut diye motor chalale to free te sara jibon cholbe", "motor diye generator ghurale ar oi biddut diye motor chalale to free te sara jibon cholbe", "", "দারুণ চিন্তা — বিজ্ঞানীরাও একসময় এটা ভেবেছিলেন! কিন্তু মোটর আর জেনারেটর কি গরম হয়? সেই তাপের শক্তি কোথা থেকে আসে?", g7h, g7e + " প্রতিটি রূপান্তরে কিছু শক্তি তাপে অপচয় হয়, তাই চিরস্থায়ী গতিযন্ত্র অসম্ভব।", False, "intermediate", 118)

g8h = ["পাথর মাটিতে পড়ার সময় কী শুনতে পাও?", "আঘাতের জায়গাটা একটু গরম হয় — সেটাও শক্তি।", "গতিশক্তি শব্দ ও তাপশক্তিতে রূপান্তরিত হয়; শক্তি হারায় না।"]
g8e = "শক্তির সৃষ্টি বা বিনাশ নেই। পাথর থামলে তার গতিশক্তি শব্দশক্তি ও তাপশক্তিতে রূপান্তরিত হয়ে চারপাশে ছড়িয়ে পড়ে।"
B(8, [f"{CH}_C010", f"{CH}_C009"], [], f"{CH}_M002", "curiosity", "concept_explanation",
  "পাথর মাটিতে পড়ে থেমে গেলে তার শক্তি কোথায় যায়?", "pathor matite pore theme gele tar shokti kothay jay?", "", "চমৎকার প্রশ্ন! পাথরটা মাটিতে পড়ার মুহূর্তে কী কী ঘটে বলো তো — কোনো শব্দ শুনতে পাও? জায়গাটায় হাত দিলে কেমন লাগে?", g8h, g8e, False, "basic", 115)
B(8, [f"{CH}_C010"], [], f"{CH}_M002", "conceptual_misunderstanding", "misconception_correction",
  "মোবাইলের চার্জ শেষ মানে শক্তি শেষ হয়ে গেছে, তাই না?", "mobile er charge shesh mane shokti shesh hoye gese, tai na?", "", "আমরা এভাবেই বলি! কিন্তু বলো তো, ফোন চালানোর সময় ফোনটা কি একটু গরম হয়? আলো আর শব্দও তো বের হয় — ব্যাটারির শক্তি কি এগুলোতে গেল?", g8h, "ব্যাটারির রাসায়নিক শক্তি আলো, শব্দ ও তাপশক্তিতে রূপান্তরিত হয়েছে। শক্তি ধ্বংস হয়নি, শুধু এমন রূপে গেছে যা আর কাজে লাগানো যায় না।", False, "basic", 116)
B(8, [f"{CH}_C010", f"{CH}_C004"], [], f"{CH}_M002", "curiosity", "concept_explanation",
  "pendulum ta keno shesh e theme jay? shokti ki noshto hoy?", "pendulum ta keno shesh e theme jay? shokti ki noshto hoy?", "", "পেন্ডুলাম যখন দোলে, বাতাসের সাথে আর সুতার বাঁধনে কী হচ্ছে ভাবো তো। ঘর্ষণ থাকলে শক্তি কোন রূপে যায়?", g8h, "বইয়ের চিত্র ৪.০৪: ঘর্ষণ না থাকলে পেন্ডুলাম চিরকাল দুলত। বাস্তবে বাতাসের বাধা ও ঘর্ষণে যান্ত্রিক শক্তি ধীরে ধীরে তাপে রূপান্তরিত হয়; শক্তি নষ্ট হয় না।", False, "basic", 115)

g9h = ["প্রশ্নে কী চাওয়া হয়েছে — সর্বোচ্চ উচ্চতা, নাকি যেখানে দুই শক্তি সমান?", "গতিশক্তি = বিভব শক্তি হলে, প্রতিটি = মোট শক্তির অর্ধেক।", "mgh = ½ × (প্রাথমিক গতিশক্তি) থেকে h বের করো।"]
g9e = "যে উচ্চতায় গতিশক্তি ও বিভব শক্তি সমান, সেখানে বিভব শক্তি = প্রাথমিক গতিশক্তির অর্ধেক। তাই সেই উচ্চতা সর্বোচ্চ উচ্চতার ঠিক অর্ধেক।"
B(9, [f"{CH}_C005", f"{CH}_C006", f"{CH}_C010"], [f"{CH}_F006", f"{CH}_F002"], "", "incorrect_question_interpretation", "hint_request",
  "5 kg বস্তু 50 m/s এ ছুড়লে কোথায় বিভব আর গতিশক্তি সমান — আমি 127.55 m পেলাম", "5 kg bostu 50 m/s e churle kothay bivob ar gotishokti soman - ami 127.55 m pelam", "", "127.55 m হলো বস্তুটা সবচেয়ে উঁচুতে যেখানে ওঠে। কিন্তু প্রশ্নটা আবার পড়ো — সেখানে কি গতিশক্তি আর বিভব শক্তি সমান?", g9h, g9e, True, "intermediate", 109)
B(9, [f"{CH}_C005", f"{CH}_C006"], [f"{CH}_F006"], "", "incorrect_question_interpretation", "hint_request",
  "KE = PE kothay hobe bujhtesi na", "KE = PE kothay hobe bujhtesi na", "", "চলো ভাবি — শুরুতে সব শক্তি কোন রূপে ছিল? উপরে উঠতে উঠতে সেটা ভাগ হতে থাকে। দুই ভাগ সমান হলে প্রতিটা মোটের কত অংশ?", g9h, g9e, True, "intermediate", 109)

g10h = ["E = mc² সূত্রে c কত বড় সংখ্যা?", "c² = 9 × 10¹⁶ — তাই অল্প ভর থেকেও অনেক শক্তি।", "বিদ্যুৎকেন্দ্রে নিয়ন্ত্রণ দণ্ড দিয়ে চেইন বিক্রিয়া ধীর ও নিয়ন্ত্রিত রাখা হয়।"]
g10e = "নিউক্লীয় বিক্রিয়ায় সামান্য ভর E = mc² অনুযায়ী বিপুল শক্তিতে রূপান্তরিত হয়। বিদ্যুৎকেন্দ্রে নিয়ন্ত্রণ দণ্ড বাড়তি নিউট্রন শুষে নিয়ে বিক্রিয়াকে নিয়ন্ত্রিত রাখে, আর সেই তাপ দিয়ে বাষ্প বানিয়ে টারবাইন ঘোরানো হয়।"
B(10, [f"{CH}_C014"], [f"{CH}_F008"], "", "curiosity", "real_world_connection",
  "রূপপুর আর পারমাণবিক বোমা কি একই রকম?", "rooppur ar parmanobik boma ki ek rokom?", "", "দুটোতেই নিউক্লীয় শক্তি আছে, ঠিক। কিন্তু বলো তো — বইয়ে 'চেইন বিক্রিয়া' আর 'কন্ট্রোল রড' সম্পর্কে কী বলা আছে? কন্ট্রোল রড কী কাজ করে?", g10h, g10e, False, "intermediate", 119)
B(10, [f"{CH}_C014"], [f"{CH}_F008"], "", "curiosity", "concept_explanation",
  "অল্প একটু ইউরেনিয়াম থেকে এত শক্তি কিভাবে আসে?", "olpo ektu uranium theke eto shokti kivabe ase?", "", "E = mc² সূত্রটা দেখো। c মানে আলোর বেগ — সেটা কত বড়, আর তার বর্গ কত হবে, অনুমান করতে পারো?", g10h, g10e, True, "intermediate", 118)

g11h = ["বইটা ছেড়ে দিলে কী হবে?", "পড়ার সময় গতিশক্তি আসে কোথা থেকে?", "উঁচুতে থাকার কারণে বস্তুতে বিভব শক্তি (mgh) জমা থাকে।"]
g11e = "স্থির বস্তুরও শক্তি থাকতে পারে। উঁচুতে রাখা বস্তুর বিভব শক্তি mgh আর সংকুচিত স্প্রিংয়ের বিভব শক্তি ½kx²।"
B(11, [f"{CH}_C006"], [f"{CH}_F006"], f"{CH}_M006", "conceptual_misunderstanding", "misconception_correction",
  "তাকে রাখা বই তো নড়ছে না, তাহলে এর কোনো শক্তি নাই", "take rakha boi to norche na, tahole er kono shokti nai", "", "বইটা তো এখন স্থির — ঠিক বলেছ। কিন্তু হঠাৎ তাক থেকে পড়ে গেলে কী হবে? তখন যে গতিশক্তি পাবে, সেটা কোথা থেকে আসবে?", g11h, g11e, False, "basic", 106)
B(11, [f"{CH}_C006"], [f"{CH}_F004"], f"{CH}_M006", "conceptual_misunderstanding", "concept_explanation",
  "chap deya spring to sthir, shokti thakbe kivabe?", "chap deya spring to sthir, shokti thakbe kivabe?", "", "স্প্রিংয়ের সামনে একটা মার্বেল রেখে ছেড়ে দিলে কী হয় ভাবো তো। মার্বেলটা ছুটে গেলে সেই শক্তি কোথায় লুকানো ছিল?", g11h, g11e, False, "basic", 106)

g12h = ["½mv² এ শুধু v এর বর্গ হবে, ½ বা m এর নয়।", "আগে v² বের করো: 10² = 100।", "তারপর ½ × 10 × 100 গুণ করো।"]
g12e = "Eₖ = ½mv²; m = 10 kg, v = 10 m/s হলে Eₖ = ½ × 10 × 10² = ½ × 10 × 100 = 500 J। v² মানে v × v, v × 2 নয়।"
B(12, [f"{CH}_C005"], [f"{CH}_F002"], "", "calculation_error", "step_by_step_solution",
  "10 kg আর 10 m/s, ½ × 10 × 10 × 2 = 100 J পেলাম", "10 kg ar 10 m/s, 1/2 x 10 x 10 x 2 = 100 J pelam", "", "সূত্রটা ঠিক ধরেছ! শুধু বর্গের জায়গাটা দেখো — 10² মানে কি 10 × 2, নাকি 10 × 10?", g12h, g12e, True, "basic", 105)
B(12, [f"{CH}_C005"], [f"{CH}_F002"], "", "calculation_error", "calculation_help",
  "gotishokti 80 J, m 10 kg, v ber korte giye 16 pelam", "gotishokti 80 J, m 10 kg, v ber korte giye 16 pelam", "", "16 আসলে v² এর মান! শেষ ধাপে আর একটা কাজ বাকি আছে — v² থেকে v পেতে কী করতে হয়?", ["½mv² = 80 থেকে v² = 2 × 80 / 10।", "v² = 16 পেলে v পেতে বর্গমূল নাও।", "√16 = 4, তাই v = 4 m/s।"], "½mv² = 80 J ⇒ v² = 160/10 = 16 ⇒ v = 4 m/s।", True, "basic", 106)

play = {"misconceptions": misconceptions, "mission_scenes": mission_scenes, "mission_challenges": challenges, "bot": bot, "verification": verification}
import sys; sys.path.insert(0, str(Path(__file__).resolve().parent)); import fix_ch04_play; fix_ch04_play.apply(play)  # review fixes 2026-12-12
(ROOT / "src/phy_ch04_play.json").write_text(json.dumps(play, ensure_ascii=False, indent=1), encoding="utf-8")

# ---------------- link into core ----------------
core_p = ROOT / "src/phy_ch04_core.json"
core = json.loads(core_p.read_text(encoding="utf-8"))
cmap = {"C001": ["M001", "M003"], "C003": ["M003"], "C005": ["M005"], "C006": ["M006", "M008"], "C009": ["M002"],
        "C010": ["M002", "M007"], "C015": ["M004"], "C016": ["M007"]}
for c in core["concepts"]:
    k = c["concept_id"][-4:]
    c["misconception_ids"] = [f"{CH}_{m}" for m in cmap.get(k, [])]
qmap = {}
for m in misconceptions:
    for q in m["trigger_question_ids"]: qmap.setdefault(q, []).append(m["misconception_id"])
for q in core["folafol"]:
    q["misconception_ids"] = sorted(qmap.get(q["question_id"], []))
    q["appeared_in_mission"] = "yes" if q["question_id"][-4:] in ("Q017", "Q018", "Q019", "Q028") else "no"
for p in core["lab_parameters"]:
    if p["parameter_name"] == "student_mass":
        p["note_bn"] = "শিক্ষার্থী নিজের ভর ওজন মাপার যন্ত্রে মেপে নিজেই লিখবে। বাংলাদেশি শিক্ষার্থীদের গড় ভরের কোনো যাচাইকৃত উৎস পাওয়া যায়নি, তাই 45 kg শুধু ফাঁকা ঘর এড়ানোর প্রদর্শনী মান।"
    if p["parameter_name"] == "step_height":
        p["note_bn"] = "প্রতিটি সিঁড়ির উচ্চতা রুলার দিয়ে মেপে লিখতে হবে। বাংলাদেশ জাতীয় ইমারত নির্মাণ বিধিমালা (BNBC) থেকে কোনো আদর্শ মান যাচাই করা যায়নি, তাই 0.15 m শুধু প্রদর্শনী মান।"
core_p.write_text(json.dumps(core, ensure_ascii=False, indent=1), encoding="utf-8")
print(len(misconceptions), len(mission_scenes), len(challenges), len(verification), len(bot))
