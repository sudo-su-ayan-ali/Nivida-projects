-- Phase 4 (AI Question Engine), Phase 5 (Assessment Engine), Phase 6 (Progress & Analytics)

-- ============================================================================
-- PHASE 4: AI QUESTION ENGINE
-- ============================================================================
create table if not exists public.question_sets (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete cascade,
  checkpoint_id uuid references public.checkpoints(id) on delete set null,
  title text not null,
  source text not null default 'manual' check (source in ('manual', 'ai_generated')),
  created_at timestamptz not null default now()
);

create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  question_set_id uuid not null references public.question_sets(id) on delete cascade,
  question_type text not null check (question_type in ('mcq', 'multi_select', 'true_false')),
  prompt text not null,
  explanation text,
  difficulty text not null default 'medium' check (difficulty in ('easy', 'medium', 'hard')),
  marks int not null default 1,
  is_validated boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.question_options (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete cascade,
  option_text text not null,
  is_correct boolean not null default false,
  sort_order int not null default 0
);

-- ============================================================================
-- PHASE 5: ASSESSMENT ENGINE
-- ============================================================================
create table if not exists public.assessments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete cascade,
  question_set_id uuid not null references public.question_sets(id) on delete restrict,
  title text not null,
  passing_percentage numeric(5,2) not null default 60.00,
  created_at timestamptz not null default now()
);

create table if not exists public.assessment_attempts (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  assessment_id uuid not null references public.assessments(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  time_taken_seconds int
);

create table if not exists public.student_answers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  attempt_id uuid not null references public.assessment_attempts(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete cascade,
  selected_option_ids uuid[] not null default '{}',
  is_correct boolean,
  marks_awarded numeric(6,2) not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.scoring_results (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  attempt_id uuid not null unique references public.assessment_attempts(id) on delete cascade,
  total_questions int not null,
  correct_count int not null,
  incorrect_count int not null,
  total_marks numeric(8,2) not null,
  obtained_marks numeric(8,2) not null,
  accuracy_percentage numeric(5,2) not null,
  feedback_summary text,
  created_at timestamptz not null default now()
);

-- ============================================================================
-- PHASE 6: PROGRESS & ANALYTICS
-- ============================================================================
create table if not exists public.lesson_progress (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  completion_percentage numeric(5,2) not null default 0,
  is_completed boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (student_id, lesson_id)
);

create table if not exists public.module_progress (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  module_id uuid not null references public.modules(id) on delete cascade,
  completion_percentage numeric(5,2) not null default 0,
  is_completed boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (student_id, module_id)
);

create table if not exists public.course_progress (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  completion_percentage numeric(5,2) not null default 0,
  is_completed boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (student_id, course_id)
);

create table if not exists public.analytics_events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid references public.users(id) on delete set null,
  event_name text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================
alter table public.question_sets enable row level security;
alter table public.questions enable row level security;
alter table public.question_options enable row level security;
alter table public.assessments enable row level security;
alter table public.assessment_attempts enable row level security;
alter table public.student_answers enable row level security;
alter table public.scoring_results enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.module_progress enable row level security;
alter table public.course_progress enable row level security;
alter table public.analytics_events enable row level security;

-- Question sets & questions: tenant read, staff write
create policy "Tenant users view question_sets"
  on public.question_sets for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff manage question_sets"
  on public.question_sets for all
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  with check (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')));

create policy "Tenant users view validated questions"
  on public.questions for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (is_validated = true or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

create policy "Tenant staff manage questions"
  on public.questions for all
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  with check (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')));

-- Answer keys protected: only staff/super_admin can read question_options directly (students receive options via backend)
create policy "Tenant staff manage question_options"
  on public.question_options for all
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  with check (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')));

-- Assessments & attempts
create policy "Tenant users view assessments"
  on public.assessments for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff manage assessments"
  on public.assessments for all
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  with check (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')));

create policy "Students view own attempts; staff view tenant attempts"
  on public.assessment_attempts for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

create policy "Students insert own attempts"
  on public.assessment_attempts for insert
  with check (tenant_id = public.current_tenant_id() and student_id = auth.uid());

create policy "Students view own answers; staff view tenant answers"
  on public.student_answers for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (exists (select 1 from public.assessment_attempts a where a.id = attempt_id and a.student_id = auth.uid()) or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

create policy "Students view own scoring; staff view tenant scoring"
  on public.scoring_results for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (exists (select 1 from public.assessment_attempts a where a.id = attempt_id and a.student_id = auth.uid()) or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

-- Progress & analytics
create policy "Students view own lesson_progress; staff view tenant"
  on public.lesson_progress for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

create policy "Students view own module_progress; staff view tenant"
  on public.module_progress for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

create policy "Students view own course_progress; staff view tenant"
  on public.course_progress for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

create policy "Tenant users insert analytics_events; staff view tenant"
  on public.analytics_events for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')));

create policy "Tenant users insert own analytics_events"
  on public.analytics_events for insert
  with check (tenant_id = public.current_tenant_id());
