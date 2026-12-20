# Biggan Bari: AI implementation spec (pilot, deadline 20 Dec 2026)

**One sentence:** a single backend **misconception-detection service**. It reads what students *write* (Bangla or Banglish), matches it to verified, authored misconceptions and explanations using a multilingual sentence-embedding model, and returns a misconception, an error category, a confidence score and IDs of curated hints. Students see it through Bondhu Bot and the Error Notebook. Teachers see the counts on the dashboard. Rule-based checking stays the offline default.

> **Gap reminders:** today's Bondhu Bot is keyword matching only (`app/scripts/bondhu_bot/bondhu_bot.gd`), and `bondhu_bot/` is empty. The bot is not in Virtual Lab. Sync runs only once after login, so saved detections won't reach the dashboard until sync is fixed. The teacher dashboard has no Reports page.

---

## 1. Principles

1. **AI reads text; rules check answers.** Numbers and MCQ choices are checked by `answer_checker.gd` against `answer_verification.json`, which already maps 233 known wrong answers to a category and a misconception. The model never grades physics.
2. **AI classifies and retrieves; it never writes.** Every reply a student sees is authored text from the dataset. No LLM API.
3. **Offline still works.** No internet means the rule-based check, the 3 curated hints, local concept explanations, and the fixed offline message ("ইশ! ইন্টারনেট নেই তো!…").
4. **When unsure, say so.** Below the confidence threshold the bot replies "দুঃখিত বন্ধু, এই প্রশ্নটা আমি ঠিক বুঝতে পারিনি…" plus links to the chapter's key concepts.
5. **Never give the answer.** The existing "won't tell the answer" check runs before the model is called.
6. **One model, one service, every feature.**

## 2. Where AI shows up

| Place | What the student/teacher writes or sees | What AI does | Priority |
|---|---|---|---|
| Missions: Bondhu Bot ask box | Student types a concept question | Finds the closest authored example/concept → explanation + follow-up hints | 1 |
| Missions: **"কেন?" (why) box** (new, one line after each answer) | Student explains their choice | Detects the misconception in the reasoning → targeted hint. Sets **right answer, wrong reason** when the answer is correct but the reason matches a misconception | 1 |
| Folafol Jachai: self-assessed answers | Student's written answer (55 open questions) | Flags likely misconceptions for the teacher. Never changes the score | 2 |
| Error Notebook (ভুলের ঝুলি) | — | Adds the detected misconception + confidence to each error row; groups repeated ones (suspected → recurring) | 3 |
| Teacher dashboard | — | Counts detections by misconception, concept and class → "concepts to revise" | 4 |
| Virtual Lab: Bondhu Bot | Student asks about the experiment | Same service, scoped to the experiment's concepts | 5 (if time allows) |

## 3. Architecture

```
Godot app ──(online)──► FastAPI "bondhu-ai" service ──► embedding model + vector index (in memory)
   │                          │
   │                          └─► returns {misconception_id, category, intent, concept_ids, confidence, example_id}
   │
   ├─ looks up authored text locally (app/data/*.json): explanation, 3 hints, concept card
   ├─ saves detection to SQLite (ai_detections) → sync queue → Supabase ai_detections
   └─(offline)── rule-based answer_checker + hint_engine (unchanged)

Teacher dashboard ──► Supabase (RLS) ──► aggregates over ai_detections + error_logs
```

- **Where it runs (pilot/demo):** your PC (RTX 5070 Ti), with FastAPI on the local network. The phone calls `http://<pc-ip>:8000`. After the pilot it moves to a small VPS or a Hugging Face endpoint, as the roadmap planned.
- **Why not on the phone:** model size (~470 MB) and no reliable ML runtime in Godot on Android.
- **Why not in Supabase:** Supabase can't host a PyTorch model. The service is stateless; Supabase stores the results.

## 4. Model

| Role | Model | Why |
|---|---|---|
| **Main** | `intfloat/multilingual-e5-small` | Trained for sentence similarity, covers Bangla, small enough for CPU serving later |
| Upgrade (if CV improves) | Same, fine-tuned for a few minutes on your paraphrase pairs | Pairs come free from `split_group_id` (45 groups) |
| Comparison | `LaBSE` | Second off-the-shelf embedding baseline |
| Comparison | BanglaBERT-small, BanglishBERT fine-tuned as **classifiers** (error category) | Keeps the roadmap's model list in the evaluation; not used in the demo |
| Baseline | Current keyword matcher (`bondhu_bot.gd`, Jaccard) | What AI has to beat |

e5 needs a text prefix: put `"query: "` in front of every text (both sides, since this is sentence-to-sentence similarity).

**Setup:** Python 3.11, PyTorch **CUDA 12.8 build** (RTX 50-series needs it), `sentence-transformers`, `fastapi`, `uvicorn`, `numpy`, `scikit-learn`.

