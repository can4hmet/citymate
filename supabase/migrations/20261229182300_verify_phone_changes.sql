-- Only the Edge Function compares provider responses and calls this RPC.
-- Phone proofs are bound to a user, a live session and a single destination.
-- The provider keeps the codes. Neither codes nor bearer tokens enter SQL.
create table citymate_private.phone_changes (
  user_id uuid primary key references auth.users (id) on delete cascade,
  session_id uuid not null,
  request_id uuid not null,
  previous text,
  target text not null,
  step text not null check (step in ('current', 'next', 'commit')),
  provider_sid text,
  attempts smallint not null default 0 check (attempts between 0 and 5),
  expires_at timestamptz not null
);
create index phone_changes_expiry on citymate_private.phone_changes (expires_at);

-- Separate from the challenge so signing out, replacing it or consuming
-- the grant does not reset the SMS cooldown for either account or number.
create table citymate_private.phone_sms_limits (
  phone text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  until_at timestamptz not null
);
create index phone_sms_user on citymate_private.phone_sms_limits (user_id);
create index phone_sms_expiry on citymate_private.phone_sms_limits (until_at);

alter table citymate_private.phone_changes enable row level security;
alter table citymate_private.phone_sms_limits enable row level security;
revoke all on citymate_private.phone_changes, citymate_private.phone_sms_limits
  from public, anon, authenticated, service_role;
create policy no_direct_access on citymate_private.phone_changes
  for all using (false) with check (false);
create policy no_direct_access on citymate_private.phone_sms_limits
  for all using (false) with check (false);

create function citymate_private.phone_change_step(
  p_user_id uuid, p_session_id uuid, p_action text, p_phone text,
  p_id uuid, p_sid text
)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  challenge citymate_private.phone_changes%rowtype;
  current_phone text;
  destination text;
  instant timestamptz;
