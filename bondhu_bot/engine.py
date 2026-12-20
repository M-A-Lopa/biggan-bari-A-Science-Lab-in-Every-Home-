"""Bondhu AI engine: matches what a student typed to authored dataset entries.

It never writes text. It returns ids; the app shows the authored Bangla for them.
Topics are found by meaning (multilingual-e5-small, fine-tuned copy in model/) and spelling
(character TF-IDF) in equal parts; together they beat either one alone.
"""
from __future__ import annotations

import json
import math
import os
import re
import unicodedata
from collections import defaultdict
from pathlib import Path

import numpy as np

# Windows Smart App Control blocks a file in the optional "kernels" package, so run without it.
os.environ.setdefault("USE_HUB_KERNELS", "0")

ROOT = Path(__file__).resolve().parent
DATA = ROOT.parent / "dataset" / "physics"
BASE_MODEL = "intfloat/multilingual-e5-small"
TUNED_DIR = ROOT / "model" / "e5-small-ft"
CALIBRATION = ROOT / "model" / "calibration.json"
HEAD = ROOT / "model" / "wrongness.npz"
ANSWER_CALIBRATION = ROOT / "model" / "answer_calibration.json"

# The student is stating something, not asking: a match here counts as a detected misconception.
ASSERTING = {"misconception_correction", "calculation_help", "step_by_step_solution", "hint_request"}

_DIGITS = str.maketrans("০১২৩৪৫৬৭৮৯", "0123456789")

# "Mass and weight are not the same" must never be read as "they are the same".
SAYS_DIFFERENT = re.compile(r"(এক|একই|সমান) ?(না|নয়|নয়)(?! ?\?)|আলাদা|ভিন্ন|\b(ek|eki|same|shoman) (na|noy)\b|\b(alada|vinno|bhinno)\b")
SAYS_SAME = re.compile(r"এক|সমান|\b(ek|eki|same|shoman)\b")
# A whole sentence of the form "X and Y are the same", on a topic whose mistake is exactly that.
CALLS_SAME = re.compile(r"^\S+ (আর|ও|এবং|r|ar|and|o) \S+ (তো |দুটোই |to |dutoi |duitai )?(একই|এক|same|eki|ek)( e| i)?"
                        r"( জিনিস| রাশি| কথা| jinis| jinish| kotha)?[।.!]*$")
# Concept entries are phrased as "... কী?", so any "... কী?" is a little like them: ask for more.
CONCEPT_CONFIDENCE = 0.8
# Never answer below this, whatever the calibration says: it keeps off-topic replies down.
ANSWER_FLOOR = 0.6
# A reason this close to an authored one is the same reason; no second opinion needed.
SAME_REASON = 0.9

# After a wrong answer, praising a wrong idea does harm, so "your thinking is right" needs a closer match.
# Measured on held-out reasons: at 0.7 28% of the wrong ideas were praised, at 0.8 with the head 3%.
RIGHT_THINKING = 0.8

# The sums a student may name in a reason. "41 times added" is a multiplication.
_SUMS = {"multiply": r"গুণ|\b(gun|goon)\b", "divide": r"ভাগ (কর|দি|দে|হব)|দিয়ে ভাগ|\b(vag|bhag) (k|d|h)|diye (vag|bhag)\b",
         "add": r"যোগ|\b(jog|zog)\b", "subtract": r"বিয়োগ|বাদ (দি|দে|কর)|\b(biyog|biog)\b|\bbad (d|k)"}
_REPEATED_ADDING = re.compile(r"বার যোগ|\bbar (jog|zog)\b")


def norm(text: str) -> str:
    t = unicodedata.normalize("NFC", text).translate(_DIGITS).lower()
    t = t.replace("\u200c", "").replace("\u200d", "")
    return re.sub(r"\s+", " ", t).strip()


def load(name: str) -> list[dict]:
    return json.loads((DATA / f"{name}.json").read_text(encoding="utf-8"))


def sums_in(text: str) -> set[str]:
    """Which sums a reason names. Meaning alone puts "I added 150 and 41" next to "I multiplied 150 by 41"."""
    t = _REPEATED_ADDING.sub("গুণ", norm(text))
    return {name for name, pattern in _SUMS.items() if re.search(pattern, t)}


# --- What the model searches -------------------------------------------------

