-- CityMate — auth foundation.
--
-- Creates the two tables every authenticated surface depends on, and locks
-- them down at the database rather than in the client. CLAUDE.md §1.7 is
-- explicit that authorisation is enforced server-side and that nothing
-- arriving from a client is trusted, so every rule here is a policy or a
-- grant, never a convention.
--
-- Idempotent throughout: safe to run twice.

-- ─────────────────────────────────────────────────────────────────────────
-- profiles — one row per auth user
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists public.profiles (
  -- Mirrors auth.users rather than minting its own key, so the identity of
  -- a profile and the identity of a login can never drift apart.
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null,
  -- text + check rather than a Postgres enum: adding a value to an enum is
  -- painful in a migration, adding one to a check constraint is not.
  account_type text not null default 'user',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'profiles_display_name_length'
      and conrelid = 'public.profiles'::regclass
  ) then
    alter table public.profiles
      add constraint profiles_display_name_length
      check (char_length(btrim(display_name)) between 2 and 60);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'profiles_account_type_valid'
      and conrelid = 'public.profiles'::regclass
  ) then
    alter table public.profiles
      add constraint profiles_account_type_valid
      check (account_type in ('user', 'business'));
  end if;
end $$;

-- ─────────────────────────────────────────────────────────────────────────
-- user_consents — an append-only ledger, not a settings row
-- ─────────────────────────────────────────────────────────────────────────
-- CLAUDE.md §12 requires that mandatory and optional consents are collected
-- separately, that each document carries an effective date and version
-- history, and that a user can withdraw an optional consent later. A single
-- mutable boolean per consent cannot answer "what exactly did this person
-- agree to, and when" after the document changes.
--
-- So nothing here is ever updated. Withdrawing consent writes a new row with
-- granted = false. Current state is the newest row per (user, type). The
-- append-only property is enforced by withholding UPDATE and DELETE from
-- every client role, not by asking callers to behave.
create table if not exists public.user_consents (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  consent_type text not null,
  granted boolean not null,
  -- Which version of the document this decision was made against.
  document_version text not null,
  recorded_at timestamptz not null default now()
);

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'user_consents_type_valid'
      and conrelid = 'public.user_consents'::regclass
  ) then
    alter table public.user_consents
      add constraint user_consents_type_valid
      check (
        consent_type in (
          -- Mandatory at sign-up (§12).
          'terms',
          'privacy',
          'kvkk_notice',
          -- Optional, each independently revocable (§12).
          'marketing',
          'analytics',
          'location_personalisation'
        )
      );
  end if;
end $$;

-- Foreign keys are not indexed automatically, and this one is also the
-- column every RLS policy on the table filters by. Ordered so that "the
-- current state of one consent" is an index scan, not a sort.
create index if not exists user_consents_lookup_idx
  on public.user_consents (user_id, consent_type, recorded_at desc);

-- ─────────────────────────────────────────────────────────────────────────
-- updated_at
-- ─────────────────────────────────────────────────────────────────────────
create or replace function public.set_updated_at()
returns trigger
language plpgsql
-- Empty search_path so the function cannot be hijacked by a schema planted
-- earlier on someone else's path.
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- ─────────────────────────────────────────────────────────────────────────
-- Profile creation
-- ─────────────────────────────────────────────────────────────────────────
-- Runs as the definer because it writes to public.profiles on behalf of a
-- user who does not exist yet and therefore has no rights of their own. It
-- is deliberately narrow: it reads only the row Supabase just inserted, and
-- it is not callable by anyone.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, account_type)
  values (
    new.id,
    -- The client sends these in the sign-up metadata. Fall back to the
    -- local part of the email so the column's not-null holds even if a
    -- future sign-in path forgets to pass a name.
    coalesce(
      nullif(btrim(new.raw_user_meta_data ->> 'display_name'), ''),
      split_part(coalesce(new.email, 'kullanici'), '@', 1)
    ),
    case
      when new.raw_user_meta_data ->> 'account_type' = 'business'
        then 'business'
      else 'user'
    end
  )
  on conflict (id) do nothing;

  -- Consents are written here, by the trigger, and not by the client after
  -- sign-up. There is no session yet at this point — the address is
  -- unconfirmed — so an authenticated insert is impossible, and deferring
  -- the record to first sign-in would mean the ledger disagrees with when
  -- consent was actually given.
  --
  -- Completing sign-up in the app is only possible with the three
  -- mandatory consents ticked, so they are recorded as granted. The
  -- document version is whatever the client says it displayed: the server
  -- has no copy of the text to check against. A client that lies about the
  -- version only misrecords its own agreement, which is why this is
  -- acceptable — but it is the reason the version is stored per row rather
  -- than assumed.
  insert into public.user_consents
    (user_id, consent_type, granted, document_version)
  select
    new.id,
    consent_type,
    granted,
    coalesce(
      nullif(btrim(new.raw_user_meta_data ->> 'consent_document_version'), ''),
      'unknown'
    )
  from (
    values
      ('terms', true),
      ('privacy', true),
      ('kvkk_notice', true),
      (
        'marketing',
        coalesce(
          (new.raw_user_meta_data ->> 'consent_marketing')::boolean,
          false
        )
      )
  ) as consents (consent_type, granted);

  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ─────────────────────────────────────────────────────────────────────────
-- Row level security
-- ─────────────────────────────────────────────────────────────────────────
alter table public.profiles enable row level security;
alter table public.profiles force row level security;
alter table public.user_consents enable row level security;
alter table public.user_consents force row level security;

-- auth.uid() is wrapped in a select so the planner evaluates it once per
-- statement instead of once per row.
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- No insert policy: rows are created by the trigger above.
-- No delete policy: deleting an account goes through auth.users and
-- cascades, so there is no path that leaves a login without a profile.

drop policy if exists user_consents_select_own on public.user_consents;
create policy user_consents_select_own on public.user_consents
  for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists user_consents_insert_own on public.user_consents;
create policy user_consents_insert_own on public.user_consents
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

-- ─────────────────────────────────────────────────────────────────────────
-- Privileges
-- ─────────────────────────────────────────────────────────────────────────
-- RLS decides which rows; grants decide which columns and which verbs.
-- Both are needed: RLS alone would let a user rewrite their own
-- account_type to 'business' and skip the verification §6 requires.
revoke all on public.profiles from anon, authenticated;
revoke all on public.user_consents from anon, authenticated;

grant select on public.profiles to authenticated;
grant update (display_name) on public.profiles to authenticated;

grant select, insert on public.user_consents to authenticated;
-- No update, no delete: this is what makes the ledger append-only.

-- Signed-out visitors read nothing. Guest mode browses public city data,
-- which lives in tables that do not exist yet.
