-- Admins need to see, create, and remove teacher_students mappings from the dashboard.
-- Base schema only had ts_select_participant (teacher or student viewing their own row).

drop policy if exists "ts_select_participant" on public.teacher_students;
create policy "ts_select_participant_or_admin" on public.teacher_students
for select to authenticated
using (
  teacher_id = (select auth.uid())
  or student_id = (select auth.uid())
  or public.is_admin()
);

create policy "ts_insert_admin" on public.teacher_students
for insert to authenticated
with check (public.is_admin());

create policy "ts_delete_admin" on public.teacher_students
for delete to authenticated
using (public.is_admin());
