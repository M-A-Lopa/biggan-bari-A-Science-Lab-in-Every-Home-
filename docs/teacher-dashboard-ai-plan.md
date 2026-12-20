# Teacher dashboard: AI mistake-notebook plan

**Built 19 Dec 2026:** the "AI বিশ্লেষণ" card in the app and in the web dashboard shows misconceptions found in
students' own words, what to teach again, and the sentences themselves. It reads `ai_detections` (migration 0006).
Still open: teacher confirm/dismiss and grouping of mistakes that match no known misconception. The notes below are the original plan.

The teacher dashboard's **ভুলের খাতা: ক্লাসের চিত্র** page has a reserved purple card,
"AI বিশ্লেষণ · শীঘ্রই আসছে". This note records what goes there so the feature isn't lost.

## Where the slot is

- Screen: `app/scenes/dashboard/teacher_dashboard.gd`, page `mistakes`.
- Function: `_render_ai_insights(col, data)`. Today it only draws the placeholder text.
- `data` already holds, for the teacher's students:
  - `errors`: rows from `error_logs` (student, chapter, concept, misconception tag, error category, time).
    `error_logs.student_answer` and `accepted_answer` exist on the server but are not fetched yet;
    add them to `TeacherApi.fetch_mistakes()` when the AI needs the raw answers.
  - `misconceptions`: rows from `student_misconceptions` (status, occurrence count).
- Static content: `ContentLoader.misconceptions_by_id` / `concepts_by_id` (the misconception registry).

## What the page shows today without AI

Everything below the card is counted from the misconception tag the answer checker
(and Bondhu Bot's keyword rules) attach to each wrong answer:
most common misconceptions, frequently misunderstood concepts, recurring mistakes per
student, and class-wide gaps per chapter and mistake type.

## What the AI should add

1. **Detect misconceptions in free-text answers** that the keyword rules miss, and map
   them to registry ids (or propose a new one for teacher review).
2. **Cluster similar wrong answers** across the class and name each cluster in Bangla.
3. **Explain the likely root cause** of each cluster in one or two sentences.
4. **Suggest a re-teach action** per cluster (e.g. a textbook activity or virtual lab experiment).
5. Let the teacher **confirm or dismiss** a detection, writing `student_misconceptions.status =
   'teacher_confirmed'` or `'resolved'` (the column and RLS update policy already exist).

## Constraints to keep

- Never send student names or emails to a model; send anonymised ids and the answer text only.
- No service-role key in the app. The model call must run server-side (e.g. a Supabase Edge
  Function) that checks the caller is the student's teacher (`is_teacher_of`).
- Results should be cached per class per day so the page works offline after one sync.
- Related roadmap gap: Bondhu Bot is still keyword matching only (see the
  roadmap cross-check report of 17 Dec 2026). The same server-side model
  could serve both.
