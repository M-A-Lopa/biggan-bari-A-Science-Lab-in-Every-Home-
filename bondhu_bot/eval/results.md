# Bondhu AI: evaluation, 18 December 2026

Made by `python evaluate.py`. Text around the tables is in `results_notes.md`.

## What was tested

- 343 Bondhu Bot sentences, each in Bangla and Banglish, over 39 misconceptions, and 295 "কেন?" reasons.
- 5-fold cross-validation. A held-out sentence is removed, in both scripts, from the search index, the fine-tuning data and the threshold fitting. In Table 2 its whole paraphrase group is removed.
- 39 right statements and 20 off-topic messages (`extra_queries.json`), and 48 freshly worded reasons (`why_paraphrases.json`). These are never indexed or trained on. The right statements do help set the thresholds, always from other folds.
- A misconception and the right statement about it count as one topic. Every system gets its own thresholds, aiming for 80% on-topic replies.

## Results

### Table 1. Sentences worded differently from known examples of the same idea

| System | Right topic, Bangla | Right topic, Banglish | Both | Right topic in top 3 | Error category macro-F1 | Replies given confidently | On topic when confident | Misconceptions flagged | Right statements wrongly flagged | Off-topic answered |
|---|---|---|---|---|---|---|---|---|---|---|
| keyword (current bot) | 70% | 57% | 64% | 81% | 0.47 | 49% | 80% | 20% | 33% | 20% |
| character TF-IDF | 71% | 67% | 69% | 88% | 0.45 | 65% | 81% | 26% | 46% | 30% |
| LaBSE | 66% | 40% | 53% | 71% | 0.44 | 42% | 76% | 4% | 4% | 8% |
| e5-small | 56% | 47% | 52% | 70% | 0.45 | 36% | 78% | 4% | 3% | 5% |
| e5-small fine-tuned | 75% | 58% | 66% | 83% | 0.44 | 70% | 75% | 9% | 6% | 20% |
| fine-tuned + TF-IDF | 83% | 72% | 77% | 92% | 0.47 | 89% | 77% | 13% | 10% | 32% |

### Table 2. Sentences expressing an idea in a way no example covers (hardest case)

| System | Right topic, Bangla | Right topic, Banglish | Both | Right topic in top 3 | Error category macro-F1 | Replies given confidently | On topic when confident | Misconceptions flagged | Right statements wrongly flagged | Off-topic answered |
|---|---|---|---|---|---|---|---|---|---|---|
| keyword (current bot) | 60% | 38% | 49% | 69% | 0.34 | 32% | 75% | 9% | 37% | 8% |
| character TF-IDF | 64% | 50% | 57% | 79% | 0.34 | 43% | 75% | 8% | 44% | 20% |
| LaBSE | 59% | 23% | 41% | 59% | 0.34 | 33% | 71% | 1% | 5% | 5% |
| e5-small | 50% | 30% | 40% | 62% | 0.35 | 23% | 73% | 1% | 5% | 5% |
| e5-small fine-tuned | 66% | 47% | 56% | 76% | 0.38 | 54% | 73% | 4% | 1% | 18% |
| fine-tuned + TF-IDF | 73% | 56% | 64% | 84% | 0.41 | 67% | 73% | 3% | 1% | 25% |

### Table 3. The "কেন?" box

| System | Reasons | Judged | Label right when judged | Hidden wrong reasons found | Sound reasons called wrong |
|---|---|---|---|---|---|
| keyword (current bot) | reworded | 2% | 100% | 6% | 0% |
| keyword (current bot) | unlike any authored reason | 0% | - | 0% | 0% |
| character TF-IDF | reworded | 33% | 88% | 56% | 7% |
| character TF-IDF | unlike any authored reason | 0% | - | 0% | 0% |
| LaBSE | reworded | 60% | 100% | 44% | 0% |
| LaBSE | unlike any authored reason | 1% | 50% | 0% | 1% |
| e5-small | reworded | 100% | 94% | 100% | 11% |
| e5-small | unlike any authored reason | 53% | 42% | 17% | 52% |
| e5-small fine-tuned | reworded | 77% | 100% | 56% | 0% |
| e5-small fine-tuned | unlike any authored reason | 11% | 58% | 0% | 3% |
| fine-tuned + TF-IDF | reworded | 77% | 100% | 56% | 0% |
| fine-tuned + TF-IDF | unlike any authored reason | 11% | 58% | 0% | 3% |

The keyword bot as it ships answers from an example only when the word overlap is 0.45 or more: 6% of reworded sentences, 92% of them on topic.

The service runs the last row, "fine-tuned + TF-IDF". One request takes 12 ms (median) and 14 ms (95th percentile) on the CPU, search included.

## What changed in the second round

305 Banglish sentences with natural spellings (`training/banglish_variants.json`) and 117 more right statements (`training/right_statements.json`, now 195) were added to the index and the fine-tuning data. A held-out sentence takes its Banglish version with it. Test sentences did not change. Finding the right topic on reworded sentences, before and after: keyword 56% and 64%, TF-IDF 60% and 69%, fine-tuned e5-small 65% and 66%. Meaning (e5) and spelling (TF-IDF) combined in equal parts reach 77%. The equal weighting was fixed in advance, not tuned.

## What it means

- The combination finds topics clearly better than any single method, in Bangla and in Banglish. Fine-tuned e5-small alone does not beat TF-IDF on topics; it adds meaning, the wrong-or-right check and the "কেন?" box.
- Error category (7 classes) is no better than the keyword matcher. Do not claim an improvement there.
- TF-IDF and the keyword matcher often call right statements wrong (about 1 in 3 or more). The systems with the second classifier (`WrongnessHead`) do so in about 1 in 10 or fewer, at the price of flagging few misconceptions: most are answered on topic without being reported to the teacher. Teacher counts are therefore too low, not too high.
- The combination answers more off-topic messages. The service uses a confidence floor of 0.6 for this reason; checked directly, it then answers 15% of the 40 off-topic messages instead of 25%.
- The "কেন?" box is reliable when a reason resembles an authored one. For a reason unlike any authored one it usually says "আমি ঠিক ধরতে পারিনি", and it found none of the hidden wrong reasons there.

## Limits to state

- Every sentence, training and test, was written by AI. None comes from a real student and no teacher has reviewed them. Real accuracy will probably be lower.
- The 48 reworded reasons were written after reading the authored ones, so they are easier than real writing, and the group is small.
- The thresholds for the "কেন?" box were chosen while looking at an earlier Table 3, so its figures are optimistic.
- The running service differs slightly from the tables: the 0.6 floor, a higher bar for concept definitions, and fixed rules for "X আর Y একই" and "এক না". It will answer somewhat fewer messages than the table shows.
- BanglaBERT and BanglishBERT from the spec were not run.

Next step: collect real student sentences in the pilot, with consent, label them with a teacher, add them to the dataset, then run `python evaluate.py` and `python train.py` again.
