# Biggan Bari — Teacher Dashboard

Static single-page web app. No build step. Uses Supabase JS from CDN with RLS-enforced auth.

## What it shows

- **শ্রেণির ওভারভিউ** — KPIs (student count, consent, Ch1/Ch2 pass), class-average mastery per chapter, 10 most recent errors across all your students.
- **শিক্ষার্থী তালিকা** — searchable roster with per-chapter mini mastery bar + pass pill.
- **প্রতি শিক্ষার্থীর পাতা** — teacher actions (mark guardian consent · send private note), all 4 chapter bars, 15 recent errors (with concept/misconception names resolved from the content pipeline), 15 recent attempts.
- **সামগ্রিক পরিসংখ্যান** — top 8 recurring misconceptions (from `student_misconceptions`), chapters ranked easiest→hardest, error-category distribution.
- **AI বিশ্লেষণ** (on সামগ্রিক পরিসংখ্যান and each student page) — possible misconceptions the AI found in students' own words. Needs migration `0006_ai_detections.sql`.
- **নতুন কাজ** — create an assignment from any textbook অনুসন্ধান activity, assign to a selected subset of students, and auto-send a notification to each assigned student's mailbox. Lists your previous assignments with submission counts.

All data arrives through PostgREST with the student's JWT. Row-level security in `backend/migrations/0001_initial_schema.sql` ensures a teacher only sees students mapped in `teacher_students`.

## Run locally

Serve from the repo root so the dashboard can read `app/data/*.json` at `../app/data/`:

```powershell
cd D:\biggan-bari
python -m http.server 8000
```

Open <http://localhost:8000/dashboard/> in a browser.

The page falls back to `../dataset/physics/` if `app/data/` is missing, and finally to `./data/` for self-contained deployments.

## Sign-up & approval flow

- Anyone can register at **http://localhost:8000/dashboard/#/register**, choosing a role of শিক্ষক (teacher) or শিক্ষার্থী (student).
- The schema's `handle_new_user` trigger always sets `role = 'student'` and stores the choice in `requested_role` — nobody becomes a teacher from a form submission alone.
- On login, if the role ≠ `teacher` / `admin` the user sees:
  - **অনুমোদনের অপেক্ষায়** if `requested_role = 'teacher'` (waiting for admin approval)
  - **এটি শুধু শিক্ষকদের জন্য** otherwise (student account — they should use the mobile app)
- An admin sees an **অনুমোদন** link in the top nav with a badge showing the pending count. The admin approvals view lists every pending request with অনুমোদন করো / প্রত্যাখ্যান buttons.
  - **Approve** → `update profiles set role = requested_role`
  - **Reject** → `update profiles set requested_role = 'student'` (user can register again if they want)

Mapping approved teachers to their students happens from the **শিক্ষক-শিক্ষার্থী** admin page (`#/admin/teachers`, admin-only). Each teacher card shows their current roster as chips (with ✕ to remove) and an expandable "+ শিক্ষার্থী যোগ করো" picker grouped by "একই স্কুল" / "অন্য স্কুল".

Needs migration `0004_admin_teacher_mapping.sql` applied so admins have INSERT / DELETE on `teacher_students`. Before that migration, `insert into public.teacher_students (teacher_id, student_id) ...` is the SQL fallback.

Guardian consent is marked from the dashboard itself — open any student page and tap **সম্মতি চিহ্নিত করো**.

## Live progress

Chapter and mission-scene progress from student devices is pushed to Supabase every time it changes (see `_push_chapter_progress` / `_push_mission_progress` in `app/scripts/sync/supabase_client.gd`). The teacher dashboard's **শ্রেণির ওভারভিউ** and **শিক্ষার্থী বিস্তারিত** views read from `chapter_progress` / `mission_progress` directly, so what a student completes on-device shows up here after their next sync flush.

## Lab submissions (teacher review)

- **ল্যাব জমা** in the top nav opens `#/submissions`. Badge shows the unreviewed count across all students the teacher can see.
- Each card renders: student name + school + class, experiment title, timestamp, observation table JSON, calculations JSON, and (if present) post-lab answers.
- Teacher writes a note in **শিক্ষকের মন্তব্য** and taps **পর্যালোচিত চিহ্নিত করো** to persist both `teacher_feedback` and `reviewed = true` on the `experiment_submissions` row. The row stays visible under "সব", but hides when filter is set to "শুধু অপর্যালোচিত".
- **অপর্যালোচিত চিহ্নিত করো** on a reviewed card flips it back to pending — useful if the teacher wants to re-open a note.
- RLS: `experiment_submissions` SELECT / UPDATE policies already allow `is_teacher_of(student_id)` and admins. Students can only INSERT rows for themselves via the Godot sync layer.

## Bootstrap the first admin

The first admin can only be created by raw SQL (nobody is an admin yet, so there's nobody to approve them from the UI). In the Supabase SQL editor:

```sql
update public.profiles set role = 'admin' where login_email = 'you@example.com';
```

After that, every subsequent teacher or admin promotion can happen through the dashboard's অনুমোদন page.

## Deploy

Any static host works — GitHub Pages, Netlify, Cloudflare Pages. Two things to arrange:

1. The three content files must be reachable at a path the dashboard can fetch:
   - `chapters_meta.json`, `concept_registry.json`, `misconception_registry.json`
   - Easiest: deploy the whole repo so `../app/data/` resolves, or copy those three files into `dashboard/data/`.
2. The Supabase URL and publishable key in `assets/js/app.js` must match your project. The publishable key is already safe to ship (RLS does the real protection).

## Known limits (tracked for the next cut)

- No feedback form yet on `assessment_answers.teacher_feedback` or `experiment_submissions.teacher_feedback` (schema supports it; needs a folafol-answer and experiment-submission detail view first).
- No per-concept drilldown.
- No CSV/PDF export.
- No real-time (Supabase Realtime channels not subscribed — the page reloads data per route).
