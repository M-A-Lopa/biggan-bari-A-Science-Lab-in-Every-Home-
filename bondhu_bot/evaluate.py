"""Compares ways of matching student sentences; writes eval/results.json and model/calibration.json.

Two tests, each 5-fold, with the held-out sentences (Bangla and Banglish together) removed from the
index, the fine-tuning data and the threshold fitting:
  new_idea  a whole paraphrase group is held out: the student says something unlike any example
  reworded  single sentences are held out: other wordings of the same idea are known
"python evaluate.py keyword" runs only the systems whose name contains the word and updates their rows.
"""
from __future__ import annotations

import json
import re
import sys
import time

import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import f1_score
from sklearn.model_selection import GroupKFold, KFold

from engine import (BASE_MODEL, CALIBRATION, ROOT, SAME_REASON, SentenceModel, SpellingModel, WrongnessHead, bot_entries, features, load, norm, rank,
                    registry_entries, right_statements, why_entries, wrongness_rows)
from train import finetune, training_texts

VERSION = "e5-small-ft+tfidf-2026-12-18"
IN_USE = "fine-tuned + TF-IDF"  # the system the service runs
FOLDS = 5
ANSWER_PRECISION = 0.80     # of the replies the bot is confident about, this many must be on topic
MAX_FALSE_ALARM = 0.10      # of right statements, at most this many may be called a misconception
WHY_THRESHOLD, WHY_LEAD = 0.70, 0.0


def keyword_sims(queries, texts, _):
    """Word overlap, as in app/scripts/bondhu_bot/bondhu_bot.gd."""
    gd = (ROOT.parent / "app/scripts/bondhu_bot/bondhu_bot.gd").read_text(encoding="utf-8")
    stop = {norm(w) for w in re.findall(r'"([^"]+)"', gd.split("_STOPWORDS")[1].split("]")[0])}

    def words(t):
        t = re.sub(r"[।?.,!:;'\"()\[\]{}\-—–/\\*]", " ", norm(t))
        return {w for w in t.split() if w not in stop and (len(w) > 1 or w.isdigit())}

    a, b = [words(t) for t in queries], [words(t) for t in texts]
    return np.array([[len(x & y) / len(x | y) if x and y else 0.0 for y in b] for x in a])


def tfidf_sims(queries, texts, _):
    return SpellingModel(texts).sims(queries)


def model_sims(name, prefix=""):
    enc = SentenceModel(name, prefix)

    def sims(queries, texts, context):
        context["encoder"] = enc
        return enc(queries) @ enc(texts).T
    return sims


def tuned_sims(queries, texts, context):
    if "encoder" not in context:
        context["encoder"] = finetune(context["classes"])
    enc = context["encoder"]
    return enc(queries) @ enc(texts).T


def combined_sims(queries, texts, context):
    """Meaning (fine-tuned e5) and spelling (TF-IDF) in equal parts. The "কেন?" box keeps using e5 alone."""
    context["why_sims"] = tuned_sims
    return (tuned_sims(queries, texts, context) + tfidf_sims(queries, texts, context)) / 2


