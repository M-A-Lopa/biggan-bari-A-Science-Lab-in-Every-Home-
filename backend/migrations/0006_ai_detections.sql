-- AI misconception detections (Bondhu Bot questions and the "কেন?" box).


create table if not exists public.ai_detections (
  detection_uuid uuid primary key,
  student_id uuid not null references public.profiles(id) on delete cascade,
  source text not null check (source in ('bot_question', 'why_box', 'self_assessed', 'lab_question')),
  activity_id text not null default '',
  chapter_id text not null default '',
  input_text text not null default '' check (char_length(input_text) <= 500),
  status text not null check (status in ('confident', 'unsure')),
  misconception_id text not null default '',
  error_category text not null default '',
  concept_id text not null default '',
  reasoning_label text not null default '' check (reasoning_label in ('', 'sound', 'flawed', 'vague')),
  confidence real not null default 0,
  model_version text not null default '',
  answer_correct boolean,  -- null when there was no answer (a chat question)
  created_at timestamptz not null default now()
);

create index if not exists ai_detections_student_chapter_idx
  on public.ai_detections (student_id, chapter_id);

alter table public.ai_detections enable row level security;

revoke all on public.ai_detections from anon, authenticated;
grant select, insert on public.ai_detections to authenticated;

drop policy if exists "aid_select" on public.ai_detections;
create policy "aid_select" on public.ai_detections
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));

drop policy if exists "aid_insert" on public.ai_detections;
create policy "aid_insert" on public.ai_detections
for insert to authenticated
with check (student_id = (select auth.uid()));
