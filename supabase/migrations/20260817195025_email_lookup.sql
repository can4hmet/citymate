-- CityMate — "is this address registered?"
--
-- **This is an account-enumeration endpoint and it exists on purpose.**
-- §1.11 asks for auth forms that do not reveal whether an address has an
-- account, and every other surface in this app still obeys that: sign-in
-- reports one indistinguishable failure for a wrong password and an
-- unknown address, and sign-up re-sends rather than saying "taken".
--
-- The password-reset screen is the deliberate exception, decided by the
-- product owner. The cost of the safe wording there is real: someone who
-- mistypes their address is told a code is on its way, waits, and never
-- finds out that nothing was ever sent. The cost of this function is also
-- real: anyone can now ask whether a given address is a CityMate user.
--
-- Two things keep the blast radius as small as it can be while still
-- answering the question:
--
--   * It is used by the reset screen only. Sign-in stays vague, so a
--     password guess still cannot be told apart from an unknown user.
--   * It returns a bare boolean and nothing else — no name, no id, no
--     dates, no hint about the account beyond its existence.
--
-- Supabase's API gateway rate-limits requests to this project, which is
-- what stands between this and bulk enumeration. If that ever proves
-- insufficient, the honest fix is to take this function away rather than
-- to soften it.
--
-- Idempotent: safe to run twice.

create or replace function public.email_registered(candidate text)
returns boolean
language sql
security definer
-- Empty search_path so a schema planted on someone else's path cannot
-- shadow auth.users and answer for it.
set search_path = ''
stable
as $$
  select exists (
    select 1
    from auth.users
    where lower(email) = lower(btrim(candidate))
  );
$$;

-- anon needs it: the whole point is answering before anyone is signed in.
revoke execute on function public.email_registered(text) from public;
grant execute on function public.email_registered(text) to anon, authenticated;
