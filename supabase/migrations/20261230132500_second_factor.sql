-- An AAL1 JWT must not become privileged when another token upgrades the
-- same session. An old AAL2 JWT must not outlive the session's assurance.
-- Only owner-executed code may consult a specific user's Auth records.
create function citymate_private.session_allowed(
  p_user uuid, p_session text, p_require_jwt boolean
)
returns boolean
language sql stable security invoker
set search_path = ''
as $$
  select exists (
    select 1 from auth.sessions s
    join auth.users u on u.id = s.user_id
    where s.user_id = p_user and s.id::text = p_session
      and s.oauth_client_id is null
      and (s.not_after is null or s.not_after > statement_timestamp())
      and not u.is_anonymous and u.deleted_at is null
      and (u.banned_until is null or u.banned_until <= statement_timestamp())
      and (
        not exists (
          select 1 from auth.mfa_factors f
          where f.user_id = p_user and f.status = 'verified'
        )
        or (s.aal = 'aal2' and (not p_require_jwt or auth.jwt() ->> 'aal' = 'aal2'))
      )
  )
$$;
revoke all on function citymate_private.session_allowed(uuid, text, boolean)
  from public, anon, authenticated, service_role;

create function citymate_private.own_session_allowed()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select (auth.jwt() ->> 'is_anonymous') is distinct from 'true'
     and citymate_private.session_allowed(auth.uid(), auth.jwt() ->> 'session_id', true)
$$;
revoke all on function citymate_private.own_session_allowed()
  from public, anon, service_role;
grant execute on function citymate_private.own_session_allowed() to authenticated;

-- Existing ownership, valid version and consent policies still apply.
-- A restrictive policy cannot grant access on its own.
create policy profiles_active_session on public.profiles
  as restrictive for all to authenticated
  using ((select citymate_private.own_session_allowed()))
  with check ((select citymate_private.own_session_allowed()));
create policy consents_active_session on public.user_consents
  as restrictive for all to authenticated
  using ((select citymate_private.own_session_allowed()))
  with check ((select citymate_private.own_session_allowed()));

-- A blocked session must never be mistaken for a missing consent decision.
create or replace function public.registration_consent_status(p_version text)
returns text
language plpgsql stable security invoker
set search_path = ''
as $$
begin
  if not citymate_private.own_session_allowed() then
    raise exception 'Active session required' using errcode = '42501';
  end if;
  if p_version is distinct from citymate_private.registration_version() then
    return 'outdated';
  end if;
  return (
    select case when count(*) = 3 then 'accepted' else 'required' end
    from public.user_consents
    where user_id = auth.uid() and document_version = p_version and explicit_acceptance
  );
end;
$$;

-- Definer functions bypass RLS. Require the same live session before
-- accepting documents or deleting an account, even before registration.
create or replace function citymate_private.accept_registration_consents(
  p_version text, p_accepted boolean, p_expected_user_id uuid
)
returns text
language plpgsql security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  if not citymate_private.own_session_allowed()
     or caller is distinct from p_expected_user_id or p_accepted is not true then
    raise exception 'Explicit acceptance by this account is required' using errcode = '42501';
  end if;
  if p_version is distinct from citymate_private.registration_version() then
    return 'outdated';
  end if;
  insert into public.user_consents
    (user_id, consent_type, granted, document_version, explicit_acceptance)
  values
    (caller, 'terms', true, p_version, true),
    (caller, 'privacy', true, p_version, true),
    (caller, 'kvkk_notice', true, p_version, true)
  on conflict (user_id, document_version, consent_type) where explicit_acceptance
  do nothing;
  return 'accepted';
end;
$$;

create or replace function public.delete_own_account()
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if not citymate_private.own_session_allowed() then
    raise exception 'Active session required' using errcode = '42501';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

create or replace function citymate_private.list_own_sessions(p_offset integer)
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
  if not citymate_private.own_session_allowed() or 3 <> (
    select count(*) from public.user_consents c
    where c.user_id = caller and c.explicit_acceptance
      and c.document_version = citymate_private.registration_version()
  ) then
    raise exception 'Active account required' using errcode = '42501';
  end if;
  active_id := (auth.jwt() ->> 'session_id')::uuid;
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

-- The Edge Function validates the user's JWT before a service-role call.
-- Check the *live* assurance here and again when consuming the grant.
-- Keep the existing state machine callable only by the owner's wrapper.
alter function citymate_private.phone_change_step(uuid, uuid, text, text, uuid, text)
  rename to advance_phone_change;
revoke all on function citymate_private.advance_phone_change(uuid, uuid, text, text, uuid, text)
  from public, anon, authenticated, service_role;
alter function citymate_private.advance_phone_change(uuid, uuid, text, text, uuid, text)
  security invoker;

create function citymate_private.phone_change_step(
  p_user_id uuid, p_session_id uuid, p_action text, p_phone text,
  p_id uuid, p_sid text
)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
begin
  if not citymate_private.session_allowed(p_user_id, p_session_id::text, false) then
    return '{"error":"denied"}'::jsonb;
  end if;
  return citymate_private.advance_phone_change(
    p_user_id, p_session_id, p_action, p_phone, p_id, p_sid
  );
end;
$$;
revoke all on function citymate_private.phone_change_step(uuid, uuid, text, text, uuid, text)
  from public, anon, authenticated;
grant execute on function citymate_private.phone_change_step(uuid, uuid, text, text, uuid, text)
  to service_role;

create or replace function citymate_private.enforce_phone_change()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if new.phone_change is distinct from old.phone_change
     and nullif(new.phone_change, '') is not null then
    raise exception 'Phone verification required' using errcode = '42501';
  end if;
  if nullif(new.phone, '') is distinct from nullif(old.phone, '') then
    delete from citymate_private.phone_changes c
    where c.user_id = old.id and c.step = 'commit'
      and c.target = '+' || ltrim(new.phone, '+')
      and c.previous is not distinct from (
        case when old.phone_confirmed_at is not null
             then '+' || nullif(ltrim(old.phone, '+'), '') end
      )
      and c.expires_at > clock_timestamp()
      and citymate_private.session_allowed(c.user_id, c.session_id::text, false);
    if not found then
      raise exception 'Phone verification required' using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;
