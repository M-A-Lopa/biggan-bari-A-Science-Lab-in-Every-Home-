-- Role request + admin approval.
-- New signups may ask to be a teacher (requested_role='teacher'); role stays 'student'
-- until an admin approves. Students may also register and will keep role='student'.

alter table public.profiles
  add column if not exists requested_role text not null default 'student'
  check (requested_role in ('student', 'teacher'));

create index if not exists idx_profiles_pending_role
  on public.profiles(requested_role)
  where requested_role <> role;

create or replace function public.is_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'admin'
  );
$$;

revoke all on function public.is_admin() from public, anon, authenticated;
grant execute on function public.is_admin() to authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  grade_val int := 9;
  req_role text := 'student';
begin
  if (meta->>'class_grade') in ('9', '10') then
    grade_val := (meta->>'class_grade')::int;
  end if;

  if (meta->>'requested_role') in ('student', 'teacher') then
    req_role := meta->>'requested_role';
  end if;

  insert into public.profiles (
    id, full_name, login_email, guardian_contact, school_name, class_grade,
    role, requested_role, consent_marked, privacy_accepted
  ) values (
    new.id,
    coalesce(meta->>'full_name', ''),
    coalesce(new.email, ''),
    coalesce(meta->>'guardian_contact', ''),
    coalesce(meta->>'school_name', ''),
    grade_val,
    'student',
    req_role,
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

revoke all on function public.handle_new_user() from public, anon, authenticated;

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
    new.updated_at := now();
    return new;
  end if;

  select role into caller_role from public.profiles where id = caller_id;

  if new.role is distinct from old.role and coalesce(caller_role, 'student') <> 'admin' then
    raise exception 'Students and teachers cannot change profile role';
  end if;

  if new.requested_role is distinct from old.requested_role then
    if caller_id <> new.id and coalesce(caller_role, 'student') <> 'admin' then
      raise exception 'Only the user or an admin may change requested_role';
    end if;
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

revoke all on function public.protect_profile_privileged_fields() from public, anon, authenticated;

drop policy if exists "profiles_select_own_or_teacher" on public.profiles;
create policy "profiles_select_own_teacher_admin" on public.profiles
for select to authenticated
using (id = (select auth.uid()) or public.is_teacher_of(id) or public.is_admin());

drop policy if exists "profiles_update_own_or_teacher_consent" on public.profiles;
create policy "profiles_update_own_teacher_admin" on public.profiles
for update to authenticated
using (id = (select auth.uid()) or public.is_teacher_of(id) or public.is_admin())
with check (id = (select auth.uid()) or public.is_teacher_of(id) or public.is_admin());