## 5. Knowledge index (what the model searches)

Built once at startup from the dataset's generated files, never hand-written:

| Source | Text that gets embedded | Labels carried |
|---|---|---|
| `bondhu_bot.jsonl` (109) | `student_input_bn` **and** `student_input_banglish` (2 entries each = 218) | example_id, chapter, intent, category, misconception_id, concept_ids, formula_ids |
| `misconception_registry.csv` (32) | `incorrect_belief_bn` + `incorrect_reasoning_bn` | misconception_id, concept_id, error_category |
| `answer_verification.json` `common_wrong[].why_bn` (233) | the "why it's wrong" text | misconception_id (if any), error_category, refers_to |
| `concept_registry.csv` (68) | `concept_name_bn` + `definition_bn` | concept_id (used for concept questions with no misconception) |

**Training and test rule:** only **train**-split bot rows go into the index used for evaluation. Validation and test rows are queries only. That way there's no leakage.

## 6. Detection logic

1. **Answer guard (rules):** if the text asks for the answer (existing patterns in `hint_engine.gd`; fix the `"ans"` substring bug by matching whole words), return the "won't tell the answer" message. No model call.
2. **Scope:** limit the search to the current chapter, plus the current activity's concepts first. If nothing passes the threshold, search the whole chapter.
3. **Embed + search:** cosine similarity, top-5.
4. **Decide:**
   - top score ≥ **τ** (start 0.80 for raw e5; tune on validation; e5 scores run high, so don't reuse the roadmap's 0.6 as is), **and** the top-3 agree on the misconception or category → **confident**.
   - below τ → **unsure** → the "didn't understand" reply + the chapter's key concepts.
5. **Answer intent:** take intent from the nearest bot example. "Concept question" → explanation. "Wrong reasoning" → misconception hint ladder.
6. **Return** JSON (section 7). The app picks the Bangla text locally.

**Follow-ups:** the app sends the last detected concept_id with the next query. If the new query is short or unsure, it falls back to that concept's explanation (one-turn context, as the roadmap asks).

## 7. API contract

`POST /v1/detect`
```json
{
  "text": "ভর আর ওজন তো একই",
  "chapter_id": "PHY_CH01",
  "activity_id": "PHY_CH01_CH004",
  "source": "bot_question | why_box | self_assessed | lab_question",
  "prev_concept_id": "PHY_CH01_C012",
  "client_event_uuid": "uuid-v4"
}
```
Response:
```json
{
  "status": "confident | unsure | answer_request",
  "misconception_id": "PHY_CH01_M002",
  "error_category": "conceptual_misunderstanding",
  "intent": "misconception_correction",
  "concept_ids": ["PHY_CH01_C012"],
  "matched_example_id": "PHY_CH01_B004",
  "confidence": 0.87,
  "model_version": "e5-small-ft-2026-12-19"
}
```
`GET /v1/health` → `{ "ok": true, "model_version": "..." }`. The app uses it to decide online or offline. The timeout is 3 s; on timeout the app uses the offline path.

No student name or email is sent, only the text and content IDs.

## 8. App changes (Godot)

| File | Change |
|---|---|
| `scripts/bondhu_bot/ai_client.gd` (new) | HTTPRequest to `/v1/detect` and `/v1/health`. Service URL kept in settings |
| `scripts/mission/hint_engine.gd` | `handle_student_bot_query()`: answer guard → online? call the service : offline message. Build the reply from `matched_example_id` / `misconception_id` using local JSON |
| `scenes/chapter_missions/mission_screen.gd` | Add the one-line "কেন?" box after submit. **Also fix the bug where the check button stays disabled after a wrong answer** (~line 815), otherwise retries are blocked |
| `scenes/chapter_missions/folafol_screen.gd` | Send self-assessed answers to the service on submit (online only); store flags; never change the score |
| `scenes/virtual_lab/lab_screen.gd` | (priority 5) Add the same bot card, scoped to `experiment_id` concepts |
| `scripts/database/local_db.gd` | New table `ai_detections` + `record_ai_detection()`; enqueue sync event `ai_detection_recorded`. Feed `record_misconception_observation()` from confident detections |

Local table:
```sql
CREATE TABLE IF NOT EXISTS ai_detections (
  detection_uuid TEXT PRIMARY KEY, student_id TEXT, source TEXT, activity_id TEXT, chapter_id TEXT,
  input_text TEXT, status TEXT, misconception_id TEXT, error_category TEXT, concept_id TEXT,
  confidence REAL, model_version TEXT, answer_correct INTEGER, created_at TEXT, synced INTEGER DEFAULT 0);
```

## 9. Backend (Supabase)

