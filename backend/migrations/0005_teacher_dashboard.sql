-- Teacher dashboard (in-app) support.
--
-- 1. Teachers can add students to their own roster (teacher_students) through two
--    SECURITY DEFINER functions, instead of needing an admin for every student.
-- 2. Teachers can remove a student from their own roster.
-- 3. Assignment tracking gets a teacher-entered score (score_pct) per student.
-- 4. Fixes the assignments <-> assignment_students policy pair:
--    - asgn_select compared ast.assignment_id = id, and inside the EXISTS "id" resolves
--      to ast.id, so students could not read their own assignments.
--    - the two policies queried each other's tables, which can raise
--      "infinite recursion detected in policy". Both now go through SECURITY DEFINER
--      helpers that read the other table without re-entering RLS.

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create or replace function public.is_teacher_or_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role in ('teacher', 'admin')
  );
$$;

revoke all on function public.is_teacher_or_admin() from public, anon, authenticated;
grant execute on function public.is_teacher_or_admin() to authenticated;

create or replace function public.owns_assignment(p_assignment_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.assignments a
    where a.id = p_assignment_id and a.teacher_id = (select auth.uid())
  );
$$;

revoke all on function public.owns_assignment(uuid) from public, anon, authenticated;
grant execute on function public.owns_assignment(uuid) to authenticated;

create or replace function public.is_assigned_to(p_assignment_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.assignment_students ast
    where ast.assignment_id = p_assignment_id and ast.student_id = (select auth.uid())
  );
$$;

revoke all on function public.is_assigned_to(uuid) from public, anon, authenticated;
grant execute on function public.is_assigned_to(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Assignments: fixed policies
-- ---------------------------------------------------------------------------

drop policy if exists "asgn_select" on public.assignments;
create policy "asgn_select" on public.assignments
for select to authenticated
using (
  teacher_id = (select auth.uid())
  or public.is_assigned_to(assignments.id)
);

drop policy if exists "ast_select" on public.assignment_students;
create policy "ast_select" on public.assignment_students
for select to authenticated
using (
  student_id = (select auth.uid())
  or public.owns_assignment(assignment_id)
);

drop policy if exists "ast_teacher_insert" on public.assignment_students;
create policy "ast_teacher_insert" on public.assignment_students
for insert to authenticated
with check (
  public.is_teacher_of(student_id)
  and public.owns_assignment(assignment_id)
);

drop policy if exists "ast_update" on public.assignment_students;
create policy "ast_update" on public.assignment_students
for update to authenticated
using (
  student_id = (select auth.uid())
  or public.owns_assignment(assignment_id)
)
with check (
  student_id = (select auth.uid())
  or public.owns_assignment(assignment_id)
);

-- Teacher-entered score for an assigned experiment (0-100). Null = not scored yet.
alter table public.assignment_students
  add column if not exists score_pct numeric
  check (score_pct is null or (score_pct >= 0 and score_pct <= 100));

-- Students must not be able to give themselves a score or feedback.
create or replace function public.protect_assignment_student_fields()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.owns_assignment(old.assignment_id) then
    if new.score_pct is distinct from old.score_pct
       or new.teacher_feedback is distinct from old.teacher_feedback
       or new.reviewed_at is distinct from old.reviewed_at
       or (new.status = 'reviewed' and old.status is distinct from 'reviewed') then
      raise exception 'Only the assigning teacher can score or review an assignment';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function public.protect_assignment_student_fields() from public, anon, authenticated;

drop trigger if exists protect_assignment_student_fields on public.assignment_students;
create trigger protect_assignment_student_fields
before update on public.assignment_students
for each row execute function public.protect_assignment_student_fields();

-- ---------------------------------------------------------------------------
-- Roster: teachers add / remove their own students
-- ---------------------------------------------------------------------------

-- Link a student account (by id) to the calling teacher.
-- Allowed when the student has no teacher yet, or is from the same school as the teacher
-- (school names compared case- and space-insensitively). Admins may always link.
create or replace function public.teacher_link_student(p_student_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  caller_role text;
  caller_school text;
  stu_role text;
  stu_school text;
  has_teacher boolean;
  link_id uuid;
begin
  select role, lower(regexp_replace(school_name, '\s+', '', 'g'))
    into caller_role, caller_school
    from public.profiles where id = caller;
  if coalesce(caller_role, '') not in ('teacher', 'admin') then
    raise exception 'not_a_teacher';
  end if;

  select role, lower(regexp_replace(school_name, '\s+', '', 'g'))
    into stu_role, stu_school
    from public.profiles where id = p_student_id;
  if stu_role is null then
    raise exception 'student_not_found';
  end if;
  if stu_role <> 'student' then
    raise exception 'not_a_student';
  end if;

  select exists (select 1 from public.teacher_students where student_id = p_student_id)
    into has_teacher;

  if caller_role <> 'admin' and has_teacher and coalesce(stu_school, '') <> coalesce(caller_school, '') then
    raise exception 'different_school';
  end if;

  insert into public.teacher_students (teacher_id, student_id)
  values (caller, p_student_id)
  on conflict do nothing
  returning id into link_id;

  if link_id is null then
    select id into link_id from public.teacher_students
    where teacher_id = caller and student_id = p_student_id;
  end if;
  return link_id;
end;
$$;

revoke all on function public.teacher_link_student(uuid) from public, anon, authenticated;
grant execute on function public.teacher_link_student(uuid) to authenticated;

-- Same, but find the student by login email (for students who registered themselves).
create or replace function public.teacher_link_student_by_email(p_email text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  stu_id uuid;
begin
  select id into stu_id from public.profiles
  where lower(login_email) = lower(trim(p_email))
  limit 1;
  if stu_id is null then
    raise exception 'student_not_found';
  end if;
  return public.teacher_link_student(stu_id);
end;
$$;

revoke all on function public.teacher_link_student_by_email(text) from public, anon, authenticated;
grant execute on function public.teacher_link_student_by_email(text) to authenticated;

-- A teacher may remove a student from their own roster (does not delete the account).
drop policy if exists "ts_delete_own_teacher" on public.teacher_students;
create policy "ts_delete_own_teacher" on public.teacher_students
for delete to authenticated
using (teacher_id = (select auth.uid()) and public.is_teacher_or_admin());
