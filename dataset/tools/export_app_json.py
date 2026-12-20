#!/usr/bin/env python3
"""Export validated dataset outputs into dataset/physics (CSV + normalized JSON)
and sync runtime JSON copies to app/data (for Godot res://) and frontend-mockup/data (for GitHub Pages).
"""
import argparse
import csv
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
DATASET_PHY = ROOT / "dataset" / "physics"
APP_DATA = ROOT / "app" / "data"

JSON_ARRAY_COLS = {
    "concept_ids",
    "formula_ids",
    "prerequisite_concept_ids",
    "related_concept_ids",
    "related_formula_ids",
    "misconception_ids",
    "trigger_question_ids",
    "trigger_challenge_ids",
    "worked_example_ids",
    "affected_ids",
    "related_ids",
    "options_bn",
    "symbols",
    "test_values",
}
INT_COLS = {"book_page", "pdf_page", "challenge_order", "marks"}
FLOAT_COLS = {"default_value", "min_value", "max_value", "step_size"}
BOOL_COLS = {"editable", "appeared_in_mission", "requires_calculation"}

CHAPTERS_META = [
    {
        "chapter_id": "PHY_CH01",
        "chapter_number": 1,
        "chapter_number_bn": "১",
        "title_bn": "ভৌত রাশি এবং পরিমাপ",
        "title_en": "Physical Quantities and Measurement",
        "mission_id": "PHY_CH01_MS1",
        "mission_title_bn": "মাপজোকের মিশন: পদ্মা থেকে পতেঙ্গা",
        "preview_bn": (
            "বাংলাদেশের এক প্রান্ত থেকে আরেক প্রান্ত—নুসরাতের সামনে অপেক্ষা করছে এক নতুন অভিযান! "
            "মাওয়ার পদ্মা সেতু থেকে চাঁদপুরের নৌকা তৈরির ঘাট, তারপর চট্টগ্রামের ব্যস্ত জাহাজ নির্মাণ "
            "কারখানা—প্রতিটি জায়গায় রয়েছে নতুন রহস্য আর কিছু অসমাপ্ত কাজ। কখনো সুমির পাশে, কখনো "
            "রহিম মিস্ত্রির সঙ্গে, আবার কখনো প্রকৌশলী আপার সাহায্য নিয়ে তোমাকে এগিয়ে যেতে হবে। "
            "তোমার চোখ, বুদ্ধি আর কৌতূহলই হবে এই অভিযানের সঙ্গী। তুমি কি প্রস্তুত বাংলাদেশের পথে পথে "
            "এক নতুন অভিযান শুরু করতে?"
        ),
        "characters": ["নুসরাত", "সুমি", "রহিম মিস্ত্রি", "প্রকৌশলী আপা"],
        "unlocked_by_default": True,
    },
    {
        "chapter_id": "PHY_CH02",
        "chapter_number": 2,
        "chapter_number_bn": "২",
        "title_bn": "গতি",
        "title_en": "Motion",
        "mission_id": "PHY_CH02_MS1",
        "mission_title_bn": "গতির খোঁজে বাংলাদেশ: মেট্রো, নদীপাড় আর রেলসেতু",
        "preview_bn": (
            "রুমানা আজ প্রথমবারের মতো মেট্রোরেলে চড়তে যাচ্ছে। উত্তরা স্টেশনের প্ল্যাটফর্মে দাঁড়িয়ে "
            "সে জানালার বাইরে তাকিয়ে দেখে ব্যস্ত ঢাকা শহর। কিন্তু তার এই যাত্রা শুধু এক স্টেশন থেকে অন্য "
            "স্টেশনে যাওয়ার নয়! নদীর বাঁক ঘেঁষে স্কুলে যাওয়া শাপলার গল্প, যমুনার ওপর নতুন রেলসেতু পেরিয়ে "
            "ট্রেনের ছুটে চলা—সব মিলিয়ে অপেক্ষা করছে এক রোমাঞ্চকর যাত্রা। কখনো শহরের ভেতর, কখনো নদীর পাড়ে, "
            "আবার কখনো রেলসেতুর ওপর—প্রতিটি পথেই তোমার জন্য রয়েছে নতুন অভিজ্ঞতা। রুমানার সঙ্গে এই যাত্রায় "
            "সামিল হতে প্রস্তুত তো?"
        ),
        "characters": ["রুমানা", "শাপলা"],
        "unlocked_by_default": False,
    },
    {
        "chapter_id": "PHY_CH03",
        "chapter_number": 3,
        "chapter_number_bn": "৩",
        "title_bn": "বল",
        "title_en": "Force",
        "mission_id": "PHY_CH03_MS1",
        "mission_title_bn": "বলের অভিযানে: রাজপথ, বন্দর আর স্টেডিয়ামের রহস্য",
        "preview_bn": (
            "রিমা আর তার ছোট ভাই তুহিন মাওয়ার উদ্দেশ্যে রওনা দিয়েছে। বাসস্ট্যান্ডে অপেক্ষার সময় "
            "কন্ডাক্টর মামার একটি মজার চ্যালেঞ্জ তাদের যাত্রাকে অন্যদিকে ঘুরিয়ে দিল! এরপর একের পর এক নতুন "
            "অভিজ্ঞতা—এক্সপ্রেসওয়েতে মুখোমুখি ট্রাক, চট্টগ্রাম বন্দরে বিশাল বার্জ টেনে নেওয়া ছোট্ট টাগবোট, "
            "মিরপুর স্টেডিয়ামে দুর্দান্ত একটি ক্যাচ, আর বর্ষার কাদামাখা পথে পিছলে যাওয়া রিকশাভ্যান। "
            "প্রতিটি ঘটনাই যেন নতুন একটি রহস্যের দরজা খুলে দিচ্ছে। রিমা আর তুহিনের সঙ্গে এই অভিযানে "
            "তোমাকেও খুঁজে বের করতে হবে সেসব রহস্যের উত্তর। তুমি কি বলের এই অভিযান শুরু করতে প্রস্তুত?"
        ),
        "characters": ["রিমা", "তুহিন", "কন্ডাক্টর মামা"],
        "unlocked_by_default": False,
    },
    {
        "chapter_id": "PHY_CH04",
        "chapter_number": 4,
        "chapter_number_bn": "৪",
        "title_bn": "কাজ, ক্ষমতা ও শক্তি",
        "title_en": "Work, Power and Energy",
        "mission_id": "PHY_CH04_MS1",
        "mission_title_bn": "অদৃশ্য শক্তির খোঁজে: চর থেকে রূপপুর",
        "preview_bn": (
            "কুড়িগ্রামের এক শান্ত চরে থাকে মিতু। তার বাড়িতে সৌর প্যানেলের আলো জ্বলে। কিন্তু একদিন শহরে "
            "যাওয়ার পথে সে ভাবতে শুরু করে—এত বড় শহরের আলো, কারখানা আর যন্ত্রগুলো কীভাবে চলে? চিলমারী "
            "ঘাটে শুরু হওয়া তার যাত্রা তাকে নিয়ে যাবে সৌরবিদ্যুতের ছোট্ট বাড়ি থেকে কাপ্তাই হ্রদের বিশাল "
            "জলবিদ্যুৎ কেন্দ্র, এমনকি রূপপুরের বিদ্যুৎকেন্দ্র পর্যন্ত। ঢাকার খালার বাসায় পানির পাম্প দেখে "
            "তার কৌতূহল আরও বেড়ে যায়। এবার মিতুর সঙ্গে তোমাকেও খুঁজে বের করতে হবে আমাদের চারপাশের শক্তির "
            "নানা উৎস ও রহস্য। শক্তির এই অভিযান শুরু করবে?"
        ),
        "characters": ["মিতু"],
        "unlocked_by_default": False,
    },
]


