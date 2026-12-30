-- Account preference only. It neither grants OS permission nor stores a position.
-- A missing row is the default until the account explicitly saves a choice.
create table citymate_private.map_preferences (
  user_id uuid primary key references auth.users (id) on delete cascade,
  location_enabled boolean not null default false
);
alter table citymate_private.map_preferences enable row level security;
revoke all on citymate_private.map_preferences from public, anon, authenticated, service_role;
grant select, insert, update (location_enabled)
  on citymate_private.map_preferences to authenticated;

-- The registration check also enforces a live, non-anonymous session and
-- both JWT and session assurance when a second factor has been verified.
create policy own_map_preference on citymate_private.map_preferences
  for all to authenticated
  using (
    user_id = (select auth.uid()) and
    (select public.registration_consent_status(citymate_private.registration_version())) = 'accepted'
  );

create function public.get_map_location_enabled()
returns boolean
language plpgsql stable security invoker
set search_path = ''
as $$
begin
  -- Distinguish an unavailable preference from the opt-out default.
  if public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Registration required' using errcode = '42501';
  end if;
  return coalesce((
    select location_enabled from citymate_private.map_preferences
    where user_id = auth.uid()
  ), false);
end;
$$;

create function public.set_map_location_enabled(p_enabled boolean)
returns boolean
language plpgsql security invoker
set search_path = ''
as $$
declare
  saved boolean;
begin
  if p_enabled is null then
    raise exception 'A boolean preference is required' using errcode = '22023';
  end if;
  -- The policy applies to INSERT and to both rows of a conflicting UPDATE.
  insert into citymate_private.map_preferences (user_id, location_enabled)
  values (auth.uid(), p_enabled)
  on conflict (user_id) do update set location_enabled = excluded.location_enabled
  returning location_enabled into saved;
  return saved;
end;
$$;

revoke execute on function public.get_map_location_enabled(),
  public.set_map_location_enabled(boolean) from public, anon, service_role;
grant execute on function public.get_map_location_enabled(),
  public.set_map_location_enabled(boolean) to authenticated;
