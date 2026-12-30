-- One opaque store identity per account, independent of rotating login
-- sessions. Only the most recent restore attempt can settle a purchase.
create table citymate_private.premium_restore_accounts (
  user_id uuid primary key references auth.users (id) on delete cascade,
  account_token uuid unique not null default gen_random_uuid() check (account_token <> user_id),
  attempt_id uuid unique not null default gen_random_uuid(),
  session_id uuid not null,
  assured boolean not null,
  requested_at timestamptz not null default statement_timestamp(),
  batch_hash bytea,
  result text check (result in ('restored', 'expired', 'revoked'))
);

-- One latest verified period per original transaction, even after expiry.
-- Never persist store receipts, purchase tokens or raw transaction IDs.
create table citymate_private.premium_store_purchases (
  store text not null check (store in ('apple', 'google')),
  reference text not null check (reference ~ '^[0-9a-f]{64}$'),
  user_id uuid not null references citymate_private.premium_restore_accounts on delete cascade,
  starts_at timestamptz,
  expires_at timestamptz,
  revoked_at timestamptz,
  ended boolean not null default false,
  replaced boolean not null default false,
  check (replaced or (starts_at is not null and expires_at is not null and expires_at > starts_at)),
  primary key (store, reference)
);
create index premium_purchases_owner on citymate_private.premium_store_purchases (user_id);
alter table citymate_private.premium_restore_accounts enable row level security;
alter table citymate_private.premium_store_purchases enable row level security;
create policy no_direct_access on citymate_private.premium_restore_accounts for all using (false);
create policy no_direct_access on citymate_private.premium_store_purchases for all using (false);
revoke all on citymate_private.premium_restore_accounts, citymate_private.premium_store_purchases
  from public, anon, authenticated, service_role;

-- Independent grants stay in their own table. Evaluate both sources now,
-- so a refund, expiry or later start requires no background reconciliation.
create view citymate_private.effective_premium with (security_invoker = true) as
  with periods as (
    select starts_at, expires_at, revoked_at from citymate_private.premium_entitlements
    where user_id = (select auth.uid())
    union all
    select starts_at, expires_at, revoked_at from citymate_private.premium_store_purchases
    where user_id = (select auth.uid()) and not replaced
  ), ranked as (
    select *, citymate_private.premium_phase(
      starts_at, expires_at, revoked_at, statement_timestamp()
    ) as status from periods
  )
  select starts_at, expires_at, revoked_at, status from ranked
  order by case status when 'active' then 0 when 'scheduled' then 1 else 2 end,
           expires_at desc, starts_at desc, revoked_at desc nulls last
  limit 1;
revoke all on citymate_private.effective_premium from public, anon, authenticated, service_role;

create or replace function citymate_private.get_premium_status()
returns jsonb
language plpgsql stable security definer
set search_path = ''
set timezone = 'UTC'
as $$
declare
  caller uuid := auth.uid();
  checked timestamptz := statement_timestamp();
  entitlement record;
begin
  -- This also enforces live session ownership and both MFA assurances.
  if caller is null or public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Active account required' using errcode = '42501';
  end if;

  select * into entitlement from citymate_private.effective_premium;

  return jsonb_build_object(
    'status', coalesce(entitlement.status, 'free'),
    'checked_at', checked,
    'starts_at', entitlement.starts_at,
    'expires_at', entitlement.expires_at,
    'revoked_at', entitlement.revoked_at
  );
end;
$$;

create or replace function citymate_private.get_notification_preferences()
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  premium boolean;
  can_email boolean;
  can_sms boolean;
  topics jsonb;
begin
  if caller is null or public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Active account required' using errcode = '42501';
  end if;

  select u.email_confirmed_at is not null and nullif(btrim(u.email), '') is not null,
         u.phone_confirmed_at is not null and nullif(btrim(u.phone), '') is not null,
         exists (select 1 from citymate_private.effective_premium where status = 'active')
  into strict can_email, can_sms, premium
  from auth.users u where u.id = caller;

  select jsonb_object_agg(topic, channels) into topics
  from (
    select t.topic, jsonb_object_agg(c.channel,
      c.available and (t.topic <> 'price' or premium)
      and coalesce(p.enabled, c.channel = 'push' and t.topic <> 'price')
    ) as channels
    from (values ('appointment'), ('business'), ('reply'), ('pharmacy'), ('price')) t(topic)
    cross join (values ('push', true), ('email', can_email), ('sms', can_sms)) c(channel, available)
    left join citymate_private.notification_preferences p
      on p.user_id = caller and p.topic = t.topic and p.channel = c.channel
    group by t.topic
  ) matrix;

  return jsonb_build_object('premium', premium, 'can_email', can_email,
                            'can_sms', can_sms, 'topics', topics);
