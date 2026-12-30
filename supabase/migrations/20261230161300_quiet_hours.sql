-- Quiet hours are local wall-clock minutes in the account's IANA zone.
-- They affect delivery only. No channel choice or marketing consent changes.
create table citymate_private.quiet_hours (
  user_id uuid primary key references auth.users (id) on delete cascade,
  enabled boolean not null,
  start_minute smallint not null check (start_minute between 0 and 1439),
  end_minute smallint not null check (end_minute between 0 and 1439),
  time_zone text not null,
  check (start_minute <> end_minute)
);
alter table citymate_private.quiet_hours enable row level security;
create policy own_quiet_hours on citymate_private.quiet_hours
  for select to authenticated using (
    user_id = (select auth.uid()) and
    (select public.registration_consent_status(citymate_private.registration_version())) = 'accepted'
  );
revoke all on citymate_private.quiet_hours from public, anon, authenticated, service_role;
grant select on citymate_private.quiet_hours to authenticated;

-- A missing row represents a disabled 22:00-08:00 schedule. The original
-- channel functions still authenticate each call and apply eligibility.
create function citymate_private.quiet_hours_snapshot()
returns jsonb language sql stable security invoker set search_path = ''
as $$
  select jsonb_build_object('quiet_hours', coalesce((
    select jsonb_build_object('enabled', q.enabled, 'time_zone', q.time_zone,
                              'start_minute', q.start_minute, 'end_minute', q.end_minute)
    from citymate_private.quiet_hours q where q.user_id = auth.uid()
  ), '{"enabled":false,"start_minute":1320,"end_minute":480,"time_zone":"Europe/Istanbul"}'::jsonb))
$$;

create or replace function public.get_notification_preferences()
returns jsonb language sql stable security invoker set search_path = ''
return citymate_private.get_notification_preferences() || citymate_private.quiet_hours_snapshot();

create or replace function public.set_notification_preference(
  p_topic text, p_channel text, p_enabled boolean
)
returns jsonb language sql security invoker set search_path = ''
return citymate_private.set_notification_preference(p_topic, p_channel, p_enabled)
       || citymate_private.quiet_hours_snapshot();

create function citymate_private.set_quiet_hours(
  p_enabled boolean, p_start_minute integer, p_end_minute integer, p_time_zone text
)
returns jsonb language plpgsql security definer set search_path = ''
as $$
begin
  if public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Active account required' using errcode = '42501';
  end if;
  if p_enabled is null or p_start_minute is null or p_end_minute is null
     or p_start_minute not between 0 and 1439 or p_end_minute not between 0 and 1439
     or p_start_minute = p_end_minute then
    raise exception 'Invalid quiet hours' using errcode = '22023';
  end if;
  -- PostgreSQL also accepts arbitrary POSIX offsets. Use the actual zone
  -- catalog and require a region path or UTC instead of parsing offsets.
  if p_time_zone is null or length(p_time_zone) > 128
     or (p_time_zone <> 'UTC' and position('/' in p_time_zone) = 0)
     or p_time_zone like 'posix/%' or p_time_zone like 'right/%'
     or not exists (select 1 from pg_catalog.pg_timezone_names where name = p_time_zone)
  then
    raise exception 'Invalid time zone' using errcode = '22023';
  end if;

  insert into citymate_private.quiet_hours
    (user_id, enabled, start_minute, end_minute, time_zone)
  values (auth.uid(), p_enabled, p_start_minute, p_end_minute, p_time_zone)
  on conflict (user_id) do update
    set enabled = excluded.enabled, start_minute = excluded.start_minute,
        end_minute = excluded.end_minute, time_zone = excluded.time_zone;
  return public.get_notification_preferences();
end;
$$;

create function public.set_quiet_hours(
  p_enabled boolean, p_start_minute integer, p_end_minute integer, p_time_zone text
)
returns jsonb language sql security invoker set search_path = ''
return citymate_private.set_quiet_hours(p_enabled, p_start_minute, p_end_minute, p_time_zone);

-- Convert each instant to wall time. Both occurrences of a repeated minute
-- follow the same rule, and nonexistent minutes are never manufactured.
create function citymate_private.in_quiet_hours(
  p_start integer, p_end integer, p_zone text, p_at timestamptz
)
returns boolean language sql stable strict security invoker set search_path = ''
as $$
  select case when p_start < p_end
              then minute_of_day >= p_start and minute_of_day < p_end
              else minute_of_day >= p_start or minute_of_day < p_end end
  from (
    select extract(hour from local_time) * 60 + extract(minute from local_time) as minute_of_day
    from (select p_at at time zone p_zone as local_time) clock
  ) local_clock
$$;

create function citymate_private.notification_delivery_allowed(p_topic text, p_channel text)
returns boolean language plpgsql stable security definer set search_path = ''
as $$
declare
  state jsonb := public.get_notification_preferences();
  allowed boolean := (state #>> array['topics', p_topic, p_channel])::boolean;
  schedule jsonb := state -> 'quiet_hours';
begin
  if allowed is null then
    raise exception 'Invalid notification channel' using errcode = '22023';
  end if;
  if not allowed or not (schedule ->> 'enabled')::boolean then
    return allowed;
  end if;
  return not citymate_private.in_quiet_hours(
    (schedule ->> 'start_minute')::integer, (schedule ->> 'end_minute')::integer,
    schedule ->> 'time_zone', statement_timestamp()
  );
end;
$$;

create or replace function public.notification_delivery_allowed(p_topic text, p_channel text)
returns boolean language sql stable security invoker set search_path = ''
return citymate_private.notification_delivery_allowed(p_topic, p_channel);

revoke execute on function citymate_private.in_quiet_hours(integer, integer, text, timestamptz)
  from public, anon, authenticated, service_role;
revoke execute on function citymate_private.quiet_hours_snapshot(),
  citymate_private.set_quiet_hours(boolean, integer, integer, text),
  public.set_quiet_hours(boolean, integer, integer, text),
  citymate_private.notification_delivery_allowed(text, text)
  from public, anon, service_role;
grant execute on function citymate_private.quiet_hours_snapshot(),
  citymate_private.set_quiet_hours(boolean, integer, integer, text),
  public.set_quiet_hours(boolean, integer, integer, text),
  citymate_private.notification_delivery_allowed(text, text)
  to authenticated;
