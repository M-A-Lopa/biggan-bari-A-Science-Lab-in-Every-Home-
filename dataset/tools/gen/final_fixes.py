#!/usr/bin/env python3
"""Last fixes from review/confirm_fixes.md. Idempotent. Run after all gen_* scripts, before build.py."""
import json, re
from pathlib import Path
SRC = Path(__file__).resolve().parent.parent / "src"

def load(n): return json.loads((SRC / n).read_text(encoding="utf-8"))
def save(n, d): (SRC / n).write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
def row(lst, key, rid): return next(x for x in lst if x[key] == rid)

# ---- Chapter 1 play
p1 = load("phy_ch01_play.json")
row(p1["mission_challenges"], "challenge_id", "PHY_CH01_CH012")["hint_3_bn"] = \
    "প্রতিটি যন্ত্র সর্বোচ্চ কত লম্বা জিনিস মাপতে পারে তুলনা করো — পুকুরটি কয়েক দশ মিটার লম্বা।"
for cw in row(p1["verification"], "verification_id", "PHY_CH01_V503")["common_wrong"]:
    cw["why_bn"] = cw["why_bn"].replace("kg, gm নয়", "kg, g নয়")
for b in ("PHY_CH01_B011", "PHY_CH01_B012", "PHY_CH01_B013"):
    row(p1["bot"], "example_id", b)["hints_bn"][2] = "0.01 × 0.01 = ? — গুণফলটা বের করে বলো, তাহলে 1 cm² = কত m²?"
row(p1["bot"], "example_id", "PHY_CH01_B002")["hints_bn"][2] = \
    "km/h কে m/s এ বদলালে দূরত্ব আর সময় — এই দুই রাশির কোনোটা কি বদলে গেল? তাহলে মাত্রা [LT⁻¹] কি বদলাবে?"
save("phy_ch01_play.json", p1)

# ---- Chapter 2
p2 = load("phy_ch02_play.json")
row(p2["bot"], "example_id", "PHY_CH02_B017")["expected_response_bn"] = \
    "চিহ্ন নিয়ে দ্বিধা হওয়াটা খুব স্বাভাবিক! প্রথমে বলো তো — তুমি বুলেটের চলার দিককে ধনাত্মক ধরেছ কি? আর দেয়ালে ঢোকার পর বুলেটের বেগ বাড়ছে না কমছে?"
save("phy_ch02_play.json", p2)
c2 = load("phy_ch02_core.json")
row(c2["folafol"], "question_id", "PHY_CH02_Q024")["explanation_bn"] = \
    "তিনটি অংশ: সমদ্রুতি কিন্তু সমবেগ নয়; বেগ বদলায় বলে ত্বরণ আছে; সুতা ছাড়লে পাথর স্পর্শক বরাবর ছুটে যায় এবং অভিকর্ষের জন্য পথ নিচের দিকে বেঁকে যায়।"
save("phy_ch02_core.json", c2)

# ---- Chapter 3
p3 = load("phy_ch03_play.json")
sc = row(p3["mission_scenes"], "scene_id", "PHY_CH03_SC03")
sc["formula_ids"] = [f for f in sc["formula_ids"] if f != "PHY_CH03_F013"]
row(p3["mission_challenges"], "challenge_id", "PHY_CH03_CH003")["hint_3_bn"] = \
    "সূত্রটা বলে: A যদি B কে F বল দেয়, B-ও A কে ঠিক F মানের বল দেয়। ট্রাক সিএনজিকে যে বল দিল, সিএনজি ট্রাককে কত বল দিল?"
row(p3["bot"], "example_id", "PHY_CH03_B027")["hints_bn"][2] = \
    "তাহলে kg আর m/s² গুণ করলে একক কী দাঁড়ায়? এই লম্বা এককের একটা ছোট নাম আছে — ৩.৬ অনুচ্ছেদে খুঁজে দেখো।"
c3 = load("phy_ch03_core.json")
GM = re.compile(r"(\d)\s?gm\b|\bgm\b")
def fix_gm(o):
    if isinstance(o, str): return GM.sub(lambda m: (m.group(1) + " g") if m.group(1) else "g", o)
    if isinstance(o, list): return [fix_gm(x) for x in o]
    if isinstance(o, dict): return {k: (v if k == "textbook_says" else fix_gm(v)) for k, v in o.items()}
    return o
p3 = fix_gm(p3); c3 = fix_gm(c3)
if not any(e["errata_id"] == "PHY_CH03_E15" for e in c3["errata"]):
    c3["errata"].append({"errata_id": "PHY_CH03_E15", "chapter_id": "PHY_CH03", "book_page": 72, "pdf_page": 11,
        "location_bn": "৩.৪ ভরবেগ, উদাহরণ (টেনিস বল) ও অন্যান্য স্থানে", "textbook_says": "100 gm",
        "correction": "100 g (গ্রামের SI প্রতীক g; 'gm' প্রতীক নয়)", "issue_type": "typo", "severity": "minor",
        "action": "corrected", "affected_ids": [], "note": "Ch1 E09-এর মতো একই সংশোধন; উভয় লেখা উত্তর হিসেবে গ্রহণযোগ্য।"})
save("phy_ch03_play.json", p3); save("phy_ch03_core.json", c3)
print("final fixes applied")
