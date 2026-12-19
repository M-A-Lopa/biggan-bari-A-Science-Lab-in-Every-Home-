-- Biggan Bari Stage 2+ Core Schema & Row Level Security
-- Pilot scope: Physics Ch 1-4 (students, teachers, progress, attempts, errors, labs, assignments, sync)

create extension if not exists pgcrypto;

-- 1. Schools
create table if not exists public.schools (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  district text not null default '',
  created_at timestamptz not null default now()
);

-- 2. Profiles (1:1 with auth.users; role always defaults to 'student')
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  login_email text not null default '',
  guardian_contact text not null default '',
  school_name text not null default '',
  school_id uuid references public.schools(id),
  class_grade int not null default 9 check (class_grade in (9, 10)),
  role text not null default 'student' check (role in ('student', 'teacher', 'admin')),
  consent_marked boolean not null default false,
  consent_marked_by uuid references public.profiles(id),
  consent_marked_at timestamptz,
  privacy_accepted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 3. Teacher-student mapping (managed by admin/backend only)
create table if not exists public.teacher_students (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (teacher_id, student_id)
);

-- 4. Progress & learning tables
create table if not exists public.chapter_progress (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  chapter_id text not null,
  unlocked boolean not null default false,
  mission_started boolean not null default false,
  mission_completed boolean not null default false,
  folafol_passed boolean not null default false,
  best_score_pct numeric not null default 0,
  mastery_pct numeric not null default 0,
  updated_at timestamptz not null default now(),
  unique (student_id, chapter_id)
);

create table if not exists public.mission_progress (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  scene_id text not null,
  chapter_id text not null,
  completed boolean not null default false,
  challenges_done int not null default 0,
  total_challenges int not null default 0,
  updated_at timestamptz not null default now(),
  unique (student_id, scene_id)
);