def bot_entries(rows: list[dict]) -> list[dict]:
    variants = json.loads((ROOT / "training/banglish_variants.json").read_text(encoding="utf-8"))["rows"]
    out = []
    for r in rows:
        mid = r["misconception_id"]
        for text in (r["student_input_bn"], r["student_input_banglish"], variants.get(r["example_id"])):
            if not text:
                continue
            out.append({
                "kind": "example", "text": text, "id": r["example_id"], "chapter": r["chapter_id"],
                "target": mid or "topic:" + r["split_group_id"], "misconception": mid,
                "asserts": bool(mid) and r["intent"] in ASSERTING, "category": r["category"],
                "intent": r["intent"], "concepts": r["concept_ids"], "group": r["split_group_id"],
            })
    return out


def right_statements() -> list[list[str]]:
    return json.loads((ROOT / "training/right_statements.json").read_text(encoding="utf-8"))["rows"]


def registry_entries() -> list[dict]:
    """Wrong beliefs, the matching right statements, and concept names with definitions."""
    out = []
    for m in load("misconception_registry"):
        base = {"id": m["misconception_id"], "chapter": m["chapter_id"], "misconception": m["misconception_id"],
                "category": m["error_category"], "concepts": [m["concept_id"]], "group": ""}
        for text in (m["misconception_name_bn"], m["incorrect_belief_bn"]):
            out.append({**base, "kind": "belief", "text": text, "target": m["misconception_id"], "asserts": True,
                        "intent": "misconception_correction"})
        for text in re.split(r"(?<=।)\s+", m["correct_understanding_bn"]):
            if len(text) > 12:
                out.append({**base, "kind": "correct", "text": text, "target": "ok:" + m["misconception_id"],
                            "asserts": False, "intent": "correct_statement", "category": ""})
    concepts = {m["misconception_id"]: m["concept_id"] for m in load("misconception_registry")}
    for mid, *texts in right_statements():
        for text in texts:
            out.append({"kind": "correct", "text": text, "id": mid, "chapter": mid[:8], "misconception": mid,
                        "target": "ok:" + mid, "asserts": False, "intent": "correct_statement", "category": "",
                        "concepts": [concepts[mid]], "group": "right:" + texts[0]})
    for c in load("concept_registry"):
        base = {"kind": "concept", "id": c["concept_id"], "chapter": c["chapter_id"], "misconception": "",
                "target": "concept:" + c["concept_id"], "asserts": False, "category": "curiosity",
                "intent": "concept_explanation", "concepts": [c["concept_id"]], "group": ""}
        for text in (f"{c['concept_name_bn']} কী?", f"{c['concept_name_bn']} কাকে বলে? {c['definition_bn']}",
                     f"{c['concept_name_en']} ki?" if c.get("concept_name_en") else ""):
            if text:
                out.append({**base, "text": text})
    return out


def why_entries(rows: list[dict]) -> list[dict]:
    out = []
    for r in rows:
        for key in ("reasoning_bn", "reasoning_banglish"):
            out.append({
                "kind": "why", "text": r[key], "id": r["reasoning_id"], "chapter": r["chapter_id"],
                "target": r["reasoning_label"], "label": r["reasoning_label"], "challenge": r["challenge_id"],
                "misconception": r["misconception_id"], "category": r["error_category"],
                "concepts": r["concept_ids"], "group": r["split_group_id"], "answer_correct": r["answer_correct"],
            })
    return out


# --- Encoders ----------------------------------------------------------------

class SentenceModel:
    def __init__(self, name: str | Path, prefix: str = "", device: str | None = None):
        from sentence_transformers import SentenceTransformer
        self.model = SentenceTransformer(str(name), device=device)
        self.prefix = prefix

    def __call__(self, texts: list[str]) -> np.ndarray:
        return self.model.encode([self.prefix + norm(t) for t in texts], batch_size=64,
                                 normalize_embeddings=True, show_progress_bar=False)


class SpellingModel:
    """Compares words by their letters, which copes with Banglish that has no fixed spelling."""

    def __init__(self, texts: list[str]):
        from sklearn.feature_extraction.text import TfidfVectorizer
        self.model = TfidfVectorizer(analyzer="char_wb", ngram_range=(2, 4), sublinear_tf=True, preprocessor=norm).fit(texts)
        self.matrix = self.model.transform(texts)

    def sims(self, queries: list[str]) -> np.ndarray:
        return (self.model.transform(queries) @ self.matrix.T).toarray()


# --- Ranking -----------------------------------------------------------------