begin
  -- Lock in the same order as Auth's final update. Two sessions cannot
  -- both take the first send slot, even with no outstanding challenge.
  select case when u.phone_confirmed_at is not null
              then '+' || nullif(ltrim(u.phone, '+'), '') end
    into current_phone
    from auth.users u
    where u.id = p_user_id and not u.is_anonymous and u.deleted_at is null
      and (u.banned_until is null or u.banned_until <= clock_timestamp())
    for no key update;
  if not found or not exists (
    select 1 from auth.sessions s
    where s.id = p_session_id and s.user_id = p_user_id
      and (s.not_after is null or s.not_after > clock_timestamp())
  ) or 3 <> (
    select count(*) from public.user_consents c
    where c.user_id = p_user_id and c.explicit_acceptance
      and c.document_version = citymate_private.registration_version()
  ) then
    return '{"error":"denied"}'::jsonb;
  end if;

  instant := clock_timestamp();
  if p_action = 'start' then
    if p_phone is null or p_phone !~ '^\+905[0-9]{9}$'
       or p_phone = current_phone or current_phone !~ '^\+905[0-9]{9}$' then
      return '{"error":"invalid"}'::jsonb;
    end if;
    if exists (
      select 1 from citymate_private.phone_sms_limits
      where user_id = p_user_id and until_at > instant
    ) then
      return '{"error":"limited"}'::jsonb;
    end if;
    -- Bounded cleanup also works in projects without pg_cron. Expiry
    -- checks below do not rely on the cleanup schedule.
    delete from citymate_private.phone_changes where user_id in (
      select user_id from citymate_private.phone_changes
      where expires_at <= instant order by expires_at limit 50 for update skip locked
    );
    delete from citymate_private.phone_sms_limits where phone in (
      select phone from citymate_private.phone_sms_limits
      where until_at <= instant order by until_at limit 50 for update skip locked
    );
    challenge.user_id := p_user_id;
    challenge.session_id := p_session_id;
    challenge.previous := current_phone;
    challenge.target := p_phone;
    challenge.step := case when current_phone is null then 'next' else 'current' end;
    challenge.expires_at := instant + interval '10 minutes';
  else
    select * into challenge from citymate_private.phone_changes
    where user_id = p_user_id and session_id = p_session_id and request_id = p_id
      and previous is not distinct from current_phone
      and step <> 'commit' and expires_at > instant
    for update;
    if not found then
      return '{"error":"expired"}'::jsonb;
    end if;

    if p_action = 'sent' then
      if challenge.provider_sid is not null or p_sid is null
         or p_sid !~ '^[a-zA-Z0-9_-]{1,128}$' then
        return '{"error":"invalid"}'::jsonb;
      end if;
      update citymate_private.phone_changes set provider_sid = p_sid
      where user_id = p_user_id;
      return jsonb_build_object('id', p_id, 'step', challenge.step);
    end if;

    if challenge.provider_sid is null then
      return '{"error":"expired"}'::jsonb;
    end if;
    if p_action = 'check' then
      if challenge.attempts >= 5 then
        return '{"error":"limited"}'::jsonb;
      end if;
      update citymate_private.phone_changes set attempts = attempts + 1
      where user_id = p_user_id;
      destination := case when challenge.step = 'current'
                          then current_phone else challenge.target end;
      return jsonb_build_object('id', p_id, 'step', challenge.step,
                                'sid', challenge.provider_sid, 'phone', destination);
    end if;

    if p_action is distinct from 'approved' or challenge.attempts = 0
       or challenge.provider_sid is distinct from p_sid then
      return '{"error":"invalid"}'::jsonb;
    end if;
    if challenge.step = 'next' then
      -- One short authorization for the matching GoTrue admin write.
      update citymate_private.phone_changes
      set step = 'commit', provider_sid = null,
          expires_at = least(expires_at, instant + interval '20 seconds')
      where user_id = p_user_id;
      return jsonb_build_object('id', p_id, 'step', 'commit', 'phone', challenge.target);
    end if;
    challenge.step := 'next';
  end if;

  -- A start or approval of the old number sends one SMS. A race over
  -- the same destination is resolved by the unique index across users.
  destination := case when challenge.step = 'current'
                      then current_phone else challenge.target end;
  insert into citymate_private.phone_sms_limits as lim (phone, user_id, until_at)
  values (destination, p_user_id, instant + interval '60 seconds')
  on conflict (phone) do update
    set user_id = excluded.user_id, until_at = excluded.until_at
    where lim.until_at <= instant;
  if not found then
    return '{"error":"limited"}'::jsonb;
  end if;

  challenge.request_id := gen_random_uuid();
  insert into citymate_private.phone_changes
    (user_id, session_id, request_id, previous, target, step, expires_at)
  values (p_user_id, p_session_id, challenge.request_id, challenge.previous,
          challenge.target, challenge.step, challenge.expires_at)
  on conflict (user_id) do update
    set session_id = excluded.session_id, request_id = excluded.request_id,
        previous = excluded.previous, target = excluded.target, step = excluded.step,
        expires_at = excluded.expires_at, attempts = 0, provider_sid = null;
  return jsonb_build_object('id', challenge.request_id, 'step', challenge.step,
                            'phone', destination);
end;
$$;

create function public.phone_change_step(
  p_user_id uuid, p_session_id uuid, p_action text, p_phone text default null,
  p_id uuid default null, p_sid text default null
)
returns jsonb
language sql security invoker
set search_path = ''
as $$
  select citymate_private.phone_change_step(
    p_user_id, p_session_id, p_action, p_phone, p_id, p_sid
  )
$$;

revoke execute on function
  citymate_private.phone_change_step(uuid, uuid, text, text, uuid, text),
  public.phone_change_step(uuid, uuid, text, text, uuid, text)
  from public, anon, authenticated;
grant usage on schema citymate_private to service_role;
grant execute on function
  citymate_private.phone_change_step(uuid, uuid, text, text, uuid, text),
  public.phone_change_step(uuid, uuid, text, text, uuid, text)
  to service_role;

-- Protect direct Auth requests as well as the app. Signup inserts,
-- confirmation of an unchanged signup number, and deletion are unaffected.
create function citymate_private.enforce_phone_change()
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
    using auth.sessions s
    where c.user_id = old.id and c.step = 'commit'
      and c.target = '+' || ltrim(new.phone, '+')
      and c.previous is not distinct from (
        case when old.phone_confirmed_at is not null
             then '+' || nullif(ltrim(old.phone, '+'), '') end
      )
      and c.expires_at > clock_timestamp()
      and s.id = c.session_id and s.user_id = c.user_id
      and (s.not_after is null or s.not_after > clock_timestamp());
    if not found then
      raise exception 'Phone verification required' using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;
revoke execute on function citymate_private.enforce_phone_change()
  from public, anon, authenticated, service_role;
create trigger citymate_enforce_phone_change
  before update of phone, phone_change on auth.users
  for each row execute function citymate_private.enforce_phone_change();
