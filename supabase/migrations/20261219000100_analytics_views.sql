-- Private owner-only aggregate usage reporting views.
-- Accessible only from the Supabase Dashboard SQL Editor or server-side
-- privileged roles. Never exposed to anon or authenticated clients.

create schema if not exists analytics;

revoke all on schema analytics from public, anon, authenticated;

-- Installation counts and rolling UTC activity windows.
-- Counts represent registered installations, not exact human users.
create or replace view analytics.installation_summary as
select
  count(*) as total_installations,
  count(*) filter (where opted_out) as opted_out_installations,
  (
    select count(distinct a.installation_id)
    from public.installation_daily_activity a
    where a.activity_date = (now() at time zone 'UTC')::date
  ) as active_installations_today,
  (
    select count(distinct a.installation_id)
    from public.installation_daily_activity a
    where a.activity_date >= ((now() at time zone 'UTC')::date - interval '6 days')
  ) as active_installations_7d,
  (
    select count(distinct a.installation_id)
    from public.installation_daily_activity a
    where a.activity_date >= ((now() at time zone 'UTC')::date - interval '29 days')
  ) as active_installations_30d
from public.installations;

-- Account counts and currently active Plus entitlements.
create or replace view analytics.account_summary as
select
  (select count(*) from public.profiles where deleted_at is null) as registered_accounts,
  (
    select count(*)
    from public.entitlements e
    where e.status = 'active'
      and (e.expires_at is null or e.expires_at > now())
  ) as active_plus_accounts;

-- Breakdown of 30-day active installations by entitlement visibility.
-- Signed-out installations are classified as unknown, not Free.
create or replace view analytics.entitlement_breakdown as
with active_30d as (
  select distinct a.installation_id
  from public.installation_daily_activity a
  where a.activity_date >= ((now() at time zone 'UTC')::date - interval '29 days')
)
select
  count(*) filter (
    where i.user_id is not null
      and e.status = 'active'
      and (e.expires_at is null or e.expires_at > now())
  ) as plus_linked_active_installations_30d,
  count(*) filter (
    where i.user_id is not null
      and (
        e.status is null
        or e.status <> 'active'
        or (e.expires_at is not null and e.expires_at <= now())
      )
  ) as signed_in_free_active_installations_30d,
  count(*) filter (
    where i.user_id is null
  ) as unknown_entitlement_active_installations_30d
from active_30d a
join public.installations i on i.installation_id = a.installation_id
left join public.entitlements e on e.user_id = i.user_id;

-- Distribution of active installations (30d) by app version and platform.
create or replace view analytics.version_distribution as
select
  i.app_version,
  i.platform,
  count(distinct a.installation_id) as active_installations_30d
from public.installation_daily_activity a
join public.installations i on i.installation_id = a.installation_id
where a.activity_date >= ((now() at time zone 'UTC')::date - interval '29 days')
group by i.app_version, i.platform
order by active_installations_30d desc, i.app_version desc;

revoke all on analytics.installation_summary from public, anon, authenticated;
revoke all on analytics.account_summary from public, anon, authenticated;
revoke all on analytics.entitlement_breakdown from public, anon, authenticated;
revoke all on analytics.version_distribution from public, anon, authenticated;