New migration `0005_ai_detections.sql`:
```sql
create table public.ai_detections (
  detection_uuid uuid primary key,
  student_id uuid not null references public.profiles(id) on delete cascade,
  source text not null check (source in ('bot_question','why_box','self_assessed','lab_question')),
  activity_id text not null default '', chapter_id text not null default '',
  input_text text not null default '',
  status text not null check (status in ('confident','unsure','answer_request')),
  misconception_id text, error_category text, concept_id text,
  confidence real, model_version text not null default '',
  answer_correct boolean, created_at timestamptz not null default now()
);
alter table public.ai_detections enable row level security;
create policy aid_select on public.ai_detections for select to authenticated
  using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy aid_insert on public.ai_detections for insert to authenticated
  with check (student_id = (select auth.uid()));
create index on public.ai_detections(student_id, chapter_id);
```
- Syncs only after guardian consent, like all learning data (existing `consent_marked` gate).
- The `supabase_client.gd` `_dispatch_sync_event` match gets an `ai_detection_recorded` branch (insert; a 409 counts as success).

## 10. Teacher dashboard

In `dashboard/assets/js/app.js`, **renderAggregates** and a new insights card:
- **Top misconceptions this week:** count confident detections by `misconception_id` → name, plus how many students have it.
- **Concepts to revise:** concepts where ≥ 30% of the class has a confident detection or a recurring misconception.
- **Right answer, wrong reason:** count of `why_box` detections with `answer_correct = true`.
- **Per student:** last 10 detections with confidence. Teacher can mark one **teacher-confirmed** (updates `student_misconceptions.status`).

This is counting over model labels, not generated text. If time allows, add CSV export of this table (helps with the Reports gap).

## 11. Evaluation (what you report)

| Item | How |
|---|---|
| Data | 109 bot examples, Bangla and Banglish inputs evaluated **separately** (218 queries) |
| Protocol | (a) the fixed 89/10/10 split; (b) **5-fold grouped cross-validation by `split_group_id`**, because 10 test rows are too few |
| Tasks | error category (7 classes), misconception (when labelled), intent |
| Metrics | macro-F1, per-class precision/recall, top-1/top-3 accuracy, **coverage vs accuracy at τ** (how often it says "unsure"), latency p50/p95 on GPU and CPU |
| Systems compared | keyword baseline · e5-small raw · e5-small fine-tuned · LaBSE · BanglaBERT-small clf · BanglishBERT clf |
| Choose | the best macro-F1 on CV that meets p95 < 300 ms on CPU. Ties go to e5-small (simplest) |

Write the results to `bondhu_bot/eval/results.md` with the table. That's your measurable AI claim.

**Honest limits to state:** the data is small and AI-drafted, not real student writing. Banglish was written by the team. Collect real student sentences in the pilot (with consent) and re-evaluate.

## 12. Folder layout

```
bondhu_bot/
├── requirements.txt
├── build_index.py        reads dataset/physics/* → index.npz + labels.json
├── finetune_e5.py        optional, pairs from split_group_id
├── train_classifiers.py  BanglaBERT-small / BanglishBERT (comparison only)
├── evaluate.py           baseline + all models → eval/results.md
├── service/app.py        FastAPI /v1/detect, /v1/health
└── eval/results.md
```

## 13. Timeline

| Day | Work | Done when |
|---|---|---|
| **18 Dec** | PyTorch CUDA 12.8 setup; `build_index.py`; `evaluate.py` with keyword baseline + e5 raw + LaBSE; pick τ. Fine-tune e5 if time allows | results table exists |
| **19 Dec** | FastAPI service; `ai_client.gd`; bot ask box + "কেন?" box in Missions; fix the mission retry bug; local `ai_detections` + migration 0005 + sync branch | phone asks a question over Wi-Fi and gets a matched hint; works offline with the fallback |
| **20 Dec** | Dashboard insights card; trigger sync on app start (at least) so detections arrive; Folafol self-assessed flags if time allows; demo run-through | teacher sees top misconceptions from a test student |

Cut order if late: Lab bot → Folafol flags → fine-tuning → BanglaBERT comparison. Never cut: the offline fallback, the "unsure" reply, the evaluation table.

## 14. Privacy and safety
- Typed text from minors goes to the service. Add one line to the privacy note. Store it in the cloud only after consent is marked.
- The service logs no names or emails. Text is kept only in `ai_detections` under RLS.
- The model can't reveal answers: it returns IDs, and the app shows only authored hints (hint 3 never contains the final number, per `SCHEMA.md`).

## 15. Roadmap alignment
This replaces roadmap decisions **A2/4.4** (fine-tune an encoder for intent and error category) with **embedding similarity as the main method, and fine-tuned encoders as compared baselines**. Update the roadmap PDF so the team follows one plan. Everything else holds: a server model for online use, rule-based offline hints, no LLM API, a confidence threshold, comparison against a keyword baseline, a full-scale model after the pilot.
