"""Fine-tunes e5-small so sentences about the same idea sit close together.

Supervised contrastive loss. Classes are misconceptions, topics and concepts; the RIGHT statement
about a misconception is its own class, so "mass and weight differ" moves away from "they are the same".
"""
from __future__ import annotations

import random
from collections import defaultdict

import numpy as np

from engine import BASE_MODEL, HEAD, TUNED_DIR, SentenceModel, WrongnessHead, bot_entries, load, norm, registry_entries, why_entries, wrongness_rows


def training_texts(entries: list[dict], why: list[dict]) -> dict[str, list[str]]:
    classes: dict[str, set[str]] = defaultdict(set)
    for e in entries:
        classes[e["target"]].add(e["text"])
    for e in why:  # reasons: same paraphrase group = same idea
        classes["why:" + e["group"]].add(e["text"])
    return {k: sorted(v) for k, v in classes.items() if len(v) > 1}


SPELLINGS = [("sh", "s"), ("bh", "v"), ("v", "bh"), ("ph", "f"), ("j", "z"), ("z", "j"), ("ee", "i"), ("oo", "u"), ("ch", "c"),
             ("kh", "k"), ("w", "o"), ("oy", "ay"), ("q", "k"), ("x", "ks"), ("y", "i"), ("o", "a"), ("e", "a"), ("ti", "ty")]


def respell(text: str) -> str:
    """Banglish has no fixed spelling, so vary it a little each time it is seen."""
    if not any("a" <= c <= "z" for c in text) or any("\u0980" <= c <= "\u09ff" for c in text):
        return text
    words = text.split()
    for i, w in enumerate(words):
        if w.isalpha() and len(w) > 2 and random.random() < 0.35:
            a, b = random.choice(SPELLINGS)
            words[i] = w.replace(a, b, 1)
    return " ".join(words)


def finetune(classes: dict[str, list[str]], epochs: int = 12, per_batch: int = 24, seed: int = 0, lr: float = 3e-5,
             heat: float = 0.05, base: str = BASE_MODEL, vary_spelling: bool = True) -> SentenceModel:
    import torch
    import torch.nn.functional as F

    random.seed(seed)
    torch.manual_seed(seed)
    enc = SentenceModel(base, "query: " if "e5" in base else "")
    model = enc.model
    opt = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=0.01)
    names = list(classes)
    model.train()
    for _ in range(epochs):
        random.shuffle(names)
        for start in range(0, len(names), per_batch):
            texts, labels = [], []
            picked = names[start:start + per_batch]
            # Put the right and the wrong version of an idea in the same batch.
            for n in list(picked):
                twin = n[3:] if n.startswith("ok:") else "ok:" + n
                if twin in classes and twin not in picked:
                    picked.append(twin)
            for label, name in enumerate(picked):
                for t in random.sample(classes[name], min(4, len(classes[name]))):
                    texts.append(enc.prefix + (respell(norm(t)) if vary_spelling else norm(t)))
                    labels.append(label)
            feats = {k: v.to(model.device) if hasattr(v, "to") else v for k, v in model.preprocess(texts).items()}
            z = F.normalize(model(feats)["sentence_embedding"], dim=-1)
            y = torch.tensor(labels, device=z.device)
            self_mask = torch.eye(len(y), dtype=torch.bool, device=z.device)
            logits = (z @ z.T / heat).masked_fill(self_mask, -1e9)
            same = (y[:, None] == y[None]) & ~self_mask
            logp = logits - logits.logsumexp(1, keepdim=True)
            loss = -(logp * same).sum(1) / same.sum(1).clamp(min=1)
            opt.zero_grad()
            loss.mean().backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            opt.step()
    model.eval()
    return enc


if __name__ == "__main__":
    entries, why = bot_entries(load("bondhu_bot")) + registry_entries(), why_entries(load("why_reasoning"))
    enc = finetune(training_texts(entries, why))
    TUNED_DIR.parent.mkdir(exist_ok=True)
    enc.model.save(str(TUNED_DIR))
    texts, wrong = wrongness_rows(entries, why)
    head = WrongnessHead.train(enc(texts), wrong)
    np.savez(HEAD, weights=head.weights, bias=head.bias)
    print("saved", TUNED_DIR)