def run(sims_fn, protocol, bot, registry, why, extra, reworded) -> dict:
    if protocol == "new_idea":
        bot_folds = list(GroupKFold(FOLDS).split(bot, groups=[r["split_group_id"] for r in bot]))
        why_folds = list(GroupKFold(FOLDS).split(why, groups=[r["split_group_id"] for r in why]))
    else:
        bot_folds = list(KFold(FOLDS, shuffle=True, random_state=1).split(bot))
        why_folds = list(KFold(FOLDS, shuffle=True, random_state=1).split(why))
    right_rows = right_statements()
    right_folds = list(KFold(FOLDS, shuffle=True, random_state=1).split(right_rows))
    recs, why_recs, reword_recs = [], [], []
    for f in range(FOLDS):
        (tr, te), (wtr, wte) = bot_folds[f], why_folds[f]
        held_right = [right_rows[i] for i in right_folds[f][1]]
        hidden = {"right:" + r[1] for r in held_right}
        entries = bot_entries([bot[i] for i in tr]) + [e for e in registry if e["group"] not in hidden]
        why_index = why_entries([why[i] for i in wtr])
        context = {"classes": training_texts(entries, why_index)}
        queries = [("item", lang, bot[i], bot[i][f"student_input_{lang}"]) for i in te for lang in ("bn", "banglish")]
        for mid, bn, bl in extra["correct"][f::FOLDS]:
            queries += [("correct", "bn", mid, bn), ("correct", "banglish", mid, bl)]
        for mid, bn, bl in held_right:
            queries += [("right", "bn", mid, bn), ("right", "banglish", mid, bl)]
        for bn, bl in extra["off_topic"][f::FOLDS]:
            queries += [("off", "bn", None, bn), ("off", "banglish", None, bl)]
        sims = sims_fn([q[3] for q in queries], [e["text"] for e in entries], context)
        enc, head = context.get("encoder"), None
        if enc:
            texts, wrong = wrongness_rows(entries, why_index)
            head = WrongnessHead.train(enc(texts), wrong)
        # Keyword systems have no vectors, so nothing but similarity can vouch for a claim.
        wrongness = head(enc([q[3] for q in queries])) if head else np.zeros(len(queries))
        for (kind, lang, ref, text), row, w in zip(queries, sims, wrongness):
            ranked = rank(row, entries)
            best = ranked[0][2]
            rec = {"fold": f, "kind": kind, "lang": lang, "x": features(ranked), "text": text, "got": ranked[0][0],
                   "asserts": best["asserts"], "wrong": float(w), "right": False}
            if kind == "item":
                mid = ref["misconception_id"]
                rec.update(mid=mid, states=bool(mid) and ref["intent"] == "misconception_correction", category=ref["category"],
                           pred_category=best["category"] or "none", top3=mid in [t for t, _, _ in ranked[:3]],
                           right=ranked[0][0] == mid if mid else bool(set(best["concepts"]) & set(ref["concept_ids"])))
            elif kind in ("correct", "right"):
                rec["right"] = ranked[0][0] == ref
            recs.append(rec)

        def judge(asked, index, out):
            ws = context.get("why_sims", sims_fn)([a[3] for a in asked], [e["text"] for e in index], context)
            wrongness = head(enc([a[3] for a in asked])) if head else np.zeros(len(asked))
            for (challenge, correct, label, text), row, w in zip(asked, ws, wrongness):
                idx = [i for i, e in enumerate(index) if e["challenge"] == challenge]
                ranked = rank(row[idx], [index[i] for i in idx]) if idx else [("none", 0.0, {})]
                out.append({"label": label, "got": ranked[0][0], "x": features(ranked), "answer_correct": correct, "wrong": float(w),
                            "fold": f, "text": text})

        judge([(why[i]["challenge_id"], why[i]["answer_correct"], why[i]["reasoning_label"], why[i][f"reasoning_{lang}"])
               for i in wte for lang in ("bn", "banglish")], why_index, why_recs)
        # Freshly worded reasons: the originals stay in the index, as in the real service.
        judge(reworded[f::FOLDS], why_entries(why), reword_recs)
    return {"recs": recs, "why_unseen": why_recs, "why_reworded": reword_recs}


def fit(recs) -> dict:
    x, y = np.array([r["x"] for r in recs]), np.array([r["right"] for r in recs])
    mean, std = x.mean(0), x.std(0) + 1e-9
    lr = LogisticRegression(C=10).fit((x - mean) / std, y)
    return {"mean": mean.tolist(), "std": std.tolist(), "weights": lr.coef_[0].tolist(), "bias": float(lr.intercept_[0])}


def confidence(c, recs):
    return 1 / (1 + np.exp(-(((np.array([r["x"] for r in recs]) - c["mean"]) / c["std"]) @ c["weights"] + c["bias"])))


def pick(recs) -> dict:
    """Calibration, the confidence needed to answer, and how wrong a sentence must sound to be called a misconception."""
    c = fit(recs)
    conf = confidence(c, recs)
    right = np.array([r["right"] for r in recs])
    threshold = 0.95
    for t in np.arange(0.2, 0.96, 0.01):
        if (conf >= t).any() and right[conf >= t].mean() >= ANSWER_PRECISION:
            threshold = float(round(t, 2))
            break
    ok = [i for i, r in enumerate(recs) if r["kind"] in ("correct", "right")]
    # Judged on every right statement, whether or not its topic was clear.
    cut = float(np.quantile([recs[i]["wrong"] for i in ok], 1 - MAX_FALSE_ALARM))
    return {"calibration": c, "threshold": threshold, "wrong_cut": cut}


