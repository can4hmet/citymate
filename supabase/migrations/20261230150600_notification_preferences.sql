-- A trusted verifier may install time-bounded rights. No client claim,
-- user metadata or payment test marker confers a production entitlement.
create table citymate_private.premium_entitlements (
  user_id uuid primary key references auth.users (id) on delete cascade,
  starts_at timestamptz not null,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  check (isfinite(starts_at) and isfinite(expires_at) and expires_at > starts_at)
);
alter table citymate_private.premium_entitlements enable row level security;
create policy no_direct_access on citymate_private.premium_entitlements
  for all using (false);

-- One row per switch. Updates to different channels do not replace one
-- another. Marketing remains a separate, explicitly granted consent.
create table citymate_private.notification_preferences (
  user_id uuid not null references auth.users (id) on delete cascade,
  topic text not null check (topic in ('appointment', 'business', 'reply', 'pharmacy', 'price')),
  channel text not null check (channel in ('push', 'email', 'sms')),
  enabled boolean not null,
  primary key (user_id, topic, channel)
);
alter table citymate_private.notification_preferences enable row level security;
create policy own_preferences on citymate_private.notification_preferences
  for select to authenticated using (
    user_id = (select auth.uid()) and
    (select public.registration_consent_status(citymate_private.registration_version())) = 'accepted'
  );
revoke all on citymate_private.premium_entitlements, citymate_private.notification_preferences
  from public, anon, authenticated, service_role;

-- This effective matrix is shared by the settings screen and the delivery
-- check. Re-evaluate rights and confirmed destinations on every request.
create function citymate_private.get_notification_preferences()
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
         exists (
           select 1 from citymate_private.premium_entitlements e
           where e.user_id = u.id and e.revoked_at is null
             and e.starts_at <= statement_timestamp() and e.expires_at > statement_timestamp()
         )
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

create function citymate_private.set_notification_preference(
  p_topic text, p_channel text, p_enabled boolean
)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  state jsonb := citymate_private.get_notification_preferences();
begin
  if p_enabled is null or (state #> array['topics', p_topic, p_channel]) is null then
    raise exception 'Invalid notification preference' using errcode = '22023';
  end if;
  if p_enabled and (
    (p_topic = 'price' and not (state ->> 'premium')::boolean)
    or (p_channel = 'email' and not (state ->> 'can_email')::boolean)
    or (p_channel = 'sms' and not (state ->> 'can_sms')::boolean)
  ) then
    raise exception 'Notification channel unavailable' using errcode = '42501';
  end if;
  insert into citymate_private.notification_preferences (user_id, topic, channel, enabled)
  values (auth.uid(), p_topic, p_channel, p_enabled)
  on conflict (user_id, topic, channel) do update set enabled = excluded.enabled;

  return citymate_private.get_notification_preferences();
end;
$$;

create function public.get_notification_preferences()
returns jsonb language sql stable security invoker set search_path = ''
return citymate_private.get_notification_preferences();

create function public.set_notification_preference(p_topic text, p_channel text, p_enabled boolean)
returns jsonb language sql security invoker set search_path = ''
return citymate_private.set_notification_preference(p_topic, p_channel, p_enabled);

create function public.notification_delivery_allowed(p_topic text, p_channel text)
returns boolean
language plpgsql stable security invoker
set search_path = ''
as $$
declare
  allowed boolean := (public.get_notification_preferences()
                      #>> array['topics', p_topic, p_channel])::boolean;
begin
  if allowed is null then
    raise exception 'Invalid notification channel' using errcode = '22023';
  end if;
  return allowed;
end;
$$;

revoke execute on function citymate_private.get_notification_preferences(),
  citymate_private.set_notification_preference(text, text, boolean),
  public.get_notification_preferences(), public.set_notification_preference(text, text, boolean),
  public.notification_delivery_allowed(text, text) from public, anon, service_role;
grant execute on function citymate_private.get_notification_preferences(),
  citymate_private.set_notification_preference(text, text, boolean),
  public.get_notification_preferences(), public.set_notification_preference(text, text, boolean),
  public.notification_delivery_allowed(text, text) to authenticated;
