-- Mobile sign-in sessions only. The client never receives a session identifier,
-- an IP address or an arbitrary User-Agent. Platform is a display hint only.
create function citymate_private.list_own_sessions(p_offset integer)
returns table (
  is_current boolean,
  started_at timestamptz,
  refreshed_at timestamptz,
  platform text
)
language plpgsql stable security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  active_id uuid;
begin
  -- A still-signed JWT may outlive a revoked session. Resolve it against Auth
  -- on every page, using the same read snapshot for the check and the list.
  select s.id into active_id
  from auth.sessions s
  join auth.users u on u.id = s.user_id
  where s.user_id = caller and s.id::text = (auth.jwt() ->> 'session_id')
    and s.oauth_client_id is null
    and (s.not_after is null or s.not_after > statement_timestamp())
    and not u.is_anonymous and u.deleted_at is null
    and (u.banned_until is null or u.banned_until <= statement_timestamp());

  if active_id is null or auth.jwt() ->> 'is_anonymous' = 'true' or 3 <> (
    select count(*) from public.user_consents c
    where c.user_id = caller and c.explicit_acceptance
      and c.document_version = citymate_private.registration_version()
  ) then
    raise exception 'Active account required' using errcode = '42501';
  end if;
  if p_offset is null or p_offset not between 0 and 10000 then
    raise exception 'Invalid page offset' using errcode = '22023';
  end if;

  return query
    select s.id = active_id, s.created_at, s.refreshed_at at time zone 'UTC',
           case s.user_agent
             when 'CityMate/Android' then 'android'
             when 'CityMate/iOS' then 'ios'
           end
    from auth.sessions s
    where s.user_id = caller and s.oauth_client_id is null
      and (s.not_after is null or s.not_after > statement_timestamp())
    order by (s.id = active_id) desc, s.created_at desc nulls last, s.id
    -- One look-ahead row unless the next 20-row page would exceed the cap.
    limit case when p_offset <= 9980 then 21 else 20 end
    offset p_offset;
end;
$$;

create function public.list_own_sessions(p_offset integer default 0)
returns table (
  is_current boolean,
  started_at timestamptz,
  refreshed_at timestamptz,
  platform text
)
language sql stable security invoker
set search_path = ''
as $$
  select * from citymate_private.list_own_sessions(p_offset)
$$;

revoke execute on function citymate_private.list_own_sessions(integer),
  public.list_own_sessions(integer) from public, anon, service_role;
grant execute on function citymate_private.list_own_sessions(integer),
  public.list_own_sessions(integer) to authenticated;
