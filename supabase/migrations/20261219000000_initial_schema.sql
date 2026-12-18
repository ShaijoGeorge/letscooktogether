-- Niyata initial Supabase schema
--
-- Security model:
--   * RLS is enabled on every public table.
--   * Clients NEVER write to entitlements, installations, or daily activity.
--   * All privileged writes happen inside trusted Supabase Edge Functions
--     using the server-only service_role key.

-- ---------------------------------------------------------------------------
-- Helper: auto-update updated_at column
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- 1. User profiles (auto-provisioned when a user signs up via Supabase Auth)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

alter table public.profiles enable row level security;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

create policy "Users can read own profile"
  on public.profiles
  for select
  to authenticated
  using (id = auth.uid());

-- Auto-create profile row and default free entitlement on auth user creation.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id)
  values (new.id)
  on conflict (id) do nothing;

  insert into public.entitlements (user_id, status, source)
  values (new.id, 'free', 'none')
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- 2. Trusted Plus entitlements (read-only for owner; server-only writes)
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_type where typname = 'entitlement_status') then
    create type public.entitlement_status as enum (
      'free',
      'active',
      'expired',
      'revoked'
    );
  end if;
end
$$;

create table if not exists public.entitlements (
  user_id uuid primary key references auth.users (id) on delete cascade,
  status public.entitlement_status not null default 'free',
  plan_code text,
  source text not null default 'none',
  granted_at timestamptz,
  expires_at timestamptz,
  revoked_at timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.entitlements enable row level security;

create trigger entitlements_set_updated_at
  before update on public.entitlements
  for each row execute function public.set_updated_at();

create policy "Users can read own entitlement"
  on public.entitlements
  for select
  to authenticated
  using (user_id = auth.uid());

-- Intentionally NO insert/update/delete policies for anon or authenticated.
-- Only service_role (Edge Functions / trusted backend) can mutate entitlements.

-- ---------------------------------------------------------------------------
-- 3. Anonymous / pseudonymous installations (server-only access)
-- ---------------------------------------------------------------------------
create table if not exists public.installations (
  installation_id uuid primary key,
  platform text not null check (platform in ('android', 'ios', 'web', 'desktop')),
  app_version text not null check (char_length(app_version) <= 32),
  first_seen_at timestamptz not null default now(),
  last_active_at timestamptz not null default now(),
  opted_out boolean not null default false,
  user_id uuid references auth.users (id) on delete set null,
  updated_at timestamptz not null default now()
);

create index if not exists idx_installations_last_active
  on public.installations (last_active_at);

create index if not exists idx_installations_app_version
  on public.installations (app_version);

create index if not exists idx_installations_user_id
  on public.installations (user_id)
  where user_id is not null;

alter table public.installations enable row level security;

create trigger installations_set_updated_at
  before update on public.installations
  for each row execute function public.set_updated_at();

-- Intentionally NO policies for anon or authenticated.
-- Only service_role (Edge Functions) may read or write installations.

-- ---------------------------------------------------------------------------
-- 4. Daily activity buckets for DAU / WAU / MAU (server-only access)
-- ---------------------------------------------------------------------------
create table if not exists public.installation_daily_activity (
  installation_id uuid not null
    references public.installations (installation_id) on delete cascade,
  activity_date date not null default ((now() at time zone 'UTC')::date),
  app_version text not null check (char_length(app_version) <= 32),
  primary key (installation_id, activity_date)
);

create index if not exists idx_activity_date
  on public.installation_daily_activity (activity_date);

alter table public.installation_daily_activity enable row level security;

-- Intentionally NO policies for anon or authenticated.
-- Only service_role (Edge Functions) may read or write daily activity buckets.

-- ---------------------------------------------------------------------------
-- Explicit privilege hardening
-- ---------------------------------------------------------------------------
revoke all on public.installations from anon, authenticated;
revoke all on public.installation_daily_activity from anon, authenticated;
revoke insert, update, delete on public.profiles from anon, authenticated;
revoke insert, update, delete on public.entitlements from anon, authenticated;