def mean(values) -> float:
    values = list(values)
    return float(np.mean(values)) if values else 0.0


def summarise(res) -> dict:
    recs = res["recs"]
    cuts = []
    for f in range(FOLDS):  # thresholds never see the fold they are judged on
        p = pick([r for r in recs if r["fold"] != f])
        cuts.append(p["wrong_cut"])
        mine = [r for r in recs if r["fold"] == f]
        for r, c in zip(mine, confidence(p["calibration"], mine)):
            r["on"] = bool(c >= p["threshold"])
            r["claims"] = r["on"] and r["asserts"] and r["wrong"] >= p["wrong_cut"]
    out = {}
    for lang in ("bn", "banglish", "both"):
        rows = [r for r in recs if lang in (r["lang"], "both")]
        items = [r for r in rows if r["kind"] == "item"]
        lab = [r for r in items if r["mid"]]
        states = [r for r in items if r["states"]]
        ok = [r for r in rows if r["kind"] == "correct"]
        claims = [r for r in items + ok if r["claims"]]
        out[lang] = {
            "n": len(items), "n_labelled": len(lab),
            "top1": mean(r["right"] for r in lab), "top3": mean(r["top3"] for r in lab),
            "misconception_macro_f1": f1_score([r["mid"] for r in lab], [r["got"] for r in lab], average="macro",
                                               labels=sorted({r["mid"] for r in lab}), zero_division=0),
            "category_macro_f1": f1_score([r["category"] for r in items], [r["pred_category"] for r in items], average="macro",
                                          labels=sorted({r["category"] for r in items}), zero_division=0),
            "answered": mean(r["on"] for r in items),
            "right_when_answered": mean(r["right"] for r in items if r["on"]),
            "misconceptions_caught": mean(r["claims"] and r["right"] for r in states),
            "claims_right": mean(r["kind"] == "item" and r["right"] for r in claims),
            "false_alarm": mean(r["claims"] for r in ok),
            "false_alarm_more": mean(r["claims"] for r in rows if r["kind"] == "right"),
            "off_topic_answered": mean(r["on"] for r in rows if r["kind"] == "off"),
        }
    items = [r for r in recs if r["kind"] == "item"]
    shown = [r for r in items if r["x"][0] >= 0.45]
    out["shipped_keyword_rule"] = {"answered": len(shown) / len(items), "right_when_answered": mean(r["right"] for r in shown)}
    for key in ("why_unseen", "why_reworded"):
        out[key] = [why_row(res[key], t, lead, cuts) for t in (0.0, 0.5, 0.6, 0.7, 0.75, 0.8) for lead in (0.0, 0.1, 0.2)]
    return out


def why_row(w, t, lead, cuts) -> dict:
    """The "কেন?" box. Only a right answer can hide a wrong reason."""
    def judged(r):
        close = r["x"][0] >= t and r["x"][1] >= lead
        if not r["answer_correct"] and r["got"] == "sound":
            return False
        return close and not (r["answer_correct"] and r["got"] == "flawed" and r["x"][0] < SAME_REASON and r["wrong"] < cuts[r["fold"]])
    right = [r for r in w if r["answer_correct"]]
    flagged = [r for r in right if judged(r) and r["got"] == "flawed"]
    return {"t": t, "lead": lead, "judged": mean(judged(r) for r in w), "accuracy": mean(r["got"] == r["label"] for r in w if judged(r)),
            "flag_precision": mean(r["label"] == "flawed" for r in flagged),
            "hidden_found": mean(r in flagged for r in right if r["label"] == "flawed"),
            "sound_called_flawed": mean(r in flagged for r in right if r["label"] == "sound")}


SYSTEMS = {
    "keyword (current bot)": lambda: keyword_sims,
    "character TF-IDF": lambda: tfidf_sims,
    "LaBSE": lambda: model_sims("sentence-transformers/LaBSE"),
    "e5-small": lambda: model_sims(BASE_MODEL, "query: "),
    "e5-small fine-tuned": lambda: tuned_sims,
    "fine-tuned + TF-IDF": lambda: combined_sims,
}


def pct(x) -> str:
    return f"{100 * x:.0f}%"


