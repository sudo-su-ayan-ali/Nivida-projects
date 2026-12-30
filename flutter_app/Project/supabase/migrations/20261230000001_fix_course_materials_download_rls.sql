-- Fix Storage RLS so paid students can read/download course materials and
-- question papers even when existing objects were stored under coordinator
-- assignedCourse IDs (e.g. `ac1`) while `course_materials.course_code` and
-- `verified_payments.course_code` store canonical course IDs (`c1`).

create or replace function public.can_read_course_material_object(p_object_name text)
returns boolean
language sql
stable
security definer
set search_path = public, storage
as $$
  select
    public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
    or exists (
      select 1
      from public.verified_payments vp
      where vp.user_id = auth.uid()
        and vp.status = 'verified'
        and (
          (storage.foldername(p_object_name))[2] = vp.course_code
          or exists (
            select 1
            from public.course_materials cm
            where cm.storage_path = p_object_name
              and cm.course_code = vp.course_code
          )
          or exists (
            select 1
            from public.test_series_items tsi
            where tsi.storage_path = p_object_name
              and tsi.course_code = vp.course_code
          )
        )
    );
$$;

revoke all on function public.can_read_course_material_object(text) from public;
grant execute on function public.can_read_course_material_object(text) to authenticated;

drop policy if exists "Paid students download course-materials objects" on storage.objects;
create policy "Paid students download course-materials objects"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'course-materials'
    and public.can_read_course_material_object(name)
  );