def parse_cell(col: str, val: str):
    if col in JSON_ARRAY_COLS:
        if not val:
            return {} if col == "test_values" else []
        try:
            return json.loads(val)
        except json.JSONDecodeError:
            return val
    if col in INT_COLS:
        if val == "" or val is None:
            return None
        try:
            return int(val)
        except ValueError:
            return val
    if col in FLOAT_COLS:
        if val == "" or val is None:
            return None
        try:
            return float(val)
        except ValueError:
            return val
    if col in BOOL_COLS:
        if val == "true":
            return True
        if val == "false":
            return False
        return val
    return val


def csv_to_rows(path: Path) -> list:
    with path.open("r", encoding="utf-8-sig", newline="") as fh:
        reader = csv.DictReader(fh)
        return [{k: parse_cell(k, v) for k, v in row.items()} for row in reader]


def jsonl_to_rows(path: Path) -> list:
    rows = []
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip():
            rows.append(json.loads(line))
    return rows


def _sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _bundle_hash(dir_: Path, names: list) -> str:
    h = hashlib.sha256()
    for name in sorted(names):
        p = dir_ / name
        if not p.is_file():
            continue
        h.update(name.encode("utf-8")); h.update(b"\0"); h.update(p.read_bytes()); h.update(b"\0")
    return h.hexdigest()