def topic(entry: dict) -> str:
    """A misconception and the right statement about it are one topic."""
    return entry["target"].removeprefix("ok:")


def rank(sims: np.ndarray, entries: list[dict], top: int = 5, key=topic) -> list[tuple[str, float, dict]]:
    """Best entry of each topic, highest first."""
    seen, out = set(), []
    for i in np.argsort(-sims):
        target = key(entries[i])
        if target in seen:
            continue
        seen.add(target)
        out.append((target, float(sims[i]), entries[i]))
        if len(out) == top:
            break
    return out


def features(ranked: list) -> list[float]:
    """How sure is the top match: its similarity, and its lead over the next target."""
    first = ranked[0][1]
    second = ranked[1][1] if len(ranked) > 1 else 0.0
    return [first, first - second]


class WrongnessHead:
    """Does a sentence sound like a mistaken idea or a right one? Similarity alone cannot tell
    "mass and weight are the same" from "are not the same"; this small classifier does better."""

    def __init__(self, weights: np.ndarray, bias: float):
        self.weights, self.bias = weights, bias

    @classmethod
    def train(cls, vectors: np.ndarray, wrong: list[int]) -> "WrongnessHead":
        from sklearn.linear_model import LogisticRegression
        lr = LogisticRegression(C=27, max_iter=3000, class_weight="balanced").fit(vectors, wrong)
        return cls(lr.coef_[0], float(lr.intercept_[0]))

    def __call__(self, vectors: np.ndarray) -> np.ndarray:
        return vectors @ self.weights + self.bias


def wrongness_rows(entries: list[dict], why: list[dict]) -> tuple[list[str], list[int]]:
    """Training sentences for the head, with 1 for a mistaken idea and 0 for a right one."""
    rows = [(e["text"], int(e["asserts"])) for e in entries if e["asserts"] or e["kind"] == "correct"]
    rows += [(e["text"], int(e["label"] == "flawed")) for e in why if e["label"] != "vague"]
    return [t for t, _ in rows], [y for _, y in rows]


class Calibration:
    """Turns similarity and lead into the chance that the top match is right."""

    def __init__(self, data: dict):
        self.data = data

    def confidence(self, ranked: list) -> float:
        d = self.data
        z = d["bias"] + sum(w * (x - m) / s for w, x, m, s in zip(d["weights"], features(ranked), d["mean"], d["std"]))
        return 1.0 / (1.0 + math.exp(-z))


# --- Written answers (ফলাফল যাচাই) ------------------------------------------------

# Here students describe someone else's mistake, which looks just like making it.
NOT_READ = {"error_identification"}


def sentences(text: str) -> list[str]:
    """A written answer can hold a right and a wrong idea, so it is read sentence by sentence."""
    parts = [p.strip() for p in re.split(r"[।!?\n]+|(?<!\d)\.(?!\d)", text)]
    return [p for p in parts if len(p.split()) >= 3] or [text.strip()]


def answer_entries(entries: list[dict]) -> list[dict]:
    """Mistaken ideas, the right statements about them, and the model answers sentence by sentence."""
    out = [e for e in entries if e["asserts"] or e["kind"] == "correct"]
    for q in load("folafol_jachai"):
        if q["grading_mode"] == "self_assessed":
            out += [{"kind": "model", "text": t, "question": q["question_id"], "asserts": False, "misconception": ""}
                    for t in sentences(q["model_answer_bn"])]
    return out


def read_answer(question: dict, pieces: list[str], sims: np.ndarray, wrongness: np.ndarray, entries: list[dict],
                concept_of: dict[str, str]) -> dict:
    """The misconception the answer comes closest to stating, the sentence, and how strong the signs are."""
    model = [i for i, e in enumerate(entries) if e.get("question") == question["question_id"]]
    wrong_of, right_of = defaultdict(list), defaultdict(list)
    for i, e in enumerate(entries):
        if e["kind"] != "model":
            (wrong_of if e["asserts"] else right_of)[e["misconception"]].append(i)
    best = None
    for p, piece in enumerate(pieces):
        says_different = bool(SAYS_DIFFERENT.search(norm(piece)))
        for mid, idx in wrong_of.items():
            top = max(idx, key=lambda i: sims[p, i])
            if says_different and SAYS_SAME.search(norm(entries[top]["text"])):
                continue
            wrong = float(sims[p, top])
            lead = wrong - float(max(sims[p, i] for i in right_of[mid] + model))
            if best is None or wrong + lead > best["strength"]:
                near = mid in question["misconception_ids"] or concept_of[mid] in question["concept_ids"]
                best = {"strength": wrong + lead, "misconception_id": mid, "sentence": piece, "entry": entries[top],
                        "x": [wrong, lead, float(wrongness[p]), float(near)]}
    return best


