-- Phase 2: Multi-Tenancy, RBAC, Organization Requests, RLS, and Custom Access Token Hook

create extension if not exists "pgcrypto";

-- ============================================================================
-- 1. TENANTS
-- ============================================================================
create table if not exists public.tenants (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  organization_type text not null,
  official_email text not null unique,
  contact_number text,
  address text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- 2. ROLES & PERMISSIONS
-- ============================================================================
create table if not exists public.roles (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  display_name text not null,
  description text,
  created_at timestamptz not null default now()
);

create table if not exists public.permissions (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  description text,
  created_at timestamptz not null default now()
);

create table if not exists public.role_permissions (
  role_id uuid not null references public.roles(id) on delete cascade,
  permission_id uuid not null references public.permissions(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (role_id, permission_id)
);

-- Seed core RBAC roles
insert into public.roles (name, display_name, description)
values
  ('super_admin', 'Super Admin', 'Manages the entire platform, reviews organization applications, approves organizations, and creates Master Admin accounts.'),
  ('master_admin', 'Master Admin', 'Manages an approved educational organization.'),
  ('admin', 'Admin', 'Handles organization-level operations.'),
  ('teacher', 'Teacher', 'Manages courses, lessons, students, and assessments.'),
  ('student', 'Student', 'Accesses learning content and completes assessments.')
on conflict (name) do nothing;

-- Seed core permissions
insert into public.permissions (code, description)
values
  ('org_requests.review', 'Review, approve, or reject organization registration requests'),
  ('tenants.manage', 'Create and manage tenant organizations'),
  ('users.manage', 'Create and manage users within a tenant'),
  ('courses.manage', 'Create and manage courses, modules, lessons, and animations'),
  ('assessments.grade', 'Evaluate student answers and view assessment keys'),
  ('learning.access', 'Access enrolled courses, animations, and submit assessments')
on conflict (code) do nothing;

-- ============================================================================
-- 3. USERS (linked to auth.users)
-- ============================================================================
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  tenant_id uuid references public.tenants(id) on delete set null,
  role_id uuid not null references public.roles(id) on delete restrict,
  full_name text not null,
  email text not null unique,
  designation text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_users_tenant_id on public.users(tenant_id);
create index if not exists idx_users_role_id on public.users(role_id);

-- ============================================================================
-- 4. ORGANIZATION REQUESTS
-- ============================================================================
create table if not exists public.organization_requests (
  id uuid primary key default gen_random_uuid(),
  organization_name text not null,
  organization_type text not null,
  organization_email text not null,
  contact_number text not null,
  address text not null,
  applicant_name text not null,
  applicant_email text not null,
  designation text not null,
  reason text not null,
  status text not null default 'pending'
    check (status in ('pending', 'under_review', 'approved', 'rejected', 'provisioning', 'provisioned', 'failed')),
  review_notes text,
  reviewed_by uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  rejection_reason text,
  tenant_id uuid references public.tenants(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Prevent duplicate active applications for the same organization email
create unique index if not exists idx_org_requests_active_email
  on public.organization_requests (lower(organization_email))
  where status in ('pending', 'under_review', 'approved', 'provisioning', 'provisioned');

-- ============================================================================
-- 5. UPDATED_AT TRIGGER
-- ============================================================================
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_tenants_updated_at on public.tenants;
create trigger trg_tenants_updated_at
  before update on public.tenants
  for each row execute function public.set_updated_at();

drop trigger if exists trg_users_updated_at on public.users;
create trigger trg_users_updated_at
  before update on public.users
  for each row execute function public.set_updated_at();

drop trigger if exists trg_org_requests_updated_at on public.organization_requests;
create trigger trg_org_requests_updated_at
  before update on public.organization_requests
  for each row execute function public.set_updated_at();

-- ============================================================================
-- 6. CUSTOM ACCESS TOKEN HOOK & JWT HELPERS
-- ============================================================================
create or replace function public.custom_access_token_hook(event jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  claims jsonb;
  v_tenant_id uuid;
  v_role_id uuid;
  v_role_name text;
begin
  select u.tenant_id, u.role_id, r.name
    into v_tenant_id, v_role_id, v_role_name
  from public.users u
  join public.roles r on r.id = u.role_id
  where u.id = (event->>'user_id')::uuid
    and u.is_active = true;

  claims := coalesce(event->'claims', '{}'::jsonb);

  if v_role_name is not null then
    claims := jsonb_set(claims, '{user_role}', to_jsonb(v_role_name));
    claims := jsonb_set(claims, '{role_id}', to_jsonb(v_role_id::text));
    if v_tenant_id is not null then
      claims := jsonb_set(claims, '{tenant_id}', to_jsonb(v_tenant_id::text));
    else
      claims := claims - 'tenant_id';
    end if;
  end if;

  return jsonb_set(event, '{claims}', claims);
end;
$$;

grant usage on schema public to supabase_auth_admin;
grant execute on function public.custom_access_token_hook(jsonb) to supabase_auth_admin;
revoke execute on function public.custom_access_token_hook(jsonb) from authenticated, anon, public;

create or replace function public.current_user_role()
returns text
language sql
stable
as $$
  select coalesce(
    auth.jwt()->>'user_role',
    (
      select r.name
      from public.users u
      join public.roles r on r.id = u.role_id
      where u.id = auth.uid()
    )
  );
$$;

create or replace function public.current_tenant_id()
returns uuid
language sql
stable
as $$
  select coalesce(
    nullif(auth.jwt()->>'tenant_id', '')::uuid,
    (select u.tenant_id from public.users u where u.id = auth.uid())
  );
$$;

-- ============================================================================
-- 7. ROW LEVEL SECURITY (RLS)
-- ============================================================================
alter table public.tenants enable row level security;
alter table public.roles enable row level security;
alter table public.permissions enable row level security;
alter table public.role_permissions enable row level security;
alter table public.users enable row level security;
alter table public.organization_requests enable row level security;

-- Tenants policies
create policy "Super admins can manage all tenants"
  on public.tenants for all
  using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');

create policy "Users can view their own tenant"
  on public.tenants for select
  using (id = public.current_tenant_id());

-- Roles & permissions policies
create policy "Authenticated users can view roles"
  on public.roles for select
  to authenticated
  using (true);

create policy "Super admins can manage roles"
  on public.roles for all
  using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');

create policy "Authenticated users can view permissions"
  on public.permissions for select
  to authenticated
  using (true);

create policy "Super admins can manage permissions"
  on public.permissions for all
  using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');

create policy "Authenticated users can view role_permissions"
  on public.role_permissions for select
  to authenticated
  using (true);

create policy "Super admins can manage role_permissions"
  on public.role_permissions for all
  using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');

-- Users policies
create policy "Super admins can manage all users"
  on public.users for all
  using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');

create policy "Users can view their own profile"
  on public.users for select
  using (id = auth.uid());

create policy "Tenant admins can view tenant users"
  on public.users for select
  using (
    public.current_user_role() in ('master_admin', 'admin')
    and tenant_id = public.current_tenant_id()
  );

create policy "Tenant admins can manage tenant users"
  on public.users for all
  using (
    public.current_user_role() in ('master_admin', 'admin')
    and tenant_id = public.current_tenant_id()
  )
  with check (
    public.current_user_role() in ('master_admin', 'admin')
    and tenant_id = public.current_tenant_id()
  );

-- Organization requests policies
create policy "Anyone can submit pending organization requests"
  on public.organization_requests for insert
  to anon, authenticated
  with check (status = 'pending' and reviewed_by is null and tenant_id is null);

create policy "Super admins can view and review organization requests"
  on public.organization_requests for all
  using (public.current_user_role() = 'super_admin')
  with check (public.current_user_role() = 'super_admin');
