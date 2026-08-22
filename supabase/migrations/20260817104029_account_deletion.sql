-- CityMate — self-service account deletion.
--
-- §1.11 lists "hesabı sil" among the ends of the auth flow that must
-- actually work, and §12 makes it a right under KVKK rather than a
-- courtesy. A client cannot do it: no role below service_role may touch
-- auth.users, and handing a client the service key to work around that
-- would put an all-powerful credential in an APK (§1.8 forbids exactly
-- this).
--
-- So the delete happens here, as a definer function that is narrow in the
-- only way that matters: it does not take a user id. It reads auth.uid()
-- from the caller's own JWT and deletes that row. There is no argument to
-- tamper with, so there is no victim to name.
--
-- profiles and user_consents both reference auth.users with ON DELETE
-- CASCADE, so the profile and the whole consent ledger go with it. That is
-- deliberate: a consent record for an account that no longer exists is
-- personal data being kept for nothing.
--
-- Idempotent: safe to run twice.

create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
-- Empty search_path so a schema planted earlier on someone else's path
-- cannot shadow the tables this touches.
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  -- Not an assertion for tidiness: without this, the function running as
  -- its definer would happily execute for an anonymous caller and delete
  -- the row matching NULL — which is none, but the check states the rule
  -- rather than relying on that accident.
  if caller is null then
    raise exception 'Bu işlem için oturum açmış olmanız gerekir.'
      using errcode = '42501';
  end if;

  delete from auth.users where id = caller;
end;
$$;

-- Only a signed-in caller can reach it. anon and public are refused
-- outright rather than relying on the auth.uid() check alone.
revoke execute on function public.delete_own_account() from public, anon;
grant execute on function public.delete_own_account() to authenticated;
