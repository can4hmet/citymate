-- Older clients and the original signup trigger could write a grant without
-- the person's decision. Keep that history but never count it as proof.
-- The existing four-column INSERT grant excludes this new column.
alter table public.user_consents
  add column explicit_acceptance boolean not null default false,
  add constraint user_consents_explicit_registration_only check (
    not explicit_acceptance or (
      granted and consent_type in ('terms', 'privacy', 'kvkk_notice')
    )
  );

create unique index user_consents_registration_once_idx
  on public.user_consents (user_id, document_version, consent_type)
  where explicit_acceptance;

-- Keep the privileged writer outside the schemas exposed by PostgREST.
create schema citymate_private;
revoke all on schema citymate_private from public, anon, authenticated;
grant usage on schema citymate_private to authenticated;

-- Change with LegalDocuments.currentVersion in a new migration when the
-- three registration documents need to be accepted again.
create function citymate_private.registration_version()
returns text
language sql immutable security invoker
set search_path = ''
as $$ select '2026.08-draft'::text $$;

revoke execute on function citymate_private.registration_version() from public, anon;
grant execute on function citymate_private.registration_version() to authenticated;

-- An account can be created by email, phone or OAuth. None of these events
-- constitutes acceptance, and signup metadata is controlled by the caller.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  email_name text := split_part(new.email, '@', 1);
begin
  insert into public.profiles (id, display_name, account_type)
  values (
    new.id,
    coalesce(
      nullif(btrim(new.raw_user_meta_data ->> 'display_name'), ''),
      case when char_length(email_name) between 2 and 60 then email_name
           else 'Kullanıcı' end
    ),
    case when new.raw_user_meta_data ->> 'account_type' = 'business'
         then 'business' else 'user' end
  )
  on conflict (id) do nothing;

  insert into public.user_consents (user_id, consent_type, granted, document_version)
  values (new.id, 'marketing', false, citymate_private.registration_version());

  return new;
end;
$$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;

-- The caller can already read their own ledger through RLS. The constraint
-- and partial unique index make three entries exactly one per document.
create function public.registration_consent_status(p_version text)
returns text
language plpgsql stable security invoker
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  if caller is null or auth.jwt() ->> 'is_anonymous' = 'true' then
    raise exception 'A signed-in account is required' using errcode = '42501';
  end if;

  if p_version is distinct from citymate_private.registration_version() then
    return 'outdated';
  end if;

  return (
    select case when count(*) = 3 then 'accepted' else 'required' end
    from public.user_consents
    where user_id = caller and document_version = p_version and explicit_acceptance
  );
end;
$$;
revoke execute on function public.registration_consent_status(text) from public, anon;
grant execute on function public.registration_consent_status(text) to authenticated;

-- Only this writer can supply explicit_acceptance on behalf of a client.
-- The expected ID detects a session change between display and submission.
-- The authenticated identity always determines the owner of all three rows.
create function citymate_private.accept_registration_consents(
  p_version text, p_accepted boolean, p_expected_user_id uuid
)
returns text
language plpgsql security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  if caller is null or caller is distinct from p_expected_user_id
     or auth.jwt() ->> 'is_anonymous' = 'true' or p_accepted is not true then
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
revoke execute on function citymate_private.accept_registration_consents(text, boolean, uuid)
  from public, anon;
grant execute on function citymate_private.accept_registration_consents(text, boolean, uuid)
  to authenticated;

create function public.accept_registration_consents(
  p_version text, p_accepted boolean, p_expected_user_id uuid
)
returns text
language sql security invoker
set search_path = ''
as $$
  select citymate_private.accept_registration_consents(p_version, p_accepted, p_expected_user_id)
$$;
revoke execute on function public.accept_registration_consents(text, boolean, uuid)
  from public, anon;
grant execute on function public.accept_registration_consents(text, boolean, uuid)
  to authenticated;

-- Gate editing the profile and opting in. Keep ownership checks, withdrawal,
-- reading one's own history, and account deletion independent of acceptance.
alter policy profiles_update_own on public.profiles
  using ((select auth.uid()) = id)
  with check (
    (select auth.uid()) = id
    and (select public.registration_consent_status(citymate_private.registration_version())) = 'accepted'
  );

alter policy user_consents_insert_own on public.user_consents
  with check (
    (select auth.uid()) = user_id
    and consent_type = 'marketing'
    and not explicit_acceptance
    and document_version ~ '[^[:space:]]'
    and (
      not granted or (
        document_version = citymate_private.registration_version()
        and (select public.registration_consent_status(citymate_private.registration_version())) = 'accepted'
      )
    )
  );