create table if not exists public.activity_attempts (
  attempt_uuid uuid primary key,
  student_id uuid not null references public.profiles(id) on delete cascade,
  source_type text not null,
  activity_id text not null,
  chapter_id text not null,
  submitted_answer text not null default '',
  normalized_value text not null default '',
  submitted_unit text not null default '',
  is_correct boolean not null default false,
  score_awarded numeric not null default 0,
  error_category text not null default '',
  misconception_id text not null default '',
  hints_used int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.assessment_attempts (
  attempt_uuid uuid primary key,
  student_id uuid not null references public.profiles(id) on delete cascade,
  chapter_id text not null,
  score_pct numeric not null default 0,
  passed boolean not null default false,
  auto_total int not null default 0,
  auto_correct int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.assessment_answers (
  id uuid primary key default gen_random_uuid(),
  attempt_uuid uuid not null references public.assessment_attempts(attempt_uuid) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  question_id text not null,
  grading_mode text not null,
  submitted_answer text not null default '',
  is_correct boolean,
  self_assessed_score numeric,
  teacher_feedback text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.error_logs (
  error_uuid uuid primary key,
  attempt_uuid uuid,
  student_id uuid not null references public.profiles(id) on delete cascade,
  activity_id text not null,
  chapter_id text not null,
  concept_id text not null default '',
  student_answer text not null default '',
  accepted_answer text not null default '',
  error_category text not null default '',
  misconception_id text not null default '',
  explanation_bn text not null default '',
  reviewed boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.student_misconceptions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  misconception_id text not null,
  status text not null default 'suspected' check (status in ('suspected', 'recurring', 'teacher_confirmed', 'resolved')),
  occurrence_count int not null default 1,
  updated_at timestamptz not null default now(),
  unique (student_id, misconception_id)
);

-- 5. Teacher assignments, labs, notifications, sync
create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  experiment_id text not null,
  title_bn text not null default '',
  instructions_bn text not null default '',
  due_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.assignment_students (
  id uuid primary key default gen_random_uuid(),
  assignment_id uuid not null references public.assignments(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'assigned' check (status in ('assigned', 'started', 'submitted', 'reviewed')),
  teacher_feedback text not null default '',
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  unique (assignment_id, student_id)
);

create table if not exists public.experiment_submissions (
  submission_uuid uuid primary key,
  student_id uuid not null references public.profiles(id) on delete cascade,
  experiment_id text not null,
  assignment_id uuid references public.assignments(id) on delete set null,
  observations_json jsonb not null default '[]'::jsonb,
  calculations_json jsonb not null default '{}'::jsonb,
  post_lab_answers_json jsonb not null default '[]'::jsonb,
  teacher_feedback text not null default '',
  reviewed boolean not null default false,
  submitted_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  teacher_id uuid references public.profiles(id) on delete set null,
  kind text not null default 'info',
  title_bn text not null default '',
  body_bn text not null default '',
  assignment_id uuid references public.assignments(id) on delete set null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.sync_events (
  event_uuid uuid primary key,
  student_id uuid not null references public.profiles(id) on delete cascade,
  activity_id text not null default '',
  event_type text not null,
  payload jsonb not null default '{}'::jsonb,
  received_at timestamptz not null default now()
);

-- Indexes for RLS & query performance
create index if not exists idx_teacher_students_teacher on public.teacher_students(teacher_id);
create index if not exists idx_teacher_students_student on public.teacher_students(student_id);
create index if not exists idx_attempts_student on public.activity_attempts(student_id, chapter_id);
create index if not exists idx_errors_student on public.error_logs(student_id, chapter_id);
create index if not exists idx_notifications_student on public.notifications(student_id, is_read);
create index if not exists idx_assignment_students_stu on public.assignment_students(student_id);

-- Helper: check whether current user is an assigned teacher of stu_id
create or replace function public.is_teacher_of(stu_id uuid)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1 from public.teacher_students ts
    where ts.teacher_id = (select auth.uid())
      and ts.student_id = stu_id
  );
$$;

-- Guard trigger: prevent students from changing their role or self-marking consent
create or replace function public.protect_profile_privileged_fields()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  caller_role text;
begin
  if caller_id is null then
    -- Service/admin SQL execution
    new.updated_at := now();
    return new;
  end if;

  select role into caller_role from public.profiles where id = caller_id;

  if new.role is distinct from old.role and coalesce(caller_role, 'student') <> 'admin' then
    raise exception 'Students and teachers cannot change profile role';
  end if;

  if (new.consent_marked is distinct from old.consent_marked
      or new.consent_marked_by is distinct from old.consent_marked_by
      or new.consent_marked_at is distinct from old.consent_marked_at) then
    if caller_role not in ('teacher', 'admin') then
      raise exception 'Only an authorized teacher or admin can mark guardian consent';
    end if;
  end if;

  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_protect_profile_fields on public.profiles;
create trigger trg_protect_profile_fields
before update on public.profiles
for each row execute function public.protect_profile_privileged_fields();

-- Auth signup trigger: automatically create student profile and seed Ch1 unlocked
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  grade_val int := 9;
begin
  if (meta->>'class_grade') in ('9', '10') then
    grade_val := (meta->>'class_grade')::int;
  end if;

  insert into public.profiles (
    id, full_name, login_email, guardian_contact, school_name, class_grade,
    role, consent_marked, privacy_accepted
  ) values (
    new.id,
    coalesce(meta->>'full_name', ''),
    coalesce(new.email, ''),
    coalesce(meta->>'guardian_contact', ''),
    coalesce(meta->>'school_name', ''),
    grade_val,
    'student',
    false,
    coalesce((meta->>'privacy_accepted')::boolean, false)
  )
  on conflict (id) do nothing;

  insert into public.chapter_progress (student_id, chapter_id, unlocked)
  values
    (new.id, 'PHY_CH01', true),
    (new.id, 'PHY_CH02', false),
    (new.id, 'PHY_CH03', false),
    (new.id, 'PHY_CH04', false)
  on conflict (student_id, chapter_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- Enable RLS on ALL tables
alter table public.schools enable row level security;
alter table public.profiles enable row level security;
alter table public.teacher_students enable row level security;
alter table public.chapter_progress enable row level security;
alter table public.mission_progress enable row level security;
alter table public.activity_attempts enable row level security;
alter table public.assessment_attempts enable row level security;
alter table public.assessment_answers enable row level security;
alter table public.error_logs enable row level security;
alter table public.student_misconceptions enable row level security;
alter table public.assignments enable row level security;
alter table public.assignment_students enable row level security;
alter table public.experiment_submissions enable row level security;
alter table public.notifications enable row level security;
alter table public.sync_events enable row level security;

-- Policies: schools (authenticated users can read)
create policy "schools_read_authenticated" on public.schools
for select to authenticated using (true);

-- Policies: profiles
create policy "profiles_select_own_or_teacher" on public.profiles
for select to authenticated
using (id = (select auth.uid()) or public.is_teacher_of(id));

create policy "profiles_insert_own_student" on public.profiles
for insert to authenticated
with check (id = (select auth.uid()) and role = 'student' and consent_marked = false);

create policy "profiles_update_own_or_teacher_consent" on public.profiles
for update to authenticated
using (id = (select auth.uid()) or public.is_teacher_of(id))
with check (id = (select auth.uid()) or public.is_teacher_of(id));

-- Policies: teacher_students
create policy "ts_select_participant" on public.teacher_students
for select to authenticated
using (teacher_id = (select auth.uid()) or student_id = (select auth.uid()));

-- Policies: student-owned learning tables (student full CRUD on own; assigned teacher SELECT)
create policy "cp_select" on public.chapter_progress
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "cp_insert" on public.chapter_progress
for insert to authenticated with check (student_id = (select auth.uid()));
create policy "cp_update" on public.chapter_progress
for update to authenticated
using (student_id = (select auth.uid()))
with check (student_id = (select auth.uid()));

create policy "mp_select" on public.mission_progress
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "mp_insert" on public.mission_progress
for insert to authenticated with check (student_id = (select auth.uid()));
create policy "mp_update" on public.mission_progress
for update to authenticated
using (student_id = (select auth.uid()))
with check (student_id = (select auth.uid()));

create policy "aa_select" on public.activity_attempts
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "aa_insert" on public.activity_attempts
for insert to authenticated with check (student_id = (select auth.uid()));

create policy "ass_att_select" on public.assessment_attempts
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "ass_att_insert" on public.assessment_attempts
for insert to authenticated with check (student_id = (select auth.uid()));

create policy "ass_ans_select" on public.assessment_answers
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "ass_ans_insert" on public.assessment_answers
for insert to authenticated with check (student_id = (select auth.uid()));
create policy "ass_ans_teacher_feedback" on public.assessment_answers
for update to authenticated
using (public.is_teacher_of(student_id))
with check (public.is_teacher_of(student_id));

create policy "err_select" on public.error_logs
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "err_insert" on public.error_logs
for insert to authenticated with check (student_id = (select auth.uid()));
create policy "err_update_own" on public.error_logs
for update to authenticated
using (student_id = (select auth.uid()))
with check (student_id = (select auth.uid()));

create policy "sm_select" on public.student_misconceptions
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "sm_insert" on public.student_misconceptions
for insert to authenticated with check (student_id = (select auth.uid()));
create policy "sm_update" on public.student_misconceptions
for update to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id))
with check (student_id = (select auth.uid()) or public.is_teacher_of(student_id));

-- Policies: assignments & assignment_students
create policy "asgn_teacher_all" on public.assignments
for all to authenticated
using (teacher_id = (select auth.uid()))
with check (teacher_id = (select auth.uid()));

create policy "asgn_student_select" on public.assignments
for select to authenticated
using (exists (
  select 1 from public.assignment_students ast
  where ast.assignment_id = id and ast.student_id = (select auth.uid())
));

create policy "ast_select" on public.assignment_students
for select to authenticated
using (
  student_id = (select auth.uid())
  or exists (select 1 from public.assignments a where a.id = assignment_id and a.teacher_id = (select auth.uid()))
);
create policy "ast_teacher_insert" on public.assignment_students
for insert to authenticated
with check (
  public.is_teacher_of(student_id)
  and exists (select 1 from public.assignments a where a.id = assignment_id and a.teacher_id = (select auth.uid()))
);
create policy "ast_update" on public.assignment_students
for update to authenticated
using (
  student_id = (select auth.uid())
  or exists (select 1 from public.assignments a where a.id = assignment_id and a.teacher_id = (select auth.uid()))
)
with check (
  student_id = (select auth.uid())
  or exists (select 1 from public.assignments a where a.id = assignment_id and a.teacher_id = (select auth.uid()))
);

-- Policies: experiment_submissions
create policy "exp_sub_select" on public.experiment_submissions
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "exp_sub_insert" on public.experiment_submissions
for insert to authenticated with check (student_id = (select auth.uid()));
create policy "exp_sub_teacher_review" on public.experiment_submissions
for update to authenticated
using (public.is_teacher_of(student_id))
with check (public.is_teacher_of(student_id));

-- Policies: notifications (My Mail)
create policy "notif_select" on public.notifications
for select to authenticated
using (student_id = (select auth.uid()) or teacher_id = (select auth.uid()));
create policy "notif_teacher_insert" on public.notifications
for insert to authenticated
with check (public.is_teacher_of(student_id) and teacher_id = (select auth.uid()));
create policy "notif_student_read" on public.notifications
for update to authenticated
using (student_id = (select auth.uid()))
with check (student_id = (select auth.uid()));

-- Policies: sync_events
create policy "sync_select" on public.sync_events
for select to authenticated
using (student_id = (select auth.uid()) or public.is_teacher_of(student_id));
create policy "sync_insert" on public.sync_events
for insert to authenticated with check (student_id = (select auth.uid()));