end;
$$;

create function citymate_private.begin_premium_restore()
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  attempt jsonb;
begin
  if public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Active account required' using errcode = '42501';
  end if;

  insert into citymate_private.premium_restore_accounts as a (user_id, session_id, assured)
  values (auth.uid(), (auth.jwt() ->> 'session_id')::uuid, (auth.jwt() ->> 'aal') = 'aal2')
  on conflict (user_id) do update
    set attempt_id = excluded.attempt_id, session_id = excluded.session_id,
        assured = excluded.assured, requested_at = excluded.requested_at,
        batch_hash = null, result = null
    where a.requested_at <= excluded.requested_at - interval '10 seconds'
  returning jsonb_build_object('account_token', a.account_token, 'attempt_id', a.attempt_id)
    into attempt;
  return coalesce(attempt, '{"error":"limited"}'::jsonb);
end;
$$;

create function public.begin_premium_restore()
returns jsonb language sql security invoker set search_path = ''
return citymate_private.begin_premium_restore();

revoke execute on function citymate_private.begin_premium_restore(), public.begin_premium_restore()
  from public, anon, service_role;
grant execute on function citymate_private.begin_premium_restore(), public.begin_premium_restore()
  to authenticated;

-- The service verifier supplies a single batch of all relevant periods and
-- their hashed Play predecessors. Never accept user IDs or client clocks.
create function citymate_private.apply_premium_restore(
  p_attempt_id uuid, p_account_token uuid, p_store text, p_items jsonb
)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  attempt citymate_private.premium_restore_accounts%rowtype;
  instant timestamptz;
  batch bytea;
  entry jsonb;
  receipt record;
  claim_key text;
  refs text[] := '{}'::text[];
  links text[] := '{}'::text[];
  fields constant text[] := array['reference','starts_at','expires_at','revoked_at','ended','replaced'];
  iso constant text := '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]{1,6})?(Z|[+-][0-9]{2}:[0-9]{2})$';
  outcome text;
  denied constant jsonb := '{"result":"denied"}'::jsonb;
  mismatch constant jsonb := '{"result":"mismatch"}'::jsonb;
