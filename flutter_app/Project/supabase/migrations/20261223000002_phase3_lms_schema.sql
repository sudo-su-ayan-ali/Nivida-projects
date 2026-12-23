-- Phase 3: Learning Management System (LMS) Schema & Tenant-Isolated RLS

-- ============================================================================
-- 1. COURSES, MODULES, LESSONS, ENROLLMENTS
-- ============================================================================
create table if not exists public.courses (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  title text not null,
  description text,
  category text,
  thumbnail_url text,
  is_published boolean not null default false,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_courses_tenant_id on public.courses(tenant_id);

create table if not exists public.modules (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  description text,
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_modules_course_id on public.modules(course_id);

create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  module_id uuid not null references public.modules(id) on delete cascade,
  title text not null,
  description text,
  learning_objectives text,
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_lessons_module_id on public.lessons(module_id);

create table if not exists public.course_enrollments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  enrolled_at timestamptz not null default now(),
  unique (course_id, student_id)
);

create index if not exists idx_enrollments_student_id on public.course_enrollments(student_id);

-- ============================================================================
-- 2. ANIMATIONS, SCENES, CONFIGURATIONS
-- ============================================================================
create table if not exists public.animations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  title text not null,
  description text,
  asset_url text,
  duration_seconds int,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_animations_lesson_id on public.animations(lesson_id);

create table if not exists public.scenes (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  animation_id uuid not null references public.animations(id) on delete cascade,
  title text not null,
  sort_order int not null default 0,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_scenes_animation_id on public.scenes(animation_id);

create table if not exists public.animation_configurations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  animation_id uuid not null references public.animations(id) on delete cascade,
  config jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- 3. CHECKPOINTS, LEARNING SESSIONS, LEARNING EVENTS
-- ============================================================================
create table if not exists public.checkpoints (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  animation_id uuid not null references public.animations(id) on delete cascade,
  scene_id uuid references public.scenes(id) on delete set null,
  title text not null,
  trigger_time_seconds int not null default 0,
  sort_order int not null default 0,
  is_required boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists idx_checkpoints_animation_id on public.checkpoints(animation_id);

create table if not exists public.learning_sessions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  status text not null default 'active' check (status in ('active', 'completed', 'abandoned'))
);

create index if not exists idx_learning_sessions_student_id on public.learning_sessions(student_id);

create table if not exists public.learning_events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  session_id uuid not null references public.learning_sessions(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  event_type text not null,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_learning_events_session_id on public.learning_events(session_id);

-- ============================================================================
-- 4. ROW LEVEL SECURITY (RLS)
-- ============================================================================
alter table public.courses enable row level security;
alter table public.modules enable row level security;
alter table public.lessons enable row level security;
alter table public.course_enrollments enable row level security;
alter table public.animations enable row level security;
alter table public.scenes enable row level security;
alter table public.animation_configurations enable row level security;
alter table public.checkpoints enable row level security;
alter table public.learning_sessions enable row level security;
alter table public.learning_events enable row level security;

-- Helper: tenant read + staff write for curriculum tables
create policy "Tenant users can view courses"
  on public.courses for select
  using (
    public.current_user_role() = 'super_admin'
    or tenant_id = public.current_tenant_id()
  );

create policy "Tenant staff can manage courses"
  on public.courses for all
  using (
    public.current_user_role() = 'super_admin'
    or (
      tenant_id = public.current_tenant_id()
      and public.current_user_role() in ('master_admin', 'admin', 'teacher')
    )
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (
      tenant_id = public.current_tenant_id()
      and public.current_user_role() in ('master_admin', 'admin', 'teacher')
    )
  );

create policy "Tenant users can view modules"
  on public.modules for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff can manage modules"
  on public.modules for all
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  );

create policy "Tenant users can view lessons"
  on public.lessons for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff can manage lessons"
  on public.lessons for all
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  );

create policy "Students view own enrollments; staff manage tenant enrollments"
  on public.course_enrollments for select
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  );

create policy "Tenant staff can manage enrollments"
  on public.course_enrollments for all
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  );

create policy "Tenant users can view animations"
  on public.animations for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff can manage animations"
  on public.animations for all
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  );

create policy "Tenant users can view scenes"
  on public.scenes for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff can manage scenes"
  on public.scenes for all
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  );

create policy "Tenant users can view animation configurations"
  on public.animation_configurations for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff can manage animation configurations"
  on public.animation_configurations for all
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  );

create policy "Tenant users can view checkpoints"
  on public.checkpoints for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff can manage checkpoints"
  on public.checkpoints for all
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  )
  with check (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher'))
  );

create policy "Students manage own learning sessions; staff view tenant sessions"
  on public.learning_sessions for select
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  );

create policy "Students insert/update own learning sessions"
  on public.learning_sessions for insert
  with check (tenant_id = public.current_tenant_id() and student_id = auth.uid());

create policy "Students update own learning sessions"
  on public.learning_sessions for update
  using (tenant_id = public.current_tenant_id() and student_id = auth.uid())
  with check (tenant_id = public.current_tenant_id() and student_id = auth.uid());

create policy "Students manage own learning events; staff view tenant events"
  on public.learning_events for select
  using (
    public.current_user_role() = 'super_admin'
    or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  );

create policy "Students insert own learning events"
  on public.learning_events for insert
  with check (tenant_id = public.current_tenant_id() and student_id = auth.uid());
