# Bondhu AI: evaluation, 18 December 2026

Made by `python evaluate.py`. Text around the tables is in `results_notes.md`.

## What was tested

- {N_BOT} Bondhu Bot sentences, each in Bangla and Banglish, over 39 misconceptions, and {N_WHY} "কেন?" reasons.
- 5-fold cross-validation. A held-out sentence is removed, in both scripts, from the search index, the fine-tuning data and the threshold fitting. In Table 2 its whole paraphrase group is removed.
- 39 right statements and 20 off-topic messages (`extra_queries.json`), and {N_REWORDED} freshly worded reasons (`why_paraphrases.json`). These are never indexed or trained on. The right statements do help set the thresholds, always from other folds.
- A misconception and the right statement about it count as one topic. Every system gets its own thresholds, aiming for 80% on-topic replies.

## Results

{TABLES}

The keyword bot as it ships answers from an example only when the word overlap is 0.45 or more: {RULE_ANSWERED} of reworded sentences, {RULE_RIGHT} of them on topic.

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
- The {N_REWORDED} reworded reasons were written after reading the authored ones, so they are easier than real writing, and the group is small.
- The thresholds for the "কেন?" box were chosen while looking at an earlier Table 3, so its figures are optimistic.
- The running service differs slightly from the tables: the 0.6 floor, a higher bar for concept definitions, and fixed rules for "X আর Y একই" and "এক না". It will answer somewhat fewer messages than the table shows.
- BanglaBERT and BanglishBERT from the spec were not run.

Next step: collect real student sentences in the pilot, with consent, label them with a teacher, add them to the dataset, then run `python evaluate.py` and `python train.py` again.
