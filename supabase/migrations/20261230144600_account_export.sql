-- Read directly from the caller's records. No staging table, file or URL.
-- STABLE gives each page and its counts one database snapshot. The client
-- checks owner, totals and page sizes again before saving the result.
create function citymate_private.export_own_data(p_offset integer)
returns jsonb
language plpgsql stable security definer
set search_path = ''
set timezone = 'UTC'
as $$
declare
  caller uuid := auth.uid();
  account jsonb;
begin
  -- This also checks liveness, ownership and MFA assurance on every page.
  if caller is null or public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Active account required' using errcode = '42501';
  end if;
  if p_offset is null or p_offset < 0 or p_offset % 20 <> 0 then
    raise exception 'Invalid export offset' using errcode = '22023';
  end if;

  -- Never serialize a whole Auth record. Export only confirmed contact
  -- details, provider names and the presence of verified factors.
  if p_offset = 0 then
    select jsonb_build_object(
      'display_name', p.display_name, 'account_type', p.account_type,
      'created_at', p.created_at, 'updated_at', p.updated_at, 'avatar_rgb', p.avatar_rgb,
      'email', case when u.email_confirmed_at is not null then nullif(u.email, '') end,
      'email_confirmed_at', u.email_confirmed_at,
      'phone', case when u.phone_confirmed_at is not null
                    then '+' || nullif(ltrim(u.phone, '+'), '') end,
      'phone_confirmed_at', u.phone_confirmed_at,
      'providers', array(
        select distinct i.provider from auth.identities i
        where i.user_id = caller and i.provider in ('email', 'phone', 'google', 'apple')
        order by i.provider
      ),
      'mfa_enabled', exists (
        select 1 from auth.mfa_factors f where f.user_id = caller and f.status = 'verified'
      ),
      'map_location_enabled', coalesce(m.location_enabled, false)
    ) into strict account
    from public.profiles p
    join auth.users u on u.id = p.id
    left join citymate_private.map_preferences m on m.user_id = p.id
    where p.id = caller;
  end if;

  -- Outer JSON arrays contain only the fields in each inner projection.
  -- IDs that break sort ties are not exposed for other users or sessions.
  return (
    with active_sessions as (
      select s.id, s.created_at, s.refreshed_at,
             case s.user_agent
               when 'CityMate/Android' then 'android'
               when 'CityMate/iOS' then 'ios'
             end as platform
      from auth.sessions s
      where s.user_id = caller and s.oauth_client_id is null
        and (s.not_after is null or s.not_after > statement_timestamp())
    )
    select jsonb_build_object(
      'owner_id', caller, 'profile', account,
      'totals', jsonb_build_object(
        'consents', (select count(*) from public.user_consents where user_id = caller),
        'sessions', (select count(*) from active_sessions),
        'reviews', (select count(*) from citymate_private.place_reviews where author_id = caller),
        'blocks', (select count(*) from citymate_private.account_blocks where owner_id = caller)
      ),
      'consents', (select coalesce(jsonb_agg(page), '[]'::jsonb) from (
        select c.consent_type, c.granted, c.document_version, c.recorded_at, c.explicit_acceptance
        from public.user_consents c where c.user_id = caller
        order by c.recorded_at, c.id limit 20 offset p_offset
      ) page),
      'sessions', (select coalesce(jsonb_agg(page), '[]'::jsonb) from (
        select s.id::text = (auth.jwt() ->> 'session_id') as is_current,
               s.created_at as started_at, s.refreshed_at at time zone 'UTC' as refreshed_at,
               s.platform
        from active_sessions s
        order by s.created_at, s.id limit 20 offset p_offset
      ) page),
      'reviews', (select coalesce(jsonb_agg(page), '[]'::jsonb) from (
        select r.id as review_id, r.place_id, r.author_label, r.body, r.published_at
        from citymate_private.place_reviews r where r.author_id = caller
        order by r.id limit 20 offset p_offset
      ) page),
      'blocks', (select coalesce(jsonb_agg(page), '[]'::jsonb) from (
        select case when b.target_place is null then 'user' else 'place' end as kind,
               b.created_at
        from citymate_private.account_blocks b where b.owner_id = caller
        order by b.created_at, b.id limit 20 offset p_offset
      ) page)
    )
  );
end;
$$;

create function public.export_own_data(p_offset integer)
returns jsonb
language sql stable security invoker
set search_path = ''
return citymate_private.export_own_data(p_offset);

revoke execute on function citymate_private.export_own_data(integer),
  public.export_own_data(integer) from public, anon, service_role;
grant execute on function citymate_private.export_own_data(integer),
  public.export_own_data(integer) to authenticated;
