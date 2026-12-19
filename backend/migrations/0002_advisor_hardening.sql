-- Harden SECURITY DEFINER trigger functions, merge overlapping SELECT policy on assignments,
-- and add covering indexes on foreign keys.

revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.protect_profile_privileged_fields() from public, anon, authenticated;

drop policy if exists "asgn_teacher_all" on public.assignments;
drop policy if exists "asgn_student_select" on public.assignments;

create policy "asgn_select" on public.assignments
for select to authenticated
using (
  teacher_id = (select auth.uid())
  or exists (
    select 1 from public.assignment_students ast
    where ast.assignment_id = id and ast.student_id = (select auth.uid())
  )
);

create policy "asgn_teacher_insert" on public.assignments
for insert to authenticated
with check (teacher_id = (select auth.uid()));

create policy "asgn_teacher_update" on public.assignments
for update to authenticated
using (teacher_id = (select auth.uid()))
with check (teacher_id = (select auth.uid()));

create policy "asgn_teacher_delete" on public.assignments
for delete to authenticated
using (teacher_id = (select auth.uid()));

create index if not exists idx_assessment_answers_attempt on public.assessment_answers(attempt_uuid);
create index if not exists idx_assessment_answers_student on public.assessment_answers(student_id);
create index if not exists idx_assessment_attempts_student on public.assessment_attempts(student_id);
create index if not exists idx_assignments_teacher on public.assignments(teacher_id);
create index if not exists idx_exp_submissions_assignment on public.experiment_submissions(assignment_id);
create index if not exists idx_exp_submissions_student on public.experiment_submissions(student_id);
create index if not exists idx_notifications_assignment on public.notifications(assignment_id);
create index if not exists idx_notifications_teacher on public.notifications(teacher_id);
create index if not exists idx_profiles_consent_by on public.profiles(consent_marked_by);
create index if not exists idx_profiles_school on public.profiles(school_id);
create index if not exists idx_sync_events_student on public.sync_events(student_id);
