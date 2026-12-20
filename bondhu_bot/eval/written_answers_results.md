# Written ফলাফল যাচাই answers: evaluation, 19 December 2026

Made by `python evaluate_answers.py "<system>"`, one system at a time. Text around the table is in `written_answers_notes.md`.

The service reads a written answer sentence by sentence and compares it with known misconceptions, with the right statements about them and with the model answer. A flag goes to the teacher with the sentence that raised it. It never changes the score, and the student does not see it.

| System | Right misconception ranked first | Misconceptions flagged correctly | Flagged with the wrong name | Clean answers flagged | Flags that are right |
|---|---|---|---|---|---|
| keyword (current bot) | 81% | 52% (27 of 52) | 1 | 7 of 62 | 77% |
| character TF-IDF | 79% | 46% (24 of 52) | 1 | 5 of 62 | 80% |
| LaBSE | 77% | 48% (25 of 52) | 0 | 3 of 62 | 89% |
| e5-small | 77% | 62% (32 of 52) | 1 | 5 of 62 | 84% |
| e5-small fine-tuned | 87% | 65% (34 of 52) | 0 | 6 of 62 | 85% |
| fine-tuned + TF-IDF | 83% | 48% (25 of 52) | 1 | 5 of 62 | 81% |

123 answers to 55 questions were written (`written_answers.json`); 114 are used here, because the 3 "find the mistake" questions are not read: describing someone's mistake looks like making it. 5-fold cross-validation by question: the flag is always set without any answer to the question being judged. "Clean" answers are right answers and wrong answers with no registered misconception.

The service uses fine-tuned e5-small alone here, as in the "কেন?" box. It was chosen from this table, and the systems are only a few answers apart, so do not claim it is clearly better than plain e5-small.

## Limits to state

- All 123 answers were written by AI, not by students, and no teacher has reviewed them. Real accuracy will probably be lower.
- About 1 in 3 misconceptions is missed and about 1 in 10 clean answers is flagged. A flag means "look at this", not "this is wrong".
- Short Banglish answers are missed most often.
