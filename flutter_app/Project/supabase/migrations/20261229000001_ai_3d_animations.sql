-- AI-Generated Interactive 3D Animated Models for Courses
-- Enables Coordinators to generate & publish 3D interactive diagrams/models
-- and Students to interact with them in real time inside CoursePlayerScreen.

create table if not exists public.ai_animated_models (
  id text primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  course_code text not null,
  course_title text not null,
  title text not null,
  topic text not null,
  prompt text not null,
  scene_json jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists idx_ai_animated_models_course
  on public.ai_animated_models (course_code, created_at desc);

alter table public.ai_animated_models enable row level security;

drop policy if exists "Staff and paid students view ai_animated_models" on public.ai_animated_models;
create policy "Staff and paid students view ai_animated_models"
  on public.ai_animated_models for select
  to authenticated
  using (
    public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher')
    or exists (
      select 1 from public.verified_payments vp
      where vp.user_id = auth.uid()
        and vp.course_code = ai_animated_models.course_code
        and vp.status = 'verified'
    )
  );

drop policy if exists "Staff manage ai_animated_models" on public.ai_animated_models;
create policy "Staff manage ai_animated_models"
  on public.ai_animated_models for all
  to authenticated
  using (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'))
  with check (public.current_user_role() in ('super_admin', 'master_admin', 'admin', 'teacher'));

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'ai_animated_models'
  ) then
    alter publication supabase_realtime add table public.ai_animated_models;
  end if;
end
$$;