def flag_chance(calibration: dict, x: list[float]) -> float:
    z = calibration["bias"] + sum(w * (v - m) / s for w, v, m, s in zip(calibration["weights"], x, calibration["mean"], calibration["std"]))
    return 1.0 / (1.0 + math.exp(-z))


class Engine:
    def __init__(self, device: str | None = None):
        name = TUNED_DIR if TUNED_DIR.exists() else BASE_MODEL
        self.encode = SentenceModel(name, "query: ", device)
        meta = json.loads(CALIBRATION.read_text(encoding="utf-8"))
        self.version = meta["model_version"]
        self.threshold = max(meta["threshold"], ANSWER_FLOOR)
        self.wrong_cut = meta["wrong_cut"]
        head = np.load(HEAD)
        self.head = WrongnessHead(head["weights"], float(head["bias"]))
        self.why_threshold = meta["why_threshold"]
        self.why_lead = meta["why_lead"]
        self.calibration = Calibration(meta["calibration"])
        self.entries = bot_entries(load("bondhu_bot")) + registry_entries()
        self.vectors = self.encode([e["text"] for e in self.entries])
        self.spelling = SpellingModel([e["text"] for e in self.entries])
        self.why = why_entries(load("why_reasoning"))
        self.why_vectors = self.encode([e["text"] for e in self.why])
        self.why_sums = [sums_in(e["text"]) for e in self.why]
        self.same_topics = {m["misconception_id"] for m in load("misconception_registry") if "একই" in m["misconception_name_bn"]}
        self.challenges = {c["challenge_id"]: c for c in load("mission_challenges")}
        self.open_questions = {q["question_id"]: q for q in load("folafol_jachai")
                               if q["grading_mode"] == "self_assessed" and q["question_type"] not in NOT_READ}
        self.concept_of = {m["misconception_id"]: m["concept_id"] for m in load("misconception_registry")}
        self.answers = answer_entries(self.entries)
        self.answer_vectors = self.encode([e["text"] for e in self.answers])
        self.answer_calibration = json.loads(ANSWER_CALIBRATION.read_text(encoding="utf-8"))

    def _closeness(self, text: str, q: np.ndarray) -> np.ndarray:
        return (self.vectors @ q + self.spelling.sims([text])[0]) / 2

    def _search(self, sims: np.ndarray, keep) -> tuple[list, float]:
        """Topics by closeness, and the confidence in the first."""
        idx = [i for i, e in enumerate(self.entries) if keep(e)]
        if not idx:
            return [], 0.0
        ranked = rank(sims[idx], [self.entries[i] for i in idx])
        return ranked, self.calibration.confidence(ranked)

    def _sounds_wrong(self, q: np.ndarray) -> bool:
        return float(self.head(q)) >= self.wrong_cut

    def ask(self, text: str, chapter: str = "") -> dict:
        """A question or remark typed to Bondhu Bot."""
        q = self.encode([text])[0]
        sims = self._closeness(text, q)
        ranked, confidence = self._search(sims, lambda e: True)
        if confidence < self.threshold and chapter:
            local = self._search(sims, lambda e: e["chapter"] == chapter)
            if local[1] > confidence:
                ranked, confidence = local
        best = ranked[0][2]
        sure = confidence >= (CONCEPT_CONFIDENCE if best["kind"] == "concept" else self.threshold)
        mid = best["misconception"]
        if mid in self.same_topics and CALLS_SAME.match(norm(text)):
            wrong = max((i for i, e in enumerate(self.entries) if e["misconception"] == mid and e["asserts"]), key=lambda i: sims[i])
            return self._result(self.entries[wrong], confidence, sure)
        denies = bool(SAYS_DIFFERENT.search(norm(text)) and SAYS_SAME.search(norm(best["text"])))
        if best["asserts"] and (denies or not self._sounds_wrong(q)):
            # Right topic, but the student may be saying the right thing: claim nothing.
            best = {**best, "kind": "correct", "id": best["misconception"], "asserts": False, "intent": "correct_statement"}
        return self._result(best, confidence, sure)

    def check_reason(self, text: str, challenge_id: str, answer_correct: bool) -> dict:
        """The "কেন?" box: is the reason behind an answer sound, flawed or empty?"""
        q = self.encode([text])[0]
        mine = [i for i, e in enumerate(self.why) if e["challenge"] == challenge_id]
        named = sums_in(text)
        right_sums = set().union(*(self.why_sums[i] for i in mine if self.why[i]["label"] == "sound"))
        wrong_sum = bool(right_sums and named - right_sums)
        # Leave out reasons that name another sum than the student did.
        idx = [i for i in mine if not (named and self.why_sums[i] and not named & self.why_sums[i])
               and not (wrong_sum and self.why[i]["label"] == "sound")]
        if idx:
            ranked = rank(self.why_vectors[idx] @ q, [self.why[i] for i in idx])
            _, score, best = ranked[0]
            close = score >= self.why_threshold and features(ranked)[1] >= self.why_lead
            if not answer_correct and best["label"] == "sound":
                close = score >= SAME_REASON or (score >= RIGHT_THINKING and not self._sounds_wrong(q))
            # Calling the reason behind a right answer wrong needs both the match and the head.
            doubtful = answer_correct and best["label"] == "flawed" and score < SAME_REASON and not self._sounds_wrong(q)
            if close and not doubtful:
                # The same idea may be written for both a right and a wrong answer: take the feedback that fits.
                fitting = [i for i in idx if self.why[i]["label"] == best["label"] and self.why[i]["answer_correct"] == answer_correct]
                if fitting and best["answer_correct"] != answer_correct:
                    nearest = max(fitting, key=lambda i: self.why_vectors[i] @ q)
                    if self.why_vectors[nearest] @ q >= SAME_REASON:
                        best = self.why[nearest]
                out = self._result(best, score, True)
                out["reasoning_label"], out["reasoning_id"] = best["label"], best["id"]
                # Feedback written for a right answer must not be shown after a wrong one.
                out["feedback_fits"] = bool(best["answer_correct"]) == answer_correct
                return out
            if not answer_correct and best["label"] == "sound" and score >= self.why_threshold:
                return self._result(best, score, False)  # probably right thinking: claim nothing either way
        # No authored reason is close: look for a known misconception about this challenge.
        ch = self.challenges.get(challenge_id, {})
        near = set(ch.get("concept_ids", []))
        known = set(ch.get("misconception_ids", []))
        ranked, confidence = self._search(self._closeness(text, q), lambda e: e["kind"] != "concept" and (
            e["misconception"] in known or near & set(e["concepts"])))
        if not ranked:
            return self._result(None, 0.0, False)
        best = ranked[0][2]
        sure = confidence >= self.threshold and best["asserts"] and self._sounds_wrong(q)
        out = self._result(best, confidence, sure)
        if sure:
            out["reasoning_label"] = "flawed"
        return out

    def check_written(self, text: str, question_id: str) -> dict:
        """A written ফলাফল যাচাই answer: which misconception, if any, should the teacher look at?
        It says nothing about marks. matched_text is the sentence that raised the flag."""
        question = self.open_questions.get(question_id)
        if question is None:
            return self._result(None, 0.0, False)
        pieces = sentences(text)
        q = self.encode(pieces)
        found = read_answer(question, pieces, q @ self.answer_vectors.T, self.head(q), self.answers, self.concept_of)
        if found is None:
            return self._result(None, 0.0, False)
        chance = flag_chance(self.answer_calibration, found["x"])
        out = self._result(found["entry"], chance, chance >= self.answer_calibration["threshold"])
        if out["misconception_id"]:
            out["matched_text"] = found["sentence"]
        return out

    def _result(self, e: dict | None, confidence: float, sure: bool) -> dict:
        out = {"status": "confident" if sure else "unsure", "misconception_id": "", "error_category": "", "intent": "",
               "concept_ids": [], "matched_kind": "", "matched_id": "", "reasoning_label": "", "reasoning_id": "",
               "feedback_fits": False, "confidence": round(confidence, 3), "model_version": self.version}
        if e is None:
            return out
        out.update(matched_kind=e["kind"], matched_id=e["id"], concept_ids=e["concepts"], intent=e.get("intent", ""))
        if sure and (e.get("asserts") or e["kind"] == "why"):
            out.update(misconception_id=e["misconception"], error_category=e["category"])
        return out