def write_report(results, n_bot, n_why, n_reworded):
    lines = []
    for protocol, title in (("reworded", "Table 1. Sentences worded differently from known examples of the same idea"),
                            ("new_idea", "Table 2. Sentences expressing an idea in a way no example covers (hardest case)")):
        lines += [f"### {title}", "", "| System | Right topic, Bangla | Right topic, Banglish | Both | Right topic in top 3 | Error category macro-F1 "
                  "| Replies given confidently | On topic when confident | Misconceptions flagged | Right statements wrongly flagged | Off-topic answered |",
                  "|---|---|---|---|---|---|---|---|---|---|---|"]
        for name, r in results.items():
            b = r[protocol]["both"]
            lines.append("| " + " | ".join([name, pct(r[protocol]["bn"]["top1"]), pct(r[protocol]["banglish"]["top1"]), pct(b["top1"]), pct(b["top3"]),
                         f"{b['category_macro_f1']:.2f}", pct(b["answered"]), pct(b["right_when_answered"]), pct(b["misconceptions_caught"]),
                         pct(b["false_alarm"]), pct(b["off_topic_answered"])]) + " |")
        lines.append("")
    lines += ["### Table 3. The \"কেন?\" box", "", "| System | Reasons | Judged | Label right when judged | Hidden wrong reasons found | Sound reasons called wrong |",
              "|---|---|---|---|---|---|"]
    for name in results:
        for key, label in (("why_reworded", "reworded"), ("why_unseen", "unlike any authored reason")):
            w = next(x for x in results[name]["new_idea"][key] if x["t"] == WHY_THRESHOLD and x["lead"] == WHY_LEAD)
            lines.append(f"| {name} | {label} | {pct(w['judged'])} | {pct(w['accuracy']) if w['judged'] else '-'} | {pct(w['hidden_found'])} | {pct(w['sound_called_flawed'])} |")
    rule = results["keyword (current bot)"]["reworded"]["shipped_keyword_rule"]
    text = (ROOT / "eval/results_notes.md").read_text(encoding="utf-8")
    text = text.replace("{TABLES}", "\n".join(lines)).replace("{N_BOT}", str(n_bot)).replace("{N_WHY}", str(n_why))
    text = text.replace("{N_REWORDED}", str(n_reworded)).replace("{RULE_ANSWERED}", pct(rule["answered"])).replace("{RULE_RIGHT}", pct(rule["right_when_answered"]))
    (ROOT / "eval/results.md").write_text(text, encoding="utf-8")


def main():
    extra = json.loads((ROOT / "eval/extra_queries.json").read_text(encoding="utf-8"))
    reworded = json.loads((ROOT / "eval/why_paraphrases.json").read_text(encoding="utf-8"))["rows"]
    data = (load("bondhu_bot"), registry_entries(), load("why_reasoning"), extra, reworded)
    wanted = sys.argv[1:]
    old = ROOT / "eval/results.json"
    results = json.loads(old.read_text(encoding="utf-8")) if wanted and old.exists() else {}
    for name, make in SYSTEMS.items():
        if wanted and not any(w in name for w in wanted):
            continue
        fn, results[name] = make(), {}
        for protocol in ("new_idea", "reworded"):
            t0 = time.time()
            raw = run(fn, protocol, *data)
            s = results[name][protocol] = summarise(raw)
            if protocol == "new_idea":
                results[name]["thresholds"] = pick(raw["recs"])
            print(f"{name} / {protocol} ({time.time() - t0:.0f}s)")
            for lang in ("bn", "banglish", "both"):
                print("  ", lang, {k: round(v, 2) for k, v in s[lang].items()}, flush=True)
        for key in ("why_unseen", "why_reworded"):
            print("  ", key, *[" ".join(f"{v:.2f}" for v in r.values()) for r in results[name]["new_idea"][key]], sep="\n      ")
    results = {n: results[n] for n in SYSTEMS if n in results}
    old.write_text(json.dumps(results, indent=1), encoding="utf-8")
    write_report(results, len(data[0]), len(data[2]), len(reworded))
    if IN_USE in results and "thresholds" in results[IN_USE]:
        CALIBRATION.parent.mkdir(exist_ok=True)
        CALIBRATION.write_text(json.dumps({"model_version": VERSION, **results[IN_USE]["thresholds"],
                                           "why_threshold": WHY_THRESHOLD, "why_lead": WHY_LEAD}, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
