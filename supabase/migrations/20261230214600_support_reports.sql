-- One private queue for support. Guest reports carry neither a device
-- identifier nor an inferred account. Receipts are references, not read keys.
create table citymate_private.support_tickets (
  request_id uuid primary key,
  receipt text not null unique default
    ('CM-' || upper(left(replace(gen_random_uuid()::text, '-', ''), 12))),
  owner_id uuid references auth.users(id) on delete cascade,
  topic text not null check (topic in ('map','account','notifications','payment','other')),
  description text not null check (char_length(description) between 10 and 2000),
  status text not null default 'open' check (status in ('open','in_progress','resolved','closed')),
  created_at timestamptz not null default now()
);

create index support_tickets_by_owner on citymate_private.support_tickets
  (owner_id, created_at, request_id);
alter table citymate_private.support_tickets enable row level security;
revoke all on citymate_private.support_tickets from public, anon, authenticated, service_role;
create policy support_tickets_rpc_only on citymate_private.support_tickets
  for all to anon, authenticated using (false) with check (false);

create function citymate_private.submit_issue_report(
  p_request_id uuid, p_topic text, p_description text, p_expected_user_id uuid
)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  actor uuid := auth.uid();
  previous citymate_private.support_tickets%rowtype;
  body text;
  reference text;
  at_time timestamptz;
  -- Unicode whitespace, byte order mark, invisible padding and bidi marks.
  padding constant text := U&'\0009\000A\000B\000C\000D\0020\0085\00A0\00AD\061C\1680\180E'
    || U&'\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\200B\200C\200D\200E\200F'
    || U&'\2028\2029\202A\202B\202C\202D\202E\202F\205F\2060\2061\2062\2063\2064\2065'
    || U&'\2066\2067\2068\2069\206A\206B\206C\206D\206E\206F\3000\FEFF';
begin
  if actor is distinct from p_expected_user_id
     or (actor is null and current_setting('role') <> 'anon')
     or (actor is not null and public.registration_consent_status(
           citymate_private.registration_version()) is distinct from 'accepted') then
    raise exception 'Account changed or inactive' using errcode = '42501';
  end if;

  if p_request_id is null or p_request_id::text !~ '^[0-9a-f-]{14}4...-[89ab]'
     or p_topic is null or p_topic not in ('map','account','notifications','payment','other')
     or p_description is null or octet_length(p_description) > 16000 then
    raise exception 'Invalid report' using errcode = '22023';
  end if;
  body := btrim(replace(replace(p_description, E'\r\n', E'\n'), E'\r', E'\n'), padding);
  if char_length(body) not between 10 and 2000
     or translate(body, E'\t\n', '') ~ U&'[\0001-\001F\007F-\009F]' then
    raise exception 'Invalid report' using errcode = '22023';
  end if;

  -- Serialize each actor's check and insert. An anonymous client cannot
  -- evade the guest budget by rotating a client-provided identifier.
  perform pg_advisory_xact_lock(hashtextextended('citymate:reports:' ||
    coalesce(actor::text, 'guest'), 0));
  select * into previous from citymate_private.support_tickets
    where request_id = p_request_id;
  if found then
    if previous.owner_id is distinct from actor or previous.topic <> p_topic
       or previous.description <> body then
      raise exception 'Different report' using errcode = '23505';
    end if;
    return jsonb_build_object('receipt', previous.receipt);
  end if;

  at_time := clock_timestamp();
  if exists (
    select 1 from citymate_private.support_tickets
    where (owner_id = actor or (actor is null and owner_id is null))
      and created_at > at_time - interval '1 hour'
    offset case when actor is null then 119 else 9 end
  ) then
    raise exception 'Report limit reached' using errcode = 'PT429';
  end if;

  insert into citymate_private.support_tickets
    (request_id, owner_id, topic, description, created_at)
  values (p_request_id, actor, p_topic, body, at_time)
  on conflict do nothing returning receipt into reference;
  if reference is null then
    -- A different actor raced for the key, or the reference collided.
    raise exception 'Different report' using errcode = '23505';
  end if;
  return jsonb_build_object('receipt', reference);
end;
$$;

create function public.submit_issue_report(
  p_request_id uuid, p_topic text, p_description text, p_expected_user_id uuid
)
returns jsonb language sql security invoker set search_path = ''
return citymate_private.submit_issue_report(p_request_id, p_topic, p_description, p_expected_user_id);

revoke execute on function citymate_private.submit_issue_report(uuid,text,text,uuid),
  public.submit_issue_report(uuid,text,text,uuid) from public, anon, authenticated, service_role;
grant execute on function citymate_private.submit_issue_report(uuid,text,text,uuid),
  public.submit_issue_report(uuid,text,text,uuid) to anon, authenticated;

-- The core export validates MFA, live session, consent and page offsets.
-- Its snapshot also covers the added report totals and allowlisted fields.
create function citymate_private.export_with_reports(p_offset integer)
returns jsonb language plpgsql stable security definer
set search_path = '' set timezone = 'UTC'
as $$
declare
  page jsonb := citymate_private.export_own_data(p_offset);
  actor uuid := auth.uid();
begin
  return page || jsonb_build_object(
    'totals', (page -> 'totals') || jsonb_build_object(
      'reports', (select count(*) from citymate_private.support_tickets where owner_id = actor)
    ),
    'reports', (select coalesce(jsonb_agg(r), '[]'::jsonb) from (
      select receipt, topic, description, created_at, status
      from citymate_private.support_tickets where owner_id = actor
      order by created_at, request_id limit 20 offset p_offset
    ) r)
  );
end;
$$;
revoke execute on function citymate_private.export_with_reports(integer)
  from public, anon, authenticated, service_role;
grant execute on function citymate_private.export_with_reports(integer) to authenticated;

create or replace function public.export_own_data(p_offset integer)
returns jsonb language sql stable security invoker set search_path = ''
return citymate_private.export_with_reports(p_offset) ||
       case when p_offset = 0
            then jsonb_build_object(
              'premium_status', citymate_private.get_premium_status(),
              'notification_preferences', public.get_notification_preferences()
            )
            else '{}'::jsonb end;