def verify() -> int:
    if not DATASET_PHY.exists():
        print("dataset/physics/ missing.", file=sys.stderr); return 1
    if not APP_DATA.exists():
        print("app/data/ missing. Run with --sync-app first.", file=sys.stderr); return 1
    manifest_path = DATASET_PHY / "manifest.json"
    if not manifest_path.is_file():
        print("dataset/physics/manifest.json missing.", file=sys.stderr); return 1
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    names = list(manifest.get("files", {}).keys()) + ["chapters_meta.json", "manifest.json"]
    bad = []
    missing = []
    for name in sorted(set(names)):
        src = DATASET_PHY / name
        dst = APP_DATA / name
        if not src.is_file():
            missing.append(f"dataset/physics/{name}"); continue
        if not dst.is_file():
            missing.append(f"app/data/{name}"); continue
        if _sha256(src) != _sha256(dst):
            bad.append(name)
    if missing or bad:
        for m in missing: print(f"MISSING {m}", file=sys.stderr)
        for b in bad: print(f"DRIFT   {b}", file=sys.stderr)
        print(f"VERIFY FAILED: {len(missing)} missing, {len(bad)} drifted", file=sys.stderr); return 1
    print(f"VERIFY OK: {len(names)} files, hash={_bundle_hash(APP_DATA, names)[:12]}"); return 0


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--sync-app", action="store_true")
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args()

    if args.verify:
        sys.exit(verify())

    if not DATASET_PHY.exists():
        raise SystemExit("dataset/physics/ missing. Run dataset/tools/build.py first.")

    DATASET_PHY.mkdir(parents=True, exist_ok=True)
    if args.sync_app:
        APP_DATA.mkdir(parents=True, exist_ok=True)

    exported = {}
    source_names = [
        "answer_verification.json",
        "bondhu_bot.jsonl",
        "concept_registry.csv",
        "folafol_jachai.csv",
        "formula_registry.csv",
        "hint_ladders.json",
        "misconception_registry.csv",
        "mission_challenges.csv",
        "mission_scenes.json",
        "reference_tables.json",
        "textbook_errata.csv",
        "textbook_inventory.csv",
        "virtual_lab_experiments.json",
        "virtual_lab_parameters.csv",
        "why_reasoning.json",
    ]
    for name in sorted(source_names):
        p = DATASET_PHY / name
        if not p.is_file():
            continue
        if p.suffix == ".json":
            rows = json.loads(p.read_text(encoding="utf-8"))
            out_name = p.name
        elif p.suffix == ".csv":
            rows = csv_to_rows(p)
            out_name = p.with_suffix(".json").name
        elif p.suffix == ".jsonl":
            rows = jsonl_to_rows(p)
            out_name = p.with_suffix(".json").name
        else:
            continue

        payload = json.dumps(rows, ensure_ascii=False, indent=2)
        (DATASET_PHY / out_name).write_text(payload, encoding="utf-8")
        if args.sync_app:
            (APP_DATA / out_name).write_text(payload, encoding="utf-8")
        exported[out_name] = len(rows) if isinstance(rows, list) else len(rows.keys())

    meta_payload = json.dumps(CHAPTERS_META, ensure_ascii=False, indent=2)
    (DATASET_PHY / "chapters_meta.json").write_text(meta_payload, encoding="utf-8")
    if args.sync_app:
        (APP_DATA / "chapters_meta.json").write_text(meta_payload, encoding="utf-8")

    bundle_names = sorted(list(exported.keys()) + ["chapters_meta.json"])
    content_hash = _bundle_hash(DATASET_PHY, bundle_names)
    manifest = {
        "version": "0.1.1-stage0",
        "files": exported,
        "chapters": [c["chapter_id"] for c in CHAPTERS_META],
        "content_hash": content_hash,
    }
    manifest_payload = json.dumps(manifest, ensure_ascii=False, indent=2)
    (DATASET_PHY / "manifest.json").write_text(manifest_payload, encoding="utf-8")
    if args.sync_app:
        (APP_DATA / "manifest.json").write_text(manifest_payload, encoding="utf-8")

    print("Exported JSON bundle:", manifest)


if __name__ == "__main__":
    main()
