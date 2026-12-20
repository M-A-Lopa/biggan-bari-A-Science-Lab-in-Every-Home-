"""Flagging misconceptions in written ফলাফল যাচাই answers: compares the systems of evaluate.py.

5-fold cross-validation by question: an answer is judged by a flag set without any answer to its question.
No written answer is indexed or trained on.
Run one system at a time ("python evaluate_answers.py LaBSE"): each loads its own model.
Results go to eval/written_answers_results.json and .md; the system in use also writes model/answer_calibration.json.
"""
from __future__ import annotations

import json
import sys

import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import GroupKFold

from engine import (ANSWER_CALIBRATION, BASE_MODEL, NOT_READ, ROOT, TUNED_DIR, SentenceModel, SpellingModel, WrongnessHead, answer_entries,
                    bot_entries, flag_chance, load, read_answer, registry_entries, sentences, why_entries, wrongness_rows)
from evaluate import keyword_sims

IN_USE = "e5-small fine-tuned"  # best here; for questions the service adds TF-IDF
COMBINED = "fine-tuned + TF-IDF"
FOLDS = 5
MAX_FALSE_FLAG = 0.05  # of answers without a misconception, at most this many may be flagged
RESULTS = ROOT / "eval/written_answers_results.json"


def similarity(name: str):
    """(similarity function, encoder or None)"""
    spelling = lambda queries, texts: SpellingModel(texts).sims(queries)
    if name == "keyword (current bot)":
        return lambda queries, texts: keyword_sims(queries, texts, None), None
    if name == "character TF-IDF":
        return spelling, None
    enc = {"LaBSE": lambda: SentenceModel("sentence-transformers/LaBSE"), "e5-small": lambda: SentenceModel(BASE_MODEL, "query: "),
           }.get(name, lambda: SentenceModel(TUNED_DIR, "query: "))()
    meaning = lambda queries, texts: enc(queries) @ enc(texts).T
    if name == COMBINED:
        return lambda queries, texts: (meaning(queries, texts) + spelling(queries, texts)) / 2, enc
    return meaning, enc


SYSTEMS = ["keyword (current bot)", "character TF-IDF", "LaBSE", "e5-small", IN_USE, COMBINED]


def read_all(name: str) -> list[dict]:
    rows = json.loads((ROOT / "eval/written_answers.json").read_text(encoding="utf-8"))["rows"]
    questions = [q for q in load("folafol_jachai") if q["grading_mode"] == "self_assessed"]
    by_id = {q["question_id"]: q for q in questions}
    rows = [r for r in rows if by_id[r[0]]["question_type"] not in NOT_READ]
    concept_of = {m["misconception_id"]: m["concept_id"] for m in load("misconception_registry")}
    base = bot_entries(load("bondhu_bot")) + registry_entries()
    entries = answer_entries(base)
    pieces = [sentences(text) for _, _, text in rows]
    flat = [p for ps in pieces for p in ps]
    sims_fn, enc = similarity(name)
    sims = sims_fn(flat, [e["text"] for e in entries])
    wrongness = np.zeros(len(flat))
    if enc:
        texts, wrong = wrongness_rows(base, why_entries(load("why_reasoning")))
        wrongness = WrongnessHead.train(enc(texts), wrong)(enc(flat))
    out, at = [], 0
    for (qid, mid, text), ps in zip(rows, pieces):
        found = read_answer(by_id[qid], ps, sims[at:at + len(ps)], wrongness[at:at + len(ps)], entries, concept_of)
        at += len(ps)
        out.append({"question": qid, "text": text, "expected": mid, "got": found["misconception_id"], "x": found["x"]})
    return out


def fit(recs: list[dict]) -> dict:
    x = np.array([r["x"] for r in recs])
    y = np.array([r["expected"] == r["got"] for r in recs])
    mean, std = x.mean(0), x.std(0) + 1e-9
    lr = LogisticRegression(C=1.0).fit((x - mean) / std, y)
    c = {"mean": mean.tolist(), "std": std.tolist(), "weights": lr.coef_[0].tolist(), "bias": float(lr.intercept_[0])}
    sound = sorted((flag_chance(c, r["x"]) for r in recs if not r["expected"]), reverse=True)
    c["threshold"] = max(0.5, sound[int(MAX_FALSE_FLAG * len(sound))] + 1e-6)
    return c


def judge(recs: list[dict]) -> None:
    """Marks each answer with the flag of a model that never saw its question."""
    for tr, te in GroupKFold(FOLDS).split(recs, groups=[r["question"] for r in recs]):
        c = fit([recs[i] for i in tr])
        for i in te:
            recs[i]["chance"] = flag_chance(c, recs[i]["x"])
            recs[i]["on"] = recs[i]["chance"] >= c["threshold"]


def score(recs: list[dict]) -> dict:
    on = [r["on"] for r in recs]
    flawed = [(r, f) for r, f in zip(recs, on) if r["expected"]]
    sound = [f for r, f in zip(recs, on) if not r["expected"]]
    right = sum(f and r["got"] == r["expected"] for r, f in flawed)
    return {"flawed": len(flawed), "sound": len(sound), "topic": float(np.mean([r["got"] == r["expected"] for r, _ in flawed])),
            "caught": right / len(flawed), "wrong_name": sum(f for _, f in flawed) - right, "false_flags": int(sum(sound)),
            "precision": right / max(1, sum(on))}


def write_report(results: dict) -> None:
    lines = ["| System | Right misconception ranked first | Misconceptions flagged correctly | Flagged with the wrong name | Clean answers flagged | Flags that are right |",
             "|---|---|---|---|---|---|"]
    for name in SYSTEMS:
        if name in results:
            r = results[name]
            lines.append(f"| {name} | {100 * r['topic']:.0f}% | {100 * r['caught']:.0f}% ({round(r['caught'] * r['flawed'])} of {r['flawed']}) "
                         f"| {r['wrong_name']} | {r['false_flags']} of {r['sound']} | {100 * r['precision']:.0f}% |")
    notes = (ROOT / "eval/written_answers_notes.md").read_text(encoding="utf-8")
    (ROOT / "eval/written_answers_results.md").write_text(notes.replace("{TABLE}", "\n".join(lines)), encoding="utf-8")


def main() -> None:
    name = sys.argv[1]
    if name not in SYSTEMS:
        raise SystemExit(f"choose one of: {SYSTEMS}")
    recs = read_all(name)
    judge(recs)
    results = json.loads(RESULTS.read_text(encoding="utf-8")) if RESULTS.exists() else {}
    results[name] = score(recs)
    RESULTS.write_text(json.dumps(results, indent=1), encoding="utf-8")
    write_report(results)
    if name == IN_USE:
        ANSWER_CALIBRATION.write_text(json.dumps(fit(recs), indent=1), encoding="utf-8")
    print(name, json.dumps(results[name]))
    for r in recs:
        if r["on"] != bool(r["expected"]) or (r["on"] and r["got"] != r["expected"]):
            print("  ", r["question"][4:], r["expected"][4:] or "clean", "->", r["got"][4:] if r["on"] else "no flag", f"{r['chance']:.2f}", r["text"][:70])


if __name__ == "__main__":
    main()