begin
  select * into attempt from citymate_private.premium_restore_accounts
    where attempt_id = p_attempt_id for update;
  instant := clock_timestamp();
  if not found or attempt.requested_at <= instant - interval '10 minutes'
     or p_account_token is null or p_store is null or p_store not in ('apple', 'google')
     or jsonb_typeof(p_items) is distinct from 'array' then
    return denied;
  end if;
  if jsonb_array_length(p_items) not between 1 and 5 or octet_length(p_items::text) > 16384
     or not citymate_private.session_allowed(attempt.user_id, attempt.session_id::text, false)
     or (not attempt.assured and exists (
       select 1 from auth.mfa_factors where user_id = attempt.user_id and status = 'verified'
     )) or 3 <> (
       select count(*) from public.user_consents
       where user_id = attempt.user_id and explicit_acceptance
         and document_version = citymate_private.registration_version()
     ) then
    return denied;
  end if;
  if attempt.account_token <> p_account_token then
    return mismatch;
  end if;

  batch := sha256(convert_to(p_store || ':' || p_items::text, 'UTF8'));
  if attempt.result is not null then
    if attempt.batch_hash = batch then
      return jsonb_build_object('result', attempt.result);
    end if;
    return denied;
  end if;

  -- Check the entire payload before any write, including terminal entries.
  for entry in select value from jsonb_array_elements(p_items) loop
    if jsonb_typeof(entry) <> 'object' then return denied; end if;
    if not (entry ?& fields) or entry - fields <> '{}'::jsonb
       or jsonb_typeof(entry->'reference') <> 'string'
       or entry->>'reference' !~ '^[0-9a-f]{64}$' or entry->>'reference' = any(refs)
       or jsonb_typeof(entry->'starts_at') <> 'string' or entry->>'starts_at' !~ iso
       or jsonb_typeof(entry->'expires_at') <> 'string' or entry->>'expires_at' !~ iso
       or (entry->>'revoked_at' is not null and entry->>'revoked_at' !~ iso)
       or jsonb_typeof(entry->'ended') <> 'boolean'
       or jsonb_typeof(entry->'replaced') <> 'array' then
      return denied;
    end if;
    if jsonb_array_length(entry->'replaced') > 20
       or (p_store = 'apple' and entry->'replaced' <> '[]'::jsonb)
       or exists (
         select 1 from jsonb_array_elements(entry->'replaced')
         where jsonb_typeof(value) <> 'string' or value #>> '{}' !~ '^[0-9a-f]{64}$'
       ) then
      return denied;
    end if;
    refs := array_append(refs, entry->>'reference');
    links := links || array(select jsonb_array_elements_text(entry->'replaced'));
  end loop;
  if refs && links or exists (
    select 1 from jsonb_to_recordset(p_items) x(
      starts_at timestamptz, expires_at timestamptz, revoked_at timestamptz, ended boolean
    )
    where x.starts_at > instant or x.expires_at <= x.starts_at
       or x.revoked_at not between x.starts_at and instant
       or (x.ended and x.expires_at > instant)
  ) then
    return denied;
  end if;

  -- Lock every key, even those with no row yet, in a common order. This
  -- prevents two accounts from splitting a batch of overlapping purchases.
  for claim_key in select distinct unnest(refs || links) as k order by k loop
    perform pg_advisory_xact_lock(hashtextextended('citymate:' || p_store || claim_key, 0));
  end loop;
  if exists (
    select 1 from citymate_private.premium_store_purchases
    where store = p_store and reference = any(refs || links) and user_id <> attempt.user_id
  ) then
    return mismatch;
  end if;

  for receipt in select * from jsonb_to_recordset(p_items) x(
    reference text, starts_at timestamptz, expires_at timestamptz,
    revoked_at timestamptz, ended boolean, replaced text[]
  ) loop
    -- A verified Play expiry can cut short the same period. A stale,
    -- shorter live period cannot. A closed period cannot be reactivated.
    insert into citymate_private.premium_store_purchases as previous
      (store,reference,user_id,starts_at,expires_at,revoked_at,ended)
    values (p_store,receipt.reference,attempt.user_id,receipt.starts_at,
            receipt.expires_at,receipt.revoked_at,receipt.ended)
    on conflict (store,reference) do update
      set starts_at = excluded.starts_at, expires_at = excluded.expires_at,
          revoked_at = excluded.revoked_at, ended = excluded.ended
      where previous.user_id = attempt.user_id and not previous.replaced
        and (excluded.starts_at > previous.starts_at or (
          excluded.starts_at = previous.starts_at
          and (previous.revoked_at is null or previous.revoked_at = excluded.revoked_at)
          and (not previous.ended or excluded.ended or excluded.revoked_at is not null)
          and (excluded.expires_at >= previous.expires_at
               or (p_store = 'google' and excluded.ended)
               or excluded.revoked_at is not null)
        ));
    if not found then continue; end if;

    -- Reserve even previously unseen predecessors, without inventing dates.
    insert into citymate_private.premium_store_purchases as previous
      (store,reference,user_id,replaced)
    select distinct p_store, ref, attempt.user_id, true from unnest(receipt.replaced) ref
    on conflict (store,reference) do update set replaced = true
    where previous.user_id = attempt.user_id;

    if receipt.revoked_at is null and receipt.expires_at > instant then
      outcome := 'restored';
    elsif receipt.revoked_at is not null and outcome is distinct from 'restored' then
      outcome := 'revoked';
    else
      outcome := coalesce(outcome, 'expired');
    end if;
  end loop;
  if outcome is null then return denied; end if;
  update citymate_private.premium_restore_accounts set result = outcome, batch_hash = batch
    where user_id = attempt.user_id;
  return jsonb_build_object('result', outcome);
exception when data_exception then
  -- A malformed calendar instant or typed value rolls back the entire call.
  return denied;
end;
$$;

create function public.apply_premium_restore(
  p_attempt_id uuid, p_account_token uuid, p_store text, p_items jsonb
)
returns jsonb language sql security invoker set search_path = ''
return citymate_private.apply_premium_restore(p_attempt_id, p_account_token, p_store, p_items);

revoke execute on function citymate_private.apply_premium_restore(uuid,uuid,text,jsonb),
  public.apply_premium_restore(uuid,uuid,text,jsonb) from public, anon, authenticated;
grant execute on function citymate_private.apply_premium_restore(uuid,uuid,text,jsonb),
  public.apply_premium_restore(uuid,uuid,text,jsonb) to service_role;
