-- Server Storage Bucket for Small Course Documents & Question Papers
-- Big files (videos, photos, large PDFs) use Google Drive external_url;
-- Small documents (<= 10 MB) upload directly to `course-materials` bucket.

-- 1. Extend course_materials & test_series_items metadata
alter table public.course_materials
  add column if not exists storage_path text,
  add column if not exists mime_type text,
  add column if not exists size_bytes bigint;

alter table public.course_materials
  drop constraint if exists course_materials_material_type_check;

alter table public.course_materials
  add constraint course_materials_material_type_check
  check (
    material_type in (
      'video',
      'photo',
      'image',
      'notes',
      'pdf',
      'test',
      'recording',
      'assignment',
      'link'
    )
  );

alter table public.test_series_items
  add column if not exists storage_path text,
  add column if not exists course_title text;

-- 2. Create private Storage bucket for small documents (max 20 MB server limit)
insert into storage.buckets (id, name, public, file_size_limit)
values ('course-materials', 'course-materials', false, 20971520)
on conflict (id) do update
set public = false,
    file_size_limit = 20971520;

-- 3. Storage RLS policies: staff manage all objects; enrolled/paid students read
drop policy if exists "Staff manage course-materials objects" on storage.objects;
create policy "Staff manage course-materials objects"
  on storage.objects for all
  to authenticated
  using (
    bucket_id = 'course-materials'
    and public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  )
  with check (
    bucket_id = 'course-materials'
    and public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  );

drop policy if exists "Paid students download course-materials objects" on storage.objects;
create policy "Paid students download course-materials objects"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'course-materials'
    and (
      public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
      or exists (
        select 1 from public.verified_payments vp
        where vp.user_id = auth.uid()
          and vp.status = 'verified'
          and (storage.foldername(name))[2] = vp.course_code
      )
    )
  );
