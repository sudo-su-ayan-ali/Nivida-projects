-- Full Persistence & Realtime Sync across Student, Coordinator, Admin, and Master Admin
-- plus Google Drive External Resource Links for Course Materials & Test Series

-- ============================================================================
-- 1. PLATFORM COURSES (Master Admin, Coordinator, Admin, Student)
-- ============================================================================
create table if not exists public.platform_courses (
  id text primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  title text not null,
  subtitle text not null default '',
  course_type text not null default 'standard' check (course_type in ('animation', 'standard', 'live')),
  level text not null default 'intermediate' check (level in ('beginner', 'intermediate', 'advanced')),
  category text not null default 'General',
  org text not null default 'VRLearners Academy',
  instructor text not null default 'Faculty',
  rating numeric(3,2) not null default 4.8,
  students int not null default 0,
  duration text not null default '8 weeks',
  lessons int not null default 12,
  price_inr int not null default 1999,
  original_price_inr int,
  emoji text not null default '📚',
  tags jsonb not null default '[]'::jsonb,
  gradient jsonb not null default '[4284898033, 4282914017]'::jsonb,
  syllabus jsonb not null default '[]'::jsonb,
  is_paused boolean not null default false,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

alter table public.platform_courses enable row level security;

drop policy if exists "Anyone can view platform_courses" on public.platform_courses;
create policy "Anyone can view platform_courses"
  on public.platform_courses for select
  using (true);

drop policy if exists "Staff manage platform_courses" on public.platform_courses;
create policy "Staff manage platform_courses"
  on public.platform_courses for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'));

-- ============================================================================
-- 2. COURSE MATERIALS & GOOGLE DRIVE LINKS
-- ============================================================================
create table if not exists public.course_materials (
  id text primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  course_code text not null,
  course_title text not null,
  title text not null,
  material_type text not null check (material_type in ('video', 'notes', 'pdf', 'test', 'recording', 'assignment', 'link')),
  external_url text,
  file_size text not null default 'Google Drive',
  downloads int not null default 0,
  uploaded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists idx_course_materials_code
  on public.course_materials (course_code, created_at desc);

alter table public.course_materials enable row level security;

drop policy if exists "Staff and paid students view course_materials" on public.course_materials;
create policy "Staff and paid students view course_materials"
  on public.course_materials for select
  to authenticated
  using (
    public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
    or exists (
      select 1 from public.verified_payments vp
      where vp.user_id = auth.uid()
        and vp.course_code = course_materials.course_code
        and vp.status = 'verified'
    )
  );

drop policy if exists "Staff manage course_materials" on public.course_materials;
create policy "Staff manage course_materials"
  on public.course_materials for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'));

-- ============================================================================
-- 3. STUDENT COURSE PROGRESS (persistent across sessions & devices)
-- ============================================================================
create table if not exists public.student_course_progress (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  user_email text,
  user_name text,
  course_code text not null,
  progress_pct int not null default 0 check (progress_pct >= 0 and progress_pct <= 100),
  completed_lessons int[] not null default '{}',
  last_lesson_index int not null default 0,
  last_accessed_at timestamptz not null default now(),
  unique (user_id, course_code)
);

alter table public.student_course_progress enable row level security;

drop policy if exists "Students and staff view student_course_progress" on public.student_course_progress;
create policy "Students and staff view student_course_progress"
  on public.student_course_progress for select
  to authenticated
  using (
    user_id = auth.uid()
    or public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  );

drop policy if exists "Students upsert own student_course_progress" on public.student_course_progress;
create policy "Students upsert own student_course_progress"
  on public.student_course_progress for insert
  to authenticated
  with check (
    user_id = auth.uid()
    or public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  );

drop policy if exists "Students update own student_course_progress" on public.student_course_progress;
create policy "Students update own student_course_progress"
  on public.student_course_progress for update
  to authenticated
  using (
    user_id = auth.uid()
    or public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  )
  with check (
    user_id = auth.uid()
    or public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  );

-- ============================================================================
-- 4. TEST SERIES ITEMS (Coordinator -> Students / Admin / Master Admin)
-- ============================================================================
create table if not exists public.test_series_items (
  id text primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  course_code text not null,
  title text not null,
  questions_count int not null default 25,
  duration_minutes int not null default 45,
  scheduled_label text not null default 'Tomorrow, 10:00 AM',
  status text not null default 'upcoming',
  resource_url text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

alter table public.test_series_items enable row level security;

drop policy if exists "Authenticated view test_series_items" on public.test_series_items;
create policy "Authenticated view test_series_items"
  on public.test_series_items for select
  to authenticated
  using (
    public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
    or exists (
      select 1 from public.verified_payments vp
      where vp.user_id = auth.uid()
        and vp.course_code = test_series_items.course_code
        and vp.status = 'verified'
    )
  );

drop policy if exists "Staff manage test_series_items" on public.test_series_items;
create policy "Staff manage test_series_items"
  on public.test_series_items for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'));

-- ============================================================================
-- 5. COORDINATOR RECORDS & PAYOUTS (Master Admin, Admin)
-- ============================================================================
create table if not exists public.coordinator_records (
  id text primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  name text not null,
  email text not null,
  phone text not null default '',
  avatar text not null default 'C',
  courses_count int not null default 0,
  students_count int not null default 0,
  revenue int not null default 0,
  status text not null default 'Active',
  payout_status text not null default 'Pending',
  salary_amount int not null default 0,
  leaves_taken int not null default 0,
  leaves_total int not null default 12,
  course_names jsonb not null default '[]'::jsonb,
  joined_on text not null default '',
  updated_at timestamptz not null default now()
);

alter table public.coordinator_records enable row level security;

drop policy if exists "Staff view coordinator_records" on public.coordinator_records;
create policy "Staff view coordinator_records"
  on public.coordinator_records for select
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'));

drop policy if exists "Admins manage coordinator_records" on public.coordinator_records;
create policy "Admins manage coordinator_records"
  on public.coordinator_records for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin'));

-- ============================================================================
-- 6. ADMIN OPERATIONS QUEUE (Admin & Master Admin)
-- ============================================================================
create table if not exists public.admin_operations_queue (
  id text primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  title text not null,
  detail text not null default '',
  status text not null default 'Pending',
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

alter table public.admin_operations_queue enable row level security;

drop policy if exists "Staff manage admin_operations_queue" on public.admin_operations_queue;
create policy "Staff manage admin_operations_queue"
  on public.admin_operations_queue for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'));

-- ============================================================================
-- 7. TENANT SETTINGS (Master Admin & Admin)
-- ============================================================================
create table if not exists public.tenant_settings (
  tenant_id uuid primary key references public.tenants(id) on delete cascade,
  org_name text not null default 'GreenField Institute',
  owner_email text not null default 'principal@greenfield.edu',
  phone text not null default '+91 91100 44556',
  plan text not null default 'Enterprise',
  email_notifications boolean not null default true,
  sms_alerts boolean not null default false,
  bhashini_translation boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.tenant_settings enable row level security;

drop policy if exists "Staff manage tenant_settings" on public.tenant_settings;
create policy "Staff manage tenant_settings"
  on public.tenant_settings for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin'));

-- ============================================================================
-- 8. COORDINATOR HELP CHAT MESSAGES
-- ============================================================================
create table if not exists public.coordinator_help_messages (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  sender_name text not null,
  message text not null,
  is_support boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.coordinator_help_messages enable row level security;

drop policy if exists "Users and admins view coordinator_help_messages" on public.coordinator_help_messages;
create policy "Users and admins view coordinator_help_messages"
  on public.coordinator_help_messages for select
  to authenticated
  using (
    user_id = auth.uid()
    or public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  );

drop policy if exists "Staff insert coordinator_help_messages" on public.coordinator_help_messages;
create policy "Staff insert coordinator_help_messages"
  on public.coordinator_help_messages for insert
  to authenticated
  with check (
    user_id = auth.uid()
    or public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
  );

-- ============================================================================
-- 9. SECURITY DEFINER RPCS FOR DOWNLOAD COUNTS & NOTIFICATIONS
-- ============================================================================
create or replace function public.increment_material_download(p_material_id text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.course_materials cm
  set downloads = cm.downloads + 1
  where cm.id = p_material_id
    and (
      public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
      or exists (
        select 1 from public.verified_payments vp
        where vp.user_id = auth.uid()
          and vp.course_code = cm.course_code
          and vp.status = 'verified'
      )
    );
end;
$$;

grant execute on function public.increment_material_download(text) to authenticated;

create or replace function public.notify_course_students(
  p_course_code text,
  p_title text,
  p_body text
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count int := 0;
begin
  if public.current_user_role() not in ('super_admin', 'master_admin', 'admin', 'teacher') then
    raise exception 'Only staff can broadcast course notifications';
  end if;

  insert into public.notifications (tenant_id, user_id, title, body, is_read)
  select distinct vp.tenant_id, vp.user_id, p_title, p_body, false
  from public.verified_payments vp
  where vp.course_code = p_course_code
    and vp.status = 'verified';

  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

grant execute on function public.notify_course_students(text, text, text) to authenticated;

-- Allow staff to update/manage live_workshops directly for scheduled workshops too
drop policy if exists "Staff manage all tenant live_workshops" on public.live_workshops;
create policy "Staff manage all tenant live_workshops"
  on public.live_workshops for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'));

-- ============================================================================
-- 10. ENABLE SUPABASE REALTIME FOR ALL PERSISTED TABLES
-- ============================================================================
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'platform_courses',
    'course_materials',
    'student_course_progress',
    'test_series_items',
    'coordinator_records',
    'admin_operations_queue',
    'tenant_settings',
    'coordinator_help_messages',
    'courses',
    'course_enrollments'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = tbl
    ) then
      execute format('alter publication supabase_realtime add table public.%I', tbl);
    end if;
  end loop;
end
$$;
