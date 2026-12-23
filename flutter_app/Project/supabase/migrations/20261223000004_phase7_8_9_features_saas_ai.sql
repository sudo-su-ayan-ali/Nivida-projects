-- Phase 7 (Additional Features), Phase 8 (SaaS Management), Phase 9 (Advanced AI)

-- ============================================================================
-- PHASE 7: ASSIGNMENTS, LIVE WORKSHOPS, NOTIFICATIONS
-- ============================================================================
create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  description text,
  due_at timestamptz,
  max_marks numeric(6,2) not null default 100,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.assignment_submissions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  assignment_id uuid not null references public.assignments(id) on delete cascade,
  student_id uuid not null references public.users(id) on delete cascade,
  submission_url text,
  notes text,
  marks_awarded numeric(6,2),
  feedback text,
  submitted_at timestamptz not null default now(),
  unique (assignment_id, student_id)
);

create table if not exists public.live_workshops (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  course_id uuid references public.courses(id) on delete set null,
  title text not null,
  description text,
  host_id uuid references public.users(id) on delete set null,
  meeting_url text,
  scheduled_at timestamptz not null,
  duration_minutes int not null default 60,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- ============================================================================
-- PHASE 8: SAAS MANAGEMENT (PLANS, SUBSCRIPTIONS, USAGE)
-- ============================================================================
create table if not exists public.subscription_plans (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  monthly_price_cents int not null default 0,
  max_students int not null default 100,
  max_ai_questions_per_month int not null default 1000,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

insert into public.subscription_plans (code, name, monthly_price_cents, max_students, max_ai_questions_per_month)
values
  ('starter', 'Starter', 0, 50, 500),
  ('growth', 'Growth', 4900, 500, 5000),
  ('enterprise', 'Enterprise', 19900, 5000, 50000)
on conflict (code) do nothing;

create table if not exists public.tenant_subscriptions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null unique references public.tenants(id) on delete cascade,
  plan_id uuid not null references public.subscription_plans(id) on delete restrict,
  status text not null default 'active' check (status in ('trialing', 'active', 'past_due', 'canceled')),
  current_period_end timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.usage_metrics (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  metric_key text not null,
  metric_value bigint not null default 0,
  period_start date not null,
  unique (tenant_id, metric_key, period_start)
);

-- ============================================================================
-- PHASE 9: ADVANCED AI (ADAPTIVE LEARNING PROFILES)
-- ============================================================================
create table if not exists public.adaptive_learning_profiles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  student_id uuid not null unique references public.users(id) on delete cascade,
  preferred_difficulty text not null default 'medium' check (preferred_difficulty in ('easy', 'medium', 'hard')),
  weak_topics jsonb not null default '[]'::jsonb,
  recommended_lesson_ids uuid[] not null default '{}',
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================
alter table public.assignments enable row level security;
alter table public.assignment_submissions enable row level security;
alter table public.live_workshops enable row level security;
alter table public.notifications enable row level security;
alter table public.subscription_plans enable row level security;
alter table public.tenant_subscriptions enable row level security;
alter table public.usage_metrics enable row level security;
alter table public.adaptive_learning_profiles enable row level security;

create policy "Tenant users view assignments"
  on public.assignments for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff manage assignments"
  on public.assignments for all
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  with check (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')));

create policy "Students view own submissions; staff view tenant"
  on public.assignment_submissions for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));

create policy "Students insert own submissions"
  on public.assignment_submissions for insert
  with check (tenant_id = public.current_tenant_id() and student_id = auth.uid());

create policy "Tenant users view live_workshops"
  on public.live_workshops for select
  using (public.current_user_role() = 'super_admin' or tenant_id = public.current_tenant_id());

create policy "Tenant staff manage live_workshops"
  on public.live_workshops for all
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')))
  with check (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin', 'teacher')));

create policy "Users manage own notifications"
  on public.notifications for all
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy "Authenticated users view subscription_plans"
  on public.subscription_plans for select
  to authenticated
  using (is_active = true);

create policy "Super admins manage subscription_plans"
  on public.subscription_plans for all
  using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');

create policy "Tenant admins view own subscription"
  on public.tenant_subscriptions for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin')));

create policy "Tenant admins view own usage_metrics"
  on public.usage_metrics for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and public.current_user_role() in ('master_admin', 'admin')));

create policy "Students view own adaptive_learning_profiles; staff view tenant"
  on public.adaptive_learning_profiles for select
  using (public.current_user_role() = 'super_admin' or (tenant_id = public.current_tenant_id() and (student_id = auth.uid() or public.current_user_role() in ('master_admin', 'admin', 'teacher'))));
